# res://tests/DerivedStatTests.gd
# Tests for PROG-002: Derived Stat Pipeline
#   - DerivedStatService.compute_stats() is deterministic
#   - Rank bonus adds correctly (rank=2 > rank=1 for all stats; all per_rank defaults > 0)
#   - Level bonus adds correctly (max_hp higher at level=2; agi same since agi_per_level=0)
#   - EchoFactory.generate() stats match DerivedStatService.compute_stats() at rank=1, level=1
#
# All tests are pure unit tests (no runtime needed).
# Run via Debug Panel: tests

extends RefCounted
class_name DerivedStatTests

static func register(runner: CoreTestRunner) -> void:
	runner.register_test("derived/determinism",             Callable(DerivedStatTests, "_t_determinism"))
	runner.register_test("derived/rank_scaling",            Callable(DerivedStatTests, "_t_rank_scaling"))
	runner.register_test("derived/level_scaling",           Callable(DerivedStatTests, "_t_level_scaling"))
	runner.register_test("derived/factory_matches_service", Callable(DerivedStatTests, "_t_factory_matches_service"))
	runner.register_test("derived/growth_table",            Callable(DerivedStatTests, "_t_growth_table"))
	runner.register_test("derived/calling_table",           Callable(DerivedStatTests, "_t_calling_table"))
	runner.register_test("derived/int_counts_all_steps",    Callable(DerivedStatTests, "_t_int_counts_all_steps"))
	runner.register_test("derived/direction_points",        Callable(DerivedStatTests, "_t_direction_points"))
	runner.register_test("derived/unrecorded_choice",       Callable(DerivedStatTests, "_t_unrecorded_choice"))
	runner.register_test("derived/choice_keeps_health_share", Callable(DerivedStatTests, "_t_choice_keeps_health_share"))


# -------------------------
# Tests
# -------------------------

# Test 1: determinism
# Steps:
#   1. Call compute_stats() twice with identical inputs.
#   2. Assert all 6 output keys are bit-identical across both calls.
static func _t_determinism() -> Dictionary:
	var traits := { "courage": 50, "wisdom": 40, "faith": 60 }
	var cfg := _stat_cfg()

	var s1 := DerivedStatService.compute_stats(traits, 1, 1, cfg)
	var s2 := DerivedStatService.compute_stats(traits, 1, 1, cfg)

	for key in s1.keys():
		if s1.get(key) != s2.get(key):
			return {
				"ok": false,
				"error": "Non-deterministic output for key '%s': %s vs %s" % [key, str(s1.get(key)), str(s2.get(key))]
			}

	return { "ok": true }


# Test 2: rank_scaling
# Steps:
#   1. Compute stats at rank=1 and rank=2 (same traits/level=1).
#   2. Assert max_hp at rank=2 > rank=1.
#   3. Assert all other stats at rank=2 >= rank=1.
static func _t_rank_scaling() -> Dictionary:
	var traits := { "courage": 50, "wisdom": 50, "faith": 50 }
	var cfg := _stat_cfg()

	var s1 := DerivedStatService.compute_stats(traits, 1, 1, cfg)
	var s2 := DerivedStatService.compute_stats(traits, 2, 1, cfg)

	if int(s2.get("max_hp", 0)) <= int(s1.get("max_hp", 0)):
		return {
			"ok": false,
			"error": "max_hp did not increase from rank=1 (%d) to rank=2 (%d)" % [s1.get("max_hp"), s2.get("max_hp")]
		}

	for key in ["atk", "def", "agi", "int", "cha"]:
		if int(s2.get(key, 0)) < int(s1.get(key, 0)):
			return {
				"ok": false,
				"error": "'%s' decreased from rank=1 (%d) to rank=2 (%d)" % [key, s1.get(key), s2.get(key)]
			}

	return { "ok": true }


# Test 3: level_scaling
# Steps:
#   1. Compute stats at level=1 and level=2 (same traits/rank=1).
#   2. Assert max_hp at level=2 > level=1.
#   3. Assert agi is identical at level=1 and level=2 (agi_per_level default = 0).
static func _t_level_scaling() -> Dictionary:
	var traits := { "courage": 50, "wisdom": 50, "faith": 50 }
	var cfg := _stat_cfg()

	var s1 := DerivedStatService.compute_stats(traits, 1, 1, cfg)
	var s2 := DerivedStatService.compute_stats(traits, 1, 2, cfg)

	if int(s2.get("max_hp", 0)) <= int(s1.get("max_hp", 0)):
		return {
			"ok": false,
			"error": "max_hp did not increase from level=1 (%d) to level=2 (%d)" % [s1.get("max_hp"), s2.get("max_hp")]
		}

	if int(s2.get("agi", -1)) != int(s1.get("agi", -2)):
		return {
			"ok": false,
			"error": "agi should be identical at level=1 and level=2 (agi_per_level=0), got %d vs %d" % [s1.get("agi"), s2.get("agi")]
		}

	return { "ok": true }


# Test 4: factory_matches_service
# Steps:
#   1. Generate an echo via EchoFactory.generate() with a known seed + config.
#   2. Extract echo.traits and the birth_stats sub-dict from the same config.
#   3. Call DerivedStatService.compute_stats(echo.traits, 1, 1, birth_cfg).
#   4. Assert all 6 keys match echo.stats exactly — confirms EchoFactory delegates correctly.
static func _t_factory_matches_service() -> Dictionary:
	var cfg := _summoning_cfg()
	var echo := EchoFactory.generate("test-seed-prog002", "campaign.summon.0", 0, "summon", cfg)
	echo["id"] = "echo_prog002"

	var birth_cfg: Dictionary = cfg.get("birth_stats", {})
	var from_service: Dictionary = DerivedStatService.compute_stats(echo.get("traits", {}), 1, 1, birth_cfg)
	var from_factory: Dictionary = echo.get("stats", {})

	for key in ["max_hp", "atk", "def", "agi", "int", "cha"]:
		var sv: int = int(from_service.get(key, -1))
		var fv: int = int(from_factory.get(key, -2))
		if sv != fv:
			return {
				"ok": false,
				"error": "Mismatch on '%s': service=%d, factory=%d" % [key, sv, fv]
			}

	return { "ok": true }


# Balance core point 4: approved table of the average Echo (traits 50) with the shipped numbers.
static func _t_growth_table() -> Dictionary:
	var cfg := _shipped_birth_stats()
	# [Standing, max_hp, atk, def]
	for row in [[1, 100, 19, 9], [3, 145, 28, 12], [6, 253, 48, 22], [9, 442, 84, 38]]:
		var s := DerivedStatService.compute_stats(_average_traits(), row[0], 1, cfg)
		var got := [row[0], int(s["max_hp"]), int(s["atk"]), int(s["def"])]
		if got != row:
			return { "ok": false, "error": "growth: expected %s, got %s" % [str(row), str(got)] }
	return { "ok": true }


# Balance core point 5: approved table, average Echo with a Strong Pull, Step 1.
static func _t_calling_table() -> Dictionary:
	var cfg := _shipped_birth_stats()
	# [calling, Standing, max_hp, atk, def, agi, cha, speed]
	var rows := [
		["okofor", 6, 253, 40, 28, 18, 20, 12], ["aduro", 3, 129, 34, 10, 14, 11, 13],
		["aduro", 9, 348, 128, 25, 22, 17, 23], ["sum_okwanfo", 6, 242, 55, 17, 24, 14, 12],
		["kra_soro", 6, 221, 58, 20, 21, 14, 12], ["okomfo", 9, 499, 66, 49, 18, 25, 15],
		["onyamesu", 6, 331, 37, 23, 15, 23, 12],
	]
	for row in rows:
		var echo := { "calling": row[0], "calling_fit": "preferred",
			"calling_step": CallingGrowthRules.step_index(3, 1, 5) }
		var s := ProgressionService.stats_of(_with_traits(echo), row[1], 1, cfg)
		var got := [row[0], row[1], int(s["max_hp"]), int(s["atk"]), int(s["def"]),
			int(s["agi"]), int(s["cha"]), int(s["speed"])]
		if got != row:
			return { "ok": false, "error": "calling: expected %s, got %s" % [str(row), str(got)] }
	return { "ok": true }


# A new Standing must not take away the intelligence of the Steps before it.
static func _t_int_counts_all_steps() -> Dictionary:
	var cfg := _shipped_birth_stats()
	var last := int(DerivedStatService.compute_stats(_average_traits(), 1, 5, cfg)["int"])
	var next := int(DerivedStatService.compute_stats(_average_traits(), 2, 1, cfg)["int"])
	# 17 at birth, + 4 Steps = 21 at Standing 1 Step 5, + 1 for the new Standing = 22.
	if last != 21 or next != 22:
		return { "ok": false, "error": "int: expected 21 then 22, got %d then %d" % [last, next] }
	return { "ok": true }


static func _t_direction_points() -> Dictionary:
	var cfg: Dictionary = _shipped_birth_stats()["calling_growth"]
	var at3: int = CallingGrowthRules.step_index(3, 1, 5)
	# [fit, chosen at, Standing, Step, points]
	var rows := [
		["preferred", at3, 3, 1, 20.0], ["preferred", at3, 6, 1, 30.0], ["preferred", at3, 9, 1, 40.0],
		["compatible", at3, 3, 1, 14.0], ["compatible", at3, 3, 4, 14.0 + 6.0 + 2.0],
		["incompatible", at3, 6, 1, 20.0 + 10.0],
		# A late choice: only the Steps after it count.
		["ambivalent", at3 + 3, 3, 4, 8.0], ["preferred", at3 + 10, 5, 1, 20.0],
		["preferred", at3 + 10, 7, 1, 20.0 + 20.0 / 3.0],
	]
	for row in rows:
		var got: float = CallingGrowthRules.points(cfg, row[0], row[1], row[2], row[3])
		if not is_equal_approx(got, row[4]):
			return { "ok": false, "error": "points: %s gave %f" % [str(row), got] }
	return { "ok": true }


# A Calling without a record of its choice counts as a Strong Pull chosen at Standing 3.
static func _t_unrecorded_choice() -> Dictionary:
	var cfg := _shipped_birth_stats()
	var echo := _with_traits({ "calling": "okofor" })
	var s := ProgressionService.stats_of(echo, 6, 1, cfg)
	var got := [int(s["max_hp"]), int(s["atk"]), int(s["def"])]
	if got != [253, 40, 28]:
		return { "ok": false, "error": "unrecorded choice: expected [253, 40, 28], got %s" % str(got) }
	return { "ok": true }


# Jeffrey, 2026-12-29: a Calling that changes max Health keeps the same share of Health.
static func _t_choice_keeps_health_share() -> Dictionary:
	var cfg := _shipped_birth_stats()
	# [calling, current before, max after, current after] on an Echo with max 145 (Standing 3).
	for row in [["onyamesu", 145, 173, 173], ["onyamesu", 116, 173, 138],
			["aduro", 116, 129, 103], ["aduro", 1, 129, 1]]:
		var echo := _with_traits({ "calling": row[0] })
		echo["rank"] = 3
		echo["level"] = 1
		echo["stats"] = DerivedStatService.compute_stats(_average_traits(), 3, 1, cfg)
		echo[HealthService.LOST_KEY] = 145 - int(row[1])
		ProgressionService.apply_calling_choice(echo, "preferred", cfg)
		var got := [int(echo["stats"]["max_hp"]), HealthService.current_of(echo)]
		if got != [row[2], row[3]]:
			return { "ok": false, "error": "share: %s gave %s" % [str(row), str(got)] }
	return { "ok": true }


# -------------------------
# Helpers
# -------------------------

static func _average_traits() -> Dictionary:
	return { "courage": 50, "wisdom": 50, "faith": 50 }


static func _with_traits(echo: Dictionary) -> Dictionary:
	echo["traits"] = _average_traits()
	return echo


static func _shipped_birth_stats() -> Dictionary:
	var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	return parsed["data"]["summoning"]["birth_stats"]


## Minimal stat config. All other values use DerivedStatService safe defaults,
## so passing only hp_base is sufficient for determinism and scaling tests.
static func _stat_cfg() -> Dictionary:
	return { "hp_base": 100 }


## Full summoning config matching balance.json shape — includes birth_stats.
## Used by factory_matches_service to ensure EchoFactory and the service receive identical input.
static func _summoning_cfg() -> Dictionary:
	return {
		"trait_min": 30,
		"trait_max": 70,
		"calling_weights":      { "uncalled": 0.90, "called": 0.05, "chosen": 0.05 },
		"class_origin_weights": { "protector": 1.0, "vanguard": 1.0, "seeker": 1.0, "pillar": 1.0 },
		"birth_stats":          { "hp_base": 100 }
	}
