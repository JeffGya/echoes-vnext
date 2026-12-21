# EconomyService (ECONOMY-001)
# Determinitic currency mutations for Ase (active) and Ekwan (reseverd, but available).
# Does not own a global stat. Operates on the save Dictionary reference.
# Emits structured logs for every mutation
# no RNG, no OS time, no UI dependencies

class_name EconomyService

extends RefCounted

var _save: Dictionary

# Key we own inside the save
const _KEY_ECONOMY := "economy"
const _KEY_ASE := "ase"
const _KEY_EKWAN := "ekwan"

# ---- Construction ----
func _init(save_ref: Dictionary) -> void:
	# We keep a reference to the authoritative save dictionary.
	# This means EconomyService is a thin deterministic façade, not a second source of truth.
	_save = save_ref
	_ensure_economy_dict_exists()
	
# ---- Read API ----
func get_ase() -> int:
	return _get_int_or_zero(_save[_KEY_ECONOMY], _KEY_ASE)

func get_ekwan() -> int:
	return _get_int_or_zero(_save[_KEY_ECONOMY], _KEY_EKWAN)
	
func can_afford_ase(cost_ase: int) -> bool:
	if cost_ase <= 0:
		return true
	return get_ase() >= cost_ase

func can_afford_ekwan(cost_ekwan: int) -> bool:
	if cost_ekwan <= 0:
		return true
	return get_ekwan() >= cost_ekwan

# ---- Mutation API (Ase) ----
func add_ase(amount: int, reason: String, logger: StructuredLogger, t: int) -> void:
	if amount <= 0:
		_log_denied(logger, t, "economy.ase.add_denied", "Denied ase add (non-positive amount)", {
			"amount": amount,
			"reason": reason
		})
		return

	var econ: Dictionary = _save[_KEY_ECONOMY]
	var before := _get_int_or_zero(econ, _KEY_ASE)
	var after := before + amount
	econ[_KEY_ASE] = after

	_log_info(logger, t, "economy.ase.add", "Ase added", {
		"amount": amount,
		"before": before,
		"after": after,
		"reason": reason
	})
	

func spend_ase(amount: int, reason: String, logger: StructuredLogger, t: int) -> bool:
	if amount <= 0:
		_log_denied(logger, t, "economy.ase.spend_denied", "Denied ase spend (non-positive amount)", {
			"amount": amount,
			"reason": reason
		})
		return false

	var econ: Dictionary = _save[_KEY_ECONOMY]
	var before := _get_int_or_zero(econ, _KEY_ASE)

	if before < amount:
		_log_denied(logger, t, "economy.ase.spend_denied", "Denied ase spend (insufficient funds)", {
			"amount": amount,
			"before": before,
			"reason": reason
		})
		return false

	var after := before - amount
	econ[_KEY_ASE] = after

	_log_info(logger, t, "economy.ase.spend", "Ase spent", {
		"amount": amount,
		"before": before,
		"after": after,
		"reason": reason
	})
	return true

# ---- Stage Reward API ----
#
# Two payers, one per cadence:
#   reward_encounter_complete()  — once per ENCOUNTER, at combat end.
#       Victory: pays nothing. A won fight is a row in the packs (`EarningsService`), banked by the stage payer.
#       Defeat:  the 25% consolation, paid ONCE per situation (the caller's `consolation_eligible`).
#   settle_stage_complete()      — once per STAGE, in `flow.complete_stage`, behind the stage's
#       `settlement_receipt` stamp. Objective weights (and Ekwan), realm-scaled and replay-scaled,
#       plus the Echoes stipend (D-43, D-44).
# Speed, enemy kills and the realm virtue pay nothing (D-40, D-49).

## Encounter-cadence payout. Paid at every combat end, once per encounter.
##
## victory:   a win pays 0 Ase and has no rows; a loss pays the
##            `round(base × realm_scale × defeat_factor × replay_factor)` consolation.
## base_reward: the weight of the fought objective (`RewardCalc.consolation_base`). Never paid
##            here on a victory. Used for the defeat consolation.
## consolation_eligible: false on a repeat defeat of a situation that has already paid its
##            consolation. Ignored on a victory. When false the defeat branch pays nothing and
##            returns one delta-0 `repeat_defeat` row.
## defeat_factor: `data.rewards.defeat_factor`, read by the caller (`RewardCalc.cfg_num`).
## Every row carries `cause` and `params` (see `_row`). A fight pays no Ekwan (D-28):
## `ekwan_awarded` stays in the result as 0 so the Resolve snapshot keeps its shape.
## Returns reward_result dict with ase_awarded, ekwan_awarded, rank, victory, breakdown.
func reward_encounter_complete(
	victory: bool,
	base_reward: int,
	realm_scale: float,
	replay_factor: float,
	rank: String,
	consolation_eligible: bool,
	logger: StructuredLogger,
	t: int,
	defeat_factor: float
) -> Dictionary:
	var total: int
	var breakdown: Array  # Array of {label: String, delta: int, currency: String}

	if victory:
		total = 0
		breakdown = []
	elif consolation_eligible:
		var scaled := float(base_reward) * realm_scale
		var base_row := RewardCalc.round_payout(scaled)
		var base_consolation := RewardCalc.round_payout(scaled * defeat_factor)
		total = RewardCalc.round_payout(scaled * defeat_factor * replay_factor)
		var replay_delta := total - base_consolation  # negative or 0

		breakdown = []
		breakdown.append(_row("Base objectives", base_row, "defeat_consolation", { "part": "base" }))
		breakdown.append(_row("Defeat penalty", base_consolation - base_row, "defeat_consolation", { "part": "penalty" }))
		if replay_delta < 0:
			breakdown.append(_row("Redo penalty", replay_delta, "replay", { "factor": replay_factor }))
	else:
		# D77: this situation has already paid its one defeat consolation. Losing it again pays
		# nothing. The situation still is NOT marked resolved by this path, so the fight stays
		# retryable — it is just no longer payable.
		total = 0
		breakdown = [_row("Repeat defeat", 0, "repeat_defeat")]

	if total > 0:
		add_ase(total, "encounter_reward", logger, t)

	return {
		"ase_awarded":   total,
		"ekwan_awarded": 0,
		"rank":          rank,
		"victory":       victory,
		"breakdown":     breakdown,
	}


## Stage-cadence payout. Paid once per stage, in the `flow.complete_stage` dispatch, behind the
## stage's `settlement_receipt` idempotency stamp. The CALLER owns that stamp
## (`StageSettlementService`), not this function — this function only pays what it is told to.
##
## base_reward:  sum of the stage's objective weights (`RewardCalc.base_reward`).
## objective_counts: `RewardCalc.objective_counts()`; feeds the `objectives_overcome` params only.
## ekwan_base:   `RewardCalc.stage_ekwan()`, the Ekwan of the completed objectives before scaling.
## echo_home:    the Echoes stipend input, see `stage_payout_rows`. Empty means no stipend row.
## realm_scale, replay_factor: see `stage_payout_rows`.
## Returns { ase_awarded, ekwan_awarded, breakdown }.
func settle_stage_complete(
	base_reward: int,
	realm_scale: float,
	replay_factor: float,
	logger: StructuredLogger,
	t: int,
	objective_counts: Dictionary = {},
	ekwan_base: int = 0,
	echo_home: Dictionary = {},
	settled_ase: int = 0,
	settled_ekwan: int = 0,
	sources: Dictionary = {},
	rescue_lost: Dictionary = {}
) -> Dictionary:
	var rows := stage_payout_rows(base_reward, realm_scale, replay_factor, objective_counts, ekwan_base,
		echo_home, settled_ase, settled_ekwan, sources, rescue_lost)
	var total: int = rows["ase"]
	var breakdown: Array = rows["breakdown"]

	if total > 0:
		add_ase(total, "stage_reward", logger, t)

	var ekwan_total: int = rows["ekwan"]
	if ekwan_total > 0:
		add_ekwan(ekwan_total, "stage_reward", logger, t)

	return {
		"ase_awarded":   total,
		"ekwan_awarded": ekwan_total,
		"breakdown":     breakdown,
	}

## The Ase rows of the stage payout, and the Ase and Ekwan totals. The ONE producer:
## `settle_stage_complete` pays from it and `StageSettlementService.preview` shows it, so the two
## cannot drift. Ekwan has no rows (D-32).
## Objective Ase = round(base x realm_scale x replay_factor), rounded ONCE on the stage sum; Ekwan the
## same with its own sum (D-30, D-54). The base row shows the amount after the realm scale; the
## `replay` row is the difference the replay factor makes, and exists only when it lowers the amount.
## `echo_home` = { alive, started, lost: Array of names, rate, cap, replay }. The Echoes stipend is
## `mini(alive * rate, cap)`, outside the realm scale and the replay factor (D-53; the replay halves
## its cap instead). It adds an `echoes_alive` row whenever `started` > 0, even at 0 Ase, so the
## card can show who was lost.
## `base_reward` and `ekwan_base` cover only the objectives NOT settled at a return home (D-105);
## `objective_counts` still counts every completed one. `settled_ase`, `settled_ekwan`: what the leave
## already paid. They change no total; a zero-delta `settled_on_leave` memo row shows them, only when
## either is above 0.
## `rescue_lost` = `EarningsService.rescue_lost()` (base units). A non-zero value adds a zero-delta `rescue_lost` memo
## row after the settled row: params `lost_ase`, `lost_ekwan` in the scaled units of the choice bar (`cost_preview`'s
## formula, k = realm_scale x replay_factor). The rescue already lowered `base_reward` and `ekwan_base`; no total moves.
## `sources` = `EarningsService.plan().sources`. It splits the base row by source: objectives, fights
## (`encounters_overcome`) and found Ase (`found_banked`). A part shows when it has an open row; the
## objectives row also shows when no part does. Each part is rounded alone, the LAST part shown takes the
## remainder, so the rows still add to the payout. The fights count text uses `all` (settled fights too). Empty `sources` gives the one objectives row.
## Pure. Returns { breakdown: Array, ase: int, ekwan: int }.
static func stage_payout_rows(base_reward: int, realm_scale: float, replay_factor: float,
		objective_counts: Dictionary = {}, ekwan_base: int = 0,
		echo_home: Dictionary = {}, settled_ase: int = 0, settled_ekwan: int = 0,
		sources: Dictionary = {}, rescue_lost: Dictionary = {}) -> Dictionary:
	var scaled := float(base_reward) * realm_scale
	var base_row := RewardCalc.round_payout(scaled)
	var objective_ase := RewardCalc.round_payout(scaled * replay_factor)
	var replay_delta := objective_ase - base_row  # negative or 0
	var breakdown: Array = _base_rows(base_row, realm_scale, objective_counts, sources)
	if replay_delta < 0:
		breakdown.append(_row("Redo penalty", replay_delta, "replay", { "factor": replay_factor }))
	var stipend := 0
	var started := int(echo_home.get("started", 0))
	if started > 0:
		var alive := int(echo_home.get("alive", 0))
		var cap := int(echo_home.get("cap", 0))
		stipend = mini(alive * int(echo_home.get("rate", 0)), cap)
		breakdown.append(_row("Echoes home", stipend, "echoes_alive", {
			"alive": alive, "started": started, "lost": (echo_home.get("lost", []) as Array).duplicate(),
			"cap": cap, "replay": bool(echo_home.get("replay", false)),
		}))
	if settled_ase > 0 or settled_ekwan > 0:
		breakdown.append(_row("Settled when you left", 0, "settled_on_leave",
			{ "settled_ase": settled_ase, "settled_ekwan": settled_ekwan }))
	var memo := _rescue_memo(base_reward, ekwan_base, realm_scale * replay_factor, rescue_lost)
	if not memo.is_empty():
		breakdown.append(_row("Lost on rescue", 0, "rescue_lost", memo))
	var ekwan_gross := RewardCalc.round_payout(float(ekwan_base) * realm_scale * replay_factor)
	return {
		"breakdown": breakdown,
		"ase": objective_ase + stipend,
		"ekwan": ekwan_gross,
	}


## The scaled loss of the rescues, { lost_ase, lost_ekwan }, or {} when both are 0. Held = open base now plus the loss.
static func _rescue_memo(base_open: int, ekwan_open: int, k: float, rescue_lost: Dictionary) -> Dictionary:
	var out := {}
	for pair in [["lost_ase", base_open, int(rescue_lost.get("ase", 0))], ["lost_ekwan", ekwan_open, int(rescue_lost.get("ekwan", 0))]]:
		var open: int = maxi(0, pair[1])
		var lost: int = maxi(0, pair[2])
		out[pair[0]] = maxi(0, RewardCalc.round_payout(float(open + lost) * k) - RewardCalc.round_payout(float(open) * k))
	return {} if int(out["lost_ase"]) <= 0 and int(out["lost_ekwan"]) <= 0 else out


## The rows that add up to `base_row`, one per source (see `stage_payout_rows`).
static func _base_rows(base_row: int, realm_scale: float, objective_counts: Dictionary,
		sources: Dictionary) -> Array:
	var fights: Dictionary = sources.get(EarningsService.SOURCE_ENCOUNTER, {})
	var found: Dictionary = sources.get(EarningsService.SOURCE_FOUND, {})
	var objectives: Dictionary = sources.get(EarningsService.SOURCE_OBJECTIVE, {})
	var shown: Array = []
	if int(objectives.get("rows", 0)) > 0 or (int(fights.get("rows", 0)) <= 0 and int(found.get("rows", 0)) <= 0):
		shown.append({ "label": "Base objectives", "cause": "objectives_overcome", "ase": int(objectives.get("ase", 0)),
			"params": { "overcome": int(objective_counts.get("overcome", 0)),
				"total": int(objective_counts.get("total", 0)), "realm_scale": realm_scale } })
	if int(fights.get("rows", 0)) > 0:
		shown.append({ "label": "Fights won", "cause": "encounters_overcome", "ase": int(fights.get("ase", 0)),
			"params": { "count": maxi(int(fights.get("all", 0)), int(fights.get("rows", 0))) } })
	if int(found.get("rows", 0)) > 0:
		shown.append({ "label": "Found on the path", "cause": "found_banked", "ase": int(found.get("ase", 0)),
			"params": { "count": int(found.get("rows", 0)) } })
	var out: Array = []
	var given := 0
	for i in shown.size():
		var part: Dictionary = shown[i]
		var delta := base_row - given if i == shown.size() - 1 else RewardCalc.round_payout(float(part["ase"]) * realm_scale)
		given += delta
		out.append(_row(str(part["label"]), delta, str(part["cause"]), part["params"]))
	return out


# ---- Mutation API (Ekwan) ----
func add_ekwan(amount: int, reason: String, logger: StructuredLogger, t: int) -> void:
	if amount <= 0:
		_log_denied(logger, t, "economy.ekwan.add_denied", "Denied ekwan add (non-positive amount)", {
			"amount": amount,
			"reason": reason
		})
		return

	var econ: Dictionary = _save[_KEY_ECONOMY]
	var before := _get_int_or_zero(econ, _KEY_EKWAN)
	var after := before + amount
	econ[_KEY_EKWAN] = after

	_log_info(logger, t, "economy.ekwan.add", "Ekwan added", {
		"amount": amount,
		"before": before,
		"after": after,
		"reason": reason
	})

func spend_ekwan(amount: int, reason: String, logger: StructuredLogger, t: int) -> bool:
	if amount <= 0:
		_log_denied(logger, t, "economy.ekwan.spend_denied", "Denied ekwan spend (non-positive amount)", {
			"amount": amount,
			"reason": reason
		})
		return false

	var econ: Dictionary = _save[_KEY_ECONOMY]
	var before := _get_int_or_zero(econ, _KEY_EKWAN)

	if before < amount:
		_log_denied(logger, t, "economy.ekwan.spend_denied", "Denied ekwan spend (insufficient funds)", {
			"amount": amount,
			"before": before,
			"reason": reason
		})
		return false

	var after := before - amount
	econ[_KEY_EKWAN] = after

	_log_info(logger, t, "economy.ekwan.spend", "Ekwan spent", {
		"amount": amount,
		"before": before,
		"after": after,
		"reason": reason
	})
	return true

# ---- Pay both ----
## Pays an Ase and an Ekwan price together, or pays nothing. `cost` = { ekwan, ase }, the `cost` of a recipe
## price record. Returns a `RecipeCostService` reason key: `ok`, `short_ase`, `short_ekwan`, `short_both` or
## `bad_cost` (also for a `cost` that is not a Dictionary). Both balances are checked before the first spend,
## so a short side never leaves the other spent. `context` entries are added to the `economy.pay` line.
func pay_cost(cost: Variant, reason: String, logger: StructuredLogger, t: int, context: Dictionary = {}) -> String:
	var key := RecipeCostService.afford(cost, get_ase(), get_ekwan())
	if key == RecipeCostService.BAD_COST:
		if logger != null:
			logger.error(t, "economy.pay.config_error", "Cost is not { ekwan, ase } in whole numbers of 0 or more; nothing paid", {
				"cost": cost, "reason": reason })
		return key
	var price := RecipeCostService.read_cost(cost)
	var data := { "ase": price["ase"], "ekwan": price["ekwan"], "reason": reason, "reason_key": key }
	if key != RecipeCostService.OK:
		_log_denied(logger, t, "economy.pay.denied", "Denied payment (insufficient funds)", data)
		return key
	# spend_* deny an amount of 0 and log it as denied, so a side that costs 0 is not sent.
	if int(price["ase"]) > 0:
		spend_ase(int(price["ase"]), reason, logger, t)
	if int(price["ekwan"]) > 0:
		spend_ekwan(int(price["ekwan"]), reason, logger, t)
	data.merge(context, false)
	_log_info(logger, t, "economy.pay", "Cost paid", data)
	return key

# ---- Internal helpers ----
## One Ase breakdown row. `cause` is a stable id and `params` holds the numbers its sentence
## needs; both are additive, so `label`, `delta` and `currency` keep their old meaning.
static func _row(label: String, delta: int, cause: String, params: Dictionary = {}) -> Dictionary:
	return { "label": label, "delta": delta, "currency": "ase", "cause": cause, "params": params }

func _ensure_economy_dict_exists() -> void:
	# SaveService should already guarantee this after load,
	# but EconomyService defends itself to remain safe in isolation.
	if not _save.has(_KEY_ECONOMY) or typeof(_save[_KEY_ECONOMY]) != TYPE_DICTIONARY:
		_save[_KEY_ECONOMY] = {_KEY_ASE: 0, _KEY_EKWAN: 0}
		return

	var econ: Dictionary = _save[_KEY_ECONOMY]
	if not econ.has(_KEY_ASE) or (typeof(econ[_KEY_ASE]) != TYPE_INT and typeof(econ[_KEY_ASE]) != TYPE_FLOAT):
		econ[_KEY_ASE] = 0
	if not econ.has(_KEY_EKWAN) or (typeof(econ[_KEY_EKWAN]) != TYPE_INT and typeof(econ[_KEY_EKWAN]) != TYPE_FLOAT):
		econ[_KEY_EKWAN] = 0

func _get_int_or_zero(d: Dictionary, key: String) -> int:
	if not d.has(key):
		return 0
	var v = d[key]
	if typeof(v) == TYPE_INT:
		return v
	if typeof(v) == TYPE_FLOAT:
		return int(v)
	return 0


# ---- Logging helpers ----
func _log_info(logger: StructuredLogger, t: int, type: String, msg: String, data: Dictionary) -> void:
	if logger == null:
		return
	# If the logger is in DEBUG mode, emit debug events so formatter can show richer details (like reason).
	if logger.get_level() == StructuredLogger.LEVEL_DEBUG:
		logger.debug(t, type, msg, data)
	else:
		logger.info(t, type, msg, data)

func _log_denied(logger: StructuredLogger, t: int, type: String, msg: String, data: Dictionary) -> void:
	if logger == null:
		return
	# Denied attempts are useful; mirror the same severity policy as normal logs.
	if logger.get_level() == StructuredLogger.LEVEL_DEBUG:
		logger.debug(t, type, msg, data)
	else:
		logger.info(t, type, msg, data)
