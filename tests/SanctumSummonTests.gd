class_name SanctumSummonTests
extends TestSuite

# A local config keeps the EchoFactory tests independent of ConfigService.
const FACTORY_CFG := {
	"trait_min": 30,
	"trait_max": 70,
	"calling_weights": { "uncalled": 0.9, "called": 0.05, "chosen": 0.05 },
	"birth_stats": { "hp_base": 100 },
}
# Equal to last_settle_unix, so a summon settles no time and gains no Ase.
const NOW := 555555
const ALL_OPEN := { "uncalled": true, "called": true, "chosen": true }


static func register(runner: CoreTestRunner) -> void:
	TestSuite.add(runner, "sanctum.summon", SanctumSummonTests)


# ---- Helpers ----

static func _echo(index: int, origin := "summon") -> Dictionary:
	return EchoFactory.generate("TEST_SEED", "campaign.%s.%d" % [origin, index], index, origin, FACTORY_CFG)


static func _fingerprint(e: Dictionary) -> Array:
	var out: Array = []
	for key: String in ["name", "gender", "calling_origin", "archetype_birth"]:
		out.append(str(e.get(key, "")))
	for key: String in ["courage", "wisdom", "faith"]:
		out.append(int((e.get("traits", {}) as Dictionary).get(key, 0)))
	for key: String in ["max_hp", "atk", "def", "agi", "int", "cha"]:
		out.append(int((e.get("stats", {}) as Dictionary).get(key, 0)))
	return out


static func _balance_section(section: String) -> Dictionary:
	var config := ConfigService.new()
	config.load_balance()
	return (config.get_balance().get("data", {}) as Dictionary).get(section, {}) as Dictionary


static func _set_roster(save: Dictionary, count: int) -> void:
	var roster: Array = []
	for i in count:
		roster.append({ "id": "echo_%04d" % (i + 1) })
	var sanctum: Dictionary = save.get("sanctum", {})
	sanctum["roster"] = roster
	save["sanctum"] = sanctum


## Writes data.summoning.grade_enabled into the config the runtime reads.
static func _set_grades(rt: FlowRuntime, table: Dictionary) -> void:
	rt.config_service._balance["data"]["summoning"]["grade_enabled"] = table


## Runtime in the SUMMON state with a pinned roster size and balance.
func _env(roster: int, ase: int) -> FlowRuntime:
	var rt := runtime("sanctum_summon")
	var save: Dictionary = rt.get_save_data()
	_set_roster(save, roster)
	var economy: Dictionary = save.get("economy", {})
	economy["ase"] = ase
	economy["last_settle_unix"] = NOW
	save["economy"] = economy
	rt.dispatch({ "type": "flow.go_state", "to": "flow.summon" })
	return rt


static func _ase(rt: FlowRuntime) -> int:
	return int(EconomyService.new(rt.get_save_data()).get_ase())


static func _data(snap: Dictionary) -> Dictionary:
	return snap.get("data", {}) as Dictionary


static func _select(rt: FlowRuntime, grade: String) -> Dictionary:
	return rt.dispatch({ "type": "sanctum.grade_select", "grade": grade })


static func _summon(rt: FlowRuntime, count := 1, now := NOW) -> Dictionary:
	return rt.dispatch({ "type": "sanctum.summon", "count": count, "now_unix": now })


static func _denial(snap: Dictionary) -> Dictionary:
	return _data(snap).get("summon_denied", {}) as Dictionary


static func _option_enabled(data: Dictionary) -> Dictionary:
	var out := {}
	for option: Dictionary in data.get("summon_grade_options", []):
		out[str(option["key"])] = option.get("enabled", null)
	return out


static func _scan_sources(dir_path: String, needle: String, hits: Array) -> void:
	for file in DirAccess.get_files_at(dir_path):
		if file.ends_with(".gd") and FileAccess.get_file_as_string(dir_path + "/" + file).contains(needle):
			hits.append(dir_path + "/" + file)
	for sub in DirAccess.get_directories_at(dir_path):
		_scan_sources(dir_path + "/" + sub, needle, hits)


# ---- EchoFactory ----

func t_echo_factory_same_path_is_identical() -> Dictionary:
	eq("same seed_root and path", _fingerprint(_echo(0)), _fingerprint(_echo(0)))
	return done()


func t_echo_factory_diff_path_differs() -> Dictionary:
	var first := _fingerprint(_echo(0))
	yes("different paths gave the same echo: %s" % str(first), first != _fingerprint(_echo(1)))
	return done()


func t_reserved_namespaces() -> Dictionary:
	for c: Array in [["starter", 0], ["summon", 12]]:
		var e := _echo(c[1], c[0])
		eq("%s seed_path" % c[0], str(e.get("seed_path", "")), "campaign.%s.%d" % [c[0], c[1]])
		eq("%s origin" % c[0], str(e.get("origin", "")), c[0])
	return done()


func t_gender_is_present_and_valid() -> Dictionary:
	var gender := str(_echo(2).get("gender", ""))
	yes("gender must be 'male' or 'female', got '%s'" % gender, gender in ["male", "female"])
	return done()


func t_placeholder_required_fields_exist() -> Dictionary:
	var e := _echo(3)
	for key: String in [
		"id", "name", "gender", "seed_path", "summon_index",
		"origin", "xp_total", "rank", "archetype_birth",
		"calling_origin", "traits", "stats", "rarity",
		"vector_scores", "generation_context",
	]:
		yes("missing required field: %s" % key, e.has(key))
	yes("traits must be Dictionary", e.get("traits") is Dictionary)
	yes("stats must be Dictionary", e.get("stats") is Dictionary)
	return done()


func t_base_hp_is_at_least_100() -> Dictionary:
	var max_hp := int((_echo(4).get("stats", {}) as Dictionary).get("max_hp", 0))
	yes("expected max_hp >= 100, got %d" % max_hp, max_hp >= 100)
	return done()


# ---- Paid summon ----

func t_summon_spends() -> Dictionary:
	# name, roster, balance, grade ("" keeps the default), count, cost
	for c: Array in [
		["paid_summon_spends_rising_prices", 3, 500, "", 2, 70 + 85],
		["uncalled_grade_spends_60", 1, 500, "uncalled", 1, 60],
		["called_grade_spends_150", 1, 500, "called", 1, 150],
		["batch_of_3_at_echo_4_pays_sum", 3, 1000, "", 3, 70 + 85 + 100],
		["denied_when_balance_insufficient_for_grade", 1, 100, "called", 1, 0],
	]:
		var rt := _env(c[1], c[2])
		if c[3] == "called":
			_set_grades(rt, ALL_OPEN)
		if c[3] != "":
			_select(rt, c[3])
		var before := _ase(rt)
		_summon(rt, c[4])
		eq("%s: Ase spent" % c[0], before - _ase(rt), c[5])
	return done()


func t_paid_summon_appends_roster_and_increments_count() -> Dictionary:
	var rt := _env(1, 500)
	var count_before := int((rt.get_save_data().get("sanctum", {}) as Dictionary).get("summon_count", 0))
	_summon(rt, 3)
	var sanctum: Dictionary = rt.get_save_data().get("sanctum", {})
	eq("roster size", (sanctum.get("roster", []) as Array).size(), 1 + 3)
	eq("summon_count", int(sanctum.get("summon_count", 0)), count_before + 3)
	return done()


func t_reveal_queue_is_transient_not_saved() -> Dictionary:
	var rt := _env(1, 500)
	_summon(rt)
	var save: Dictionary = rt.get_save_data()
	yes("save must not contain pending_reveals at root", not save.has("pending_reveals"))
	for section: String in ["sanctum", "ui"]:
		var value: Variant = save.get(section, {})
		yes("save must not contain %s.pending_reveals" % section, not (value is Dictionary and value.has("pending_reveals")))
	return done()


func t_summon_disabled() -> Dictionary:
	# balance, grade, disabled, reason. "called" costs 150 and "chosen" costs 60 + 340 = 400.
	for c: Array in [[100, "called", true, "not_enough_ase"], [500, "chosen", false, ""]]:
		var rt := _env(1, c[0])
		_set_grades(rt, ALL_OPEN)
		var snap := _select(rt, c[1])
		var data := _data(snap)
		var label := "%d Ase, %s" % [c[0], c[1]]
		eq(label + " summon_disabled", bool(data.get("summon_disabled", not c[2])), c[2])
		eq(label + " summon_disabled_reason", str(data.get("summon_disabled_reason", "x")), c[3])
		var cta: Dictionary = (snap.get("actions", {}) as Dictionary).get("cta.summon", {})
		eq(label + " cta.summon.disabled", bool(cta.get("disabled", not c[2])), c[2])
	return done()


# ---- Price by village size ----

func t_price_table_echo_2_to_16() -> Dictionary:
	var cfg := _balance_section("summoning")
	var expected := {
		2: 60, 3: 60, 4: 70, 5: 85, 6: 100, 7: 120, 8: 145, 9: 175, 10: 210,
		11: 250, 12: 300, 13: 360, 14: 430, 15: 430, 16: 430,
	}
	for n: int in expected:
		eq("Echo %d" % n, SummonService.price_for(cfg, "uncalled", n), expected[n])
	eq("village_ceiling", SummonService.village_ceiling(cfg), 14)
	return done()


func t_called_chosen_prices() -> Dictionary:
	var cfg := _balance_section("summoning")
	for c: Array in [["called", 2, 150], ["chosen", 2, 400], ["called", 4, 160], ["chosen", 4, 410], ["called", 14, 520], ["chosen", 20, 770]]:
		eq("%s at Echo %d" % [c[0], c[1]], SummonService.price_for(cfg, c[0], c[1]), c[2])
	return done()


func t_living_count_helper() -> Dictionary:
	var save := {}
	eq("no sanctum", SummonService.living_count(save), 0)
	_set_roster(save, 5)
	eq("roster of 5", SummonService.living_count(save), 5)
	return done()


func t_denied_when_batch_total_short() -> Dictionary:
	# 254 pays 3 x 70 = 210 but not 70+85+100 = 255.
	var rt := _env(3, 254)
	var snap := _summon(rt, 3)
	eq("balance after a short batch", _ase(rt), 254)
	eq("roster after a denied batch", SummonService.living_count(rt.get_save_data()), 3)
	var denied := _denial(snap)
	eq("denied reason", str(denied.get("reason", "")), "insufficient_ase")
	eq("denied total_cost", int(denied.get("total_cost", 0)), 255)
	return done()


func t_snapshot_batch_fields() -> Dictionary:
	var d := _data(_select(_env(3, 200), "uncalled"))
	var prices: Array = d.get("batch_prices", [])
	var totals: Array = d.get("batch_totals", [])
	eq("batch_prices size", prices.size(), 10)
	eq("batch_totals size", totals.size(), 10)
	eq("batch_prices start", prices.slice(0, 4), [70, 85, 100, 120])
	eq("batch_totals[2]", totals[2], 255)
	eq("batch_totals[9]", totals[9], 1815)
	# 200 Ase pays 70+85 = 155 but not 255.
	eq("batch_affordable_max", int(d.get("batch_affordable_max", -1)), 2)
	eq("living_count", int(d.get("living_count", -1)), 3)
	eq("village_ceiling", int(d.get("village_ceiling", -1)), 14)
	yes("the unread legacy key ase_cost_per_summon must stay removed", not d.has("ase_cost_per_summon"))
	eq("summon_disabled", bool(d.get("summon_disabled", true)), false)
	eq("ase_short_by", int(d.get("ase_short_by", -1)), 0)
	return done()


func t_snapshot_short_by_and_disabled() -> Dictionary:
	var d := _data(_select(_env(3, 50), "uncalled"))
	eq("ase_short_by (50 Ase vs 70)", int(d.get("ase_short_by", -1)), 20)
	eq("batch_affordable_max", int(d.get("batch_affordable_max", -1)), 0)
	eq("summon_disabled", bool(d.get("summon_disabled", false)), true)
	return done()


func t_snapshot_price_flat_at_ceiling() -> Dictionary:
	# Roster n buys Echo n+1. The price is flat when Echo n+1 and n+2 are at or above the ceiling.
	var cases := { 11: false, 12: false, 13: true, 14: true, 20: true }
	for n: int in cases:
		var d := _data(_select(_env(n, 0), "uncalled"))
		eq("roster %d price_flat" % n, bool(d.get("price_flat", not cases[n])), cases[n])
	return done()


func t_grade_options_carry_next_and_after() -> Dictionary:
	var rt := _env(3, 1000)
	_set_grades(rt, ALL_OPEN)
	var d := _data(_select(rt, "called"))
	var want := { "uncalled": [70, 85], "called": [160, 175], "chosen": [410, 425] }
	for option: Dictionary in d.get("summon_grade_options", []):
		var key := str(option["key"])
		eq(key + " next and after", [int(option["ase_cost"]), int(option["ase_cost_after"])], want[key])
	eq("batch_prices follow the selected grade (called)", (d.get("batch_prices", []) as Array).slice(0, 2), [160, 175])
	return done()


# ---- The grade lock lives in the core ----

func t_grade_options_carry_enabled() -> Dictionary:
	var d := _data(_select(_env(3, 1000), "uncalled"))
	eq("enabled flags", _option_enabled(d), { "uncalled": true, "called": false, "chosen": false })
	return done()


func t_grade_select_locked_refused() -> Dictionary:
	var rt := _env(3, 1000)
	for grade: String in ["called", "chosen"]:
		var snap := _select(rt, grade)
		var denied := _denial(snap)
		eq(grade + " denied reason", str(denied.get("reason", "")), "grade_locked")
		eq(grade + " denied grade", str(denied.get("grade", "")), grade)
		eq(grade + " selected_grade", str(_data(snap).get("selected_grade", "")), "uncalled")
	return done()


func t_summon_locked_grade_refused() -> Dictionary:
	var rt := _env(3, 1000)
	# Select called while it is open, then lock it: the summon itself must refuse.
	_set_grades(rt, ALL_OPEN)
	_select(rt, "called")
	_set_grades(rt, { "uncalled": true, "called": false, "chosen": false })
	var before := _ase(rt)
	var roster_before := SummonService.living_count(rt.get_save_data())
	var snap := _summon(rt, 1, NOW + 444)
	var denied := _denial(snap)
	eq("denied reason", str(denied.get("reason", "")), "grade_locked")
	eq("denied grade", str(denied.get("grade", "")), "called")
	eq("a locked summon must not spend Ase", _ase(rt), before)
	eq("a locked summon must not add an Echo", SummonService.living_count(rt.get_save_data()), roster_before)
	yes("a locked summon must not queue a reveal", (_data(snap).get("pending_summon_reveals", []) as Array).is_empty())
	return done()


func t_unlocked_called_summons_at_called_price() -> Dictionary:
	var rt := _env(3, 1000)
	_set_grades(rt, ALL_OPEN)
	var snap := _select(rt, "called")
	eq("called enabled after the flip", _option_enabled(_data(snap)).get("called", false), true)
	var before := _ase(rt)
	_summon(rt)
	eq("called at Echo 4 Ase spent", before - _ase(rt), 160)
	return done()


## The push_error line for the missing key is read from the run output, because the runner
## cannot capture it. Look for "data.summoning.chosen_extra is missing".
func t_missing_grade_surcharge_pays_base_only() -> Dictionary:
	var cfg := { "village_ceiling": 14, "price_by_echo_number": { "2": 60 }, "called_extra": 90 }
	eq("called", SummonService.price_for(cfg, "called", 2), 150)
	eq("chosen with no key", SummonService.price_for(cfg, "chosen", 2), 60)
	return done()


func t_grade_enabled_missing_key_rule() -> Dictionary:
	for c: Array in [
		[{}, "uncalled", true], [{}, "called", false], [{}, "chosen", false],
		[{ "grade_enabled": {} }, "uncalled", true], [{ "grade_enabled": {} }, "called", false],
		[{ "grade_enabled": { "uncalled": false } }, "uncalled", false],
		[{ "grade_enabled": { "called": true } }, "called", true],
		[{ "grade_enabled": { "called": true } }, "chosen", false],
		[{ "grade_enabled": { "uncalled": true } }, "mythic", false],
	]:
		eq("grade_enabled(%s, %s)" % [str(c[0]), c[1]], SummonService.grade_enabled(c[0], c[1]), c[2])
	return done()


# ---- Config ----

func t_all_skills_cost_60() -> Dictionary:
	var definitions: Dictionary = _balance_section("skills").get("definitions", {})
	eq("skill definitions", definitions.size(), 14)
	for id: String in definitions:
		var unlock: Dictionary = (definitions[id] as Dictionary).get("unlock_conditions", {})
		eq(id + " ase_cost", int(unlock.get("ase_cost", -1)), 60)
	return done()


func t_legacy_price_config_removed() -> Dictionary:
	var cfg := _balance_section("summoning")
	for key: String in ["ase_cost_per_summon", "ase_cost_per_summon_by_grade"]:
		yes("data.summoning.%s must be gone" % key, not cfg.has(key))
	var hits: Array = []
	_scan_sources("res://core", "ase_cost_per_summon_by_grade", hits)
	eq("core/ files that name the removed key", hits, [])
	return done()
