class_name ThreadMomentMemory
extends RefCounted

# What the Sanctum string last showed (D-55). Presentation only: no save field, no node, no time.
# The shell calls observe() once for each Sanctum snapshot it displays. Nothing else changes this object.
# Keys are arrived_seq (D-36). The first observation sets the baseline: the diff moments (promotion, cap, arrival, removal) play nothing
# for it, but unseen EVENTS still play, so a restart replays an unseen unravel. The sequence invariant (is_new_campaign) catches a new
# campaign only when it shows a key at or below the high-water mark that the baseline lacks. A new campaign with the same or fewer
# Threads is not detected: SanctumShell.note_campaign() resets this object when the campaign id changes (D-55 addendum 11).

var has_baseline := false
var held_keys: Array = []
var loose_keys: Array = []
## key -> "loose" or "last_step", for the loose Threads of the baseline.
var loose_steps: Dictionary = {}
var cap := 0
## Highest arrived_seq ever shown. A Thread above it is a new arrival; a missing key at or below it means a new campaign.
var arrival_high_seq := -1
## Event keys already played or silenced (see event_key).
var played_events: Dictionary = {}
## Keys of arrivals Realm Select already announced and the Sanctum has not shown yet. The high-water mark is not raised for them:
## a key at or below it that is missing from the baseline would read as a new campaign.
var announced: Dictionary = {}


## snapshot: a displayed flow.sanctum snapshot.
func observe(snapshot: Dictionary) -> void:
	var held := held_keys_of(snapshot)
	var loose := loose_keys_of(snapshot)
	if has_baseline and is_new_campaign(snapshot):
		played_events.clear()
		announced.clear()
		arrival_high_seq = -1
	held_keys = held
	loose_keys = loose
	loose_steps = loose_steps_of(snapshot)
	cap = int(data_of(snapshot).get("thread_reserve_cap", 0))
	for key in held + loose:
		arrival_high_seq = maxi(arrival_high_seq, int(key))
		announced.erase(int(key))
	for ev in events_of(snapshot):
		played_events[event_key(ev)] = true
	has_baseline = true


## A Thread that is not in the baseline but is not above the high-water mark cannot be an arrival: the save changed.
## The plan then builds the unplayed events and skips every diff moment. A new campaign with fewer or equal Threads shows no such key.
func is_new_campaign(snapshot: Dictionary) -> bool:
	if not has_baseline:
		return false
	for key in held_keys_of(snapshot) + loose_keys_of(snapshot):
		if not (held_keys.has(key) or loose_keys.has(key)) and int(key) <= arrival_high_seq:
			return true
	return false


## Realm Select announced these arrivals (keys are arrived_seq). The Sanctum plan skips them. Nothing happens before the baseline.
func announce(keys: Array) -> void:
	if not has_baseline:
		return
	for key in keys:
		announced[int(key)] = true


func has_played(ev: Dictionary) -> bool:
	return played_events.has(event_key(ev))


static func event_key(ev: Dictionary) -> String:
	return "%d:%s:%s" % [int(ev.get("arrived_seq", -1)), str(ev.get("t", "")), str(bool(ev.get("forgiven", false)))]


static func data_of(snapshot: Dictionary) -> Dictionary:
	var v: Variant = snapshot.get("data", {})
	return v if v is Dictionary else {}


static func events_of(snapshot: Dictionary) -> Array:
	var v: Variant = data_of(snapshot).get("thread_unseen_events", [])
	var out: Array = []
	if v is Array:
		for e in v:
			if e is Dictionary:
				out.append(e)
	return out


## Same key rule as ThreadString: arrived_seq, else a negative stand-in by list position.
static func held_keys_of(snapshot: Dictionary) -> Array:
	return _keys(data_of(snapshot).get("thread_held", []), 0)


static func loose_keys_of(snapshot: Dictionary) -> Array:
	var held_count := held_keys_of(snapshot).size()
	return _keys(data_of(snapshot).get("thread_loose", []), held_count)


static func loose_steps_of(snapshot: Dictionary) -> Dictionary:
	var out := {}
	var v: Variant = data_of(snapshot).get("thread_loose", [])
	var keys := loose_keys_of(snapshot)
	if v is Array:
		for i in mini((v as Array).size(), keys.size()):
			var e: Variant = v[i]
			out[keys[i]] = str((e as Dictionary).get("step", "loose")) if e is Dictionary else "loose"
	return out


static func _keys(list: Variant, offset: int) -> Array:
	var out: Array = []
	if list is Array:
		for i in (list as Array).size():
			var e: Variant = list[i]
			out.append(int((e as Dictionary).get("arrived_seq", -1 - (offset + i))) if e is Dictionary else -1 - (offset + i))
	return out
