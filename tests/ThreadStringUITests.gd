# res://tests/ThreadStringUITests.gd
# The Thread bead (ThreadSlotItem) and the Sanctum Thread string.
# Scene-level checks in a SubViewport. Nothing here looks at pixels: a layout that passes can still look wrong.

class_name ThreadStringUITests
extends RefCounted

const _STRING_SCENE := preload("res://ui/components/thread/ThreadString.tscn")
const _ITEM_SCENE := preload("res://ui/components/ThreadSlotItem.tscn")
const _WEAVE_SCREEN_SCENE := preload("res://ui/screens/sanctum/WeavingRiteScreen.tscn")
const _SANCTUM_SCENE := preload("res://ui/screens/sanctum/SanctumScreen.tscn")
const _KEEPER_SCENE := preload("res://ui/screens/onboarding/KeeperIntroScreen.tscn")
const _TUNING := preload("res://assets/ui/thread/thread_rope_tuning.tres")
const _ART := "res://assets/ui/thread/"
const _TIERS := ["clean", "compromised", "broken"]
const _SOURCES := ["res://ui/components/thread/ThreadString.gd", "res://ui/components/ThreadSlotItem.gd"]
const _REALM_SCENE := preload("res://ui/screens/realm/RealmSelectScreen.tscn")
const _BANNED := ["randi", "randf", "rand_range", "RandomNumberGenerator", "shuffle", "Time.get_", "OS.get_ticks", "create_tween", "Tween"]


static func register(runner: CoreTestRunner) -> void:
	var script: GDScript = load("res://tests/ThreadStringUITests.gd")
	for n in ["bead_state_texture_map", "bead_tier_ramp", "no_id_or_seq_in_text", "rows_keyed_by_seq", "order_held_empty_loose",
			"cap_4_5_6", "plus_n_chip", "hit_area_min_width", "sizes_from_tuning", "physics_ready", "no_random_or_motion_calls",
			"hidden_in_placement_mode", "tap_emits_even_when_marked_disabled", "missing_keys_are_safe", "mipmap_filter",
			"weave_sizes", "weave_rows_and_real_cap", "weave_bead_press", "weave_hit_targets", "weave_screen_select_held",
			"weave_screen_inspect_loose", "weave_screen_no_ids_and_no_old_rows",
			"weave_select_shows_picker_and_string", "weave_picker_marks_chosen_echo", "weave_begin_needs_both_picks",
			"weave_echo_press_sends_pick_echo_in_select_and_invitation", "weave_echo_press_clears_loose_inspect", "weave_extra_rows_send_pick_echo", "weave_extra_rows_mark_chosen", "weave_no_old_empty_sentence",
			"realm_block_cases", "realm_block_counts", "realm_block_nothing_earned", "realm_block_replaced_by_next_payout",
			"realm_block_no_ids", "realm_block_bead_size",
			"fit_count", "fit_height_branches", "fit_relayout", "fit_weave_unchanged", "pin_centred_on_rope",
			"weave_rope_in_right_lane_outside_card", "weave_pin_top_share_and_floor_cap", "weave_rope_runs_past_bottom", "weave_rope_scrolls_out_of_top",
			"weave_tag_outside_card", "weave_fallout_follows_echo", "weave_fallout_fits", "weave_fallout_hides_on_loose_inspect", "weave_fallout_sizes_and_columns", "weave_fallout_unmet_rows", "sanctum_rope_lane_same_x_as_weave",
			"keeper_intro_thread_on_rope", "keeper_intro_lane_by_step", "keeper_intro_unknown_virtue_no_bead",
			"approved_copy", "no_working_marks_in_ui"]:
		runner.register_test("thread_string_ui/" + n, Callable(script, "_t_" + n))


static func _done(m: Array) -> Dictionary:
	return { "ok": m.is_empty(), "error": "; ".join(m) }


static func _host() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.current_scene.get_node_or_null("UISnapshotRenderer") if tree != null and tree.current_scene != null else null


## Returns [viewport, thread_string]. The caller frees the viewport.
static func _make(height := 720) -> Array:
	var host := _host()
	if host == null:
		return []
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, height)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	host.add_child(vp)
	var ts: Control = _STRING_SCENE.instantiate()
	vp.add_child(ts)
	ts.call("set_logical_height", height)
	return [vp, ts]


static func _entry(seq: int, virtue := "courage", tier := "clean", step := "", id := "") -> Dictionary:
	var e := { "id": id if id != "" else "thread.secret.%d" % seq, "virtue": virtue, "quality_tier": tier, "arrived_seq": seq }
	if step != "":
		e["step"] = step
	return e


static func _snap(held: Array, loose: Array, cap: int, disabled := false) -> Dictionary:
	return {
		"type": "flow.sanctum",
		"data": { "thread_held": held, "thread_loose": loose, "thread_reserve_cap": cap },
		"actions": { "nav.weaving_rite": { "type": "weave.enter_rite", "label": "Weaving", "slot": "nav.weaving_rite", "disabled": disabled } },
	}


static func _states(ts: Control) -> Array:
	var out: Array = []
	for item in ts.call("rows"):
		out.append(String(item.state()))
	return out


static func _click(ts: Control, pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = pos
	ts._gui_input(ev)


static func _t_bead_state_texture_map() -> Dictionary:
	var m: Array = []
	var host := _host()
	if host == null:
		return { "ok": false, "error": "fixture host missing" }
	var vp := SubViewport.new()
	host.add_child(vp)
	var item: Control = _ITEM_SCENE.instantiate()
	vp.add_child(item)
	var kinds := { "held": "ready", "loose": "loose", "last_step": "undone" }
	for state in kinds:
		for tier in _TIERS:
			item.bind({ "virtue": "wisdom", "quality_tier": tier }, StringName(state))
			var tex: Texture2D = item.ball_texture()
			var want := "%sball_%s_%s.png" % [_ART, kinds[state], tier]
			if tex == null or tex.resource_path != want:
				m.append("%s/%s gave %s" % [state, tier, "null" if tex == null else tex.resource_path])
			var ball := item.find_child("Ball", true, false) as Sprite2D
			var shell := item.find_child("Shell", true, false) as Node2D
			var ties := item.find_child("Ties", true, false) as Node2D
			var is_held: bool = state == "held"
			if not ball.visible or shell.visible != is_held or ties.visible == is_held:
				m.append("%s layers: ball %s shell %s ties %s" % [state, ball.visible, shell.visible, ties.visible])
	item.call("setup_empty")
	var empty_ball := item.find_child("Ball", true, false) as Sprite2D
	var empty_shell := item.find_child("Shell", true, false) as Node2D
	if item.ball_texture() != null or empty_ball.visible or not empty_shell.visible:
		m.append("empty slot must show the bubble and no ball")
	item.bind({ "virtue": "wisdom", "quality_tier": "odd" }, &"held")
	if item.tier() != "broken":
		m.append("unknown tier should read as broken, got %s" % item.tier())
	vp.free()
	return _done(m)


static func _t_bead_tier_ramp() -> Dictionary:
	var m: Array = []
	var host := _host()
	if host == null:
		return { "ok": false, "error": "fixture host missing" }
	var vp := SubViewport.new()
	host.add_child(vp)
	var item: Control = _ITEM_SCENE.instantiate()
	vp.add_child(item)
	var pal := ThreadMaterial.palette()
	var ball := item.find_child("Ball", true, false) as Sprite2D
	for virtue in pal.virtues:
		for tier in _TIERS:
			item.bind({ "virtue": virtue, "quality_tier": tier }, &"held")
			var want: Dictionary = pal.ramp_for(virtue, tier)
			var got_mid: Variant = ball.get_instance_shader_parameter("mid_col")
			var got_shadow: Variant = ball.get_instance_shader_parameter("shadow_col")
			var got_high: Variant = ball.get_instance_shader_parameter("high_col")
			if got_mid != want["mid"] or got_shadow != want["shadow"] or got_high != want["high"]:
				m.append("%s/%s ramp not applied" % [virtue, tier])
	if ball.material != ThreadMaterial.shared():
		m.append("ball must use the shared material")
	vp.free()
	return _done(m)


static func _t_no_id_or_seq_in_text() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: Control = made[1]
	var held := [_entry(4242, "courage", "clean"), _entry(4243, "truth", "broken")]
	var loose := _loose_list(9, 5000)
	ts.call("set_snapshot", _snap(held, loose, 4))
	var seen := 0
	for node in _all_nodes(ts):
		var texts: Array = []
		if node is Control:
			texts.append((node as Control).tooltip_text)
		if node is Label:
			texts.append((node as Label).text)
		for t in texts:
			if str(t) == "":
				continue
			seen += 1
			for banned in ["thread.secret", "4242", "4243", "5000", "5001", "arrived"]:
				if banned in str(t).to_lower():
					m.append("text '%s' on %s contains '%s'" % [t, node.name, banned])
	var first: Control = ts.call("rows")[0]
	if first.tooltip_text != "Courage · Clean":
		m.append("tooltip was '%s'" % first.tooltip_text)
	if seen == 0:
		m.append("no text was inspected")
	made[0].free()
	return _done(m)


static func _loose_list(count: int, first_seq: int) -> Array:
	var out: Array = []
	for i in count:
		out.append(_entry(first_seq + i, "wisdom", "compromised", "loose"))
	return out


static func _all_nodes(root: Node) -> Array:
	var out: Array = [root]
	for c in root.get_children():
		out.append_array(_all_nodes(c))
	return out


static func _t_rows_keyed_by_seq() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: Control = made[1]
	ts.call("set_snapshot", _snap([_entry(3, "courage", "clean", "", "id.a"), _entry(5, "courage", "clean", "", "id.b")],
			[_entry(9, "truth", "clean", "loose", "id.c")], 2))
	var r3: Control = ts.call("row_for", 3)
	var r5: Control = ts.call("row_for", 5)
	var r9: Control = ts.call("row_for", 9)
	if r3 == null or r5 == null or r9 == null:
		made[0].free()
		return { "ok": false, "error": "rows are not keyed by arrived_seq" }
	if r9.state() != &"loose":
		m.append("seq 9 should start loose")
	# Seq 5 is woven away, seq 9 is promoted, seq 11 arrives and reuses the id of the removed seq 5.
	ts.call("set_snapshot", _snap([_entry(3, "courage", "clean", "", "id.a"), _entry(9, "truth", "clean", "", "id.c")],
			[_entry(11, "empathy", "broken", "last_step", "id.b")], 2))
	if ts.call("row_for", 3) != r3:
		m.append("seq 3 node was not reused")
	if ts.call("row_for", 9) != r9:
		m.append("seq 9 node was not reused when promoted")
	elif r9.state() != &"held":
		m.append("promoted seq 9 should be held")
	if ts.call("row_for", 5) != null or is_instance_valid(r5) and r5.get_parent() != null:
		m.append("seq 5 row was not removed")
	var r11: Control = ts.call("row_for", 11)
	if r11 == null or r11.state() != &"last_step":
		m.append("seq 11 should be a last_step row")
	elif r11 == r5:
		m.append("seq 11 took the node of seq 5 because they share an id")
	elif r11.virtue() != "empathy":
		m.append("seq 11 row shows %s, wanted empathy" % r11.virtue())
	ts.call("set_snapshot", _snap([_entry(3, "courage", "clean", "", "id.a"), _entry(9, "truth", "clean", "", "id.c")],
			[_entry(11, "empathy", "broken", "last_step", "id.b")], 2))
	if ts.call("row_for", 3) != r3 or ts.call("row_for", 11) != r11:
		m.append("an identical snapshot rebuilt the nodes")
	made[0].free()
	return _done(m)


static func _t_order_held_empty_loose() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: Control = made[1]
	ts.call("set_snapshot", _snap([_entry(1), _entry(2)], [_entry(7, "wisdom", "clean", "loose"), _entry(8, "wisdom", "clean", "last_step")], 4))
	var want := ["held", "held", "empty", "empty", "loose", "last_step"]
	if _states(ts) != want:
		m.append("order was %s" % str(_states(ts)))
	var pts: PackedVector2Array = ts.call("layout_positions")
	for i in range(1, pts.size()):
		if pts[i].y <= pts[i - 1].y:
			m.append("point %d is not below point %d" % [i, i - 1])
	var tree_order: Array = []
	for c in (ts.find_child("Beads", true, false) as Node).get_children():
		tree_order.append(String(c.state()))
	if tree_order != want:
		m.append("tree order was %s" % str(tree_order))
	made[0].free()
	return _done(m)


static func _t_cap_4_5_6() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: Control = made[1]
	for cap in [4, 5, 6]:
		ts.call("set_snapshot", _snap([], [], cap))
		if ts.call("rows").size() != cap:
			m.append("cap %d gave %d slots" % [cap, ts.call("rows").size()])
		ts.call("set_snapshot", _snap([_entry(1), _entry(2)], [], cap))
		var states := _states(ts)
		if states.count("held") != 2 or states.count("empty") != cap - 2:
			m.append("cap %d with 2 held gave %s" % [cap, str(states)])
	ts.call("set_snapshot", _snap([], [], 6))
	var tall: float = ts.custom_minimum_size.y
	ts.call("set_snapshot", _snap([], [], 4))
	if tall <= ts.custom_minimum_size.y:
		m.append("a larger cap must make a longer string")
	made[0].free()
	return _done(m)


static func _t_plus_n_chip() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: Control = made[1]
	var chip := ts.find_child("MoreChip", true, false) as Label
	var limit: int = _TUNING.sanctum_loose_max
	for count in [0, limit, limit + 1, limit + 4]:
		ts.call("set_snapshot", _snap([], _loose_list(count, 100), 4))
		var loose_rows := 0
		for s in _states(ts):
			if s == "loose":
				loose_rows += 1
		var hidden: int = maxi(0, count - limit)
		if loose_rows != mini(count, limit):
			m.append("%d loose drew %d rows" % [count, loose_rows])
		if ts.call("hidden_loose_count") != hidden:
			m.append("%d loose hid %d" % [count, ts.call("hidden_loose_count")])
		if chip.visible != (hidden > 0) or (hidden > 0 and chip.text != "+%d" % hidden):
			m.append("%d loose: chip visible %s text '%s'" % [count, chip.visible, chip.text])
	if limit != 6:
		m.append("D-19 says 6 loose balls; tuning says %d" % limit)
	made[0].free()
	return _done(m)


static func _t_hit_area_min_width() -> Dictionary:
	var m: Array = []
	for h in [720, 864, 1080]:
		var made := _make(h)
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var ts: Control = made[1]
		ts.call("set_snapshot", _snap([_entry(1)], [], 4))
		if ts.size.x < 48.0 or ts.custom_minimum_size.x < 48.0 or ts.call("lane_width") < _TUNING.hit_strip_min:
			m.append("%d high: strip %s lane %s" % [h, str(ts.size), ts.call("lane_width")])
		if ts.mouse_filter != Control.MOUSE_FILTER_STOP:
			m.append("the strip must catch mouse and touch")
		made[0].free()
	return _done(m)


static func _t_sizes_from_tuning() -> Dictionary:
	var m: Array = []
	for h in [720, 864, 1080]:
		var made := _make(h)
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var ts: Control = made[1]
		ts.call("set_snapshot", _snap([_entry(1)], [_entry(2, "wisdom", "clean", "loose")], 4))
		var want: int = _TUNING.bead_size("sanctum", h)
		if ts.call("bead_size") != want:
			m.append("%d high: string bead %d, tuning %d" % [h, ts.call("bead_size"), want])
		for item in ts.call("rows"):
			if item.bead_size() != want or absf(item.size.x - _TUNING.bubble_width_share * want) > 0.01:
				m.append("%d high: item size %s for bead %d" % [h, str(item.size), want])
				break
		made[0].free()
	var made2 := _make(720)
	var ts2: Control = made2[1]
	ts2.call("set_snapshot", _snap([_entry(1)], [], 4))
	var small_h: float = ts2.custom_minimum_size.y
	ts2.call("set_logical_height", 1080)
	if ts2.call("bead_size") != _TUNING.bead_size("sanctum", 1080) or ts2.custom_minimum_size.y <= small_h:
		m.append("a height change must recompute the sizes")
	made2[0].free()
	return _done(m)


static func _t_physics_ready() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: Control = made[1]
	ts.call("set_snapshot", _snap([_entry(1), _entry(2)], [_entry(7, "wisdom", "clean", "loose")], 4))
	var rows: Array = ts.call("rows")
	var rest: PackedVector2Array = ts.call("layout_positions")
	if rest.size() != rows.size() + 2:
		m.append("expected %d points, got %d" % [rows.size() + 2, rest.size()])
	for p in rest:
		if not is_equal_approx(p.x, rest[0].x):
			m.append("the resting hang must be straight and vertical")
			break
	var rope := ts.find_child("Rope", true, false) as Line2D
	var tassel := ts.find_child("Tassel", true, false) as Sprite2D
	var pin := ts.find_child("Pin", true, false) as Control
	if rope.points != rest:
		m.append("the rope does not follow the resting array")
	var moved := PackedVector2Array()
	for i in rest.size():
		moved.append(rest[i] + Vector2(3.0 * i, 2.0 * i))
	ts.call("apply_positions", moved)
	if rope.points != moved:
		m.append("rope ignored the custom array")
	for i in rows.size():
		var want: Vector2 = moved[i + 1] - rows[i].size * 0.5
		if not rows[i].position.is_equal_approx(want):
			m.append("bead %d at %s, wanted %s" % [i, str(rows[i].position), str(want)])
	if not pin.position.is_equal_approx(moved[0] - pin.size * 0.5):
		m.append("pin ignored the array")
	var tassel_before := tassel.position
	if absf(tassel.position.x - moved[moved.size() - 1].x) > 0.01:
		m.append("tassel did not follow the last point")
	var bad := PackedVector2Array([Vector2.ZERO])
	ts.call("apply_positions", bad)
	if rope.points != moved or tassel.position != tassel_before:
		m.append("a wrong-size array must be refused")
	made[0].free()
	return _done(m)


static func _t_no_random_or_motion_calls() -> Dictionary:
	var m: Array = []
	for path in _SOURCES:
		var src := FileAccess.get_file_as_string(path)
		if src.is_empty():
			m.append("cannot read %s" % path)
			continue
		for banned in _BANNED:
			if banned in src:
				m.append("%s contains %s" % [path, banned])
	return _done(m)


static func _sanctum_in_viewport() -> Array:
	var host := _host()
	if host == null:
		return []
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	host.add_child(vp)
	var sanctum: Control = _SANCTUM_SCENE.instantiate()
	vp.add_child(sanctum)
	sanctum.call("set_snapshot", {
		"type": "flow.sanctum", "meta": { "t": 1 },
		"data": { "thread_held": [_entry(1)], "thread_loose": [], "thread_reserve_cap": 4, "echo_detail_roster": [] },
		"actions": { "nav.weaving_rite": { "type": "weave.enter_rite", "label": "Weaving", "slot": "nav.weaving_rite", "disabled": false } },
	})
	return [vp, sanctum]


static func _t_hidden_in_placement_mode() -> Dictionary:
	var m: Array = []
	var made := _sanctum_in_viewport()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var sanctum: Control = made[1]
	var ts := sanctum.find_child("ThreadString", true, false) as Control
	if ts == null or not ts.visible:
		m.append("the string must show on the Sanctum")
	sanctum.call("show_placement_bar", "granary")
	if ts.visible:
		m.append("the string must hide in placement mode")
	sanctum.call("hide_placement_bar")
	if not ts.visible:
		m.append("the string must come back after placement mode")
	made[0].free()
	return _done(m)


static func _t_tap_emits_even_when_marked_disabled() -> Dictionary:
	var m: Array = []
	var made := _sanctum_in_viewport()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var sanctum: Control = made[1]
	var ts := sanctum.find_child("ThreadString", true, false) as Control
	var got: Array = []
	sanctum.connect("thread_zoom_requested", func(a: Dictionary) -> void: got.append(a))
	_click(ts, Vector2(ts.size.x * 0.5, 20.0))
	if got.size() != 1 or str(got[0].get("type", "")) != "weave.enter_rite":
		m.append("a strip tap should emit weave.enter_rite once, got %s" % str(got))
	_click(ts, Vector2(ts.size.x * 0.5, ts.size.y - 2.0))
	if got.size() != 1:
		m.append("the tassel must stay inert")
	var snap := _snap([_entry(1)], [], 4, true)
	ts.call("set_snapshot", snap)
	_click(ts, Vector2(ts.size.x * 0.5, 20.0))
	if got.size() != 2 or got[1].has("disabled"):
		m.append("D-51: a tap must route even when the action is marked disabled (no held Threads), without the flag: %s" % str(got))
	if not ts.call("tap_enabled"):
		m.append("tap_enabled must not follow the disabled flag")
	ts.call("set_snapshot", { "type": "flow.sanctum", "data": {}, "actions": {} })
	if ts.call("tap_enabled"):
		m.append("tap_enabled must be false without an action")
	made[0].free()
	return _done(m)


static func _t_missing_keys_are_safe() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: Control = made[1]
	ts.call("set_snapshot", {})
	if ts.call("rows").size() != 0:
		m.append("an empty snapshot must draw no beads")
	if ts.call("layout_positions").size() != 2:
		m.append("an empty string still has a pin and a tassel point")
	ts.call("set_snapshot", { "data": { "thread_held": [_entry(1)], "thread_loose": "bad", "thread_reserve_cap": "x" }, "actions": [] })
	if ts.call("rows").size() != 1:
		m.append("one good held entry should give one row, got %d" % ts.call("rows").size())
	if ts.call("tap_enabled"):
		m.append("no action means no tap")
	made[0].free()
	return _done(m)


## The art is drawn far below its authored size, so every art node uses the mipmaps.
static func _t_mipmap_filter() -> Dictionary:
	var m: Array = []
	var item := _ITEM_SCENE.instantiate()
	var str_node := _STRING_SCENE.instantiate()
	var want := CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var nodes: Array = item.find_children("*", "Sprite2D", true, false)
	if nodes.is_empty():
		m.append("ThreadSlotItem has no Sprite2D nodes")
	nodes.append(str_node.get_node("%Tassel"))
	nodes.append(str_node.get_node("%Rope"))
	for n in nodes:
		if (n as CanvasItem).texture_filter != want:
			m.append("%s texture_filter is %d" % [n.name, (n as CanvasItem).texture_filter])
	item.free()
	str_node.free()
	return _done(m)


# ---- Weave mode: ThreadString and the Weaving Rite screen ----

static func _weave_snap(held: Array, loose: Array, cap: int, selected_id := "", begin_disabled := false) -> Dictionary:
	return {
		"type": "flow.weaving_rite",
		"data": { "phase": "select", "thread_reserve": held, "thread_loose": loose, "thread_reserve_cap": cap,
				"selected_thread_id": selected_id, "selected_echo": { "name": "Akua", "standing": 1 } },
		"actions": { "cta.begin_rite": { "type": "weave.begin_rite", "label": "Begin Rite", "disabled": begin_disabled } },
	}


## Returns [viewport, ThreadString in weave mode]. The caller frees the viewport.
static func _make_weave(window: Vector2i) -> Array:
	var host := _host()
	if host == null:
		return []
	var vp := SubViewport.new()
	vp.size = window
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	host.add_child(vp)
	var ts: Control = _STRING_SCENE.instantiate()
	ts.set("mode", "weave")
	vp.add_child(ts)
	ts.call("set_window", window)
	return [vp, ts]


## Returns [viewport, screen]. The caller frees the viewport.
static func _make_weave_screen(window: Vector2i) -> Array:
	var host := _host()
	if host == null:
		return []
	var vp := SubViewport.new()
	vp.size = window
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	host.add_child(vp)
	var screen: Control = _WEAVE_SCREEN_SCENE.instantiate()
	vp.add_child(screen)
	screen.call("set_layout", { "profile": &"standard", "safe_insets": Vector4.ZERO, "logical_size": Vector2(window) })
	return [vp, screen]


static func _t_weave_sizes() -> Dictionary:
	var m: Array = []
	# Share of logical height: 16 percent, floor 56, cap 160 (D-53). There is no compact size.
	var cases := [[Vector2i(1280, 720), 115, "weave"], [Vector2i(1536, 864), 138, "weave"], [Vector2i(1920, 1080), 160, "weave"],
			[Vector2i(960, 540), 86, "weave"], [Vector2i(1280, 640), 102, "weave"], [Vector2i(1100, 900), 144, "weave"]]
	for c in cases:
		var made := _make_weave(c[0])
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var got: int = made[1].call("bead_size")
		if got != c[1]:
			m.append("%s: bead %d, wanted %d (%s)" % [str(c[0]), got, c[1], c[2]])
		if got < _TUNING.weave_floor:
			m.append("%s: bead %d is under the floor" % [str(c[0]), got])
		made[0].free()
	return _done(m)


static func _t_weave_rows_and_real_cap() -> Dictionary:
	var m: Array = []
	var made := _make_weave(Vector2i(1280, 720))
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: Control = made[1]
	for cap in [3, 6, 9]:
		var held: Array = [_entry(1), _entry(2)]
		var loose: Array = []
		for j in 9:
			loose.append(_entry(20 + j, "truth", "broken"))
		ts.call("set_snapshot", _weave_snap(held, loose, cap))
		var states := _states(ts)
		var expect: Array = ["held", "held"]
		for i in cap - 2:
			expect.append("empty")
		for j in 9:
			expect.append("loose")
		if states != expect:
			m.append("cap %d: rows %s" % [cap, str(states)])
		if ts.call("hidden_loose_count") != 0:
			m.append("weave mode must show every loose ball")
	# Held beads read thread_reserve, not thread_held.
	ts.call("set_snapshot", { "data": { "thread_held": [_entry(1)], "thread_reserve": [], "thread_loose": [], "thread_reserve_cap": 0 } })
	if not ts.call("rows").is_empty():
		m.append("weave mode must not read thread_held")
	made[0].free()
	return _done(m)


static func _t_weave_bead_press() -> Dictionary:
	var m: Array = []
	var made := _make_weave(Vector2i(1280, 720))
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: Control = made[1]
	var got: Array = []
	ts.connect("bead_pressed", func(key: int, state: StringName) -> void: got.append([key, String(state)]))
	var actions: Array = []
	ts.connect("action_requested", func(a: Dictionary) -> void: actions.append(a))
	ts.call("set_snapshot", _weave_snap([_entry(4), _entry(7)], [_entry(12, "truth", "clean", "loose")], 3))
	for key in [7, 12]:
		var r: Rect2 = ts.call("hit_rect", key)
		_click(ts, r.get_center())
	if got != [[7, "held"], [12, "loose"]]:
		m.append("presses gave %s" % str(got))
	var empty_row: Control = ts.call("rows")[2]
	_click(ts, empty_row.position + empty_row.size * 0.5)
	_click(ts, Vector2(ts.size.x * 0.5, ts.custom_minimum_size.y - 2.0))
	if got.size() != 2:
		m.append("an empty slot or the tassel must not press: %s" % str(got))
	if not actions.is_empty():
		m.append("weave mode must not emit a tap action")
	made[0].free()
	return _done(m)


static func _t_weave_hit_targets() -> Dictionary:
	var m: Array = []
	for window in [Vector2i(1280, 720), Vector2i(960, 540), Vector2i(1920, 1080)]:
		var made := _make_weave(window)
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var ts: Control = made[1]
		ts.call("set_snapshot", _weave_snap([_entry(1), _entry(2)], [_entry(3, "truth", "clean", "loose"), _entry(4, "truth", "clean", "loose")], 2))
		var bead: int = ts.call("bead_size")
		var lane: int = ts.call("lane_width")
		if lane < 48:
			m.append("%s: lane is %d, under 48" % [str(window), lane])
		for kind in ["weave_held", "weave_loose"]:
			var pitch: float = _TUNING.pitch(kind, bead)
			if pitch < 48.0:
				m.append("%s: %s pitch is %s, under 48" % [str(window), kind, str(pitch)])
		var bounds := Rect2(Vector2.ZERO, ts.size)
		for key in [1, 2, 3, 4]:
			var r: Rect2 = ts.call("hit_rect", key)
			if r.size.x < 48.0 or r.size.y < 48.0:
				m.append("%s: target for %d is %s, under 48" % [str(window), key, str(r.size)])
			if not bounds.encloses(r):
				m.append("%s: target for %d is %s, outside %s" % [str(window), key, str(r), str(bounds)])
		var a: Rect2 = ts.call("hit_rect", 3)
		var b: Rect2 = ts.call("hit_rect", 4)
		if a.end.y > b.position.y + 0.5:
			m.append("%s: loose targets overlap" % str(window))
		made[0].free()
	return _done(m)


static func _t_weave_screen_select_held() -> Dictionary:
	var m: Array = []
	var made := _make_weave_screen(Vector2i(1280, 720))
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	var ts := screen.find_child("ThreadString", true, false) as ThreadString
	var begin := screen.find_child("BeginRiteButton", true, false) as Button
	var sent: Array = []
	screen.connect("action_requested", func(a: Dictionary) -> void: sent.append(a))
	var held: Array = [_entry(4, "courage", "clean", "", "id.first"), _entry(7, "truth", "compromised", "", "id.second")]
	screen.call("set_snapshot", _weave_snap(held, [], 4))
	_click(ts, ts.hit_rect(7).get_center())
	if sent.size() != 1 or sent[0] != { "type": "weave.select_thread", "thread_id": "id.second" }:
		m.append("a held press must send weave.select_thread, got %s" % str(sent))
	screen.call("set_snapshot", _weave_snap(held, [], 4, "id.second"))
	if ts.row_for(7).marker() != ThreadSlotItem.MARK_SELECTED:
		m.append("the selected held bead has no selected marker")
	if ts.row_for(4).marker() != ThreadSlotItem.MARK_NONE:
		m.append("an unselected bead has a marker")
	if begin.disabled:
		m.append("Begin must be enabled for a held selection")
	var tag := ts.find_child("NameTag", true, false) as Label
	if not tag.visible or tag.text.find("Truth") < 0:
		m.append("the name tag must show the selected virtue in words")
	made[0].free()
	return _done(m)


static func _t_weave_screen_inspect_loose() -> Dictionary:
	var m: Array = []
	var made := _make_weave_screen(Vector2i(1280, 720))
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	var ts := screen.find_child("ThreadString", true, false) as ThreadString
	var begin := screen.find_child("BeginRiteButton", true, false) as Button
	var sent: Array = []
	screen.connect("action_requested", func(a: Dictionary) -> void: sent.append(a))
	screen.call("set_snapshot", _weave_snap([_entry(4, "courage", "clean", "", "id.held")], [_entry(9, "truth", "broken", "loose", "id.loose")], 2, "id.held"))
	if begin.disabled:
		m.append("fixture: Begin should start enabled")
	_click(ts, ts.hit_rect(9).get_center())
	if not sent.is_empty():
		m.append("inspecting a loose Thread must send nothing, got %s" % str(sent))
	if ts.row_for(9).marker() != ThreadSlotItem.MARK_INSPECTED:
		m.append("the loose bead has no inspected marker")
	if ts.row_for(4).marker() != ThreadSlotItem.MARK_NONE:
		m.append("the held selection must clear on screen while a loose Thread is inspected")
	if not begin.disabled:
		m.append("Begin must be disabled for a loose selection")
	var tag := ts.find_child("NameTag", true, false) as Label
	if not tag.visible or tag.text.find(WeavingRiteScreen.LOOSE_REASON) < 0:
		m.append("the tag must show the loose reason, got '%s'" % tag.text)
	if ts.row_for(9).modulate != Color(1, 1, 1, 1):
		m.append("loose balls must stay in full colour")
	_click(ts, ts.hit_rect(9).get_center())
	if ts.row_for(9).marker() != ThreadSlotItem.MARK_NONE or tag.text.find(WeavingRiteScreen.LOOSE_REASON) >= 0:
		m.append("a second press must end the inspection")
	if ts.row_for(4).marker() != ThreadSlotItem.MARK_SELECTED or begin.disabled:
		m.append("ending the inspection must bring back the server's held selection and Begin")
	_click(ts, ts.hit_rect(9).get_center())
	_click(ts, ts.hit_rect(4).get_center())
	if sent.size() != 1 or str(sent[0].get("thread_id", "")) != "id.held" or begin.disabled:
		m.append("pressing a held bead after an inspection must select it and enable Begin: %s" % str(sent))
	# The inspected loose Thread leaves: the mark clears.
	_click(ts, ts.hit_rect(9).get_center())
	screen.call("set_snapshot", _weave_snap([_entry(4, "courage", "clean", "", "id.held")], [], 2, "id.held"))
	if begin.disabled:
		m.append("Begin must come back when the inspected Thread is gone")
	made[0].free()
	return _done(m)


static func _t_weave_screen_no_ids_and_no_old_rows() -> Dictionary:
	var m: Array = []
	var made := _make_weave_screen(Vector2i(1280, 720))
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	var ts := screen.find_child("ThreadString", true, false) as ThreadString
	screen.call("set_snapshot", _weave_snap([_entry(4, "courage", "clean", "", "id.secret")], [_entry(31337, "truth", "broken", "loose", "id.loose")], 2, "id.secret"))
	_click(ts, ts.hit_rect(31337).get_center())
	var texts: Array = []
	_collect_text(screen, texts)
	for t in texts:
		if str(t).find("id.") >= 0 or str(t).find("31337") >= 0 or str(t).find("thread.") >= 0:
			m.append("player text carries an id or seq: %s" % str(t))
	for gone in ["ThreadRow1", "ThreadRow6", "ThreadCard1", "ThreadCard6", "ThreadCardGrid", "ThreadReserveList", "ThreadSelectButton1"]:
		if screen.find_child(gone, true, false) != null:
			m.append("old literal node %s is still in the scene" % gone)
	made[0].free()
	return _done(m)


# ---- Weaving Rite, order-free picks (D-52) ----

## A rite snapshot as FlowWeavingRiteState builds it: `select` until both are picked, then `invitation`.
## begin_disabled is set the way core sets it: only `invitation` enables Begin.
static func _rite_snap(echo_id := "", thread_id := "", held := [], loose := [], count := 3) -> Dictionary:
	var candidates: Array = []
	for i in count:
		candidates.append({ "id": "echo.secret.%d" % i, "name": ["Akua", "Kweku", "Yaw", "Esi", "Kofi", "Ama", "Kojo", "Abena"][i], "standing": 1 + i, "calling": "okofor", "calling_origin": "uncalled" })
	var phase := "invitation" if echo_id != "" and thread_id != "" else "select"
	var echo: Dictionary = {}
	if echo_id != "":
		echo = { "id": echo_id, "name": "Kweku", "standing": 2, "calling_origin": "uncalled" }
	return {
		"type": "flow.weaving_rite",
		"data": { "phase": phase, "thread_reserve": held, "thread_loose": loose, "thread_reserve_cap": 6, "selected_thread_id": thread_id,
				"selected_echo": echo, "echo_candidates": candidates, "invitation_lines": ["[WORKING] one"] if phase == "invitation" else [] },
		"actions": { "cta.begin_rite": { "type": "weave.begin_rite", "label": "Begin Rite", "disabled": phase != "invitation" } },
	}


# ---- The rite preview (D-162) ----

## data.fallout_preview[id] in the producer's shape, with the producer's words.
static func _preview(names: Array, more: int) -> Dictionary:
	var words := BondService.rite_fallout_words()
	var rows: Array = []
	for i in names.size():
		var effect: String = "unsettled" if i == 1 else "strain"
		rows.append({ "echo_id": "o%d" % i, "name": names[i], "tier": 1, "tier_name": BondService.TIER_NAMES[[8, 1, 6, 7][i % 4]],
				"bond_type": ["friend", "rival", "neutral", "friend"][i % 4], "effect": effect, "effect_text": words[effect] })
	var out := { "title": words["title"], "title_note": words["title_note"], "heading": words["heading"], "note": words["note"], "rows": rows, "more": more }
	if more > 0:
		out["more_text"] = str(words["more"]) % more
	return out


static func _fallout_snap(echo_id: String, echo_name: String, previews: Dictionary, count := 3) -> Dictionary:
	var held: Array = [_entry(1, "courage", "clean", "", "id.a")]
	var snap := _rite_snap(echo_id, "id.a", held, [], count)
	snap["data"]["selected_echo"]["name"] = echo_name
	snap["data"]["fallout_preview"] = previews
	return snap


static func _t_weave_fallout_follows_echo() -> Dictionary:
	var made := _make_weave_screen(Vector2i(1280, 720))
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	var previews := { "echo.secret.0": _preview(["Sena", "Kofi"], 0), "echo.secret.1": _preview(["Yaa"], 2) }
	var column := screen.find_child("FalloutScroll", true, false) as KeyboardScroll
	var box := screen.find_child("FalloutBox", true, false) as RiteFalloutBox
	var m: Array = []
	for pick in [["echo.secret.0", "Efua"], ["echo.secret.1", "Ama"]]:
		var want: Dictionary = previews[pick[0]]
		screen.call("set_snapshot", _fallout_snap(pick[0], pick[1], previews))
		var rows := box.rows()
		if not column.visible or rows.size() != (want["rows"] as Array).size() or box.accessibility_live != 1:
			m.append("%s: shown %s, %d rows, live %d" % [pick[1], column.visible, rows.size(), box.accessibility_live])
			break
		var said: Array = [want["title"], want["title_note"], pick[1], want["heading"], want["note"], want.get("more_text", "")]
		for i in rows.size():
			var row: Dictionary = want["rows"][i]
			var line := rows[i] as RiteFalloutRow
			var tier := line.find_child("RowTier", true, false) as Label
			said.append_array([row["name"], row["tier_name"], row["effect_text"]])
			if line.spoken() != "%s, %s, %s" % [row["name"], row["tier_name"], row["effect_text"]] \
					or (line.find_child("RowInitials", true, false) as InitialsBox).initials() != str(row["name"]).substr(0, 2).to_upper() \
					or not tier.get_theme_color("font_color").is_equal_approx(BondRow.word_colour(row["bond_type"])):
				m.append("%s row %d: %s" % [pick[1], i, line.spoken()])
		for text: String in said:
			if text != "" and not box.accessibility_name.contains(text):
				m.append("%s: the accessible name lacks '%s'" % [pick[1], text])
		if (box.find_child("ChosenName", true, false) as Label).text != pick[1] or (box.find_child("FalloutMore", true, false) as Label).visible != want.has("more_text"):
			m.append("%s: heading or more line" % pick[1])
	var style := box.get_theme_stylebox("panel") as StyleBoxFlat
	if style == null or style.border_width_left < 1 or style.border_color.a < 1.0:
		m.append("the box needs a solid border")
	screen.call("set_snapshot", _fallout_snap("echo.secret.0", "Efua", previews))
	if box.mouse_filter != Control.MOUSE_FILTER_PASS or not EchoPopoverUITests._drag_blockers(column).is_empty():
		m.append("a finger drag must reach the column: %s" % str(EchoPopoverUITests._drag_blockers(column)))
	var aftermath := _fallout_snap("echo.secret.0", "Efua", previews)
	aftermath["data"]["phase"] = "aftermath"
	for case in [["no data for this Echo", _fallout_snap("echo.secret.2", "Yaw", previews)], ["no key", _rite_snap("echo.secret.0", "id.a")], ["after the rite began", aftermath]]:
		screen.call("set_snapshot", _fallout_snap("echo.secret.0", "Efua", previews))
		screen.call("set_snapshot", case[1])
		_force_layout(screen)
		var left := screen.find_child("ContentScroll", true, false) as Control
		if column.visible or not is_equal_approx(left.size.x, (left.get_parent() as Control).size.x):
			m.append("%s: no box and no empty space (shown %s, width %.0f)" % [case[0], column.visible, left.size.x])
	made[0].free()
	return _done(m)


static func _t_weave_fallout_fits() -> Dictionary:
	var m: Array = []
	for window: Vector2i in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		var made := _make_weave_screen(window)
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var screen: Control = made[1]
		var long := SanctumLayoutTests.widest_name(screen.find_child("EchoPickerLabel1", true, false) as Label)
		var snap := _fallout_snap("echo.secret.0", long, { "echo.secret.0": _preview([long, "Kwabena Ofori-Atta", "Emmanuel Agyapong", "Akosua Frimpomaa"], 3) }, 6)
		for c: Dictionary in snap["data"]["echo_candidates"]:
			c["name"] = long
		screen.call("set_snapshot", snap)
		_force_layout(screen)
		var tag := "%s: " % str(window)
		var card := (screen.find_child("RootPanel", true, false) as Control).get_global_rect()
		var lane := (screen.find_child("ThreadLane", true, false) as Control).get_global_rect()
		var column := screen.find_child("FalloutScroll", true, false) as KeyboardScroll
		var box := screen.find_child("FalloutBox", true, false) as RiteFalloutBox
		var area := column.get_global_rect()
		var body := (column.get_parent() as Control).size.x
		if card.end.x > lane.position.x + 0.5 or card.position.y < 0.0 or card.end.y > window.y:
			m.append(tag + "the card leaves its place: %s, lane at %.0f" % [str(card), lane.position.x])
		for name in ["BackButton", "BeginRiteButton"]:
			var button := screen.find_child(name, true, false) as Control
			if not button.is_visible_in_tree() or not card.grow(0.5).encloses(button.get_global_rect()):
				m.append(tag + "%s is not in the card: %s" % [name, str(button.get_global_rect())])
		if area.size.x < 240.0 or area.size.x > 560.0 or area.size.x > body * 0.5 + 0.5 or not card.grow(0.5).encloses(area):
			m.append(tag + "column %s in a body %.0f wide" % [str(area), body])
		for label: Label in box.find_children("*", "Label", true, false) + box.rows().map(func(r: Node) -> Array: return r.find_children("*", "Label", true, false)).reduce(func(a: Array, b: Array) -> Array: return a + b, []):
			if not label.is_visible_in_tree():
				continue
			var rect := label.get_global_rect()
			if label.get_theme_font_size("font_size") < 14 or rect.position.x < area.position.x - 0.5 or rect.end.x > area.end.x + 0.5 \
					or label.get_visible_line_count() < label.get_line_count():
				m.append(tag + "'%s' is small or cut: %s in %s" % [label.text, str(rect), str(area)])
		if box.size.y > column.size.y + 0.5 and column.focus_mode != Control.FOCUS_ALL:
			m.append(tag + "a box taller than its column must scroll by keyboard")
		for i in 6:
			var picker := screen.find_child("EchoPickerLabel%d" % (i + 1), true, false) as Label
			for word in picker.text.split(" "):
				if picker.size.x < picker.get_theme_font("font").get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, picker.get_theme_font_size("font_size")).x:
					m.append(tag + "picker %d breaks the word %s in %.0f" % [i + 1, word, picker.size.x])
		made[0].free()
	return _done(m)


static func _t_weave_fallout_hides_on_loose_inspect() -> Dictionary:
	var made := _make_weave_screen(Vector2i(1280, 720))
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	var snap := _fallout_snap("echo.secret.0", "Efua", { "echo.secret.0": _preview(["Sena"], 0) })
	snap["data"]["thread_loose"] = [_entry(9, "truth", "broken", "loose", "")]
	screen.call("set_snapshot", snap)
	var column := screen.find_child("FalloutScroll", true, false) as Control
	var line := screen.find_child("CandidateName1", true, false) as Label
	var before := [line.text, line.is_visible_in_tree()]
	var m: Array = []
	# Press the loose Thread, then press it again.
	for want: bool in [false, true]:
		screen.call("_on_thread_bead_pressed", 9, ThreadSlotItem.STATE_LOOSE)
		if column.visible != want or [line.text, line.is_visible_in_tree()] != before:
			m.append("after the press: box %s (want %s), invitation line %s" % [column.visible, want, line.text])
	made[0].free()
	return _done(m)


## Sizes are shares of the height with floor and cap; the level word and the effect each start at one x in every row.
static func _t_weave_fallout_sizes_and_columns() -> Dictionary:
	var m: Array = []
	# [window, name px, text px, initials side]
	for case in [[Vector2i(960, 540), 14, 14, 28.0], [Vector2i(1280, 720), 16, 14, 32.0], [Vector2i(1920, 1080), 24, 21, 48.0]]:
		var made := _make_weave_screen(case[0])
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var screen: Control = made[1]
		screen.call("set_snapshot", _fallout_snap("echo.secret.0", "Efua", { "echo.secret.0": _preview(["Sena", "Kwabena Ofori-Atta", "Yaa"], 0) }))
		_force_layout(screen)
		var box := screen.find_child("FalloutBox", true, false) as RiteFalloutBox
		var tier_x: Array = []
		var effect_x: Array = []
		for row: RiteFalloutRow in box.rows():
			var row_name := row.find_child("RowName", true, false) as Label
			var tier := row.find_child("RowTier", true, false) as Label
			var effect := row.find_child("RowEffect", true, false) as Label
			var initials := row.find_child("RowInitials", true, false) as Control
			var got := [row_name.get_theme_font_size("font_size"), tier.get_theme_font_size("font_size"), effect.get_theme_font_size("font_size"), initials.custom_minimum_size.x]
			if got != [case[1], case[2], case[2], case[3]]:
				m.append("%s: sizes %s" % [str(case[0]), str(got)])
			tier_x.append(roundi(tier.global_position.x))
			effect_x.append(roundi(effect.global_position.x))
		if tier_x.count(tier_x[0]) != 3 or effect_x.count(effect_x[0]) != 3 or effect_x[0] <= tier_x[0]:
			m.append("%s: columns at %s and %s" % [str(case[0]), str(tier_x), str(effect_x)])
		made[0].free()
	return _done(m)


## An Echo the chosen one has not met has no tier keys (D-190). Mutations: keep the tier label shown when no row has a word
## (a gap); hide it on each unmet row (mixed effects leave the column); join spoken() with all three parts (", ,") -> red.
static func _t_weave_fallout_unmet_rows() -> Dictionary:
	var m: Array = []
	for size: Vector2i in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		for unmet: Array in [[1], [0, 1, 2]]:
			var made := _make_weave_screen(size)
			if made.is_empty():
				return { "ok": false, "error": "fixture host missing" }
			var screen: Control = made[1]
			var preview := _preview(["Sena", "Kofi", "Yaa"], 0)
			for i: int in unmet:
				for key: String in ["tier", "tier_name", "bond_type"]:
					(preview["rows"][i] as Dictionary).erase(key)
			screen.call("set_snapshot", _fallout_snap("echo.secret.0", "Efua", { "echo.secret.0": preview }))
			_force_layout(screen)
			var box := screen.find_child("FalloutBox", true, false) as RiteFalloutBox
			# The screen's own width first, then a column so narrow that the rows stack.
			for stacked: bool in [false, true]:
				if stacked:
					box.fit(float(size.y), 200.0)
					# Sort the box only: a resize of the screen would give it the screen's width again.
					for pass_index in 3:
						box.propagate_notification(Container.NOTIFICATION_SORT_CHILDREN)
				var where := "%s unmet %s stacked %s" % [str(size), str(unmet), str(stacked)]
				var effect_x: Array = []
				for row: RiteFalloutRow in box.rows():
					var effect := row.find_child("RowEffect", true, false) as Label
					effect_x.append(roundi(effect.global_position.x))
					if stacked and not (row.find_child("RowText", true, false) as BoxContainer).vertical:
						m.append("%s: the row did not stack" % where)
					var tier := row.find_child("RowTier", true, false) as Label
					if unmet.size() == 3:
						# Stacked, the effect starts under the name; else at the start of the marks.
						var start := row.find_child("RowName", true, false) as Control if stacked else effect.get_parent_control()
						var want_x := start.global_position.x
						if tier.visible or absf(effect.global_position.x - want_x) > 0.5:
							m.append("%s: a gap before the effect at %s, want %s" % [where, str(effect.global_position.x), str(want_x)])
				if effect_x.count(effect_x[0]) != 3:
					m.append("%s: effects at %s" % [where, str(effect_x)])
			var kofi := box.rows()[1] as RiteFalloutRow
			var said := "Kofi, %s" % preview["rows"][1]["effect_text"]
			if kofi.spoken() != said or not box.accessibility_name.contains(said) or box.accessibility_name.contains(", ,"):
				m.append("%s: spoken '%s' in '%s'" % [str(size), kofi.spoken(), box.accessibility_name])
			made[0].free()
	return _done(m)


static func _picker_buttons(screen: Node) -> Array:
	return [screen.find_child("EchoPickerButton1", true, false), screen.find_child("EchoPickerButton2", true, false), screen.find_child("EchoPickerButton3", true, false)]


static func _t_weave_select_shows_picker_and_string() -> Dictionary:
	var m: Array = []
	var made := _make_weave_screen(Vector2i(1280, 720))
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	var ts := screen.find_child("ThreadString", true, false) as ThreadString
	var picker := screen.find_child("EchoPickerSection", true, false) as Control
	var grid := screen.find_child("ContentArea", true, false) as GridContainer
	var held: Array = [_entry(1, "courage", "clean", "", "id.a"), _entry(2, "truth", "clean", "", "id.b")]
	for case in [["select, nothing picked", _rite_snap("", "", held)], ["select, Echo only", _rite_snap("echo.secret.1", "", held)],
			["select, Thread only", _rite_snap("", "id.a", held)], ["invitation", _rite_snap("echo.secret.1", "id.a", held)]]:
		screen.call("set_snapshot", case[1])
		if not picker.visible or not ts.is_visible_in_tree():
			m.append("%s: the Echo list and the Thread string must both show" % case[0])
		if ts.rows().size() != 6:
			m.append("%s: the string has %d rows, wanted the 6 cap slots" % [case[0], ts.rows().size()])
		if not (screen.find_child("EchoPickerRow3", true, false) as Control).visible:
			m.append("%s: all 3 Echoes must be listed" % case[0])
		if grid.columns != 1:
			m.append("%s: the card has one column (the rope is in the lane), got %d" % [case[0], grid.columns])
	screen.call("set_snapshot", _rite_snap("echo.secret.1", "id.a", held))
	if not (screen.find_child("CandidateRow1", true, false) as Control).visible:
		m.append("invitation: the invitation card must show under the list")
	screen.call("set_snapshot", _rite_snap("", "", held))
	if (screen.find_child("CandidateRow1", true, false) as Control).visible:
		m.append("select: the invitation card must stay hidden")
	made[0].free()
	return _done(m)


static func _t_weave_picker_marks_chosen_echo() -> Dictionary:
	var m: Array = []
	var made := _make_weave_screen(Vector2i(1280, 720))
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	var held: Array = [_entry(1, "courage", "clean", "", "id.a")]
	for snap in [_rite_snap("echo.secret.1", "", held), _rite_snap("echo.secret.1", "id.a", held)]:
		screen.call("set_snapshot", snap)
		var buttons := _picker_buttons(screen)
		for i in 3:
			var label := screen.find_child("EchoPickerLabel%d" % (i + 1), true, false) as Label
			var chosen := i == 1
			# The mark is a shape and a word, never colour alone.
			if label.text.begins_with(WeavingRiteScreen.CHOSEN_MARK) != chosen:
				m.append("%s: row %d mark wrong ('%s')" % [snap["data"]["phase"], i + 1, label.text])
			if (buttons[i] as Button).text != (WeavingRiteScreen.CHOSEN_BUTTON if chosen else "Choose"):
				m.append("%s: row %d button text '%s'" % [snap["data"]["phase"], i + 1, (buttons[i] as Button).text])
			if label.text.find("echo.secret") >= 0:
				m.append("an Echo id is on screen")
	screen.call("set_snapshot", _rite_snap("", "", held))
	for i in 3:
		if (screen.find_child("EchoPickerLabel%d" % (i + 1), true, false) as Label).text.begins_with(WeavingRiteScreen.CHOSEN_MARK):
			m.append("nothing picked: row %d must not be marked" % (i + 1))
	made[0].free()
	return _done(m)


static func _t_weave_begin_needs_both_picks() -> Dictionary:
	var m: Array = []
	var made := _make_weave_screen(Vector2i(1280, 720))
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	var begin := screen.find_child("BeginRiteButton", true, false) as Button
	var held: Array = [_entry(1, "courage", "clean", "", "id.a")]
	var sent: Array = []
	screen.connect("action_requested", func(a: Dictionary) -> void: sent.append(a))
	for case in [["nothing", "", "", true], ["Echo only", "echo.secret.1", "", true], ["Thread only", "", "id.a", true], ["both", "echo.secret.1", "id.a", false]]:
		screen.call("set_snapshot", _rite_snap(case[1], case[2], held))
		if begin.disabled != case[3]:
			m.append("%s: Begin disabled is %s, wanted %s" % [case[0], str(begin.disabled), str(case[3])])
	begin.pressed.emit()
	if sent.size() != 1 or str(sent[0].get("type", "")) != "weave.begin_rite":
		m.append("Begin with both picked must send weave.begin_rite once, got %s" % str(sent))
	made[0].free()
	return _done(m)


static func _t_weave_echo_press_sends_pick_echo_in_select_and_invitation() -> Dictionary:
	var m: Array = []
	var made := _make_weave_screen(Vector2i(1280, 720))
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	var held: Array = [_entry(1, "courage", "clean", "", "id.a")]
	var sent: Array = []
	screen.connect("action_requested", func(a: Dictionary) -> void: sent.append(a))
	for case in [["select", _rite_snap("", "", held)], ["invitation", _rite_snap("echo.secret.1", "id.a", held)]]:
		sent.clear()
		screen.call("set_snapshot", case[1])
		_picker_buttons(screen)[2].pressed.emit()
		if sent != [{ "type": "weave.pick_echo", "echo_id": "echo.secret.2" }]:
			m.append("%s: an Echo press must send weave.pick_echo for that Echo, got %s" % [case[0], str(sent)])
	made[0].free()
	return _done(m)


static func _t_weave_echo_press_clears_loose_inspect() -> Dictionary:
	var m: Array = []
	var made := _make_weave_screen(Vector2i(1280, 720))
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	var ts := screen.find_child("ThreadString", true, false) as ThreadString
	var held: Array = [_entry(4, "courage", "clean", "", "id.held")]
	var loose: Array = [_entry(9, "truth", "broken", "loose", "id.loose")]
	var snap := _rite_snap("echo.secret.1", "id.held", held, loose)
	screen.call("set_snapshot", snap)
	_click(ts, ts.hit_rect(9).get_center())
	if ts.row_for(9).marker() != ThreadSlotItem.MARK_INSPECTED:
		m.append("fixture: the loose bead should be inspected")
	_picker_buttons(screen)[0].pressed.emit()
	if ts.row_for(9).marker() != ThreadSlotItem.MARK_NONE:
		m.append("an Echo press must end the loose inspection")
	if ts.row_for(4).marker() != ThreadSlotItem.MARK_SELECTED:
		m.append("the server's held selection must come back after the Echo press")
	if (screen.find_child("BeginRiteButton", true, false) as Button).disabled:
		m.append("Begin must come back once the inspection ends")
	made[0].free()
	return _done(m)


static func _collect_text(node: Node, out: Array) -> void:
	if node is Label:
		out.append((node as Label).text)
	elif node is Button:
		out.append((node as Button).text)
	for c in node.get_children():
		_collect_text(c, out)


# ---- Realm Select: Thread result block (S5) ----

static func _realm_snap(earned: int, held: Array, loose: Array, full: bool, decision: String, all_n: int, held_n: int, loose_n: int, cap: int) -> Dictionary:
	return {
		"type": "flow.realm_select",
		"data": { "title": "Select Realm", "realms": [], "thread_count": all_n, "thread_held_count": held_n, "thread_loose_count": loose_n,
				"thread_cap": cap, "a_thread_is_loose": loose_n > 0,
				"last_threads_result": { "earned_count": earned, "entered_held": held, "entered_loose": loose, "reserve_full": full, "decision": decision } },
		"actions": { "nav.back": { "type": "flow.go_state", "to": "flow.sanctum", "label": "Back", "slot": "nav.back" } },
	}


## Returns [viewport, screen]. The caller frees the viewport.
static func _make_realm(height := 720) -> Array:
	var host := _host()
	if host == null:
		return []
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, height)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	host.add_child(vp)
	var screen: Control = _REALM_SCENE.instantiate()
	vp.add_child(screen)
	screen.call("set_layout", { "profile": &"standard", "safe_insets": Vector4.ZERO, "logical_size": Vector2(1280, height) })
	return [vp, screen]


static func _beads(screen: Control, box_name: String) -> Array:
	var out: Array = []
	for c in screen.find_child(box_name, true, false).get_children():
		out.append(String((c as ThreadSlotItem).state()))
	return out


static func _t_realm_block_cases() -> Dictionary:
	var m: Array = []
	var made := _make_realm()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	var block := screen.find_child("ThreadResultBlock", true, false) as Control
	var cases := [
		# [name, earned, held, loose, full, decision, want held beads, want loose beads, want hint]
		["all held", 2, [_entry(1), _entry(2)], [], false, "none", ["held", "held"], [], false],
		["some loose", 3, [_entry(1), _entry(2)], [_entry(3, "courage", "clean", "last_step")], true, "weave_one", ["held", "held"], ["last_step"], true],
		["all loose", 2, [], [_entry(1), _entry(2)], true, "weave_one", [], ["loose", "loose"], true],
		["full, older loose", 1, [_entry(1)], [], true, "weave_one", ["held"], [], true],
	]
	for c in cases:
		screen.call("set_snapshot", _realm_snap(c[1], c[2], c[3], c[4], c[5], 5, 3, 2, 6))
		if not block.visible:
			m.append("%s: block hidden" % c[0])
		if _beads(screen, "HeldBeads") != c[6]:
			m.append("%s: held beads %s" % [c[0], str(_beads(screen, "HeldBeads"))])
		if _beads(screen, "LooseBeads") != c[7]:
			m.append("%s: loose beads %s" % [c[0], str(_beads(screen, "LooseBeads"))])
		if (screen.find_child("HeldGroup", true, false) as Control).visible != not (c[6] as Array).is_empty():
			m.append("%s: held group visibility" % c[0])
		if (screen.find_child("LooseGroup", true, false) as Control).visible != not (c[7] as Array).is_empty():
			m.append("%s: loose group visibility" % c[0])
		if (screen.find_child("Hint", true, false) as Control).visible != c[8]:
			m.append("%s: hint visibility" % c[0])
		if (screen.find_child("Heading", true, false) as Label).text.find(str(c[1])) < 0:
			m.append("%s: heading lacks the earned count" % c[0])
	made[0].free()
	return _done(m)


static func _t_realm_block_counts() -> Dictionary:
	var m: Array = []
	var made := _make_realm()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	screen.call("set_snapshot", _realm_snap(1, [_entry(1)], [], true, "weave_one", 8, 6, 2, 6))
	var totals := (screen.find_child("Totals", true, false) as Label).text
	for want in ["8 Threads", "6 / 6 held", "2 loose"]:
		if totals.find(want) < 0:
			m.append("totals line lacks '%s': %s" % [want, totals])
	made[0].free()
	return _done(m)


static func _t_realm_block_nothing_earned() -> Dictionary:
	var m: Array = []
	var made := _make_realm()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	# M2 state 5: the block stays, with a neutral heading, no beads, no hint and the totals line.
	screen.call("set_snapshot", _realm_snap(0, [], [], false, "none", 4, 4, 0, 6))
	if not (screen.find_child("ThreadResultBlock", true, false) as Control).visible:
		m.append("block hidden when nothing was earned (M2 keeps it)")
	if (screen.find_child("Heading", true, false) as Label).text.find("No new") < 0:
		m.append("heading is not the neutral one")
	if (screen.find_child("Hint", true, false) as Control).visible or not _beads(screen, "HeldBeads").is_empty() or not _beads(screen, "LooseBeads").is_empty():
		m.append("beads or hint shown with nothing earned")
	# decision weave_one is ignored when nothing was earned
	screen.call("set_snapshot", _realm_snap(0, [], [], true, "weave_one", 4, 4, 0, 6))
	if (screen.find_child("Hint", true, false) as Control).visible:
		m.append("hint shown with earned_count 0")
	if (screen.find_child("Totals", true, false) as Label).text.find("4 / 6 held") < 0:
		m.append("totals line missing")
	screen.call("set_snapshot", { "type": "flow.realm_select", "data": {}, "actions": {} })
	made[0].free()
	return _done(m)


static func _t_realm_block_replaced_by_next_payout() -> Dictionary:
	var m: Array = []
	var made := _make_realm()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	var first := _realm_snap(2, [_entry(1), _entry(2)], [], false, "none", 5, 5, 0, 6)
	screen.call("set_snapshot", first)
	screen.call("set_snapshot", first)
	screen.call("set_layout", { "profile": &"standard", "safe_insets": Vector4.ZERO, "logical_size": Vector2(1536, 864) })
	if _beads(screen, "HeldBeads").size() != 2:
		m.append("result lost on a repeat visit or a resize")
	screen.call("set_snapshot", _realm_snap(1, [], [_entry(3)], true, "weave_one", 6, 5, 1, 6))
	if _beads(screen, "HeldBeads").size() != 0 or _beads(screen, "LooseBeads").size() != 1:
		m.append("the next payout did not replace the result")
	made[0].free()
	return _done(m)


static func _t_realm_block_no_ids() -> Dictionary:
	var m: Array = []
	var made := _make_realm()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	screen.call("set_snapshot", _realm_snap(2, [_entry(31337, "courage", "clean", "", "id.secret")], [_entry(31338, "truth", "broken", "loose", "id.loose")], true, "weave_one", 2, 1, 1, 6))
	var texts: Array = []
	_collect_text(screen, texts)
	for node in screen.find_child("ThreadResultBlock", true, false).find_children("*", "Control", true, false):
		if (node as Control).tooltip_text != "":
			texts.append((node as Control).tooltip_text)
	for t in texts:
		if str(t).find("id.") >= 0 or str(t).find("3133") >= 0 or str(t).find("thread.") >= 0:
			m.append("player text carries an id or seq: %s" % str(t))
	made[0].free()
	return _done(m)


static func _t_realm_block_bead_size() -> Dictionary:
	var m: Array = []
	var tuning: ThreadRopeTuning = load("res://assets/ui/thread/thread_rope_tuning.tres")
	for h in [540, 720, 864, 1080]:
		var made := _make_realm(h)
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var screen: Control = made[1]
		screen.call("set_snapshot", _realm_snap(1, [_entry(1)], [], false, "none", 1, 1, 0, 6))
		var item := screen.find_child("HeldBeads", true, false).get_child(0) as ThreadSlotItem
		if item.bead_size() != tuning.bead_size("sanctum", h):
			m.append("height %d: bead %d, want %d" % [h, item.bead_size(), tuning.bead_size("sanctum", h)])
		made[0].free()
	return _done(m)


## D-48. Sanctum, cap 6 with 3 held and 10 loose, at many available heights.
static func _t_fit_count() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: Control = made[1]
	var chip := ts.find_child("MoreChip", true, false) as Label
	var limit: int = _TUNING.sanctum_loose_max
	var margin: int = _TUNING.sanctum_bottom_margin
	var total := 10
	var held: Array = []
	for i in 3:
		held.append(_entry(1 + i))
	var previous := 0
	for space in range(0, 1201, 10):
		ts.call("set_available_height", float(space))
		ts.call("set_snapshot", _snap(held, _loose_list(total, 100), 6))
		var states := _states(ts)
		var shown := states.count("loose")
		var slots: int = states.count("held") + states.count("empty")
		var hidden := total - shown
		if slots != 6 or states.count("held") != 3:
			m.append("space %d: held or empty rows changed (%d slots)" % [space, slots])
		if shown < 0 or shown > limit or shown < previous:
			m.append("space %d: %d loose shown (previous %d, limit %d)" % [space, shown, previous, limit])
		if ts.call("hidden_loose_count") != hidden or chip.visible != (hidden > 0) or (hidden > 0 and chip.text != "+%d" % hidden):
			m.append("space %d: chip says '%s' visible %s, hidden %d" % [space, chip.text, chip.visible, hidden])
		var height: float = ts.call("string_height", slots, shown, hidden > 0)
		if absf(height - ts.custom_minimum_size.y) > 0.5:
			m.append("space %d: string_height %.1f, node height %.1f" % [space, height, ts.custom_minimum_size.y])
		if shown > 0 and height > float(space - margin):
			m.append("space %d: %d loose shown, height %.1f does not fit" % [space, shown, height])
		if shown < mini(total, limit) and float(ts.call("string_height", slots, shown + 1, shown + 1 < total)) <= float(space - margin):
			m.append("space %d: %d loose shown, one more would fit" % [space, shown])
		previous = shown
	if previous != limit:
		m.append("with room, %d loose shown, expected the limit %d" % [previous, limit])
	made[0].free()
	return _done(m)


## string_height must equal the real node height in both branches: no chip (total loose <= sanctum_loose_max) and chip
## (last row held, empty, or loose). The chip case also needs the chip clear of the last row and of the tassel.
static func _t_fit_height_branches() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: Control = made[1]
	var chip := ts.find_child("MoreChip", true, false) as Label
	var limit: int = _TUNING.sanctum_loose_max
	# [held, cap, loose total, available height]. Heights: 100000 = room for all; 0 = room for none.
	var cases := [[3, 6, 0, 100000], [3, 6, 2, 100000], [3, 6, limit, 100000], [3, 3, 2, 100000], [0, 6, 0, 100000], [0, 0, 3, 100000],
			[3, 6, limit + 3, 100000], [3, 6, limit + 3, 0], [3, 3, limit + 3, 0], [6, 6, limit + 3, 0]]
	for c in cases:
		var held: Array = []
		for i in int(c[0]):
			held.append(_entry(1 + i))
		ts.call("set_available_height", float(c[3]))
		ts.call("set_snapshot", _snap(held, _loose_list(int(c[2]), 100), int(c[1])))
		var states := _states(ts)
		var shown := states.count("loose")
		var slots: int = states.count("held") + states.count("empty")
		var has_chip := shown < int(c[2])
		var label := "held %d cap %d loose %d space %d" % [c[0], c[1], c[2], c[3]]
		if chip.visible != has_chip:
			m.append("%s: chip visible %s, expected %s" % [label, chip.visible, has_chip])
		var height: float = ts.call("string_height", slots, shown, has_chip)
		if absf(height - ts.custom_minimum_size.y) > 0.5:
			m.append("%s: string_height %.1f, node height %.1f (chip %s)" % [label, height, ts.custom_minimum_size.y, has_chip])
		if has_chip and not states.is_empty():
			var last := (ts.call("rows") as Array).back() as Control
			var bottom := last.position.y + last.size.y * 0.5
			var half: float = _TUNING.layout_half_bubble if states[states.size() - 1] != "loose" else _TUNING.layout_loose_half
			bottom += half * float(ts.call("bead_size"))
			if chip.position.y < bottom - 0.5:
				m.append("%s: chip top %.1f is inside the last row (its bottom is %.1f)" % [label, chip.position.y, bottom])
			var tassel_top := float(ts.get("_knot_y"))
			if chip.position.y + chip.size.y > tassel_top + 0.5:
				m.append("%s: chip bottom %.1f is below the knot %.1f" % [label, chip.position.y + chip.size.y, tassel_top])
	made[0].free()
	return _done(m)


static func _loose_rows(ts: Control) -> int:
	return _states(ts).count("loose")


static func _t_fit_relayout() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: Control = made[1]
	ts.call("set_snapshot", _snap([_entry(1)], _loose_list(10, 100), 6))
	var roomy := _loose_rows(ts)
	ts.call("set_available_height", 420.0)
	var tight := _loose_rows(ts)
	ts.call("set_available_height", 1000.0)
	var roomy_again := _loose_rows(ts)
	if tight >= roomy or roomy_again != roomy:
		m.append("available height change: %d, %d, %d loose rows" % [roomy, tight, roomy_again])
	ts.call("set_available_height", 420.0)
	ts.call("set_logical_height", 360)
	if _loose_rows(ts) <= tight:
		m.append("a smaller window (smaller beads) did not give room for more loose balls")
	ts.call("set_logical_height", 720)
	if _loose_rows(ts) != tight:
		m.append("back at 720 high: %d loose rows, expected %d" % [_loose_rows(ts), tight])
	made[0].free()
	return _done(m)


static func _t_fit_weave_unchanged() -> Dictionary:
	var m: Array = []
	var made := _make_weave(Vector2i(1280, 720))
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: Control = made[1]
	ts.call("set_available_height", 50.0)
	ts.call("set_snapshot", _weave_snap([_entry(1)], _loose_list(9, 100), 6))
	if _loose_rows(ts) != 9 or ts.call("hidden_loose_count") != 0:
		m.append("Weave drew %d loose rows, hid %d" % [_loose_rows(ts), ts.call("hidden_loose_count")])
	made[0].free()
	return _done(m)


## The pin circle sits on rope point 0 and is a square (so a circle) whose left edge is on a whole unit: the engine rounds a
## Panel's drawn position to whole units, the rope line is not rounded, so a fractional edge would shift the circle off the rope.
static func _t_pin_centred_on_rope() -> Dictionary:
	var m: Array = []
	var cases: Array = []
	for h in [720, 864, 1152]:
		var made := _make(h)
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		made[1].call("set_snapshot", _snap([_entry(1), _entry(2)], _loose_list(2, 100), 6))
		cases.append(["sanctum %d" % h, made])
	for window in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(960, 540)]:
		var made := _make_weave(window)
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		made[1].call("set_snapshot", _weave_snap([_entry(1), _entry(2)], _loose_list(2, 100), 6))
		cases.append(["weave %s" % str(window), made])
	for c in cases:
		var ts: Control = c[1][1]
		var pin := ts.get_node("%Pin") as Control
		var p0: Vector2 = ts.call("rope_points")[0]
		var centre := pin.position + pin.size * 0.5
		if centre.distance_to(p0) > 0.01:
			m.append("%s: pin centre %s, rope point 0 %s" % [c[0], str(centre), str(p0)])
		if not is_equal_approx(pin.size.x, pin.size.y):
			m.append("%s: pin is not square (%s)" % [c[0], str(pin.size)])
		if absf(pin.position.x - roundf(pin.position.x)) > 0.01:
			m.append("%s: pin left edge %.2f is not on a whole unit" % [c[0], pin.position.x])
		c[1][0].free()
	return _done(m)


static func _t_weave_extra_rows_send_pick_echo() -> Dictionary:
	var m: Array = []
	var made := _make_weave_screen(Vector2i(1280, 720))
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	var sent: Array = []
	screen.connect("action_requested", func(a: Dictionary) -> void: sent.append(a))
	screen.call("set_snapshot", _rite_snap("", "", [], [], 8))
	var section := screen.find_child("EchoPickerSection", true, false) as Control
	var button := section.get_child(section.get_child_count() - 1).get_child(1) as Button
	button.pressed.emit()
	var picks := sent.filter(func(a: Dictionary) -> bool: return str(a.get("type", "")) == "weave.pick_echo")
	if picks.size() != 1 or sent.size() != 1:
		m.append("8th row press must send exactly one weave.pick_echo, got %s" % str(sent))
	elif str(picks[0].get("echo_id", "")) != "echo.secret.7":
		m.append("8th row sent the wrong Echo: %s" % str(picks[0]))
	made[0].free()
	return _done(m)


static func _t_weave_extra_rows_mark_chosen() -> Dictionary:
	var m: Array = []
	var made := _make_weave_screen(Vector2i(1280, 720))
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	var snap := _rite_snap("echo.secret.7", "", [], [], 8)
	snap["data"]["selected_echo"]["name"] = "Abena"
	screen.call("set_snapshot", snap)
	var section := screen.find_child("EchoPickerSection", true, false) as Control
	var row := section.get_child(section.get_child_count() - 1)
	var label := row.get_child(0) as Label
	var button := row.get_child(1) as Button
	var first_button := screen.find_child("EchoPickerButton1", true, false) as Button
	if not label.text.begins_with(WeavingRiteScreen.CHOSEN_MARK):
		m.append("8th row label lacks the Chosen mark ('%s')" % label.text)
	if button.text != WeavingRiteScreen.CHOSEN_BUTTON:
		m.append("8th row button text is '%s'" % button.text)
	if first_button.text != "Choose":
		m.append("row 1 must stay unchosen, got '%s'" % first_button.text)
	made[0].free()
	return _done(m)


static func _all_text(node: Node, out: Array) -> void:
	if node is Label:
		out.append((node as Label).text)
	elif node is BaseButton:
		out.append((node as Button).text)
	for c in node.get_children():
		_all_text(c, out)


static func _t_weave_no_old_empty_sentence() -> Dictionary:
	var m: Array = []
	var made := _make_weave_screen(Vector2i(1280, 720))
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	var empty := _rite_snap()
	empty["data"]["echo_candidates"] = []
	screen.call("set_snapshot", empty)
	var texts: Array = []
	_all_text(screen, texts)
	for t in texts:
		if str(t).contains("resonate with this Thread"):
			m.append("old Echo-first sentence still in the scene: '%s'" % t)
	made[0].free()
	return _done(m)


# ---- D-53: the rope lane ----

const _SIZES := [Vector2i(1280, 720), Vector2i(1536, 864), Vector2i(1920, 1080)]


## Without a frame a ScrollContainer keeps the content size of its last sort. Reading the minimum sizes refreshes the cache, then one sort sets the range.
static func _force_layout(node: Node) -> void:
	for i in 4:
		node.propagate_notification(Control.NOTIFICATION_RESIZED)
		node.propagate_notification(Container.NOTIFICATION_SORT_CHILDREN)
	for scroll in node.find_children("*", "ScrollContainer", true, false):
		for child in scroll.get_children():
			(child as Control).get_combined_minimum_size()
		(scroll as Control).get_combined_minimum_size()
		scroll.notification(Container.NOTIFICATION_SORT_CHILDREN)


static func _lane_screen(window: Vector2i, snap: Dictionary) -> Array:
	var made := _make_weave_screen(window)
	if made.is_empty():
		return made
	(made[1] as Node).call("set_snapshot", snap)
	_force_layout(made[0])
	return made


static func _lane_snap(held_count := 4, loose_count := 7, selected_id := "") -> Dictionary:
	var held: Array = []
	for i in held_count:
		held.append(_entry(i + 1, "courage", "clean", "", "id.%d" % i))
	var loose: Array = []
	for j in loose_count:
		loose.append(_entry(20 + j, "truth", "broken", "loose"))
	return _weave_snap(held, loose, 4, selected_id)


## The rope sits in a lane on the background at the right edge. The card ends left of the lane and takes no part of it.
static func _t_weave_rope_in_right_lane_outside_card() -> Dictionary:
	var m: Array = []
	for window in _SIZES:
		var made := _lane_screen(window, _lane_snap())
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var screen: Control = made[1]
		var lane := screen.find_child("ThreadLane", true, false) as Control
		var card := screen.find_child("RootPanel", true, false) as Control
		var ts := screen.find_child("ThreadString", true, false) as ThreadString
		var lane_rect := lane.get_global_rect()
		if not is_equal_approx(lane_rect.end.x, float(window.x)):
			m.append("%s: the lane ends at x %.1f, not at the screen edge" % [str(window), lane_rect.end.x])
		var want_x := float(window.x) - float(ts.edge_lane_width()) * 0.5
		if absf(ts.pin_global().x - want_x) > 0.5:
			m.append("%s: rope x %.2f, want %.2f (the Weave lane centre)" % [str(window), ts.pin_global().x, want_x])
		if card.get_global_rect().intersects(lane_rect):
			m.append("%s: the card %s overlaps the lane %s" % [str(window), str(card.get_global_rect()), str(lane_rect)])
		if lane.get_parent() == card or card.is_ancestor_of(lane):
			m.append("%s: the lane must not be inside the card" % str(window))
		made[0].free()
	return _done(m)


## The pin top is weave_pin_top below the screen top: 40 at 720, 48 at 864, 60 at 1080, with a floor of 24 and a cap of 64.
static func _t_weave_pin_top_share_and_floor_cap() -> Dictionary:
	var m: Array = []
	var want := { 720: 40, 864: 48, 1080: 60, 100: 24, 5000: 64 }
	for h in want:
		if _TUNING.weave_pin_top(int(h)) != want[h]:
			m.append("weave_pin_top(%d) is %d, want %d" % [h, _TUNING.weave_pin_top(int(h)), want[h]])
	for window in _SIZES:
		var made := _lane_screen(window, _lane_snap())
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var pin := (made[1] as Node).find_child("Pin", true, false) as Control
		if absf(pin.get_global_rect().position.y - float(want[window.y])) > 1.01:
			m.append("%s: the pin top is at y %.1f, want %d" % [str(window), pin.get_global_rect().position.y, want[window.y]])
		made[0].free()
	return _done(m)


## More Threads than the screen shows: the rope runs past the bottom edge and the lane scrolls to reach the rest.
static func _t_weave_rope_runs_past_bottom() -> Dictionary:
	var m: Array = []
	for window in _SIZES:
		var made := _lane_screen(window, _lane_snap())
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var screen: Control = made[1]
		var ts := screen.find_child("ThreadString", true, false) as ThreadString
		var lane := screen.find_child("ThreadLane", true, false) as ScrollContainer
		if lane.get_global_rect().size.y < float(window.y) - 0.5:
			m.append("%s: the lane is %.0f high, it must take the full height" % [str(window), lane.get_global_rect().size.y])
		var bottom := ts.get_global_rect().end.y
		if bottom <= float(window.y):
			m.append("%s: the rope ends at y %.0f, inside the screen (%d)" % [str(window), bottom, window.y])
		var room := lane.get_v_scroll_bar().max_value - lane.get_v_scroll_bar().page
		if room < 1.0:
			m.append("%s: the lane cannot scroll to the rest of the rope (max %.0f, page %.0f)" % [str(window), lane.get_v_scroll_bar().max_value, lane.get_v_scroll_bar().page])
		made[0].free()
	return _done(m)


## Scrolling moves the rope up and out of the top of the view. The Echo card does not move.
static func _t_weave_rope_scrolls_out_of_top() -> Dictionary:
	var m: Array = []
	var made := _lane_screen(Vector2i(1280, 720), _lane_snap())
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var screen: Control = made[1]
	var lane := screen.find_child("ThreadLane", true, false) as ScrollContainer
	var pin := screen.find_child("Pin", true, false) as Control
	var card := screen.find_child("RootPanel", true, false) as Control
	var y0 := pin.get_global_rect().position.y
	var card0 := card.get_global_rect()
	lane.scroll_vertical = 150
	_force_layout(made[0])
	var y1 := pin.get_global_rect().position.y
	if absf((y0 - y1) - float(lane.scroll_vertical)) > 1.0 or y1 >= 0.0:
		m.append("scrolled %d: the pin top went from %.1f to %.1f, it must move up by the scroll and leave the top" % [lane.scroll_vertical, y0, y1])
	if card.get_global_rect() != card0:
		m.append("the Echo card moved with the rope")
	made[0].free()
	return _done(m)


## The name tag sits on the background, left of the rope: never inside the card.
static func _t_weave_tag_outside_card() -> Dictionary:
	var m: Array = []
	for window in _SIZES:
		var made := _lane_screen(window, _lane_snap(4, 3, "id.1"))
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var screen: Control = made[1]
		var tag := screen.find_child("NameTag", true, false) as Control
		var card := screen.find_child("RootPanel", true, false) as Control
		var ts := screen.find_child("ThreadString", true, false) as ThreadString
		if not tag.visible:
			m.append("%s: the tag must show for the selected bead" % str(window))
		else:
			if card.get_global_rect().intersects(tag.get_global_rect()):
				m.append("%s: the tag %s is over the card %s" % [str(window), str(tag.get_global_rect()), str(card.get_global_rect())])
			if tag.get_global_rect().end.x > ts.pin_global().x:
				m.append("%s: the tag must lie left of the rope" % str(window))
		made[0].free()
	return _done(m)


## Sanctum and Weave keep the rope centre at the same x, at each size.
static func _t_sanctum_rope_lane_same_x_as_weave() -> Dictionary:
	var m: Array = []
	var host := _host()
	if host == null:
		return { "ok": false, "error": "fixture host missing" }
	for window in _SIZES:
		var weave := _lane_screen(window, _lane_snap())
		var vp := SubViewport.new()
		vp.size = window
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		host.add_child(vp)
		var sanctum: Control = _SANCTUM_SCENE.instantiate()
		vp.add_child(sanctum)
		sanctum.call("set_layout", { "profile": &"standard", "safe_insets": Vector4.ZERO, "logical_size": Vector2(window) })
		sanctum.call("set_snapshot", { "type": "flow.sanctum", "meta": { "t": 1 },
			"data": { "thread_held": [_entry(1)], "thread_loose": [], "thread_reserve_cap": 4, "echo_detail_roster": [] },
			"actions": { "nav.weaving_rite": { "type": "weave.enter_rite", "label": "Weaving", "slot": "nav.weaving_rite", "disabled": false } } })
		_force_layout(vp)
		var s := sanctum.find_child("ThreadString", true, false) as ThreadString
		var w := (weave[1] as Node).find_child("ThreadString", true, false) as ThreadString
		if absf(s.pin_global().x - w.pin_global().x) > 0.5:
			m.append("%s: Sanctum rope x %.2f, Weave rope x %.2f" % [str(window), s.pin_global().x, w.pin_global().x])
		vp.free()
		(weave[0] as Node).free()
	return _done(m)


## D-41d: the Keeper intro hangs the First Thread on its own rope, in the Weave lane, with the Weave name tag. No card.
static func _keeper_screen(window: Vector2i, step: String, virtue: String) -> Array:
	var host := _host()
	if host == null:
		return []
	var vp := SubViewport.new()
	vp.size = window
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	host.add_child(vp)
	var screen: Control = _KEEPER_SCENE.instantiate()
	vp.add_child(screen)
	screen.call("set_layout", { "profile": &"standard", "safe_insets": Vector4.ZERO, "logical_size": Vector2(window) })
	screen.call("set_snapshot", { "type": "flow.keeper_thread_return", "actions": {},
		"data": { "step": step, "title": "", "lines": [""], "selected_virtue": virtue, "first_thread_id": "t1", "ase_flame": {} } })
	return [vp, screen]


static func _t_keeper_intro_thread_on_rope() -> Dictionary:
	var m: Array = []
	for window in _SIZES:
		var made := _keeper_screen(window, "thread_returns", "humility")
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var screen: Control = made[1]
		var ts := screen.find_child("ThreadString", true, false) as ThreadString
		var lane := screen.find_child("ThreadLane", true, false) as Control
		if not lane.visible:
			m.append("%s: the lane is hidden" % str(window))
		var rows := ts.rows()
		if rows.size() != 1:
			m.append("%s: %d rows, wanted 1" % [str(window), rows.size()])
		else:
			if rows[0].virtue() != "humility" or rows[0].state() != ThreadSlotItem.STATE_HELD or rows[0].marker() != ThreadSlotItem.MARK_SELECTED:
				m.append("%s: bead is %s %s marker %s" % [str(window), rows[0].virtue(), str(rows[0].state()), str(rows[0].marker())])
		var tag := ts.find_child("NameTag", true, false) as Label
		if tag == null or tag.text != ThreadString.name_text({ "virtue": "humility", "quality_tier": "clean" }):
			m.append("%s: name tag text is '%s'" % [str(window), "" if tag == null else tag.text])
		if absf(lane.get_global_rect().end.x - float(window.x)) > 0.5:
			m.append("%s: the lane does not end at the screen edge" % str(window))
		var want_x := float(window.x) - float(ts.edge_lane_width()) * 0.5
		if absf(ts.pin_global().x - want_x) > 0.5:
			m.append("%s: rope x %.2f, want %.2f (the Weave lane centre)" % [str(window), ts.pin_global().x, want_x])
		made[0].free()
	return _done(m)


static func _t_keeper_intro_lane_by_step() -> Dictionary:
	var m: Array = []
	for step in ["thread_returns", "first_weaving", "awakening_rite", "call", "keeping"]:
		var made := _keeper_screen(Vector2i(1280, 720), step, "courage")
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var lane := (made[1] as Control).find_child("ThreadLane", true, false) as Control
		var want: bool = step == "thread_returns" or step == "first_weaving"
		if lane.visible != want:
			m.append("step %s: lane visible %s, wanted %s" % [step, str(lane.visible), str(want)])
		made[0].free()
	return _done(m)


static func _t_keeper_intro_unknown_virtue_no_bead() -> Dictionary:
	var m: Array = []
	for virtue in ["", "story"]:
		var made := _keeper_screen(Vector2i(1280, 720), "thread_returns", virtue)
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var ts := (made[1] as Control).find_child("ThreadString", true, false) as ThreadString
		if not ts.rows().is_empty():
			m.append("virtue '%s': %d rows, wanted none" % [virtue, ts.rows().size()])
		made[0].free()
	return _done(m)


## ANSWERS #89: every approved line sits in tests/fixtures/ThreadUiApprovedCopy.json. A word changes only with a new approval.
static func _t_approved_copy() -> Dictionary:
	var m: Array = []
	var fx: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/ThreadUiApprovedCopy.json"))
	if not (fx is Dictionary):
		return { "ok": false, "error": "the approved-copy fixture does not parse" }
	var approved: Dictionary = fx
	var seen := {}
	var map: Dictionary = (ThreadUiText as GDScript).get_script_constant_map()
	for id in map:
		if map[id] is String:
			seen[id] = true
			if not approved.has(id):
				m.append("%s is not in the approved fixture" % id)
			elif approved[id] != map[id]:
				m.append("%s is '%s', approved '%s'" % [id, map[id], approved[id]])
	var built := { "tag(humility,clean)": ThreadUiText.tag("humility", "clean") }
	var block: Node = (load("res://ui/components/ThreadResultBlock.tscn") as PackedScene).instantiate()
	for pair in [["scene HeldCaption", "HeldCaption"], ["scene LooseCaption", "LooseCaption"], ["scene Heading", "Heading"],
			["scene Hint", "Hint"], ["scene Totals", "Totals"]]:
		var label := block.find_child(pair[1], true, false) as Label
		built[pair[0]] = "" if label == null else label.text
	block.free()
	for key in built:
		seen[key] = true
		if approved.get(key, "") != built[key]:
			m.append("%s is '%s', approved '%s'" % [key, built[key], approved.get(key, "")])
	# The strings the screens really use are the approved constants.
	if ThreadMomentPlan.TEXT_UNRAVEL != approved.get("NOTICE_UNRAVEL", "") or ThreadMomentPlan.TEXT_FORGIVEN != approved.get("NOTICE_FORGIVEN", ""):
		m.append("ThreadMomentPlan texts differ from the approved notices")
	var block_consts: Dictionary = (load("res://ui/components/ThreadResultBlock.gd") as GDScript).get_script_constant_map()
	for pair in [["TXT_NEW", "RESULT_NEW"], ["TXT_NONE", "RESULT_NONE"], ["TXT_HINT", "RESULT_HINT_FULL"], ["TXT_TOTALS", "RESULT_TOTALS"]]:
		if block_consts.get(pair[0], "") != approved.get(pair[1], ""):
			m.append("ThreadResultBlock.%s differs from the approved line %s" % [pair[0], pair[1]])
	if ThreadString.name_text({ "virtue": "humility", "quality_tier": "clean" }) != approved.get("tag(humility,clean)", ""):
		m.append("ThreadString.name_text differs from the approved tag")
	for key in approved:
		if not seen.has(key):
			m.append("approved key %s has no line in the game" % key)
	return _done(m)


## No placeholder mark may ship in ui/ (ANSWERS #89: placeholder text still reads as final to a player).
static func _t_no_working_marks_in_ui() -> Dictionary:
	var m: Array = []
	var stack: Array = ["res://ui"]
	while not stack.is_empty():
		var dir: String = stack.pop_back()
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd") or f.ends_with(".tscn"):
				if FileAccess.get_file_as_string(dir.path_join(f)).contains("[WORKING]"):
					m.append("%s still has a [WORKING] mark" % dir.path_join(f))
		for d in DirAccess.get_directories_at(dir):
			stack.append(dir.path_join(d))
	return _done(m)
