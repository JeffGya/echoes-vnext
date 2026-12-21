extends RefCounted
## The timeline of the moment after a bond stop answer (V2-BOND-004 D4-3; mockup v4 s1-stop chooseBody, doRescue, doAbandon).
## It only says WHEN: each beat goes to the caller, who draws it. Times are seconds from the answer snapshot.
## Beats: start, turn_back, fear, walk, out, settle, ready.

var _tween: Tween
var _rest: Array[StringName] = []
var _on: Callable


## [[seconds, beat]] in play order. Reduced motion keeps only the turn-back line's time.
static func plan(answer: Dictionary, p: Dictionary, reduced: bool) -> Array:
	var turned: Dictionary = answer.get("turned_back", {})
	var rescue := str(answer.get("applied", "")) == "rescue"
	var line := StopMarkMotion.pres(p, "bond_answer_turn_line_seconds", 0.7) if not turned.is_empty() else 0.0
	var out: Array = [[0.0, &"start"]]
	if not turned.is_empty():
		# sfx.bond.turn_back (reserved name, D-65)
		var at := 0.0 if reduced else StopMarkMotion.pres(p, "bond_answer_bar_fade_seconds", 0.2)
		out.append([at, &"turn_back"])
		if int(turned.get("fear_delta", 0)) > 0:
			out.append([at + (0.0 if reduced else StopMarkMotion.pres(p, "bond_answer_fear_after_seconds", 0.1)), &"fear"])
	if rescue:
		# sfx.bond.rescue (reserved name, D-65)
		var cost := line + (0.0 if reduced else StopMarkMotion.pres(p, "bond_answer_cost_at_seconds", 0.6))
		out.append([0.0 if reduced else line + StopMarkMotion.pres(p, "bond_answer_walk_at_seconds", 0.2), &"walk"])
		out.append([cost, &"settle"])
		out.append([line if reduced else line + StopMarkMotion.pres(p, "bond_answer_ready_at_seconds", 1.2), &"ready"])
	else:
		# sfx.bond.abandon (reserved name, D-65)
		var settle := 0.0 if reduced else StopMarkMotion.pres(p, "bond_answer_settle_at_seconds", 0.7)
		out.append([0.0 if reduced else StopMarkMotion.pres(p, "bond_answer_out_at_seconds", 0.2), &"out"])
		out.append([settle, &"settle"])
		out.append([settle, &"ready"])
	return out


## Beats at 0 fire before this returns; the rest ride one tween on `host`.
func start(host: Node, beats: Array, on_beat: Callable) -> void:
	cancel()
	_on = on_beat
	for b: Array in beats:
		_rest.append(b[1])
	var first := 0
	while first < beats.size() and float(beats[first][0]) <= 0.0:
		first += 1
	if first < beats.size():
		_tween = host.create_tween()
		var cursor := 0.0
		for i in range(first, beats.size()):
			if float(beats[i][0]) > cursor:
				_tween.tween_interval(float(beats[i][0]) - cursor)
				cursor = float(beats[i][0])
			_tween.tween_callback(_fire)
	for i in first:
		_fire()


func running() -> bool:
	return not _rest.is_empty()


## Plays every beat that is left, now.
func finish() -> void:
	_kill()
	while not _rest.is_empty():
		_fire()


func cancel() -> void:
	_kill()
	_rest.clear()


func _fire() -> void:
	if not _rest.is_empty():
		_on.call(_rest.pop_front())


func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
