# res://tests/fixtures/PickupRealBoard.gd
# A REAL flow.pickup snapshot for screenshots (V2-ITEM-001b U4). It plays a real won fight on realm.01 stage.0
# through FlowRuntime (the same helpers the pickup tests use), with armed finds and held pieces, and returns the
# snapshot the app would publish: real board size, terrain, placement seed, actors, pack, swap and allowances.
# Nothing is hand-written. It writes save files under ECHOES_TEST_SAVE_DIR (or the test default) and removes them.
# Run it only from tools that set ECHOES_TEST_SAVE_DIR to a fresh directory (scripts/screenshot.gd, steps "real_pickup:" and "real_resolve:").
extends RefCounted

const SCENES := {
	"empty": { "held": [], "finds": ["ph_weapon_a", "ph_relic_a"], "cap": 2 },
	"near": { "held": ["ph_armor_a", "ph_charm_a"], "finds": ["ph_consumable_a"], "cap": 1 },
	"full": { "held": ["ph_armor_a", "ph_charm_a", "ph_relic_a", "ph_weapon_a"], "finds": ["ph_consumable_a"], "cap": 1 },
	"twins": { "held": ["ph_weapon_a", "ph_weapon_a", "ph_weapon_a", "ph_weapon_a"], "finds": ["ph_weapon_a"], "cap": 1 },
	"many": { "held": ["ph_armor_a", "ph_charm_a", "ph_relic_a", "ph_weapon_a"], "finds": ["ph_consumable_a", "ph_weapon_a", "ph_relic_a"], "cap": 3 },
	"gathered": { "held": ["ph_armor_a", "ph_charm_a", "ph_relic_a"], "finds": ["ph_consumable_a", "ph_weapon_a"], "cap": 2 },
	# Resolve stills (U10-3). `stage_clear`: the objective fight clears the stage, so the held card is a stage-clearing one with an event (pack 2, three finds: two taken, one left).
	# `eight`: eight finds, the empty pack takes four, so the card holds eight tiles. `frozen`: the drawn chooser starts at fear 95 and morale 0, so core may freeze it
	# (the step that renders it checks that `pickup_result.lost` is not empty and says so when it is).
	"stage_clear": { "held": [], "finds": ["ph_weapon_a", "ph_relic_a", "ph_charm_a"], "cap": 3, "pack": 2, "objective": true },
	"eight": { "held": [], "finds": ["ph_weapon_a", "ph_relic_a", "ph_armor_a", "ph_charm_a", "ph_consumable_a", "ph_weapon_a", "ph_relic_a", "ph_armor_a"], "cap": 8 },
	"frozen": { "held": [], "finds": ["ph_weapon_a", "ph_relic_a"], "cap": 2, "fear": 95 },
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
## Two more variants: `swap_preview_mid` (the second partner of the origin find) and `swap_preview_pack_mid` (the second pack item with a partner is the origin).
## "swap_done_find" and "swap_done_gathered" go on from the two preview variants and press the preview's own `cta.confirm` (real `pickup.swap.confirm`): the snapshot is the
## first one a board sees after a reload with the swap spent (the held drop and the gathered drop);
## board, actors, terrain and the rest stay real.
## `stash`: the snapshot the next real action publishes, for the fixtures that play two snapshots one after the other. For a `swap_preview_*` variant it is the one
## `cta.confirm` publishes (the trade), for the first publish of the intro (phase "intro") the one `pickup.skip` publishes (idle, the swap newly offered). Else [].
## `seed_text`: "" keeps the fight's placement seed. A number replaces it, then the real builder runs again, so core
## recomputes `row[].tile` and `finds[].tile` (the row axis depends on the seed). Nothing is edited by hand.
static var stash: Array = []


static func snapshot(kind: String, phase: String = "idle", variant: String = "", seed_text: String = "") -> Dictionary:
	stash = []
	var spec_v: Variant = SCENES.get(kind, {})
	if not (spec_v is Dictionary) or (spec_v as Dictionary).is_empty():
		return {}
	var spec: Dictionary = spec_v
	var cfg := PickupFlowTests._cfg(int(spec.get("pack", 4)), int(spec["cap"]))
	# A scene with `fear` freezes its chooser. The chooser is drawn by core, so a first fight with the same seed and no fear names it,
	# and the second fight scares only that Echo (a party at fear 95 would not win the fight).
	var fear_id := ""
	if spec.has("fear"):
		var probe := _fight(kind, spec, cfg, "")
		if bool(probe.get("ok", false)):
			fear_id = str(PickupFlowTests._record(probe["fc"] as FlowContext).get("chooser", ""))
		PickupFlowTests._done(probe)
	var env := _fight(kind, spec, cfg, fear_id)
	if not bool(env.get("ok", false)):
		return {}
	var rt: FlowRuntime = env["rt"]
	var fc: FlowContext = env["fc"]
	if phase != "intro":
		rt.dispatch({ "type": "pickup.skip", "payload": {} })
	if variant.begins_with("swapped") and phase == "resolve":
		_swap_once(rt, fc, variant == "swapped_gathered")
	if phase == "resolve":
		rt.dispatch({ "type": "pickup.continue", "payload": {} })
	if variant.begins_with("swapped") and phase != "resolve":
		_swap_once(rt, fc, variant == "swapped_gathered")
	if variant.begins_with("swap_pick") and not _pick_start(rt, fc, variant):
		PickupFlowTests._done(env)
		return {}
	var done_variant := variant.begins_with("swap_done")
	var preview_variant := variant.replace("swap_done", "swap_preview") if done_variant else variant
	if preview_variant.begins_with("swap_preview") and not _preview_start(rt, fc, preview_variant):
		PickupFlowTests._done(env)
		return {}
	if done_variant:
		rt.dispatch(((fc.last_snapshot["actions"] as Dictionary)["cta.confirm"] as Dictionary))
	if seed_text != "" and fc.encounter_ctx != null:
		fc.encounter_ctx.placement_seed = seed_text.to_int()
		fc.last_snapshot = PickupSnapshotBuilder.build(fc, int((fc.last_snapshot.get("meta", {}) as Dictionary).get("t", 0)), fc.pickup_session)
	var snap: Dictionary = fc.last_snapshot.duplicate(true)
	stash = _next_snapshots(rt, fc, phase, variant, seed_text)
	PickupFlowTests._done(env)
	if str(snap.get("type", "")) != (FlowStateIds.RESOLVE if phase == "resolve" else FlowStateIds.PICKUP):
		return {}
	if phase != "resolve":
		_vary(snap, variant)
	return snap


## A real won fight for the scene `spec`. `fear_id` (an Echo id) starts that Echo at fear 95 and morale 0, the values the dev freeze scene writes.
static func _fight(kind: String, spec: Dictionary, cfg: ConfigService, fear_id: String) -> Dictionary:
	var held: Array = spec["held"]
	var prepare := func(env: Dictionary) -> void:
		PickupFlowTests._prepare(env, cfg, PickupStateTests._finds(spec["finds"]), bool(spec.get("objective", false)), -1)
		var fc_prepare: FlowContext = env["flow_ctx"]
		for echo: Dictionary in fc_prepare.save_data["sanctum"]["roster"]:
			if fear_id != "" and str(echo.get("id", "")) == fear_id:
				echo["emotion"] = { "morale_current": 0, "fear_current": int(spec["fear"]) }
		for i in held.size():
			ItemPacksTests._hold(fc_prepare, 1, i + 1, str(held[i]))
	return PickupCharacterizationTests._won_fight("pickup_shot_" + kind, prepare)


## The snapshot the next real action publishes (see `stash`): the confirm of a swap preview, or the skip of the intro. [] for any other fixture.
static func _next_snapshots(rt: FlowRuntime, fc: FlowContext, phase: String, variant: String, seed_text: String) -> Array:
	if variant.begins_with("swap_preview") and phase == "idle":
		var confirm_v: Variant = (fc.last_snapshot.get("actions", {}) as Dictionary).get("cta.confirm", null)
		if not (confirm_v is Dictionary):
			return []
		rt.dispatch(confirm_v as Dictionary)
	elif phase == "intro" and variant == "":
		rt.dispatch({ "type": "pickup.skip", "payload": {} })
	else:
		return []
	if seed_text != "" and fc.encounter_ctx != null:
		fc.encounter_ctx.placement_seed = seed_text.to_int()
		fc.last_snapshot = PickupSnapshotBuilder.build(fc, int((fc.last_snapshot.get("meta", {}) as Dictionary).get("t", 0)), fc.pickup_session)
	return [fc.last_snapshot.duplicate(true)]


## The first find with a legal partner is swapped with its first partner, through the real actions of the UI.
## `of_event`: only a partner that is a find of this event in the pack counts (the swapped-out item then goes back to `left`).
static func _swap_once(rt: FlowRuntime, fc: FlowContext, of_event: bool = false) -> void:
	var data: Dictionary = fc.last_snapshot["data"]
	var targets: Dictionary = (data["swap"] as Dictionary)["targets"]
	var gathered_ids: Array = (data["pack"] as Dictionary)["slots"].filter(func(slot: Dictionary) -> bool: return str(slot.get("find_id", "")) != "") \
		.map(func(slot: Dictionary) -> String: return str(slot["id"]))
	for f: Dictionary in data["finds"]:
		var find_id := str(f["find_id"])
		var partners: Array = targets.get(find_id, [])
		if of_event:
			partners = partners.filter(func(id: Variant) -> bool: return gathered_ids.has(str(id)))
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
	if variant != "swap_pick_pack" and variant != "swap_pick_pack_mid":
		for f: Dictionary in data["finds"]:
			if ["left", "tried"].has(str(f["status"])) and not (targets.get(str(f["find_id"]), []) as Array).is_empty():
				cands.append({ "find_id": str(f["find_id"]) })
	if variant != "swap_pick":
		for slot: Dictionary in (data["pack"] as Dictionary)["slots"]:
			if not (targets.get(str(slot["id"]), []) as Array).is_empty():
				cands.append({ "pack_id": str(slot["id"]) })
	if variant == "swap_pick_pack_mid" and cands.size() > 1:
		cands = cands.slice(1)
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
	if not _pick_start(rt, fc, "swap_pick_pack" if variant == "swap_preview_pack" else ("swap_pick_pack_mid" if variant == "swap_preview_pack_mid" else "swap_pick")):
		return false
	var data: Dictionary = fc.last_snapshot["data"]
	var sw: Dictionary = data["swap"]
	var gathered_ids: Array = (data["pack"] as Dictionary)["slots"].filter(func(slot: Dictionary) -> bool: return str(slot.get("find_id", "")) != "") \
		.map(func(slot: Dictionary) -> String: return str(slot["id"]))
	var skipped_first := false
	for id: Variant in (sw["targets"] as Dictionary).get(str(sw["origin"]), []):
		if variant == "swap_preview_gathered" and not gathered_ids.has(str(id)):
			continue
		if variant == "swap_preview_mid" and not skipped_first:
			skipped_first = true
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
