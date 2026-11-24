# res://tests/fixtures/PickupRealBoard.gd
# A REAL flow.pickup snapshot for screenshots (V2-ITEM-001b U4). It plays a real won fight on realm.01 stage.0
# through FlowRuntime (the same helpers the pickup tests use), with armed finds and held pieces, and returns the
# snapshot the app would publish: real board size, terrain, placement seed, actors, pack, swap and allowances.
# Nothing is hand-written. It writes save files under ECHOES_TEST_SAVE_DIR (or the test default) and removes them.
# Run it only from tools that set ECHOES_TEST_SAVE_DIR to a fresh directory (scripts/screenshot.gd, step "real_pickup:").
extends RefCounted

const SCENES := {
	"empty": { "held": [], "finds": ["ph_weapon_a", "ph_relic_a"], "cap": 2 },
	"near": { "held": ["ph_armor_a", "ph_charm_a"], "finds": ["ph_consumable_a"], "cap": 1 },
	"full": { "held": ["ph_armor_a", "ph_charm_a", "ph_relic_a", "ph_weapon_a"], "finds": ["ph_consumable_a"], "cap": 1 },
	"twins": { "held": ["ph_weapon_a", "ph_weapon_a", "ph_weapon_a", "ph_weapon_a"], "finds": ["ph_weapon_a"], "cap": 1 },
	"many": { "held": ["ph_armor_a", "ph_charm_a", "ph_relic_a", "ph_weapon_a"], "finds": ["ph_consumable_a", "ph_weapon_a", "ph_relic_a"], "cap": 3 },
	"gathered": { "held": ["ph_armor_a", "ph_charm_a", "ph_relic_a"], "finds": ["ph_consumable_a", "ph_weapon_a"], "cap": 2 },
}


## `kind`: gathered (three held pieces, two finds: one is taken, so the full pack holds a find of this event and one find stays on the ground), empty (pack empty, two finds taken), near (two held pieces, one find taken), full (pack full, one find left), many (pack full, three finds left on the ground),
## twins (pack full of one type, one find of the same type: every pair is a twin, so core refuses the swap with `same`).
## `phase`: "idle" (the intro is skipped), "intro" (the first publish) or "resolve" (Continue was pressed: the held Resolve card). {} when the fight did not reach the event.
## `variant`: "" keeps the real event. "plus" sets reaction plus on the real event. "none" sets reaction none. "frozen" turns
## the chooser frozen: every find lost, nothing in the pack from this event. Only the event keys change (U5 screenshots);
## "swapped" plays the one swap through real actions (select a find, swap.start, swap.pick, swap.confirm), so core publishes reason `used`;
## "swap_pick" selects the first find that has a legal partner and starts the swap (real `pickup.select`, `pickup.swap.start`), so core publishes phase `swap_pick`;
## "swap_pick_pack" does the same from the first pack item with a partner; "swap_pick_twin" from the first item that also has a twin (same type, other side);
## "swap_preview_find" goes on from "swap_pick" and taps the first partner (real `pickup.swap.pick`): a find is the origin, a pack item is dropped;
## "swap_preview_pack" the same from "swap_pick_pack": a pack item is the origin, a find comes in; "swap_preview_gathered" is "swap_preview_find" with a partner
## that is a find of this event (scene `gathered`); {} when no such pair exists.
## board, actors, terrain and the rest stay real.
## `seed_text`: "" keeps the fight's placement seed. A number replaces it, then the real builder runs again, so core
## recomputes `row[].tile` and `finds[].tile` (the row axis depends on the seed). Nothing is edited by hand.
static func snapshot(kind: String, phase: String = "idle", variant: String = "", seed_text: String = "") -> Dictionary:
	var spec_v: Variant = SCENES.get(kind, {})
	if not (spec_v is Dictionary) or (spec_v as Dictionary).is_empty():
		return {}
	var spec: Dictionary = spec_v
	var held: Array = spec["held"]
	var finds: Array = spec["finds"]
	var cfg := PickupFlowTests._cfg(4, int(spec["cap"]))
	var prepare := func(env: Dictionary) -> void:
		PickupFlowTests._prepare(env, cfg, PickupStateTests._finds(finds), false, -1)
		var fc_prepare: FlowContext = env["flow_ctx"]
		for i in held.size():
			ItemPacksTests._hold(fc_prepare, 1, i + 1, str(held[i]))
	var env := PickupCharacterizationTests._won_fight("pickup_shot_" + kind, prepare)
	if not bool(env.get("ok", false)):
		return {}
	var rt: FlowRuntime = env["rt"]
	var fc: FlowContext = env["fc"]
	if phase != "intro":
		rt.dispatch({ "type": "pickup.skip", "payload": {} })
	if phase == "resolve":
		rt.dispatch({ "type": "pickup.continue", "payload": {} })
	if variant == "swapped":
		_swap_once(rt, fc)
	if variant.begins_with("swap_pick") and not _pick_start(rt, fc, variant):
		PickupFlowTests._done(env)
		return {}
	if variant.begins_with("swap_preview") and not _preview_start(rt, fc, variant):
		PickupFlowTests._done(env)
		return {}
	if seed_text != "" and fc.encounter_ctx != null:
		fc.encounter_ctx.placement_seed = seed_text.to_int()
		fc.last_snapshot = PickupSnapshotBuilder.build(fc, int((fc.last_snapshot.get("meta", {}) as Dictionary).get("t", 0)), fc.pickup_session)
	var snap: Dictionary = fc.last_snapshot.duplicate(true)
	PickupFlowTests._done(env)
	if str(snap.get("type", "")) != (FlowStateIds.RESOLVE if phase == "resolve" else FlowStateIds.PICKUP):
		return {}
	_vary(snap, variant)
	return snap


## The first find with a legal partner is swapped with its first partner, through the real actions of the UI.
static func _swap_once(rt: FlowRuntime, fc: FlowContext) -> void:
	var data: Dictionary = fc.last_snapshot["data"]
	var targets: Dictionary = (data["swap"] as Dictionary)["targets"]
	for f: Dictionary in data["finds"]:
		var find_id := str(f["find_id"])
		var partners: Array = targets.get(find_id, [])
		if partners.is_empty():
			continue
		for step: Array in [["pickup.select", { "find_id": find_id }], ["pickup.swap.start", {}],
				["pickup.swap.pick", { "id": str(partners[0]) }], ["pickup.swap.confirm", {}]]:
			rt.dispatch({ "type": step[0], "payload": step[1] })
		return


## Starts the swap from the first candidate that fits the variant. A candidate that does not fit is cancelled (`pickup.swap.cancel`). False when none fits.
static func _pick_start(rt: FlowRuntime, fc: FlowContext, variant: String) -> bool:
	var data: Dictionary = fc.last_snapshot["data"]
	var targets: Dictionary = (data["swap"] as Dictionary)["targets"]
	var cands: Array = []
	if variant != "swap_pick_pack":
		for f: Dictionary in data["finds"]:
			if ["left", "tried"].has(str(f["status"])) and not (targets.get(str(f["find_id"]), []) as Array).is_empty():
				cands.append({ "find_id": str(f["find_id"]) })
	if variant != "swap_pick":
		for slot: Dictionary in (data["pack"] as Dictionary)["slots"]:
			if not (targets.get(str(slot["id"]), []) as Array).is_empty():
				cands.append({ "pack_id": str(slot["id"]) })
	for payload: Dictionary in cands:
		rt.dispatch({ "type": "pickup.select", "payload": payload })
		rt.dispatch({ "type": "pickup.swap.start", "payload": {} })
		var now: Dictionary = fc.last_snapshot["data"]
		if str(now.get("phase", "")) == "swap_pick" and (variant != "swap_pick_twin" or not ((now["swap"] as Dictionary).get("twins", []) as Array).is_empty()):
			return true
		rt.dispatch({ "type": "pickup.swap.cancel", "payload": {} })
	return false


## Plays `_pick_start`, then taps the first partner of the origin (the first one that is a find of this event for the gathered variant), through the real
## `pickup.swap.pick`. False when core does not publish `swap_preview`.
static func _preview_start(rt: FlowRuntime, fc: FlowContext, variant: String) -> bool:
	if not _pick_start(rt, fc, "swap_pick_pack" if variant == "swap_preview_pack" else "swap_pick"):
		return false
	var data: Dictionary = fc.last_snapshot["data"]
	var sw: Dictionary = data["swap"]
	var gathered_ids: Array = (data["pack"] as Dictionary)["slots"].filter(func(slot: Dictionary) -> bool: return str(slot.get("find_id", "")) != "") \
		.map(func(slot: Dictionary) -> String: return str(slot["id"]))
	for id: Variant in (sw["targets"] as Dictionary).get(str(sw["origin"]), []):
		if variant == "swap_preview_gathered" and not gathered_ids.has(str(id)):
			continue
		rt.dispatch({ "type": "pickup.swap.pick", "payload": { "id": str(id) } })
		return str((fc.last_snapshot["data"] as Dictionary).get("phase", "")) == "swap_preview"
	return false


static func _vary(snap: Dictionary, variant: String) -> void:
	var data: Dictionary = snap["data"]
	match variant:
		"plus", "none":
			data["reaction"] = variant
		"frozen":
			data["frozen"] = true
			data["case"] = "frozen"
			data["reason"] = "froze"
			data["reaction"] = "none"
			for f: Dictionary in data["finds"]:
				f["status"] = "lost"
				f["pick_index"] = -1
			var pack: Dictionary = data["pack"]
			var kept: Array = (pack["slots"] as Array).filter(func(slot: Dictionary) -> bool: return str(slot.get("find_id", "")) == "")
			pack["carried"] = int(pack["carried"]) - ((pack["slots"] as Array).size() - kept.size())
			pack["slots"] = kept
