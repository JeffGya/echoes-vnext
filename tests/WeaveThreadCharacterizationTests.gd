# res://tests/WeaveThreadCharacterizationTests.gd
# V2-WEAVE-003 step 1: records what the Thread reserve code does TODAY (intake, cap display,
# rite effect on the reserve, save). It fixes nothing. A line marked
# `# KNOWN DEFECT (WEAVE-003 will change this)` is expected to move in the named build step;
# every other line must stay put.
#
# Env: a real FlowRuntime booted on its own save path under TestSaveHarness (never the real save).
# Threads enter through the production paths: RealmService.get_or_create + contribute_segment +
# ThreadService.crystallize_threads (Realm path) and KeeperIntroService (Keeper intro path).
# The reserve is cleared directly on the save ref before each test.

class_name WeaveThreadCharacterizationTests
extends RefCounted

const RITE_START := "weave.start_for_echo"


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("weave_thread_char/intake_realm_fields_and_order", Callable(WeaveThreadCharacterizationTests, "_t_intake_realm_fields_and_order"))
	runner.register_test("weave_thread_char/intake_keeper_fields_and_idempotent", Callable(WeaveThreadCharacterizationTests, "_t_intake_keeper_fields_and_idempotent"))
	runner.register_test("weave_thread_char/intake_same_realm_third_time_keeps_all", Callable(WeaveThreadCharacterizationTests, "_t_intake_same_realm_third_time_keeps_all"))
	runner.register_test("weave_thread_char/levels_below_at_above_cap", Callable(WeaveThreadCharacterizationTests, "_t_levels_below_at_above_cap"))
	runner.register_test("weave_thread_char/levels_cap_plus_one", Callable(WeaveThreadCharacterizationTests, "_t_levels_cap_plus_one"))
	runner.register_test("weave_thread_char/reader_order_differs", Callable(WeaveThreadCharacterizationTests, "_t_reader_order_differs"))
	runner.register_test("weave_thread_char/rite_start_empty_then_full", Callable(WeaveThreadCharacterizationTests, "_t_rite_start_empty_then_full"))
	runner.register_test("weave_thread_char/rite_select_any_thread", Callable(WeaveThreadCharacterizationTests, "_t_rite_select_any_thread"))
	runner.register_test("weave_thread_char/rite_accept_removes_thread", Callable(WeaveThreadCharacterizationTests, "_t_rite_accept_removes_thread"))
	runner.register_test("weave_thread_char/rite_reject_removes_thread", Callable(WeaveThreadCharacterizationTests, "_t_rite_reject_removes_thread"))
	runner.register_test("weave_thread_char/rite_defer_keeps_thread", Callable(WeaveThreadCharacterizationTests, "_t_rite_defer_keeps_thread"))
	runner.register_test("weave_thread_char/save_roundtrip_fields", Callable(WeaveThreadCharacterizationTests, "_t_save_roundtrip_fields"))
	runner.register_test("weave_thread_char/cap_function_and_levels", Callable(WeaveThreadCharacterizationTests, "_t_cap_function_and_levels"))
	runner.register_test("weave_thread_char/seq_counter_is_monotonic", Callable(WeaveThreadCharacterizationTests, "_t_seq_counter_is_monotonic"))
	runner.register_test("weave_thread_char/begin_rite_refuses_loose", Callable(WeaveThreadCharacterizationTests, "_t_begin_rite_refuses_loose_and_repeat_is_stable"))
	runner.register_test("weave_thread_char/stale_selection_cleared_in_ctx", Callable(WeaveThreadCharacterizationTests, "_t_stale_selection_is_cleared_in_ctx"))
	runner.register_test("weave_thread_char/apply_outcome_refuses_loose", Callable(WeaveThreadCharacterizationTests, "_t_apply_outcome_refuses_loose"))
	runner.register_test("weave_thread_char/missing_cap_holds_nothing", Callable(WeaveThreadCharacterizationTests, "_t_missing_cap_holds_nothing"))
	runner.register_test("weave_thread_char/cap_by_band_and_edges", Callable(WeaveThreadCharacterizationTests, "_t_cap_by_band_and_edges"))
	runner.register_test("weave_thread_char/cap_missing_band_falls_back", Callable(WeaveThreadCharacterizationTests, "_t_cap_missing_band_entry_falls_back_to_base"))
	runner.register_test("weave_thread_char/band_drop_keeps_cap", Callable(WeaveThreadCharacterizationTests, "_t_band_drop_does_not_shrink_cap"))
	runner.register_test("weave_thread_char/reserve_cap_pure_read", Callable(WeaveThreadCharacterizationTests, "_t_reserve_cap_is_a_pure_read"))
	runner.register_test("weave_thread_char/cap_growth_promotes_oldest_loose", Callable(WeaveThreadCharacterizationTests, "_t_cap_growth_promotes_oldest_loose"))
	runner.register_test("weave_thread_char/accept_across_band_stores_high_water", Callable(WeaveThreadCharacterizationTests, "_t_accept_across_band_grows_cap_and_stores_high_water"))
	runner.register_test("weave_thread_char/high_water_survives_save_load", Callable(WeaveThreadCharacterizationTests, "_t_cap_high_water_survives_save_and_load"))
	runner.register_test("weave_thread_char/new_save_cap_consistent", Callable(WeaveThreadCharacterizationTests, "_t_new_save_cap_is_consistent"))
	runner.register_test("weave_thread_char/cap_by_band_config_guard", Callable(WeaveThreadCharacterizationTests, "_t_cap_by_band_config_guard"))
	runner.register_test("weave_thread_char/reject_after_growth_keeps_cap", Callable(WeaveThreadCharacterizationTests, "_t_reject_after_growth_keeps_cap"))
	runner.register_test("weave_thread_char/any_raise_stored_at_dispatch_exit", Callable(WeaveThreadCharacterizationTests, "_t_any_continuity_raise_is_stored_at_dispatch_exit"))
	runner.register_test("weave_thread_char/boot_syncs_pre_step3_save", Callable(WeaveThreadCharacterizationTests, "_t_boot_syncs_a_save_with_no_mark"))
	runner.register_test("weave_thread_char/tuned_up_and_old_save_do_not_shrink", Callable(WeaveThreadCharacterizationTests, "_t_tuned_up_cap_and_old_save_do_not_shrink"))
	runner.register_test("weave_thread_char/save_repairs_thread_counters", Callable(WeaveThreadCharacterizationTests, "_t_save_repairs_thread_counters"))
	runner.register_test("weave_thread_char/new_game_resets_cap_sync_gate", Callable(WeaveThreadCharacterizationTests, "_t_new_game_resets_the_cap_sync_gate"))
	runner.register_test("weave_thread_char/mark_lags_until_next_boot", Callable(WeaveThreadCharacterizationTests, "_t_mark_lags_config_until_next_boot"))
	runner.register_test("weave_thread_char/repair_counter_wrong_types", Callable(WeaveThreadCharacterizationTests, "_t_repair_counter_value_cases"))
	runner.register_test("weave_thread_char/boot_new_save_first_file_has_mark", Callable(WeaveThreadCharacterizationTests, "_t_boot_new_save_first_file_has_mark"))
	runner.register_test("weave_thread_char/rite_outcome_writes_skip_flags", Callable(WeaveThreadCharacterizationTests, "_t_rite_outcome_writes_skip_flags"))
	runner.register_test("weave_thread_char/repair_loose_fields", Callable(WeaveThreadCharacterizationTests, "_t_repair_loose_fields"))
	runner.register_test("weave_thread_char/repair_backfills_arrived_seq", Callable(WeaveThreadCharacterizationTests, "_t_repair_backfills_missing_arrived_seq"))
	runner.register_test("weave_thread_char/repair_per_thread_counters", Callable(WeaveThreadCharacterizationTests, "_t_repair_per_thread_counters"))
	runner.register_test("weave_thread_char/rite_list_held_only_arrival_order", Callable(WeaveThreadCharacterizationTests, "_t_rite_list_is_held_only_in_arrival_order"))
	runner.register_test("weave_thread_char/rite_enter_opens_select_with_candidates", Callable(WeaveThreadCharacterizationTests, "_t_rite_enter_opens_select_with_candidates"))
	runner.register_test("weave_thread_char/rite_thread_first_then_echo_reaches_invitation", Callable(WeaveThreadCharacterizationTests, "_t_rite_thread_first_then_echo_reaches_invitation"))
	runner.register_test("weave_thread_char/rite_echo_first_then_thread_reaches_invitation", Callable(WeaveThreadCharacterizationTests, "_t_rite_echo_first_then_thread_reaches_invitation"))
	runner.register_test("weave_thread_char/rite_change_echo_keeps_held_thread", Callable(WeaveThreadCharacterizationTests, "_t_rite_change_echo_keeps_held_thread"))
	runner.register_test("weave_thread_char/rite_pick_unknown_echo_refused", Callable(WeaveThreadCharacterizationTests, "_t_rite_pick_unknown_echo_refused"))
	runner.register_test("weave_thread_char/rite_begin_with_one_pick_is_refused", Callable(WeaveThreadCharacterizationTests, "_t_rite_begin_with_one_pick_is_refused"))
	runner.register_test("weave_thread_char/rite_selected_thread_lost_keeps_echo", Callable(WeaveThreadCharacterizationTests, "_t_rite_selected_thread_lost_keeps_echo"))
	runner.register_test("weave_thread_char/rite_enter_while_open_is_ignored", Callable(WeaveThreadCharacterizationTests, "_t_rite_enter_while_open_is_ignored"))
	runner.register_test("weave_thread_char/rite_enter_with_no_held_threads_opens_select", Callable(WeaveThreadCharacterizationTests, "_t_rite_enter_with_no_held_threads_opens_select"))
	runner.register_test("weave_thread_char/rite_start_for_echo_opens_select_with_echo", Callable(WeaveThreadCharacterizationTests, "_t_rite_start_for_echo_opens_select_with_echo"))
	runner.register_test("weave_thread_char/rite_aftermath_has_no_candidates", Callable(WeaveThreadCharacterizationTests, "_t_rite_aftermath_has_no_candidates"))


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

static func _env(tag: String) -> Dictionary:
	var env: Dictionary = FlowSnapshotFingerprintTests._setup_sanctum_env("weave_thread_char_" + tag)
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var sanctum: Dictionary = rt.flow_ctx.save_data["sanctum"]
	sanctum["threads"] = {}
	return env


static func _threads(rt: FlowRuntime) -> Dictionary:
	return (rt.flow_ctx.save_data["sanctum"] as Dictionary)["threads"]


## Realm path, exactly as a player's Realm completion does it, with one segment of `grade`.
## "S" -> clean -> 3 Threads. "F" -> broken -> 1 Thread (data.threads count_thresholds).
static func _realm_intake(rt: FlowRuntime, realm_id: String, grade: String) -> Array:
	var ctx: FlowContext = rt.flow_ctx
	RealmService.get_or_create(realm_id, ctx, 0)
	ctx.realm_id = realm_id
	var cfg: Dictionary = ConfigService.get_threads_cfg(rt.config_service)
	RealmService.contribute_segment(ctx, grade, cfg, 0)
	var added: Array = ThreadService.crystallize_threads(realm_id, ctx.save_data, cfg, 0, ctx.logger)
	ctx.realm_id = ""
	return added


static func _keeper_intake(rt: FlowRuntime, virtue: String) -> void:
	var ctx: FlowContext = rt.flow_ctx
	KeeperIntroService._grant_first_thread_via_thread_service(ctx.save_data, rt.config_service.get_balance(), virtue, ctx.logger, 0)


## What each reader reports for the current reserve.
static func _read(rt: FlowRuntime) -> Dictionary:
	var ctx: FlowContext = rt.flow_ctx
	var snap: Dictionary = SanctumSnapshotBuilder.build(ctx, 0)
	var data: Dictionary = snap["data"]
	var nav: Dictionary = (snap["actions"] as Dictionary)["nav.weaving_rite"]
	var sanctum_virtues: Array = []
	for row_v in (data["thread_reserve"] as Array):
		sanctum_virtues.append(str((row_v as Dictionary)["virtue"]))
	var party_data: Dictionary = FlowEchoPartyState.build_snapshot(ctx, 0)["data"]
	var rite_data: Dictionary = FlowWeavingRiteState.build_snapshot(ctx, 0)["data"]
	var rite_ids: Array = []
	var rite_virtues: Array = []
	for row_v in (rite_data["thread_reserve"] as Array):
		rite_ids.append(str((row_v as Dictionary)["id"]))
		rite_virtues.append(str((row_v as Dictionary)["virtue"]))
	var realm_state := FlowRealmSelectState.new()
	realm_state.enter(ctx, 0)
	var realm_data: Dictionary = ctx.last_snapshot["data"]
	return {
		"store": _threads(rt).size(),
		"sanctum_rows": sanctum_virtues.size(),
		"sanctum_virtues": sanctum_virtues,
		"sanctum_cap": int(data["thread_reserve_cap"]),
		"nav_disabled": bool(nav["disabled"]),
		"party_count": int(party_data["thread_count"]),
		"realm_count": int(realm_data["thread_count"]),
		"rite_rows": rite_ids.size(),
		"rite_ids": rite_ids,
		"rite_virtues": rite_virtues,
	}


static func _eq(m: Array, label: String, got: Variant, want: Variant) -> void:
	if got != want:
		m.append("%s: got %s, want %s" % [label, str(got), str(want)])


static func _done(m: Array) -> Dictionary:
	if m.is_empty():
		return { "ok": true }
	return { "ok": false, "error": "; ".join(m) }


# ---------------------------------------------------------------------------
# 1. Intake
# ---------------------------------------------------------------------------

## ThreadService.crystallize_threads stores six fields per Thread (id, virtue, quality_tier,
## realm_id, run_index, arrived_seq) and writes in index order into a Dictionary.
static func _t_intake_realm_fields_and_order() -> Dictionary:
	var env := _env("intake_realm")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	var added: Array = _realm_intake(rt, "realm.02", "S")
	_eq(m, "added count (S, one clean segment)", added.size(), 3)
	var ids: Array = []
	for th_v in added:
		var th: Dictionary = th_v
		ids.append(str(th["id"]))
		var keys: Array = th.keys()
		keys.sort()
		# MOVED by step 2 (arrived_seq) and step 4 (loose_ticks starts at 0 at intake): the field set gained both.
		_eq(m, "realm thread key set", keys, ["arrived_seq", "id", "loose_ticks", "quality_tier", "realm_id", "run_index", "virtue"])
		_eq(m, "loose_ticks starts at 0", int(th["loose_ticks"]), 0)
		_eq(m, "virtue is the realm virtue (realms.json realm.02)", str(th["virtue"]), "wisdom")
		_eq(m, "quality_tier", str(th["quality_tier"]), "clean")
		_eq(m, "realm_id", str(th["realm_id"]), "realm.02")
		_eq(m, "run_index equals the realm model run_index", int(th["run_index"]), int((rt.flow_ctx.save_data["realms"] as Dictionary)["realm.02"]["run_index"]))
	_eq(m, "ids in index order", ids, ["thread.realm.02.0", "thread.realm.02.1", "thread.realm.02.2"])
	_eq(m, "store key order = insertion order", _threads(rt).keys(), ids)
	# NEW in step 2: arrived_seq counts up from 0 and the counter on sanctum follows.
	var seqs: Array = []
	for id_v in ids:
		seqs.append(int((_threads(rt)[id_v] as Dictionary)["arrived_seq"]))
	_eq(m, "arrived_seq 0,1,2", seqs, [0, 1, 2])
	_eq(m, "sanctum.thread_seq_next", int((rt.flow_ctx.save_data["sanctum"] as Dictionary)["thread_seq_next"]), 3)
	return _done(m)


## KeeperIntroService.gd:428-475: runs crystallize_threads on "prologue.first" with thresholds
## that force count 1, then adds display_name and prologue. :434 returns early when the id exists.
static func _t_intake_keeper_fields_and_idempotent() -> Dictionary:
	var env := _env("intake_keeper")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	_keeper_intake(rt, "compassion")
	_eq(m, "store size after keeper intake", _threads(rt).size(), 1)
	_eq(m, "keeper id", _threads(rt).keys(), ["thread.prologue.first.0"])
	var th: Dictionary = _threads(rt)["thread.prologue.first.0"]
	var keys: Array = th.keys()
	keys.sort()
	# MOVED by step 2 (arrived_seq assigned at intake, Keeper path included): gained "arrived_seq".
	_eq(m, "keeper thread key set", keys, ["arrived_seq", "display_name", "id", "loose_ticks", "prologue", "quality_tier", "realm_id", "run_index", "virtue"])
	# MOVED by step 4: loose_ticks is part of the Keeper Thread too (it goes through crystallize_threads).
	_eq(m, "keeper arrived_seq", int(th["arrived_seq"]), 0)
	_eq(m, "keeper realm_id", str(th["realm_id"]), "prologue.first")
	_eq(m, "keeper run_index", int(th["run_index"]), 0)
	_eq(m, "keeper quality_tier", str(th["quality_tier"]), "clean")
	_eq(m, "keeper virtue", str(th["virtue"]), "compassion")
	_eq(m, "keeper display_name", str(th["display_name"]), "First Thread")
	_eq(m, "keeper prologue flag", bool(th["prologue"]), true)
	_keeper_intake(rt, "compassion")
	_eq(m, "second keeper intake adds nothing", _threads(rt).size(), 1)
	return _done(m)


## MOVED by the unique-id fix: a taken id gets ".r<k>", k counting up from run_index to the first
## free id, so a third intake of one realm no longer overwrites unspent Threads.
static func _t_intake_same_realm_third_time_keeps_all() -> Dictionary:
	var env := _env("intake_collision")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	_realm_intake(rt, "realm.02", "S")
	_eq(m, "size after first intake", _threads(rt).size(), 3)
	var cfg: Dictionary = ConfigService.get_threads_cfg(rt.config_service)
	var ctx: FlowContext = rt.flow_ctx
	ThreadService.crystallize_threads("realm.02", ctx.save_data, cfg, 0, ctx.logger)
	_eq(m, "size after second intake (suffix .r0)", _threads(rt).size(), 6)
	ThreadService.crystallize_threads("realm.02", ctx.save_data, cfg, 0, ctx.logger)
	# MOVED (unique-id fix): was 6 (the third intake overwrote the ".r0" Threads); now 9, nothing lost.
	_eq(m, "size after third intake (suffix .r1, nothing overwritten)", _threads(rt).size(), 9)
	var seqs: Array = []
	for id_v in ThreadService.ordered_ids(_threads(rt)):
		seqs.append(int((_threads(rt)[id_v] as Dictionary)["arrived_seq"]))
	_eq(m, "three intakes: arrived_seq 0..8, each once", seqs, [0, 1, 2, 3, 4, 5, 6, 7, 8])
	_eq(m, "third intake ids", _threads(rt).has("thread.realm.02.0.r1") and _threads(rt).has("thread.realm.02.2.r1"), true)
	return _done(m)


# ---------------------------------------------------------------------------
# 2. Cap display and counts (builder and state outputs, not scene text)
# ---------------------------------------------------------------------------

## Reserve of 3 (cap-1), 4 (cap), 7 (cap+3): intake never refuses or drops; the Sanctum builder
## lists every Thread and reports cap 4 through ThreadService.reserve_cap;
## nav.weaving_rite is disabled only when no Thread is held;
## step 2: the rite list and the party count show held Threads only; Realm Select still counts all (step 5).
static func _t_levels_below_at_above_cap() -> Dictionary:
	var env := _env("levels_a")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []

	var empty: Dictionary = _read(rt)
	_eq(m, "empty: nav disabled (SanctumSnapshotBuilder.gd:219)", empty["nav_disabled"], true)
	_eq(m, "empty: all counts 0", [empty["store"], empty["sanctum_rows"], empty["party_count"], empty["realm_count"], empty["rite_rows"]], [0, 0, 0, 0, 0])
	_eq(m, "base_reserve_cap read from data.threads (balance.json:3057)", empty["sanctum_cap"], 4)

	var added_a: Array = _realm_intake(rt, "realm.02", "S")
	var r3: Dictionary = _read(rt)
	_eq(m, "below cap: intake returned", added_a.size(), 3)
	_eq(m, "below cap (3): all readers", [r3["store"], r3["sanctum_rows"], r3["party_count"], r3["realm_count"], r3["rite_rows"]], [3, 3, 3, 3, 3])
	_eq(m, "below cap: nav enabled", r3["nav_disabled"], false)

	_keeper_intake(rt, "compassion")
	var r4: Dictionary = _read(rt)
	_eq(m, "at cap (4): all readers", [r4["store"], r4["sanctum_rows"], r4["party_count"], r4["realm_count"], r4["rite_rows"]], [4, 4, 4, 4, 4])

	var added_c: Array = _realm_intake(rt, "realm.01", "S")
	var r7: Dictionary = _read(rt)
	# Unchanged by step 2: intake never refuses a Thread; a loose Thread is stored.
	_eq(m, "above cap: intake returned all 3, none refused", added_c.size(), 3)
	# MOVED by step 2 (held set): party_count and rite_rows now count held Threads only (4, was 7).
	# Store, Sanctum rows and Realm Select (step 5 decides) still count all 7.
	_eq(m, "above cap (7): store, sanctum rows, realm count = 7; party count, rite rows = 4", [r7["store"], r7["sanctum_rows"], r7["realm_count"], r7["party_count"], r7["rite_rows"]], [7, 7, 7, 4, 4])
	# Step 3 makes the cap depend on the Continuity band; the Sanctum rows still list every Thread.
	_eq(m, "above cap: reported cap 4 while 7 rows listed", [r7["sanctum_cap"], r7["sanctum_rows"]], [4, 7])
	return _done(m)


## Reserve of 5 (cap+1): last Thread is a broken single (grade F), then the Keeper Thread.
static func _t_levels_cap_plus_one() -> Dictionary:
	var env := _env("levels_b")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	_realm_intake(rt, "realm.02", "S")
	var f_added: Array = _realm_intake(rt, "realm.01", "F")
	_eq(m, "grade F pays one Thread", f_added.size(), 1)
	_eq(m, "grade F tier", str((f_added[0] as Dictionary)["quality_tier"]), "broken")
	_eq(m, "reserve is 4 (cap) after the F Thread", _threads(rt).size(), 4)
	_keeper_intake(rt, "compassion")
	var r5: Dictionary = _read(rt)
	# MOVED by step 2 (held set): party_count and rite_rows are 4 (held), the other readers 5.
	_eq(m, "cap+1 (5): store, sanctum rows, realm count = 5; party count, rite rows, cap = 4", [r5["store"], r5["sanctum_rows"], r5["realm_count"], r5["party_count"], r5["rite_rows"], r5["sanctum_cap"]], [5, 5, 5, 4, 4, 4])
	return _done(m)


## Two readers list the same reserve in different orders.
## Step 2: both readers use ThreadService arrival order (arrived_seq); the rite list is held only.
## Intake order here: realm.02 x3 (wisdom), Keeper (compassion), realm.01 x3 (courage).
static func _t_reader_order_differs() -> Dictionary:
	var env := _env("order")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	_realm_intake(rt, "realm.02", "S")
	_keeper_intake(rt, "compassion")
	_realm_intake(rt, "realm.01", "S")
	var r: Dictionary = _read(rt)
	_eq(m, "sanctum builder order = arrived_seq order", r["sanctum_virtues"], ["wisdom", "wisdom", "wisdom", "compassion", "courage", "courage", "courage"])
	# MOVED by step 2: was all 7 ids sorted as strings; now the first 4 (held) by arrived_seq.
	_eq(m, "rite list order = held, arrived_seq order", r["rite_ids"], [
		"thread.realm.02.0", "thread.realm.02.1", "thread.realm.02.2", "thread.prologue.first.0",
	])
	_eq(m, "rite list virtues", r["rite_virtues"], ["wisdom", "wisdom", "wisdom", "compassion"])
	return _done(m)


# ---------------------------------------------------------------------------
# 3. Rite: which Threads are selectable, and what Accept / Reject / Defer do
# ---------------------------------------------------------------------------

static func _fill_seven(rt: FlowRuntime) -> void:
	_realm_intake(rt, "realm.02", "S")
	_keeper_intake(rt, "compassion")
	_realm_intake(rt, "realm.01", "S")


static func _starter_echo(rt: FlowRuntime) -> Dictionary:
	return (rt.flow_ctx.save_data["sanctum"] as Dictionary)["roster"][0]


## WeaveController.gd:89-93 denies only when the store is empty. The snapshot type stays flow.sanctum.
static func _t_rite_start_empty_then_full() -> Dictionary:
	var env := _env("rite_start")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	var echo_id: String = str(_starter_echo(rt)["id"])
	rt.dispatch({ "type": RITE_START, "echo_id": echo_id })
	_eq(m, "empty reserve: start denied, still Sanctum", str(rt.flow_ctx.last_snapshot["type"]), FlowStateIds.SANCTUM)

	_fill_seven(rt)
	rt.dispatch({ "type": RITE_START, "echo_id": echo_id })
	_eq(m, "7 Threads: start allowed", str(rt.flow_ctx.last_snapshot["type"]), FlowStateIds.WEAVING_RITE)
	var data: Dictionary = rt.flow_ctx.last_snapshot["data"]
	_eq(m, "phase", str(data["phase"]), "select")
	# MOVED by step 2 (held-only rite list): 4 rows, was 7.
	_eq(m, "rite lists held Threads only", (data["thread_reserve"] as Array).size(), 4)
	return _done(m)


## MOVED by step 2 (held-only selection). Before: select_thread stored any id, a Thread above the
## cap and an unknown id too, and get_candidates answered for any Thread. Now all three refuse a
## Thread outside the held set (the unknown id included); a held Thread is accepted.
static func _t_rite_select_any_thread() -> Dictionary:
	var env := _env("rite_select")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var ctx: FlowContext = rt.flow_ctx
	var m: Array = []
	_fill_seven(rt)
	rt.dispatch({ "type": RITE_START, "echo_id": str(_starter_echo(rt)["id"]) })
	var order: Array = ThreadService.ordered_ids(_threads(rt))
	var held_id: String = str(order[3])
	var loose_id: String = str(order[4])

	rt.dispatch({ "type": "weave.select_thread", "thread_id": loose_id })
	_eq(m, "loose Thread refused: nothing stored", ctx.selected_weave_thread_id, "")
	_eq(m, "loose Thread refused: phase", str((ctx.last_snapshot["data"] as Dictionary)["phase"]), "select")

	rt.dispatch({ "type": "weave.select_thread", "thread_id": held_id })
	var data: Dictionary = ctx.last_snapshot["data"]
	_eq(m, "held Thread accepted", str(data["selected_thread_id"]), held_id)
	_eq(m, "phase after select", str(data["phase"]), "invitation")
	var begin: Dictionary = (ctx.last_snapshot["actions"] as Dictionary)["cta.begin_rite"]
	_eq(m, "begin_rite enabled", bool(begin["disabled"]), false)

	var cand_cfg: Dictionary = WeaveController.new(ctx, rt.config_service, ctx.logger)._get_weaving_rite_cfg()
	var cap: int = ThreadService.cap_for(ctx.save_data, rt.config_service)
	var roster: Array = (ctx.save_data["sanctum"] as Dictionary)["roster"]
	_eq(m, "get_candidates answers for a held Thread", WeavingRiteService.get_candidates(_threads(rt)[held_id], roster, ctx.save_data, cand_cfg, cap).size(), mini(roster.size(), int(cand_cfg.get("max_candidates", 3))))
	_eq(m, "get_candidates refuses a loose Thread", WeavingRiteService.get_candidates(_threads(rt)[loose_id], roster, ctx.save_data, cand_cfg, cap).size(), 0)
	_eq(m, "get_candidates refuses an unknown Thread", WeavingRiteService.get_candidates({ "id": "thread.does.not.exist", "virtue": "courage" }, roster, ctx.save_data, cand_cfg, cap).size(), 0)

	rt.dispatch({ "type": "weave.select_thread", "thread_id": "thread.does.not.exist" })
	_eq(m, "unknown id refused: earlier held selection stays", ctx.selected_weave_thread_id, held_id)
	return _done(m)


## Runs start -> select -> begin for the 4th Thread by arrival (the last held one) with a forced outcome.
## The echo and Thread are set directly on the save ref: vanguard (primary virtue courage).
## Accept: Thread courage, calm echo. Reject: Thread acceptance (opposite pair). Defer: Thread courage, fearful echo.
static func _rite_run(tag: String, thread_virtue: String, morale: int, fear: int, continuity: int = 0) -> Dictionary:
	var env := _env(tag)
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var ctx: FlowContext = rt.flow_ctx
	_fill_seven(rt)
	(ctx.save_data["sanctum"] as Dictionary)["continuity"] = continuity
	var echo: Dictionary = _starter_echo(rt)
	echo["dominant_vector"] = "vanguard"
	var emo: Dictionary = echo["emotion"]
	emo["morale_current"] = morale
	emo["fear_current"] = fear
	var threads: Dictionary = _threads(rt)
	var before_keys: Array = threads.keys()
	var before_threads: Dictionary = threads.duplicate(true)
	# MOVED by step 2: the chosen Thread must be held. Was the 7th id in sorted order (above the cap).
	var chosen: String = str(ThreadService.ordered_ids(threads)[3])
	(threads[chosen] as Dictionary)["virtue"] = thread_virtue
	var sanctum_virtues_before: Array = _read(rt)["sanctum_virtues"]
	var echo_id: String = str(echo["id"])
	ctx.last_snapshot = { "type": FlowStateIds.SANCTUM, "meta": { "t": 0 }, "data": {}, "actions": {} }
	rt.dispatch({ "type": RITE_START, "echo_id": echo_id })
	rt.dispatch({ "type": "weave.select_thread", "thread_id": chosen })
	rt.dispatch({ "type": "weave.begin_rite" })
	var after: Dictionary = _read(rt)
	return {
		"ok": true,
		"rt": rt,
		"chosen": chosen,
		"before_keys": before_keys,
		"sanctum_virtues_before": sanctum_virtues_before,
		"outcome": str((ctx.weave_resolution as Dictionary).get("outcome", "")),
		"after": after,
		"after_keys": _threads(rt).keys(),
		"before_threads": before_threads,
		"promoted_id": "thread.realm.01.0",
		# Reject never calls _ensure_echo_weave_fields (WeavingRiteService.gd:126-127), so a starter
		# Echo can have neither key. A missing key counts as 0.
		"woven": (echo.get("woven_threads", []) as Array).size(),
		"marks": (echo.get("weave_memory_marks", []) as Array).size(),
		"locked": ctx.weave_commit_locked,
	}


static func _without(keys: Array, gone: String) -> Array:
	var out: Array = []
	for k in keys:
		if str(k) != gone:
			out.append(k)
	return out


## WeavingRiteService.gd:111-126: accept appends to woven_threads, erases the Thread (Dictionary.erase keeps the rest in order).
static func _t_rite_accept_removes_thread() -> Dictionary:
	var run: Dictionary = _rite_run("rite_accept", "courage", 80, 5)
	if not bool(run.get("ok", false)):
		return run
	var m: Array = []
	var after: Dictionary = run["after"]
	_eq(m, "outcome", run["outcome"], "accept")
	_eq(m, "reserve 7 -> 6", _threads(run["rt"]).size(), 6)
	_eq(m, "chosen id gone, others in the same order", run["after_keys"], _without(run["before_keys"], run["chosen"]))
	_eq(m, "woven_threads +1", run["woven"], 1)
	_eq(m, "marks unchanged", run["marks"], 0)
	_eq(m, "weave lock on", run["locked"], true)
	# MOVED by step 2 (promotion, derived): store, Sanctum rows and Realm Select drop to 6; the oldest
	# loose Thread (thread.realm.01.0) becomes held, so party_count and rite_rows stay 4.
	_eq(m, "readers after accept", [after["store"], after["sanctum_rows"], after["realm_count"], after["party_count"], after["rite_rows"]], [6, 6, 6, 4, 4])
	_eq(m, "oldest loose Thread promoted into the rite list (last)", (after["rite_ids"] as Array).back(), run["promoted_id"])
	_eq(m, "woven Thread not in the rite list", (after["rite_ids"] as Array).has(run["chosen"]), false)
	return _done(m)


## WeavingRiteService.gd:127-128: reject erases the Thread and writes nothing on the echo.
static func _t_rite_reject_removes_thread() -> Dictionary:
	var run: Dictionary = _rite_run("rite_reject", "acceptance", 80, 5)
	if not bool(run.get("ok", false)):
		return run
	var m: Array = []
	_eq(m, "outcome", run["outcome"], "reject")
	_eq(m, "reserve 7 -> 6", _threads(run["rt"]).size(), 6)
	_eq(m, "chosen id gone, others in the same order", run["after_keys"], _without(run["before_keys"], run["chosen"]))
	_eq(m, "woven_threads unchanged", run["woven"], 0)
	_eq(m, "marks unchanged", run["marks"], 0)
	# NEW in step 2: Reject promotes the oldest loose Thread the same way as Accept.
	_eq(m, "oldest loose Thread promoted after reject", (run["after"]["rite_ids"] as Array).back(), run["promoted_id"])
	_eq(m, "rite list stays at the cap", (run["after"]["rite_ids"] as Array).size(), 4)
	return _done(m)


## WeavingRiteService.gd:129-139: defer keeps the Thread, appends one weave_memory_marks entry, the reserve order does not change.
static func _t_rite_defer_keeps_thread() -> Dictionary:
	var run: Dictionary = _rite_run("rite_defer", "courage", 5, 90)
	if not bool(run.get("ok", false)):
		return run
	var m: Array = []
	var after: Dictionary = run["after"]
	_eq(m, "outcome", run["outcome"], "defer")
	_eq(m, "reserve stays 7", _threads(run["rt"]).size(), 7)
	_eq(m, "same ids, same order", run["after_keys"], run["before_keys"])
	_eq(m, "woven_threads unchanged", run["woven"], 0)
	_eq(m, "memory mark +1", run["marks"], 1)
	# KNOWN DEFECT (WEAVE-003 will change this): step 4 (dormant loss logic) adds Defer pause rules; today Defer has no effect on the Thread.
	_eq(m, "deferred Thread still listed by the rite", (after["rite_ids"] as Array).has(run["chosen"]), true)
	# NEW in step 2: a Defer promotes nothing; the loose Thread stays loose.
	_eq(m, "defer: no promotion", (after["rite_ids"] as Array).has(run["promoted_id"]), false)
	return _done(m)


# ---------------------------------------------------------------------------
# 4. Save
# ---------------------------------------------------------------------------

## SaveService.save_to_file / load_from_file write and read the whole save as JSON. No code strips
## or renames a Thread field (SaveService.gd:1159-1162 only defaults a missing threads Dictionary).
## So every Thread field survives; ids come back sorted and run_index comes back as a float. arrived_seq does not exist yet.
static func _t_save_roundtrip_fields() -> Dictionary:
	var env := _env("save")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var ctx: FlowContext = rt.flow_ctx
	var m: Array = []
	_realm_intake(rt, "realm.02", "S")
	_keeper_intake(rt, "compassion")
	var before: Dictionary = (_threads(rt) as Dictionary).duplicate(true)

	var path: String = TestSaveHarness.fresh_save_path("weave_thread_char_roundtrip.json")
	if not SaveService.save_to_file(path, ctx.save_data, ctx.logger, 0):
		return { "ok": false, "error": "save_to_file refused the save" }
	var loaded: Dictionary = SaveService.load_from_file(path, ctx.logger, 0, ConfigService.get_directives_cfg(rt.config_service))
	TestSaveHarness.remove_save_artifacts(path)
	_eq(m, "load status", str(loaded.get("status", "")), SaveService.LOAD_LOADED)
	var after: Dictionary = ((loaded["data"] as Dictionary)["sanctum"] as Dictionary)["threads"]

	_eq(m, "thread count", after.size(), before.size())
	# Observed: load returns the ids sorted alphabetically, not in insertion order (the JSON
	# round trip in SaveService re-sorts keys). After a load, arrived_seq is the only stable order.
	var sorted_ids: Array = before.keys()
	sorted_ids.sort()
	_eq(m, "key order after load = sorted ids", after.keys(), sorted_ids)
	for id_v in before.keys():
		var b: Dictionary = before[id_v]
		var a: Dictionary = after.get(id_v, {})
		var a_keys: Array = a.keys()
		var b_keys: Array = b.keys()
		a_keys.sort()
		b_keys.sort()
		# MOVED by step 2: the field set now holds arrived_seq, and it must survive the load.
		_eq(m, "%s field set survives" % str(id_v), a_keys, b_keys)
		for k in b_keys:
			if k == "run_index" or k == "arrived_seq" or k == "loose_ticks":
				# JSON has one number type: an int comes back as a float. run_index stays a float (pinned on purpose).
				# MOVED by the step 4 QA fix (per-Thread repair on load): arrived_seq and loose_ticks are repaired to int.
				var want_type := TYPE_FLOAT if k == "run_index" else TYPE_INT
				_eq(m, "%s.%s type after load" % [str(id_v), k], typeof(a.get(k, null)), want_type)
				_eq(m, "%s.%s numeric value survives" % [str(id_v), k], int(a.get(k, -1)), int(b[k]))
				continue
			_eq(m, "%s.%s value survives" % [str(id_v), str(k)], str(a.get(k, "<missing>")), str(b[k]))
	# NEW in step 2: the counter and the arrival order survive the load.
	var sanctum_after: Dictionary = (loaded["data"] as Dictionary)["sanctum"]
	_eq(m, "thread_seq_next survives", int(sanctum_after["thread_seq_next"]), 4)
	_eq(m, "arrival order after load", ThreadService.ordered_ids(after), ThreadService.ordered_ids(before))
	return _done(m)


# ---------------------------------------------------------------------------
# 5. NEW in step 2: cap, held set, promotion, refusal
# ---------------------------------------------------------------------------

## Builds n Threads whose Dictionary order is the REVERSE of arrival order, so only arrived_seq gives the order.
static func _fake_threads(n: int) -> Dictionary:
	var out: Dictionary = {}
	for i in range(n - 1, -1, -1):
		var id := "thread.fake.%d" % i
		out[id] = { "id": id, "arrived_seq": i }
	return out


static func _ids(prefix_count: int, start: int = 0) -> Array:
	var out: Array = []
	for i in range(start, start + prefix_count):
		out.append("thread.fake.%d" % i)
	return out


static func _t_cap_function_and_levels() -> Dictionary:
	var m: Array = []
	_eq(m, "cap from config", ThreadService.reserve_cap({ "base_reserve_cap": 4 }, {}, {}), 4)
	_eq(m, "cap from config (other value)", ThreadService.reserve_cap({ "base_reserve_cap": 6 }, {}, {}), 6)
	# MOVED (fail-loud fix): a missing key was the code fallback 4; now it holds nothing (and push_error logs).
	_eq(m, "cap is 0 when base_reserve_cap is missing", ThreadService.reserve_cap({}, {}, {}), 0)
	var cap := 4
	var minus := _fake_threads(cap - 1)
	_eq(m, "cap-1: all held", ThreadService.held_ids(minus, cap), _ids(3))
	_eq(m, "cap-1: none loose", ThreadService.loose_ids(minus, cap), [])
	var exact := _fake_threads(cap)
	_eq(m, "exact: all held", ThreadService.held_ids(exact, cap), _ids(4))
	_eq(m, "exact: none loose", ThreadService.loose_ids(exact, cap), [])
	var plus := _fake_threads(cap + 1)
	_eq(m, "cap+1: oldest 4 held, by arrived_seq", ThreadService.held_ids(plus, cap), _ids(4))
	_eq(m, "cap+1: newest loose", ThreadService.loose_ids(plus, cap), _ids(1, 4))
	var many := _fake_threads(cap + 4)
	_eq(m, "overflow: held", ThreadService.held_ids(many, cap), _ids(4))
	_eq(m, "overflow: loose in arrival order", ThreadService.loose_ids(many, cap), _ids(4, 4))
	_eq(m, "is_held true / false / unknown", [ThreadService.is_held(many, cap, "thread.fake.3"), ThreadService.is_held(many, cap, "thread.fake.4"), ThreadService.is_held(many, cap, "nope")], [true, false, false])
	# Promotion is derived: remove a held Thread and the oldest loose one is held.
	many.erase("thread.fake.1")
	_eq(m, "after a held Thread leaves, oldest loose is promoted", ThreadService.held_ids(many, cap), ["thread.fake.0", "thread.fake.2", "thread.fake.3", "thread.fake.4"])
	return _done(m)


## arrived_seq is never reused: weaving a Thread away does not lower the counter.
static func _t_seq_counter_is_monotonic() -> Dictionary:
	var env := _env("seq")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	_realm_intake(rt, "realm.02", "S")
	_threads(rt).erase("thread.realm.02.2")
	_keeper_intake(rt, "compassion")
	_eq(m, "keeper Thread takes seq 3, not the freed 2", int((_threads(rt)["thread.prologue.first.0"] as Dictionary)["arrived_seq"]), 3)
	_eq(m, "counter", int((rt.flow_ctx.save_data["sanctum"] as Dictionary)["thread_seq_next"]), 4)
	return _done(m)


## weave.begin_rite refuses a loose Thread even when the selection was forced onto it, and a repeat changes nothing.
static func _t_begin_rite_refuses_loose_and_repeat_is_stable() -> Dictionary:
	var env := _env("begin_loose")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var ctx: FlowContext = rt.flow_ctx
	var m: Array = []
	_fill_seven(rt)
	rt.dispatch({ "type": RITE_START, "echo_id": str(_starter_echo(rt)["id"]) })
	var loose_id: String = str(ThreadService.ordered_ids(_threads(rt))[5])
	ctx.selected_weave_thread_id = loose_id
	var before: Dictionary = (_threads(rt) as Dictionary).duplicate(true)
	for i in range(2):
		rt.dispatch({ "type": "weave.begin_rite" })
		_eq(m, "refused: no resolution (dispatch %d)" % i, ctx.weave_resolution.is_empty(), true)
		_eq(m, "refused: no lock (dispatch %d)" % i, ctx.weave_commit_locked, false)
		_eq(m, "refused: store unchanged (dispatch %d)" % i, _threads(rt), before)
	# A repeated select of one held Thread leaves the same state.
	var held_id: String = str(ThreadService.ordered_ids(_threads(rt))[0])
	rt.dispatch({ "type": "weave.select_thread", "thread_id": held_id })
	var first: Dictionary = (ctx.last_snapshot as Dictionary).duplicate(true)
	rt.dispatch({ "type": "weave.select_thread", "thread_id": held_id })
	_eq(m, "repeated select gives the same snapshot data", ctx.last_snapshot["data"], first["data"])
	return _done(m)


static func _t_rite_list_is_held_only_in_arrival_order() -> Dictionary:
	var env := _env("held_list")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	_fill_seven(rt)
	# Make Dictionary order differ from arrival order: rebuild the store with reversed insertion.
	var store: Dictionary = _threads(rt)
	var reversed_ids: Array = store.keys()
	reversed_ids.reverse()
	var rebuilt: Dictionary = {}
	for id_v in reversed_ids:
		rebuilt[id_v] = store[id_v]
	(rt.flow_ctx.save_data["sanctum"] as Dictionary)["threads"] = rebuilt
	var data: Dictionary = FlowWeavingRiteState.build_snapshot(rt.flow_ctx, 0)["data"]
	var ids: Array = []
	for row_v in (data["thread_reserve"] as Array):
		ids.append(str((row_v as Dictionary)["id"]))
	_eq(m, "rite list = first 4 by arrived_seq even with reversed store order", ids, ThreadService.ordered_ids(rebuilt).slice(0, 4))
	return _done(m)


## NEW: a selected Thread that stops being held is cleared on flow_ctx by weave.begin_rite (refused),
## not by the snapshot builder; a pure snapshot build leaves flow_ctx untouched.
static func _t_stale_selection_is_cleared_in_ctx() -> Dictionary:
	var env := _env("stale_sel")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var ctx: FlowContext = rt.flow_ctx
	var m: Array = []
	_fill_seven(rt)
	rt.dispatch({ "type": RITE_START, "echo_id": str(_starter_echo(rt)["id"]) })
	var chosen: String = str(ThreadService.ordered_ids(_threads(rt))[0])
	rt.dispatch({ "type": "weave.select_thread", "thread_id": chosen })
	_eq(m, "held Thread selected", ctx.selected_weave_thread_id, chosen)
	# Push the selected Thread behind the others: it is now loose (7 Threads, cap 4).
	(_threads(rt)[chosen] as Dictionary)["arrived_seq"] = 99
	_eq(m, "selected Thread is no longer held", ThreadService.is_held(_threads(rt), ThreadService.cap_for(ctx.save_data, rt.config_service), chosen), false)
	var data: Dictionary = FlowWeavingRiteState.build_snapshot(ctx, 0)["data"]
	_eq(m, "pure snapshot build blanks the local copy", str(data["selected_thread_id"]), "")
	_eq(m, "pure snapshot build leaves flow_ctx unchanged", ctx.selected_weave_thread_id, chosen)
	var before: Dictionary = (_threads(rt) as Dictionary).duplicate(true)
	rt.dispatch({ "type": "weave.begin_rite" })
	_eq(m, "begin_rite refused: no resolution", ctx.weave_resolution.is_empty(), true)
	_eq(m, "begin_rite refused: no lock", ctx.weave_commit_locked, false)
	_eq(m, "begin_rite refused: store unchanged", _threads(rt), before)
	_eq(m, "begin_rite refused: flow_ctx selection cleared", ctx.selected_weave_thread_id, "")
	return _done(m)


## NEW (service held check): apply_outcome refuses a loose Thread for every outcome; nothing changes.
static func _t_apply_outcome_refuses_loose() -> Dictionary:
	var env := _env("apply_loose")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var ctx: FlowContext = rt.flow_ctx
	var m: Array = []
	_fill_seven(rt)
	var cfg: int = ThreadService.cap_for(ctx.save_data, rt.config_service)
	var loose_id: String = str(ThreadService.ordered_ids(_threads(rt))[4])
	var echo: Dictionary = _starter_echo(rt)
	var before_threads: Dictionary = (_threads(rt) as Dictionary).duplicate(true)
	var before_echo: Dictionary = echo.duplicate(true)
	for outcome in ["accept", "reject", "defer"]:
		WeavingRiteService.apply_outcome(outcome, str(echo["id"]), loose_id, ctx.save_data, ctx.logger, 0, cfg)
		_eq(m, "%s: store unchanged" % outcome, _threads(rt), before_threads)
		_eq(m, "%s: echo unchanged" % outcome, echo, before_echo)
	var held_id: String = str(ThreadService.ordered_ids(_threads(rt))[0])
	WeavingRiteService.apply_outcome("reject", str(echo["id"]), held_id, ctx.save_data, ctx.logger, 0, cfg)
	_eq(m, "held Thread still woven away", _threads(rt).has(held_id), false)
	return _done(m)


## NEW (fail-loud fix): with no base_reserve_cap nothing is held, so the rite cannot start.
## push_error prints one ERROR line per call; the log line is expected.
static func _t_missing_cap_holds_nothing() -> Dictionary:
	var m: Array = []
	var threads := _fake_threads(3)
	_eq(m, "cap 0 on {}", ThreadService.reserve_cap({}, {}, {}), 0)
	_eq(m, "nothing held", ThreadService.held_ids(threads, ThreadService.reserve_cap({}, {}, {})), [])
	_eq(m, "everything loose", ThreadService.loose_ids(threads, ThreadService.reserve_cap({}, {}, {})), _ids(3))
	_eq(m, "other keys do not satisfy it", ThreadService.reserve_cap({ "count_thresholds": {} }, {}, {}), 0)
	return _done(m)


# ---------------------------------------------------------------------------
# 6. NEW in step 3: cap growth by Continuity band, high-water mark
# ---------------------------------------------------------------------------

## Fixed test config with a different cap per band, so every band edge shows. Not the shipped values.
static func _bands_cfg() -> Dictionary:
	return { "bands": [
		{ "name": "awakening", "min_points": 0 }, { "name": "habit", "min_points": 5 },
		{ "name": "role", "min_points": 15 }, { "name": "governance", "min_points": 30 },
		{ "name": "differentiation", "min_points": 50 }, { "name": "cultural_maturity", "min_points": 75 },
	] }


static func _threads_cfg_fixed() -> Dictionary:
	return { "base_reserve_cap": 4, "cap_by_band": {
		"habit": 5, "role": 6, "governance": 7, "differentiation": 8, "cultural_maturity": 9 } }


static func _save_at(points: int, high_water: int = 0) -> Dictionary:
	return { "sanctum": { "continuity": points, "cap_high_water": high_water, "threads": {} } }


static func _t_cap_by_band_and_edges() -> Dictionary:
	var m: Array = []
	var cfg := _threads_cfg_fixed()
	var bands := _bands_cfg()
	# [points, expected cap]: each band edge and the point just below it.
	var cases: Array = [[0, 4], [4, 4], [5, 5], [14, 5], [15, 6], [29, 6], [30, 7], [49, 7], [50, 8], [74, 8], [75, 9], [200, 9]]
	for c in cases:
		_eq(m, "points %d" % int(c[0]), ThreadService.reserve_cap(cfg, bands, _save_at(int(c[0]))), int(c[1]))
	return _done(m)


static func _t_cap_missing_band_entry_falls_back_to_base() -> Dictionary:
	var m: Array = []
	var cfg := { "base_reserve_cap": 4, "cap_by_band": { "role": 6 } }
	_eq(m, "band habit not listed: base", ThreadService.reserve_cap(cfg, _bands_cfg(), _save_at(5)), 4)
	_eq(m, "no cap_by_band at all: base", ThreadService.reserve_cap({ "base_reserve_cap": 4 }, _bands_cfg(), _save_at(80)), 4)
	_eq(m, "a band value below base never lowers the cap", ThreadService.reserve_cap({ "base_reserve_cap": 4, "cap_by_band": { "habit": 2 } }, _bands_cfg(), _save_at(5)), 4)
	return _done(m)


## D-10: a Continuity drop never shrinks the cap, once sync has stored the high-water mark.
static func _t_band_drop_does_not_shrink_cap() -> Dictionary:
	var m: Array = []
	var cfg := _threads_cfg_fixed()
	var bands := _bands_cfg()
	var save := _save_at(0)
	var logger := StructuredLogger.new()
	ContinuityService.add_points(save, 15, "test", logger, 0)
	ThreadService.sync_cap_high_water(save, cfg, bands)
	_eq(m, "role band: cap 6", ThreadService.reserve_cap(cfg, bands, save), 6)
	_eq(m, "high-water stored", int(save["sanctum"]["cap_high_water"]), 6)
	ContinuityService.apply_penalty(save, 15, "test", logger, 1)
	_eq(m, "points back to 0", ContinuityService.get_points(save), 0)
	_eq(m, "cap stays 6 after the drop", ThreadService.reserve_cap(cfg, bands, save), 6)
	ThreadService.sync_cap_high_water(save, cfg, bands)
	_eq(m, "sync after the drop keeps the mark", int(save["sanctum"]["cap_high_water"]), 6)
	return _done(m)


static func _t_reserve_cap_is_a_pure_read() -> Dictionary:
	var m: Array = []
	var save := _save_at(30)
	var before := save.duplicate(true)
	ThreadService.reserve_cap(_threads_cfg_fixed(), _bands_cfg(), save)
	_eq(m, "reserve_cap wrote nothing", save, before)
	return _done(m)


## Growth promotes the oldest loose Thread by derivation: 5 Threads at cap 4 hold 4; at role all 5 are held.
static func _t_cap_growth_promotes_oldest_loose() -> Dictionary:
	var m: Array = []
	var cfg := { "base_reserve_cap": 4, "cap_by_band": { "role": 5 } }
	var bands := _bands_cfg()
	var save := _save_at(0)
	var threads := _fake_threads(5)
	var cap0 := ThreadService.reserve_cap(cfg, bands, save)
	_eq(m, "cap 4: one loose", ThreadService.loose_ids(threads, cap0), ["thread.fake.4"])
	ContinuityService.add_points(save, 15, "test", StructuredLogger.new(), 0)
	var cap1 := ThreadService.reserve_cap(cfg, bands, save)
	_eq(m, "role: cap 5", cap1, 5)
	_eq(m, "role: all 5 held, none loose", [ThreadService.held_ids(threads, cap1).size(), ThreadService.loose_ids(threads, cap1).size()], [5, 0])
	return _done(m)


## Through dispatch: an Accept raises Continuity across the role edge, the cap grows, the high-water
## mark is written at the dispatch exit (FlowRuntime), and the rite list shows 5. Expected cap comes from the config.
static func _t_accept_across_band_grows_cap_and_stores_high_water() -> Dictionary:
	var run: Dictionary = _rite_run("cap_growth", "courage", 80, 5, 14)
	if not bool(run.get("ok", false)):
		return run
	var m: Array = []
	var rt: FlowRuntime = run["rt"]
	var tcfg: Dictionary = ConfigService.get_threads_cfg(rt.config_service)
	var want: int = maxi(int(tcfg["base_reserve_cap"]), int((tcfg["cap_by_band"] as Dictionary).get("role", 0)))
	_eq(m, "outcome", run["outcome"], "accept")
	_eq(m, "points crossed 15", ContinuityService.get_points(rt.flow_ctx.save_data) >= 15, true)
	_eq(m, "cap_high_water written", int((rt.flow_ctx.save_data["sanctum"] as Dictionary)["cap_high_water"]), want)
	_eq(m, "Sanctum reports the grown cap", int(run["after"]["sanctum_cap"]), want)
	_eq(m, "rite rows = min(cap, 6 left)", int(run["after"]["rite_rows"]), mini(want, 6))
	return _done(m)


static func _t_cap_high_water_survives_save_and_load() -> Dictionary:
	var env := _env("hw_save")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var ctx: FlowContext = rt.flow_ctx
	var m: Array = []
	(ctx.save_data["sanctum"] as Dictionary)["cap_high_water"] = 6
	var path: String = TestSaveHarness.fresh_save_path("weave_thread_char_hw.json")
	if not SaveService.save_to_file(path, ctx.save_data, ctx.logger, 0):
		return { "ok": false, "error": "save_to_file refused the save" }
	var loaded: Dictionary = SaveService.load_from_file(path, ctx.logger, 0, ConfigService.get_directives_cfg(rt.config_service))
	TestSaveHarness.remove_save_artifacts(path)
	var after: Dictionary = (loaded["data"] as Dictionary)["sanctum"]
	_eq(m, "cap_high_water survives", int(after["cap_high_water"]), 6)
	_eq(m, "cap stays 6 at Continuity 0 after load", ThreadService.reserve_cap(ConfigService.get_threads_cfg(rt.config_service), ConfigService.get_continuity_cfg(rt.config_service), loaded["data"]), 6)
	return _done(m)


static func _t_new_save_cap_is_consistent() -> Dictionary:
	var env := _env("new_save")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var ctx: FlowContext = rt.flow_ctx
	var m: Array = []
	(ctx.save_data["sanctum"] as Dictionary)["continuity"] = 0
	(ctx.save_data["sanctum"] as Dictionary)["cap_high_water"] = 0
	var tcfg: Dictionary = ConfigService.get_threads_cfg(rt.config_service)
	var want: int = maxi(int(tcfg["base_reserve_cap"]), int((tcfg["cap_by_band"] as Dictionary).get("awakening", 0)))
	_eq(m, "fresh save cap = base / awakening cap", ThreadService.cap_for(ctx.save_data, rt.config_service), want)
	_keeper_intake(rt, "compassion")
	_eq(m, "cap unchanged by the Keeper Thread", ThreadService.cap_for(ctx.save_data, rt.config_service), want)
	_eq(m, "schema default high-water is 0", int((SaveSchema.make_new_save(1)["sanctum"] as Dictionary)["cap_high_water"]), 0)
	return _done(m)


## Config guard (no code clamp): every cap_by_band value is >= base_reserve_cap and fits the rite screen.
## core/ has no row-count constant; the Weave screen draws the Thread string at the real cap (ThreadString), and this guard holds every cap to 6 or fewer.
const RITE_SCREEN_THREAD_ROWS := 6

static func _t_cap_by_band_config_guard() -> Dictionary:
	var env := _env("cap_guard")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	var tcfg: Dictionary = ConfigService.get_threads_cfg(rt.config_service)
	var base: int = int(tcfg["base_reserve_cap"])
	var by_band: Dictionary = tcfg["cap_by_band"]
	_eq(m, "base_reserve_cap fits the rite screen", base <= RITE_SCREEN_THREAD_ROWS, true)
	var band_names: Array = []
	for b_v in (ConfigService.get_continuity_cfg(rt.config_service)["bands"] as Array):
		band_names.append(str((b_v as Dictionary)["name"]))
	_eq(m, "every Continuity band has a cap_by_band entry", band_names.filter(func(n): return not by_band.has(n)), [])
	for band in by_band.keys():
		var v: int = int(by_band[band])
		_eq(m, "%s >= base_reserve_cap" % band, v >= base, true)
		_eq(m, "%s <= rite screen rows" % band, v <= RITE_SCREEN_THREAD_ROWS, true)
	return _done(m)


static func _role_cap(rt: FlowRuntime) -> int:
	var tcfg: Dictionary = ConfigService.get_threads_cfg(rt.config_service)
	return maxi(int(tcfg["base_reserve_cap"]), int((tcfg["cap_by_band"] as Dictionary).get("role", 0)))


## A Reject through weave dispatch drops Continuity out of the role band. The cap does not shrink
## and no held Thread is demoted (D-10). Fails without the FlowRuntime exit sync: the mark stays 0.
static func _t_reject_after_growth_keeps_cap() -> Dictionary:
	var run: Dictionary = _rite_run("reject_growth", "acceptance", 80, 5, 15)
	if not bool(run.get("ok", false)):
		return run
	var m: Array = []
	var rt: FlowRuntime = run["rt"]
	var want := _role_cap(rt)
	_eq(m, "outcome", run["outcome"], "reject")
	_eq(m, "Continuity fell below the role edge", ContinuityService.get_points(rt.flow_ctx.save_data) < 15, true)
	_eq(m, "high-water mark kept", int((rt.flow_ctx.save_data["sanctum"] as Dictionary)["cap_high_water"]), want)
	_eq(m, "cap did not shrink", ThreadService.cap_for(rt.flow_ctx.save_data, rt.config_service), want)
	_eq(m, "Sanctum reports the kept cap", int(run["after"]["sanctum_cap"]), want)
	# Held before: first `want` by arrival. All of them except the woven one are still listed.
	var kept: Array = ThreadService.ordered_ids(run["before_threads"]).slice(0, want)
	kept.erase(run["chosen"])
	for id_v in kept:
		_eq(m, "still held: %s" % str(id_v), (run["after"]["rite_ids"] as Array).has(id_v), true)
	return _done(m)


## Any Continuity raise, however it happens (here a direct write, like the debug institution unlock),
## is stored by the next dispatch. A later drop leaves the cap alone. Needs no per-caller sync.
static func _t_any_continuity_raise_is_stored_at_dispatch_exit() -> Dictionary:
	var env := _env("exit_sync")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var ctx: FlowContext = rt.flow_ctx
	var m: Array = []
	var want := _role_cap(rt)
	(ctx.save_data["sanctum"] as Dictionary)["continuity"] = 15
	_eq(m, "before any dispatch: mark not stored", int((ctx.save_data["sanctum"] as Dictionary)["cap_high_water"]) < want, true)
	rt.dispatch({ "type": "weave.enter_rite" })
	_eq(m, "mark stored by the dispatch", int((ctx.save_data["sanctum"] as Dictionary)["cap_high_water"]), want)
	ContinuityService.apply_penalty(ctx.save_data, 15, "test", ctx.logger, 0)
	_eq(m, "cap stays after the drop", ThreadService.cap_for(ctx.save_data, rt.config_service), want)
	return _done(m)


## A save written before step 3 has Continuity but no mark. Boot stores the mark before any penalty can run.
static func _t_boot_syncs_a_save_with_no_mark() -> Dictionary:
	var env := _env("boot_sync")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	var want := _role_cap(rt)
	var sanctum: Dictionary = rt.flow_ctx.save_data["sanctum"]
	sanctum["continuity"] = 20
	sanctum["cap_high_water"] = 0
	if not SaveService.save_to_file(rt.save_path, rt.flow_ctx.save_data, rt.flow_ctx.logger, 0):
		return { "ok": false, "error": "save_to_file refused the save" }
	var logger := StructuredLogger.new()
	logger.set_level("off")
	var rt2 := FlowRuntime.new(logger, ConfigService.new(), rt.save_path)
	rt2.boot()
	_eq(m, "mark stored in memory at boot", int((rt2.flow_ctx.save_data["sanctum"] as Dictionary)["cap_high_water"]), want)
	_eq(m, "loading requests no save", rt2.flow_ctx.save_request, false)
	# A Continuity raise during play still requests a save and stores the higher mark.
	(rt2.flow_ctx.save_data["sanctum"] as Dictionary)["continuity"] = 50  # differentiation band: cap 6, above the role cap 5
	rt2.dispatch({ "type": "weave.enter_rite" })
	_eq(m, "raise stores the mark and flushes", rt2.flow_ctx.save_request, false)
	_eq(m, "raise wrote the save with the mark", int((SaveService.load_from_file(rt.save_path, rt.flow_ctx.logger, 0, ConfigService.get_directives_cfg(rt.config_service))["data"]["sanctum"] as Dictionary)["cap_high_water"]) > want, true)
	return _done(m)


static func _t_tuned_up_cap_and_old_save_do_not_shrink() -> Dictionary:
	var m: Array = []
	var bands := _bands_cfg()
	var logger := StructuredLogger.new()
	# Tuned upward: the mark was stored at role = 5; config now says role = 6.
	var save := _save_at(15, 5)
	var tuned := { "base_reserve_cap": 4, "cap_by_band": { "role": 6 } }
	_eq(m, "tuned up: cap follows the config", ThreadService.reserve_cap(tuned, bands, save), 6)
	_eq(m, "tuned up: sync stores 6", ThreadService.sync_cap_high_water(save, tuned, bands), true)
	ContinuityService.apply_penalty(save, 15, "test", logger, 0)
	_eq(m, "tuned up: no shrink after a penalty", ThreadService.reserve_cap(tuned, bands, save), 6)
	# Old save: Continuity 20 (role), mark 0.
	var old := _save_at(20, 0)
	var cfg := { "base_reserve_cap": 4, "cap_by_band": { "role": 5 } }
	_eq(m, "old save: sync stores the band cap", ThreadService.sync_cap_high_water(old, cfg, bands), true)
	ContinuityService.apply_penalty(old, 20, "test", logger, 0)
	_eq(m, "old save: no shrink after a penalty", ThreadService.reserve_cap(cfg, bands, old), 5)
	_eq(m, "sync with nothing to raise returns false", ThreadService.sync_cap_high_water(old, cfg, bands), false)
	return _done(m)


## A wrong-typed counter becomes 0 on load; a float becomes an int. A missing key is not a repair.
static func _t_save_repairs_thread_counters() -> Dictionary:
	var env := _env("repair")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var ctx: FlowContext = rt.flow_ctx
	var m: Array = []
	var sanctum: Dictionary = ctx.save_data["sanctum"]
	sanctum["thread_seq_next"] = "abc"
	sanctum["cap_high_water"] = { "x": 1 }
	var path: String = TestSaveHarness.fresh_save_path("weave_thread_char_repair.json")
	if not SaveService.save_to_file(path, ctx.save_data, ctx.logger, 0):
		return { "ok": false, "error": "save_to_file refused the save" }
	var loaded: Dictionary = SaveService.load_from_file(path, ctx.logger, 0, ConfigService.get_directives_cfg(rt.config_service))
	TestSaveHarness.remove_save_artifacts(path)
	var after: Dictionary = (loaded["data"] as Dictionary)["sanctum"]
	_eq(m, "thread_seq_next wrong type -> 0", after["thread_seq_next"], 0)
	_eq(m, "cap_high_water wrong type -> 0", after["cap_high_water"], 0)
	_eq(m, "types are int", [typeof(after["thread_seq_next"]), typeof(after["cap_high_water"])], [TYPE_INT, TYPE_INT])
	return _done(m)


static func _awakening_cap(rt: FlowRuntime) -> int:
	var tcfg: Dictionary = ConfigService.get_threads_cfg(rt.config_service)
	return maxi(int(tcfg["base_reserve_cap"]), int((tcfg["cap_by_band"] as Dictionary).get("awakening", 0)))


## flow.new_game installs a fresh save with Continuity 0, the same points as the old save, so only the
## gate reset in FlowRuntime._handle_new_game lets the next dispatch store the mark. Without the reset it stays 0.
static func _t_new_game_resets_the_cap_sync_gate() -> Dictionary:
	var env := _env("new_game_gate")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	_eq(m, "old save is at Continuity 0 and was synced", ContinuityService.get_points(rt.flow_ctx.save_data), 0)
	rt.dispatch({ "type": "flow.new_game" })
	_eq(m, "new save mark = awakening cap", int((rt.flow_ctx.save_data["sanctum"] as Dictionary)["cap_high_water"]), _awakening_cap(rt))
	return _done(m)


## The stored mark lags a cap_by_band tuned upward while Continuity stays the same (the gate skips the
## sync); the cap itself is right because reserve_cap reads the config; the next boot stores the mark.
static func _t_mark_lags_config_until_next_boot() -> Dictionary:
	var env := _env("mark_lag")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var ctx: FlowContext = rt.flow_ctx
	var m: Array = []
	var want := _role_cap(rt)
	var sanctum: Dictionary = ctx.save_data["sanctum"]
	sanctum["continuity"] = 15
	rt.dispatch({ "type": "weave.enter_rite" })
	_eq(m, "mark stored at the role cap", int(sanctum["cap_high_water"]), want)
	# Stand in for "config tuned upward": the mark is behind the config's cap, points unchanged.
	sanctum["cap_high_water"] = want - 1
	rt.dispatch({ "type": "weave.enter_rite" })
	_eq(m, "same points: the mark is not touched in session", int(sanctum["cap_high_water"]), want - 1)
	_eq(m, "the cap is still right (config read)", ThreadService.cap_for(ctx.save_data, rt.config_service), want)
	if not SaveService.save_to_file(rt.save_path, ctx.save_data, ctx.logger, 0):
		return { "ok": false, "error": "save_to_file refused the save" }
	var logger := StructuredLogger.new()
	logger.set_level("off")
	var rt2 := FlowRuntime.new(logger, ConfigService.new(), rt.save_path)
	rt2.boot()
	_eq(m, "next boot stores the mark in memory", int((rt2.flow_ctx.save_data["sanctum"] as Dictionary)["cap_high_water"]), want)
	_eq(m, "next boot requests no save", rt2.flow_ctx.save_request, false)
	return _done(m)


## Same neighbour pattern as the other sanctum ints: a wrong type becomes 0 and counts as a repair;
## an int or float becomes an int and is not a repair; a negative int is kept as is (the neighbours
## do not clamp it; reserve_cap and _next_seq both ignore a negative value).
static func _t_repair_counter_value_cases() -> Dictionary:
	var env := _env("repair_cases")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	# Settle every unrelated repair first, so the returned flag reflects only the counters.
	var base: Dictionary = (rt.flow_ctx.save_data as Dictionary).duplicate(true)
	SaveService._apply_additive_defaults_and_repairs(base)
	var cases: Array = [
		["bool", true, 0, true], ["bool false", false, 0, true], ["null", null, 0, true], ["string", "x", 0, true],
		["negative int", -3, -3, false], ["float", 2.7, 2, false], ["int", 5, 5, false],
	]
	for key in ["thread_seq_next", "cap_high_water"]:
		for c in cases:
			var save: Dictionary = base.duplicate(true)
			(save["sanctum"] as Dictionary)[key] = c[1]
			var repaired: bool = SaveService._apply_additive_defaults_and_repairs(save)
			var got: Variant = (save["sanctum"] as Dictionary)[key]
			_eq(m, "%s %s: value" % [key, c[0]], got, c[2])
			_eq(m, "%s %s: stored as int" % [key, c[0]], typeof(got), TYPE_INT)
			_eq(m, "%s %s: counts as a repair" % [key, c[0]], repaired, c[3])
	return _done(m)


## Boot of a NEW save writes the first file with the mark already stored. The first file is read
## straight after boot() (no dispatch). Same boot-on-a-missing-file path as FlowTransactionTests._make_runtime.
static func _t_boot_new_save_first_file_has_mark() -> Dictionary:
	var path: String = TestSaveHarness.fresh_save_path("weave_thread_char_boot_new.json")
	var logger := StructuredLogger.new()
	logger.set_level("off")
	var rt := FlowRuntime.new(logger, ConfigService.new(), path)
	rt.boot()
	var m: Array = []
	var loaded: Dictionary = SaveService.load_from_file(path, logger, 0)
	TestSaveHarness.remove_save_artifacts(path)
	_eq(m, "load status", str(loaded.get("status", "")), SaveService.LOAD_LOADED)
	var sanctum: Dictionary = (loaded["data"] as Dictionary)["sanctum"]
	_eq(m, "first file mark = awakening cap", int(sanctum["cap_high_water"]), _awakening_cap(rt))
	return _done(m)


## The weave dispatch (WeaveController.handle_begin_rite) writes the skip state: Accept and Reject set the
## flag and zero the run; a Defer sets it and counts one. A Defer writes no new weave_memory_marks meaning.
static func _t_rite_outcome_writes_skip_flags() -> Dictionary:
	var m: Array = []
	var cases: Array = [["accept", "courage", 80, 5], ["reject", "acceptance", 80, 5], ["defer", "courage", 5, 90]]
	for c in cases:
		var run: Dictionary = _rite_run("skip_" + str(c[0]), str(c[1]), int(c[2]), int(c[3]))
		if not bool(run.get("ok", false)):
			return run
		var sanctum: Dictionary = (run["rt"] as FlowRuntime).flow_ctx.save_data["sanctum"]
		_eq(m, "%s: outcome" % c[0], run["outcome"], c[0])
		_eq(m, "%s: weave_since_tick" % c[0], bool(sanctum.get("weave_since_tick", false)), true)
		_eq(m, "%s: defer_skip_run" % c[0], int(sanctum.get("defer_skip_run", -1)), 1 if c[0] == "defer" else 0)
	return _done(m)


## Wrong types of the loose-loss fields get the schema default on load, the same way as the counters.
static func _t_repair_loose_fields() -> Dictionary:
	var env := _env("repair_loose")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	var base: Dictionary = (rt.flow_ctx.save_data as Dictionary).duplicate(true)
	SaveService._apply_additive_defaults_and_repairs(base)
	var cases: Array = [
		["first_loose_used", "yes", false], ["weave_since_tick", 1, false], ["last_loose_token", 5, ""],
		["unravel_ledger", {}, []], ["defer_skip_run", "x", 0],
	]
	for c in cases:
		var save: Dictionary = base.duplicate(true)
		(save["sanctum"] as Dictionary)[c[0]] = c[1]
		var repaired: bool = SaveService._apply_additive_defaults_and_repairs(save)
		_eq(m, "%s: default" % c[0], (save["sanctum"] as Dictionary)[c[0]], c[2])
		_eq(m, "%s: counts as a repair" % c[0], repaired, true)
	var ok_save: Dictionary = base.duplicate(true)
	(ok_save["sanctum"] as Dictionary)["first_loose_used"] = true
	_eq(m, "a right-typed value is no repair", SaveService._apply_additive_defaults_and_repairs(ok_save), false)
	return _done(m)


## SaveService repairs each Thread: a null or string arrived_seq / loose_ticks becomes 0, a float becomes an int,
## a Thread that is not a Dictionary is dropped.
static func _t_repair_per_thread_counters() -> Dictionary:
	var env := _env("repair_thread")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	var save: Dictionary = (rt.flow_ctx.save_data as Dictionary).duplicate(true)
	SaveService._apply_additive_defaults_and_repairs(save)
	(save["sanctum"] as Dictionary)["threads"] = {
		"t.null": { "id": "t.null", "arrived_seq": null, "loose_ticks": null },
		"t.str": { "id": "t.str", "arrived_seq": "x", "loose_ticks": "y" },
		"t.float": { "id": "t.float", "arrived_seq": 2.0, "loose_ticks": 1.0 },
		"t.ok": { "id": "t.ok", "arrived_seq": 4, "loose_ticks": 3 },
		"t.old": { "id": "t.old" },
		"t.bad": 7,
	}
	var repaired: bool = SaveService._apply_additive_defaults_and_repairs(save)
	var threads: Dictionary = (save["sanctum"] as Dictionary)["threads"]
	_eq(m, "repair reported", repaired, true)
	_eq(m, "null -> 0", [threads["t.null"]["arrived_seq"], threads["t.null"]["loose_ticks"]], [0, 0])
	_eq(m, "string -> 0", [threads["t.str"]["arrived_seq"], threads["t.str"]["loose_ticks"]], [0, 0])
	_eq(m, "float -> int", [typeof(threads["t.float"]["arrived_seq"]), threads["t.float"]["arrived_seq"], threads["t.float"]["loose_ticks"]], [TYPE_INT, 2, 1])
	_eq(m, "right values kept", [threads["t.ok"]["arrived_seq"], threads["t.ok"]["loose_ticks"]], [4, 3])
	_eq(m, "missing loose_ticks is not invented", threads["t.old"].has("loose_ticks"), false)
	_eq(m, "missing arrived_seq is backfilled above the highest", threads["t.old"]["arrived_seq"], 5)
	_eq(m, "counter follows the backfill", (save["sanctum"] as Dictionary)["thread_seq_next"], 6)
	_eq(m, "non-Dictionary Thread dropped", threads.has("t.bad"), false)
	return _done(m)


## A Thread with no arrived_seq gets a distinct value above every existing one, by id. A repaired save repairs nothing more.
static func _t_repair_backfills_missing_arrived_seq() -> Dictionary:
	var env := _env("repair_backfill")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	var save: Dictionary = (rt.flow_ctx.save_data as Dictionary).duplicate(true)
	SaveService._apply_additive_defaults_and_repairs(save)
	(save["sanctum"] as Dictionary)["threads"] = {
		"t.b": { "id": "t.b", "virtue": "courage", "quality_tier": "clean" },
		"t.a": { "id": "t.a", "virtue": "truth", "quality_tier": "clean" },
		"t.k": { "id": "t.k", "arrived_seq": 7, "loose_ticks": 0 },
	}
	(save["sanctum"] as Dictionary)["thread_seq_next"] = 3
	_eq(m, "repair reported", SaveService._apply_additive_defaults_and_repairs(save), true)
	var threads: Dictionary = (save["sanctum"] as Dictionary)["threads"]
	_eq(m, "ordered by id above 7", [threads["t.a"]["arrived_seq"], threads["t.b"]["arrived_seq"], threads["t.k"]["arrived_seq"]], [8, 9, 7])
	_eq(m, "ints", typeof(threads["t.a"]["arrived_seq"]), TYPE_INT)
	_eq(m, "counter above all", (save["sanctum"] as Dictionary)["thread_seq_next"], 10)
	var order1 := ThreadService.ordered_ids(threads)
	var held1 := ThreadService.held_ids(threads, 2)
	_eq(m, "second repair is no repair", SaveService._apply_additive_defaults_and_repairs(save), false)
	_eq(m, "order stable", ThreadService.ordered_ids(threads), order1)
	_eq(m, "held stable", ThreadService.held_ids(threads, 2), held1)
	return _done(m)


# ---------------------------------------------------------------------------
# D-52: the Echo and the Thread are picked in any order
# ---------------------------------------------------------------------------

static func _rite_data(rt: FlowRuntime) -> Dictionary:
	return rt.flow_ctx.last_snapshot["data"]


static func _begin_disabled(rt: FlowRuntime) -> bool:
	return bool(((rt.flow_ctx.last_snapshot["actions"] as Dictionary)["cta.begin_rite"] as Dictionary)["disabled"])


## Opens the rite with 7 Threads (4 held) through weave.enter_rite. Returns the first held id.
static func _open_rite(rt: FlowRuntime) -> String:
	_fill_seven(rt)
	rt.dispatch({ "type": "weave.enter_rite" })
	return str(ThreadService.ordered_ids(_threads(rt))[0])


static func _t_rite_enter_opens_select_with_candidates() -> Dictionary:
	var env := _env("d52_enter")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	_open_rite(rt)
	var data := _rite_data(rt)
	_eq(m, "type", str(rt.flow_ctx.last_snapshot["type"]), FlowStateIds.WEAVING_RITE)
	_eq(m, "phase", str(data["phase"]), "select")
	_eq(m, "candidates = roster", (data["echo_candidates"] as Array).size(), ((rt.flow_ctx.save_data["sanctum"] as Dictionary)["roster"] as Array).size())
	_eq(m, "held Threads listed", (data["thread_reserve"] as Array).size(), 4)
	_eq(m, "begin disabled", _begin_disabled(rt), true)
	return _done(m)


static func _t_rite_thread_first_then_echo_reaches_invitation() -> Dictionary:
	var env := _env("d52_thread_first")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	var held_id := _open_rite(rt)
	rt.dispatch({ "type": "weave.select_thread", "thread_id": held_id })
	_eq(m, "thread only: phase", str(_rite_data(rt)["phase"]), "select")
	_eq(m, "thread only: thread kept in snapshot", str(_rite_data(rt)["selected_thread_id"]), held_id)
	_eq(m, "thread only: begin disabled", _begin_disabled(rt), true)
	_eq(m, "thread only: candidates still listed", (_rite_data(rt)["echo_candidates"] as Array).is_empty(), false)
	rt.dispatch({ "type": "weave.pick_echo", "echo_id": str(_starter_echo(rt)["id"]) })
	_eq(m, "both: phase", str(_rite_data(rt)["phase"]), "invitation")
	_eq(m, "both: invitation lines", (_rite_data(rt)["invitation_lines"] as Array).is_empty(), false)
	_eq(m, "both: begin enabled", _begin_disabled(rt), false)
	return _done(m)


static func _t_rite_echo_first_then_thread_reaches_invitation() -> Dictionary:
	var env := _env("d52_echo_first")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	var held_id := _open_rite(rt)
	var echo_id: String = str(_starter_echo(rt)["id"])
	rt.dispatch({ "type": "weave.pick_echo", "echo_id": echo_id })
	_eq(m, "echo only: phase", str(_rite_data(rt)["phase"]), "select")
	_eq(m, "echo only: echo shown", str((_rite_data(rt)["selected_echo"] as Dictionary)["id"]), echo_id)
	_eq(m, "echo only: begin disabled", _begin_disabled(rt), true)
	rt.dispatch({ "type": "weave.select_thread", "thread_id": held_id })
	_eq(m, "both: phase", str(_rite_data(rt)["phase"]), "invitation")
	_eq(m, "both: begin enabled", _begin_disabled(rt), false)
	return _done(m)


static func _t_rite_change_echo_keeps_held_thread() -> Dictionary:
	var env := _env("d52_change_echo")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var ctx: FlowContext = rt.flow_ctx
	var m: Array = []
	var held_id := _open_rite(rt)
	var roster: Array = (ctx.save_data["sanctum"] as Dictionary)["roster"]
	var other: Dictionary = (roster[0] as Dictionary).duplicate(true)
	other["id"] = "echo.d52.other"
	roster.append(other)
	rt.dispatch({ "type": "weave.select_thread", "thread_id": held_id })
	rt.dispatch({ "type": "weave.pick_echo", "echo_id": str(roster[0]["id"]) })
	rt.dispatch({ "type": "weave.pick_echo", "echo_id": "echo.d52.other" })
	_eq(m, "second Echo stored", ctx.selected_weave_echo_id, "echo.d52.other")
	_eq(m, "Thread kept in ctx", ctx.selected_weave_thread_id, held_id)
	_eq(m, "phase", str(_rite_data(rt)["phase"]), "invitation")
	rt.dispatch({ "type": "weave.pick_echo", "echo_id": "echo.d52.other" })
	_eq(m, "repeat pick: Thread kept", ctx.selected_weave_thread_id, held_id)
	_eq(m, "repeat pick: phase", str(_rite_data(rt)["phase"]), "invitation")
	return _done(m)


static func _t_rite_pick_unknown_echo_refused() -> Dictionary:
	var env := _env("d52_unknown")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var ctx: FlowContext = rt.flow_ctx
	var m: Array = []
	var held_id := _open_rite(rt)
	var echo_id: String = str(_starter_echo(rt)["id"])
	rt.dispatch({ "type": "weave.select_thread", "thread_id": held_id })
	rt.dispatch({ "type": "weave.pick_echo", "echo_id": echo_id })
	var before: Dictionary = (ctx.last_snapshot as Dictionary).duplicate(true)
	rt.dispatch({ "type": "weave.pick_echo", "echo_id": "echo.does.not.exist" })
	_eq(m, "Echo unchanged", ctx.selected_weave_echo_id, echo_id)
	_eq(m, "Thread unchanged", ctx.selected_weave_thread_id, held_id)
	_eq(m, "snapshot unchanged", ctx.last_snapshot, before)
	var outcome: FlowActionOutcome = WeaveController.new(ctx, rt.config_service, ctx.logger).handle_pick_echo({ "echo_id": "echo.does.not.exist" }, 0)
	_eq(m, "error code", outcome.error_code, "echo_not_found")
	_eq(m, "no save asked", outcome.save_reasons.is_empty(), true)
	return _done(m)


static func _t_rite_begin_with_one_pick_is_refused() -> Dictionary:
	var env := _env("d52_one_pick")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var ctx: FlowContext = rt.flow_ctx
	var m: Array = []
	var held_id := _open_rite(rt)
	var before: Dictionary = (_threads(rt) as Dictionary).duplicate(true)
	rt.dispatch({ "type": "weave.select_thread", "thread_id": held_id })
	rt.dispatch({ "type": "weave.begin_rite" })
	_eq(m, "thread only: no resolution", ctx.weave_resolution.is_empty(), true)
	_eq(m, "thread only: no lock", ctx.weave_commit_locked, false)
	rt.dispatch({ "type": "weave.enter_rite" })
	ctx.selected_weave_thread_id = ""
	rt.dispatch({ "type": "weave.pick_echo", "echo_id": str(_starter_echo(rt)["id"]) })
	rt.dispatch({ "type": "weave.begin_rite" })
	_eq(m, "echo only: no resolution", ctx.weave_resolution.is_empty(), true)
	_eq(m, "echo only: no lock", ctx.weave_commit_locked, false)
	_eq(m, "store unchanged", _threads(rt), before)
	return _done(m)


static func _t_rite_selected_thread_lost_keeps_echo() -> Dictionary:
	var env := _env("d52_thread_lost")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var ctx: FlowContext = rt.flow_ctx
	var m: Array = []
	var held_id := _open_rite(rt)
	var echo_id: String = str(_starter_echo(rt)["id"])
	rt.dispatch({ "type": "weave.pick_echo", "echo_id": echo_id })
	rt.dispatch({ "type": "weave.select_thread", "thread_id": held_id })
	(_threads(rt)[held_id] as Dictionary)["arrived_seq"] = 99
	var pure: Dictionary = FlowWeavingRiteState.build_snapshot(ctx, 0)["data"]
	_eq(m, "pure build: Thread blanked", str(pure["selected_thread_id"]), "")
	_eq(m, "pure build: Echo kept", str((pure["selected_echo"] as Dictionary)["id"]), echo_id)
	_eq(m, "pure build: phase", str(pure["phase"]), "select")
	rt.dispatch({ "type": "weave.begin_rite" })
	_eq(m, "begin refused: Thread cleared", ctx.selected_weave_thread_id, "")
	_eq(m, "begin refused: Echo kept", ctx.selected_weave_echo_id, echo_id)
	_eq(m, "begin refused: phase", str(_rite_data(rt)["phase"]), "select")
	return _done(m)


static func _t_rite_enter_while_open_is_ignored() -> Dictionary:
	var env := _env("d52_enter_open")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var ctx: FlowContext = rt.flow_ctx
	var m: Array = []
	var held_id := _open_rite(rt)
	var echo_id: String = str(_starter_echo(rt)["id"])
	rt.dispatch({ "type": "weave.pick_echo", "echo_id": echo_id })
	rt.dispatch({ "type": "weave.select_thread", "thread_id": held_id })
	var before: Dictionary = (ctx.last_snapshot as Dictionary).duplicate(true)
	rt.dispatch({ "type": "weave.enter_rite" })
	_eq(m, "Echo kept", ctx.selected_weave_echo_id, echo_id)
	_eq(m, "Thread kept", ctx.selected_weave_thread_id, held_id)
	_eq(m, "snapshot unchanged", ctx.last_snapshot, before)
	return _done(m)


static func _t_rite_enter_with_no_held_threads_opens_select() -> Dictionary:
	var env := _env("d52_no_threads")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	rt.dispatch({ "type": "weave.enter_rite" })
	_eq(m, "type", str(rt.flow_ctx.last_snapshot["type"]), FlowStateIds.WEAVING_RITE)
	_eq(m, "phase", str(_rite_data(rt)["phase"]), "select")
	_eq(m, "no Threads listed", (_rite_data(rt)["thread_reserve"] as Array).is_empty(), true)
	_eq(m, "candidates listed", (_rite_data(rt)["echo_candidates"] as Array).is_empty(), false)
	_eq(m, "begin disabled", _begin_disabled(rt), true)
	return _done(m)


static func _t_rite_start_for_echo_opens_select_with_echo() -> Dictionary:
	var env := _env("d52_start_echo")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	_fill_seven(rt)
	var echo_id: String = str(_starter_echo(rt)["id"])
	rt.dispatch({ "type": RITE_START, "echo_id": echo_id })
	var data := _rite_data(rt)
	_eq(m, "phase", str(data["phase"]), "select")
	_eq(m, "Echo seeded", str((data["selected_echo"] as Dictionary)["id"]), echo_id)
	_eq(m, "Thread empty", str(data["selected_thread_id"]), "")
	_eq(m, "candidates listed", (data["echo_candidates"] as Array).is_empty(), false)
	return _done(m)


static func _t_rite_aftermath_has_no_candidates() -> Dictionary:
	var env := _env("d52_aftermath")
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	var m: Array = []
	var held_id := _open_rite(rt)
	rt.dispatch({ "type": "weave.pick_echo", "echo_id": str(_starter_echo(rt)["id"]) })
	rt.dispatch({ "type": "weave.select_thread", "thread_id": held_id })
	rt.dispatch({ "type": "weave.begin_rite" })
	var data := _rite_data(rt)
	_eq(m, "phase", str(data["phase"]), "aftermath")
	_eq(m, "no candidates", (data["echo_candidates"] as Array).is_empty(), true)
	return _done(m)
