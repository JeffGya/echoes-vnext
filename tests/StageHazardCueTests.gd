# res://tests/StageHazardCueTests.gd
# V2-STAGE-010 step U4: hazard beat playback on the stage board. Suite: `hazard_cue`.
# Fixture: the 8 x 3 board of StageHazardUITests. The walk is three steps (1,0) (2,0) (2,1) of 0.5 / 3 s each.
# Atlas cells: unstable (0,0), binding (1,0), burning (0,1), tightened binding (1,1). Timings are the defaults of
# BoardHazardCue.DEFAULTS (0.08 s missed swap, 0.2 s noticed swap, 0.4 s hold, 0.82 s cue, 0.18 s tighten).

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
	runner.register_test("hazard_cue/binding_cue_ends_tightened", Callable(t, "_t_binding_tightened"))
	runner.register_test("hazard_cue/reduced_motion_resolved", Callable(t, "_t_reduced"))
	runner.register_test("hazard_cue/cue_curves", Callable(t, "_t_curves"))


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


static func _walk(m: Array, known: Array, beats: Array, turn: int = 1, party := Vector2i(2, 1)) -> void:
	var data := StageHazardUITests._data(known)
	data["turn_count"] = turn
	data["party_pos"] = { "col": party.x, "row": party.y }
	data["traveled_path"] = PATH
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


# Unstable (2,0) with a missed beat at step 2, noticed burning (1,0) at step 0. Step 0 releases at the tween start, so the
# party has not left; step 2 releases when the second segment ends at 0.5 / 3 * 2 = 0.333 s. The step-0 hold (0.4 s)
# shifts the walk: the second release comes at 0.4 + 0.333 s. Held cells show floor (source 0), released cells source 1.
# Mutation: release at step_index + 1, or release every beat at the tween start: the held checks below fail.
static func _t_released_at_step() -> Dictionary:
	var m := _parked()
	_walk(m, [{ "type": "unstable", "col": 2, "row": 0, "triggered": true }, { "type": "burning", "col": 1, "row": 0, "triggered": false }],
		[_beat("unstable", 2, 0, 2, "missed"), _beat("burning", 1, 0, 0, "noticed", "e1")])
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
	tw.custom_step(0.4 + 0.30)
	if not _held(m).has("2,0") or b.get_cell_source_id(Vector2i(2, 0)) != 0:
		return _fail(m, "step_index 2 must stay held until the second segment ends")
	tw.custom_step(0.04)
	if _held(m).has("2,0") or b.get_cell_atlas_coords(Vector2i(2, 0)) != UNSTABLE or b.get_cell_source_id(Vector2i(2, 0)) != 1:
		return _fail(m, "step_index 2 must release when the second segment ends")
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
# The release emits hazard_noticed with the Echo id once. A missed beat holds 0 s.
# Mutation: hold_seconds returns 0 and the difference is 0; hold on a missed beat and the missed walk is longer too.
static func _t_noticed_hold() -> Dictionary:
	var plain := _walk_length([], [])
	var noticed := _walk_length([{ "type": "burning", "col": 1, "row": 0, "triggered": false }], [_beat("burning", 1, 0, 1, "noticed", "ama")])
	var missed := _walk_length([{ "type": "burning", "col": 1, "row": 0, "triggered": true }], [_beat("burning", 1, 0, 1, "missed")])
	var ok: bool = absf((noticed[0] - plain[0]) - 0.4) <= 0.02 and absf(missed[0] - plain[0]) <= 0.02 and noticed[1] == ["ama"] and missed[1] == []
	return { "ok": ok, "error": "walk lengths plain %.2f noticed %.2f missed %.2f, ids %s / %s" % [plain[0], noticed[0], missed[0], str(noticed[1]), str(missed[1])] }


## [seconds the walk tween runs, ids of hazard_noticed].
static func _walk_length(known: Array, beats: Array) -> Array:
	var m := _parked()
	var ids: Array = []
	(m[1] as StageExploreScreen).hazard_noticed.connect(func(id: String) -> void: ids.append(id))
	_walk(m, known, beats)
	var tw := _tween(m)
	var n := 0
	while n < 600 and tw.custom_step(0.01):
		n += 1
	m[0].free()
	return [n * 0.01, ids]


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
# from q = 0 (q = 0.09: x = 0.09 / 0.18 = 0.5, easeOut = 1 - 0.5^2 = 0.75; q = 0.04: x = 0.2222, 1 - 0.7778^2 = 0.39506) and
# the slot ends on the tightened cell. It never settles back: q = 0.82 and q = 5 read 1.0.
# Mutation: start the tighten after the 0.08 s swap again and q = 0.04 reads 0, not 0.39506. Settle back after 0.5 s and q = 5 reads 0.
static func _t_binding_tightened() -> Dictionary:
	var m := _parked()
	_walk(m, [{ "type": "binding", "col": 1, "row": 0, "triggered": true }], [_beat("binding", 1, 0, 1, "missed")])
	var screen := m[1] as StageExploreScreen
	var b := _board(m)
	_tween(m).custom_step(0.17)
	if b.get_cell_atlas_coords(Vector2i(1, 0)) != BINDING or b.get_cell_source_id(Vector2i(1, 0)) != 1:
		return _fail(m, "the relaxed tile must show during the beat, got %s" % str(b.get_cell_atlas_coords(Vector2i(1, 0))))
	var tight := (screen.get("_hazard_fx") as Node2D).get_child(0).get_node("Tight") as Sprite2D
	var spec := { "type": "binding", "mode": "missed", "tighten": true }
	screen.call("_apply_fx", 0.04, 0, spec)
	if not (tight.visible and _near(tight.modulate.a, 0.39506, 0.0001)):
		return _fail(m, "q=0.04 tight alpha %f, want 0.39506 (the tighten starts with the cue)" % tight.modulate.a)
	screen.call("_apply_fx", 0.09, 0, spec)
	if not (tight.visible and _near(tight.modulate.a, 0.75)):
		return _fail(m, "q=0.09 tight alpha %f, want 0.75" % tight.modulate.a)
	for q in [0.82, 5.0]:
		if not _near(float(BoardHazardCue.frame("binding", "missed", true, q, {})["tight"]), 1.0):
			return _fail(m, "the tightened frame must stay at q=%f" % q)
	screen.call("_end_fx", 0)
	var ok: bool = b.get_cell_atlas_coords(Vector2i(1, 0)) == TIGHT and not tight.get_parent().visible
	m[0].free()
	return { "ok": ok, "error": "the beat must end on the tightened cell with the slot hidden" }


# Reduced motion shows the resolved board at once: nothing held, no slot used, the triggered binding cell is the tightened
# frame, the walk is not held. Mutation: ignore StopMarkMotion.reduced in _plan_hazard_beats and the cell reads relaxed/floor.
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
		ok = n * 0.01 < 0.6
	m[0].free()
	return { "ok": ok, "error": "reduced motion must show tightened (1,0), unstable (2,0), hold nothing and not pause the walk" }


# Hand-computed from the defaults (calculator values, 5 digits). Unstable: q=0 alpha 0 scale 0.88; q=0.075 e=0.75, alpha 0.75,
# scale 0.97; q=0.15..0.40 alpha 1; q=0.61 alpha 1 - 0.21 / 0.42 = 0.5; q=0.82 alpha 0. Burning: even 0.082 s slots show the
# gouache overlay, odd slots the plain one at 0.7: q=0.04 a=0.5 * (0.85 + 0.15 sin 2.4) = 0.47566; q=0.09 b = 0.7 * (0.85 +
# 0.15 sin 5.4) = 0.51386; q=0.66 envelope 0.5. Binding: tight from q = 0 over 0.18 s: 0 at q=0, 0.39506 at q=0.04 (x = 0.2222, 1 - 0.7778^2),
# 0.75 at q=0.09 (x = 0.5), 1 at q=0.18.
# Mutation: start the burning alternation on the plain overlay (slot parity flipped) and q=0.04 reads b, not a.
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
	if not (_near(t.call(0.0), 0.0) and _near(t.call(0.04), 0.39506, 0.0001) and _near(t.call(0.09), 0.75) and _near(t.call(0.18), 1.0)):
		e.append("binding tighten")
	var noticed := BoardHazardCue.frame("burning", "noticed", false, 0.3, {})
	if not (noticed["burn_a"] == 0.0 and noticed["burn_b"] == 0.0 and _near(noticed["old"], 0.0) and _near(BoardHazardCue.frame("burning", "noticed", false, 0.2, {})["old"], 0.5)):
		e.append("noticed has no cue, swap 0.1 + 0.2")
	if not (BoardHazardCue.release_step(2, 3) == 2 and BoardHazardCue.release_step(9, 3) == 3 and BoardHazardCue.release_step(-1, 3) == 0 \
			and BoardHazardCue.release_step(5, 0) == 1):
		e.append("release_step clamp")
	if not (BoardHazardCue.should_play(3, -1) and not BoardHazardCue.should_play(3, 3)):
		e.append("should_play")
	if not (_near(BoardHazardCue.total_seconds("unstable", "missed", false, {}), 0.82) and _near(BoardHazardCue.total_seconds("binding", "missed", true, {}), 0.18) \
			and _near(BoardHazardCue.total_seconds("unstable", "noticed", false, {}), 0.3)):
		e.append("total_seconds")
	return { "ok": e.is_empty(), "error": ", ".join(e) }
