class_name ConfigValidator
# Validates config dictionaries against expected schema versions and structures.

extends RefCounted

# Shared failure logger
static func _fail(logger: StructuredLogger, t: int, context: String, reason: String, data: Dictionary = {}) -> bool:
	if logger != null and t >= 0:
		var payload := {"context": context, "reason": reason}
		for k in data.keys():
			payload[k] = data[k]
		logger.debug(t, "config.validate.fail", "Config validation failed: " + reason, payload)
	return false

# Helpers logging mistakes
static func _require_key(dict: Dictionary, key: String, context: String, logger: StructuredLogger, t: int) -> bool:
	if not dict.has(key):
		return _fail(logger, t, context, "Missing required key:" + key)
	return true

static func _require_int(dict: Dictionary, key: String, context: String, logger: StructuredLogger, t: int) -> bool:
	if not _require_key(dict, key, context, logger, t):
		return false
	
	var v = dict[key]
	var vt := typeof(v)
	
	if vt == TYPE_INT:
		return true
		
	# Godot JSON sometimes parses numbers as float; accept 1.0 but reject 1.5
	if vt == TYPE_FLOAT:
		if float(v) == float(int(v)):
			return true
		return _fail(logger, t, context, "Key is float but not whole number: " + key, {"key": key, "value": v})
	
	return _fail(logger, t, context, "Key is not int: " + key, {"key": key, "type":vt}) 

static func _require_dict(dict: Dictionary, key: String, context: String, logger: StructuredLogger, t: int) -> bool:
	if not _require_key(dict, key, context, logger, t):
		return false
	if typeof(dict[key]) != TYPE_DICTIONARY:
		return _fail(logger, t, context, "Key is not Dictionary: " + key, {"key": key, "type": typeof(dict[key])})
	return true
	
# Core validator
static func validate_root(root: Dictionary, expected_schema_version: int, context: String, logger: StructuredLogger = null, t: int = -1) -> bool:
	# root must have schema_version:int and data:Dictionary
	if not _require_int(root, "schema_version", context, logger, t):
		return false
	if int(root["schema_version"]) != expected_schema_version:
		return _fail(logger, t, context, "Unsupported schema_version", {
			"schema_version": int(root["schema_version"]),
			"expected": expected_schema_version
		})
	if not _require_dict(root, "data", context, logger, t):
		return false
	
	if logger != null and t >= 0:
		logger.debug(t, "config.validate", "Config validation OK", {
			"context": context,
			"schema_version": expected_schema_version
		})
	return true
	
# Thin wrappers per config
static func validate_balance(root: Dictionary, logger: StructuredLogger = null, t: int = -1) -> bool:
	return validate_root(root, 1, "balance", logger, t)
	
static func validate_actors(root: Dictionary, logger: StructuredLogger = null, t: int = -1) -> bool:
	return validate_root(root, 1, "actors", logger, t)

static func validate_realms(root: Dictionary, logger: StructuredLogger = null, t: int = -1) -> bool:
	return validate_root(root, 1, "realms", logger, t)

# data.ui.camera_shake: all five keys, each a finite number above 0. Returns one problem per broken rule; [] = valid.
# ConfigService.load_balance refuses a balance file whose block is present and invalid.
const CAMERA_SHAKE_KEYS := ["amplitude_share", "amplitude_floor_px", "amplitude_cap_px", "jitter_amplitude_share", "jitter_angle_degrees"]
static func validate_camera_shake(block: Variant, logger: StructuredLogger = null, t: int = -1) -> Array:
	var out: Array = []
	if not block is Dictionary:
		out.append("ui.camera_shake is not a Dictionary")
	else:
		for key in CAMERA_SHAKE_KEYS:
			var v: Variant = (block as Dictionary).get(key, null)
			if not _is_finite_num(v) or float(v) <= 0.0:
				out.append("ui.camera_shake.%s is missing or not a number above 0" % key)
	for p in out:
		_fail(logger, t, "balance.ui.camera_shake", p)
	return out

# data.combat.objective_modes.endure. Returns one problem per broken rule; [] = valid.
# ConfigService.load_balance refuses a balance file whose block is present and invalid.
static func validate_endure(block: Variant, logger: StructuredLogger = null, t: int = -1) -> Array:
	var out: Array = []
	if not block is Dictionary:
		out.append("combat.objective_modes.endure is not a Dictionary")
	else:
		var cfg: Dictionary = block
		for key: String in ["attack_count", "attack_rounds", "survive_rounds"]:
			var v: Variant = cfg.get(key, null)
			if not _is_whole(v) or float(v) < 1.0:
				out.append("endure.%s is missing or not a whole number of 1 or more" % key)
		for key: String in ["enemies_per_echo", "enemies_base", "phase_fear_relief"]:
			var v: Variant = cfg.get(key, null)
			if not _is_finite_num(v) or float(v) < 0.0:
				out.append("endure.%s is missing or not a number of 0 or more" % key)
		if str(cfg.get("wave_group", "")).is_empty():
			out.append("endure.wave_group is missing")
	for p in out:
		_fail(logger, t, "balance.combat.objective_modes.endure", p)
	return out

# The "hold the line" keys of data.combat.objective_modes.protect (ProtectLineRules). Each key is optional:
# absent, 0 or false = that rule is off. Returns one problem per broken rule; [] = valid.
# ConfigService.load_balance refuses a balance file whose block is present and invalid.
static func validate_protect(block: Variant, logger: StructuredLogger = null, t: int = -1) -> Array:
	var out: Array = []
	if not block is Dictionary:
		out.append("combat.objective_modes.protect is not a Dictionary")
	else:
		var cfg: Dictionary = block
		for key: String in ["enemies_held_per_echo", "engage_radius"]:
			if cfg.has(key) and (not _is_whole(cfg[key]) or float(cfg[key]) < 0.0):
				out.append("protect.%s is not a whole number of 0 or more" % key)
		for key: String in ["hold_line", "anchor_guards_object", "chase_carrier", "enemy_strikes_object"]:
			if cfg.has(key) and not cfg[key] is bool:
				out.append("protect.%s is not true or false" % key)
	for p in out:
		_fail(logger, t, "balance.combat.objective_modes.protect", p)
	return out

# The rite keys of data.combat.objective_modes.purify_shrine. Without rite_enabled the old rule stands and
# the other keys may be absent; with it every key is required. Returns one problem per broken rule; [] = valid.
# ConfigService.load_balance refuses a balance file whose block is present and invalid.
static func validate_purify_shrine(block: Variant, logger: StructuredLogger = null, t: int = -1) -> Array:
	var out: Array = []
	if not block is Dictionary:
		out.append("combat.objective_modes.purify_shrine is not a Dictionary")
	else:
		var cfg: Dictionary = block
		if cfg.has("rite_enabled") and not cfg["rite_enabled"] is bool:
			out.append("purify_shrine.rite_enabled is not true or false")
		var required: bool = cfg.get("rite_enabled", false) is bool and bool(cfg.get("rite_enabled", false))
		# [key, lowest]
		for rule: Array in [["contest_rounds_per_point", 1], ["wave_interval", 1], ["wave_pct", 0], ["wave_max", 1],
				["last_wave_delay", 0], ["last_wave_extra_min", 0], ["contested_morale_loss", 0],
				["drain_per_round", 0], ["morale_loss_per_round", 0],
				["enemies_held_per_echo", 0],
				["arrival_distance", 0], ["arrival_spread_distance", 0], ["arrival_spread_penalty", 0]]:
			var value: Variant = cfg.get(rule[0], null)
			if (required or cfg.has(rule[0])) and (not _is_whole(value) or float(value) < float(rule[1])):
				out.append("purify_shrine.%s is missing or not a whole number of %d or more" % rule)
		for key: String in ["anchor_guards_object", "purify_clears_contest", "start_keeps_strong_units"]:
			if (required or cfg.has(key)) and not cfg.get(key, null) is bool:
				out.append("purify_shrine.%s is missing or not true or false" % key)
		if required and str(cfg.get("wave_group", "")).is_empty():
			out.append("purify_shrine.wave_group is missing")
	for p in out:
		_fail(logger, t, "balance.combat.objective_modes.purify_shrine", p)
	return out

# data.combat.start_areas (StartAreaRules) and data.combat.enemy_choice (EnemyChoiceRules).
static func validate_start_areas(block: Variant, logger: StructuredLogger = null, t: int = -1) -> Array:
	var out: Array = []
	if not block is Dictionary:
		out.append("combat.start_areas is not a Dictionary")
	else:
		# [key, lowest]
		for rule: Array in [["depth", 1], ["edge_wobble", 0], ["front_gap", 1], ["terrain_tries", 0],
				["object_max_from_party", 2], ["arrival_min_distance", 1], ["endure_distance_min", 1], ["second_area_from_position", 1],
				["second_area_min_echoes", 1], ["area_apart", 1], ["min_area_cells", 1], ["endure_max_areas", 1]]:
			var value: Variant = (block as Dictionary).get(rule[0], null)
			if not _is_whole(value) or float(value) < float(rule[1]):
				out.append("start_areas.%s is missing or not a whole number of %d or more" % rule)
		var share: Variant = (block as Dictionary).get("object_share", null)
		if not _is_finite_num(share) or float(share) <= 0.0 or float(share) >= 1.0:
			out.append("start_areas.object_share is missing or not a number between 0 and 1")
	for p in out:
		_fail(logger, t, "balance.combat.start_areas", p)
	return out

static func validate_enemy_choice(block: Variant, logger: StructuredLogger = null, t: int = -1) -> Array:
	var out: Array = []
	var cfg: Dictionary = block if block is Dictionary else {}
	for key: String in ["notice_distance", "detour_max"]:
		if not _is_whole(cfg.get(key, null)) or float(cfg[key]) < 0.0:
			out.append("enemy_choice.%s is missing or not a whole number of 0 or more" % key)
	var rows: Variant = cfg.get("by_position", null)
	if not rows is Array or (rows as Array).is_empty():
		out.append("enemy_choice.by_position is missing or empty")
	else:
		var last: int = -1
		for row: Variant in rows:
			var weights: Variant = (row as Dictionary).get("weights", null) if row is Dictionary else null
			if not weights is Dictionary or not _is_whole((row as Dictionary).get("max_position", null)) \
					or int(row["max_position"]) <= last:
				out.append("enemy_choice.by_position rows need weights and a rising max_position")
				break
			last = int(row["max_position"])
			var total: float = 0.0
			for name: String in weights:
				if not name in ["stay", "walk_past"] or not _is_whole(weights[name]) or float(weights[name]) < 0.0:
					out.append("enemy_choice weights must be stay or walk_past, whole numbers of 0 or more")
				total += float(weights[name])
			if total <= 0.0:
				out.append("enemy_choice weights of a row must not all be 0")
	for p in out:
		_fail(logger, t, "balance.combat.enemy_choice", p)
	return out

# data.combat.stalemate.last_stand_streak (optional: 0 or absent = no last stand).
static func validate_stalemate(block: Variant, logger: StructuredLogger = null, t: int = -1) -> Array:
	var out: Array = []
	if not block is Dictionary:
		out.append("combat.stalemate is not a Dictionary")
	elif block.has("last_stand_streak") and (not _is_whole(block["last_stand_streak"]) or float(block["last_stand_streak"]) < 0.0):
		out.append("stalemate.last_stand_streak is not a whole number of 0 or more")
	for p in out:
		_fail(logger, t, "balance.combat.stalemate", p)
	return out

# The position sizing of data.combat.board (CombatBoardRules). Returns one problem per broken rule; [] = valid.
# ConfigService.load_balance refuses a balance file that has `side_by_position` and breaks a rule.
static func validate_board(block: Variant, logger: StructuredLogger = null, t: int = -1) -> Array:
	var out: Array = []
	if not block is Dictionary:
		out.append("combat.board is not a Dictionary")
	else:
		var cfg: Dictionary = block
		_check_rising_row("board.side_by_position", cfg.get("side_by_position", null), 10, out)
		if cfg.has("side_by_position_normal"):
			_check_rising_row("board.side_by_position_normal", cfg["side_by_position_normal"], 10, out)
		# [key, lowest]
		for rule: Array in [["piece_reference_side", 1], ["piece_min_side", 2], ["island_strip", 0], ["small_island_max", 4],
				["min_land_per_side", 0], ["min_land_extra_pieces", 0], ["min_land_below_side", 0]]:
			if not _is_whole(cfg.get(rule[0], null)) or int(cfg[rule[0]]) < rule[1]:
				out.append("board.%s is missing or not a whole number of %d or more" % rule)
		var shapes_v: Variant = cfg.get("shape_by_virtue", null)
		if not shapes_v is Dictionary:
			out.append("board.shape_by_virtue is missing or not a Dictionary")
		else:
			for virtue: String in shapes_v:
				var shape: Variant = shapes_v[virtue]
				# [key, lowest, highest]
				for rule: Array in [["w", 0.5, 2.0], ["h", 0.5, 2.0], ["piece_growth", 0.0, 1.0]]:
					var value: Variant = (shape as Dictionary).get(rule[0], null) if shape is Dictionary else null
					if not _is_finite_num(value) or float(value) < rule[1] or float(value) > rule[2]:
						out.append("board.shape_by_virtue.%s.%s is missing or not a number from %s to %s" % [virtue, rule[0], rule[1], rule[2]])
		var pursue_v: Variant = cfg.get("pursue_override", null)
		var long_v: Variant = (pursue_v as Dictionary).get("min_long_side", null) if pursue_v is Dictionary else null
		if not _is_whole(long_v) or int(long_v) < 0:
			out.append("board.pursue_override.min_long_side is missing or not a whole number of 0 or more")
	for p in out:
		_fail(logger, t, "balance.combat.board", p)
	return out

# data.summoning.birth_stats: growth keys and calling_growth (DerivedStatService, CallingGrowthRules).
static func validate_birth_stats(block: Variant, logger: StructuredLogger = null, t: int = -1) -> Array:
	var out: Array = []
	if not block is Dictionary:
		out.append("summoning.birth_stats is not a Dictionary")
	else:
		var cfg: Dictionary = block
		for key: String in ["growth_step_rate", "growth_standing_rate"]:
			if not _is_finite_num(cfg.get(key, null)) or float(cfg[key]) < 0.0:
				out.append("birth_stats.%s is missing or not a number of 0 or more" % key)
		if not _is_whole(cfg.get("growth_steps_per_standing", null)) or float(cfg["growth_steps_per_standing"]) < 0.0:
			out.append("birth_stats.growth_steps_per_standing is missing or not a whole number of 0 or more")
		var growth: Variant = cfg.get("calling_growth", null)
		if growth != null:
			out.append_array(_calling_growth_problems(growth))
	for problem in out:
		if logger != null:
			logger.info(t, "config.combat.invalid", str(problem), {})
	return out


static func _calling_growth_problems(block: Variant) -> Array:
	if not block is Dictionary:
		return ["birth_stats.calling_growth is not a Dictionary"]
	var cfg: Dictionary = block
	var out: Array = []
	if str(cfg.get("assumed_fit", "")) not in ["preferred", "compatible", "ambivalent", "incompatible"]:
		out.append("calling_growth.assumed_fit is not a compatibility tier")
	for key: String in ["assumed_choice_standing", "steps_per_standing", "points_per_step", "recovery_per_step"]:
		if not _is_finite_num(cfg.get(key, null)) or float(cfg[key]) < 0.0:
			out.append("calling_growth.%s is missing or not a number of 0 or more" % key)
	var starts: Variant = cfg.get("start_points", null)
	for tier: String in ["preferred", "compatible", "ambivalent", "incompatible"]:
		if not starts is Dictionary or not _is_finite_num((starts as Dictionary).get(tier, null)):
			out.append("calling_growth.start_points.%s is missing or not a number" % tier)
	var rates: Variant = cfg.get("rates", null)
	for calling: String in ["okofor", "onyamesu", "aduro", "sum_okwanfo", "okomfo", "kra_soro"]:
		var row: Variant = (rates as Dictionary).get(calling, null) if rates is Dictionary else null
		for stat: String in ["max_hp", "atk", "def", "agi", "int", "cha", "speed"]:
			if not row is Dictionary or not _is_finite_num((row as Dictionary).get(stat, null)):
				out.append("calling_growth.rates.%s.%s is missing or not a number" % [calling, stat])
	return out


# data.combat.melee_damage (CombatService). Returns one problem per broken rule; [] = valid.
static func validate_melee_damage(block: Variant, logger: StructuredLogger = null, t: int = -1) -> Array:
	var out: Array = []
	if not block is Dictionary:
		out.append("combat.melee_damage is not a Dictionary")
	else:
		var cfg: Dictionary = block
		if not _is_finite_num(cfg.get("defence_k", null)) or float(cfg["defence_k"]) <= 0.0:
			out.append("melee_damage.defence_k is missing or not a number above 0")
		for key: String in ["guard_echo_base_share", "guard_echo_share_per_standing", "guard_echo_share_max", "guard_enemy_share"]:
			if not _is_finite_num(cfg.get(key, null)) or float(cfg[key]) < 0.0 or float(cfg[key]) >= 1.0:
				out.append("melee_damage.%s is missing or not from 0 to below 1" % key)
	for problem in out:
		if logger != null:
			logger.info(t, "config.combat.invalid", str(problem), {})
	return out


# The on/off rules in data.actor (BehaviorArbiter). Optional: absent = the code default.
static func validate_actor_switch(key: String, value: Variant, logger: StructuredLogger = null, t: int = -1) -> Array:
	var out: Array = [] if value is bool else ["actor.%s is not true or false" % key]
	if logger != null:
		for problem: Variant in out:
			logger.info(t, "config.actor.invalid", str(problem), {})
	return out


# data.actor.guard_reason (BehaviorArbiter). Optional: absent = off.
static func validate_guard_reason(block: Variant, logger: StructuredLogger = null, t: int = -1) -> Array:
	var out: Array = []
	if not block is Dictionary:
		out.append("actor.guard_reason is not a Dictionary")
	else:
		var cfg: Dictionary = block
		for key: String in ["directive_survival_bias", "directive_health_add"]:
			if not _is_finite_num(cfg.get(key, null)) or float(cfg[key]) < 0.0:
				out.append("guard_reason.%s is missing or not a number of 0 or more" % key)
		var rows: Dictionary = {}
		if cfg.get("by_calling", null) is Dictionary:
			rows = (cfg["by_calling"] as Dictionary).duplicate()
		else:
			out.append("guard_reason.by_calling is missing or not a Dictionary")
		rows["default"] = cfg.get("default", null)
		for name: Variant in rows:
			var row: Variant = rows[name]
			if not row is Dictionary or not _is_whole((row as Dictionary).get("enemies", null)) \
					or int((row as Dictionary)["enemies"]) < 1 \
					or not _is_finite_num((row as Dictionary).get("health_below", null)) \
					or float((row as Dictionary)["health_below"]) < 0.0 or float((row as Dictionary)["health_below"]) > 1.0:
				out.append("guard_reason row %s needs enemies of 1 or more and health_below from 0 to 1" % str(name))
	if logger != null:
		for problem: Variant in out:
			logger.info(t, "config.actor.invalid", str(problem), {})
	return out


# data.combat.realm_growth (RealmGrowthRules). Returns one problem per broken rule; [] = valid.
# ConfigService.load_balance refuses a balance file whose block is present and invalid.
const GROWTH_POSITIONS := 10
static func validate_realm_growth(block: Variant, logger: StructuredLogger = null, t: int = -1) -> Array:
	var out: Array = []
	if not block is Dictionary:
		out.append("combat.realm_growth is not a Dictionary")
	else:
		var cfg: Dictionary = block
		for key: String in ["level_per_position", "level_bonus", "stage_level_gain"]:
			if not _is_finite_num(cfg.get(key, null)) or float(cfg[key]) < 0.0:
				out.append("realm_growth.%s is missing or not a number of 0 or more" % key)
		for key: String in ["level_bonus_position", "replay_level_max"]:
			if not _is_whole(cfg.get(key, null)) or float(cfg[key]) < 0.0:
				out.append("realm_growth.%s is missing or not a whole number of 0 or more" % key)
		for key: String in ["count_mid_share", "count_late_share"]:
			if not _is_finite_num(cfg.get(key, null)) or float(cfg[key]) < 0.0 or float(cfg[key]) > 1.0:
				out.append("realm_growth.%s is missing or not a number from 0 to 1" % key)
		# Optional: absent = true.
		if not cfg.get("guide_spirit_growth", true) is bool:
			out.append("realm_growth.guide_spirit_growth is not true or false")
		# Optional: absent = the enemy count does not follow the party.
		if cfg.has("party_enemy_ratio"):
			var ratio_v: Variant = cfg["party_enemy_ratio"]
			if not ratio_v is Dictionary:
				out.append("realm_growth.party_enemy_ratio is not a Dictionary")
			else:
				# [key, lowest]
				for rule: Array in [["base_pct", 0], ["stage_pct", 0], ["position_pct", 0], ["max", 1]]:
					var value: Variant = (ratio_v as Dictionary).get(rule[0], null)
					if not _is_whole(value) or int(value) < rule[1]:
						out.append("realm_growth.party_enemy_ratio.%s is missing or not a whole number of %d or more" % rule)
				var weights_v: Variant = (ratio_v as Dictionary).get("weights", null)
				for key: String in ["normal", "last"]:
					if not weights_v is Dictionary or not _is_finite_num(weights_v.get(key, null)) or float(weights_v[key]) <= 0.0:
						out.append("realm_growth.party_enemy_ratio.weights.%s is missing or not a number above 0" % key)
				for key: String in ["factor_min", "factor_max"]:
					var factor: Variant = (ratio_v as Dictionary).get(key, null)
					if not _is_finite_num(factor) or float(factor) <= 0.0:
						out.append("realm_growth.party_enemy_ratio.%s is missing or not a number above 0" % key)
		_check_enemy_force(cfg, out)
		var objectives_v: Variant = cfg.get("objectives", null)
		if not objectives_v is Dictionary:
			out.append("realm_growth.objectives is missing or not a Dictionary")
		else:
			var objectives: Dictionary = objectives_v
			for key: String in ["recover_hold_base", "recover_hold_max", "protect_guard_base", "protect_guard_max", "protect_hp_base",
					"shrine_rite_base", "shrine_rite_max", "reinforce_fast_from_position", "reinforce_fast_interval", "reinforce_fast_max_total"]:
				if not _is_whole(objectives.get(key, null)) or float(objectives[key]) < 1.0:
					out.append("realm_growth.objectives.%s is missing or not a whole number of 1 or more" % key)
			_check_rising_row("realm_growth.objectives.shrine_hp_by_position", objectives.get("shrine_hp_by_position", null), 1, out)
			for key: String in ["protect_hp_step", "endure_relief_base"]:
				if not _is_whole(objectives.get(key, null)) or float(objectives[key]) < 0.0:
					out.append("realm_growth.objectives.%s is missing or not a whole number of 0 or more" % key)
			for key: String in ["endure_ratio_base", "endure_ratio_step", "endure_ratio_stage"]:
				if not _is_finite_num(objectives.get(key, null)) or float(objectives[key]) < 0.0:
					out.append("realm_growth.objectives.%s is missing or not a number of 0 or more" % key)
	for p in out:
		_fail(logger, t, "balance.combat.realm_growth", p)
	return out


# One whole number of `lowest` or more per Realm position, none smaller than the one before.
static func _check_rising_row(name: String, row: Variant, lowest: int, out: Array) -> void:
	if not (row is Array) or (row as Array).size() != GROWTH_POSITIONS \
			or not (row as Array).all(func(v: Variant) -> bool: return _is_whole(v) and int(v) >= lowest):
		out.append("%s is not %d whole numbers of %d or more" % [name, GROWTH_POSITIONS, lowest])
		return
	for i in range(1, GROWTH_POSITIONS):
		if int(row[i]) < int(row[i - 1]):
			out.append("%s gets smaller at position %d" % [name, i + 1])


# The strength budget keys of data.combat.realm_growth (EnemyForceService).
static func _check_enemy_force(cfg: Dictionary, out: Array) -> void:
	var is_share := func(v: Variant) -> bool:
		return _is_finite_num(v) and float(v) >= 0.0 and float(v) <= 1.0
	var shares_v: Variant = cfg.get("strong_share", null)
	if not (shares_v is Array) or (shares_v as Array).size() != GROWTH_POSITIONS or not (shares_v as Array).all(is_share):
		out.append("realm_growth.strong_share is not %d numbers from 0 to 1" % GROWTH_POSITIONS)
	for key: String in ["full_type_points", "min_points"]:
		if not _is_finite_num(cfg.get(key, null)) or float(cfg[key]) <= 0.0:
			out.append("realm_growth.%s is missing or not a number above 0" % key)
	if not is_share.call(cfg.get("guest_min_form", null)):
		out.append("realm_growth.guest_min_form is missing or not a number from 0 to 1")
	if str(cfg.get("base_template", "")).is_empty():
		out.append("realm_growth.base_template is missing")
	var additions_v: Variant = cfg.get("additions_by_virtue", null)
	if not additions_v is Dictionary:
		out.append("realm_growth.additions_by_virtue is missing or not a Dictionary")
		return
	for virtue in additions_v:
		var name: String = "realm_growth.additions_by_virtue.%s" % str(virtue)
		if not additions_v[virtue] is Dictionary:
			out.append("%s is not a Dictionary" % name)
			continue
		var addition: Dictionary = additions_v[virtue]
		if not ["units", "last_stage"].has(addition.get("kind", null)):
			out.append("%s.kind is not units or last_stage" % name)
		if str(addition.get("template_id", "")).is_empty():
			out.append("%s.template_id is missing" % name)
		if not _is_finite_num(addition.get("price", null)) or float(addition["price"]) <= 0.0:
			out.append("%s.price is missing or not a number above 0" % name)
		if not addition.get("guest", null) is bool:
			out.append("%s.guest is missing or not true or false" % name)
		var forms_v: Variant = addition.get("forms", null)
		if not (forms_v is Array) or (forms_v as Array).size() != GROWTH_POSITIONS \
				or not (forms_v as Array).all(func(row: Variant) -> bool:
					return row is Array and not (row as Array).is_empty() and (row as Array).all(is_share)):
			out.append("%s.forms is not %d lists of numbers from 0 to 1" % [name, GROWTH_POSITIONS])


# data.combat.enemy_strength (EnemyStrengthRules). One problem string per broken rule; [] = valid.
static func validate_enemy_strength(block: Variant, logger: StructuredLogger = null, t: int = -1) -> Array:
	var out: Array = []
	if not block is Dictionary:
		out.append("combat.enemy_strength is missing or not a Dictionary")
	else:
		var cfg: Dictionary = block
		for key: String in ["health", "attack", "attack_constant", "speed_base", "levels_per_standing", "levels_per_speed"]:
			if not _is_finite_num(cfg.get(key, null)) or float(cfg[key]) <= 0.0:
				out.append("enemy_strength.%s is missing or not a number above 0" % key)
		for key: String in ["attack_slope", "defence", "defence_per_level", "health_spread"]:
			if not _is_finite_num(cfg.get(key, null)) or float(cfg[key]) < 0.0:
				out.append("enemy_strength.%s is missing or not a number of 0 or more" % key)
		if _is_finite_num(cfg.get("health_spread", null)) and float(cfg["health_spread"]) >= 1.0:
			out.append("enemy_strength.health_spread is not below 1")
		var types_v: Variant = cfg.get("types", null)
		if not types_v is Dictionary:
			out.append("enemy_strength.types is missing or not a Dictionary")
		else:
			for name in types_v:
				if not types_v[name] is Dictionary:
					out.append("enemy_strength.types.%s is not a Dictionary" % str(name))
					continue
				for key in types_v[name]:
					var value: Variant = types_v[name][key]
					if not ["health_mul", "attack_mul", "defence_add", "speed_base"].has(key) \
							or not _is_finite_num(value) or float(value) < 0.0:
						out.append("enemy_strength.types.%s.%s is unknown or not a number of 0 or more" % [str(name), str(key)])
	for p in out:
		_fail(logger, t, "balance.combat.enemy_strength", p)
	return out


# data.inventory finds keys (FindsRules). Returns one problem string per broken rule; [] = valid.
# Each problem is also logged through _fail under context "balance.inventory".
static func validate_finds(inv_cfg: Dictionary, logger: StructuredLogger = null, t: int = -1) -> Array:
	var out: Array = []
	var bands_v: Variant = inv_cfg.get("finds_cap_by_realm_scale", null)
	var max_cap := 0
	if not (bands_v is Array) or (bands_v as Array).is_empty():
		out.append("finds_cap_by_realm_scale is missing or empty")
	else:
		var prev_scale := -INF
		var prev_cap := 0
		for band in bands_v:
			if not (band is Dictionary) or not _is_num(band.get("scale")) or not _is_whole(band.get("cap")):
				out.append("finds_cap_by_realm_scale: a band is not { scale: number, cap: whole number }")
				continue
			var scale := float(band["scale"])
			var cap := int(band["cap"])
			if scale <= prev_scale:
				out.append("finds_cap_by_realm_scale: scales are not ascending at %s" % str(scale))
			if cap < 1 or cap < prev_cap:
				out.append("finds_cap_by_realm_scale: cap %d at scale %s is below 1 or below the band before" % [cap, str(scale)])
			prev_scale = scale
			prev_cap = cap
			max_cap = maxi(max_cap, cap)
	var chance_v: Variant = inv_cfg.get("finds_chance", null)
	if not (chance_v is Dictionary):
		out.append("finds_chance is missing or not a Dictionary")
	else:
		var chance: Dictionary = chance_v
		var base_v: Variant = chance.get("base_by_slot_pct", null)
		var base: Array = base_v if base_v is Array else []
		if base.size() < maxi(max_cap, 1):
			out.append("finds_chance.base_by_slot_pct has %d slots; the largest cap needs %d" % [base.size(), max_cap])
		var prev_base := 101
		for v in base:
			if not _is_whole(v) or int(v) < 0 or int(v) > 100 or int(v) > prev_base:
				out.append("finds_chance.base_by_slot_pct: %s is not a whole 0..100 at or below the slot before" % str(v))
				break
			prev_base = int(v)
		var mods_v: Variant = chance.get("rank_modifier_pct", null)
		var mods: Dictionary = mods_v if mods_v is Dictionary else {}
		if mods.is_empty():
			out.append("finds_chance.rank_modifier_pct is missing or empty")
		for rank in mods.keys():
			if not _is_whole(mods[rank]) or absi(int(mods[rank])) > 100:
				out.append("finds_chance.rank_modifier_pct.%s is not a whole -100..100" % str(rank))
		var max_v: Variant = chance.get("max_pct", null)
		if not _is_whole(max_v) or int(max_v) < 1 or int(max_v) > 100:
			out.append("finds_chance.max_pct is not a whole 1..100")
		var floor_v: Variant = chance.get("first_find_floor_pct", null)
		var floor_rank := str(chance.get("first_find_floor_rank", ""))
		if not _is_whole(floor_v) or not mods.has(floor_rank) or not _is_whole(mods[floor_rank]) \
				or base.is_empty() or not _is_whole(base[0]) or not _is_whole(max_v):
			out.append("finds_chance: first_find_floor_pct or first_find_floor_rank is missing or unusable")
		elif clampi(int(base[0]) + int(mods[floor_rank]), 0, int(max_v)) < int(floor_v):
			out.append("finds_chance: first find at rank %s is %d%%, below the floor %d%%" % [
				floor_rank, clampi(int(base[0]) + int(mods[floor_rank]), 0, int(max_v)), int(floor_v)])
	for p in out:
		_fail(logger, t, "balance.inventory", p)
	return out

# data.inventory.pick (PickupPick) and each calling's afraid_pick_signature. One problem string per broken rule;
# [] = valid. `calling_behavior` is data.maturity_expression.calling_behavior ({} skips the signature check).
# Test-only caller, like validate_finds; the game does not run it at load.
static func validate_pick(pick: Dictionary, calling_behavior: Dictionary = {}, logger: StructuredLogger = null, t: int = -1) -> Array:
	var out: Array = []
	var limit_v: Variant = pick.get("state_abs_limit", null)
	var limit := INF
	if _is_finite_num(limit_v) and float(limit_v) > 0.0:
		limit = float(limit_v)
	else:
		out.append("pick.state_abs_limit is not a finite number above 0")
	var tables := {
		"calling_pick": PickupPick.CALLINGS, "archetype_pick": PickupPick.ARCHETYPES,
		"vector_pick_muls": PickupPick.VECTORS, "trait_pick_muls": PickupPick.TRAITS, "stat_pick_muls": PickupPick.STATS,
	}
	for key: String in tables:
		var table_v: Variant = pick.get(key, null)
		if not (table_v is Dictionary):
			out.append("pick.%s is missing or not a Dictionary" % key)
			continue
		var table: Dictionary = table_v
		var want: Array = tables[key]
		for row_id: String in want:
			if not table.has(row_id):
				out.append("pick.%s has no row %s" % [key, row_id])
		for row_id in table.keys():
			if not want.has(str(row_id)):
				out.append("pick.%s has an unknown row %s" % [key, str(row_id)])
			else:
				_check_kind_row(out, "pick.%s.%s" % [key, str(row_id)], table[row_id], true, INF)
	for key in ["afraid_pick", "bold_pick"]:
		_check_kind_row(out, "pick.%s" % key, pick.get(key, null), true, limit)
	_check_kind_row(out, "pick.kind_weight", pick.get("kind_weight", null), false, INF)
	if pick.get("kind_weight", null) is Dictionary:
		for kind in (pick["kind_weight"] as Dictionary).keys():
			if _is_finite_num(pick["kind_weight"][kind]) and float(pick["kind_weight"][kind]) <= 0.0:
				out.append("pick.kind_weight.%s is not above 0" % str(kind))
	for key in ["worth_weight", "grade_step", "quantity_gain", "sense_base", "freeze_at"]:
		var v: Variant = pick.get(key, null)
		var ok := _is_finite_num(v)
		if ok:
			var f := float(v)
			ok = (f > 0.0 if key == "worth_weight" else f >= 0.0) and (f <= 1.0 if key == "sense_base" else true) \
				and (f > 0.0 and f <= 1.0 if key == "freeze_at" else true)
		if not ok:
			out.append("pick.%s is missing or out of range (worth_weight > 0, grade_step and quantity_gain >= 0, sense_base 0..1, freeze_at above 0 up to 1)" % key)
	if not _is_whole(pick.get("quantity_cap", null)) or int(pick["quantity_cap"]) < 1:
		out.append("pick.quantity_cap is not a whole number of 1 or more")
	for calling in calling_behavior.keys():
		var entry: Variant = calling_behavior[calling]
		if entry is Dictionary and (entry as Dictionary).has("afraid_pick_signature"):
			_check_kind_row(out, "calling_behavior.%s.afraid_pick_signature" % str(calling),
				entry["afraid_pick_signature"], false, limit, true)
	for p in out:
		_fail(logger, t, "balance.inventory.pick", p)
	return out

# data.inventory.pickup (severe band, placement, camera, pointer_look). One problem string per broken rule; [] = valid.
# Test-only caller, like validate_finds; the game does not run it at load.
static func validate_pickup(inv_cfg: Dictionary, logger: StructuredLogger = null, t: int = -1) -> Array:
	var out: Array = []
	var pk_v: Variant = inv_cfg.get("pickup", null)
	if not (pk_v is Dictionary):
		out.append("pickup is missing or not a Dictionary")
	else:
		var pk: Dictionary = pk_v
		if not EmotionService.STATUS_LADDER.has(str(pk.get("severe_from_status", ""))):
			out.append("pickup.severe_from_status is not a status on EmotionService.STATUS_LADDER")
		var pl_v: Variant = pk.get("placement", null)
		if pl_v != null:
			var pl: Dictionary = pl_v if pl_v is Dictionary else {}
			var near: Variant = pl.get("near", null)
			var far: Variant = pl.get("far", null)
			if not _is_whole(near) or int(near) < 0:
				out.append("pickup.placement.near is not a whole number of 0 or more")
			if not _is_whole(far) or (_is_whole(near) and int(far) < int(near)):
				out.append("pickup.placement.far is not a whole number at or above near")
			var sp: Variant = pl.get("spacing", null)
			if not _is_whole(sp) or int(sp) < 1:
				out.append("pickup.placement.spacing is not a whole number of 1 or more")
			var eo_v: Variant = pl.get("entry_offset", null)
			if eo_v != null:
				var eo: Dictionary = eo_v if eo_v is Dictionary else {}
				if not _is_whole(eo.get("col", null)) or not _is_whole(eo.get("row", null)):
					out.append("pickup.placement.entry_offset is not { col, row } of whole numbers")
		var cam_v: Variant = pk.get("camera", null)
		if cam_v != null:
			var cam: Dictionary = cam_v if cam_v is Dictionary else {}
			if not _is_finite_num(cam.get("floor_zoom", null)) or float(cam.get("floor_zoom", 0)) <= 0.0:
				out.append("pickup.camera.floor_zoom is not a number above 0")
			if not _is_finite_num(cam.get("margin_px", null)) or float(cam.get("margin_px", -1)) < 0.0:
				out.append("pickup.camera.margin_px is not a number of 0 or more")
			if not _is_finite_num(cam.get("tween_seconds", null)) or float(cam.get("tween_seconds", -1)) < 0.0:
				out.append("pickup.camera.tween_seconds is not a number of 0 or more")
		if pk.get("pointer_look", null) != null:
			_check_pointer_look(out, pk["pointer_look"])
	for p in out:
		_fail(logger, t, "balance.inventory.pickup", p)
	return out

# Every key of PickupSnapshotBuilder.POINTER_LOOK_RULES is optional. A given key must be a finite number in its range
# (whole where the rule says so). A `tables` entry must be keyed "n:land" (n >= 2, 0 <= land < n) and hold
# 3n - 1 - land rising times, the first above path.pointer_lead.
static func _check_pointer_look(out: Array, pl_v: Variant) -> void:
	if not (pl_v is Dictionary):
		out.append("pickup.pointer_look is not a Dictionary")
		return
	var pl: Dictionary = pl_v
	var rules_all: Dictionary = PickupSnapshotBuilder.POINTER_LOOK_RULES
	for group: String in rules_all:
		var g_v: Variant = pl.get(group, {})
		if not (g_v is Dictionary):
			out.append("pickup.pointer_look.%s is not a Dictionary" % group)
			continue
		for key: Variant in (g_v as Dictionary):
			var v: Variant = (g_v as Dictionary)[key]
			if not (rules_all[group] as Dictionary).has(key):
				out.append("pickup.pointer_look.%s has an unknown key %s" % [group, str(key)])
				continue
			var rule: Array = rules_all[group][key]
			if not _is_finite_num(v) or float(v) < float(rule[1]) or float(v) > float(rule[2]) or (bool(rule[3]) and not _is_whole(v)):
				out.append("pickup.pointer_look.%s.%s is not a %s from %s to %s" % [group, key,
					"whole number" if bool(rule[3]) else "number", str(rule[1]), str(rule[2])])
	if _look_num(pl, "path", "path_turn_max") < _look_num(pl, "path", "path_turn_min"):
		out.append("pickup.pointer_look.path.path_turn_max is below path_turn_min")
	if _look_num(pl, "mote", "arc_max") < _look_num(pl, "mote", "arc_min"):
		out.append("pickup.pointer_look.mote.arc_max is below arc_min")
	var tb_v: Variant = pl.get("tables", null)
	if tb_v == null:
		return
	if not (tb_v is Dictionary):
		out.append("pickup.pointer_look.tables is not a Dictionary")
		return
	for key: Variant in (tb_v as Dictionary):
		var parts := str(key).split(":")
		if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int() \
				or int(parts[0]) < 2 or int(parts[1]) < 0 or int(parts[1]) >= int(parts[0]):
			out.append("pickup.pointer_look.tables key %s is not n:land with n >= 2 and 0 <= land < n" % str(key))
			continue
		var want := 3 * int(parts[0]) - 1 - int(parts[1])
		var arr_v: Variant = (tb_v as Dictionary)[key]
		var ok := arr_v is Array and (arr_v as Array).size() == want
		var prev := _look_num(pl, "path", "pointer_lead")
		if ok:
			for x: Variant in arr_v:
				if not _is_finite_num(x) or float(x) <= prev:
					ok = false
					break
				prev = float(x)
		if not ok:
			out.append("pickup.pointer_look.tables.%s is not %d rising times above pointer_lead" % [str(key), want])

# The given number of pointer_look.<group>.<key>, else its default.
static func _look_num(pl: Dictionary, group: String, key: String) -> float:
	var g_v: Variant = pl.get(group, {})
	var v: Variant = (g_v as Dictionary).get(key, null) if g_v is Dictionary else null
	return float(v) if _is_finite_num(v) else float(PickupSnapshotBuilder.POINTER_LOOK_RULES[group][key][0])

# `row` must be a Dictionary of finite numbers with only the four kinds. It must name all four unless `subset`
# (a signature may name any subset). `zero_sum`: the values sum to 0. `limit`: no value is larger in size.
static func _check_kind_row(out: Array, where: String, row: Variant, zero_sum: bool, limit: float, subset: bool = false) -> void:
	if not (row is Dictionary):
		out.append("%s is missing or not a Dictionary" % where)
		return
	var sum := 0.0
	for kind in PickupPick.KINDS:
		if not (row as Dictionary).has(kind) and not subset:
			out.append("%s has no value for %s" % [where, kind])
	for kind in (row as Dictionary).keys():
		var v: Variant = row[kind]
		if not PickupPick.KINDS.has(str(kind)):
			out.append("%s has an unknown kind %s" % [where, str(kind)])
		elif not _is_finite_num(v):
			out.append("%s.%s is not a finite number" % [where, str(kind)])
		else:
			sum += float(v)
			if absf(float(v)) > limit:
				out.append("%s.%s is over the limit %s" % [where, str(kind), str(limit)])
	if zero_sum and absf(sum) > 0.000001:
		out.append("%s does not sum to 0 (sum %s)" % [where, str(sum)])

static func _is_finite_num(v: Variant) -> bool:
	return _is_num(v) and is_finite(float(v))

static func _is_num(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT

# JSON gives every number as a float: 60.0 is whole, 60.5 is not.
static func _is_whole(v: Variant) -> bool:
	return _is_num(v) and float(v) == float(int(v))
