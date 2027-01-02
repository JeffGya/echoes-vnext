class_name RealmService

extends RefCounted

const StageExploreModelScript := preload("res://core/realms/StageExploreModel.gd")  # V2-STAGE-001

# REALM-001: Single choke point for realm creation and access.
# All realm mutations go through this service — mirrors EconomyService style.
# Realm models are stored in save_data["realms"] keyed by realm_id.


# Get or create a RealmModel for the given realm_id.
#
# Three cases:
#   1. Not yet in save_data     → first ever selection; create fresh model (run_count=0)
#   2. Status "active"          → player returning; return cached model unchanged
#   3. Status "completed"       → re-run; create fresh model with incremented run_count
#
# Sets save_request on ctx in all creation cases.
#
# V2-INFRA-003 Phase 8C: `cfg_overrides` is applied ON TOP of the `data.realms[realm_id]` config
# entry before anything reads it. Default `{}` means every pre-existing caller is byte-identical.
# Its one production user is OpeningRealmService, which passes `{"virtue": <starter virtue>}` so
# the prologue Realm is generated around the fragment the player actually chose — a value that
# cannot live in realms.json because it differs per campaign.
## `replay_choice` counts only for a completed Realm: REPLAY_HARDER, otherwise it is played as it was.
static func get_or_create(realm_id: String, ctx: FlowContext, t: int, cfg_overrides: Dictionary = {},
		replay_choice: String = "") -> Dictionary:
	# Ensure realms dict exists
	if not ctx.save_data.has("realms") or typeof(ctx.save_data["realms"]) != TYPE_DICTIONARY:
		ctx.save_data["realms"] = {}

	var save_realms: Dictionary = ctx.save_data["realms"]

	# Case 2: already active — return cached
	if save_realms.has(realm_id):
		var existing_v: Variant = save_realms[realm_id]
		var existing: Dictionary = existing_v if existing_v is Dictionary else {}
		if existing.get("status", "") == RealmModel.STATUS_ACTIVE:
			return existing

	# Load realm config
	var realms_cfg: Dictionary = ctx.config_service.get_realms()
	var data_v: Variant = realms_cfg.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	var realms_v: Variant = data.get("realms", {})
	var realms_map: Dictionary = realms_v if realms_v is Dictionary else {}

	if not realms_map.has(realm_id):
		ctx.logger.warn(t, "realm.create.fail", "Realm id not found in config", { "realm_id": realm_id })
		return {}

	var cfg_v: Variant = realms_map[realm_id]
	var cfg: Dictionary = cfg_v if cfg_v is Dictionary else {}
	if not cfg_overrides.is_empty():
		cfg = cfg.duplicate(true)
		for _ov_key in cfg_overrides:
			cfg[_ov_key] = cfg_overrides[_ov_key]

	var seed_namespace := str(cfg.get("seed_namespace", "campaign.realm." + realm_id))
	var stage_min   := int(cfg.get("stage_count_min", 3))
	var stage_max   := int(cfg.get("stage_count_max", 5))
	var obj_min     := int(cfg.get("obj_count_min", 1))
	var obj_max     := int(cfg.get("obj_count_max", 2))

	# V2-STAGE-001/002: exploration map + objective config (passed to RealmGenerator)
	var explore_cfg := {
		"sit_count_min":   int(cfg.get("sit_count_min",   4)),
		"sit_count_max":   int(cfg.get("sit_count_max",   6)),
		"map_width_min":   int(cfg.get("map_width_min",   StageExploreModelScript.MIN_WIDTH)),
		"map_width_max":   int(cfg.get("map_width_max",   45)),
		"map_height_min":  int(cfg.get("map_height_min",  StageExploreModelScript.MIN_HEIGHT)),
		"map_height_max":  int(cfg.get("map_height_max",  40)),
	}
	# V2-STAGE-002: realm-level objective pool override (from realms.json)
	var realm_obj_pool_v: Variant = cfg.get("objective_pool", null)
	if realm_obj_pool_v is Array:
		explore_cfg["objective_pool"] = realm_obj_pool_v as Array

	# V2-STAGE-002: balance.json data.stages block (foundation_objective_pool fallback)
	# V2-STAGE-003: contact config + realm identifiers for NPC contact generation
	var stages_cfg: Dictionary = {}
	var contact_cfg: Dictionary = {}
	if ctx.config_service != null and ctx.config_service.has_method("get_balance"):
		var bal_data_v: Variant = ctx.config_service.get_balance().get("data", {})
		var bal_data: Dictionary = bal_data_v if bal_data_v is Dictionary else {}
		var stages_cfg_v: Variant = bal_data.get("stages", {})
		stages_cfg = stages_cfg_v if stages_cfg_v is Dictionary else {}
		var contact_bal_v: Variant = bal_data.get("contact", {})
		contact_cfg = contact_bal_v if contact_bal_v is Dictionary else {}
	# Inject realm identity so contact RNG paths and name pools are realm-keyed
	contact_cfg["realm_id"]      = realm_id
	contact_cfg["realm_virtue"]  = str(cfg.get("virtue", ""))

	# Determine run_count (0 for new, old+1 for re-run)
	var run_count := 0
	var old_position := -1
	var first_position := -1
	var top_position := -1
	var mode := ""
	if save_realms.has(realm_id):
		var old_v: Variant = save_realms[realm_id]
		var old: Dictionary = old_v if old_v is Dictionary else {}
		run_count = int(old.get("run_count", 0)) + 1
		old_position = int(old.get("difficulty_position", -1))
		if old_position < 0:
			old_position = compute_position(save_realms, realm_id)
		first_position = int(old.get("first_position", -1))
		if first_position < 0:
			first_position = old_position
		top_position = maxi(int(old.get("top_position", -1)), old_position)
		mode = REPLAY_HARDER if replay_choice == REPLAY_HARDER else REPLAY_AS_IT_WAS

	# Derive deterministic realm seed (unique per run_count)
	var seed_path := seed_namespace + ".run." + str(run_count)
	var realm_seed: int = ctx.campaign_seed.derive(seed_path)

	# Pick stage_count deterministically from range
	var stage_rng := CampaignSeed.get_rng_from(realm_seed, "stage_count")
	var stage_count := stage_rng.randi_range(stage_min, stage_max)

	# Compute run_index: how many realms have ever been started (not_started excluded)
	var run_index := _count_started_realms(save_realms)

	# Build model
	var model := RealmModel.make(
		realm_id,
		str(cfg.get("name", realm_id)),
		str(cfg.get("virtue", "")),
		str(cfg.get("description", "")),
		realm_seed,
		stage_count,
		run_index,
		run_count
	)
	# Before the model is stored, and never again: the position of a Realm in progress must not move.
	# As it was: the position of the first visit. Harder: above the hardest version completed here.
	var position := compute_position(save_realms, realm_id)
	if mode == REPLAY_AS_IT_WAS:
		position = first_position
	elif mode == REPLAY_HARDER:
		position = mini(MAX_DIFFICULTY_POSITION, top_position + int(_replay_cfg(ctx).get("harder_positions", 0)))
	model["difficulty_position"] = position
	model["replay_mode"] = mode
	model["first_position"] = first_position if first_position >= 0 else position
	model["top_position"] = top_position

	# Generate deterministic stages and wire them into the model
	# V2-STAGE-001/002: pass explore_cfg + stages_cfg for map and objective pool config
	# V2-STAGE-003: pass contact_cfg so NPC situations get contact dicts generated
	# V2-STAGE-004 Phase 2: pass realm cfg (carries `virtue` + optional `terrain_signature`
	# override) so RealmGenerator resolves this realm's landscape signature.
	var stages := RealmGenerator.generate(realm_seed, stage_count, obj_min, obj_max, explore_cfg, stages_cfg, contact_cfg, cfg, _count_completed_realms(save_realms, realm_id))
	model["stages"] = stages

	# Store in save_data
	ctx.save_data["realms"][realm_id] = model

	# Log creation — includes full stage_types + stage_seeds for run reconstruction
	ctx.logger.info(t, "realm.created", "Realm model created", {
		"realm_id":    realm_id,
		"virtue":      model["virtue"],
		"seed":        realm_seed,
		"stage_count": stage_count,
		"run_index":   run_index,
		"run_count":   run_count,
		"stage_types": stages.map(func(s: Dictionary) -> String: return str(s.get("type", ""))),
		"stage_seeds": stages.map(func(s: Dictionary) -> int:    return int(s.get("seed", 0))),
	})

	# Trigger save flush
	ctx.request_save("realm_create")

	return model


# Returns the active realm model (the one with status "active"), or {}.
static func get_active(ctx: FlowContext) -> Dictionary:
	var realms_v: Variant = ctx.save_data.get("realms", {})
	var realms: Dictionary = realms_v if realms_v is Dictionary else {}
	var model_v: Variant = realms.get(ctx.realm_id, {})
	return model_v if model_v is Dictionary else {}


## The live stage record selected by the flow, or {}. Inventory uses the Realm's saved stage number separately.
static func selected_stage(ctx: FlowContext) -> Dictionary:
	return stage_by_index(get_active(ctx), stage_index_from_id(ctx.stage_id))


## The number at the end of a stage ID such as "stage.2" or "realm.01.stage.2".
static func stage_index_from_id(stage_id: String) -> int:
	if stage_id.contains("."):
		var parts := stage_id.split(".")
		return int(parts[parts.size() - 1])
	return 0


## The first live record with the requested stored index, or {}. List position can differ from the index.
static func stage_by_index(realm_model: Dictionary, index: int) -> Dictionary:
	var stages_v: Variant = realm_model.get("stages", [])
	var stages: Array = stages_v if stages_v is Array else []
	for s_v in stages:
		var s: Dictionary = s_v if s_v is Dictionary else {}
		if int(s.get("index", -1)) == index:
			return s
	return {}


## Replace the matching entry in the active Realm by the supplied record's index. The caller requests the save.
static func write_stage_back(ctx: FlowContext, stage: Dictionary) -> void:
	var stage_index := int(stage.get("index", -1))
	if stage_index < 0:
		return
	var stages_v: Variant = ctx.save_data.get("realms", {}).get(ctx.realm_id, {}).get("stages", [])
	if not (stages_v is Array):
		return
	var stages: Array = stages_v
	for i in range(stages.size()):
		var s_v: Variant = stages[i]
		if s_v is Dictionary and int((s_v as Dictionary).get("index", -1)) == stage_index:
			stages[i] = stage
			return


# Compute per-realm locked status for the realm select snapshot.
#
# Returns a Dictionary keyed by realm_id → bool is_locked.
# Lock rule: while any realm has status "active", every realm that is not active is locked.
# Config-level locked:true is a hard lock regardless of runtime state.
#
# realm_cfg_list: Array of realm config dicts (each has "id", "locked" etc.)
# save_realms:    save_data["realms"] dict
static func compute_runtime_locks(realm_cfg_list: Array, save_realms: Dictionary) -> Dictionary:
	# Check if any realm is currently active.
	# PHASE 8C: the prologue Realm does not participate in the one-active-Realm lock. Normal
	# Realms are gated during the prologue by `onboarding.opening_realm_status` (see
	# OpeningRealmService), not by this lock, and letting an active prologue set `any_active`
	# would leave every normal Realm reading "locked" for a reason the card cannot explain.
	var any_active := false
	for rid in save_realms:
		if is_prologue_run(str(rid)):
			continue
		var rm_v: Variant = save_realms[rid]
		var rm: Dictionary = rm_v if rm_v is Dictionary else {}
		if rm.get("status", "") == RealmModel.STATUS_ACTIVE:
			any_active = true
			break

	var locks: Dictionary = {}
	for cfg_v in realm_cfg_list:
		var cfg: Dictionary = cfg_v if cfg_v is Dictionary else {}
		var rid := str(cfg.get("id", ""))
		if rid.is_empty():
			continue

		# Hard lock from config
		if cfg.get("locked", false):
			locks[rid] = true
			continue

		# Runtime lock: not active while another is, completed Realms included
		var saved_v: Variant = save_realms.get(rid, {})
		var saved: Dictionary = saved_v if saved_v is Dictionary else {}
		var status := str(saved.get("status", RealmModel.STATUS_NOT_STARTED))

		locks[rid] = any_active and status != RealmModel.STATUS_ACTIVE

	return locks


## The lock table for the Realms in `realm_order`. Realm Select cards and selection both read it.
## `cfg_data` is the `data` block of the Realm config.
static func locks_for_config(cfg_data: Dictionary, save_realms: Dictionary) -> Dictionary:
	var order_v: Variant = cfg_data.get("realm_order", [])
	var map_v: Variant = cfg_data.get("realms", {})
	var realms_map: Dictionary = map_v if map_v is Dictionary else {}
	var realm_cfg_list: Array = []
	for rid in (order_v if order_v is Array else []):
		if realms_map.has(rid):
			realm_cfg_list.append(realms_map[rid])
	return compute_runtime_locks(realm_cfg_list, save_realms)


# REALM-004: Increment current_stage_index for the active realm.
#
# On success:  returns the mutated model dict.
# On complete: marks realm is_completed=true, status="completed".
# Guards:      returns {} if no active model, and {} if the realm is ALREADY completed.
# Always:      sets save_request = true on any mutation.
#
# Register D40: the already-completed guard used to return the model. Its caller reads
# `is_completed` off the returned dict as the trigger to crystallize Threads, so the guard
# handed back a second reason to mint and duplicated Threads in Continuity. An empty dict is
# the one return value that says "this call advanced nothing", which is exactly what both
# guard branches mean. Callers must therefore test the RETURNED dict, never re-read the model
# from save data, to decide whether a realm completed on THIS call.
static func advance_stage(ctx: FlowContext, t: int) -> Dictionary:
	var model := get_active(ctx)
	if model.is_empty():
		ctx.logger.warn(t, "realm.stage.advance.fail", "advance_stage called but no active realm found", {
			"realm_id": ctx.realm_id,
		})
		return {}

	# Idempotency guard — already completed (register D40: return {}, not the model)
	if bool(model.get("is_completed", false)):
		ctx.logger.warn(t, "realm.stage.advance.skip", "Realm already completed — skipping advance", {
			"realm_id": ctx.realm_id,
		})
		return {}

	var current_index := int(model.get("current_stage_index", 0))
	var stage_count   := int(model.get("stage_count", 1))
	var new_index     := current_index + 1

	# Write incremented index
	ctx.save_data["realms"][ctx.realm_id]["current_stage_index"] = new_index

	var stages_remaining := stage_count - new_index

	# Realm complete?
	if new_index >= stage_count:
		ctx.save_data["realms"][ctx.realm_id]["is_completed"] = true
		ctx.save_data["realms"][ctx.realm_id]["status"]       = RealmModel.STATUS_COMPLETED
		ctx.logger.info(t, "realm.complete", "Realm marked complete", {
			"realm_id":    ctx.realm_id,
			"stage_count": stage_count,
		})

	# Always log the advance
	ctx.logger.info(t, "realm.stage.advanced", "Stage index advanced", {
		"realm_id":        ctx.realm_id,
		"new_index":       new_index,
		"stages_remaining": stages_remaining,
	})

	# Trigger save flush
	ctx.request_save("realm.stage_advance")

	return ctx.save_data["realms"][ctx.realm_id]


## V2-WEAVE-001: Append a quality segment to the active realm's recovery track.
## Call BEFORE advance_stage() so current_stage_index still reflects the stage just completed.
## combat_grade: "S"/"A"/"B"/"C"/"D"/"F" from RewardCalc._compute_rank().
## thread_cfg: data.threads block from balance.json.
##
## ONE SEGMENT PER STAGE (V2-INFRA-003, defect D84). The recovery track is a STAGE-cadence
## record — every entry is keyed by `stage_index` and ThreadService counts the entries — so a
## second segment for a stage the realm already has would inflate that realm's recovery. The
## already-recorded stage_index IS the receipt: no new save key is needed, and it is the same
## "read the stamp, return early" shape as StageSettlementService's settlement_receipt.
## This is what makes the call safe from the two call sites it now has: the dispatch that ends
## the stage-clearing fight (so the Resolve card can report the segment) and flow.complete_stage
## (which still owns the no-encounter path).
static func contribute_segment(ctx: FlowContext, combat_grade: String, thread_cfg: Dictionary, t: int) -> void:
	var model := get_active(ctx)
	if model.is_empty() or bool(model.get("is_completed", false)):
		return

	var grade_map_v: Variant = thread_cfg.get("segment_quality_by_grade", {})
	var grade_map: Dictionary = grade_map_v if grade_map_v is Dictionary else {}
	var quality_tier: String = str(grade_map.get(combat_grade, "broken"))

	var segments_v: Variant = ctx.save_data["realms"][ctx.realm_id].get("realm_recovery_segments", [])
	var segments: Array = segments_v if segments_v is Array else []
	var stage_index := int(model.get("current_stage_index", 0))

	for seg_v in segments:
		if seg_v is Dictionary and int((seg_v as Dictionary).get("stage_index", -1)) == stage_index:
			ctx.logger.debug(t, "realm.recovery.segment.already", "Segment already contributed for this stage", {
				"realm_id":    ctx.realm_id,
				"stage_index": stage_index,
			})
			return

	segments.append({ "stage_index": stage_index, "quality_tier": quality_tier })
	ctx.save_data["realms"][ctx.realm_id]["realm_recovery_segments"] = segments

	ctx.logger.info(t, "realm.recovery.segment", "Recovery segment contributed", {
		"realm_id":    ctx.realm_id,
		"stage_index": stage_index,
		"grade":       combat_grade,
		"tier":        quality_tier,
	})


## V2-INFRA-003 Phase 8 (defect D82): is this `save_data["realms"]` entry a REALM RUN?
##
## `save_data["realms"]` is not homogeneous. Alongside the RealmModel dicts written by
## `RealmModel.make()` it also holds synthetic **segment containers** that were never played —
## today exactly one, `prologue.first`, written by
## `KeeperIntroService._grant_first_thread_via_thread_service()` so `ThreadService` has a realm
## to crystallize the prologue Thread out of. That entry carries four keys (`id`, `virtue`,
## `run_index`, `realm_recovery_segments`) out of `RealmModel.REQUIRED_FIELDS`' thirteen.
##
## The discriminator is the `status` key: `RealmModel.make()` always sets it, and a synthetic
## container never does. Deliberately NOT `RealmModel.validate()` — an older save whose realm
## predates a later-added required field would silently stop counting as a run.
##
## Only `_count_started_realms()` needed this. Every other whole-map scan in `core/` and `ui/`
## tests `status == "active"` (FlowRuntime:107, SanctumSnapshotBuilder:57, FlowVowState:51,
## ConsequencePassService:192, compute_runtime_locks:161, AppRoot:1309) or sums `run_count`
## (VowService:205), and a container fails both by absence. Verified at each site, 2026-08-25.
static func is_realm_run(entry: Dictionary) -> bool:
	return entry.has("status")


## V2-INFRA-003 Phase 8C: the opening Realm of the first session.
##
## THE PROLOGUE NEEDS A SECOND PREDICATE, not `is_realm_run()`. D82's predicate discriminates on
## the `status` key, because `prologue.first` is a synthetic segment CONTAINER that was never
## played. `realm.prologue` is the opposite case: a genuine `RealmModel.make()` run, with stages,
## a seed and a status, that the player really plays — so it passes `is_realm_run()` and must.
## What makes it special is that it is not one of the player's REALMS: it is internal, unnamed,
## absent from `realm_order`, never listed in Realm Select, and it must not count toward anything
## that measures how far into the game the player is.
##
## THE TWO IDS ARE NOT THE SAME AND ARE NOT UNIFIED. `prologue.first` (KeeperIntroService) is the
## Thread container for the keeper intro; `realm.prologue` is the opening Realm run. Each needs a
## different predicate, and a scan that wants to exclude both must apply both — every exclusion
## site below says which it applies and why.
const PROLOGUE_REALM_ID := "realm.prologue"


## The Thread payout of the opening Realm, pinned rather than derived (ThreadService).
const PROLOGUE_THREAD_COUNT := 1


static func is_prologue_run(realm_id: String) -> bool:
	return realm_id == PROLOGUE_REALM_ID


## Realms the player has finished. Same exclusions as _count_started_realms (containers and the prologue).
## `exclude_id` is the realm being generated: a re-run does not count itself (Jeff, 2026-12-07).
static func _count_completed_realms(save_realms: Dictionary, exclude_id: String = "") -> int:
	var count := 0
	for rid in save_realms:
		var rm_v: Variant = save_realms[rid]
		var rm: Dictionary = rm_v if rm_v is Dictionary else {}
		if str(rid) != exclude_id and is_realm_run(rm) and not is_prologue_run(str(rid)) and bool(rm.get("is_completed", false)):
			count += 1
	return count


const MAX_DIFFICULTY_POSITION := 10
const REPLAY_AS_IT_WAS := "as_it_was"
const REPLAY_HARDER := "harder"


## "" on a first run. A replay without a saved choice is as it was.
static func replay_mode(model: Dictionary) -> String:
	if int(model.get("run_count", 0)) <= 0:
		return ""
	return REPLAY_HARDER if str(model.get("replay_mode", "")) == REPLAY_HARDER else REPLAY_AS_IT_WAS


## The position of the Realm that the party plays; 0 for the opening Realm and without a Realm.
static func played_position(realm_id: String, save_data: Dictionary) -> int:
	var realms_v: Variant = save_data.get("realms", {})
	if not realms_v is Dictionary:
		return 0
	var model_v: Variant = (realms_v as Dictionary).get(realm_id, {})
	if not model_v is Dictionary or (model_v as Dictionary).is_empty() or is_prologue_run(realm_id):
		return 0
	return difficulty_position(model_v, realms_v)


static func _replay_cfg(ctx: FlowContext) -> Dictionary:
	if ctx.config_service == null:
		return {}
	return ctx.config_service.get_balance().get("data", {}).get("replay", {})


## The difficulty position of a Realm: 1 to 10 = "your nth Realm", 0 = the opening Realm. It counts the OTHER
## Realms that were finished at least once, so the order of the Realms has no effect. A Realm in replay
## (run_count > 0, not completed) still counts as finished.
static func compute_position(save_realms: Dictionary, realm_id: String) -> int:
	if is_prologue_run(realm_id):
		return 0
	return mini(MAX_DIFFICULTY_POSITION, 1 + other_finished_realm_ids(save_realms, realm_id).size())


## The player's Realms other than realm_id that were finished at least once, sorted by id.
static func other_finished_realm_ids(save_realms: Dictionary, realm_id: String) -> Array:
	var out: Array = []
	for rid in save_realms:
		var rm_v: Variant = save_realms[rid]
		var rm: Dictionary = rm_v if rm_v is Dictionary else {}
		if str(rid) == realm_id or not is_realm_run(rm) or is_prologue_run(str(rid)):
			continue
		if bool(rm.get("is_completed", false)) or int(rm.get("run_count", 0)) > 0:
			out.append(str(rid))
	out.sort()
	return out


## The stored position, or the computed one for a model from an older save. Writes nothing.
static func difficulty_position(model: Dictionary, save_realms: Dictionary) -> int:
	var stored := int(model.get("difficulty_position", -1))
	return stored if stored >= 0 else compute_position(save_realms, str(model.get("id", "")))


# Count realms that have ever been started (status != "not_started").
#
# D82 FIX (V2-INFRA-003 Phase 8): non-run entries are skipped. Before this, `prologue.first`
# read `""` for its absent `status`, `"" != "not_started"` passed, and every player who
# finished the keeper intro entered their FIRST real Realm with `run_index = 1` instead of 0 —
# inflating the realm XP multiplier (`ProgressionService.get_realm_xp_multiplier`).
## PHASE 8C: the prologue Realm is excluded too. It is a real run (so `is_realm_run()` passes it)
## but it is not one of the player's Realms, and counting it would put every player's FIRST real
## Realm on `run_index = 1` — reintroducing exactly the reward inflation D82 removed, by a
## different door. Both exclusions are needed: `is_realm_run()` for `prologue.first`,
## `is_prologue_run()` for `realm.prologue`.
static func _count_started_realms(save_realms: Dictionary) -> int:
	var count := 0
	for rid in save_realms:
		var rm_v: Variant = save_realms[rid]
		var rm: Dictionary = rm_v if rm_v is Dictionary else {}
		if not is_realm_run(rm):
			continue
		if is_prologue_run(str(rid)):
			continue
		if rm.get("status", "") != RealmModel.STATUS_NOT_STARTED:
			count += 1
	return count
