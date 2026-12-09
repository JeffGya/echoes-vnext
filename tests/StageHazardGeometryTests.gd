# res://tests/StageHazardGeometryTests.gd
# V2-STAGE-010 step 1: pure geometry helper. Suite `hazard_geom`. Filter: `tests =hazard_geom`.
# Maps are 8-connected (StageTerrain.legal_neighbors). Each test states its hand arithmetic and one mutation.

class_name StageHazardGeometryTests
extends RefCounted

const GeomScript := preload("res://core/realms/StageHazardGeometry.gd")


static func register(runner: CoreTestRunner) -> void:
	var t := StageHazardGeometryTests
	runner.register_test("hazard_geom/depth_field_line", Callable(t, "_t_depth_line"))
	runner.register_test("hazard_geom/cut_door_between_rooms", Callable(t, "_t_door"))
	runner.register_test("hazard_geom/cut_wide_corridor_none", Callable(t, "_t_wide"))
	runner.register_test("hazard_geom/cut_ring_none", Callable(t, "_t_ring"))
	runner.register_test("hazard_geom/cut_dead_end_neck", Callable(t, "_t_neck"))
	runner.register_test("hazard_geom/cut_two_doors", Callable(t, "_t_two_doors"))
	runner.register_test("hazard_geom/cut_side_branch_unmarked", Callable(t, "_t_branch"))
	runner.register_test("hazard_geom/cut_order_independent", Callable(t, "_t_order"))
	runner.register_test("hazard_geom/cut_free_route_and_reachable", Callable(t, "_t_free_route"))
	runner.register_test("hazard_geom/large_map_smoke", Callable(t, "_t_large"))


static func _result(m: Array) -> Dictionary:
	return { "ok": m.is_empty(), "error": "; ".join(m) }


static func _rect(w: Dictionary, c0: int, r0: int, c1: int, r1: int) -> void:
	for c in range(c0, c1 + 1):
		for r in range(r0, r1 + 1):
			w["%d,%d" % [c, r]] = true


static func _graph(w: Dictionary, bw: int, bh: int) -> Dictionary:
	return StageHazardPlacement._graph(w, w, { "w": bw, "h": bh })


static func _i(g: Dictionary, key: String) -> int:
	return int((g["node"] as Dictionary)[key])


static func _is(g: Dictionary, keys: Array) -> Array:
	var out: Array = []
	for k in keys:
		out.append(_i(g, str(k)))
	return out


## Sorted "c,r" keys of the marked cells.
static func _marked(g: Dictionary, cut: PackedByteArray) -> Array:
	var out: Array = []
	for k in (g["node"] as Dictionary).keys():
		if cut[int(g["node"][k])] != 0:
			out.append(k)
	out.sort()
	return out


## Two 5x5 rooms (cols 0..4 and 6..10, rows 0..4) joined by a door at (5,2).
static func _two_rooms() -> Dictionary:
	var w: Dictionary = {}
	_rect(w, 0, 0, 4, 4)
	w["5,2"] = true
	_rect(w, 6, 0, 10, 4)
	return w


## Hand arithmetic: cells 0,0..6,0 sit in a row, so BFS depth of cell i is i (0..6). Cell 9,0 has no
## neighbour (8,0 is not walkable), so it stays -1. Sorted keys put 9,0 at index 7.
## Mutation: starting dist at 1 instead of 0, or filling with 0, fails the first or last check.
static func _t_depth_line() -> Dictionary:
	var m: Array = []
	var w: Dictionary = {}
	_rect(w, 0, 0, 6, 0)
	w["9,0"] = true
	var g: Dictionary = _graph(w, 10, 1)
	var d: PackedInt32Array = GeomScript.depth_field(g["adj"], _i(g, "0,0"))
	for c in 7:
		if d[_i(g, "%d,0" % c)] != c:
			m.append("depth of %d,0 is %d, expected %d" % [c, d[_i(g, "%d,0" % c)], c])
	if d[_i(g, "9,0")] != -1:
		m.append("island depth %d, expected -1" % d[_i(g, "9,0")])
	return _result(m)


## Hand arithmetic: every A-to-B path crosses column 5, whose only walkable cell is the door 5,2.
## Removing it cuts target 8,2 off. Marked set = {5,2}. Entry 2,2 and target 8,2 are not marked.
## Mutation: marking every articulation-point child without the target test, or marking the entry, adds cells.
static func _t_door() -> Dictionary:
	var g: Dictionary = _graph(_two_rooms(), 11, 5)
	var cut: PackedByteArray = GeomScript.route_cut_cells(g["adj"], _i(g, "2,2"), _is(g, ["8,2"]))
	var got: Array = _marked(g, cut)
	return _result([] if got == ["5,2"] else ["marked %s, expected [5,2]" % str(got)])


## Hand arithmetic: corridor cols 5..7 x rows 1..3 is 3 cells wide. Removing one cell leaves two
## cells in the same column, so no cell separates entry 2,2 from target 10,2. Marked set = {}.
## Mutation: treating any corridor cell as a cut (low >= disc without the back-edge update) marks cells.
static func _t_wide() -> Dictionary:
	var w: Dictionary = {}
	_rect(w, 0, 0, 4, 4)
	_rect(w, 5, 1, 7, 3)
	_rect(w, 8, 0, 12, 4)
	var g: Dictionary = _graph(w, 13, 5)
	var got: Array = _marked(g, GeomScript.route_cut_cells(g["adj"], _i(g, "2,2"), _is(g, ["10,2"])))
	return _result([] if got.is_empty() else ["marked %s, expected none" % str(got)])


## Hand arithmetic: ring of 8 cells around a missing centre (1,1). Entry 0,0, target 2,2. Removing one
## ring cell leaves the other way round, so nothing is a cut. Marked set = {}.
## Mutation: ignoring back edges (low never lowered) marks ring cells.
static func _t_ring() -> Dictionary:
	var w: Dictionary = {}
	_rect(w, 0, 0, 2, 2)
	w.erase("1,1")
	var g: Dictionary = _graph(w, 3, 3)
	var got: Array = _marked(g, GeomScript.route_cut_cells(g["adj"], _i(g, "0,0"), _is(g, ["2,2"])))
	return _result([] if got.is_empty() else ["marked %s, expected none" % str(got)])


## Hand arithmetic: room cols 0..4 x rows 0..4, neck 5,2, pocket cols 6..8 x rows 1..3. Entry 0,0.
## Target 7,2 in the pocket: the neck is the only link, so marked = {5,2}. Target 3,3 in the room: the
## pocket hangs off the neck but holds no target, so marked = {}.
## Mutation: marking a cut without the subtree target count marks the neck in the second case.
static func _t_neck() -> Dictionary:
	var m: Array = []
	var w: Dictionary = {}
	_rect(w, 0, 0, 4, 4)
	w["5,2"] = true
	_rect(w, 6, 1, 8, 3)
	var g: Dictionary = _graph(w, 9, 5)
	var a: Array = _marked(g, GeomScript.route_cut_cells(g["adj"], _i(g, "0,0"), _is(g, ["7,2"])))
	if a != ["5,2"]:
		m.append("pocket target: marked %s, expected [5,2]" % str(a))
	var b: Array = _marked(g, GeomScript.route_cut_cells(g["adj"], _i(g, "0,0"), _is(g, ["3,3"])))
	if not b.is_empty():
		m.append("room target: marked %s, expected none" % str(b))
	return _result(m)


## Hand arithmetic: room A cols 0..2, door 3,1, room M cols 4..6, door 7,1, room B cols 8..10 (rows 0..2).
## Entry 1,1. Targets 5,1 (in M) and 9,1 (in B). Door 3,1 separates both targets, door 7,1 separates 9,1.
## Marked = {3,1 ; 7,1}.
## Mutation: using only the first child that meets low >= disc, or counting targets for one door only, drops a door.
static func _t_two_doors() -> Dictionary:
	var g: Dictionary = _graph(_three_rooms(), 11, 3)
	var got: Array = _marked(g, GeomScript.route_cut_cells(g["adj"], _i(g, "1,1"), _is(g, ["5,1", "9,1"])))
	return _result([] if got == ["3,1", "7,1"] else ["marked %s, expected [3,1, 7,1]" % str(got)])


static func _three_rooms() -> Dictionary:
	var w: Dictionary = {}
	_rect(w, 0, 0, 2, 2)
	w["3,1"] = true
	_rect(w, 4, 0, 6, 2)
	w["7,1"] = true
	_rect(w, 8, 0, 10, 2)
	return w


## Hand-built graph (no diagonals): main line nodes 0..8, entry 0, target 8; side branch 9-10-11 hangs off node 4.
## Main-line cells 1..7 each separate node 8 from node 0: marked = {1..7}. Branch cells 9, 10, 11 hold no
## target, so they are not marked (node 4 is marked only because of the main line).
## Mutation: marking every articulation point, whatever its subtree holds, marks 9 and 10.
static func _t_branch() -> Dictionary:
	var edges: Array = [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 7], [7, 8], [4, 9], [9, 10], [10, 11]]
	var lists: Array = []
	for i in 12:
		lists.append([])
	for e in edges:
		lists[e[0]].append(e[1])
		lists[e[1]].append(e[0])
	var adj: Array = []
	for l in lists:
		adj.append(PackedInt32Array(l))
	var cut: PackedByteArray = GeomScript.route_cut_cells(adj, 0, [8])
	var got: Array = []
	for i in 12:
		if cut[i] != 0:
			got.append(i)
	return _result([] if got == [1, 2, 3, 4, 5, 6, 7] else ["marked %s, expected [1..7]" % str(got)])


## Same three-room map with indices reversed (new = n-1-old) and every neighbour list reversed.
## The marked key set must equal the normal run: {3,1 ; 7,1}.
## Mutation: a result that reads the DFS order (for example marking only the first cut found) differs.
static func _t_order() -> Dictionary:
	var g: Dictionary = _graph(_three_rooms(), 11, 3)
	var adj: Array = g["adj"]
	var n: int = adj.size()
	var rev: Array = []
	rev.resize(n)
	for i in n:
		var ns := PackedInt32Array()
		var src: PackedInt32Array = adj[i]
		for j in range(src.size() - 1, -1, -1):
			ns.append(n - 1 - src[j])
		rev[n - 1 - i] = ns
	var keys: Array = (g["node"] as Dictionary).keys()
	var cut: PackedByteArray = GeomScript.route_cut_cells(rev, n - 1 - _i(g, "1,1"),
			[n - 1 - _i(g, "5,1"), n - 1 - _i(g, "9,1")])
	var got: Array = []
	for k in keys:
		if cut[n - 1 - _i(g, str(k))] != 0:
			got.append(k)
	got.sort()
	return _result([] if got == ["3,1", "7,1"] else ["reversed marked %s, expected [3,1, 7,1]" % str(got)])


## Hand arithmetic: 5x5 room, entry 0,0, targets 4,4 and 4,0. Blocking 2,0 2,1 2,2 leaves 2,3 and 2,4
## open, so both targets stay reachable (true). Two rooms: blocking door 5,2 cuts target 8,2 off while
## 3,3 (room A) stays reachable: false, and reachable_targets = [3,3].
## Mutation: ignoring `blocked` makes the second case true.
static func _t_free_route() -> Dictionary:
	var m: Array = []
	var w: Dictionary = {}
	_rect(w, 0, 0, 4, 4)
	var g: Dictionary = _graph(w, 5, 5)
	var blocked := PackedByteArray()
	blocked.resize(g["adj"].size())
	for k in ["2,0", "2,1", "2,2"]:
		blocked[_i(g, k)] = 1
	var tg: Array = _is(g, ["4,4", "4,0"])
	if not GeomScript.cut_free_route_exists(g["adj"], _i(g, "0,0"), tg, blocked):
		m.append("room with 3 blocked cells: expected true")
	var g2: Dictionary = _graph(_two_rooms(), 11, 5)
	var b2 := PackedByteArray()
	b2.resize(g2["adj"].size())
	b2[_i(g2, "5,2")] = 1
	var t2: Array = _is(g2, ["3,3", "8,2"])
	if GeomScript.cut_free_route_exists(g2["adj"], _i(g2, "0,0"), t2, b2):
		m.append("door blocked: expected false")
	var r: Array = GeomScript.reachable_targets(g2["adj"], _i(g2, "0,0"), t2, b2)
	if r != [_i(g2, "3,3")]:
		m.append("reachable_targets %s, expected only 3,3" % str(r))
	return _result(m)


## Hand arithmetic: open 80x80 grid is 8-connected with no walls, so no cell is a cut and the corner to
## corner depth is 79 (Chebyshev). Time on a dev machine: not asserted.
## Mutation: a recursive DFS fails here with a stack error.
static func _t_large() -> Dictionary:
	var m: Array = []
	var w: Dictionary = {}
	_rect(w, 0, 0, 79, 79)
	var g: Dictionary = _graph(w, 80, 80)
	var cut: PackedByteArray = GeomScript.route_cut_cells(g["adj"], _i(g, "0,0"), _is(g, ["79,79"]))
	if cut.size() != 6400 or not _marked(g, cut).is_empty():
		m.append("large grid: expected 6400 cells and no cut")
	var d: PackedInt32Array = GeomScript.depth_field(g["adj"], _i(g, "0,0"))
	if d[_i(g, "79,79")] != 79:
		m.append("corner depth %d, expected 79" % d[_i(g, "79,79")])
	return _result(m)
