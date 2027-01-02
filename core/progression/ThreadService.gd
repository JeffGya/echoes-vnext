class_name ThreadService
extends RefCounted

# V2-WEAVE-001: Thread crystallization and recovery band utilities.
# Deterministic — no RNG. All outputs are fully determined by save state + config.


## Crystallize Threads from a completed Realm's recovery segments into sanctum.threads.
## Returns Array of Thread dicts added.
## GDD §14.4: every completed Realm guarantees at least 1 usable full Thread.
static func crystallize_threads(
	realm_id: String,
	save_data: Dictionary,
	cfg: Dictionary,    # data.threads block from balance.json
	t: int,
	logger
, as_it_was_count: int = 1) -> Array:
	var realms_v: Variant = save_data.get("realms", {})
	var realms: Dictionary = realms_v if realms_v is Dictionary else {}
	var realm_v: Variant = realms.get(realm_id, {})
	var realm: Dictionary = realm_v if realm_v is Dictionary else {}
	if realm.is_empty():
		logger.warn(t, "thread.crystallize.fail", "Realm not found", {"realm_id": realm_id})
		return []

	var segments_v: Variant = realm.get("realm_recovery_segments", [])
	var segments: Array = segments_v if segments_v is Array else []
	if segments.is_empty():
		logger.info(t, "thread.crystallize.none", "No segments — no threads crystallized", {"realm_id": realm_id})
		return []

	var quality: float   = _derive_quality(segments, cfg)
	var virtue: String   = str(realm.get("virtue", "unknown"))
	var run_index: int   = int(realm.get("run_index", 0))

	var count_thresholds_v: Variant = cfg.get("count_thresholds", {})
	var count_thresholds: Dictionary = count_thresholds_v if count_thresholds_v is Dictionary else {}
	# GDD §14.4: every completed Realm guarantees at least 1 usable full Thread.
	# "one": 0.00 threshold handles this; max(1, ...) is the code-level safety floor.
	var thread_count: int = max(1, _resolve_count(quality, count_thresholds))
	# The opening Realm pays a pinned count. Quality is an AVERAGE segment weight, so its single
	# stage cleared cleanly scores 1.0 and takes the top count — the most a full Realm can pay.
	# It is also not one of the player's Realms; it teaches what a Thread is and hands over one.
	# Virtue and quality tier still come from the run; only the count is pinned.
	if RealmService.is_prologue_run(realm_id):
		thread_count = RealmService.PROLOGUE_THREAD_COUNT
	elif RealmService.replay_mode(realm) == RealmService.REPLAY_AS_IT_WAS:
		thread_count = as_it_was_count

	var quality_tiers_v: Variant = cfg.get("quality_tiers", {})
	var quality_tiers: Dictionary = quality_tiers_v if quality_tiers_v is Dictionary else {}
	var quality_tier: String = _resolve_tier(quality, quality_tiers)

	var added: Array = []
	for i in range(thread_count):
		added.append(add_thread(save_data, realm_id, i, run_index, virtue, quality_tier))

	logger.info(t, "thread.crystallize", "Threads crystallized", {
		"realm_id":     realm_id,
		"quality":      quality,
		"thread_count": thread_count,
		"quality_tier": quality_tier,
		"virtue":       virtue,
	})
	return added


## Adds one Thread at the end of the arrival order (arrived_seq, loose_ticks 0, unique id). The only intake.
static func add_thread(save_data: Dictionary, realm_id: String, index: int, run_index: int, virtue: String, quality_tier: String) -> Dictionary:
	var sanctum_v: Variant = save_data.get("sanctum", {})
	var sanctum: Dictionary = sanctum_v if sanctum_v is Dictionary else {}
	if not (sanctum.get("threads") is Dictionary):
		sanctum["threads"] = {}
		save_data["sanctum"] = sanctum
	var threads: Dictionary = sanctum["threads"]
	var seq: int = _next_seq(sanctum, threads)
	var thread_id := _gen_thread_id(realm_id, index, run_index, threads)
	var thread := {
		"id":                thread_id,
		"virtue":            virtue,
		"quality_tier":      quality_tier,
		"realm_id":          realm_id,
		"run_index":         run_index,
		"arrived_seq":       seq,
		"loose_ticks":       0,
	}
	threads[thread_id] = thread
	sanctum["thread_seq_next"] = seq + 1
	return thread


## Reserve cap: how many Threads are held. The one seam for every reader. Pure read; never writes.
## cap = max(base_reserve_cap, cap_by_band[Continuity band], sanctum.cap_high_water). A band that
## cap_by_band does not list gives base_reserve_cap. A missing base_reserve_cap is loud (push_error,
## same pattern as SummonService) and holds nothing, so the broken config shows at once.
static func reserve_cap(threads_cfg: Dictionary, continuity_cfg: Dictionary, save_data: Dictionary) -> int:
	if not threads_cfg.has("base_reserve_cap"):
		push_error("ThreadService: data.threads.base_reserve_cap is missing; no Thread is held")
		return 0
	var cap: int = int(threads_cfg["base_reserve_cap"])
	var by_band_v: Variant = threads_cfg.get("cap_by_band", {})
	var by_band: Dictionary = by_band_v if by_band_v is Dictionary else {}
	var band := ContinuityService.get_band(ContinuityService.get_points(save_data), continuity_cfg)
	cap = maxi(cap, int(by_band.get(band, 0)))
	var sanctum_v: Variant = save_data.get("sanctum", {})
	var sanctum: Dictionary = sanctum_v if sanctum_v is Dictionary else {}
	return maxi(0, maxi(cap, int(sanctum.get("cap_high_water", 0))))


## reserve_cap for a caller that holds the ConfigService.
static func cap_for(save_data: Dictionary, config_service: ConfigService) -> int:
	var cfgs := ConfigService.get_thread_cap_cfgs(config_service)
	return reserve_cap(cfgs["threads"], cfgs["continuity"], save_data)


## Persists the cap so a later Continuity drop cannot shrink it (D-10). FlowRuntime calls it at boot and at the dispatch exit whenever Continuity changed.
## Returns true when the mark changed; the caller requests the save.
static func sync_cap_high_water(save_data: Dictionary, threads_cfg: Dictionary, continuity_cfg: Dictionary) -> bool:
	var sanctum_v: Variant = save_data.get("sanctum", {})
	if not (sanctum_v is Dictionary):
		return false
	var cap := reserve_cap(threads_cfg, continuity_cfg, save_data)
	if cap > int((sanctum_v as Dictionary).get("cap_high_water", 0)):
		(sanctum_v as Dictionary)["cap_high_water"] = cap
		return true
	return false


## Thread ids in arrival order (arrived_seq, then id). Never use Dictionary order: save/load
## re-sorts the keys alphabetically.
static func ordered_ids(threads: Dictionary) -> Array:
	var ids: Array = []
	for id_v in threads.keys():
		if threads[id_v] is Dictionary:
			ids.append(str(id_v))
	ids.sort_custom(func(a: String, b: String) -> bool:
		var sa: int = int((threads[a] as Dictionary).get("arrived_seq", -1))
		var sb: int = int((threads[b] as Dictionary).get("arrived_seq", -1))
		if sa != sb:
			return sa < sb
		return a < b
	)
	return ids


## Held = the first `cap` Threads by arrival. Derived on every call; never stored.
static func held_ids(threads: Dictionary, cap: int) -> Array:
	var ids: Array = ordered_ids(threads)
	return ids.slice(0, maxi(0, cap))


## Loose = every Thread after the first `cap`, in arrival order.
static func loose_ids(threads: Dictionary, cap: int) -> Array:
	var ids: Array = ordered_ids(threads)
	return ids.slice(maxi(0, cap)) if ids.size() > maxi(0, cap) else []


static func is_held(threads: Dictionary, cap: int, thread_id: String) -> bool:
	return held_ids(threads, cap).has(thread_id)


## Read-only view of the reserve for snapshots. Entries are { id, virtue, quality_tier, arrived_seq }; loose entries add
## step ("loose" | "last_step"). Held and loose are in arrival order, oldest first. Never writes.
static func reserve_view(threads: Dictionary, cap: int, threads_cfg: Dictionary) -> Dictionary:
	var held: Array = []
	var loose: Array = []
	for tid in held_ids(threads, cap):
		held.append(_view_entry(threads[tid]))
	for tid in loose_ids(threads, cap):
		var entry := _view_entry(threads[tid])
		entry["step"] = loose_step(threads[tid], threads_cfg)
		loose.append(entry)
	return {
		"held": held, "loose": loose, "cap": cap,
		"held_count": held.size(), "loose_count": loose.size(), "all_count": held.size() + loose.size(),
		"a_thread_is_loose": not loose.is_empty(),
	}


static func _view_entry(th: Dictionary) -> Dictionary:
	return { "id": str(th.get("id", "")), "virtue": str(th.get("virtue", "unknown")), "quality_tier": str(th.get("quality_tier", "broken")), "arrived_seq": int(th.get("arrived_seq", -1)) }


## "last_step" when one more tick unravels this loose Thread; else "loose". Same rule advance_reserve_loose
## uses for coming_undone. A config without the tick keys gives "loose" (the advance call is the loud one).
static func loose_step(thread: Dictionary, threads_cfg: Dictionary) -> String:
	if not _is_num(threads_cfg.get("unravel_ticks")) or not _is_num(threads_cfg.get("clean_extra_ticks")):
		return "loose"
	return "last_step" if int(thread.get("loose_ticks", 0)) >= _unravel_required(thread, threads_cfg) - 1 else "loose"


## The last forgiven event in the ledger ({} when none), copied. Read-only; no save field of its own.
static func last_forgiven(sanctum: Dictionary) -> Dictionary:
	var ledger_v: Variant = sanctum.get("unravel_ledger", [])
	var ledger: Array = ledger_v if ledger_v is Array else []
	for i in range(ledger.size() - 1, -1, -1):
		if ledger[i] is Dictionary and bool((ledger[i] as Dictionary).get("forgiven", false)):
			return (ledger[i] as Dictionary).duplicate(true)
	return {}


## Ledger entries after sanctum.thread_events_seen (D-37), as copies in the snapshot shape. Read-only.
static func unseen_events(sanctum: Dictionary) -> Array:
	var ledger_v: Variant = sanctum.get("unravel_ledger", [])
	var ledger: Array = ledger_v if ledger_v is Array else []
	var out: Array = []
	for i in range(clampi(int(sanctum.get("thread_events_seen", 0)), 0, ledger.size()), ledger.size()):
		if not (ledger[i] is Dictionary):
			continue
		var e: Dictionary = ledger[i]
		out.append({
			"thread_id": str(e.get("thread_id", "")), "arrived_seq": int(e.get("arrived_seq", -1)),
			"virtue": str(e.get("virtue", "")), "quality_tier": str(e.get("quality_tier", "")),
			"forgiven": bool(e.get("forgiven", false)), "t": int(e.get("t", 0)),
		})
	return out


## Next arrived_seq. Never lower than the stored counter or any Thread already in the store.
static func _next_seq(sanctum: Dictionary, threads: Dictionary) -> int:
	var next: int = int(sanctum.get("thread_seq_next", 0))
	for th_v in threads.values():
		if th_v is Dictionary:
			next = maxi(next, int((th_v as Dictionary).get("arrived_seq", -1)) + 1)
	return next


## Unwired in play (D-12): only the TEMPORARY debug.thread.age command calls this. SANCTUM-004 adds one call from its pulse.
## Ages the LOOSE Threads once and unravels at most unravel_max_per_tick of them, oldest first.
## cfg = { "threads": data.threads, "continuity": data.continuity, "weaving_rite": rite cfg with the
## data.contact identity tables overlaid (ConfigService.get_weaving_rite_cfg) }.
## A repeat trigger_id is ignored. A skipped call (a weave since the last tick) ages nothing but records the token.
## Returns { ignored_repeat, skipped, skip_reason, aged, coming_undone, forgiven, unravelled } (Thread ids;
## unravelled holds the ledger entries) so a later UI line can show every loss.
static func advance_reserve_loose(save_data: Dictionary, trigger_id: String, cfg: Dictionary, t: int, logger) -> Dictionary:
	var result := { "ignored_repeat": false, "skipped": false, "skip_reason": "", "aged": [], "coming_undone": [], "forgiven": [], "unravelled": [] }
	var sanctum_v: Variant = save_data.get("sanctum", {})
	if not (sanctum_v is Dictionary):
		return result
	var sanctum: Dictionary = sanctum_v
	if trigger_id.is_empty():
		push_error("ThreadService: the loose-Thread tick needs a trigger_id; an empty one would disable the repeat guard")
		result["skipped"] = true
		result["skip_reason"] = "no_trigger"
		return result
	if str(sanctum.get("last_loose_token", "")) == trigger_id:
		result["ignored_repeat"] = true
		return result
	var bad_key := _loss_cfg_problem(cfg)
	if not bad_key.is_empty():
		push_error("ThreadService: loss config %s is missing or has the wrong type; no Thread ages or unravels" % bad_key)
		result["skipped"] = true
		result["skip_reason"] = "config_missing"
		return result
	sanctum["last_loose_token"] = trigger_id
	if bool(sanctum.get("weave_since_tick", false)):
		sanctum["weave_since_tick"] = false
		result["skipped"] = true
		result["skip_reason"] = "weave_since_last_tick"
		return result
	sanctum["defer_skip_run"] = 0

	var threads_v: Variant = sanctum.get("threads", {})
	var threads: Dictionary = threads_v if threads_v is Dictionary else {}
	var threads_cfg: Dictionary = cfg["threads"]
	var cap := reserve_cap(threads_cfg, cfg["continuity"], save_data)
	var loose: Array = loose_ids(threads, cap)
	var max_unravel: int = int(threads_cfg["unravel_max_per_tick"])
	var spent := 0
	for tid in loose:
		var th: Dictionary = threads[tid]
		th["loose_ticks"] = int(th.get("loose_ticks", 0)) + 1
		result["aged"].append(tid)
	for tid in loose:
		var th: Dictionary = threads[tid]
		if int(th["loose_ticks"]) >= _unravel_required(th, threads_cfg) and spent < max_unravel:
			spent += 1
			if bool(threads_cfg["first_loose_forgiven"]) and not bool(sanctum.get("first_loose_used", false)):
				sanctum["first_loose_used"] = true
				th["loose_ticks"] = 0
				result["forgiven"].append(tid)
				_ledger_add(sanctum, th, trigger_id, t, [], true)
				logger.info(t, "thread.unravel.forgiven", "First loose Thread forgiven", { "thread_id": tid, "trigger_id": trigger_id })
			else:
				result["unravelled"].append(_unravel(save_data, sanctum, threads, tid, th, trigger_id, cfg, t, logger))
	for tid in loose:
		if threads.has(tid) and loose_step(threads[tid], threads_cfg) == "last_step":
			result["coming_undone"].append(tid)
	return result


## D-05: a weave since the last tick skips the next one. Accept and Reject always; a Defer only while
## fewer than defer_pause_max_run Defers in a row have been skipped (an advance that runs resets the run).
static func note_weave_outcome(save_data: Dictionary, outcome: String, threads_cfg: Dictionary) -> void:
	var sanctum_v: Variant = save_data.get("sanctum", {})
	if not (sanctum_v is Dictionary):
		return
	var sanctum: Dictionary = sanctum_v
	if outcome == "accept" or outcome == "reject":
		sanctum["weave_since_tick"] = true
		sanctum["defer_skip_run"] = 0
	elif outcome == "defer" and not bool(sanctum.get("weave_since_tick", false)):
		var run := int(sanctum.get("defer_skip_run", 0))
		if not _is_num(threads_cfg.get("defer_pause_max_run")):
			push_error("ThreadService: data.threads.defer_pause_max_run is missing or has the wrong type; a Defer skips no tick")
		elif run < int(threads_cfg["defer_pause_max_run"]):
			sanctum["weave_since_tick"] = true
			sanctum["defer_skip_run"] = run + 1


static func _is_num(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


## First loss config entry that is missing or has the wrong type ("" when all are fine), as a path like
## "threads.unravel_ticks". Covers the Thread keys (base_reserve_cap too: without it the cap is 0 and every Thread would age), cap_by_band, the continuity block and the rite keys
## drawn_echoes reads. No silent defaults (ANSWERS #83).
static func _loss_cfg_problem(cfg: Dictionary) -> String:
	if not (cfg.get("threads") is Dictionary):
		return "threads"
	var threads_cfg: Dictionary = cfg["threads"]
	for key in ["base_reserve_cap", "unravel_ticks", "clean_extra_ticks", "unravel_continuity_penalty", "unravel_morale_delta", "unravel_max_per_tick", "defer_pause_max_run"]:
		if not _is_num(threads_cfg.get(key)):
			return "threads." + key
	if typeof(threads_cfg.get("first_loose_forgiven")) != TYPE_BOOL:
		return "threads.first_loose_forgiven"
	if not (threads_cfg.get("cap_by_band") is Dictionary):
		return "threads.cap_by_band"
	if not (cfg.get("continuity") is Dictionary):
		return "continuity"
	if not (cfg.get("weaving_rite") is Dictionary):
		return "weaving_rite"
	for key in ["fit_threshold_accept", "max_candidates"]:
		if not _is_num((cfg["weaving_rite"] as Dictionary).get(key)):
			return "weaving_rite." + key
	return ""


## Ticks a loose Thread needs before it unravels: unravel_ticks, plus clean_extra_ticks for a clean one.
static func _unravel_required(thread: Dictionary, threads_cfg: Dictionary) -> int:
	var need := int(threads_cfg["unravel_ticks"])
	if str(thread.get("quality_tier", "")) == "clean":
		need += int(threads_cfg["clean_extra_ticks"])
	return need


## Loss (D-06, D-07): the Thread goes, Continuity drops, the drawn Echoes lose morale, the ledger and the log say so.
static func _unravel(save_data: Dictionary, sanctum: Dictionary, threads: Dictionary, tid: String, th: Dictionary, trigger_id: String, cfg: Dictionary, t: int, logger) -> Dictionary:
	var threads_cfg: Dictionary = cfg.get("threads", {})
	var roster_v: Variant = sanctum.get("roster", [])
	var roster: Array = roster_v if roster_v is Array else []
	var drawn: Array = WeavingRiteService.drawn_echoes(th, roster, save_data, cfg.get("weaving_rite", {}))
	var delta := int(threads_cfg["unravel_morale_delta"])
	for echo_v in roster:
		if echo_v is Dictionary and drawn.has(str((echo_v as Dictionary).get("id", ""))) and delta != 0:
			EmotionService.apply_morale_delta(echo_v, delta, "thread.unravel", logger, t)
	ContinuityService.apply_penalty(save_data, int(threads_cfg["unravel_continuity_penalty"]), "thread.unravel", logger, t)
	threads.erase(tid)
	var entry := _ledger_add(sanctum, th, trigger_id, t, drawn, false)
	logger.info(t, "thread.unravel", "Loose Thread unravelled", entry)
	return entry


static func _ledger_add(sanctum: Dictionary, th: Dictionary, trigger_id: String, t: int, echo_ids: Array, forgiven: bool) -> Dictionary:
	var ledger_v: Variant = sanctum.get("unravel_ledger", [])
	var ledger: Array = ledger_v if ledger_v is Array else []
	var entry := {
		"thread_id": str(th.get("id", "")), "virtue": str(th.get("virtue", "")),
		"quality_tier": str(th.get("quality_tier", "")), "arrived_seq": int(th.get("arrived_seq", -1)),
		"trigger_id": trigger_id, "t": t, "echo_ids": echo_ids, "forgiven": forgiven,
	}
	ledger.append(entry)
	sanctum["unravel_ledger"] = ledger
	return entry


## Derive weighted quality float (0.0–1.0) from segments Array.
## clean=weight 1.0, compromised=0.5, broken=0.1 (from cfg.quality_tiers[tier].weight).
static func _derive_quality(segments: Array, cfg: Dictionary) -> float:
	if segments.is_empty():
		return 0.0
	var quality_tiers_v: Variant = cfg.get("quality_tiers", {})
	var quality_tiers: Dictionary = quality_tiers_v if quality_tiers_v is Dictionary else {}
	var total: float = 0.0
	for seg_v in segments:
		var seg: Dictionary = seg_v if seg_v is Dictionary else {}
		var tier := str(seg.get("quality_tier", "broken"))
		var tier_cfg_v: Variant = quality_tiers.get(tier, {})
		var tier_cfg: Dictionary = tier_cfg_v if tier_cfg_v is Dictionary else {}
		total += float(tier_cfg.get("weight", 0.1))
	return minf(1.0, total / float(segments.size()))


## Map recovery segments to a player-facing band label: "strong" / "compromised" / "weak".
## Used by FlowStageMapState for the Recovery Cord display.
static func get_recovery_band(segments: Array, cfg: Dictionary) -> String:
	var quality := _derive_quality(segments, cfg)
	var quality_tiers_v: Variant = cfg.get("quality_tiers", {})
	var quality_tiers: Dictionary = quality_tiers_v if quality_tiers_v is Dictionary else {}
	for tier in ["clean", "compromised", "broken"]:
		var tier_cfg_v: Variant = quality_tiers.get(tier, {})
		var tier_cfg: Dictionary = tier_cfg_v if tier_cfg_v is Dictionary else {}
		if quality >= float(tier_cfg.get("min_quality", 0.0)):
			match tier:
				"clean":       return "strong"
				"compromised": return "compromised"
				_:             return "weak"
	return "weak"


## Resolve Thread count from weighted quality float.
## GDD §14.4 guarantees ≥1 for any completed Realm — "one": 0.00 threshold handles this;
## callers additionally apply max(1, result) as a code-level safety floor.
static func _resolve_count(quality: float, thresholds: Dictionary) -> int:
	if quality >= float(thresholds.get("three", 0.75)): return 3
	if quality >= float(thresholds.get("two",   0.40)): return 2
	if quality >= float(thresholds.get("one",   0.00)): return 1
	return 0


## Resolve quality tier label from derived float.
static func _resolve_tier(quality: float, tiers: Dictionary) -> String:
	for tier in ["clean", "compromised", "broken"]:
		var tier_cfg_v: Variant = tiers.get(tier, {})
		var tier_cfg: Dictionary = tier_cfg_v if tier_cfg_v is Dictionary else {}
		if quality >= float(tier_cfg.get("min_quality", 0.0)):
			return tier
	return "broken"


## Generate unique Thread ID. On collision appends ".r<k>", k from run_index up to the first free id.
static func _gen_thread_id(realm_id: String, index: int, run_index: int, existing: Dictionary) -> String:
	var base_id := "thread." + realm_id + "." + str(index)
	if not existing.has(base_id):
		return base_id
	var k := run_index
	while existing.has(base_id + ".r" + str(k)):
		k += 1
	return base_id + ".r" + str(k)
