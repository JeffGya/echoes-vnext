class_name ThreadMomentPlan
extends RefCounted

# What to play when the Sanctum string shows a new snapshot (D-55). Pure: no node, no time, no save.
# plan() compares a displayed snapshot with a ThreadMomentMemory. Promotion, cap growth, arrival and woven removal come from that
# difference. Unravel and forgiveness come only from `thread_unseen_events`, so they also play after a restart.
# Order in time: events (oldest first), then one reserve glide, then arrivals. ThreadString plays the plan.

const KIND_UNRAVEL := "unravel"
const KIND_FORGIVEN := "forgiven"

# Player text: approved by Jeff 2026-12-05 (ThreadUiText).
const TEXT_UNRAVEL := ThreadUiText.NOTICE_UNRAVEL
const TEXT_FORGIVEN := ThreadUiText.NOTICE_FORGIVEN

## The events limit is a tuning key (moment_events_max). tuning is read through a variable, never through the preload constant.
static var tuning: ThreadRopeTuning = preload("res://assets/ui/thread/thread_rope_tuning.tres")


static func plan(memory: ThreadMomentMemory, snapshot: Dictionary) -> Dictionary:
	var held := ThreadMomentMemory.held_keys_of(snapshot)
	var loose := ThreadMomentMemory.loose_keys_of(snapshot)
	var cap := int(ThreadMomentMemory.data_of(snapshot).get("thread_reserve_cap", 0))
	var out := {
		"events": _events(memory, snapshot, loose),
		"removed": [], "promoted": [], "arrived": [],
		"cap_grew": false, "slots_opened": 0, "new_campaign": false,
		"from": {}, "to": { "held": held, "loose": loose, "steps": ThreadMomentMemory.loose_steps_of(snapshot), "cap": cap },
		"final_sig": signature(snapshot), "notice": {},
	}
	var events: Array = out["events"]
	if not events.is_empty():
		out["notice"] = _notice(events[events.size() - 1])
	if not memory.has_baseline:
		return out
	if memory.is_new_campaign(snapshot):
		out["new_campaign"] = true
		return out
	out["from"] = { "held": memory.held_keys.duplicate(), "loose": memory.loose_keys.duplicate(), "steps": memory.loose_steps.duplicate(), "cap": memory.cap }
	for key in held:
		if memory.loose_keys.has(key):
			out["promoted"].append(key)
	for key in memory.held_keys:
		if not held.has(key) and not loose.has(key):
			out["removed"].append(key)
	for key in held + loose:
		if not (memory.held_keys.has(key) or memory.loose_keys.has(key)) and int(key) > memory.arrival_high_seq and not memory.announced.has(int(key)):
			out["arrived"].append(key)
	out["arrived"].sort()
	if cap > memory.cap:
		out["cap_grew"] = true
		out["slots_opened"] = maxi(0, cap - memory.cap - (out["promoted"] as Array).size())
	return out


## Realm Select: the Threads of the last payout that the player has not seen arrive (arrived_seq, oldest first).
## Empty before the Sanctum string has a baseline: the first observation plays nothing. A key at or below the high-water mark or
## already announced is not new.
static func result_arrivals(memory: ThreadMomentMemory, snapshot: Dictionary) -> Array:
	var out: Array = []
	if not memory.has_baseline:
		return out
	var result: Variant = ThreadMomentMemory.data_of(snapshot).get("last_threads_result", {})
	if not (result is Dictionary):
		return out
	for list_name in ["entered_held", "entered_loose"]:
		var list: Variant = (result as Dictionary).get(list_name, [])
		if not (list is Array):
			continue
		for e in list:
			if e is Dictionary and (e as Dictionary).has("arrived_seq"):
				var key := int((e as Dictionary)["arrived_seq"])
				if key > memory.arrival_high_seq and not memory.announced.has(key) and not out.has(key):
					out.append(key)
	out.sort()
	return out


static func is_empty(p: Dictionary) -> bool:
	return (p["events"] as Array).is_empty() and (p["removed"] as Array).is_empty() and (p["promoted"] as Array).is_empty() \
		and (p["arrived"] as Array).is_empty() and not bool(p["cap_grew"])


## The notice (tag) for the newest unseen event, played or not. The shell shows it again on every visit until it is dismissed.
static func pending_notice(snapshot: Dictionary) -> Dictionary:
	var events := ThreadMomentMemory.events_of(snapshot)
	return {} if events.is_empty() else _notice(_event_entry(events[events.size() - 1], false, false))


## The held and loose Threads, their steps and the cap, as one string. Equal strings mean the same final state.
static func signature(snapshot: Dictionary) -> String:
	var steps := ThreadMomentMemory.loose_steps_of(snapshot)
	var loose_parts: Array = []
	for key in ThreadMomentMemory.loose_keys_of(snapshot):
		loose_parts.append("%d%s" % [int(key), "!" if str(steps.get(key, "loose")) == "last_step" else ""])
	return "h%s|l%s|c%d" % [str(ThreadMomentMemory.held_keys_of(snapshot)), str(loose_parts), int(ThreadMomentMemory.data_of(snapshot).get("thread_reserve_cap", 0))]


static func _events(memory: ThreadMomentMemory, snapshot: Dictionary, loose: Array) -> Array:
	var out: Array = []
	var animated := 0
	var limit := tuning.moment_events_max
	var base_loose := memory.loose_keys if memory.has_baseline else []
	for ev in ThreadMomentMemory.events_of(snapshot):
		if memory.has_played(ev):
			continue
		var plays := animated < limit
		if plays:
			animated += 1
		var entry := _event_entry(ev, plays, loose.has(int(ev.get("arrived_seq", -1))))
		entry["ghost"] = base_loose.has(entry["key"])
		out.append(entry)
	return out


static func _event_entry(ev: Dictionary, plays: bool, thread_loose_now: bool) -> Dictionary:
	var forgiven := bool(ev.get("forgiven", false))
	return {
		"kind": KIND_FORGIVEN if forgiven else KIND_UNRAVEL,
		"key": int(ev.get("arrived_seq", -1)),
		"t": ev.get("t", ""),
		"virtue": str(ev.get("virtue", "")),
		"tier": str(ev.get("quality_tier", "broken")),
		"animated": plays,
		"tighten": forgiven and thread_loose_now,
		"ghost": false,
	}


static func _notice(entry: Dictionary) -> Dictionary:
	var kind: String = entry["kind"]
	return {
		"key": "%s:%d:%s" % [kind, int(entry["key"]), str(entry["t"])],
		"kind": kind,
		"text": TEXT_FORGIVEN if kind == KIND_FORGIVEN else TEXT_UNRAVEL,
	}
