# res://core/realms/StageHazardGeometry.gd
# V2-STAGE-010 step 1: pure level geometry. It states facts about the walkable graph only.
# It models no party, no play style and no walk. It uses no config and no RNG. Placement uses it (D-72).
# A graph is `adj`: an Array of PackedInt32Array neighbour indices, as StageHazardPlacement._graph builds it.

extends RefCounted


## BFS step count from `start` to every node. -1 when a node is unreachable.
static func depth_field(adj: Array, start: int) -> PackedInt32Array:
	return _flood(adj, start, PackedByteArray())


## Marks (value 1) each cell whose removal cuts `entry` off from at least one cell in `targets`.
## The entry and the target cells are never marked.
## The result does not depend on DFS order: the articulation points of a graph, and the node sets
## that each one separates from the root, are facts of the graph. Order only changes disc and low numbers.
## Iterative on purpose: a map can have 6,000 cells.
static func route_cut_cells(adj: Array, entry: int, targets: Array) -> PackedByteArray:
	var n: int = adj.size()
	var cut := PackedByteArray()
	cut.resize(n)
	var is_target := PackedByteArray()
	is_target.resize(n)
	for t in targets:
		is_target[int(t)] = 1
	var disc := PackedInt32Array()
	disc.resize(n)
	disc.fill(-1)
	var low := PackedInt32Array()
	low.resize(n)
	var fin := PackedInt32Array()
	fin.resize(n)
	var parent := PackedInt32Array()
	parent.resize(n)
	var next := PackedInt32Array()  # index of the next neighbour to look at, per node
	next.resize(n)
	var by_time := PackedInt32Array([entry])
	var cut_parent := PackedInt32Array()  # pairs (v, c): c is a DFS child of v with low[c] >= disc[v]
	var cut_child := PackedInt32Array()
	var timer := 1
	disc[entry] = 0
	low[entry] = 0
	parent[entry] = -1
	var stack := PackedInt32Array([entry])
	while stack.size() > 0:
		var v: int = stack[stack.size() - 1]
		var ns: PackedInt32Array = adj[v]
		if next[v] < ns.size():
			var w: int = ns[next[v]]
			next[v] += 1
			if disc[w] < 0:
				parent[w] = v
				disc[w] = timer
				low[w] = timer
				timer += 1
				by_time.append(w)
				stack.append(w)
			elif w != parent[v]:
				low[v] = mini(low[v], disc[w])
		else:
			fin[v] = timer
			stack.remove_at(stack.size() - 1)
			var p: int = parent[v]
			if p >= 0:
				low[p] = mini(low[p], low[v])
				if parent[p] >= 0 and low[v] >= disc[p]:
					cut_parent.append(p)
					cut_child.append(v)
	# pre[i] = number of targets among the first i discovered nodes, so a subtree count is one subtraction.
	var pre := PackedInt32Array([0])
	for node in by_time:
		pre.append(pre[pre.size() - 1] + is_target[node])
	for i in cut_parent.size():
		var c: int = cut_child[i]
		if is_target[cut_parent[i]] == 0 and pre[fin[c]] - pre[disc[c]] > 0:
			cut[cut_parent[i]] = 1
	return cut


## True when every target stays reachable from `entry` with `blocked` cells treated as walls.
static func cut_free_route_exists(adj: Array, entry: int, targets: Array, blocked: PackedByteArray) -> bool:
	return reachable_targets(adj, entry, targets, blocked).size() == targets.size()


## The targets that stay reachable from `entry`, in the order given.
static func reachable_targets(adj: Array, entry: int, targets: Array, blocked: PackedByteArray) -> Array:
	var dist: PackedInt32Array = _flood(adj, entry, blocked)
	var out: Array = []
	for t in targets:
		if dist[int(t)] >= 0:
			out.append(t)
	return out


## `blocked` may be empty (nothing blocked).
static func _flood(adj: Array, start: int, blocked: PackedByteArray) -> PackedInt32Array:
	var dist := PackedInt32Array()
	dist.resize(adj.size())
	dist.fill(-1)
	var use_blocked: bool = blocked.size() == adj.size()
	dist[start] = 0
	var queue := PackedInt32Array([start])
	var head := 0
	while head < queue.size():
		var cur: int = queue[head]
		head += 1
		for n in (adj[cur] as PackedInt32Array):
			if dist[n] < 0 and not (use_blocked and blocked[n] != 0):
				dist[n] = dist[cur] + 1
				queue.append(n)
	return dist
