# res://tests/ThreadMomentTests.gd
# Thread moments (D-55): the memory, the plan and the timeline on ThreadString.
# No frames pass in these tests: the string is stepped by hand with fixed deltas through advance().
# How a moment looks and feels needs a look in the game (scripts/thread_moment_probe.tscn measures it).

extends RefCounted

const _STRING_SCENE := preload("res://ui/components/thread/ThreadString.tscn")
const _TUNING_PATH := "res://assets/ui/thread/thread_rope_tuning.tres"
const _FRAME := 1.0 / 60.0
const _LIMIT_FRAMES := 60 * 20


static func register(runner: CoreTestRunner) -> void:
	var script: GDScript = load("res://tests/ThreadMomentTests.gd")
	for n in ["same_data_empty_plan", "first_observation_plays_nothing", "diff_promotion", "diff_cap_growth_opens_slot",
			"cap_growth_with_loose_promotes", "diff_arrival", "arrival_skipped_when_high_seq_announced", "new_campaign_invariant",
			"event_unravel_plans_ghost", "event_unravel_after_restart", "event_forgiven_plans_tighten", "forgiven_thread_gone_tag_only",
			"event_cap_three_played", "pending_notice_for_revisit", "model_matches_rows",
			"promotion_plays_and_ends_static", "arrival_plays_and_ends_static", "cap_growth_plays_and_ends_static",
			"unravel_ghost_fades_and_is_gone", "unravel_after_restart_gesture_and_tag", "forgiven_tightens_and_ends_static",
			"tag_stays_until_tap", "tag_tap_emits_dismissed_once", "strip_tap_dismisses_before_action",
			"rope_sleeps_after_moment", "reduced_motion_final_state", "snapshot_during_moment_latest_wins",
			"tuning_keys_drive_time", "shiver_moves_real_rope_points", "hidden_row_gesture_only", "cannot_play_when_not_allowed",
			"pose_carried_across_count_change", "crossfade_alpha_is_monotone",
			"wire_first_snapshot_plays_nothing", "wire_order_plan_before_observe", "wire_promotion_plays_once", "wire_zoom_busy_blocks_then_starts",
			"wire_modal_blocks_then_starts", "wire_modal_open_finishes_moment", "wire_tap_with_tag_dismisses_before_zoom",
			"wire_rail_button_leaves_tag", "wire_tag_returns_on_new_instance", "wire_bank_same_data_no_restart",
			"wire_finish_before_zoom_final_static", "wire_weave_snapshot_not_observed", "wire_reset_forgets", "wire_console_fixtures",
			"wire_reset_clears_notice", "wire_stale_notice_cleared_without_events", "wire_same_campaign_keeps_moments",
			"wire_different_campaign_resets", "campaign_id_follows_new_game_not_continue", "wire_approot_notes_campaign",
			"wire_new_screen_settle_is_deferred", "wire_deferred_settle_of_older_snapshot_dropped",
			"wire_debug_moment_restores_rows_and_tag", "wire_debug_moment_dispatches_nothing", "wire_debug_moment_reduced_restores",
			"tag_gap_values_by_height", "tag_keeps_gap_below_cards", "tag_gap_under_three_effects_1280", "tag_unchanged_when_room_1536",
			"result_arrivals_diff_rules", "announce_is_not_a_new_campaign", "result_block_arrival_plays_once_per_seq",
			"arrival_stagger_caps_at_max", "arrival_reduced_final_at_once", "reenter_realm_select_no_replay",
			"sanctum_skips_arrival_announced_at_realm_select", "result_block_end_state_equals_static", "realm_arrival_waits_under_modal"]:
		runner.register_test("thread_moments/" + n, Callable(script, "_t_" + n))


static func _done(m: Array) -> Dictionary:
	return { "ok": m.is_empty(), "error": "; ".join(m) }


static func _host() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.current_scene.get_node_or_null("UISnapshotRenderer") if tree != null and tree.current_scene != null else null


static func _entry(seq: int, step := "") -> Dictionary:
	var e := { "virtue": "courage", "quality_tier": "clean", "arrived_seq": seq }
	if step != "":
		e["step"] = step
	return e


static func _ev(seq: int, forgiven: bool, t := 5) -> Dictionary:
	return { "thread_id": "x%d" % seq, "arrived_seq": seq, "virtue": "courage", "quality_tier": "clean", "forgiven": forgiven, "t": t }


## held, loose: arrays of arrived_seq. A loose key given as a string "6!" is a coming-undone ball.
static func _snap(held: Array, loose: Array, cap: int, events := []) -> Dictionary:
	var h: Array = []
	for k in held:
		h.append(_entry(int(k)))
	var l: Array = []
	for k in loose:
		var s := str(k)
		l.append(_entry(int(s.trim_suffix("!")), "last_step" if s.ends_with("!") else "loose"))
	return {
		"type": "flow.sanctum",
		"data": { "thread_held": h, "thread_loose": l, "thread_reserve_cap": cap, "thread_reserve": h, "thread_unseen_events": events },
		"actions": { "nav.weaving_rite": { "type": "weave.enter_rite", "label": "Weaving", "slot": "nav.weaving_rite", "disabled": false } },
	}


static func _base() -> Dictionary:
	return _snap([1, 2, 3, 4], [5, "6!"], 4)


static func _mem(snap: Dictionary) -> ThreadMomentMemory:
	var m := ThreadMomentMemory.new()
	m.observe(snap)
	return m


## Returns [viewport, string] showing `first`. The caller frees the viewport.
static func _make(first: Dictionary, size := Vector2i(1280, 720)) -> Array:
	var host := _host()
	if host == null:
		return []
	var vp := SubViewport.new()
	vp.size = size
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	host.add_child(vp)
	var ts: ThreadString = _STRING_SCENE.instantiate()
	vp.add_child(ts)
	ts.set_window(size)
	ts.set_snapshot(first)
	return [vp, ts]


## Shows `final` on a string that showed `before`, and plays the plan. Returns [viewport, string, plan, played].
static func _play(before: Dictionary, final: Dictionary, size := Vector2i(1280, 720)) -> Array:
	var made := _make(before, size)
	if made.is_empty():
		return []
	var ts: ThreadString = made[1]
	var mem := _mem(before)
	var plan := ThreadMomentPlan.plan(mem, final)
	ts.set_snapshot(final)
	var played := ts.play_moments(plan)
	return [made[0], ts, plan, played]


static func _until_idle(ts: ThreadString) -> float:
	for i in _LIMIT_FRAMES:
		if not ts.is_moment_busy():
			return float(i) * _FRAME
		ts.advance(_FRAME)
	return -1.0


static func _until_phase(ts: ThreadString, kind: String) -> bool:
	for i in _LIMIT_FRAMES:
		if not ts.is_moment_busy():
			return false
		if str(ts._mo_phases[ts._mo_i]["k"]) == kind and float(ts._mo_t) > 0.1:
			return true
		ts.advance(_FRAME)
	return false


static func _until_asleep(ts: ThreadString) -> int:
	for i in _LIMIT_FRAMES:
		if ts.is_rope_asleep():
			return i
		ts.advance(_FRAME)
	return -1


static func _max_offset(ts: ThreadString) -> float:
	var rest := ts.layout_positions()
	var now := ts.rope_points()
	var worst := 0.0
	for i in rest.size():
		worst = maxf(worst, (now[i] - rest[i]).length())
	return worst


## The string equals a fresh string that shows `final`: same rest points, rows clean (no crossfade, full alpha, full scale), ghost hidden.
static func _static_problems(ts: ThreadString, final: Dictionary, m: Array, label: String) -> void:
	_until_asleep(ts)
	var ref_made := _make(final)
	var ref: ThreadString = ref_made[1]
	var a := ts.layout_positions()
	var b := ref.layout_positions()
	if a.size() != b.size():
		m.append("%s: %d points, a fresh string has %d" % [label, a.size(), b.size()])
	else:
		for i in a.size():
			if a[i].distance_to(b[i]) > 0.01:
				m.append("%s: rest point %d is %s, a fresh string has %s" % [label, i, str(a[i]), str(b[i])])
				break
		var shown := ts.rope_points()
		for i in a.size():
			if shown[i].distance_to(a[i]) > 0.05:
				m.append("%s: shown point %d is %s, rest is %s" % [label, i, str(shown[i]), str(a[i])])
				break
	var rows := ts.rows()
	for i in rows.size():
		var row := rows[i]
		if row.crossfade_active() or row.crossfade_from_alpha() != 0.0:
			m.append("%s: row %d still cross-fades" % [label, i])
		if not is_equal_approx(row.appear_alpha(), 1.0) or not row.scale.is_equal_approx(Vector2.ONE):
			m.append("%s: row %d is not at full alpha and scale" % [label, i])
		if ref.rows().size() == rows.size() and row.position.distance_to(ref.rows()[i].position) > 0.05:
			m.append("%s: row %d position %s, a fresh string has %s" % [label, i, str(row.position), str(ref.rows()[i].position)])
	if ts._ghost.visible:
		m.append("%s: the ghost is still visible" % label)
	if ts.is_moment_busy():
		m.append("%s: still busy" % label)
	(ref_made[0] as Node).queue_free()


# ---------------------------------------------------------------- memory and plan

static func _t_same_data_empty_plan() -> Dictionary:
	var m: Array = []
	var plan := ThreadMomentPlan.plan(_mem(_base()), _base())
	if not ThreadMomentPlan.is_empty(plan):
		m.append("the same data must give an empty plan")
	if plan["cap_grew"] or plan["slots_opened"] != 0:
		m.append("the cap did not grow")
	return _done(m)


static func _t_first_observation_plays_nothing() -> Dictionary:
	var m: Array = []
	var fresh := ThreadMomentMemory.new()
	var plan := ThreadMomentPlan.plan(fresh, _base())
	if not ThreadMomentPlan.is_empty(plan):
		m.append("a first snapshot must plan nothing")
	fresh.observe(_base())
	if fresh.arrival_high_seq != 6:
		m.append("the high-water mark must be the largest key, got %d" % fresh.arrival_high_seq)
	if not ThreadMomentPlan.is_empty(ThreadMomentPlan.plan(fresh, _base())):
		m.append("the second look at the same data must plan nothing")
	return _done(m)


static func _t_diff_promotion() -> Dictionary:
	var m: Array = []
	var plan := ThreadMomentPlan.plan(_mem(_base()), _snap([2, 3, 4, 5], ["6!"], 4))
	if plan["promoted"] != [5]:
		m.append("promoted must be [5], got %s" % str(plan["promoted"]))
	if plan["removed"] != [1]:
		m.append("removed (woven) must be [1], got %s" % str(plan["removed"]))
	if plan["slots_opened"] != 0 or plan["cap_grew"] or not (plan["arrived"] as Array).is_empty():
		m.append("only a woven bead and a promotion changed")
	return _done(m)


static func _t_diff_cap_growth_opens_slot() -> Dictionary:
	var m: Array = []
	var plan := ThreadMomentPlan.plan(_mem(_snap([1, 2], [], 4)), _snap([1, 2], [], 5))
	if not plan["cap_grew"] or plan["slots_opened"] != 1:
		m.append("one new bubble must open, got grew=%s slots=%d" % [str(plan["cap_grew"]), plan["slots_opened"]])
	return _done(m)


static func _t_cap_growth_with_loose_promotes() -> Dictionary:
	var m: Array = []
	var plan := ThreadMomentPlan.plan(_mem(_base()), _snap([1, 2, 3, 4, 5], ["6!"], 5))
	if plan["promoted"] != [5] or plan["slots_opened"] != 0 or not plan["cap_grew"]:
		m.append("the cap grew by one and the oldest loose Thread filled it: promoted %s slots %d" % [str(plan["promoted"]), plan["slots_opened"]])
	return _done(m)


static func _t_diff_arrival() -> Dictionary:
	var m: Array = []
	var plan := ThreadMomentPlan.plan(_mem(_base()), _snap([1, 2, 3, 4], [5, "6!", 7], 4))
	if plan["arrived"] != [7]:
		m.append("arrived must be [7], got %s" % str(plan["arrived"]))
	if not (plan["promoted"] as Array).is_empty():
		m.append("nothing was promoted")
	return _done(m)


static func _t_arrival_skipped_when_high_seq_announced() -> Dictionary:
	var m: Array = []
	var mem := _mem(_snap([1, 2, 3, 4], [5, 8], 4))
	var plan := ThreadMomentPlan.plan(mem, _snap([1, 2, 3, 4], [5, 7, 8], 4))
	if not (plan["arrived"] as Array).is_empty():
		m.append("key 7 is below the announced high key 8: it is not an arrival, got %s" % str(plan["arrived"]))
	return _done(m)


static func _t_new_campaign_invariant() -> Dictionary:
	var m: Array = []
	var mem := _mem(_snap([5, 6, 7], [], 3))
	var fresh := _snap([1], [], 3)
	var plan := ThreadMomentPlan.plan(mem, fresh)
	if not plan["new_campaign"] or not ThreadMomentPlan.is_empty(plan):
		m.append("a missing key at or below the high key means a new campaign and no moment")
	mem.observe(fresh)
	if mem.arrival_high_seq != 1 or mem.held_keys != [1]:
		m.append("the baseline must reset to the new campaign: high %d held %s" % [mem.arrival_high_seq, str(mem.held_keys)])
	var next := ThreadMomentPlan.plan(mem, _snap([1, 2], [], 3))
	if next["arrived"] != [2]:
		m.append("an arrival in the new campaign must plan, got %s" % str(next["arrived"]))
	return _done(m)


static func _t_event_unravel_plans_ghost() -> Dictionary:
	var m: Array = []
	var plan := ThreadMomentPlan.plan(_mem(_base()), _snap([1, 2, 3, 4], [5], 4, [_ev(6, false, 9)]))
	var events: Array = plan["events"]
	if events.size() != 1 or events[0]["kind"] != "unravel" or not events[0]["animated"] or not events[0]["ghost"]:
		m.append("one animated unravel with a ghost expected, got %s" % str(events))
	if str(plan["notice"].get("key", "")) != "unravel:6:9":
		m.append("notice key, got %s" % str(plan["notice"]))
	return _done(m)


static func _t_event_unravel_after_restart() -> Dictionary:
	var m: Array = []
	var snap := _snap([1, 2, 3, 4], [5], 4, [_ev(6, false, 9)])
	var mem := ThreadMomentMemory.new()
	var plan := ThreadMomentPlan.plan(mem, snap)
	var events: Array = plan["events"]
	if events.size() != 1 or events[0]["kind"] != "unravel" or not events[0]["animated"]:
		m.append("an unravel event must plan with an empty baseline, got %s" % str(events))
	elif events[0]["ghost"]:
		m.append("with an empty baseline no ball was shown, so no ghost")
	if not (plan["promoted"] as Array).is_empty() or not (plan["arrived"] as Array).is_empty():
		m.append("an empty baseline plans no difference moments")
	mem.observe(snap)
	if not (ThreadMomentPlan.plan(mem, snap)["events"] as Array).is_empty():
		m.append("an event that was shown must not play again in this session")
	return _done(m)


static func _t_event_forgiven_plans_tighten() -> Dictionary:
	var m: Array = []
	var plan := ThreadMomentPlan.plan(_mem(_base()), _snap([1, 2, 3, 4], [5, 6], 4, [_ev(6, true, 3)]))
	var events: Array = plan["events"]
	if events.size() != 1 or events[0]["kind"] != "forgiven" or not events[0]["tighten"]:
		m.append("a forgiven event with a loose Thread plans a tighten, got %s" % str(events))
	return _done(m)


static func _t_forgiven_thread_gone_tag_only() -> Dictionary:
	var m: Array = []
	var gone := ThreadMomentPlan.plan(_mem(_base()), _snap([1, 2, 3, 4], [5], 4, [_ev(6, true, 3)]))
	var held := ThreadMomentPlan.plan(_mem(_base()), _snap([2, 3, 4, 5], [6], 4, [_ev(5, true, 3)]))
	for plan in [gone, held]:
		var events: Array = plan["events"]
		if events.size() != 1 or events[0]["tighten"]:
			m.append("a forgiven Thread that is gone or held shows the tag only, got %s" % str(events))
		if str(plan["notice"].get("kind", "")) != "forgiven":
			m.append("the tag must still plan")
	return _done(m)


static func _t_event_cap_three_played() -> Dictionary:
	var m: Array = []
	var events: Array = []
	for i in 5:
		events.append(_ev(20 + i, false, i))
	var mem := _mem(_snap([1, 2, 3, 4], [], 4))
	var plan := ThreadMomentPlan.plan(mem, _snap([1, 2, 3, 4], [], 4, events))
	var flags: Array = []
	for e in plan["events"]:
		flags.append(e["animated"])
	if flags != [true, true, true, false, false]:
		m.append("three animated, the rest silent, oldest first: %s" % str(flags))
	mem.observe(_snap([1, 2, 3, 4], [], 4, events))
	if not (ThreadMomentPlan.plan(mem, _snap([1, 2, 3, 4], [], 4, events))["events"] as Array).is_empty():
		m.append("silent events are marked played")
	return _done(m)


static func _t_pending_notice_for_revisit() -> Dictionary:
	var m: Array = []
	var snap := _snap([1, 2, 3, 4], [5], 4, [_ev(6, false, 9), _ev(5, true, 11)])
	var n := ThreadMomentPlan.pending_notice(snap)
	if str(n.get("key", "")) != "forgiven:5:11":
		m.append("the newest unseen event gives the tag, got %s" % str(n))
	if not ThreadMomentPlan.pending_notice(_base()).is_empty():
		m.append("no unseen event, no tag")
	return _done(m)


static func _t_model_matches_rows() -> Dictionary:
	var m: Array = []
	var cases := [_base(), _snap([1, 2], [], 5), _snap([1, 2, 3, 4], [5, 6, 7, 8, 9, 10, 11, 12], 4)]
	for snap in cases:
		var made := _make(snap)
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var ts: ThreadString = made[1]
		var model := ts._model_rows(ThreadMomentMemory.held_keys_of(snap), ThreadMomentMemory.loose_keys_of(snap),
			ThreadMomentMemory.loose_steps_of(snap), int(snap["data"]["thread_reserve_cap"]), [])
		if model["keys"] != ts._keys or model["states"] != ts._states() or int(model["hidden"]) != ts.hidden_loose_count():
			m.append("the row model differs from the rows set_snapshot builds")
		(made[0] as Node).queue_free()
	return _done(m)


# ---------------------------------------------------------------- the timeline

static func _t_promotion_plays_and_ends_static() -> Dictionary:
	var m: Array = []
	var final := _snap([2, 3, 4, 5], ["6!"], 4)
	var r := _play(_base(), final)
	if r.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = r[1]
	if not r[3] or not ts.is_moment_busy():
		m.append("the moment must start")
	var row := ts.row_for(5)
	if row == null or not row.crossfade_active():
		m.append("the promoted ball must start as the loose picture")
	var first_y := ts.rows()[0].position.y
	if not _until_phase(ts, "glide"):
		m.append("no glide phase")
	elif absf(ts.rows()[0].position.y - first_y) < 1.0:
		m.append("the rows must be moving up in the glide")
	if _until_idle(ts) < 0.0:
		m.append("the moment never ended")
	_static_problems(ts, final, m, "promotion")
	(r[0] as Node).queue_free()
	return _done(m)


static func _t_arrival_plays_and_ends_static() -> Dictionary:
	var m: Array = []
	var final := _snap([1, 2, 3, 4], [5, "6!", 7], 4)
	var r := _play(_base(), final)
	if r.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = r[1]
	var row := ts.row_for(7)
	if row == null or row.appear_alpha() != 0.0:
		m.append("the new ball must be hidden until its turn")
	if not _until_phase(ts, "arrive"):
		m.append("no arrive phase")
	elif row.appear_alpha() < 0.0 or row.appear_alpha() > 1.0:
		m.append("alpha out of range")
	_until_idle(ts)
	_static_problems(ts, final, m, "arrival")
	(r[0] as Node).queue_free()
	return _done(m)


static func _t_cap_growth_plays_and_ends_static() -> Dictionary:
	var m: Array = []
	var before := _snap([1, 2], [], 4)
	var final := _snap([1, 2], [], 5)
	var r := _play(before, final)
	if r.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = r[1]
	var fresh := ts.rows()[ts.rows().size() - 1]
	if fresh.appear_alpha() != 0.0:
		m.append("the new bubble must start closed")
	_until_idle(ts)
	_static_problems(ts, final, m, "cap growth")
	(r[0] as Node).queue_free()
	return _done(m)


static func _t_unravel_ghost_fades_and_is_gone() -> Dictionary:
	var m: Array = []
	var final := _snap([1, 2, 3, 4], [5], 4, [_ev(6, false, 9)])
	var r := _play(_base(), final)
	if r.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = r[1]
	if not ts._ghost.visible:
		m.append("the coming-undone ball is drawn from the start")
	if not _until_phase(ts, "fade"):
		m.append("no fade phase")
	elif ts._ghost.appear_alpha() >= 1.0 or ts._ghost.appear_alpha() <= 0.0:
		m.append("the ghost must be part way: %f" % ts._ghost.appear_alpha())
	_until_idle(ts)
	_static_problems(ts, final, m, "unravel")
	if not ts.notice_shown() or ts.notice_key() != "unravel:6:9":
		m.append("the tag shows after the moment")
	(r[0] as Node).queue_free()
	return _done(m)


static func _t_unravel_after_restart_gesture_and_tag() -> Dictionary:
	var m: Array = []
	var final := _snap([1, 2, 3, 4], [5], 4, [_ev(6, false, 9)])
	var made := _make(final)
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	var plan := ThreadMomentPlan.plan(ThreadMomentMemory.new(), final)
	ts.play_moments(plan)
	if ts._ghost.visible:
		m.append("no ghost: the ball was never shown")
	var worst := 0.0
	for i in 120:
		ts.advance(_FRAME)
		worst = maxf(worst, _max_offset(ts))
	if worst < 0.5:
		m.append("the rope must shiver once: %f" % worst)
	_until_idle(ts)
	if not ts.notice_shown():
		m.append("the tag must show")
	_static_problems(ts, final, m, "restart unravel")
	(made[0] as Node).queue_free()
	return _done(m)


static func _t_forgiven_tightens_and_ends_static() -> Dictionary:
	var m: Array = []
	var final := _snap([1, 2, 3, 4], [5, 6], 4, [_ev(6, true, 3)])
	var r := _play(_base(), final)
	if r.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = r[1]
	if not _until_phase(ts, "tighten"):
		m.append("no tighten phase")
	elif not ts.row_for(6).crossfade_active():
		m.append("the sagging ball must cross-fade to the loose ball")
	_until_idle(ts)
	_static_problems(ts, final, m, "forgiven")
	if ts.notice_key() != "forgiven:6:3":
		m.append("the forgiven tag, got %s" % ts.notice_key())
	(r[0] as Node).queue_free()
	return _done(m)


static func _t_tag_stays_until_tap() -> Dictionary:
	var m: Array = []
	var final := _snap([1, 2, 3, 4], [5], 4, [_ev(6, false, 9)])
	var r := _play(_base(), final)
	if r.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = r[1]
	_until_idle(ts)
	for i in 3600:
		ts.advance(_FRAME)
	if not ts.notice_shown() or ts._tag.modulate.a < 1.0:
		m.append("the tag must stay after 60 s")
	if ts._tag.mouse_filter != Control.MOUSE_FILTER_STOP or ts._tag.size.y < 48.0:
		m.append("the tag takes the pointer and is at least 48 tall: %f" % ts._tag.size.y)
	(r[0] as Node).queue_free()
	return _done(m)


static func _tag_press(ts: ThreadString) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ts._on_tag_input(ev)


static func _t_tag_tap_emits_dismissed_once() -> Dictionary:
	var m: Array = []
	var final := _snap([1, 2, 3, 4], [5], 4, [_ev(6, false, 9)])
	var r := _play(_base(), final)
	if r.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = r[1]
	_until_idle(ts)
	var kinds: Array = []
	ts.notice_dismissed.connect(func(kind: String) -> void: kinds.append(kind))
	_tag_press(ts)
	_tag_press(ts)
	if kinds != ["unravel"]:
		m.append("one dismissal with the kind, got %s" % str(kinds))
	if ts.notice_shown() or ts._tag.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		m.append("the tag leaves and stops taking the pointer")
	(r[0] as Node).queue_free()
	return _done(m)


static func _t_strip_tap_dismisses_before_action() -> Dictionary:
	var m: Array = []
	var final := _snap([1, 2, 3, 4], [5], 4, [_ev(6, false, 9)])
	var r := _play(_base(), final)
	if r.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = r[1]
	_until_idle(ts)
	var order: Array = []
	ts.notice_dismissed.connect(func(_kind: String) -> void: order.append("seen"))
	ts.action_requested.connect(func(_a: Dictionary) -> void: order.append("route"))
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = Vector2(float(ts.lane_width()) * 0.5, 20.0)
	ts._gui_input(ev)
	if order != ["seen", "route"]:
		m.append("the seen signal comes first, then the route: %s" % str(order))
	(r[0] as Node).queue_free()
	return _done(m)


static func _t_rope_sleeps_after_moment() -> Dictionary:
	var m: Array = []
	var r := _play(_base(), _snap([2, 3, 4, 5], ["6!"], 4))
	if r.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = r[1]
	var moment := _until_idle(ts)
	var frames := _until_asleep(ts)
	if moment < 0.0 or frames < 0 or float(frames) * _FRAME > 4.0:
		m.append("the rope must sleep within 4 s after the moment: %d frames" % frames)
	if ts.is_processing():
		m.append("a sleeping rope costs nothing")
	(r[0] as Node).queue_free()
	return _done(m)


static func _t_reduced_motion_final_state() -> Dictionary:
	var m: Array = []
	var final := _snap([1, 2, 3, 4], [5], 4, [_ev(6, false, 9)])
	var made := _make(_base())
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	var tree := ts.get_tree()
	StopMarkMotion.reduced = true
	var tweens_before := tree.get_processed_tweens().size()
	var plan := ThreadMomentPlan.plan(_mem(_base()), final)
	ts.set_snapshot(final)
	var played := ts.play_moments(plan)
	if not played or ts.is_moment_busy():
		m.append("reduced motion shows the final state at once")
	if not ts.notice_shown():
		m.append("the tag shows at once")
	if tree.get_processed_tweens().size() != tweens_before:
		m.append("no tween may be alive")
	for i in 30:
		ts.advance(_FRAME)
	_static_problems(ts, final, m, "reduced")
	if _max_offset(ts) > 0.05:
		m.append("the 120 ms nudge ended and the rope is at rest")
	StopMarkMotion.reduced = false
	(made[0] as Node).queue_free()
	return _done(m)


static func _t_snapshot_during_moment_latest_wins() -> Dictionary:
	var m: Array = []
	var final := _snap([2, 3, 4, 5], ["6!"], 4)
	var r := _play(_base(), final)
	if r.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = r[1]
	var keys_before: Array = ts._keys.duplicate()
	ts.advance(0.5)
	ts.set_snapshot(final)
	if not ts.take_deferred_snapshot().is_empty() or ts._keys != keys_before:
		m.append("a snapshot equal to the final state is ignored")
	var other := _snap([2, 3, 4, 5], [], 4)
	var latest := _snap([2, 3, 4, 5], [6, 7], 4)
	ts.set_snapshot(other)
	ts.set_snapshot(latest)
	if ts._keys != keys_before or not ts.is_moment_busy():
		m.append("a different snapshot waits: the rows and the moment stay")
	_until_idle(ts)
	var taken := ts.take_deferred_snapshot()
	if taken != latest:
		m.append("the latest snapshot waits for the shell")
	if not ts.take_deferred_snapshot().is_empty():
		m.append("taking it clears it")
	(r[0] as Node).queue_free()
	return _done(m)


static func _zero_tuning() -> ThreadRopeTuning:
	var t: ThreadRopeTuning = (load(_TUNING_PATH) as ThreadRopeTuning).duplicate()
	for k in ["moment_start_delay_seconds", "moment_gap_seconds", "moment_glide_seconds", "moment_promote_crossfade_seconds",
			"moment_slot_open_seconds", "moment_arrival_seconds", "moment_arrival_stagger_seconds", "moment_unravel_fade_seconds",
			"moment_forgive_tighten_seconds", "moment_forgive_shiver_delay_seconds", "moment_tag_fade_seconds"]:
		t.set(k, 0.0)
	return t


static func _t_tuning_keys_drive_time() -> Dictionary:
	var m: Array = []
	var final := _snap([2, 3, 4, 5], ["6!", 7], 4, [_ev(6, false, 9)])
	var slow := _play(_base(), final)
	if slow.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var normal := _until_idle(slow[1])
	if normal < 1.5:
		m.append("with the real tuning a full moment takes seconds: %f" % normal)
	(slow[0] as Node).queue_free()
	var made := _make(_base())
	var ts: ThreadString = made[1]
	ts._tuning = _zero_tuning()
	var plan := ThreadMomentPlan.plan(_mem(_base()), final)
	ts.set_snapshot(final)
	ts.play_moments(plan)
	ts.advance(0.0)
	if ts.is_moment_busy():
		m.append("with every moment time at 0 the moment is over in one step")
	_static_problems(ts, final, m, "zero tuning")
	(made[0] as Node).queue_free()
	return _done(m)


static func _t_shiver_moves_real_rope_points() -> Dictionary:
	var m: Array = []
	var r := _play(_base(), _snap([1, 2, 3, 4], [5, "6!", 7], 4))
	if r.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = r[1]
	var worst := 0.0
	for i in 240:
		ts.advance(_FRAME)
		worst = maxf(worst, _max_offset(ts))
	if worst < 0.5:
		m.append("an arrival shivers the real rope: %f" % worst)
	(r[0] as Node).queue_free()
	StopMarkMotion.reduced = true
	var q := _play(_base(), _snap([1, 2, 3, 4], [5, "6!", 7], 4))
	var rs: ThreadString = q[1]
	var kick := 0.0
	for i in 8:
		rs.advance(_FRAME)
		kick = maxf(kick, _max_offset(rs))
	for i in 30:
		rs.advance(_FRAME)
	var after := _max_offset(rs)
	StopMarkMotion.reduced = false
	if kick <= 0.0:
		m.append("reduced motion nudges first")
	if after > 0.05:
		m.append("reduced motion leaves the rope at rest: %f" % after)
	(q[0] as Node).queue_free()
	return _done(m)


static func _t_hidden_row_gesture_only() -> Dictionary:
	var m: Array = []
	var before := _snap([1, 2, 3, 4], [5, 6, 7, 8], 4)
	var final := _snap([1, 2, 3, 4], [5, 6, 7, 8, 9], 4)
	var made := _make(before)
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	ts.set_available_height(ts.string_height(4, 0, true) + 20.0)
	var hidden_before := ts.hidden_loose_count()
	var plan := ThreadMomentPlan.plan(_mem(before), final)
	ts.set_snapshot(final)
	if ts.row_for(9) != null or ts.hidden_loose_count() != hidden_before + 1:
		m.append("the new ball is behind the +N chip and the chip counts it at once")
	if not ts.play_moments(plan):
		m.append("a gesture plays")
	var worst := 0.0
	for i in 240:
		ts.advance(_FRAME)
		worst = maxf(worst, _max_offset(ts))
	if worst < 0.5:
		m.append("the rope gesture plays: %f" % worst)
	_until_idle(ts)
	var rows := ts.rows()
	for row in rows:
		if row.appear_alpha() != 1.0:
			m.append("no row is left part way")
			break
	(made[0] as Node).queue_free()
	return _done(m)


static func _t_cannot_play_when_not_allowed() -> Dictionary:
	var m: Array = []
	var final := _snap([2, 3, 4, 5], ["6!"], 4)
	var made := _make(_base())
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	var plan := ThreadMomentPlan.plan(_mem(_base()), final)
	ts.set_snapshot(final)
	ts.interactive = false
	if ts.can_play_moments() or ts.play_moments(plan):
		m.append("a zoom owns the string: no moment")
	ts.interactive = true
	ts.show_all_loose(true)
	if ts.can_play_moments() or ts.play_moments(plan):
		m.append("the zoom shows all loose balls: no moment")
	ts.show_all_loose(false)
	if not ts.can_play_moments():
		m.append("allowed again")
	if ts.play_moments(ThreadMomentPlan.plan(_mem(final), final)):
		m.append("an empty plan plays nothing")
	(made[0] as Node).queue_free()
	return _done(m)


static func _t_pose_carried_across_count_change() -> Dictionary:
	var m: Array = []
	var made := _make(_base())
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	ts.sway(-1.0)
	for i in 8:
		ts.advance(_FRAME)
	var before := _max_offset(ts)
	var final := _snap([1, 2, 3, 4], [5, "6!", 7], 4)
	var plan := ThreadMomentPlan.plan(_mem(_base()), final)
	ts.set_snapshot(final)
	ts.play_moments(plan)
	var after := _max_offset(ts)
	if before < 0.5 or after < 0.2:
		m.append("the swing goes on across a change of node count: before %f after %f" % [before, after])
	(made[0] as Node).queue_free()
	return _done(m)


static func _t_crossfade_alpha_is_monotone() -> Dictionary:
	var m: Array = []
	var r := _play(_base(), _snap([2, 3, 4, 5], ["6!"], 4))
	if r.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = r[1]
	var row := ts.row_for(5)
	var last := 1.0
	var steps := 0
	for i in 400:
		if not ts.is_moment_busy():
			break
		var a := row.crossfade_from_alpha() if row.crossfade_active() else 0.0
		if row.crossfade_active():
			if a > last + 0.0001:
				m.append("the old picture must only fade out")
				break
			if last - a > 0.05:
				m.append("one frame changes the alpha by more than 0.05: %f" % (last - a))
				break
			last = a
			steps += 1
		ts.advance(_FRAME)
	if steps < 10:
		m.append("the crossfade lasted %d frames" % steps)
	(r[0] as Node).queue_free()
	return _done(m)


# ---- Shell wiring (S8 stage B1). A real SanctumShell in a SubViewport; the string is stepped by hand. ----
# The new-screen path starts its moments in a deferred call, which this runner cannot await: _settle_now() makes that call.

const _ZT := preload("res://tests/ThreadZoomTests.gd")
const _TSU := preload("res://tests/ThreadStringUITests.gd")


static func _wsnap(held: Array, loose: Array, cap: int, events := []) -> Dictionary:
	var s := _snap(held, loose, cap, events)
	s["meta"] = { "t": 1 }
	(s["data"] as Dictionary)["echo_detail_roster"] = []
	return s


## env: the ThreadZoomTests fixture, the first Sanctum snapshot shown and settled. sent: every action the shell emitted.
static func _wire(first: Dictionary, auto := false) -> Dictionary:
	var env := _ZT._make(auto, Vector2i(1280, 720), first)
	if env.is_empty():
		return {}
	_settle_now(env, first)
	return env


static func _settle_now(env: Dictionary, snap: Dictionary) -> void:
	var shell: SanctumShell = env["shell"]
	shell._settle_moments(snap, ThreadMomentPlan.plan(shell._moments, snap))


static func _wstring(env: Dictionary) -> ThreadString:
	return (env["shell"] as SanctumShell).sanctum_string()


static func _wrun(ts: ThreadString) -> void:
	_until_idle(ts)


static func _t_wire_first_snapshot_plays_nothing() -> Dictionary:
	var m: Array = []
	var env := _wire(_wsnap([1, 2, 3, 4], [5, "6!"], 4))
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	var ts := _wstring(env)
	if ts.is_moment_busy() or ts.notice_key() != "":
		m.append("the first snapshot after boot must play and tag nothing")
	if not shell._moments.has_baseline:
		m.append("the first displayed Sanctum snapshot must set the baseline")
	_ZT._free(env)
	return _done(m)


static func _t_wire_order_plan_before_observe() -> Dictionary:
	var m: Array = []
	var env := _wire(_wsnap([1, 2, 3, 4], [5, "6!"], 4))
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	var after := _wsnap([2, 3, 4, 5], ["6!"], 4)
	shell.set_snapshot(after)
	var ts := _wstring(env)
	if not ts.is_moment_busy():
		m.append("the plan was made after observe (empty) or the string did not play: nothing is moving")
	if ts.moment_final_signature() != ThreadMomentPlan.signature(after):
		m.append("the string must already show the final snapshot when it plays")
	if shell._moments.held_keys != [2, 3, 4, 5]:
		m.append("observe must run after the play: held keys %s" % str(shell._moments.held_keys))
	_ZT._free(env)
	return _done(m)


static func _t_wire_promotion_plays_once() -> Dictionary:
	var m: Array = []
	var env := _wire(_wsnap([1, 2, 3, 4], [5, "6!"], 4))
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	var after := _wsnap([2, 3, 4, 5], ["6!"], 4)
	shell.set_snapshot(after)
	var ts := _wstring(env)
	if not ts.is_moment_busy():
		m.append("a promotion must play on a displayed snapshot")
	_wrun(ts)
	shell.set_snapshot(after)
	if ts.is_moment_busy():
		m.append("the same snapshot again must play nothing")
	_ZT._free(env)
	return _done(m)


static func _t_wire_zoom_busy_blocks_then_starts() -> Dictionary:
	var m: Array = []
	var env := _wire(_wsnap([1, 2, 3, 4], [5, "6!"], 4))
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	var zoom: ThreadZoom = env["zoom"]
	_ZT._tap(env)
	if not zoom.is_busy():
		m.append("the tap must start the zoom")
	var ts := _wstring(env)
	ts.interactive = true  # the shell guard must hold even when the string itself would allow it
	shell.set_snapshot(_wsnap([2, 3, 4, 5], ["6!"], 4))
	if ts.is_moment_busy():
		m.append("no moment may start while the zoom is busy")
	if shell._moment_plan.is_empty():
		m.append("the plan must wait for the zoom end")
	zoom.finish_now()
	if not ts.is_moment_busy():
		m.append("the moment must start when the zoom ends")
	_ZT._free(env)
	return _done(m)


static func _t_wire_modal_blocks_then_starts() -> Dictionary:
	var m: Array = []
	var env := _wire(_wsnap([1, 2, 3, 4], [5, "6!"], 4))
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	var open := [true]
	shell.set_blocking_modal_active_check(func() -> bool: return open[0])
	shell.set_snapshot(_wsnap([2, 3, 4, 5], ["6!"], 4))
	var ts := _wstring(env)
	if ts.is_moment_busy():
		m.append("no moment may start under a blocking modal")
	open[0] = false
	shell.on_modal_dismissed(&"x")
	if not ts.is_moment_busy():
		m.append("the moment must start when the modal closes")
	_ZT._free(env)
	return _done(m)


static func _t_wire_modal_open_finishes_moment() -> Dictionary:
	var m: Array = []
	var env := _wire(_wsnap([1, 2, 3, 4], [5, "6!"], 4))
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	shell.set_snapshot(_wsnap([2, 3, 4, 5], ["6!"], 4))
	var ts := _wstring(env)
	ts.advance(0.5)
	shell._on_overlay_modal_requested(&"x", {})
	if ts.is_moment_busy():
		m.append("a modal request must finish the moment")
	_ZT._free(env)
	return _done(m)


static func _t_wire_tap_with_tag_dismisses_before_zoom() -> Dictionary:
	var m: Array = []
	var with_event := _wsnap([1, 2, 3, 4], [5], 4, [_ev(6, false, 9)])
	var env := _wire(with_event)
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	var ts := _wstring(env)
	_wrun(ts)
	if ts.notice_key() == "":
		m.append("the event must leave a tag")
	(env["sent"] as Array).clear()
	shell.action_requested.connect(func(a: Dictionary) -> void:
		if str(a.get("type", "")) == "sanctum.thread.events_seen":
			shell.set_snapshot(_wsnap([1, 2, 3, 4], [5], 4, [])))
	_ZT._tap(env)
	_ZT._step(env, 0.5)
	var types := _ZT._sent_types(env)
	if types != ["sanctum.thread.events_seen", "weave.enter_rite"]:
		m.append("seen first, then the route, once each: %s" % str(types))
	if ts.notice_key() != "" and is_instance_valid(ts):
		m.append("the tag must be gone after the tap")
	_ZT._free(env)
	return _done(m)


static func _t_wire_rail_button_leaves_tag() -> Dictionary:
	var m: Array = []
	var env := _wire(_wsnap([1, 2, 3, 4], [5], 4, [_ev(6, false, 9)]))
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts := _wstring(env)
	_wrun(ts)
	(env["sent"] as Array).clear()
	((env["shell"] as Node).get_node("%WeavingButton") as Button).pressed.emit()
	if _ZT._sent_types(env) != ["weave.enter_rite"]:
		m.append("the rail button must send only the route: %s" % str(_ZT._sent_types(env)))
	if ts.notice_key() == "":
		m.append("the rail button must leave the tag")
	_ZT._free(env)
	return _done(m)


static func _t_wire_tag_returns_on_new_instance() -> Dictionary:
	var m: Array = []
	var with_event := _wsnap([1, 2, 3, 4], [5], 4, [_ev(6, false, 9)])
	var env := _wire(with_event)
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	_wrun(_wstring(env))
	shell.set_snapshot(_ZT._weave_snap())
	shell.set_snapshot(with_event)
	_settle_now(env, with_event)
	var ts := _wstring(env)
	if ts.is_moment_busy():
		m.append("a played event must not animate again on a new Sanctum screen")
	if ts.notice_key() == "":
		m.append("the tag must return on a new visit until it is dismissed")
	_ZT._free(env)
	return _done(m)


static func _t_wire_bank_same_data_no_restart() -> Dictionary:
	var m: Array = []
	var env := _wire(_wsnap([1, 2, 3, 4], [5, "6!"], 4))
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	var after := _wsnap([2, 3, 4, 5], ["6!"], 4)
	shell.set_snapshot(after)
	var ts := _wstring(env)
	ts.advance(0.6)
	var phase := ts._mo_i
	var t := ts._mo_t
	shell.set_snapshot(after.duplicate(true))
	if not ts.is_moment_busy() or ts._mo_i != phase or not is_equal_approx(ts._mo_t, t):
		m.append("the same data must neither restart nor stop the moment")
	var other := _wsnap([2, 3, 4, 5], ["6!"], 5)
	shell.set_snapshot(other)
	if shell._moments.held_keys != [2, 3, 4, 5] or shell._moments.cap != 4:
		m.append("a snapshot the string only holds must not be observed")
	_wrun(ts)
	shell._drain_deferred_snapshot()  # moments_finished asks for it in a deferred call, which this runner cannot await
	if shell._moments.cap != 5:
		m.append("the held snapshot must be observed when it is shown")
	_ZT._free(env)
	return _done(m)


static func _t_wire_finish_before_zoom_final_static() -> Dictionary:
	var m: Array = []
	var after := _wsnap([2, 3, 4, 5], ["6!"], 4)
	var ref := _wire(_wsnap([1, 2, 3, 4], [5, "6!"], 4))
	var cut := _wire(_wsnap([1, 2, 3, 4], [5, "6!"], 4))
	if ref.is_empty() or cut.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	(ref["shell"] as SanctumShell).set_snapshot(after)
	_wrun(_wstring(ref))
	(cut["shell"] as SanctumShell).set_snapshot(after)
	var ts := _wstring(cut)
	ts.advance(0.4)
	if not ts.is_moment_busy():
		m.append("the moment must still run before the request")
	(cut["shell"] as SanctumShell)._on_thread_zoom_requested({ "type": "weave.enter_rite" })
	if ts.is_moment_busy():
		m.append("the zoom must not start with a moment running")
	var a := ts.rows()
	var rest_a: Array = ts._rest
	var rest_b: Array = _wstring(ref)._rest
	if a.size() + 2 != rest_a.size() or rest_a.size() != rest_b.size():
		m.append("rest point count differs")
	else:
		for i in rest_a.size():
			if (rest_a[i] as Vector2).distance_to(rest_b[i]) > 0.5:
				m.append("rest point %d is not at the final layout" % i)
				break
	for row in a:
		if row.crossfade_active() or row.modulate.a < 0.999 or row.scale.distance_to(Vector2.ONE) > 0.001:
			m.append("a row keeps a half state (crossfade, alpha or scale)")
			break
	_ZT._free(ref)
	_ZT._free(cut)
	return _done(m)


static func _t_wire_weave_snapshot_not_observed() -> Dictionary:
	var m: Array = []
	var env := _wire(_wsnap([1, 2, 3, 4], [5, "6!"], 4))
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	shell.set_snapshot(_ZT._weave_snap())
	if shell._moments.held_keys != [1, 2, 3, 4] or shell._moments.cap != 4:
		m.append("a Weave snapshot must not change the memory")
	_ZT._free(env)
	return _done(m)


static func _t_wire_reset_forgets() -> Dictionary:
	var m: Array = []
	var env := _wire(_wsnap([1, 2, 3, 4], [5, "6!"], 4))
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	shell.reset_moments()
	if shell._moments.has_baseline or not shell._moment_plan.is_empty():
		m.append("reset must clear the memory and the waiting plan")
	_ZT._free(env)
	return _done(m)


static func _t_wire_console_fixtures() -> Dictionary:
	var m: Array = []
	var app: GDScript = load("res://ui/AppRoot.gd")
	var want := { "promotion": "promoted", "cap": "cap_grew", "arrival": "arrived", "unravel": "events", "forgiveness": "events" }
	for kind in want:
		var f: Dictionary = app.thread_moment_fixture(kind)
		if f.is_empty():
			m.append("%s has no fixture" % kind)
			continue
		var plan := ThreadMomentPlan.plan(_mem(f["before"]), f["after"])
		if ThreadMomentPlan.is_empty(plan) or not plan[want[kind]]:
			m.append("%s plan lacks %s" % [kind, want[kind]])
	var ev: Array = app.thread_moment_fixture("forgiveness")["after"]["data"]["thread_unseen_events"]
	if ev.is_empty() or not bool(ev[0]["forgiven"]):
		m.append("forgiveness must carry a forgiven event")
	if not app.thread_moment_fixture("nope").is_empty():
		m.append("an unknown name must give no fixture")
	return _done(m)


## Like _wire(), but the campaign is noted before the first settle, as AppRoot does it.
static func _wire_campaign(first: Dictionary, id: String) -> Dictionary:
	var env := _ZT._make(false, Vector2i(1280, 720), first)
	if env.is_empty():
		return {}
	(env["shell"] as SanctumShell).note_campaign(id)
	_settle_now(env, first)
	return env


static func _with_event() -> Dictionary:
	return _wsnap([1, 2, 3, 4], [5], 4, [_ev(6, false, 9)])


static func _t_wire_reset_clears_notice() -> Dictionary:
	var m: Array = []
	var env := _wire(_with_event())
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts := _wstring(env)
	_wrun(ts)
	if ts.notice_key() == "":
		m.append("fixture: the event must leave a tag")
	(env["shell"] as SanctumShell).reset_moments()
	if ts.notice_key() != "" or ts.notice_shown():
		m.append("a reset must clear the tag of the old campaign: %s" % ts.notice_key())
	(env["sent"] as Array).clear()
	_tag_press(ts)
	if not (env["sent"] as Array).is_empty():
		m.append("a tap after a reset must send nothing: %s" % str(_ZT._sent_types(env)))
	_ZT._free(env)
	return _done(m)


static func _t_wire_stale_notice_cleared_without_events() -> Dictionary:
	var m: Array = []
	var env := _wire(_with_event())
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	var ts := _wstring(env)
	_wrun(ts)
	if ts.notice_key() == "":
		m.append("fixture: the event must leave a tag")
	shell.set_snapshot(_wsnap([1, 2, 3, 4], [5], 4, []))
	if ts.notice_key() != "":
		m.append("a snapshot with no unseen events must clear a tag that is still shown: %s" % ts.notice_key())
	_ZT._free(env)
	return _done(m)


static func _t_wire_same_campaign_keeps_moments() -> Dictionary:
	var m: Array = []
	var env := _wire_campaign(_with_event(), "A|1")
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	var ts := _wstring(env)
	_wrun(ts)
	shell.set_snapshot(_ZT._weave_snap())  # the menu: the shell is hidden, the memory stays
	shell.note_campaign("A|1")  # Continue of the same campaign
	shell.set_snapshot(_with_event())
	_settle_now(env, _with_event())
	ts = _wstring(env)
	if ts.is_moment_busy():
		m.append("Continue of the same campaign must not replay the event")
	if not shell._moments.has_baseline or shell._moments.played_events.is_empty():
		m.append("Continue of the same campaign must keep the memory")
	if ts.notice_key() == "":
		m.append("the tag returns until it is dismissed")
	_ZT._free(env)
	return _done(m)


static func _t_wire_different_campaign_resets() -> Dictionary:
	var m: Array = []
	var env := _wire_campaign(_with_event(), "A|1")
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	_wrun(_wstring(env))
	shell.note_campaign("B|2")
	if shell._moments.has_baseline or not shell._moments.played_events.is_empty() or _wstring(env).notice_key() != "":
		m.append("a different campaign must clear the memory and the tag")
	_ZT._free(env)
	return _done(m)


static func _t_campaign_id_follows_new_game_not_continue() -> Dictionary:
	var m: Array = []
	var app: GDScript = load("res://ui/AppRoot.gd")
	var logger := StructuredLogger.new()
	logger.set_level(StructuredLogger.LEVEL_INFO)
	var rt := FlowRuntime.new(logger, ConfigService.new(), TestSaveHarness.fresh_save_path("moments_campaign.json", "moments_campaign"))
	rt.boot()
	var before: String = app.campaign_id_of(rt.get_save_data())
	rt.dispatch({ "type": "flow.continue" })
	if app.campaign_id_of(rt.get_save_data()) != before:
		m.append("Continue must keep the campaign id")
	rt.dispatch({ "type": "flow.new_game" })
	var after: String = app.campaign_id_of(rt.get_save_data())
	if after == before or after.begins_with("|"):
		m.append("New Game must give a new campaign id: %s then %s" % [before, after])
	rt.dispatch({ "type": "flow.continue" })
	if app.campaign_id_of(rt.get_save_data()) != after:
		m.append("Continue after New Game must keep the new id")
	if app.campaign_id_of({}) != "|0":
		m.append("a save with no campaign gives a fixed id")
	return _done(m)


## AppRoot cannot be booted by this runner. This checks that its Sanctum branch hands the id to the shell; the call itself is not run.
static func _t_wire_approot_notes_campaign() -> Dictionary:
	var m: Array = []
	var file := FileAccess.open("res://ui/AppRoot.gd", FileAccess.READ)
	if file == null:
		return { "ok": false, "error": "AppRoot.gd unreadable" }
	var text := file.get_as_text()
	var branch := text.find("if snap_type in SANCTUM_FAMILY:")
	var call_at := text.find("_sanctum_shell.note_campaign(campaign_id_of(runtime.get_save_data()))")
	var show_at := text.find("_sanctum_shell.set_snapshot(snap)", branch)
	if branch < 0 or call_at < branch or show_at < call_at:
		m.append("the Sanctum branch must call note_campaign(campaign_id_of(...)) before it shows the snapshot")
	if text.contains("reset_moments()"):
		m.append("AppRoot must not reset the moments on every menu visit")
	return _done(m)


static func _t_wire_new_screen_settle_is_deferred() -> Dictionary:
	var m: Array = []
	var env := _wire(_wsnap([1, 2, 3, 4], [5, "6!"], 4))
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	shell.set_snapshot(_ZT._weave_snap())
	shell.set_snapshot(_wsnap([2, 3, 4, 5], ["6!"], 4))  # a new Sanctum screen: layout is not final yet
	var ts := _wstring(env)
	if ts.is_moment_busy() or shell._moments.held_keys != [1, 2, 3, 4]:
		m.append("a new screen must not play or observe in the same call: busy=%s held=%s" % [str(ts.is_moment_busy()), str(shell._moments.held_keys)])
	_ZT._free(env)
	return _done(m)


static func _t_wire_deferred_settle_of_older_snapshot_dropped() -> Dictionary:
	var m: Array = []
	var env := _wire(_wsnap([1, 2, 3, 4], [5, "6!"], 4))
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	var a := _wsnap([2, 3, 4, 5], ["6!"], 4)
	var b := _wsnap([2, 3, 4, 5], ["6!", 7], 4)
	shell.set_snapshot(_ZT._weave_snap())
	shell.set_snapshot(a)  # new screen: the settle of a is queued with the serial of now
	var serial := shell._settle_serial
	var plan_a := ThreadMomentPlan.plan(shell._moments, a)
	shell.set_snapshot(b)  # same frame, in place: settles b at once
	if shell._moments.loose_keys != [6, 7]:
		m.append("fixture: b must be observed first: %s" % str(shell._moments.loose_keys))
	shell._settle_deferred(a, plan_a, serial)  # the queued call runs after b
	if shell._moments.loose_keys != [6, 7] or shell._moments.arrival_high_seq != 7:
		m.append("the older snapshot must not roll the memory back: loose=%s high=%d" % [str(shell._moments.loose_keys), shell._moments.arrival_high_seq])
	shell.set_snapshot(_wsnap([2, 3, 4, 5], ["6!", 7, 8], 4))
	if shell._moments.has_baseline and ThreadMomentPlan.plan(shell._moments, b)["new_campaign"]:
		m.append("the next snapshot must not read as a new campaign")
	_ZT._free(env)
	return _done(m)


static func _debug_fixture(kind: String) -> Dictionary:
	var app: GDScript = load("res://ui/AppRoot.gd")
	return app.thread_moment_fixture(kind)


static func _t_wire_debug_moment_restores_rows_and_tag() -> Dictionary:
	var m: Array = []
	for with_tag in [true, false]:
		var real := _with_event() if with_tag else _wsnap([1, 2, 3, 4], [5], 4, [])
		var env := _wire(real)
		if env.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var shell: SanctumShell = env["shell"]
		var ts := _wstring(env)
		_wrun(ts)
		var real_key := ts.notice_key()
		if not shell.play_debug_moment(_debug_fixture("forgiveness")):
			m.append("the made-up moment must play")
		_until_idle(ts)
		if ThreadMomentPlan.signature(ts._snap) != ThreadMomentPlan.signature(real):
			m.append("the real rows must come back (with_tag=%s): %s" % [str(with_tag), ThreadMomentPlan.signature(ts._snap)])
		if ts.notice_key() != real_key or (not with_tag and ts.notice_shown()):
			m.append("the real tag must come back (with_tag=%s): '%s' not '%s'" % [str(with_tag), ts.notice_key(), real_key])
		if shell._moments.played_events.size() > (1 if with_tag else 0) or shell._moments.held_keys != [1, 2, 3, 4]:
			m.append("the memory must not change")
		_ZT._free(env)
	return _done(m)


static func _t_wire_debug_moment_dispatches_nothing() -> Dictionary:
	var m: Array = []
	var env := _wire(_with_event())
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	var ts := _wstring(env)
	_wrun(ts)
	(env["sent"] as Array).clear()
	shell.play_debug_moment(_debug_fixture("unravel"))
	for i in _LIMIT_FRAMES:
		if ts.notice_shown() and ts.notice_key().ends_with(":7") or not ts.is_moment_busy():
			break
		ts.advance(_FRAME)
	if not ts.notice_key().ends_with(":7"):
		m.append("fixture: the made-up tag must show before the end: %s" % ts.notice_key())
	_tag_press(ts)
	_until_idle(ts)
	if not (env["sent"] as Array).is_empty():
		m.append("a tap on the made-up tag must send nothing: %s" % str(_ZT._sent_types(env)))
	_ZT._free(env)
	return _done(m)


static func _t_wire_debug_moment_reduced_restores() -> Dictionary:
	var m: Array = []
	var real := _with_event()
	var env := _wire(real)
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	var ts := _wstring(env)
	_wrun(ts)
	var connections := ts.moments_finished.get_connections().size()
	StopMarkMotion.reduced = true
	shell.play_debug_moment(_debug_fixture("promotion"))
	if ThreadMomentPlan.signature(ts._snap) != ThreadMomentPlan.signature(real):
		m.append("reduced motion ends at once: the real rows must be back, not %s" % ThreadMomentPlan.signature(ts._snap))
	if ts.notice_key() != "unravel:6:9":
		m.append("reduced motion: the real tag must be back: '%s'" % ts.notice_key())
	if ts.moments_finished.get_connections().size() != connections:
		m.append("no one-shot connection may stay behind: %d, was %d" % [ts.moments_finished.get_connections().size(), connections])
	_ZT._free(env)
	return _done(m)


# ---- Notice tag minimum gap ----

static func _t_tag_gap_values_by_height() -> Dictionary:
	var m: Array = []
	var t: ThreadRopeTuning = load(_TUNING_PATH)
	var want := { 540: 8.0, 720: 8.0, 864: 10.0, 1080: 12.0, 1440: 16.0, 4000: 16.0 }
	for h in want:
		if not is_equal_approx(t.tag_min_gap(int(h)), float(want[h])):
			m.append("height %d: gap %f, want %f" % [h, t.tag_min_gap(int(h)), want[h]])
	return _done(m)


## A string with a tag next to ball 4 and fake cards. Returns { vp, ts, cards }. The caller frees vp.
static func _tag_fixture() -> Dictionary:
	var made := _make(_snap([1, 2, 3, 4], [5], 4, [_ev(6, false, 9)]))
	if made.is_empty():
		return {}
	var ts: ThreadString = made[1]
	var cards: Array[Control] = []
	for i in 3:
		var c := Control.new()
		(made[0] as Node).add_child(c)
		cards.append(c)
	ts.tag_avoid = cards
	return { "vp": made[0], "ts": ts, "cards": cards }


static func _tag_rect(ts: ThreadString) -> Rect2:
	var tag := ts.get_node("%NameTag") as Control
	return Rect2(tag.global_position, tag.size)


static func _t_tag_keeps_gap_below_cards() -> Dictionary:
	var m: Array = []
	var fx := _tag_fixture()
	if fx.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = fx["ts"]
	var cards: Array[Control] = fx["cards"]
	var t: ThreadRopeTuning = load(_TUNING_PATH)
	var gap := t.tag_min_gap(720)
	ts.set_notice("unravel:6:9", "[WORKING] Test")
	var free_rect := _tag_rect(ts)
	if not ts.notice_shown() or free_rect.size.y <= 0.0:
		m.append("fixture: the tag must show")
	# One card that overlaps the tag sideways and ends at its top edge.
	cards[0].global_position = Vector2(free_rect.position.x - 20.0, free_rect.position.y - 60.0)
	cards[0].size = Vector2(free_rect.size.x + 40.0, 60.0)
	ts.refresh_notice()
	var after := _tag_rect(ts)
	if after.position.y - cards[0].get_global_rect().end.y < gap - 0.01:
		m.append("the tag must stay %f below a card above it, got %f" % [gap, after.position.y - cards[0].get_global_rect().end.y])
	if absf(after.position.x - free_rect.position.x) > 0.01:
		m.append("the tag moves down only, never sideways")
	# A card beside the tag (no sideways overlap) and a card under it do not move it.
	cards[0].size = Vector2.ZERO
	cards[1].global_position = Vector2(free_rect.end.x + 50.0, free_rect.position.y - 10.0)
	cards[1].size = Vector2(100.0, 200.0)
	cards[2].global_position = Vector2(free_rect.position.x, free_rect.end.y + 5.0)
	cards[2].size = Vector2(free_rect.size.x, 50.0)
	ts.refresh_notice()
	if _tag_rect(ts).position.distance_to(free_rect.position) > 0.01:
		m.append("a card beside or under the tag must not move it")
	# Two stacked cards: the tag clears the lower one.
	cards[1].size = Vector2.ZERO
	cards[2].size = Vector2.ZERO
	cards[0].global_position = Vector2(free_rect.position.x, free_rect.position.y - 40.0)
	cards[0].size = Vector2(free_rect.size.x, 30.0)
	cards[1].global_position = Vector2(free_rect.position.x, free_rect.position.y + 20.0)
	cards[1].size = Vector2(free_rect.size.x, 30.0)
	ts.refresh_notice()
	var low := cards[1].get_global_rect().end.y
	if _tag_rect(ts).position.y - low < gap - 0.01:
		m.append("the tag must clear the lowest of two cards by %f" % gap)
	(fx["vp"] as Node).free()
	return _done(m)


static func _effects_snap(held: Array, loose: Array, cap: int, events: Array, effects: int) -> Dictionary:
	var s := _wsnap(held, loose, cap, events)
	var list: Array = []
	for i in effects:
		list.append({ "effect_id": "e%d" % i, "direction": ["buff", "debuff", "neutral"][i % 3], "headline": "Effect %d" % i, "body": "Test", "duration_hint": "1 more run" })
	(s["data"] as Dictionary)["active_effects"] = list
	return s


## Real shell at a window size, with a tag showing under `effects` active effects. Returns the env, or {} without a host.
static func _tag_env(size: Vector2i, effects: int, deep := false) -> Dictionary:
	var snap := _effects_snap([1, 2, 3, 4], [5], 4, [_ev(6, false, 9)], effects)
	if deep:  # the tag sits at the eighth ball, well below the cards
		snap = _effects_snap([1, 2, 3, 4], [5, 6, 7, 8], 4, [_ev(8, true, 9)], effects)
	var env := _ZT._make(false, size, snap)
	if env.is_empty():
		return {}
	_settle_now(env, snap)
	_wrun(_wstring(env))
	_ZT._force(env["vp"])
	_wstring(env).refresh_notice()
	return env


static func _screen_card(env: Dictionary, node_name: String) -> Control:
	return (env["shell"] as SanctumShell)._active_overlay.get_node("%" + node_name) as Control


## With the tag at ball `key`, how far it sits below the effects panel, and where it sits without any card to avoid.
static func _tag_probe(env: Dictionary, key: int) -> Dictionary:
	var ts := _wstring(env)
	var panel := _screen_card(env, "ActiveEffectsPanel")
	var saved := ts.tag_avoid
	ts.set_notice("forgiven:%d:9" % key, "[WORKING] Short")
	ts.tag_avoid = []
	ts.refresh_notice()
	var natural := _tag_rect(ts)
	ts.tag_avoid = saved
	ts.refresh_notice()
	var placed := _tag_rect(ts)
	var panel_rect := panel.get_global_rect()
	return { "natural": natural, "placed": placed, "panel": panel_rect, "gap": placed.position.y - panel_rect.end.y,
		"overlaps_below": placed.end.y > panel_rect.position.y }


static func _t_tag_gap_under_three_effects_1280() -> Dictionary:
	var m: Array = []
	var env := _tag_env(Vector2i(1280, 720), 3, true)
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts := _wstring(env)
	var t: ThreadRopeTuning = load(_TUNING_PATH)
	var want := t.tag_min_gap(ts._logical_height)
	var pushed := 0
	for key in range(1, 9):
		var r := _tag_probe(env, key)
		if (r["natural"] as Rect2).position.y < (r["placed"] as Rect2).position.y - 0.01:
			pushed += 1
		if bool(r["overlaps_below"]) and float(r["gap"]) < want - 0.01:
			m.append("tag at ball %d is %f under the effects panel, want at least %f" % [key, r["gap"], want])
		if float(r["gap"]) >= 0.0 and float(r["gap"]) < 8.0 - 0.01 and bool(r["overlaps_below"]):
			m.append("tag at ball %d is closer than the approved 8 units" % key)
	if pushed == 0:
		m.append("fixture: no ball level put the tag against the panel, so nothing was proved")
	_ZT._free(env)
	return _done(m)


static func _t_tag_unchanged_when_room_1536() -> Dictionary:
	var m: Array = []
	var env := _tag_env(Vector2i(1536, 864), 3, true)
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts := _wstring(env)
	var t: ThreadRopeTuning = load(_TUNING_PATH)
	var want := t.tag_min_gap(ts._logical_height)
	var room := 0
	for key in range(1, 9):
		var r := _tag_probe(env, key)
		var natural: Rect2 = r["natural"]
		var panel: Rect2 = r["panel"]
		var clear := natural.position.y >= panel.end.y + want or natural.end.y <= panel.position.y
		if clear:
			room += 1
			if (r["placed"] as Rect2).position.distance_to(natural.position) > 0.01:
				m.append("ball %d has room: the tag must stay at its ball level" % key)
		elif float(r["gap"]) < want - 0.01:
			m.append("ball %d is too close and was not moved: gap %f" % [key, r["gap"]])
	if room == 0:
		m.append("fixture: no ball level had room, so nothing was proved")
	_ZT._free(env)
	return _done(m)


# ---- Realm Select arrival ----

static func _rsnap(held: Array, loose: Array) -> Dictionary:
	var h: Array = []
	for k in held:
		h.append(_entry(int(k)))
	var l: Array = []
	for k in loose:
		l.append(_entry(int(k), "loose"))
	return { "type": "flow.realm_select", "meta": { "t": 2 },
		"data": { "title": "Select Realm", "realms": [], "thread_count": held.size() + loose.size(), "thread_held_count": held.size(),
				"thread_loose_count": loose.size(), "thread_cap": 4, "a_thread_is_loose": not loose.is_empty(),
				"last_threads_result": { "earned_count": held.size() + loose.size(), "entered_held": h, "entered_loose": l, "reserve_full": false, "decision": "none" } },
		"actions": { "nav.back": { "type": "flow.go_state", "to": "flow.sanctum", "label": "Back", "slot": "nav.back" } } }


static func _beads_of(block: Control) -> Array:
	var out: Array = []
	for box in ["HeldBeads", "LooseBeads"]:
		for c in block.get_node("%" + box).get_children():
			out.append(c)
	return out


static func _alphas(block: Control) -> Array:
	return _beads_of(block).map(func(b: Variant) -> float: return (b as ThreadSlotItem).appear_alpha())


## Shows the realm snapshot in the shell and lets the arrival decide (the deferred call cannot run in this runner).
static func _show_realm(env: Dictionary, snap: Dictionary) -> Control:
	var shell: SanctumShell = env["shell"]
	shell.set_snapshot(snap)
	shell._run_result_arrival()
	return shell.realm_result_block()


static func _block_idle(block: Control) -> float:
	for i in _LIMIT_FRAMES:
		if not bool(block.call("is_arrival_busy")):
			return float(i) * _FRAME
		block.call("advance", _FRAME)
	return -1.0


static func _t_result_arrivals_diff_rules() -> Dictionary:
	var m: Array = []
	var rs := _rsnap([5, 7, 8], [6, 9])
	if not ThreadMomentPlan.result_arrivals(ThreadMomentMemory.new(), rs).is_empty():
		m.append("no baseline: the first observation plays nothing")
	var mem := _mem(_base())  # high key 6
	if ThreadMomentPlan.result_arrivals(mem, rs) != [7, 8, 9]:
		m.append("keys above the high key, oldest first: %s" % str(ThreadMomentPlan.result_arrivals(mem, rs)))
	mem.announce([8])
	if ThreadMomentPlan.result_arrivals(mem, rs) != [7, 9]:
		m.append("an announced key is not new: %s" % str(ThreadMomentPlan.result_arrivals(mem, rs)))
	if not ThreadMomentPlan.result_arrivals(mem, { "type": "flow.realm_select", "data": {} }).is_empty():
		m.append("a snapshot without a result gives nothing")
	return _done(m)


static func _t_announce_is_not_a_new_campaign() -> Dictionary:
	var m: Array = []
	var mem := _mem(_base())
	mem.announce([7])
	var next := _snap([1, 2, 3, 4], [5, "6!", 7], 4)
	if mem.is_new_campaign(next):
		m.append("an announced key must not read as a new campaign")
	var plan := ThreadMomentPlan.plan(mem, next)
	if plan["new_campaign"] or not (plan["arrived"] as Array).is_empty():
		m.append("the Sanctum plan skips an announced arrival and keeps the baseline: %s" % str(plan["arrived"]))
	mem.observe(next)
	if not mem.announced.is_empty() or mem.arrival_high_seq != 7:
		m.append("observing the key ends the announcement: %s high %d" % [str(mem.announced), mem.arrival_high_seq])
	var other := ThreadMomentMemory.new()
	other.announce([7])
	if not other.announced.is_empty():
		m.append("nothing is announced before the baseline")
	return _done(m)


static func _t_result_block_arrival_plays_once_per_seq() -> Dictionary:
	var m: Array = []
	var env := _wire(_wsnap([1, 2, 3, 4], [5, "6!"], 4))
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	var block := _show_realm(env, _rsnap([7, 8], []))
	if block == null or not bool(block.call("is_arrival_busy")):
		m.append("new beads must start an arrival")
	else:
		var a := _alphas(block)
		if a.size() != 2 or float(a[0]) > 0.001 or float(a[1]) > 0.001:
			m.append("new beads start hidden: %s" % str(a))
		block.call("advance", 0.2)
		var mid := _alphas(block)
		if not (float(mid[0]) > 0.0 and float(mid[0]) < 1.0 and float(mid[0]) > float(mid[1])):
			m.append("the first bead leads the second: %s" % str(mid))
		if _block_idle(block) < 0.0:
			m.append("the arrival must end")
	if not shell._moments.announced.has(7) or not shell._moments.announced.has(8):
		m.append("the memory must hold the announced keys")
	# The same snapshot again, then one new bead: only the new one plays.
	block = _show_realm(env, _rsnap([7, 8], []))
	if bool(block.call("is_arrival_busy")):
		m.append("announced beads must not play again")
	block = _show_realm(env, _rsnap([7, 8, 9], []))
	if not bool(block.call("is_arrival_busy")):
		m.append("seq 9 is new")
	else:
		var a2 := _alphas(block)
		if float(a2[0]) < 0.999 or float(a2[1]) < 0.999 or float(a2[2]) > 0.001:
			m.append("only the new bead animates: %s" % str(a2))
	_ZT._free(env)
	return _done(m)


static func _t_arrival_stagger_caps_at_max() -> Dictionary:
	var m: Array = []
	var made := _TSU._make_realm(720)
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	var t: ThreadRopeTuning = load(_TUNING_PATH)
	var entries: Array = []
	for i in 6:
		entries.append(_TSU._entry(10 + i))
	screen.call("set_snapshot", _TSU._realm_snap(6, entries, [], false, "none", 6, 6, 0, 6))
	var block: Control = screen.call("result_block")
	var keys: Array = [10, 11, 12, 13, 14, 15]
	if not block.call("play_arrival", keys):
		m.append("six new beads must play")
	var limit := t.moment_arrival_stagger_max
	var stagger := t.moment_arrival_stagger_seconds
	# Just before the last staggered start, the last staggered bead and the rest are still hidden.
	block.call("advance", stagger * float(limit - 1) - 0.01)
	var a := _alphas(block)
	for i in range(1, limit - 1):
		if not (float(a[i]) > float(a[i + 1])):
			m.append("start times step by the stagger: %s" % str(a))
			break
	if float(a[limit - 1]) > 0.001 or float(a[5]) > 0.001:
		m.append("the last staggered bead and the beads past the limit are still hidden: %s" % str(a))
	block.call("advance", 0.1)
	var b := _alphas(block)
	if absf(float(b[limit - 1]) - float(b[limit])) > 0.0001 or absf(float(b[limit]) - float(b[5])) > 0.0001:
		m.append("beads past the limit start together with the last staggered one: %s" % str(b))
	if float(b[limit - 1]) <= 0.0:
		m.append("they have started: %s" % str(b))
	var total := t.moment_arrival_seconds + stagger * float(limit - 1)
	if absf(_block_idle(block) + stagger * float(limit - 1) - 0.01 + 0.1 - total) > 0.05:
		m.append("the whole arrival lasts about %f seconds" % total)
	for x in _alphas(block):
		if float(x) < 0.999:
			m.append("every bead ends visible")
			break
	made[0].free()
	return _done(m)


static func _t_arrival_reduced_final_at_once() -> Dictionary:
	var m: Array = []
	var env := _wire(_wsnap([1, 2, 3, 4], [5, "6!"], 4))
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	StopMarkMotion.reduced = true
	var block := _show_realm(env, _rsnap([7, 8], []))
	StopMarkMotion.reduced = false
	if bool(block.call("is_arrival_busy")):
		m.append("reduced motion: no animation runs")
	for b in _beads_of(block):
		if (b as ThreadSlotItem).appear_alpha() < 0.999 or (b as ThreadSlotItem).scale.distance_to(Vector2.ONE) > 0.001:
			m.append("reduced motion: the final state is shown at once")
			break
	if not shell._moments.announced.has(7):
		m.append("reduced motion still counts the arrival as seen")
	_ZT._free(env)
	return _done(m)


static func _t_reenter_realm_select_no_replay() -> Dictionary:
	var m: Array = []
	var env := _wire(_wsnap([1, 2, 3, 4], [5, "6!"], 4))
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	var rs := _rsnap([7, 8], [])
	var block := _show_realm(env, rs)
	_block_idle(block)
	# Away to another screen and back, with no Sanctum snapshot between: the memory alone stops the replay.
	shell.set_snapshot(_ZT._weave_snap())
	block = _show_realm(env, rs)
	if bool(block.call("is_arrival_busy")):
		m.append("a visit with no Sanctum between must not replay announced beads")
	var sanctum := _wsnap([1, 2, 3, 4, 7], [5, "6!", 8], 4)
	shell.set_snapshot(sanctum)
	_settle_now(env, sanctum)
	_wrun(_wstring(env))
	block = _show_realm(env, rs)
	if bool(block.call("is_arrival_busy")):
		m.append("a visit after the Sanctum showed them must not replay beads that were announced")
	for a in _alphas(block):
		if float(a) < 0.999:
			m.append("a second visit shows the beads at once")
			break
	_ZT._free(env)
	return _done(m)


static func _t_sanctum_skips_arrival_announced_at_realm_select() -> Dictionary:
	var m: Array = []
	var control := _mem(_base())
	var sanctum := _wsnap([1, 2, 3, 4, 7], [5, "6!", 8], 4)
	if ThreadMomentPlan.plan(control, sanctum)["arrived"] != [7, 8]:
		m.append("fixture: without Realm Select the Sanctum announces 7 and 8")
	var env := _wire(_wsnap([1, 2, 3, 4], [5, "6!"], 4))
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	var block := _show_realm(env, _rsnap([7], [8]))
	if not bool(block.call("is_arrival_busy")):
		m.append("Realm Select announces the new beads")
	_block_idle(block)
	var plan := ThreadMomentPlan.plan(shell._moments, sanctum)
	if not (plan["arrived"] as Array).is_empty() or plan["new_campaign"]:
		m.append("the Sanctum plan has no arrival for 7 and 8: %s" % str(plan["arrived"]))
	shell.set_snapshot(sanctum)
	_settle_now(env, sanctum)
	var ts := _wstring(env)
	if ts.is_moment_busy():
		m.append("the Sanctum string plays nothing for beads Realm Select announced")
	if shell._moments.held_keys != [1, 2, 3, 4, 7] or not shell._moments.announced.is_empty():
		m.append("the Sanctum observes them: %s" % str(shell._moments.held_keys))
	_ZT._free(env)
	return _done(m)


static func _t_result_block_end_state_equals_static() -> Dictionary:
	var m: Array = []
	var a := _TSU._make_realm(720)
	var b := _TSU._make_realm(720)
	if a.is_empty() or b.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var snap := _TSU._realm_snap(5, [_TSU._entry(10), _TSU._entry(11), _TSU._entry(12)], [_TSU._entry(13, "wisdom", "broken", "loose"), _TSU._entry(14, "truth", "compromised", "last_step")],
		true, "weave_one", 5, 3, 2, 3)
	for screen: Control in [a[1], b[1]]:
		screen.call("set_snapshot", snap)
	_ZT._force(a[0])
	_ZT._force(b[0])
	var block_a: Control = (a[1] as Control).call("result_block")
	block_a.call("play_arrival", [10, 11, 12, 13, 14])
	block_a.call("advance", 0.2)
	_block_idle(block_a)
	_ZT._force(a[0])
	var beads_a := _beads_of(block_a)
	var beads_b := _beads_of((b[1] as Control).call("result_block"))
	if beads_a.size() != beads_b.size() or beads_a.size() != 5:
		m.append("bead count differs: %d against %d" % [beads_a.size(), beads_b.size()])
	else:
		for i in beads_a.size():
			var x := beads_a[i] as ThreadSlotItem
			var y := beads_b[i] as ThreadSlotItem
			if x.state() != y.state() or x.tier() != y.tier() or x.virtue() != y.virtue() or x.bead_size() != y.bead_size():
				m.append("bead %d differs in look" % i)
			if x.appear_alpha() != y.appear_alpha() or x.scale != y.scale or x.size != y.size or x.position.distance_to(y.position) > 0.01:
				m.append("bead %d differs in alpha %f/%f scale %s/%s position %s/%s" % [i, x.appear_alpha(), y.appear_alpha(), str(x.scale), str(y.scale), str(x.position), str(y.position)])
	a[0].free()
	b[0].free()
	return _done(m)


static func _t_realm_arrival_waits_under_modal() -> Dictionary:
	var m: Array = []
	var env := _wire(_wsnap([1, 2, 3, 4], [5, "6!"], 4))
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	var open := [true]
	shell.set_blocking_modal_active_check(func() -> bool: return open[0])
	var block := _show_realm(env, _rsnap([7], []))
	if bool(block.call("is_arrival_busy")) or shell._moments.announced.has(7):
		m.append("under a blocking modal nothing plays and nothing is announced")
	open[0] = false
	shell.on_modal_dismissed(&"inventory.discard")
	if not bool(block.call("is_arrival_busy")) or not shell._moments.announced.has(7):
		m.append("the arrival plays when the modal closes")
	_ZT._free(env)
	return _done(m)
