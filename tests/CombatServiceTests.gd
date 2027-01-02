# res://tests/CombatServiceTests.gd
# COMBAT-003: Tests for CombatService — the full action resolver.
#
#   1. combat/resolve_melee_base          — atk=10, def=5, neutral morale/fear → damage=5; HP reduced; is_kill=false.
#   2. combat/resolve_melee_clamped       — atk=3, def=10 → glancing hit, minimum 1 damage.
#   3. combat/resolve_melee_modifiers     — morale=80 and fear=60 cancel; morale 80 alone raises damage.
#   4. combat/resolve_melee_kills         — hp_before=3, damage sufficient → hp_after=0, is_dead=true, death_round set, is_kill=true.
#   5. combat/resolve_guard_reduces_dmg   — guarding defender (guard_state=true) takes reduced damage vs unguarded.
#   6. combat/resolve_refuse              — resolve_action("actor.refuse",...) returns { refused:true }, no HP mutation.
#
# All tests are pure unit tests — no runtime or save file needed.
# Run via Debug Panel: tests

extends RefCounted
class_name CombatServiceTests

static func register(runner: CoreTestRunner) -> void:
	runner.register_test("combat/resolve_melee_base",        Callable(CombatServiceTests, "_t_resolve_melee_base"))
	runner.register_test("combat/resolve_melee_clamped",     Callable(CombatServiceTests, "_t_resolve_melee_clamped"))
	runner.register_test("combat/resolve_melee_modifiers",   Callable(CombatServiceTests, "_t_resolve_melee_modifiers"))
	runner.register_test("combat/resolve_melee_kills",       Callable(CombatServiceTests, "_t_resolve_melee_kills"))
	runner.register_test("combat/resolve_guard_reduces_dmg", Callable(CombatServiceTests, "_t_resolve_guard_reduces_dmg"))
	runner.register_test("combat/resolve_refuse",            Callable(CombatServiceTests, "_t_resolve_refuse"))
	runner.register_test("combat/damage_table", Callable(CombatServiceTests, "_t_damage_table"))
	runner.register_test("combat/guard_holds_until_own_turn", Callable(CombatServiceTests, "_t_guard_holds_until_own_turn"))
	runner.register_test("combat/guard_table", Callable(CombatServiceTests, "_t_guard_table"))
	runner.register_test("combat/melee_share_by_morale_and_fear", Callable(CombatServiceTests, "_t_melee_share_by_morale_and_fear"))
	runner.register_test("combat/minimum_damage_after_multiplier", Callable(CombatServiceTests, "_t_minimum_damage_after_multiplier"))
	# V2-STAGE-004 Distinctiveness §4-H: carrier double-damage.
	runner.register_test("combat/carrier_double_damage_applies",    Callable(CombatServiceTests, "_t_carrier_double_damage_applies"))
	runner.register_test("combat/carrier_double_damage_default_mult", Callable(CombatServiceTests, "_t_carrier_double_damage_default_mult"))
	runner.register_test("combat/non_carrier_no_double_damage",     Callable(CombatServiceTests, "_t_non_carrier_no_double_damage"))


# -------------------------
# Helpers
# -------------------------

static func _make_attacker(atk: int, morale: int = 50, fear: int = 0) -> Dictionary:
	return {
		"id":         "attacker_01",
		"faction":    "echo",
		"actor_type": "echo",
		"stats":      { "atk": atk },   # atk/def nested under stats — matches real actor shape
		"morale":     morale,            # morale/fear are flat top-level emotion fields
		"fear":        fear,
		"guard_state": false,
	}

static func _make_defender(def: int, hp: int, guard_state: bool = false) -> Dictionary:
	return {
		"id":         "defender_01",
		"faction":    "enemy",
		"actor_type": "enemy",
		"stats":      { "def": def },   # def nested under stats — matches real actor shape
		"current_hp":  hp,
		"is_dead":     false,
		"guard_state": guard_state,
	}


# -------------------------
# Tests
# -------------------------

# Test 1: resolve_melee_base
# atk=10, def=5, morale=50 (neutral), fear=0 → 10 x 25/30 = 8.3, multiplier 1.0 → damage=8.
static func _t_resolve_melee_base() -> Dictionary:
	var attacker := _make_attacker(10)
	var defender := _make_defender(5, 20)

	var result: Dictionary = CombatService.resolve_action("melee_attack", attacker, defender, 1)

	if str(result.get("action_type", "")) != "melee_attack":
		return { "ok": false, "error": "Expected action_type='melee_attack', got: %s" % result.get("action_type") }
	if int(result.get("damage", -1)) != 8:
		return { "ok": false, "error": "Expected damage=8, got: %d" % int(result.get("damage", -1)) }
	if int(result.get("defender_hp_after", -1)) != 12:
		return { "ok": false, "error": "Expected defender_hp_after=12, got: %d" % int(result.get("defender_hp_after", -1)) }
	if int(defender["current_hp"]) != 12:
		return { "ok": false, "error": "Defender dict not mutated: expected current_hp=12, got: %d" % int(defender["current_hp"]) }
	# Non-lethal hit must carry is_kill=false (key present, not just absent).
	if not result.has("is_kill"):
		return { "ok": false, "error": "Result missing is_kill key on non-lethal hit" }
	if bool(result.get("is_kill", true)):
		return { "ok": false, "error": "Expected is_kill=false on non-lethal hit" }

	return { "ok": true }


# Test 2: resolve_melee_clamped
# atk=0 → base = 0: the hit is glancing and deals the minimum of 1.
static func _t_resolve_melee_clamped() -> Dictionary:
	var attacker := _make_attacker(0)
	var defender := _make_defender(10, 20)

	var result: Dictionary = CombatService.resolve_action("melee_attack", attacker, defender, 1)

	if int(result.get("damage", -1)) != 1:
		return { "ok": false, "error": "Expected damage=1 (minimum), got: %d" % int(result.get("damage", -1)) }
	if not bool(result.get("glancing", false)):
		return { "ok": false, "error": "Expected glancing=true without attack" }
	if int(defender["current_hp"]) != 19:
		return { "ok": false, "error": "Expected HP 19, got: %d" % int(defender["current_hp"]) }

	return { "ok": true }


# Test 3: resolve_melee_modifiers
# atk=10, def=5, morale=80 → +0.15*0.6; fear=60 → -0.15*0.6. The two cancel: damage 5.
# Verify against neutral baseline (morale=50, fear=0) to confirm formula paths.
static func _t_resolve_melee_modifiers() -> Dictionary:
	var base_attacker   := _make_attacker(10, 50, 0)   # neutral
	var modfear_attacker := _make_attacker(10, 80, 60)  # morale=80, fear=60

	var def_base   := _make_defender(5, 20)
	var def_modfear := _make_defender(5, 20)

	var r_base:    Dictionary = CombatService.resolve_action("melee_attack", base_attacker, def_base, 1)
	var r_modfear: Dictionary = CombatService.resolve_action("melee_attack", modfear_attacker, def_modfear, 1)

	# With morale=80 and fear=60 the two shares cancel.
	var base_dmg:    int = int(r_base.get("damage", -1))
	var modfear_dmg: int = int(r_modfear.get("damage", -1))

	if base_dmg != 8:
		return { "ok": false, "error": "Baseline: expected damage=8, got: %d" % base_dmg }
	if modfear_dmg != 8:
		return { "ok": false, "error": "With morale=80 + fear=60: expected damage=8 (net 0 delta), got: %d" % modfear_dmg }

	# High morale alone boosts damage: base 20, round(20 * 1.09) = 22.
	var hi_morale := _make_attacker(24, 80, 0)
	var def_hm    := _make_defender(5, 20)
	var r_hm:    Dictionary = CombatService.resolve_action("melee_attack", hi_morale, def_hm, 1)
	if int(r_hm.get("damage", -1)) != 22:
		return { "ok": false, "error": "High morale (80): expected damage=22, got: %d" % int(r_hm.get("damage", -1)) }

	return { "ok": true }


# base 20 (def 0): damage is 20 x (1 + 0.15 x morale lean - 0.15 x fear share).
static func _t_melee_share_by_morale_and_fear() -> Dictionary:
	# [morale, fear, expected]
	for row: Array in [[0, 0, 17], [50, 0, 20], [100, 0, 23], [50, 100, 17], [0, 100, 14], [100, 100, 20]]:
		var result: Dictionary = CombatService.resolve_action("melee_attack",
			_make_attacker(20, row[0], row[1]), _make_defender(0, 100), 1)
		if int(result.get("damage", -1)) != int(row[2]) or bool(result.get("glancing", true)):
			return { "ok": false, "error": "morale %d fear %d: expected %d, got %s" % [row[0], row[1], row[2], result] }
	return { "ok": true }


# atk x 25 / (25 + def).
static func _t_damage_table() -> Dictionary:
	# [atk, def, expected]
	for row: Array in [[20, 0, 20], [20, 25, 10], [12, 5, 10], [28, 12, 19], [84, 38, 33]]:
		var result: Dictionary = CombatService.resolve_action("melee_attack",
			_make_attacker(row[0]), _make_defender(row[1], 100), 1)
		if int(result.get("damage", -1)) != int(row[2]):
			return { "ok": false, "error": "atk %d def %d: expected %d, got %s" % [row[0], row[1], row[2], result] }
	return { "ok": true }


# A guarding Echo stops 40% at Standing 1 and 2.5 points more per Standing; an enemy stops 40%.
static func _t_guard_table() -> Dictionary:
	# [faction, Standing, damage of a 40-attack blow on defence 0]
	for row: Array in [["echo", 1, 24], ["echo", 3, 22], ["echo", 6, 19], ["echo", 9, 16],
			["echo", 12, 16], ["enemy", 1, 24], ["enemy", 9, 24]]:
		var defender := _make_defender(0, 100, true)
		defender["faction"] = row[0]
		defender["rank"] = row[1]
		var result: Dictionary = CombatService.resolve_action("melee_attack", _make_attacker(40), defender, 1)
		if int(result.get("damage", -1)) != int(row[2]):
			return { "ok": false, "error": "%s Standing %d: expected %d, got %s" % [row[0], row[1], row[2], result] }
	return { "ok": true }


# A guard outlasts the round and ends at the guard's own next turn. Driven through FlowRuntime.
static func _t_guard_holds_until_own_turn() -> Dictionary:
	var env: Dictionary = CombatRoundtripIntegrationTests._setup("guard_hold", true)
	if env.is_empty():
		return { "ok": false, "error": "no fight" }
	var runtime: FlowRuntime = env["runtime"]
	var ectx: EncounterContext = env["ectx"]
	runtime.dispatch({ "type": "combat.init" })
	for actor: Dictionary in ectx.actors:
		actor["guard_state"] = true
	# confirm_round starts the round and resolves the first turn.
	runtime.dispatch({ "type": "combat.confirm_round" })
	if ectx.last_round_results.is_empty():
		return { "ok": false, "error": "no turn resolved" }
	var index: int = int(ectx.combat_state.get("active_initiative_index", -1))
	var first_id: String = str((ectx.combat_state.get("initiative_order", [])[index] as Dictionary).get("id", ""))
	var guarded_again: bool = str(ectx.last_round_results.back().get("action_type", "")) == "actor.guard"
	for actor: Dictionary in ectx.actors:
		var want: bool = guarded_again if str(actor.get("id", "")) == first_id else true
		if bool(actor.get("guard_state", false)) != want:
			return { "ok": false, "error": "%s: guard_state %s, expected %s" % [actor.get("id"), actor.get("guard_state"), want] }
	return { "ok": true }


# base 1 x 0.75 truncates to 0; the minimum applies after the multiplier.
static func _t_minimum_damage_after_multiplier() -> Dictionary:
	var attacker := _make_attacker(1)
	attacker["_spirit_damage_mul"] = 0.75
	var result: Dictionary = CombatService.resolve_action("melee_attack", attacker, _make_defender(0, 10), 1)
	if int(result.get("damage", -1)) != 1 or bool(result.get("glancing", true)):
		return { "ok": false, "error": "expected a non-glancing 1, got %s" % result }
	return { "ok": true }


# Test 4: resolve_melee_kills
# hp_before=3, atk=10, def=0 → base=10, damage=10 → hp_after=0, is_dead=true, death_round set.
static func _t_resolve_melee_kills() -> Dictionary:
	var attacker := _make_attacker(10)
	var defender := _make_defender(0, 3)

	var result: Dictionary = CombatService.resolve_action("melee_attack", attacker, defender, 2)

	if int(result.get("defender_hp_after", -1)) != 0:
		return { "ok": false, "error": "Expected defender_hp_after=0, got: %d" % int(result.get("defender_hp_after", -1)) }
	if not bool(defender.get("is_dead", false)):
		return { "ok": false, "error": "Expected defender is_dead=true after lethal hit" }
	if int(defender.get("death_round", -1)) != 2:
		return { "ok": false, "error": "Expected death_round=2, got: %d" % int(defender.get("death_round", -1)) }
	# Kill signal: result must carry is_kill=true — single source of truth for
	# kill barks / kill ripple / kill XP consumers in FlowRuntime.
	if not bool(result.get("is_kill", false)):
		return { "ok": false, "error": "Expected is_kill=true on lethal hit" }

	return { "ok": true }


# Test 5: resolve_guard_reduces_dmg
# A guarding enemy stops 40%: 8.3 x 0.6 = 5, against 8 without a guard.
static func _t_resolve_guard_reduces_dmg() -> Dictionary:
	var attacker_a := _make_attacker(10)
	var attacker_b := _make_attacker(10)
	var def_unguarded := _make_defender(5, 30, false)
	var def_guarded   := _make_defender(5, 30, true)

	var r_unguarded: Dictionary = CombatService.resolve_action("melee_attack", attacker_a, def_unguarded, 1)
	var r_guarded:   Dictionary = CombatService.resolve_action("melee_attack", attacker_b, def_guarded, 1)

	var dmg_unguarded: int = int(r_unguarded.get("damage", -1))
	var dmg_guarded:   int = int(r_guarded.get("damage", -1))

	if dmg_unguarded != 8:
		return { "ok": false, "error": "Unguarded: expected damage=8, got: %d" % dmg_unguarded }
	if dmg_guarded != 5:
		return { "ok": false, "error": "Guarded: expected damage=5, got: %d" % dmg_guarded }

	return { "ok": true }


# ─── V2-STAGE-004 Distinctiveness §4-H: carrier double-damage ───────────────────

# Test 7: carrier_double_damage_applies
# Attacker with _carrier_double_damage==true deals 2× melee damage (default mult=2.0).
# atk=10, def=0, morale=50, fear=0 → base damage=10; with double_damage: damage=20.
static func _t_carrier_double_damage_applies() -> Dictionary:
	var attacker := _make_attacker(10)
	attacker["_carrier_double_damage"] = true
	var defender := _make_defender(0, 40)

	var result: Dictionary = CombatService.resolve_action("melee_attack", attacker, defender, 1)

	if int(result.get("damage", -1)) != 20:
		return { "ok": false, "error": "Expected damage=20 (carrier double), got: %d" % int(result.get("damage", -1)) }
	if int(defender["current_hp"]) != 20:
		return { "ok": false, "error": "Expected defender_hp=20 after doubled damage, got: %d" % int(defender["current_hp"]) }
	return { "ok": true }


# Test 8: carrier_double_damage_default_mult
# Attacker with _carrier_double_damage==true and NO explicit _double_damage_mult uses 2.0.
# atk=6, def=1, morale=50, fear=0 → 6 x 25/26 = 5.8, rounded 6; with 2.0 mult: damage=12.
static func _t_carrier_double_damage_default_mult() -> Dictionary:
	var attacker := _make_attacker(6)
	attacker["_carrier_double_damage"] = true
	# No _double_damage_mult field — must default to 2.0.
	var defender := _make_defender(1, 30)

	var result: Dictionary = CombatService.resolve_action("melee_attack", attacker, defender, 1)

	if int(result.get("damage", -1)) != 12:
		return { "ok": false, "error": "Expected damage=12 (base 6 × 2.0 default), got: %d" % int(result.get("damage", -1)) }
	return { "ok": true }


# Test 9: non_carrier_no_double_damage
# Attacker WITHOUT _carrier_double_damage flag produces normal (non-doubled) damage.
# Verifies the guard is off by default — other paths byte-identical.
# atk=10, def=0 → base=10; no carrier flag → damage=10 (not 20).
static func _t_non_carrier_no_double_damage() -> Dictionary:
	var attacker := _make_attacker(10)
	# _carrier_double_damage absent / defaults false.
	var defender := _make_defender(0, 40)

	var result: Dictionary = CombatService.resolve_action("melee_attack", attacker, defender, 1)

	if int(result.get("damage", -1)) != 10:
		return { "ok": false, "error": "Expected damage=10 (no carrier flag), got: %d" % int(result.get("damage", -1)) }
	return { "ok": true }


# Test 6: resolve_refuse
# resolve_action("actor.refuse",...) returns { action_type, refused:true, actor_id }.
# Defender HP must remain unmutated (no damage applied).
static func _t_resolve_refuse() -> Dictionary:
	var attacker := _make_attacker(10)
	attacker["id"] = "echo_refuse_01"
	var defender := _make_defender(5, 20)

	var result: Dictionary = CombatService.resolve_action("actor.refuse", attacker, defender, 1)

	if str(result.get("action_type", "")) != "actor.refuse":
		return { "ok": false, "error": "Expected action_type='actor.refuse', got: %s" % str(result.get("action_type")) }
	if not bool(result.get("refused", false)):
		return { "ok": false, "error": "Expected refused=true in result" }
	if str(result.get("actor_id", "")) != "echo_refuse_01":
		return { "ok": false, "error": "Expected actor_id='echo_refuse_01', got: %s" % str(result.get("actor_id")) }
	if int(defender["current_hp"]) != 20:
		return { "ok": false, "error": "Defender HP mutated by refuse — should be 20, got: %d" % int(defender["current_hp"]) }

	return { "ok": true }
