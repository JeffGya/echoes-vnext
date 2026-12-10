# res://tests/StageHazardCueTests.gd
# V2-STAGE-010 step U4: hazard beat playback on the stage board. Suite: `hazard_cue`.
# Fixture: the 8 x 3 board of StageHazardUITests. The walk is three steps (1,0) (2,0) (2,1) of 0.5 / 3 s each; a step that enters a
# missed hazard cell takes 0.30 s (U4c) and its reveal starts 0.15 s before the party enters.
# Atlas cells: unstable (0,0), binding (1,0), burning (0,1), tightened binding (1,1). Timings are the defaults of
# BoardHazardCue.DEFAULTS (0.2 s noticed swap, 0.4 s hold, 0.82 s cue, 0.18 s tighten, 0.10 s tighten delay).

class_name StageHazardCueTests
extends RefCounted

const StageScene := preload("res://ui/screens/venture/StageExploreScreen.tscn")
const SCENE_PATH := "res://ui/screens/venture/StageExploreScreen.tscn"
const SCREEN_SCRIPT := "res://ui/screens/venture/StageExploreScreen.gd"
const CUE_SCRIPT := "res://ui/shared/BoardHazardCue.gd"
const PATH := [{ "col": 1, "row": 0 }, { "col": 2, "row": 0 }, { "col": 2, "row": 1 }]
const TIGHT := Vector2i(1, 1)
const BINDING := Vector2i(1, 0)
const UNSTABLE := Vector2i(0, 0)


static func register(runner: CoreTestRunner) -> void:
	var t := StageHazardCueTests
	runner.register_test("hazard_cue/beat_released_at_step", Callable(t, "_t_released_at_step"))
	runner.register_test("hazard_cue/beat_replay_guard_once_per_turn_count", Callable(t, "_t_replay_guard"))
	runner.register_test("hazard_cue/missed_abrupt_swap", Callable(t, "_t_missed_swap"))
	runner.register_test("hazard_cue/noticed_hold", Callable(t, "_t_noticed_hold"))
	runner.register_test("hazard_cue/cue_nodes_authored_in_tscn", Callable(t, "_t_nodes_authored"))
	runner.register_test("hazard_cue/fallback_defaults_match_balance_presentation", Callable(t, "_t_defaults_match_balance"))
	runner.register_test("hazard_cue/binding_cue_ends_tightened", Callable(t, "_t_binding_tightened"))
	runner.register_test("hazard_cue/reduced_motion_resolved", Callable(t, "_t_reduced"))
	runner.register_test("hazard_cue/cue_curves", Callable(t, "_t_curves"))
	runner.register_test("hazard_cue/token_plan_from_path_tail", Callable(t, "_t_token_plan"))
	runner.register_test("hazard_cue/push_replaces_slip_segment", Callable(t, "_t_push_segment"))
	runner.register_test("hazard_cue/plan_before_holds_two_walks", Callable(t, "_t_plan_before_holds"))
	runner.register_test("hazard_cue/trap_telegraph_uses_hazard_cell", Callable(t, "_t_trap_telegraph"))
	runner.register_test("hazard_cue/camera_follows_unshaken_token", Callable(t, "_t_camera_unshaken"))
	runner.register_test("hazard_cue/burn_flash_only_when_fired", Callable(t, "_t_burn_flash_on_screen"))
	runner.register_test("hazard_cue/camera_independent_of_beat_hold", Callable(t, "_t_camera_independent_of_hold"))
	runner.register_test("hazard_cue/camera_lingers_then_catches_up", Callable(t, "_t_camera_linger"))
	runner.register_test("hazard_cue/token_timing_and_shake", Callable(t, "_t_token_timing"))
	runner.register_test("hazard_cue/approach_segments_and_walk_total", Callable(t, "_t_approach_segments"))
	runner.register_test("hazard_cue/reveal_curve_half_tile_to_entry", Callable(t, "_t_reveal_curve"))
	runner.register_test("hazard_cue/binding_tight_after_entry_shake_after_tight", Callable(t, "_t_binding_after_entry"))
	runner.register_test("hazard_cue/reveal_released_half_tile_before_entry", Callable(t, "_t_reveal_release_time"))
	runner.register_test("hazard_cue/known_approach_from_path", Callable(t, "_t_known_approach_pure"))
	runner.register_test("hazard_cue/known_binding_relaxed_then_tight", Callable(t, "_t_known_binding"))
	runner.register_test("hazard_cue/known_triggered_binding_no_tighten_no_wait", Callable(t, "_t_known_triggered_binding"))
	runner.register_test("hazard_cue/known_burning_unstable_lengthened_no_reveal", Callable(t, "_t_known_burning_unstable"))
	runner.register_test("hazard_cue/known_and_missed_mixed_path", Callable(t, "_t_known_mixed"))
	runner.register_test("hazard_cue/hold_cap_scales_noticed_holds", Callable(t, "_t_cap_scales"))
	runner.register_test("hazard_cue/hold_cap_leaves_entry_beats", Callable(t, "_t_cap_entry"))
	runner.register_test("hazard_cue/hold_cap_below_cap_unchanged", Callable(t, "_t_cap_below"))
	runner.register_test("hazard_cue/hold_cap_snippet_timing_uses_capped_total", Callable(t, "_t_cap_snippet"))
	runner.register_test("hazard_cue/shake_kind_direction_and_strength", Callable(t, "_t_shake_kinds"))
	runner.register_test("hazard_cue/push_shakes_along_the_push", Callable(t, "_t_shake_push"))
	runner.register_test("hazard_cue/unstable_without_side_cell_shakes_down_at_walk_end", Callable(t, "_t_shake_end_unstable"))
	runner.register_test("hazard_cue/shake_moves_no_board_token_or_ui_node", Callable(t, "_t_shake_moves_no_node"))
	runner.register_test("hazard_cue/shake_reset_on_cut_finish_hide_exit", Callable(t, "_t_shake_reset"))
	runner.register_test("hazard_cue/shake_cfg_from_snapshot_changes_amplitude", Callable(t, "_t_shake_cfg_snapshot"))
	runner.register_test("hazard_cue/shake_cfg_missing_falls_back_to_defaults", Callable(t, "_t_shake_cfg_fallback"))


static func _fail(m: Array, error: String) -> Dictionary:
	m[0].free()
	return { "ok": false, "error": error }


static func _beat(type: String, c: int, r: int, step: int, mode: String, echo: String = "") -> Dictionary:
	return { "type": type, "col": c, "row": r, "step_index": step, "mode": mode, "echo_id": echo }


## First snapshot parks the party at (0,0). Returns [viewport, screen].
static func _parked() -> Array:
	var m := StageStopUITests._mount(StageHazardUITests.StageScene)
	(m[1] as StageExploreScreen).set_snapshot({ "type": "flow.stage_explore", "data": StageHazardUITests._data([]), "actions": {} })
	return m


static func _walk(m: Array, known: Array, beats: Array, turn: int = 1, party := Vector2i(2, 1), note: String = "", path: Array = PATH, pres: Dictionary = {}) -> void:
	var data := StageHazardUITests._data(known)
	if not pres.is_empty():
		data["presentation"] = pres
	data["travel_why"] = { "hazard_note": note }
	data["turn_count"] = turn
	data["party_pos"] = { "col": party.x, "row": party.y }
	data["traveled_path"] = path
	data["hazard_beats"] = beats
	(m[1] as StageExploreScreen).set_snapshot({ "type": "flow.stage_explore", "data": data, "actions": {} })


static func _board(m: Array) -> TileMapLayer:
	return StageHazardUITests._board(m)


static func _held(m: Array) -> Dictionary:
	return (m[1] as StageExploreScreen).get("_held")


static func _tween(m: Array) -> Tween:
	return (m[1] as StageExploreScreen).get("_travel_tween") as Tween


static func _near(a: float, b: float, eps: float = 0.001) -> bool:
	return absf(a - b) <= eps


# Binding (2,0) with a missed beat at step 2, noticed burning (1,0) at step 0. Step 0 releases at the tween start, so the
# party has not left; the step-0 hold is 0.4 s. Segment 1 takes 0.1667 s, segment 2 enters the missed cell and takes 0.30 s: its
# reveal starts half a tile (0.15 s) before the party enters, at 0.4 + 0.1667 + 0.15 = 0.7167 s, not at the segment end (0.8667 s).
# Held cells show floor (source 0), released cells source 1.
# Mutation: release at step_index + 1, or release every beat at the tween start: the held checks below fail. Release at the
# segment end again and the check at 0.7267 s fails.
static func _t_released_at_step() -> Dictionary:
	var m := _parked()
	# The step-2 hazard is binding, not unstable: an unstable cell before the last cell is a push (token_plan), which has its own timing.
	_walk(m, [{ "type": "binding", "col": 2, "row": 0, "triggered": false }, { "type": "burning", "col": 1, "row": 0, "triggered": false }],
		[_beat("binding", 2, 0, 2, "missed"), _beat("burning", 1, 0, 0, "noticed", "e1")])
	var b := _board(m)
	if not (_held(m).has("2,0") and _held(m).has("1,0")):
		return _fail(m, "both cells must be held at the snapshot: %s" % str(_held(m).keys()))
	if b.get_cell_source_id(Vector2i(2, 0)) != 0 or b.get_cell_source_id(Vector2i(1, 0)) != 0:
		return _fail(m, "held cells must show the old floor tile")
	var tw := _tween(m)
	tw.custom_step(0.001)
	if _held(m).has("1,0") or b.get_cell_source_id(Vector2i(1, 0)) != 1:
		return _fail(m, "step_index 0 must release at the tween start")
	if not _held(m).has("2,0"):
		return _fail(m, "step_index 2 must stay held at the tween start")
	tw.custom_step(0.4 + 0.1667 + 0.139)
	if not _held(m).has("2,0") or b.get_cell_source_id(Vector2i(2, 0)) != 0:
		return _fail(m, "step_index 2 must stay held until half a tile before the party enters it")
	tw.custom_step(0.02)
	if _held(m).has("2,0") or b.get_cell_atlas_coords(Vector2i(2, 0)) != BINDING or b.get_cell_source_id(Vector2i(2, 0)) != 1:
		return _fail(m, "step_index 2 must release 0.15 s before the party enters the cell")
	m[0].free()
	return { "ok": true }


# A beat set plays once per turn_count. The same set at the same turn holds nothing; the next turn holds again.
# A non-travel refresh during the walk keeps the held cell. Mutation: should_play always true and the replay check fails.
static func _t_replay_guard() -> Dictionary:
	var m := _parked()
	var known := [{ "type": "unstable", "col": 2, "row": 0, "triggered": true }]
	var beats := [_beat("unstable", 2, 0, 2, "missed")]
	_walk(m, known, beats, 1)
	if not _held(m).has("2,0"):
		return _fail(m, "turn 1 must hold the beat cell")
	var data := StageHazardUITests._data(known)
	data["turn_count"] = 1
	data["party_pos"] = { "col": 2, "row": 1 }
	data["hazard_beats"] = beats
	(m[1] as StageExploreScreen).set_snapshot({ "type": "flow.stage_explore", "data": data, "actions": {} })
	if not _held(m).has("2,0"):
		return _fail(m, "a refresh without travel must keep the held cell, not replay or drop it")
	_tween(m).custom_step(3.0)
	if not _held(m).is_empty():
		return _fail(m, "the walk end must have released every beat")
	_walk(m, known, beats, 1, Vector2i(2, 0))
	if not _held(m).is_empty() or _board(m).get_cell_source_id(Vector2i(2, 0)) != 1:
		return _fail(m, "turn 1 played already: a second travel with the same turn_count must not hold")
	_walk(m, known, beats, 2, Vector2i(2, 1))
	var ok: bool = _held(m).has("2,0")
	m[0].free()
	return { "ok": ok, "error": "turn 2 is a new beat set and must hold the cell" }


# Missed: the swap takes 0.08 s, so at q = 0.04 s the old tile is at half alpha (1 - 0.04 / 0.08 = 0.5) and the unstable
# cue is in: easeOut(0.04 / 0.15) = 1 - (1 - 0.26667)^2 = 0.46222, scale 0.88 + 0.12 * 0.46222 = 0.93547.
# Noticed: nothing swaps for 0.1 s, then 0.2 s: at q = 0.2 s alpha is 1 - 0.1 / 0.2 = 0.5, and no cue shows.
# Mutation: set hazard_swap_missed_seconds default to 0.2 and the first alpha reads 0.8.
static func _t_missed_swap() -> Dictionary:
	var m := _parked()
	_walk(m, [{ "type": "unstable", "col": 1, "row": 0, "triggered": true }], [_beat("unstable", 1, 0, 1, "missed")])
	var screen := m[1] as StageExploreScreen
	_tween(m).custom_step(0.17)
	var fx := screen.get("_hazard_fx") as Node2D
	var slot := fx.get_child(0) as Node2D
	if not slot.visible or str((screen.get("_fx_keys") as Array)[0]) != "1,0":
		return _fail(m, "the release must start slot 0 on cell 1,0")
	var old := slot.get_node("Old") as Sprite2D
	var cue := slot.get_node("CueUnstable") as Sprite2D
	if not (_near(old.modulate.a, 1.0) and not cue.visible):
		return _fail(m, "at q = 0 the old tile is whole and the cue is not in yet")
	var spec := { "type": "unstable", "mode": "missed", "tighten": false }
	screen.call("_apply_fx", 0.04, 0, spec)
	if not (_near(old.modulate.a, 0.5) and _near(cue.modulate.a, 0.46222, 0.0005) and _near(cue.scale.x, 0.93547, 0.0005)):
		return _fail(m, "q=0.04: old %f cue %f scale %f" % [old.modulate.a, cue.modulate.a, cue.scale.x])
	screen.call("_apply_fx", 0.08, 0, spec)
	if old.visible:
		return _fail(m, "the missed swap must be done at 0.08 s")
	screen.call("_apply_fx", 0.2, 0, { "type": "unstable", "mode": "noticed", "tighten": false })
	var ok: bool = _near(old.modulate.a, 0.5) and not cue.visible
	var error := "noticed at q=0.2: old alpha %f (want 0.5), cue visible %s (want false)" % [old.modulate.a, str(cue.visible)]
	m[0].free()
	return { "ok": ok, "error": error }


# A noticed beat at step 1 holds the walk 0.4 s: the same walk without the beat ends 0.4 s earlier (+- 0.02 s).
# The release emits hazard_noticed with the Echo id once. A missed beat holds 0 s but its entering segment takes 0.30 s, not
# 0.1667 s: the walk is 0.5 + 0.1333 = 0.6333 s long (U4c; it was 0.5 s).
# Mutation: hold_seconds returns 0 and the difference is 0; hold on a missed beat and the missed walk is longer too; no
# approach minimum and the missed walk is 0.5 s.
static func _t_noticed_hold() -> Dictionary:
	var plain := _walk_length([], [])
	var noticed := _walk_length([{ "type": "burning", "col": 1, "row": 0, "triggered": false }], [_beat("burning", 1, 0, 1, "noticed", "ama")])
	var missed := _walk_length([{ "type": "burning", "col": 1, "row": 0, "triggered": true }], [_beat("burning", 1, 0, 1, "missed")])
	var ok: bool = absf((noticed[0] - plain[0]) - 0.4) <= 0.02 and absf((missed[0] - plain[0]) - 0.1333) <= 0.02 and noticed[1] == ["ama"] and missed[1] == []
	return { "ok": ok, "error": "walk lengths plain %.2f noticed %.2f missed %.2f, ids %s / %s" % [plain[0], noticed[0], missed[0], str(noticed[1]), str(missed[1])] }


## [seconds the walk tween runs, ids of hazard_noticed].
static func _walk_length(known: Array, beats: Array, pres: Dictionary = {}) -> Array:
	var m := _parked()
	var ids: Array = []
	(m[1] as StageExploreScreen).hazard_noticed.connect(func(id: String) -> void: ids.append(id))
	_walk(m, known, beats, 1, Vector2i(2, 1), "", PATH, pres)
	var tw := _tween(m)
	var n := 0
	while n < 600 and tw.custom_step(0.01):
		n += 1
	m[0].free()
	return [n * 0.01, ids]


## DEFAULTS is only the fallback for a snapshot without the key. Every key it shares with data.stages.presentation must be equal.
static func _t_defaults_match_balance() -> Dictionary:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var pres: Dictionary = raw["data"]["stages"]["presentation"]
	var drift: Array[String] = []
	var shared := 0
	for key in BoardHazardCue.DEFAULTS:
		if pres.has(key):
			shared += 1
			if not is_equal_approx(float(pres[key]), float(BoardHazardCue.DEFAULTS[key])):
				drift.append("%s: balance %s, DEFAULTS %s" % [key, pres[key], BoardHazardCue.DEFAULTS[key]])
	if shared == 0:
		drift.append("no shared key: the test reads the wrong block")
	return { "ok": drift.is_empty(), "error": "; ".join(drift) }


# HazardFx and every pooled sprite are nodes of the .tscn (owner is the scene root). The cue textures are set there.
# The cue script and the beat section of the screen script create no node and call no add_child.
# Mutation: add `Sprite2D.new()` or `add_child(` in the beat section and the scan names it.
static func _t_nodes_authored() -> Dictionary:
	var root := StageScene.instantiate()
	var fx := root.get_node_or_null("WorldLayer/BoardRoot/Board/HazardFx")
	var error := ""
	if fx == null:
		error = "HazardFx missing from the scene"
	elif fx.get_child_count() < 4:
		error = "HazardFx needs a pool of slots, has %d" % fx.get_child_count()
	else:
		for slot in fx.get_children():
			if slot.owner != root or slot.visible:
				error = "slot %s must be authored and hidden" % slot.name
			for n in ["Old", "Tight", "CueUnstable", "CueBurnGouache", "CueBurnPlain"]:
				var sprite := slot.get_node_or_null(n) as Sprite2D
				if sprite == null or sprite.owner != root:
					error = "%s/%s missing or not authored" % [slot.name, n]
				elif n.begins_with("Cue") and (sprite.texture == null or sprite.texture.get_size() != Vector2(128, 96)):
					error = "%s/%s needs the 128x96 cue texture" % [slot.name, n]
	root.free()
	var screen_src := FileAccess.get_file_as_string(SCREEN_SCRIPT)
	var from := screen_src.rfind("# ─── Hazard beats")
	var to := screen_src.find("# ─── Board rendering")
	var section := screen_src.substr(from, to - from) if from >= 0 and to > from else "x.new( add_child("
	for src in [section, FileAccess.get_file_as_string(CUE_SCRIPT)]:
		for banned in [".new(", "add_child(", ".instantiate(", ".duplicate("]:
			if (src as String).contains(banned):
				error = "a hazard beat script creates nodes: found %s" % banned
	return { "ok": error == "", "error": error }


# Binding that ends triggered: the cell is the RELAXED tile while the beat runs, the tightened frame fades in over 0.18 s
# starting 0.10 s after the party enters (U4c; it started at q = 0). Without a reveal (lead 0) the start is q = 0.10:
# q = 0.14 is x = 0.04 / 0.18 = 0.2222, 1 - 0.7778^2 = 0.39506; q = 0.19 is x = 0.5, 0.75; q = 0.04 is still 0. With the 0.15 s reveal
# the entry is q = 0.15, so q = 0.29 reads 0.39506 and q = 0.15 reads 0. The slot ends on the tightened cell. It never settles
# back: q = 0.82 and q = 5 read 1.0.
# Mutation: drop the tighten delay and q = 0.04 reads 0.39506, not 0. Settle back after 0.5 s and q = 5 reads 0.
static func _t_binding_tightened() -> Dictionary:
	var m := _parked()
	_walk(m, [{ "type": "binding", "col": 1, "row": 0, "triggered": true }], [_beat("binding", 1, 0, 1, "missed")])
	var screen := m[1] as StageExploreScreen
	var b := _board(m)
	_tween(m).custom_step(0.17)   # the reveal started at 0.15 s: the relaxed tile is on the board
	if b.get_cell_atlas_coords(Vector2i(1, 0)) != BINDING or b.get_cell_source_id(Vector2i(1, 0)) != 1:
		return _fail(m, "the relaxed tile must show during the beat, got %s" % str(b.get_cell_atlas_coords(Vector2i(1, 0))))
	var tight := (screen.get("_hazard_fx") as Node2D).get_child(0).get_node("Tight") as Sprite2D
	var spec := { "type": "binding", "mode": "missed", "tighten": true }
	screen.call("_apply_fx", 0.04, 0, spec)
	if tight.visible:
		return _fail(m, "q=0.04 tight alpha %f, want 0: the tighten waits 0.10 s after the party enters" % tight.modulate.a)
	screen.call("_apply_fx", 0.14, 0, spec)
	if not (tight.visible and _near(tight.modulate.a, 0.39506, 0.0001)):
		return _fail(m, "q=0.14 tight alpha %f, want 0.39506" % tight.modulate.a)
	screen.call("_apply_fx", 0.19, 0, spec)
	if not (tight.visible and _near(tight.modulate.a, 0.75)):
		return _fail(m, "q=0.19 tight alpha %f, want 0.75" % tight.modulate.a)
	screen.call("_apply_fx", 0.29, 0, spec.merged({ "lead": 0.15 }))
	if not (tight.visible and _near(tight.modulate.a, 0.39506, 0.0001)):
		return _fail(m, "lead 0.15, q=0.29 tight alpha %f, want 0.39506" % tight.modulate.a)
	for q in [0.82, 5.0]:
		if not _near(float(BoardHazardCue.frame("binding", "missed", true, q, {})["tight"]), 1.0):
			return _fail(m, "the tightened frame must stay at q=%f" % q)
	screen.call("_end_fx", 0)
	var ok: bool = b.get_cell_atlas_coords(Vector2i(1, 0)) == TIGHT and not tight.get_parent().visible
	m[0].free()
	return { "ok": ok, "error": "the beat must end on the tightened cell with the slot hidden" }


# Reduced motion shows the resolved board at once: nothing held, no slot used, the triggered binding cell is the tightened
# frame, the walk is not held and not lengthened (0.5 s). Mutation: ignore StopMarkMotion.reduced in _plan_hazard_beats and the cell
# reads relaxed/floor, and the walk is 0.6333 s.
static func _t_reduced() -> Dictionary:
	StopMarkMotion.reduced = true
	var m := _parked()
	_walk(m, [{ "type": "binding", "col": 1, "row": 0, "triggered": true }, { "type": "unstable", "col": 2, "row": 0, "triggered": false }],
		[_beat("binding", 1, 0, 1, "missed"), _beat("unstable", 2, 0, 2, "noticed", "ama")])
	StopMarkMotion.reduced = false
	var b := _board(m)
	var keys: Array = (m[1] as StageExploreScreen).get("_fx_keys")
	var ok: bool = _held(m).is_empty() and b.get_cell_atlas_coords(Vector2i(1, 0)) == TIGHT and b.get_cell_atlas_coords(Vector2i(2, 0)) == UNSTABLE \
		and keys.all(func(k: String) -> bool: return k == "")
	if ok:
		var n := 0
		var tw := _tween(m)
		while n < 600 and tw.custom_step(0.01):
			n += 1
		ok = n * 0.01 < 0.52   # no approach lengthening: 0.5 s, not 0.6333 s
	m[0].free()
	return { "ok": ok, "error": "reduced motion must show tightened (1,0), unstable (2,0), hold nothing and not pause the walk" }


# Hand-computed from the defaults (calculator values, 5 digits). Unstable: q=0 alpha 0 scale 0.88; q=0.075 e=0.75, alpha 0.75,
# scale 0.97; q=0.15..0.40 alpha 1; q=0.61 alpha 1 - 0.21 / 0.42 = 0.5; q=0.82 alpha 0. Burning: even 0.082 s slots show the
# gouache overlay, odd slots the plain one at 0.7: q=0.04 a=0.5 * (0.85 + 0.15 sin 2.4) = 0.47566; q=0.09 b = 0.7 * (0.85 +
# 0.15 sin 5.4) = 0.51386; q=0.66 envelope 0.5. Binding: tight from q = 0 over 0.18 s: 0 at q=0, 0.39506 at q=0.04 (x = 0.2222, 1 - 0.7778^2),
# 0.75 at q=0.09 (x = 0.5), 1 at q=0.18; with the 0.10 s delay (U4c) the same values come 0.10 s later: 0 at q=0.04 and q=0.10,
# 0.39506 at q=0.14, 0.75 at q=0.19, 1 at q=0.28.
# Mutation: start the burning alternation on the plain overlay (slot parity flipped) and q=0.04 reads b, not a. Drop the tighten
# delay and the binding values read 0.10 s early.
static func _t_curves() -> Dictionary:
	var e: Array[String] = []
	var u := func(q: float) -> Dictionary: return BoardHazardCue.frame("unstable", "missed", false, q, {})
	var bn := func(q: float) -> Dictionary: return BoardHazardCue.frame("burning", "missed", false, q, {})
	if not (_near(u.call(0.0)["unstable"], 0.0) and _near(u.call(0.0)["unstable_scale"], 0.88)):
		e.append("unstable q=0")
	if not (_near(u.call(0.075)["unstable"], 0.75) and _near(u.call(0.075)["unstable_scale"], 0.97)):
		e.append("unstable q=0.075")
	if not (_near(u.call(0.15)["unstable"], 1.0) and _near(u.call(0.4)["unstable"], 1.0) and _near(u.call(0.15)["unstable_scale"], 1.0)):
		e.append("unstable hold")
	if not (_near(u.call(0.61)["unstable"], 0.5) and _near(u.call(0.82)["unstable"], 0.0) and _near(u.call(1.0)["unstable"], 0.0)):
		e.append("unstable fade")
	if not (_near(bn.call(0.04)["burn_a"], 0.47566, 0.0001) and bn.call(0.04)["burn_b"] == 0.0):
		e.append("burning q=0.04")
	if not (_near(bn.call(0.09)["burn_b"], 0.51386, 0.0001) and bn.call(0.09)["burn_a"] == 0.0):
		e.append("burning q=0.09")
	if not _near(bn.call(0.66)["burn_a"], 0.49595, 0.0001):
		e.append("burning fade q=0.66")
	var side := ""
	for q in [0.1, 0.2, 0.3, 0.35]:
		side += "b" if float(bn.call(q)["burn_b"]) > 0.0 and float(bn.call(q)["burn_a"]) == 0.0 else ("a" if float(bn.call(q)["burn_a"]) > 0.0 and float(bn.call(q)["burn_b"]) == 0.0 else "?")
	if side != "baba":
		e.append("burning alternation %s, want baba" % side)
	var t := func(q: float) -> float: return float(BoardHazardCue.frame("binding", "missed", true, q, {})["tight"])
	if not (_near(t.call(0.04), 0.0) and _near(t.call(0.10), 0.0) and _near(t.call(0.14), 0.39506, 0.0001) and _near(t.call(0.19), 0.75) and _near(t.call(0.28), 1.0)):
		e.append("binding tighten")
	var noticed := BoardHazardCue.frame("burning", "noticed", false, 0.3, {})
	if not (noticed["burn_a"] == 0.0 and noticed["burn_b"] == 0.0 and _near(noticed["old"], 0.0) and _near(BoardHazardCue.frame("burning", "noticed", false, 0.2, {})["old"], 0.5)):
		e.append("noticed has no cue, swap 0.1 + 0.2")
	if not (BoardHazardCue.release_step(2, 3) == 2 and BoardHazardCue.release_step(9, 3) == 3 and BoardHazardCue.release_step(-1, 3) == 0 \
			and BoardHazardCue.release_step(5, 0) == 1):
		e.append("release_step clamp")
	if not (BoardHazardCue.should_play(3, -1) and not BoardHazardCue.should_play(3, 3)):
		e.append("should_play")
	if not (_near(BoardHazardCue.total_seconds("unstable", "missed", false, {}), 0.82) and _near(BoardHazardCue.total_seconds("binding", "missed", true, {}), 0.28) \
			and _near(BoardHazardCue.total_seconds("unstable", "noticed", false, {}), 0.3)):
		e.append("total_seconds")
	return { "ok": e.is_empty(), "error": ", ".join(e) }



## The push is read from the path tail. Mutation checks: drop the `maxi(absi(d.x), absi(d.y)) == 1` test and the far cell (1,1) pushes;
## drop the `hazard_note == "burned"` condition and the spent burn impacts.
static func _t_token_plan() -> Dictionary:
	var e: Array[String] = []
	var un := { "type": "unstable", "col": 3, "row": 1, "triggered": true }
	var bn := { "type": "binding", "col": 3, "row": 1, "triggered": true }
	var bu := { "type": "burning", "col": 2, "row": 1, "triggered": true }
	var slip := BoardHazardCue.token_plan([{ "col": 3, "row": 1 }, { "col": 2, "row": 1 }], [un], "slipped")
	if not (slip["push"] and slip["from"] == Vector2i(3, 1) and slip["to"] == Vector2i(2, 1) and slip["step"] == 2 and slip["impact"] == ""):
		e.append("slip %s" % str(slip))
	if (slip["to"] as Vector2i) - (slip["from"] as Vector2i) != Vector2i(-1, 0):
		e.append("push direction must be (-1, 0)")
	var held := BoardHazardCue.token_plan([{ "col": 3, "row": 1 }], [un], "held")
	if held["push"] or held["impact"] != "":
		e.append("a path that ends on the unstable cell has no push")
	var far := BoardHazardCue.token_plan([{ "col": 3, "row": 1 }, { "col": 1, "row": 1 }], [un], "slipped")
	if far["push"]:
		e.append("a non-adjacent last cell is not a slip")
	var bind := BoardHazardCue.token_plan([{ "col": 3, "row": 0 }, { "col": 3, "row": 1 }], [bn], "held")
	if bind["push"] or bind["impact"] != "binding" or bind["impact_step"] != 2:
		e.append("binding impact %s" % str(bind))
	var chain := BoardHazardCue.token_plan([{ "col": 3, "row": 1 }, { "col": 2, "row": 1 }], [un, bu], "burned")
	if not (chain["push"] and chain["impact"] == "burning" and chain["impact_step"] == 2):
		e.append("chained burning %s" % str(chain))
	if BoardHazardCue.token_plan([], [un], "")["push"] or BoardHazardCue.token_plan([{ "col": 3, "row": 1 }], [], "held")["impact"] != "":
		e.append("empty path or no known hazard plans nothing")
	# A hazard that did not fire gives no impact: a burn the ledger already spent leaves the note "slipped" (core writes none).
	var spent := BoardHazardCue.token_plan([{ "col": 3, "row": 1 }, { "col": 2, "row": 1 }], [un, bu], "slipped")
	if spent["impact"] != "" or not spent["push"]:
		e.append("a burn that did not fire must not impact: %s" % str(spent))
	if BoardHazardCue.token_plan([{ "col": 3, "row": 0 }, { "col": 3, "row": 1 }], [bn], "")["impact"] != "" \
			or BoardHazardCue.token_plan([{ "col": 3, "row": 0 }, { "col": 3, "row": 1 }], [bn], "burned")["impact"] != "":
		e.append("binding impacts only on note held")
	var beats := [{ "col": 3, "row": 1, "trapped": true }, { "col": 5, "row": 5, "trapped": false }]
	if not (BoardHazardCue.is_trapped(beats, Vector2i(3, 1)) and not BoardHazardCue.is_trapped(beats, Vector2i(5, 5)) and not BoardHazardCue.is_trapped([], Vector2i(3, 1))):
		e.append("is_trapped")
	return { "ok": e.is_empty(), "error": ", ".join(e) }


## Defaults: stop 0.10, slide 0.14, settle 0.10, telegraph 0.10, hit-stop 0.06, flash 0.85 falling over 0.20 s.
## The shake kinds are read from a NON-default table, so a mistyped key reads its default and fails.
static func _t_token_timing() -> Dictionary:
	var e: Array[String] = []
	if not (_near(BoardHazardCue.push_total_seconds(false, {}), 0.34) and _near(BoardHazardCue.push_total_seconds(true, {}), 0.44)):
		e.append("push totals 0.34 and 0.44")
	if not (_near(BoardHazardCue.camera_extra_seconds({}), 0.5) and BoardHazardCue.label_dark(0.31, {}) and not BoardHazardCue.label_dark(0.3, {})):
		e.append("camera extra 0.5 (rest 0.20 + catch-up 0.30); label flips above 0.3 only")
	if not (_near(BoardHazardCue.impact_seconds({}), 0.26) and _near(BoardHazardCue.impact_seconds({ "hazard_token_flash_seconds": 0.5 }), 0.56)):
		e.append("impact total = hit-stop + hazard_token_flash_seconds (0.26; 0.56 with a 0.5 s flash)")
	if not _near(BoardHazardCue.flash_alpha("burning", 0.31, { "hazard_token_flash_seconds": 0.5 }), 0.425):
		e.append("the flash falls over hazard_token_flash_seconds")
	var cfg := {}
	var want := {}
	var i := 0
	for kind in ["unstable", "binding", "burning", "readiness"]:
		var p := "readiness_shake_" if kind == "readiness" else "hazard_shake_%s_" % kind
		i += 1
		cfg[p + "strength"] = 0.11 * i
		cfg[p + "seconds"] = 0.13 * i
		cfg[p + "cycles"] = 1.7 * i
		cfg[p + "decay"] = 2.3 * i
		want[kind] = [0.11 * i, 0.13 * i, 1.7 * i, 2.3 * i]
	cfg["hazard_token_hitstop_seconds"] = 0.09
	for kind in want:
		var mo := BoardHazardCue.shake_motion(kind, cfg)
		var w: Array = want[kind]
		var delay := 0.0 if kind == "readiness" else 0.09
		if not (_near(BoardHazardCue.shake_strength(kind, cfg), w[0]) and _near(mo["seconds"], w[1]) and _near(mo["cycles"], w[2]) \
				and _near(mo["decay"], w[3]) and _near(mo["delay"], delay)):
			e.append("%s shake reads its own keys and delay %.2f: %s" % [kind, delay, str(mo)])
	if not (_near(BoardHazardCue.flash_alpha("burning", 0.0, {}), 0.85) and _near(BoardHazardCue.flash_alpha("burning", 0.06, {}), 0.85) \
			and _near(BoardHazardCue.flash_alpha("burning", 0.16, {}), 0.425) and _near(BoardHazardCue.flash_alpha("burning", 0.26, {}), 0.0)):
		e.append("burning flash holds 0.85 through the hit-stop then falls to 0 over 0.20")
	if BoardHazardCue.flash_alpha("binding", 0.0, {}) != 0.0:
		e.append("binding does not flash")
	return { "ok": e.is_empty(), "error": ", ".join(e) }


## PATH is (1,0) (2,0) (2,1) over an unstable cell (2,0): the last cell is the slip, a push. Two walked steps share the 0.5 s walk,
## the entering segment of the unstable cell takes 0.30 s, not 0.25 s (U4c: 0.55 s walk), the push adds stop 0.10 + slide 0.14 + settle 0.10 +
## camera rest 0.20 + catch-up 0.30 (1.39 s in all), and only two step diamonds are spent. Reduced motion jumps: no push time.
## Mutation check: in token_plan drop `plan.merge({ "push": true ...` and the walk spends three diamonds and takes 0.5 s. Drop the approach
## minimum and the walk is 1.34 s.
static func _t_push_segment() -> Dictionary:
	var out: Array[String] = []
	for reduced in [false, true]:
		StopMarkMotion.reduced = reduced
		var m := _parked()
		_walk(m, [{ "type": "unstable", "col": 2, "row": 0, "triggered": true }], [_beat("unstable", 2, 0, 2, "missed")])
		StopMarkMotion.reduced = false
		var tw := _tween(m)
		var n := 0
		while n < 600 and tw.custom_step(0.01):
			n += 1
		var seconds := n * 0.01
		var spent := int(((m[1] as StageExploreScreen).get("_step_progress_bar") as Object).get("_spent"))
		var want := 0.5 if reduced else 1.39
		if absf(seconds - want) > 0.03:
			out.append("reduced=%s: walk took %.2f s, want %.2f" % [str(reduced), seconds, want])
		if spent != 2:
			out.append("reduced=%s: %d step diamonds spent, want 2 (the push is not a step)" % [str(reduced), spent])
		m[0].free()
	return { "ok": out.is_empty(), "error": ", ".join(out) }


## Seconds from the walk start until each key is no longer held. `-1` when it never is.
static func _release_times(tw: Tween, m: Array, keys: Array) -> Dictionary:
	var out := {}
	var n := 0
	while n < 600 and out.size() < keys.size():
		for k in keys:
			if not out.has(k) and not (m[1] as StageExploreScreen).get("_held").has(k):
				out[k] = n * 0.01
		if not tw.custom_step(0.01):
			break
		n += 1
	return out


static func _unstable_a() -> Dictionary:
	return { "type": "unstable", "col": 2, "row": 0, "triggered": true }


## F1. A walk without a push, then a walk with one: B on the slip cell must wait for the push (0.25 + 0.30 + 0.34 = 0.89 s), A is
## released half a tile before the party enters its cell: 0.25 + 0.30 - 0.15 = 0.40 s. Mutation check: assign `_token_plan` after
## `_beat_holds(seg_total)` and B is released at 0.55 s, with the old plan.
static func _t_plan_before_holds() -> Dictionary:
	var m := _parked()
	_walk(m, [], [], 1, Vector2i(1, 1))
	_walk(m, [_unstable_a(), { "type": "burning", "col": 2, "row": 1, "triggered": true }],
		[_beat("unstable", 2, 0, 2, "missed"), _beat("burning", 2, 1, 2, "noticed", "e1")], 2, Vector2i(2, 1), "burned")
	var tw := _tween(m)
	var t := _release_times(tw, m, ["2,0", "2,1"])
	m[0].free()
	var a: float = t.get("2,0", -1.0)
	var b: float = t.get("2,1", -1.0)
	var ok := _near(a, 0.4, 0.02) and _near(b, 0.89, 0.02)
	return { "ok": ok, "error": "A released at %.2f s (want 0.40), B at %.2f s (want 0.89)" % [a, b] }


## Length of a walk over the unstable cell A at (2,0), with `beats`.
static func _walk_seconds(beats: Array) -> float:
	var m := _parked()
	_walk(m, [_unstable_a()], beats)
	var tw := _tween(m)
	var n := 0
	while n < 600 and tw.custom_step(0.01):
		n += 1
	m[0].free()
	return n * 0.01


## F2 (2). The trap telegraph reaches the screen through the HAZARD cell: a trapped beat on (2,0) adds 0.10 s, one on the slip cell (2,1) adds nothing.
## Mutation check: read `_token_plan["to"]` instead of `["from"]` in the `is_trapped` call.
static func _t_trap_telegraph() -> Dictionary:
	var plain := _walk_seconds([_beat("unstable", 2, 0, 2, "missed")])
	var trapped := _walk_seconds([_beat("unstable", 2, 0, 2, "missed").merged({ "trapped": true })])
	var on_slip := _walk_seconds([_beat("unstable", 2, 0, 2, "missed"), _beat("unstable", 2, 1, 2, "missed").merged({ "trapped": true })])
	var ok := _near(plain, 1.39, 0.02) and _near(trapped - plain, 0.10, 0.02) and _near(on_slip - plain, 0.0, 0.02)
	return { "ok": ok, "error": "plain %.2f (want 1.39), trapped %.2f (want +0.10), trapped on the slip cell %.2f (want +0.00)" % [plain, trapped, on_slip] }


## F2 (1), U7 D-119. A shake moves the camera offset only: the token, its display_position(), the follow focus and the camera
## position all stay where they are. Mutation check: write the shake into `position` instead of `offset`.
static func _t_camera_unshaken() -> Dictionary:
	var m := _parked()
	var s := m[1] as StageExploreScreen
	var layer := s.get("_party_layer") as Node2D
	var board := _board(m)
	var cam := s.camera
	cam.follow_party()
	s.call("_push_camera_follow_target")
	var cam_pos := cam.position
	var layer_pos := layer.position
	cam.shake({ "seconds": 0.3, "cycles": 2.0, "decay": 4.0, "delay": 0.0 }, "k", 1.0, Vector2.RIGHT)
	cam._process(0.04)
	var shook := cam.offset.length() > 0.5
	var want := board.map_to_local(Vector2i(0, 0))
	var got := layer.call("display_position") as Vector2
	var focus := s.call("_party_token_world") as Vector2
	# The follow lerps toward the token: with the camera already on it, a shake must not move it.
	var ok := shook and got.is_equal_approx(want) and focus.is_equal_approx(board.to_global(want)) and layer.position == layer_pos \
		and cam.position.is_equal_approx(cam_pos)
	m[0].free()
	return { "ok": ok, "error": "shook %s; display_position %s, focus %s (want %s); camera %s (was %s)" % [shook, got, focus, want, cam.position if is_instance_valid(cam) else Vector2.ZERO, cam_pos] }


## F2 (3) and F4. The burning flash plays on the screen path, and only when core says the burn fired (note "burned").
## Mutation checks: pass 0.0 as the flash in `_apply_token_impact`; drop the note test in token_plan.
## U4c-2: the known burning end cell is entered by a 0.30 s step (walk 0.6333 s), so the flash is read at 0.66 s, not 0.53 s.
static func _t_burn_flash_on_screen() -> Dictionary:
	var out: Array[String] = []
	for note in ["burned", "slipped"]:
		var m := _parked()
		_walk(m, [{ "type": "burning", "col": 2, "row": 1, "triggered": true }], [], 1, Vector2i(2, 1), note)
		(_tween(m)).custom_step(0.66)
		var layer := (m[1] as StageExploreScreen).get("_party_layer") as Node2D
		var flash := float(layer.get("_flash"))
		var dark := bool(layer.get("_label_dark"))
		m[0].free()
		if note == "burned" and not (_near(flash, 0.85) and dark):
			out.append("fired burn: flash %.2f (want 0.85), dark label %s" % [flash, str(dark)])
		if note == "slipped" and flash != 0.0:
			out.append("a burn that did not fire flashed %.2f" % flash)
	return { "ok": out.is_empty(), "error": ", ".join(out) }


## A. Timeline of the unstable push (walk 0.55, stop 0.10, slide 0.14, settle 0.10 ends 0.89, linger from slide end 0.79 to 1.09,
## catch-up to 1.39). The camera focus stays on the hazard cell through the stop, slide and linger, eases to the slip cell, and the hold ends.
## Reduced motion never holds. Mutation check: delete `_travel_tween.tween_callback(_hold_camera)`.
static func _t_camera_linger() -> Dictionary:
	var out: Array[String] = []
	var m := _parked()
	var s := m[1] as StageExploreScreen
	var board := _board(m)
	_walk(m, [_unstable_a()], [_beat("unstable", 2, 0, 2, "missed")])
	var tw := _tween(m)
	var hazard := board.to_global(board.map_to_local(Vector2i(2, 0)))
	var slip := board.to_global(board.map_to_local(Vector2i(2, 1)))
	tw.custom_step(1.0)
	if not (bool(s.get("_cam_hold")) and (s.call("_party_token_world") as Vector2).is_equal_approx(hazard)):
		out.append("at 1.00 s the camera must still look at the hazard cell")
	tw.custom_step(0.24)
	var mid := s.call("_party_token_world") as Vector2
	if not (mid.distance_to(hazard) > 1.0 and mid.distance_to(slip) > 1.0):
		out.append("at 1.24 s the camera must be between the cells, got %s" % str(mid))
	tw.custom_step(0.5)
	if bool(s.get("_cam_hold")):
		out.append("after the walk the camera must follow the token again")
	m[0].free()
	StopMarkMotion.reduced = true
	var r := _parked()
	_walk(r, [_unstable_a()], [_beat("unstable", 2, 0, 2, "missed")])
	StopMarkMotion.reduced = false
	_tween(r).custom_step(0.6)
	if bool((r[1] as StageExploreScreen).get("_cam_hold")):
		out.append("reduced motion must not hold the camera")
	r[0].free()
	return { "ok": out.is_empty(), "error": ", ".join(out) }


## F-A. A noticed beat on the slip cell holds the walk 0.4 s (release 0.89, hold to 1.29). The camera does not wait for it: the focus leaves the
## hazard cell at 1.09 s (slide end 0.79 + linger 0.30) and arrives at 1.39 s, and the tween ends at max(1.29, 1.39) = 1.39 s.
## At 1.24 s the ease-out is at q = 0.35, t = 0.5, 0.75 of the way. Mutation check: drop `.parallel()` in `_add_camera_catchup` (the catch-up then
## waits for the hold: leaves at 1.29 s, tween ends at 1.79 s).
static func _t_camera_independent_of_hold() -> Dictionary:
	var out: Array[String] = []
	var m := _parked()
	var s := m[1] as StageExploreScreen
	var board := _board(m)
	_walk(m, [_unstable_a(), { "type": "burning", "col": 2, "row": 1, "triggered": true }],
		[_beat("unstable", 2, 0, 2, "missed"), _beat("burning", 2, 1, 2, "noticed", "e1")], 1, Vector2i(2, 1), "")
	var tw := _tween(m)
	var hazard := board.to_global(board.map_to_local(Vector2i(2, 0)))
	var slip := board.to_global(board.map_to_local(Vector2i(2, 1)))
	tw.custom_step(1.09)
	if not (s.call("_party_token_world") as Vector2).is_equal_approx(hazard):
		out.append("at 1.09 s the camera must still be on the hazard cell")
	tw.custom_step(0.15)
	var mid := s.call("_party_token_world") as Vector2
	if not mid.is_equal_approx(hazard.lerp(slip, 0.75)):
		out.append("at 1.24 s the camera must be 0.75 of the way (got %s, want %s)" % [str(mid), str(hazard.lerp(slip, 0.75))])
	var n := 0
	var end := 1.24
	while n < 300 and tw.custom_step(0.01):
		n += 1
		end += 0.01
	if absf(end - 1.39) > 0.03:
		out.append("tween ends at %.2f s, want 1.39" % end)
	m[0].free()
	return { "ok": out.is_empty(), "error": ", ".join(out) }


## U4c. Step times. Base 0.5 s over 3 steps is 0.1667 s; a step that enters a missed cell takes 0.30 s, so [0.1667, 0.30, 0.1667] is 0.6333 s. A base above
## the minimum stays (0.5 stays 0.5). The push segment is 0 s. Six steps of 0.0833 s: N = 0, 1, 3 hazard steps give 0.5, 0.7167, 1.15 s,
## i.e. (6 - N) * 0.0833 + N * 0.30. The reveal is half the approach, at least 0.15 s and at most the segment: 0.30 -> 0.15, 0.40 -> 0.20, 0.20 -> 0.15, 0.10 -> 0.10.
## Mutation check: use `base` for every segment in segment_seconds and the first total reads 0.5; drop the `minf(..., approach)` and 0.10 reads 0.15.
static func _t_approach_segments() -> Dictionary:
	var e: Array[String] = []
	var sum := func(a: Array) -> float:
		var t := 0.0
		for v in a:
			t += float(v)
		return t
	var third := 0.5 / 3.0
	var plain := BoardHazardCue.segment_seconds(third, [false, true, false], false, {})
	if not (_near(plain[0], third) and _near(plain[1], 0.3) and _near(plain[2], third) and _near(sum.call(plain), 0.63333, 0.0005)):
		e.append("segments %s, want [0.1667, 0.30, 0.1667]" % str(plain))
	if not _near(BoardHazardCue.segment_seconds(0.5, [true], false, {})[0], 0.5):
		e.append("a base above the minimum stays")
	var pushed := BoardHazardCue.segment_seconds(0.25, [true, false], true, {})
	if not (_near(pushed[0], 0.3) and pushed[1] == 0.0):
		e.append("push segment %s, want [0.30, 0.0]" % str(pushed))
	var six := 0.5 / 6.0
	for want in [[0, 0.5], [1, 0.71667], [3, 1.15]]:
		var flags: Array = []
		for i in 6:
			flags.append(i < int(want[0]))
		var total: float = sum.call(BoardHazardCue.segment_seconds(six, flags, false, {}))
		if not _near(total, float(want[1]), 0.0005):
			e.append("N=%d total %.4f, want %.4f" % [want[0], total, want[1]])
	for pair in [[0.3, 0.15], [0.4, 0.2], [0.2, 0.15], [0.1, 0.1]]:
		if not _near(BoardHazardCue.reveal_lead(pair[0], {}), pair[1]):
			e.append("reveal_lead(%.2f) = %.3f, want %.2f" % [pair[0], BoardHazardCue.reveal_lead(pair[0], {}), pair[1]])
	return { "ok": e.is_empty(), "error": ", ".join(e) }


## U4c. The reveal of a missed hazard, lead 0.15 s. The tile shows nothing of the hazard before the release: at q = 0 the old tile is whole
## for all three types. Old alpha is 1 - q / 0.15: 0.5 at q = 0.075 and 0 when the party enters (q = 0.15). Unstable: the cue is
## in over the reveal: q = 0.075 is cue_q 0.075, easeOut(0.5) = 0.75, scale 0.97; q = 0.15 is full (1.0, scale 1). After entry it runs as before:
## q = 0.15 + 0.46 reads 0.5 (cue_q 0.61). Burning: q = 0.075 is cue_q 0.075 * 0.08 / 0.15 = 0.04, gouache 0.47566. A lead of 0.30 stretches it:
## q = 0.15 reads cue_q 0.075 again. Noticed ignores the lead (old alpha 0.5 at q = 0.2). Totals: unstable 0.15 + 0.82 - 0.15 = 0.82, burning
## 0.15 + 0.82 - 0.08 = 0.89, binding 0.15 + 0.10 + 0.18 = 0.43, no lead keeps 0.82.
## Mutation check: build the old alpha from the 0.08 s swap in `frame` and q = 0.075 reads 0; use q as the cue clock and the unstable value at q = 0.075 reads 1.0, not 0.75.
static func _t_reveal_curve() -> Dictionary:
	var e: Array[String] = []
	for type in ["unstable", "burning", "binding"]:
		var f := BoardHazardCue.frame(type, "missed", type == "binding", 0.0, {}, 0.15)
		if not (_near(f["old"], 1.0) and f["unstable"] == 0.0 and f["burn_a"] == 0.0 and f["burn_b"] == 0.0 and f["tight"] == 0.0):
			e.append("%s shows the hazard at q = 0" % type)
		var half := BoardHazardCue.frame(type, "missed", type == "binding", 0.075, {}, 0.15)
		var entry := BoardHazardCue.frame(type, "missed", type == "binding", 0.15, {}, 0.15)
		if not (_near(half["old"], 0.5) and _near(entry["old"], 0.0)):
			e.append("%s old alpha %.3f at half, %.3f at entry; want 0.5 and 0" % [type, half["old"], entry["old"]])
	var u := func(q: float, lead: float) -> Dictionary: return BoardHazardCue.frame("unstable", "missed", false, q, {}, lead)
	if not (_near(u.call(0.075, 0.15)["unstable"], 0.75) and _near(u.call(0.075, 0.15)["unstable_scale"], 0.97)):
		e.append("unstable half")
	if not (_near(u.call(0.15, 0.15)["unstable"], 1.0) and _near(u.call(0.15, 0.15)["unstable_scale"], 1.0)):
		e.append("unstable full on entry")
	if not _near(u.call(0.15 + 0.46, 0.15)["unstable"], 0.5):
		e.append("unstable fades as before after entry")
	if not _near(u.call(0.15, 0.30)["unstable"], 0.75):
		e.append("a 0.30 s reveal stretches the build-up")
	var b := BoardHazardCue.frame("burning", "missed", false, 0.075, {}, 0.15)
	if not (_near(b["burn_a"], 0.47566, 0.0001) and b["burn_b"] == 0.0):
		e.append("burning half %s" % str(b))
	if not _near(BoardHazardCue.frame("unstable", "noticed", false, 0.2, {}, 0.15)["old"], 0.5):
		e.append("noticed ignores the lead")
	if not (_near(BoardHazardCue.total_seconds("unstable", "missed", false, {}, 0.15), 0.82) and _near(BoardHazardCue.total_seconds("burning", "missed", false, {}, 0.15), 0.89) \
			and _near(BoardHazardCue.total_seconds("binding", "missed", true, {}, 0.15), 0.43) and _near(BoardHazardCue.total_seconds("unstable", "missed", false, {}), 0.82)):
		e.append("total_seconds with a lead")
	return { "ok": e.is_empty(), "error": ", ".join(e) }


## U4c. The party enters the binding cell, 0.10 s later the tightened frame starts (0.18 s), and the shake starts only after it ends. Walk (1,0) over
## 0.5 s: the segment is 0.5 s, the reveal starts at 0.25 s, the party enters at 0.5 s, the tile is tight at 0.5 + 0.28 = 0.78 s. The shake waits
## 0.22 s, then the 0.06 s hit-stop: it starts at 0.78 s. The wait is 0.10 + 0.18 - 0.06 = 0.22 s. Reading is at the first 0.01 s step with an offset.
## Mutation check: return 0 from binding_shake_wait and the shake starts at 0.56 s.
static func _t_binding_after_entry() -> Dictionary:
	var m := _parked()
	_walk(m, [{ "type": "binding", "col": 1, "row": 0, "triggered": true }], [_beat("binding", 1, 0, 1, "missed")], 1, Vector2i(1, 0), "held", [{ "col": 1, "row": 0 }])
	var cam := (m[1] as StageExploreScreen).camera
	var tw := _tween(m)
	var start := -1.0
	var n := 0
	while n < 300 and start < 0.0:
		tw.custom_step(0.01)
		cam._process(0.01)
		n += 1
		if cam.offset.length() > 0.0:
			start = n * 0.01
	m[0].free()
	var tight_done := 0.5 + BoardHazardCue.total_seconds("binding", "missed", true, {}, 0.25) - 0.25
	var ok := _near(start, 0.78, 0.03) and start >= tight_done - 0.015 and _near(BoardHazardCue.binding_shake_wait({}), 0.22)
	return { "ok": ok, "error": "shake starts at %.2f s (want 0.78, not before the tile is tight at %.2f s)" % [start, tight_done] }


## U4c. The missed beat of step 1 is released half a tile before the party enters the cell: segment 1 takes 0.30 s, so at 0.15 s, not at 0.30 s.
## Mutation check: release at the segment end and the time reads 0.30 s.
static func _t_reveal_release_time() -> Dictionary:
	var m := _parked()
	_walk(m, [{ "type": "unstable", "col": 1, "row": 0, "triggered": true }], [_beat("unstable", 1, 0, 1, "missed")])
	var t := _release_times(_tween(m), m, ["1,0"])
	m[0].free()
	var at: float = t.get("1,0", -1.0)
	return { "ok": _near(at, 0.15, 0.02), "error": "released at %.2f s, want 0.15" % at }


## U4c-2. The step that enters a hazard known from an earlier Advance, read from the path tail. PATH ends on (2,1): a known binding there with note
## "held" gives step 3 (index 2 + 1). No note (a burn core did not fire) gives nothing. A cell with a beat this Advance is skipped. With a push the hazard
## is the cell before the slip: path (2,0) (2,1), unstable (2,0), note "slipped" gives step 1. A known cell that is not the end cell gives nothing.
## Mutation check: ignore `hazard_note == ""` and the second case returns a step.
static func _t_known_approach_pure() -> Dictionary:
	var e: Array[String] = []
	var bind := [{ "col": 2, "row": 1, "type": "binding", "triggered": true }]
	var a := BoardHazardCue.known_approach(PATH, bind, "held", {})
	if not (a.size() == 1 and a[0]["step"] == 3 and a[0]["key"] == "2,1" and a[0]["type"] == "binding"):
		e.append("end cell %s" % str(a))
	if not BoardHazardCue.known_approach(PATH, bind, "", {}).is_empty():
		e.append("no note, no approach")
	if not BoardHazardCue.known_approach(PATH, bind, "held", { "2,1": true }).is_empty():
		e.append("a beat cell is skipped")
	var push := BoardHazardCue.known_approach([{ "col": 2, "row": 0 }, { "col": 2, "row": 1 }], [{ "col": 2, "row": 0, "type": "unstable", "triggered": true }], "slipped", {})
	if not (push.size() == 1 and push[0]["step"] == 1):
		e.append("push hazard %s" % str(push))
	if not BoardHazardCue.known_approach(PATH, [{ "col": 1, "row": 0, "type": "burning", "triggered": true }], "burned", {}).is_empty():
		e.append("a passed-through known cell is not an entry")
	return { "ok": e.is_empty(), "error": ", ".join(e) }


## Prior snapshot with `before` known, then the walk of PATH to (2,1) with `after` known and `note`. Returns [mount, seconds the walk tween runs].
static func _known_walk(before: Array, after: Array, beats: Array, note: String, path: Array = PATH) -> Array:
	var m := StageStopUITests._mount(StageHazardUITests.StageScene)
	(m[1] as StageExploreScreen).set_snapshot({ "type": "flow.stage_explore", "data": StageHazardUITests._data(before), "actions": {} })
	_walk(m, after, beats, 1, Vector2i(2, 1), note, path)
	return m


static func _length(m: Array) -> float:
	var tw := _tween(m)
	var n := 0
	while n < 600 and tw.custom_step(0.01):
		n += 1
	return n * 0.01


## U4c-2. Known binding, not yet triggered (the board showed the relaxed frame). PATH over 3 steps: [0.1667, 0.1667, 0.30] = 0.6333 s, then the shake
## waits 0.22 s and runs 0.26 s: 1.1133 s. Until the party enters (0.6333 s) the cell is the relaxed tile and `_relaxed` holds it; just after, a slot
## plays the tighten for that cell. Mutation check: drop `_relaxed.has(...)` from the shake wait and the walk is 0.89 s.
static func _t_known_binding() -> Dictionary:
	var before := [{ "type": "binding", "col": 2, "row": 1, "triggered": false }]
	var m := _known_walk(before, [{ "type": "binding", "col": 2, "row": 1, "triggered": true }], [], "held")
	var s := m[1] as StageExploreScreen
	var cell := Vector2i(2, 1)
	var b := _board(m)
	var e: Array[String] = []
	if b.get_cell_atlas_coords(cell) != BINDING or not (s.get("_relaxed") as Dictionary).has("2,1"):
		e.append("the cell must show the relaxed frame until entry")
	var tw := _tween(m)
	tw.custom_step(0.60)
	if str((s.get("_fx_keys") as Array)[0]) != "":
		e.append("no slot before entry")
	tw.custom_step(0.05)
	if str((s.get("_fx_keys") as Array)[0]) != "2,1" or (s.get("_relaxed") as Dictionary).has("2,1"):
		e.append("the entry starts the tighten slot")
	var old := (s.get("_hazard_fx") as Node2D).get_child(0).get_node("Old") as Sprite2D
	if old.visible:
		e.append("the old floor tile must not cover a known cell")
	var rest := _length(m)
	m[0].free()
	if not _near(0.65 + rest, 1.1133, 0.03):
		e.append("walk %.2f s, want 1.11" % (0.65 + rest))
	return { "ok": e.is_empty(), "error": ", ".join(e) }


## U4c-2. Known binding already triggered (the board showed the tight frame). Core fires it again on re-entry (trigger_entry never reads `triggered`), so the
## step is lengthened and the impact plays, but nothing tightens: no slot, tight tile all along, no wait. Walk 0.6333 + 0.26 = 0.8933 s.
## Mutation check: add the cell to `_relaxed` for a triggered tile and the walk is 1.11 s.
static func _t_known_triggered_binding() -> Dictionary:
	var rec := [{ "type": "binding", "col": 2, "row": 1, "triggered": true }]
	var m := _known_walk(rec, rec, [], "held")
	var s := m[1] as StageExploreScreen
	var e: Array[String] = []
	if _board(m).get_cell_atlas_coords(Vector2i(2, 1)) != TIGHT or not (s.get("_relaxed") as Dictionary).is_empty():
		e.append("the tile stays tight, nothing relaxed")
	var secs := _length(m)
	if not (s.get("_fx_keys") as Array).all(func(k: String) -> bool: return k == ""):
		e.append("no tighten slot")
	m[0].free()
	if not _near(secs, 0.8933, 0.03):
		e.append("walk %.2f s, want 0.89" % secs)
	return { "ok": e.is_empty(), "error": ", ".join(e) }


## U4c-2. Known burning at the end cell (note "burned"): 0.6333 + 0.26 = 0.8933 s, no slot, no beat. Burning with no note (spent ledger): nothing fired, 0.5 s.
## Known unstable at the end cell, note "held" (no slip): lengthened, no impact: 0.6333 s.
## Mutation check: build `entering` from beats only and the first walk is 0.76 s.
static func _t_known_burning_unstable() -> Dictionary:
	var e: Array[String] = []
	for case in [["burning", "burned", 0.8933], ["burning", "", 0.5], ["unstable", "held", 0.6333]]:
		var rec := [{ "type": case[0], "col": 2, "row": 1, "triggered": true }]
		var m := _known_walk(rec, rec, [], case[1])
		var s := m[1] as StageExploreScreen
		var pending: Array = s.get("_pending_beats")
		var secs := _length(m)
		var slots_free: bool = (s.get("_fx_keys") as Array).all(func(k: String) -> bool: return k == "")
		m[0].free()
		if not (pending.is_empty() and slots_free and _near(secs, float(case[2]), 0.03)):
			e.append("%s/%s: walk %.2f s (want %.2f), pending %d, slots free %s" % [case[0], case[1], secs, case[2], pending.size(), str(slots_free)])
	return { "ok": e.is_empty(), "error": ", ".join(e) }


## U4c-2. Mixed: a missed burning beat at (1,0) (step 1) and a known untriggered binding at the end cell (2,1) (step 3): steps [0.30, 0.1667, 0.30] = 0.7667 s,
## wait 0.22 s, impact 0.26 s: 1.2467 s. The missed cell releases its reveal at 0.15 s; the known cell is not released before entry (0.7667 s).
## Mutation check: drop the `_relaxed.has(...)` shake wait and the walk is 1.02 s.
static func _t_known_mixed() -> Dictionary:
	var before := [{ "type": "binding", "col": 2, "row": 1, "triggered": false }]
	var after := [{ "type": "binding", "col": 2, "row": 1, "triggered": true }, { "type": "burning", "col": 1, "row": 0, "triggered": true }]
	var m := _known_walk(before, after, [_beat("burning", 1, 0, 1, "missed")], "held")
	var s := m[1] as StageExploreScreen
	var tw := _tween(m)
	var t := _release_times(tw, m, ["1,0"])
	var at: float = t.get("1,0", -1.0)
	var relaxed_still: bool = (s.get("_relaxed") as Dictionary).has("2,1")
	var rest := _length(m)
	m[0].free()
	var total := at + rest
	var e: Array[String] = []
	if not _near(at, 0.15, 0.02):
		e.append("reveal of the missed cell at %.2f s, want 0.15" % at)
	if not relaxed_still:
		e.append("the known cell stays relaxed until entry")
	if not _near(total, 1.2467, 0.04):
		e.append("walk %.2f s, want 1.25" % total)
	return { "ok": e.is_empty(), "error": ", ".join(e) }


# U7a (D-120). Every config value differs from the default, so a key read by a wrong name falls back and fails.
const CAP_PRES := { "hazard_hold_noticed_seconds": 0.5, "hazard_hold_cap_seconds": 0.9 }
const THREE_KNOWN := [{ "type": "burning", "col": 1, "row": 0, "triggered": false }, { "type": "burning", "col": 2, "row": 0, "triggered": false },
	{ "type": "burning", "col": 2, "row": 1, "triggered": false }]


static func _three_noticed() -> Array:
	return [_beat("burning", 1, 0, 1, "noticed", "a"), _beat("burning", 2, 0, 2, "noticed", "b"), _beat("burning", 2, 1, 3, "noticed", "c")]


## The holds the screen builds for the beats it has pending: step -> seconds.
static func _holds(known: Array, beats: Array, pres: Dictionary) -> Dictionary:
	var m := _parked()
	_walk(m, known, beats, 1, Vector2i(2, 1), "", PATH, pres)
	var out: Dictionary = (m[1] as StageExploreScreen).call("_beat_holds", 3)
	m[0].free()
	return out


# Three noticed holds of 0.5 s add to 1.5 s; the cap is 0.9 s, so each shrinks to 0.3 s. The pure math: 1.2 s over a 0.8 s cap gives 0.2667 each.
# Mutation: remove the clamp in cap_holds, or read the cap key by a wrong name (the 0.8 default gives 0.2667, not 0.3).
static func _t_cap_scales() -> Dictionary:
	var pure := BoardHazardCue.cap_holds([0.4, 0.4, 0.4], 0.8)
	var holds := _holds(THREE_KNOWN, _three_noticed(), CAP_PRES)
	var ok := pure.size() == 3 and pure.all(func(h: float) -> bool: return _near(h, 0.2667, 0.0005))
	ok = ok and holds.size() == 3 and holds.values().all(func(h: float) -> bool: return _near(h, 0.3, 0.0005))
	return { "ok": ok, "error": "pure %s, screen %s (want 0.2667 x3, 0.3 x3)" % [str(pure), str(holds)] }


# Two noticed holds and one missed entry beat. The missed beat has no hold and is not in the sum. Two holds of 0.5 s are 1.0 s over
# the 0.9 s cap, so each is 0.45 s. Entry beats keep their time: the walk grows by the capped holds only.
# Mutation: put the entry beats into the cap (a hold for every beat), or leave the clamp out.
static func _t_cap_entry() -> Dictionary:
	var known := [THREE_KNOWN[0], THREE_KNOWN[1], { "type": "binding", "col": 2, "row": 1, "triggered": false }]
	var beats := [_beat("burning", 1, 0, 1, "noticed", "a"), _beat("burning", 2, 0, 2, "noticed", "b"), _beat("binding", 2, 1, 3, "missed")]
	var holds := _holds(known, beats, CAP_PRES)
	var with_holds: float = _walk_length(known, beats, CAP_PRES)[0]
	var entry_only: float = _walk_length([known[2]], [beats[2]], CAP_PRES)[0]
	var ok := holds.size() == 2 and not holds.has(3) and holds.values().all(func(h: float) -> bool: return _near(h, 0.45, 0.0005))
	ok = ok and absf((with_holds - entry_only) - 0.9) <= 0.02
	return { "ok": ok, "error": "holds %s, walk %.2f vs entry only %.2f (want holds 0.45 x2 on steps 1 and 2, difference 0.9)" % [str(holds), with_holds, entry_only] }


# One hold under the cap stays as it is. Mutation: scale every hold to the cap even when the sum is below it.
static func _t_cap_below() -> Dictionary:
	var pure := BoardHazardCue.cap_holds([0.4], 0.8)
	var holds := _holds([THREE_KNOWN[0]], [_beat("burning", 1, 0, 1, "noticed", "a")], CAP_PRES)
	var ok := pure == [0.4] and holds.size() == 1 and _near(float(holds[1]), 0.5, 0.0005)
	return { "ok": ok, "error": "pure %s, screen %s (want [0.4], {1: 0.5})" % [str(pure), str(holds)] }


# The ghost-text snippet starts after the walk and the capped holds: 0.5 + 0.9 = 1.4 s. The uncapped total would be 2.0 s.
# Mutation: sum the holds before the cap.
static func _t_cap_snippet() -> Dictionary:
	var m := _parked()
	var data := StageHazardUITests._data(THREE_KNOWN)
	data["presentation"] = CAP_PRES
	data["turn_count"] = 1
	data["party_pos"] = { "col": 2, "row": 1 }
	data["traveled_path"] = PATH
	data["hazard_beats"] = _three_noticed()
	data["travel_snippet"] = "Quiet road."
	(m[1] as StageExploreScreen).set_snapshot({ "type": "flow.stage_explore", "data": data, "actions": {} })
	var tw := (m[1] as StageExploreScreen).get("_snippet_tween") as Tween
	var lbl := (m[1] as StageExploreScreen).get("_travel_snippet_lbl") as Label
	tw.custom_step(1.3)
	var before := lbl.modulate.a
	tw.custom_step(0.3)
	var after := lbl.modulate.a
	m[0].free()
	return { "ok": before == 0.0 and after > 0.0, "error": "snippet alpha %.3f at 1.3 s (want 0), %.3f at 1.6 s (want above 0)" % [before, after] }


# ─── U7 camera shake (D-119, D-120) ───────────────────────────────────────────

const _SHAKE_PRES := {
	"hazard_token_hitstop_seconds": 0.07,
	"hazard_shake_unstable_strength": 0.9, "hazard_shake_unstable_seconds": 0.3, "hazard_shake_unstable_cycles": 2.2, "hazard_shake_unstable_decay": 4.5,
	"hazard_shake_binding_strength": 0.55, "hazard_shake_binding_seconds": 0.26, "hazard_shake_binding_cycles": 1.8, "hazard_shake_binding_decay": 5.5,
	"hazard_shake_burning_strength": 0.75, "hazard_shake_burning_seconds": 0.38, "hazard_shake_burning_cycles": 3.0, "hazard_shake_burning_decay": 5.8,
	"readiness_shake_strength": 0.45, "readiness_shake_seconds": 0.2, "readiness_shake_cycles": 2.4, "readiness_shake_decay": 4.8,
}


## Angle (radians) between the shake vector of the camera and `dir`, and its length over the expected length for `key`.
static func _shake_read(cam: BoardCameraController, dir: Vector2, key: String, strength: float) -> Vector2:
	var vec: Vector2 = cam.get("_shake_vec")
	var j := ImpactShake.jitter(key, {})
	var base := ImpactShake.amplitude_px(cam.get_viewport_rect().size.y, 0.016, 6.0, 18.0)
	return Vector2(absf(vec.angle_to(dir)), vec.length() / minf(base * strength * j.x, 18.0))


## Each kind shakes in its own direction with its own strength and motion (a non-default table, so a mistyped key fails).
## Burning and readiness go sideways, the side from the hash of the key. Mutation checks: swap a direction in _shake_camera.
static func _t_shake_kinds() -> Dictionary:
	var m := _parked()
	var s := m[1] as StageExploreScreen
	s.set("_presentation", _SHAKE_PRES)
	s.set("_beats_turn", 7)
	var cam := s.camera
	var out: Array[String] = []
	var push := Vector2(0.6, 0.8)
	for c in [["unstable", push, push], ["unstable", Vector2.ZERO, Vector2.DOWN], ["binding", Vector2.ZERO, Vector2.DOWN], ["burning", Vector2.ZERO, null], ["readiness", Vector2.ZERO, null]]:
		cam.cancel_shake()
		var kind: String = c[0]
		s.call("_shake_camera", kind, Vector2i(3, 1), 2, c[1])
		var key := "%s|3|1|7|2" % kind
		var dir: Vector2 = c[2] if c[2] != null else Vector2(ImpactShake.side(key), 0.0)
		var r := _shake_read(cam, dir, key, BoardHazardCue.shake_strength(kind, _SHAKE_PRES))
		var motion: Dictionary = cam.get("_shake_motion")
		if not (cam.is_shaking() and r.x <= deg_to_rad(10.0) + 0.001 and _near(r.y, 1.0)):
			out.append("%s: angle %.1f deg (max 10) and strength ratio %.3f (want 1)" % [kind, rad_to_deg(r.x), r.y])
		if motion != BoardHazardCue.shake_motion(kind, _SHAKE_PRES):
			out.append("%s: motion %s" % [kind, str(motion)])
	m[0].free()
	return { "ok": out.is_empty(), "error": ", ".join(out) }


## The unstable push shakes along the push, from the hazard cell to the slip cell, when the push starts (walk 0.55 s).
## Mutation check: pass Vector2.ZERO as the push direction in _add_push.
static func _t_shake_push() -> Dictionary:
	var m := _parked()
	var s := m[1] as StageExploreScreen
	var board := _board(m)
	_walk(m, [_unstable_a()], [_beat("unstable", 2, 0, 2, "missed")])
	_tween(m).custom_step(0.54)
	var before := s.camera.is_shaking()
	_tween(m).custom_step(0.02)
	var dir := (board.map_to_local(Vector2i(2, 1)) - board.map_to_local(Vector2i(2, 0))).normalized()
	var r := _shake_read(s.camera, dir, "unstable|2|0|1|2", 1.0)
	m[0].free()
	var ok := not before and r.x <= deg_to_rad(10.0) + 0.001 and _near(r.y, 1.0)
	return { "ok": ok, "error": "push shake: started early %s, angle %.1f deg, strength ratio %.3f" % [before, rad_to_deg(r.x), r.y] }


## An unstable end cell with no side cell ("held" read as unstable_held) shakes down when the walk ends, not before.
## Mutation check: drop the _end_shake call in _begin_stop_beats.
static func _t_shake_end_unstable() -> Dictionary:
	var m := _parked()
	var s := m[1] as StageExploreScreen
	_walk(m, [{ "type": "unstable", "col": 2, "row": 1, "triggered": true }], [], 1, Vector2i(2, 1), "held")
	var during := false
	for i in 120:
		_tween(m).custom_step(0.01)
		if s.camera.is_shaking() and not (s.get("_end_shake") as Array).is_empty():
			during = true
	var r := _shake_read(s.camera, Vector2.DOWN, "unstable|2|1|1|3", 1.0)
	var shaking := s.camera.is_shaking()
	m[0].free()
	var ok := shaking and not during and r.x <= deg_to_rad(10.0) + 0.001 and _near(r.y, 1.0)
	return { "ok": ok, "error": "end shake: shaking %s, early %s, angle %.1f deg, ratio %.3f" % [shaking, during, rad_to_deg(r.x), r.y] }


static func _node_positions(s: StageExploreScreen) -> Array:
	var out: Array = []
	for n in [s.get("_world_layer"), s.get("_board_root"), s.get("_board"), s.get("_party_layer"), s.get("_step_progress_bar"),
			(s.get("_step_progress_bar") as Node).get_parent(), s.get("_action_bar"), s.get_node("%AdvanceButton")]:
		if n is CanvasLayer:
			out.append((n as CanvasLayer).offset)
		elif n is Node2D:
			out.append([(n as Node2D).position, (n as Node2D).scale])
		else:
			out.append([(n as Control).position, (n as Control).scale])
	return out


## Mid-shake, no board, token or UI node of the screen has moved: only the camera offset has (D-119). Burn impact on (2,1),
## plus the readiness shake. Mutation check: write the old token draw offset or the party layer x again.
static func _t_shake_moves_no_node() -> Dictionary:
	var m := _parked()
	var s := m[1] as StageExploreScreen
	var rest := _node_positions(s)
	var layer := s.get("_party_layer") as Node2D
	_walk(m, [{ "type": "burning", "col": 2, "row": 1, "triggered": true }], [], 1, Vector2i(2, 1), "burned")
	var moved: Array[String] = []
	var peak := 0.0
	for i in 90:
		_tween(m).custom_step(0.01)
		s.camera._process(0.01)
		peak = maxf(peak, s.camera.offset.length())
		var now := _node_positions(s)
		if now != rest:
			moved.append("t=%.2f %s" % [i * 0.01, str(now)])
			break
		if layer.get("_impact_offset") != null:
			moved.append("the token still has a draw offset")
			break
	s.call("_shake_camera", "readiness", Vector2i(2, 1), 0)
	s.camera._process(0.03)
	var ready_peak := s.camera.offset.length()
	var ok := moved.is_empty() and peak > 1.0 and ready_peak > 0.5 and _node_positions(s) == rest
	m[0].free()
	return { "ok": ok, "error": "camera peak %.2f, readiness %.2f; moved: %s" % [peak, ready_peak, ", ".join(moved)] }


## The offset is exactly zero after _cut_effects, _finish_hazard_beats, a hide and _exit_tree.
## Mutation checks: drop camera.cancel_shake() from any one of the four.
static func _t_shake_reset() -> Dictionary:
	var m := _parked()
	var s := m[1] as StageExploreScreen
	var cam := s.camera
	var out: Array[String] = []
	var motion := { "seconds": 0.5, "cycles": 2.0, "decay": 3.0, "delay": 0.0 }
	for path in ["_cut_effects", "_finish_hazard_beats", "hide", "exit"]:
		s.visible = true
		cam.shake(motion, path, 1.0, Vector2.RIGHT)
		cam._process(0.05)
		if cam.offset == Vector2.ZERO:
			out.append("%s: no offset to reset" % path)
		if path == "hide":
			s.visible = false
		elif path == "exit":
			var parent := s.get_parent()
			parent.remove_child(s)
			var zero := cam.offset == Vector2.ZERO and not cam.is_shaking()
			parent.add_child(s)
			if not zero:
				out.append("exit: offset %s" % str(cam.offset))
			continue
		else:
			s.call(path)
		if cam.offset != Vector2.ZERO or cam.is_shaking():
			out.append("%s: offset %s" % [path, str(cam.offset)])
	m[0].free()
	return { "ok": out.is_empty(), "error": ", ".join(out) }


static func _shake_len(s: StageExploreScreen, key: String) -> float:
	s.camera.cancel_shake()
	s.camera.shake({ "seconds": 0.3, "cycles": 2.0, "decay": 4.0, "delay": 0.0 }, key, 1.0, Vector2.RIGHT)
	return (s.camera.get("_shake_vec") as Vector2).length()


## A snapshot block with non-default values reaches the camera: the amplitude follows it, not DEFAULTS.
static func _t_shake_cfg_snapshot() -> Dictionary:
	var m := _parked()
	var s := m[1] as StageExploreScreen
	var cfg := { "amplitude_share": 0.04, "amplitude_floor_px": 2.0, "amplitude_cap_px": 60.0, "jitter_amplitude_share": 0.0, "jitter_angle_degrees": 0.0 }
	var d := StageHazardUITests._data([])
	d["camera_shake_cfg"] = cfg
	s.set_snapshot({ "type": "flow.stage_explore", "data": d, "actions": {} })
	var h := s.camera.get_viewport_rect().size.y
	var got := _shake_len(s, "cfg")
	var want := ImpactShake.amplitude_px(h, 0.04, 2.0, 60.0)
	var dflt := ImpactShake.amplitude_px(h, ImpactShake.DEFAULTS["amplitude_share"], ImpactShake.DEFAULTS["amplitude_floor_px"], ImpactShake.DEFAULTS["amplitude_cap_px"])
	var ok := absf(got - want) < 0.001 and absf(got - dflt) > 0.5
	m[0].free()
	return { "ok": ok, "error": "peak %.3f px, want %.3f (default track %.3f)" % [got, want, dflt] }


## No block, a null block or a block with missing keys: no error, the camera uses DEFAULTS.
static func _t_shake_cfg_fallback() -> Dictionary:
	var m := _parked()
	var s := m[1] as StageExploreScreen
	var h := s.camera.get_viewport_rect().size.y
	var out: Array[String] = []
	var variants: Array = [{}, { "camera_shake_cfg": null }, { "camera_shake_cfg": {} }]
	for extra: Dictionary in variants:
		# A non-default block first, so a snapshot that fails to reset the camera cannot pass by luck.
		var odd := StageHazardUITests._data([])
		odd["camera_shake_cfg"] = { "amplitude_share": 0.04, "amplitude_floor_px": 2.0, "amplitude_cap_px": 60.0 }
		s.set_snapshot({ "type": "flow.stage_explore", "data": odd, "actions": {} })
		var d := StageHazardUITests._data([])
		d.merge(extra, true)
		s.set_snapshot({ "type": "flow.stage_explore", "data": d, "actions": {} })
		var j := ImpactShake.jitter("fb", {})
		var want := minf(ImpactShake.amplitude_px(h, ImpactShake.DEFAULTS["amplitude_share"], ImpactShake.DEFAULTS["amplitude_floor_px"], ImpactShake.DEFAULTS["amplitude_cap_px"]) * j.x, ImpactShake.DEFAULTS["amplitude_cap_px"])
		var got := _shake_len(s, "fb")
		if absf(got - want) > 0.001:
			out.append("%s: peak %.3f, want %.3f" % [str(extra), got, want])
	m[0].free()
	return { "ok": out.is_empty(), "error": ", ".join(out) }
