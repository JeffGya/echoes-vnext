# res://core/economy/StageSettlementService.gd
# V2-INFRA-003 Phase 8 — the STAGE-CADENCE settlement (defects D05 / D36 / D77).
#
# WHY THIS FILE EXISTS
# --------------------
# `FlowEncounterState.build_final_snapshot()` used to pay the whole reward at every combat end:
# the stage's summed objective weights, a realm-virtue bonus (removed, D-40), and the stage-clear
# Storyweight. Stage-cadence payouts, fired once per ENCOUNTER, inside a snapshot builder,
# in a dispatch that never advances the stage. That produced D77 (every combat situation in a
# stage paid another full stage reward; a defeat paid a 25% consolation without limit) and D36
# (quit at the Resolve screen and the money is banked while the stage stays "current"), and its
# mirror image D05 (finish a stage WITHOUT a fight and you are paid nothing at all).
#
# The three payouts now land here, once per stage, in the `flow.complete_stage` dispatch, ahead
# of `RealmService.advance_stage()`. Payment and stage advance are one dispatch and one flush,
# so there is no window to quit inside. And because this path does not care whether an encounter
# happened, a stage completed without combat is paid — D05's "receives no reward" half.
#
# CONTRACT (the WeaveController/EmotionConsequenceService service contract):
#   - Typed RefCounted. Explicit typed dependencies at construction. No autoloads, no service
#     locator, no reaching back into FlowRuntime.
#   - No `flow_machine` reference — cannot transition or refresh a snapshot.
#   - Never calls SaveService directly, and never calls a controller. Saves are requested
#     through `flow_ctx.request_save(reason)`.
#   - No UI or scene-tree reference.
#
# PLACED IN core/economy/ beside EconomyService.gd and RewardCalc.gd, the two things it
# orchestrates — the "a service wrapping a domain class lives beside that class" rule
# (VowConsequenceService beside VowService). It is NOT part of EconomySettlementService.gd next
# door: that file settles the OFFLINE ASE CLOCK (last_settle_unix, accrual, institution tick).
# Same English word, unrelated mechanic; fusing them would give one class two clocks.
#
# IDEMPOTENCY
# -----------
# One stamp per stage: `save_data.realms[realm].stages[i].settlement_receipt`, the shape
# SaveService's repair pass already defaults to `{}`
# (core/save/SaveService.gd:1218-1224) — `{ version, result_id, settled, outcome, settled_t }`.
# `settled == true` means this stage has paid; `settle()` then returns `{}` and mutates nothing.
# The precedent is `onboarding.first_trial_rewards_granted`
# (core/onboarding/KeeperIntroService.gd:140-153): read the flag, return early, otherwise pay
# and set it in the same call.
#
# THE FRESH-STAGE GAP. A stage generated at runtime by RealmGenerator has no
# `settlement_receipt` key at all until the next save repair pass runs over it. That is handled
# by reading the receipt with a `{}` default and treating a missing/!settled receipt as
# unsettled, then WRITING the full receipt onto the stage dict here. The repair pass only ever
# adds `{}` where the key is absent (it never overwrites a populated one — pinned by
# tests/SaveBridgeTests.gd:394-431), so a receipt written here survives it.
#
# NOT SETTLED HERE: the defeat consolation (paid at the fight by
# `EconomyService.reward_encounter_complete()`) and per-kill Storyweight (mid-combat kill-XP path).

class_name StageSettlementService
extends RefCounted

const StageBondInterruptScript := preload("res://core/realms/StageBondInterrupt.gd")

const RECEIPT_VERSION: int = 1

var flow_ctx: FlowContext
var config_service: ConfigService
var econ: EconomyService
var logger: StructuredLogger


func _init(
	_flow_ctx: FlowContext,
	_config_service: ConfigService,
	_econ: EconomyService,
	_logger: StructuredLogger
) -> void:
	flow_ctx = _flow_ctx
	config_service = _config_service
	econ = _econ
	logger = _logger


## Settle the stage the party has just completed.
##
## Returns the payout dict `{ ase_awarded, ekwan_awarded, breakdown, xp_events, items }` on the one
## call that pays, and `{}` on every later call for the same stage (already settled), on a
## stage that cannot be located, and when `stage_cleared` is false.
##
## stage_cleared — false only if this is somehow reached after a defeat. The Resolve screen
##   offers `flow.complete_stage` on victory only (EncounterSnapshotBuilder._build_resolve_actions
##   :498-504 gives a defeat nothing but `flow.go_state` to SANCTUM), so this is a guard, not a
##   live branch. A stage the party did not clear pays nothing and stamps nothing.
##
## MUST be called while `flow_ctx.encounter_ctx` is still non-null on the combat path: the
## Storyweight virtue multiplier reads each echo's action log off it. `handle_complete_stage()`
## calls this before it nulls the context.
func settle(stage_cleared: bool, t: int) -> Dictionary:
	if not stage_cleared:
		return {}
	if flow_ctx.realm_id.is_empty() or flow_ctx.stage_id.is_empty():
		return {}

	var realm_model: Dictionary = RealmService.get_active(flow_ctx)
	if realm_model.is_empty():
		return {}

	var stage_index := RealmService.stage_index_from_id(flow_ctx.stage_id)
	var stage_ref := RealmService.stage_by_index(realm_model, stage_index)
	if stage_ref.is_empty():
		return {}

	# --- idempotency stamp -------------------------------------------------
	var receipt_v: Variant = stage_ref.get("settlement_receipt", {})
	var receipt: Dictionary = receipt_v if receipt_v is Dictionary else {}
	if bool(receipt.get("settled", false)):
		if logger != null:
			logger.info(t, "economy.stage.already_settled", "Stage already settled — no payout", {
				"realm_id":    flow_ctx.realm_id,
				"stage_index": stage_index,
				"result_id":   str(receipt.get("result_id", "")),
			})
		return {}

	# --- the stage-cadence Ase/Ekwan ---------------------------------------
	EarningsService.ensure_objective_rows(stage_ref, ConfigService.get_rewards_cfg(config_service), logger, t)
	var plan := _plan(realm_model, stage_ref, stage_index, logger, t)
	var base: int = plan["base"]
	# The preview never logs this.
	if logger != null:
		logger.info(t, "economy.stage.reward", "Stage reward inputs", {
			"stage_index": stage_index, "base": base,
			"realm_scale": plan["realm_scale"], "replay_factor": plan["replay_factor"] })

	var payout: Dictionary = econ.settle_stage_complete(
		base, plan["realm_scale"], plan["replay_factor"], logger, t,
		plan["counts"], plan["ekwan_base"], plan["echo_home"],
		plan["settled_ase"], plan["settled_ekwan"], plan["sources"], plan["rescue_lost"]
	)
	flow_ctx.request_save("stage.reward")

	# --- the item rows: banked in row order. Carried entries stay where they are and are not rolled here.
	var items := _bank_item_rows(stage_ref, t)

	# --- the stage-cadence Storyweight -------------------------------------
	var xp_events := _award_stage_clear_xp(realm_model, stage_index, t)
	if not xp_events.is_empty():
		flow_ctx.request_save("progression.xp")

	# --- stamp --------------------------------------------------------------
	InventoryRules.clear_path_marks(stage_ref)
	stage_ref["settlement_receipt"] = {
		"version":   RECEIPT_VERSION,
		"result_id": "%s.stage.%d" % [flow_ctx.realm_id, stage_index],
		"settled":   true,
		"outcome":   "cleared",
		"settled_t": t,
	}

	if logger != null:
		logger.info(t, "economy.stage.settled", "Stage settled", {
			"realm_id":      flow_ctx.realm_id,
			"stage_index":   stage_index,
			"base_reward":   base,
			"ase_awarded":   int(payout.get("ase_awarded", 0)),
			"ekwan_awarded": int(payout.get("ekwan_awarded", 0)),
			"xp_events":     xp_events.size(),
		})

	payout["xp_events"] = xp_events
	payout["items"] = items
	return payout


## Path end: every open item row goes to intake (`pack_only`: the pack, D-49) in row order and is marked settled with share 100.
## Carried entries stay in the pack (D-42). No draw. The receipt written by `settle` is the
## exactly-once stamp; the row marks stop a second pass inside the same stage record. Returns the `_item_report`.
func _bank_item_rows(stage_ref: Dictionary, t: int) -> Dictionary:
	var rows: Array = EarningsService.open_item_rows(stage_ref)
	var report := _bank_rows(flow_ctx.save_data, ConfigService.get_inventory_cfg(config_service), rows, logger, t)
	if logger != null and not rows.is_empty():
		logger.info(t, "economy.stage.items", "Path end banked the item rows", {
			"stage_id": flow_ctx.stage_id, "rows": rows.size(),
			"kept": int(report["kept_count"]), "lost": int(report["lost_count"]) })
	return report


## The one path-end bank loop. `settle()` runs it on the live save and rows; `preview()` runs it on copies, so
## the card shows what the payout does. Carried entries have no report row: the
## report lists only item rows (what the party gathered on the path). `logger` may be null.
static func _bank_rows(save: Dictionary, inv_cfg: Dictionary, rows: Array,
		log: StructuredLogger, t: int) -> Dictionary:
	var report := _item_report()
	var other := _other_open_rows(save, rows)
	for i in rows.size():
		# `later_rows` = open rows still to settle after this one, here and in every other stage and Realm: each
		# owns one pack slot a stack find must not use.
		_settle_item_row(save, inv_cfg, rows[i], true, "", other + rows.size() - i - 1, report, log, t)
	_finish_report(report)
	return report


# ---------------------------------------------------------------------------
# Preview
# ---------------------------------------------------------------------------

## What `settle()` would pay for the current stage, without paying it. Pure and read-only: no
## RNG, no save write, no log, no receipt. It reads the same `_plan()` and the same
## `EconomyService.stage_payout_rows()` that `settle()` pays from, so the two cannot drift.
## Earnings settled at a return home are not in it (D-105).
## Returns { rows: Array, ase: int, ekwan: int } (rows are Ase only), or {} when the stage
## cannot be located or is already settled. `items` ({ kept, lost }, see `card_items`) is added only when the
## path-end bank would keep or lose an item row. It comes from `_bank_rows` run on deep copies of the save and
## of the open item rows, with no logger, so the real save, the rows and `next_seq` do not change.
## A held piece has no row in it (see `_bank_rows`).
func preview() -> Dictionary:
	if flow_ctx.realm_id.is_empty() or flow_ctx.stage_id.is_empty():
		return {}
	var realm_model: Dictionary = RealmService.get_active(flow_ctx)
	if realm_model.is_empty():
		return {}
	var stage_index := RealmService.stage_index_from_id(flow_ctx.stage_id)
	var stage_ref := RealmService.stage_by_index(realm_model, stage_index)
	if stage_ref.is_empty():
		return {}
	var receipt_v: Variant = stage_ref.get("settlement_receipt", {})
	if receipt_v is Dictionary and bool((receipt_v as Dictionary).get("settled", false)):
		return {}
	var plan := _plan(realm_model, stage_ref, stage_index, null, 0)
	var rows := EconomyService.stage_payout_rows(
		plan["base"], plan["realm_scale"], plan["replay_factor"], plan["counts"],
		plan["ekwan_base"], plan["echo_home"], plan["settled_ase"], plan["settled_ekwan"], plan["sources"], plan["rescue_lost"])
	var out := { "rows": rows["breakdown"], "ase": rows["ase"], "ekwan": rows["ekwan"] }
	var open_rows: Array = EarningsService.open_item_rows(stage_ref).duplicate(true)
	if not open_rows.is_empty():
		var report := _bank_rows(flow_ctx.save_data.duplicate(true),
			ConfigService.get_inventory_cfg(config_service), open_rows, null, 0)
		var items := card_items(report)
		if not items.is_empty():
			out["items"] = items
	return out


## Rebuilds the stage payout and `items` blocks of a win card `data` that carries them, from a fresh `preview()`.
## A pickup event adds and loses item rows after the card was built, so the card must be read again at its end.
## No-op on a card without `stage_payout_rows` and when the preview is empty (stage gone or settled).
static func refresh_card(flow_ctx: FlowContext, data: Dictionary) -> void:
	if not data.has("stage_payout_rows"):
		return
	var p := StageSettlementService.new(flow_ctx, flow_ctx.config_service, null, null).preview()
	if p.is_empty():
		return
	ResolveSnapshotBuilder.add_stage_payout(data, p["rows"], int(p["ase"]), int(p["ekwan"]))
	data.erase("items")
	ResolveSnapshotBuilder.add_items(data, p.get("items", {}))


## The inputs of the stage payout, shared by `settle()` and `preview()`. Pure apart from the
## unknown-type log inside `RewardCalc.realm_scale` and friends (only when `log` is given). The base and
## Ekwan come from the unsettled earnings rows (D-105); the counts still include settled objectives.
func _plan(realm_model: Dictionary, stage_ref: Dictionary, stage_index: int,
		log: StructuredLogger, t: int) -> Dictionary:
	var reward_cfg := ConfigService.get_rewards_cfg(config_service)
	var objectives_v: Variant = stage_ref.get("objectives", [])
	var objectives: Array = objectives_v if objectives_v is Array else []
	var packs := EarningsService.plan(stage_ref, reward_cfg)

	return {
		"base":           int(packs["scaled_ase"]),
		"realm_scale":    RewardCalc.realm_scale(RealmService.played_position(flow_ctx.realm_id, flow_ctx.save_data),
			reward_cfg, log, t),
		"replay_factor":  RewardCalc.replay_factor(int(realm_model.get("run_count", 0)), reward_cfg, log, t,
			RealmService.replay_mode(realm_model), ConfigService.get_replay_harder_factor(config_service)),
		"ekwan_base":     int(packs["scaled_ekwan"]),
		"counts":         RewardCalc.objective_counts(objectives, reward_cfg),
		"echo_home":      _echo_home(realm_model, reward_cfg, log, t),
		"settled_ase":    maxi(0, int(stage_ref.get("settled_ase", 0))),
		"settled_ekwan":  maxi(0, int(stage_ref.get("settled_ekwan", 0))),
		"sources":        packs["sources"],
		"rescue_lost":    EarningsService.rescue_lost(stage_ref),
	}


## The Echoes stipend input (D-43 to D-45, D-53). Both branches read the stage death record (D-50),
## so the card preview equals the payout after a reload, when no fight context exists.
func _echo_home(realm_model: Dictionary, reward_cfg: Dictionary,
		log: StructuredLogger, t: int) -> Dictionary:
	var tally: Dictionary
	var ectx: EncounterContext = flow_ctx.encounter_ctx
	if ectx != null:
		var all_lost := ActiveStageService.lost_echo_names_with(flow_ctx, ectx.actors)
		tally = RewardCalc.echo_tally(ectx.actors, all_lost)
		tally["lost"] = all_lost
		var lost_ids := ActiveStageService.lost_echo_ids_with(flow_ctx, ectx.actors)
		# An Echo that is Out is not an actor but counts as home (D-41), unless she fell in this stage. The branch below reads
		# the party, so it counts her already.
		for card: Dictionary in StageBondInterruptScript.benched_out_rows(flow_ctx.save_data, RealmService.selected_stage(flow_ctx), {}, ectx.actors):
			tally["started"] = int(tally["started"]) + 1
			tally["alive"] = int(tally["alive"]) + (0 if lost_ids.has(card["id"]) else 1)
	else:
		var sanctum_v: Variant = flow_ctx.save_data.get("sanctum", {})
		var sanctum: Dictionary = sanctum_v if sanctum_v is Dictionary else {}
		var ids_v: Variant = sanctum.get("active_party_ids", [])
		var ids: Array = ids_v if ids_v is Array else []
		var roster_v: Variant = sanctum.get("roster", [])
		var roster: Array = roster_v if roster_v is Array else []
		var party: Array = []
		for e_v in roster:
			if e_v is Dictionary and ids.has(str((e_v as Dictionary).get("id", ""))):
				party.append({ "faction": "echo", "name": str((e_v as Dictionary).get("name", "")) })
		var stage_lost := ActiveStageService.stage_lost_echo_names(flow_ctx)
		tally = RewardCalc.echo_tally(party, stage_lost)
		tally["lost"] = stage_lost
	var replay := int(realm_model.get("run_count", 0)) > 0
	tally["rate"] = int(RewardCalc.cfg_num(reward_cfg, "echo_home_ase", 0.0, log, t))
	tally["cap"] = int(RewardCalc.cfg_num(reward_cfg,
		"echo_home_cap_replay" if replay else "echo_home_cap", 0.0, log, t))
	tally["replay"] = replay
	return tally


# ---------------------------------------------------------------------------
# Settle on leaving (D-104 to D-106)
# ---------------------------------------------------------------------------

const OUTCOME_NONE := "none"
const OUTCOME_SOME := "some"
const OUTCOME_ALL := "all"
const OUTCOME_NOTHING_NEW := "nothing_new"


## What a return home would settle NOW: the unsettled earnings rows, at the same scale and replay
## factor as the stage payout. Pure and read-only; no roll, no odds.
## `ase`, `ekwan` = the gathered amount before the roll. `ids` = the rows it would mark.
## `nothing_new` = no gathered Ase or Ekwan, no unsettled item row and no held piece in `inventory.pack`
## (so the payer draws no roll). A leave with only held pieces still draws the outcome roll.
## `rows`, `fight_rows`, `found_rows` = how many unsettled rows, and how many of them are fights and found Ase.
## `item_rows` = how many of the unsettled rows hold an item; `held_pieces` = how many pieces sit in the pack.
## `settle_count` = how many leaves already settled this stage.
## Returns { ase, ekwan, overcome, total, ids, nothing_new, settled_ase, settled_ekwan, rows, fight_rows,
## found_rows, item_rows, held_pieces, settle_count }.
static func settle_plan(ctx: FlowContext, cfg_service: ConfigService,
		logger: StructuredLogger = null, t: int = 0) -> Dictionary:
	var plan := { "ase": 0, "ekwan": 0, "overcome": 0, "total": 0, "ids": [],
		"nothing_new": true, "settled_ase": 0, "settled_ekwan": 0, "rows": 0, "fight_rows": 0, "found_rows": 0,
		"item_rows": 0, "held_pieces": 0, "settle_count": 0 }
	if ctx.realm_id.is_empty() or ctx.stage_id.is_empty():
		return plan
	var stage_ref := RealmService.selected_stage(ctx)
	if stage_ref.is_empty():
		return plan
	var reward_cfg := ConfigService.get_rewards_cfg(cfg_service)
	var objectives_v: Variant = stage_ref.get("objectives", [])
	var objectives: Array = objectives_v if objectives_v is Array else []
	var counts := RewardCalc.objective_counts(objectives, reward_cfg)
	plan["overcome"] = int(counts.get("overcome", 0))
	plan["total"] = int(counts.get("total", 0))
	plan["settled_ase"] = maxi(0, int(stage_ref.get("settled_ase", 0)))
	plan["settled_ekwan"] = maxi(0, int(stage_ref.get("settled_ekwan", 0)))
	plan["settle_count"] = maxi(0, int(stage_ref.get("settle_count", 0)))

	var packs := EarningsService.plan(stage_ref, reward_cfg)
	plan["ids"] = packs["ids"]
	plan["rows"] = (packs["ids"] as Array).size()
	plan["fight_rows"] = int(packs["sources"][EarningsService.SOURCE_ENCOUNTER]["rows"])
	plan["found_rows"] = int(packs["sources"][EarningsService.SOURCE_FOUND]["rows"])
	var fx := ActiveStageService.get_payout_factors(ctx, cfg_service, logger, t)
	var k: float = float(fx["realm_scale"]) * float(fx["replay_factor"])
	plan["ase"] = RewardCalc.round_payout(float(packs["scaled_ase"]) * k)
	plan["ekwan"] = RewardCalc.round_payout(float(packs["scaled_ekwan"]) * k)
	plan["item_rows"] = EarningsService.open_item_rows(stage_ref).size()
	plan["held_pieces"] = InventoryService.held_pieces(ctx.save_data).size()
	plan["nothing_new"] = int(plan["ase"]) <= 0 and int(plan["ekwan"]) <= 0 \
		and int(plan["item_rows"]) <= 0 and int(plan["held_pieces"]) <= 0
	return plan


## The roll table from `data.rewards.carry_odds` and `carry_shares`: [{ outcome, share, pct }] in
## config order, `pct` summing to 100. `retention_mul` (Scout) multiplies the weight of every outcome
## whose share is above 0; the renormalisation keeps every share at or below 100%. Returns [] when
## the config is missing or has no weight, and logs it.
static func carry_table(reward_cfg: Dictionary, retention_mul: float,
		logger: StructuredLogger = null, t: int = 0) -> Array:
	var odds_v: Variant = reward_cfg.get("carry_odds", {})
	var shares_v: Variant = reward_cfg.get("carry_shares", {})
	var odds: Dictionary = odds_v if odds_v is Dictionary else {}
	var shares: Dictionary = shares_v if shares_v is Dictionary else {}
	var rows: Array = []
	var total := 0.0
	for key in [OUTCOME_NONE, OUTCOME_SOME, OUTCOME_ALL]:
		var w := RewardCalc.cfg_num(odds, key, 0.0, logger, t)
		var share := clampf(RewardCalc.cfg_num(shares, key, 0.0, logger, t), 0.0, 1.0)
		if share > 0.0:
			w *= maxf(retention_mul, 0.0)
		w = maxf(w, 0.0)
		rows.append({ "outcome": key, "share": share, "weight": w })
		total += w
	if total <= 0.0:
		return []
	var out: Array = []
	for r in rows:
		out.append({ "outcome": r["outcome"], "share": r["share"], "pct": float(r["weight"]) / total * 100.0 })
	return out


## Settles the unsettled earnings rows by ONE roll and pays the result through `econ`
## exactly once (D-104 to D-106). What the roll does not pay is lost. The roll stream is
## `stage.settle.<stage_id>.<run_count>.<settle_count>` and is drawn only when there is something new
## to settle, so nothing new draws nothing and changes nothing. The `settled` mark on each row is
## the re-roll stamp: a cancel, a reload or a retry finds them marked. The caller requests the save and
## calls this only after the escape has succeeded.
## Items follow the same outcome after the roll: "none" loses every entry, "all" carries every entry, "some"
## draws once per entry on `inventory.leave.<stage_id>.<run>.<settle_count>.<row|held>.<id>` (see `_keeps`).
## An entry is an open item row or a held piece. Nothing draws when no entry exists.
## Returns { outcome, ase, ekwan, overcome, total, intel_count, items }; `outcome` is "none", "some", "all" or
## "nothing_new". `items` is { kept, lost, kept_count, lost_count } (see `_item_report`).
static func settle_leave(ctx: FlowContext, cfg_service: ConfigService, econ_service: EconomyService,
		retention_mul: float, reason: String, logger: StructuredLogger, t: int) -> Dictionary:
	var live := RealmService.selected_stage(ctx)
	if not live.is_empty():
		EarningsService.ensure_objective_rows(live, ConfigService.get_rewards_cfg(cfg_service), logger, t)
	var plan := settle_plan(ctx, cfg_service, logger, t)
	var result := { "outcome": OUTCOME_NOTHING_NEW, "ase": 0, "ekwan": 0,
		"overcome": plan["overcome"], "total": plan["total"],
		"intel_count": ActiveStageService.count_revealed_situations(ctx), "items": _item_report() }
	if bool(plan["nothing_new"]):
		return result
	var reward_cfg := ConfigService.get_rewards_cfg(cfg_service)
	# A missing `carry_shares` would still build a table (every share 0) and mark objectives settled
	# with nothing paid, so the parent keys are checked first. Nothing is marked or paid on failure.
	var bad_key := _invalid_carry_key(reward_cfg)
	if not bad_key.is_empty():
		logger.error(t, "economy.settle.config_error", "data.rewards parent key is missing or invalid; nothing settled", {
			"parent_key": "data.rewards." + bad_key, "stage_id": ctx.stage_id,
		})
		return result
	var table := carry_table(reward_cfg, retention_mul, logger, t)
	var realm_model: Dictionary = RealmService.get_active(ctx)
	var stage_ref := RealmService.selected_stage(ctx)
	if table.is_empty() or realm_model.is_empty() or stage_ref.is_empty():
		return result

	var settle_count := maxi(0, int(stage_ref.get("settle_count", 0)))
	var rng := CampaignSeed.get_rng_from(int(realm_model.get("seed", 0)),
		"stage.settle.%s.%d.%d" % [ctx.stage_id, int(realm_model.get("run_count", 0)), settle_count])
	var roll := float(rng.randi_range(0, 99))
	var picked: Dictionary = table[table.size() - 1]
	var cum := 0.0
	for row in table:
		cum += float(row["pct"])
		if roll < cum:
			picked = row
			break

	var share: float = picked["share"]
	var ase := RewardCalc.round_payout(float(plan["ase"]) * share)
	var ekwan := RewardCalc.round_payout(float(plan["ekwan"]) * share)
	if ase > 0:
		econ_service.add_ase(ase, reason, logger, t)
	if ekwan > 0:
		econ_service.add_ekwan(ekwan, reason, logger, t)

	# Item rows are marked by the item path below, never by `mark_settled`.
	var item_row_ids := {}
	for r_v in EarningsService.open_item_rows(stage_ref):
		item_row_ids[str((r_v as Dictionary).get("id", ""))] = true
	var currency_ids: Array = (plan["ids"] as Array).filter(func(id): return not item_row_ids.has(str(id)))
	EarningsService.mark_settled(stage_ref, currency_ids, roundi(share * 100.0))
	result["items"] = _settle_leave_items(ctx, cfg_service, stage_ref, realm_model, picked, settle_count, logger, t)
	stage_ref["settled_ase"] = int(plan["settled_ase"]) + ase
	stage_ref["settled_ekwan"] = int(plan["settled_ekwan"]) + ekwan
	stage_ref["settle_count"] = settle_count + 1

	logger.info(t, "economy.settle.leave", "Leave settled by one roll", {
		"stage_id": ctx.stage_id, "settle_count": settle_count, "roll": int(roll),
		"outcome": picked["outcome"], "share_pct": roundi(share * 100.0), "ase": ase, "ekwan": ekwan,
		"marked_ids": currency_ids.duplicate(),
	})
	result["outcome"] = picked["outcome"]
	result["ase"] = ase
	result["ekwan"] = ekwan
	return result


## Applies the leave outcome to the item entries: open item rows in row order, then held pieces in pack
## order. Held pieces lost leave the pack and get a `held_fates` record; survivors stay in the pack (nothing moves
## between the pack and the Sanctum on its own, D-42). Surviving gathered entries go to intake (mode `pack_only`: they land in the pack, D-49). A held piece that already has a
## record with this settle's token is skipped. Returns the `_item_report`.
static func _settle_leave_items(ctx: FlowContext, cfg_service: ConfigService, stage_ref: Dictionary,
		realm_model: Dictionary, picked: Dictionary, settle_count: int, logger: StructuredLogger, t: int) -> Dictionary:
	var report := _item_report()
	var run_count := int(realm_model.get("run_count", 0))
	var token := "%d.%d" % [run_count, settle_count]
	var rows: Array = EarningsService.open_item_rows(stage_ref)
	var held: Array = InventoryService.held_pieces(ctx.save_data).filter(
		func(p): return not EarningsService.has_held_fate(stage_ref, str((p as Dictionary)["id"]), token))
	if rows.is_empty() and held.is_empty():
		return report
	var outcome := str(picked["outcome"])
	var share_pct := roundi(float(picked["share"]) * 100.0)
	var lost_reason := "leave_none" if outcome == OUTCOME_NONE else "leave_some"
	var seed_v := int(realm_model.get("seed", 0))
	var inv_cfg := ConfigService.get_inventory_cfg(cfg_service)
	var draws := 0

	var held_lost: Array = []
	var held_kept: Array = []
	for p_v in held:
		var p: Dictionary = p_v
		var keep := outcome == OUTCOME_ALL
		if outcome == OUTCOME_SOME:
			keep = _keeps(seed_v, ctx.stage_id, run_count, settle_count, "held", InventoryService.draw_id(p), share_pct)
			draws += 1
		(held_kept if keep else held_lost).append(p)
	var removed := InventoryService.remove_held(ctx.save_data, held_lost.map(func(p): return p["id"]))
	for p_v in removed:
		var p: Dictionary = p_v
		EarningsService.put_held_fate(stage_ref, EarningsService.held_record(p, token, "lost", lost_reason))
		(report["lost"] as Array).append(EarningsService.report_row(
			p, lost_reason, "held", InventoryService.mark_index_of(inv_cfg, str(p["id"])),
			InventoryService.name_of(inv_cfg, str(p["type_id"]))))
	for p_v in held_kept:
		var p: Dictionary = p_v
		EarningsService.put_held_fate(stage_ref, EarningsService.held_record(p, token, "carried", "ok"))
		(report["kept"] as Array).append(EarningsService.report_row(
			p, "ok", "held", InventoryService.mark_index_of(inv_cfg, str(p["id"])),
			InventoryService.name_of(inv_cfg, str(p["type_id"]))))

	var other := _other_open_rows(ctx.save_data, rows)
	for i in rows.size():
		var row: Dictionary = rows[i]
		var keep := outcome == OUTCOME_ALL
		if outcome == OUTCOME_SOME:
			keep = _keeps(seed_v, ctx.stage_id, run_count, settle_count, "row", str(row["id"]), share_pct)
			draws += 1
		_settle_item_row(ctx.save_data, inv_cfg, row, keep, lost_reason, other + rows.size() - i - 1, report, logger, t)
	_finish_report(report)
	logger.info(t, "economy.settle.items", "Leave settled the item entries", {
		"stage_id": ctx.stage_id, "settle_count": settle_count, "outcome": outcome, "share_pct": share_pct,
		"rows": rows.size(), "held": held.size(), "draws": draws,
		"kept": int(report["kept_count"]), "lost": int(report["lost_count"]) })
	return report


## One draw for one item entry. The stream is named by the entry id, never by a list position, so the
## draw does not change when another entry is added, removed or reordered. `kind` is "row" or "held".
static func _keeps(realm_seed: int, stage_id: String, run_count: int, settle_count: int, kind: String,
		id: String, share_pct: int) -> bool:
	var rng := CampaignSeed.get_rng_from(realm_seed,
		"inventory.leave.%s.%d.%d.%s.%s" % [stage_id, run_count, settle_count, kind, id])
	return rng.randi_range(0, 99) < share_pct


## Open item rows of the whole save that are not in `rows` (other stages and Realms). Each owns a pack slot
## (`record_found_items` counts them), so the settlement of `rows` keeps those slots free. Never negative.
static func _other_open_rows(save: Dictionary, rows: Array) -> int:
	return maxi(0, EarningsService.open_item_rows_in_save(save) - rows.size())


## Settles one open item row. `keep` true: each entry goes to intake (`pack_only`: the pack, D-49) and the row is marked settled
## with share 100. `keep` false: each entry is lost for `lost_reason` and the row is marked settled with share 0.
## The entry records `fate` and `reason_key`; a stack surplus lost by intake sets `lost_quantity` and leaves the
## stored quantity in `quantity`. A row whose entry intake lost gets share 0. `later_rows` = the open rows still
## to settle after this one (each owns a pack slot that this row's stack chunks must leave free).
static func _settle_item_row(save: Dictionary, inv_cfg: Dictionary, row: Dictionary, keep: bool,
		lost_reason: String, later_rows: int, report: Dictionary, logger: StructuredLogger, t: int) -> void:
	var row_kept := keep
	for e_v in (row["items"] as Array):
		if not (e_v is Dictionary):
			continue
		var e: Dictionary = e_v
		var reason := lost_reason
		var fate := "lost"
		var mark := -1
		if keep:
			var res := InventoryService.intake(save, inv_cfg, { "type_id": e.get("type_id", ""), "kind": e.get("kind", ""),
				"grade": e.get("grade", ""), "quantity": e.get("quantity", 1), "piece_id": "" },
				InventoryService.MODE_PACK_ONLY, later_rows, logger, t)
			reason = str(res["reason_key"])
			fate = "lost" if str(res["result"]) in ["lost", "rejected"] else "carried"
			if fate == "carried" and not str(res["item_id"]).is_empty():
				mark = InventoryService.mark_index_of(inv_cfg, str(res["item_id"]))
			if int(res["lost_quantity"]) > 0:
				e["lost_quantity"] = int(res["lost_quantity"])
				if str(res["result"]) == "partial":
					e["quantity"] = int(res["quantity"])
		e["fate"] = fate
		e["reason_key"] = reason
		row_kept = row_kept and fate == "carried"
		var bucket: Array = report["kept"] if fate == "carried" else report["lost"]
		bucket.append(EarningsService.report_row(e, reason, "gathered", mark, InventoryService.name_of(inv_cfg, str(e.get("type_id", "")))))
	row["settled"] = true
	row["settled_share"] = 100 if row_kept else 0


## The report as the cards carry it: `{ kept, lost }` (copies), or {} when both lists are empty. A card shows an
## `items` block only when this is not empty. Pure.
static func card_items(report: Dictionary) -> Dictionary:
	var kept_v: Variant = report.get("kept", [])
	var lost_v: Variant = report.get("lost", [])
	var kept: Array = kept_v if kept_v is Array else []
	var lost: Array = lost_v if lost_v is Array else []
	if kept.is_empty() and lost.is_empty():
		return {}
	return { "kept": kept.duplicate(true), "lost": lost.duplicate(true) }


## What a leave would put at risk now: the open item rows (source "gathered", `mark_index` -1) in row order,
## then the held pieces (source "held") in pack order, as `EarningsService.at_risk_row` rows. [] when none.
## Pure and read-only; no roll, no odds.
static func items_at_risk(ctx: FlowContext, cfg_service: ConfigService) -> Array:
	var out: Array = []
	var cfg := ConfigService.get_inventory_cfg(cfg_service)
	var stage_ref := RealmService.selected_stage(ctx) if not (ctx.realm_id.is_empty() or ctx.stage_id.is_empty()) else {}
	for r_v in EarningsService.open_item_rows(stage_ref):
		for e_v in ((r_v as Dictionary)["items"] as Array):
			if e_v is Dictionary:
				out.append(EarningsService.at_risk_row(e_v as Dictionary, "gathered", -1,
					InventoryService.name_of(cfg, str((e_v as Dictionary).get("type_id", "")))))
	for p_v in InventoryService.held_pieces(ctx.save_data):
		var p: Dictionary = p_v
		out.append(EarningsService.at_risk_row(p, "held", InventoryService.mark_index_of(cfg, str(p["id"])),
			InventoryService.name_of(cfg, str(p["type_id"]))))
	return out


static func _item_report() -> Dictionary:
	return { "kept": [], "lost": [], "kept_count": 0, "lost_count": 0 }


static func _finish_report(report: Dictionary) -> void:
	report["kept_count"] = (report["kept"] as Array).size()
	report["lost_count"] = (report["lost"] as Array).size()


## The first of `carry_odds` / `carry_shares` that is not a Dictionary holding a number for each outcome,
## or "".
static func _invalid_carry_key(reward_cfg: Dictionary) -> String:
	for parent in ["carry_odds", "carry_shares"]:
		var v: Variant = reward_cfg.get(parent)
		if not (v is Dictionary):
			return parent
		for outcome in [OUTCOME_NONE, OUTCOME_SOME, OUTCOME_ALL]:
			var n: Variant = (v as Dictionary).get(outcome)
			if typeof(n) != TYPE_INT and typeof(n) != TYPE_FLOAT:
				return parent
	return ""


## The `intel_retention_bonus` of a directive, or 1.0 when it does not retain intel. In the roll it
## multiplies the weights of the outcomes that pay something (`carry_table`), never the amount.
static func retention_mul(directive: Dictionary) -> float:
	if bool(directive.get("intel_retention", false)):
		return float(directive.get("intel_retention_bonus", 1.0))
	return 1.0


# ---------------------------------------------------------------------------
# Internals
# ---------------------------------------------------------------------------

## Stage-clear Storyweight, moved verbatim from FlowEncounterState.build_final_snapshot().
##
## `skip_kill_xp` stays TRUE, which is what already split this award by cadence before Phase 8
## touched it: kill Storyweight is applied per kill, mid-combat, at the ENCOUNTER cadence, and
## this call has therefore only ever paid `xp_stage_clear_base` (+ the realm-completion bonus on
## the final stage) — both stage-cadence. No new flag was needed; the existing one had already
## drawn the line the split needed.
##
## `victory` is passed true: reaching here means the stage was cleared. On the no-encounter path
## that is the D05 repair — the party completed the stage's objectives without a fight and is
## paid for it.
func _award_stage_clear_xp(realm_model: Dictionary, stage_index: int, t: int) -> Array:
	var prog_cfg: Dictionary = {}
	var birth_stats: Dictionary = {}
	if config_service != null:
		var bal: Dictionary = config_service.get_balance()
		var bd_v: Variant = bal.get("data", {})
		var bd: Dictionary = bd_v if bd_v is Dictionary else {}
		var pc_v: Variant = bd.get("progression", {})
		prog_cfg = pc_v if pc_v is Dictionary else {}
		var sm_v: Variant = bd.get("summoning", {})
		var sm: Dictionary = sm_v if sm_v is Dictionary else {}
		var bs_v: Variant = sm.get("birth_stats", {})
		birth_stats = bs_v if bs_v is Dictionary else {}

	# PROG-004: mark survived=false for any echo KO'd during the encounter — the faith virtue
	# multiplier reads it. Moved with the award it feeds; no-op with no encounter context.
	var echo_logs: Dictionary = {}
	var ectx: EncounterContext = flow_ctx.encounter_ctx
	if ectx != null:
		echo_logs = ectx.echo_action_logs
		for actor_v in ectx.actors:
			if not (actor_v is Dictionary):
				continue
			if str((actor_v as Dictionary).get("faction", "")) != "echo":
				continue
			var eid := str((actor_v as Dictionary).get("id", ""))
			if echo_logs.has(eid):
				if bool((actor_v as Dictionary).get("is_dead", false)):
					echo_logs[eid]["survived"] = false
				elif not echo_logs[eid].has("survived"):
					echo_logs[eid]["survived"] = true

	# Realm completion: is this the final stage? Read BEFORE advance_stage runs.
	var stage_count := int(realm_model.get("stage_count", 1))
	var realm_complete_now := stage_index >= stage_count - 1

	# XP tuning: realm XP multiplier from campaign position (run_index).
	var balance_data: Dictionary = config_service.get_balance().get("data", {}) if config_service != null else {}
	var replay_cfg: Dictionary = balance_data.get("replay", {})
	var realm_xp_mult := ProgressionService.get_realm_xp_multiplier(
		flow_ctx.realm_id, flow_ctx.save_data, prog_cfg, float(replay_cfg.get("storyweight_factor", 1.0))
	)

	return ProgressionService.award_post_combat_xp(
		flow_ctx.save_data,
		echo_logs,
		true,
		realm_complete_now,
		prog_cfg,
		birth_stats,
		logger,
		t,
		realm_xp_mult,
		true,
		StoryweightRules.place_standing(realm_model, flow_ctx.save_data.get("realms", {}), stage_index, balance_data),
		replay_cfg
	)
