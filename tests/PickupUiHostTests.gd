# res://tests/PickupUiHostTests.gd
# V2-ITEM-001b step U1: the combat board hosts the pickup event.
# flow.pickup routes to the combat board scene through the real RealmShell. The board stays drawn
# from the snapshot, the encounter HUD is hidden, one PickupEventStage sits on top, and the
# Skip and Continue controls send the slot actions of the snapshot (U9). U7: the stage relays one action (a chosen pack tile or Close); snapshots alone send none.
# The fixture is a hand-built dictionary in the shape of PickupSnapshotBuilder: board keys, actors,
# situation_id, run_count and the slot-keyed actions.

class_name PickupUiHostTests
extends RefCounted

const RealmShellScene := preload("res://ui/shells/RealmShell.tscn")
const PickupRealBoard := preload("res://tests/fixtures/PickupRealBoard.gd")
const _VIEW := Vector2i(1280, 720)
const _LAYOUT := { "profile": &"standard", "safe_insets": Vector4.ZERO, "logical_size": Vector2(1280, 720) }
const _NEW_FILES: Array = [
	"res://ui/screens/combat/PickupEventStage.gd",
	"res://ui/screens/combat/PickupControls.gd",
	"res://ui/screens/combat/PickupSwapBar.gd",
	"res://ui/screens/combat/PickupChoiceBar.gd",
]
const _BANNED_WORDS: Array = ["dispatch", "FlowContext", "Node.new", "StyleBoxFlat.new", "add_child"]
const _HUD_NODES: Array = ["RoundLabel", "ObjectiveLabel", "ObjectiveBanner", "StallPanel", "SpeedBar",
	"StartCombatButton", "AutoToggleButton", "InitiativePanel", "BackButton", "RecenterButton", "CombatResultOverlay"]


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("pickup_ui/pickup_routes_to_the_combat_board", Callable(PickupUiHostTests, "_t_routing"))
	runner.register_test("pickup_ui/stage_is_one_non_blocking_control", Callable(PickupUiHostTests, "_t_stage_mounts_once"))
	runner.register_test("pickup_ui/same_event_does_not_restart_new_event_does", Callable(PickupUiHostTests, "_t_identity"))
	runner.register_test("pickup_ui/encounter_hud_is_hidden_and_comes_back", Callable(PickupUiHostTests, "_t_hud"))
	runner.register_test("pickup_ui/board_draws_the_snapshot_actors_and_size", Callable(PickupUiHostTests, "_t_board"))
	runner.register_test("pickup_ui/board_draws_only_the_row_echoes_on_their_tiles", Callable(PickupUiHostTests, "_t_row_tokens"))
	runner.register_test("pickup_ui/row_tokens_appear_on_their_tile_without_a_slide", Callable(PickupUiHostTests, "_t_no_stale_slide"))
	runner.register_test("pickup_ui/leaving_the_event_restores_tokens_and_clears_barks", Callable(PickupUiHostTests, "_t_leave"))
	runner.register_test("pickup_ui/repeat_and_swap_snapshots_keep_the_row_tokens", Callable(PickupUiHostTests, "_t_repeat"))
	runner.register_test("pickup_ui/real_won_fight_snapshot_draws_its_row", Callable(PickupUiHostTests, "_t_real_snapshot"))
	runner.register_test("pickup_ui/controls_send_the_snapshot_actions", Callable(PickupUiHostTests, "_t_controls"))
	runner.register_test("pickup_ui/controls_are_real_buttons_in_every_build", Callable(PickupUiHostTests, "_t_controls_build"))
	runner.register_test("pickup_ui/close_without_a_plan_is_a_cut_and_sends_the_snapshot_continue_at_once", Callable(PickupUiHostTests, "_t_close_cut"))
	runner.register_test("pickup_ui/stage_relays_actions_and_nodes_below_it_send_none", Callable(PickupUiHostTests, "_t_stage_relays_only"))
	runner.register_test("pickup_ui/new_ui_files_pass_the_source_scan", Callable(PickupUiHostTests, "_t_source_scan"))
	runner.register_test("pickup_ui/back_slot_is_absent_so_back_does_nothing", Callable(PickupUiHostTests, "_t_no_back_slot"))


static func _actors() -> Array:
	return [
		_actor("a1", "Ama", "echo", 2, 3),
		_actor("a2", "Kofi", "echo", 3, 4),
		_actor("m1", "Hollow", "enemy", 6, 2),
	]


static func _actor(id: String, actor_name: String, faction: String, col: int, row: int) -> Dictionary:
	return { "id": id, "name": actor_name, "faction": faction, "grid_pos": { "col": col, "row": row },
		"hp": 10, "current_hp": 10, "max_hp": 12, "emotional_status": "grounded" }


static func _dead_echo() -> Dictionary:
	var dead := _actor("a3", "Esi", "echo", 1, 1)
	dead["hp"] = 0
	dead["current_hp"] = 0
	return dead


## Row order differs from actor order, and the tiles differ from the fight cells, so a host that draws every actor or
## keeps `grid_pos` fails the row tests.
static func _row() -> Array:
	return [
		{ "id": "a2", "name": "Kofi", "standing": 1, "status": "grounded", "is_chooser": false, "tile": { "col": 1, "row": 0 } },
		{ "id": "a1", "name": "Ama", "standing": 1, "status": "grounded", "is_chooser": true, "tile": { "col": 2, "row": 0 } },
	]


static func _pickup(situation: String = "sit_a", run_count: int = 1, phase: String = "idle", cols: int = 6, rows: int = 5) -> Dictionary:
	var actions := { "cta.continue": { "type": "pickup.continue", "slot": "cta.continue" } }
	if phase == "intro":
		actions = { "overlay.skip": { "type": "pickup.skip", "slot": "overlay.skip" } }
	return {
		"type": "flow.pickup", "meta": { "t": 1 },
		"data": { "phase": phase, "situation_id": situation, "run_count": run_count,
			"encounter_id": "host_test", "board_cols": cols, "board_rows": rows, "terrain": {},
			"placement_seed": 0, "actors": _actors() + [_dead_echo(), _actor("m2", "Fallen", "enemy", 4, 4)],
			"row": _row() },
		"actions": actions,
	}


static func _encounter() -> Dictionary:
	return {
		"type": "flow.encounter", "meta": { "t": 1 },
		"data": { "encounter_id": "host_test", "board_cols": 6, "board_rows": 5, "round": 2,
			"round_phase": "actor_turn", "combat_over": false, "actors": _actors(), "current_actor_id": "",
			"stall_level": 1, "objective_state": { "type": "combat" } },
		"actions": {},
	}


# Returns { viewport, realm, combat } or {} when the host scene is missing.
static func _mount(first: Dictionary) -> Dictionary:
	var tree := Engine.get_main_loop() as SceneTree
	var host := tree.current_scene.get_node_or_null("UISnapshotRenderer") if tree != null and tree.current_scene != null else null
	if host == null:
		return {}
	var vp := SubViewport.new()
	vp.size = _VIEW
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	host.add_child(vp)
	var layer := CanvasLayer.new()
	layer.layer = 10
	vp.add_child(layer)
	var realm := RealmShellScene.instantiate() as RealmShell
	layer.add_child(realm)
	realm.set_layout(_LAYOUT)
	realm.set_snapshot(first)
	var combat := realm.get("_active_overlay") as CombatBoardScreen
	if combat == null:
		vp.free()
		return {}
	return { "viewport": vp, "realm": realm, "combat": combat }


static func _stage(fx: Dictionary) -> PickupEventStage:
	return (fx["combat"] as Node).get_node("%PickupEventStage") as PickupEventStage


static func _free(fx: Dictionary) -> void:
	(fx["viewport"] as SubViewport).free()


static func _fail(fx: Dictionary, error: String) -> Dictionary:
	if not fx.is_empty():
		_free(fx)
	return { "ok": false, "error": error }


static func _t_routing() -> Dictionary:
	var fx := _mount(_pickup())
	if fx.is_empty():
		return { "ok": false, "error": "flow.pickup did not mount a CombatBoardScreen through RealmShell" }
	var errors: Array = []
	var table: Dictionary = (fx["realm"] as RealmShell).get("_scene_by_flow_type")
	if not table.has("flow.pickup"):
		errors.append("RealmShell route table has no flow.pickup")
	var scene_path := ((fx["combat"] as Node).scene_file_path)
	if scene_path != "res://ui/screens/combat/CombatBoardScreen.tscn":
		errors.append("flow.pickup mounted %s" % scene_path)
	var app_source := FileAccess.get_file_as_string("res://ui/AppRoot.gd")
	var family_at := app_source.find("const VENTURE_FAMILY")
	var family_end := app_source.find("]", family_at)
	if family_at < 0 or not app_source.substr(family_at, family_end - family_at).contains("\"flow.pickup\""):
		errors.append("AppRoot VENTURE_FAMILY does not list flow.pickup")
	_free(fx)
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_stage_mounts_once() -> Dictionary:
	var fx := _mount(_pickup())
	if fx.is_empty():
		return { "ok": false, "error": "mount failed" }
	var combat := fx["combat"] as CombatBoardScreen
	(fx["realm"] as RealmShell).set_snapshot(_pickup())
	(fx["realm"] as RealmShell).set_snapshot(_pickup())
	var errors: Array = []
	var count := 0
	for child in combat.get_children():
		if child is PickupEventStage:
			count += 1
	if count != 1:
		errors.append("%d stages after three snapshots" % count)
	var stage := _stage(fx)
	if stage == null:
		_free(fx)
		return { "ok": false, "error": "no PickupEventStage" }
	if not stage.visible:
		errors.append("stage hidden during the event")
	if stage.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		errors.append("stage blocks the mouse")
	if stage.anchor_right != 1.0 or stage.anchor_bottom != 1.0:
		errors.append("stage is not full rect")
	# The stage holds the strip (U4), the swap bar (U8), the Skip and Continue controls (U9), the card layer (U7) and the two tiles of the swap trade (U8 step 7), last so they draw over the strip.
	# The layer holds the card, then the one CauseTooltip (U8): it draws over the card.
	var kinds: Array = stage.get_children().map(func(n: Node) -> String: return n.get_class() if not (n is PickupPackStrip) else n.name)
	if stage.get_child_count() != 6 or not (stage.get_child(0) is PickupPackStrip) or not (stage.get_child(1) is PickupSwapBar) or not (stage.get_child(2) is PickupControls) \
			or not (stage.get_child(3) is CanvasLayer) or stage.get_child(4).name != &"TradeIn" or stage.get_child(5).name != &"TradeOut":
		errors.append("the stage holds anything but the pack strip, the swap bar, the controls, the card layer and the two trade tiles (U4, U7, U8, U9): %s" % [kinds])
	else:
		for tile_name: String in ["TradeIn", "TradeOut"]:
			var flyer := stage.get_node("%" + tile_name) as Control
			if flyer.visible or flyer.mouse_filter != Control.MOUSE_FILTER_IGNORE or flyer.focus_mode != Control.FOCUS_NONE:
				errors.append("%s must start hidden, ignore the mouse and take no focus" % tile_name)
		var bar := stage.get_child(1) as PickupSwapBar
		if bar.mouse_filter != Control.MOUSE_FILTER_IGNORE or bar.anchor_right != 1.0 or bar.anchor_bottom != 1.0:
			errors.append("the swap bar must be a full rect control that ignores the mouse")
		var layer := stage.get_child(3) as CanvasLayer
		if layer.get_child_count() != 2 or not (layer.get_child(0) is PickupDetailsCard) or not (layer.get_child(1) is CauseTooltip):
			errors.append("the card layer holds anything but the card and then the tooltip (U8): %s" % [layer.get_children().map(func(n: Node) -> String: return n.get_class())])
	if stage.name != &"PickupEventStage":
		errors.append("stage name changed")
	_free(fx)
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_identity() -> Dictionary:
	var fx := _mount(_pickup())
	if fx.is_empty():
		return { "ok": false, "error": "mount failed" }
	var realm := fx["realm"] as RealmShell
	var stage := _stage(fx)
	var errors: Array = []
	realm.set_snapshot(_pickup())
	realm.set_snapshot(_pickup("sit_a", 1, "idle"))
	if stage.start_count() != 1:
		errors.append("same event restarted: %d starts" % stage.start_count())
	realm.set_snapshot(_pickup("sit_a", 2))
	if stage.start_count() != 2:
		errors.append("new run_count did not restart: %d" % stage.start_count())
	realm.set_snapshot(_pickup("sit_b", 2))
	if stage.start_count() != 3:
		errors.append("new situation did not restart: %d" % stage.start_count())
	realm.set_snapshot(_pickup("sit_b", 2, "intro"))
	if stage.start_count() != 3:
		errors.append("a phase change restarted the event: %d" % stage.start_count())
	realm.set_snapshot(_encounter())
	realm.set_snapshot(_pickup("sit_b", 2))
	if stage.start_count() != 4:
		errors.append("an event after leaving the board did not start fresh: %d" % stage.start_count())
	_free(fx)
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_hud() -> Dictionary:
	var fx := _mount(_encounter())
	if fx.is_empty():
		return { "ok": false, "error": "mount failed" }
	var combat := fx["combat"] as CombatBoardScreen
	var realm := fx["realm"] as RealmShell
	var errors: Array = []
	if not (combat.get_node("%SpeedBar") as Control).visible:
		errors.append("premise: speed bar hidden during an encounter")
	if not (combat.get_node("%StallPanel") as Control).visible:
		errors.append("premise: stall panel not shown by stall_level 1")
	if _stage(fx).visible:
		errors.append("stage visible during an encounter")
	realm.set_snapshot(_pickup())
	for node_name: String in _HUD_NODES:
		var node := combat.find_child(node_name, true, false) as CanvasItem
		if node == null:
			errors.append("HUD node %s not found" % node_name)
		elif node.visible:
			errors.append("%s is visible during the event" % node_name)
	realm.set_snapshot(_encounter())
	if not (combat.get_node("%SpeedBar") as Control).visible:
		errors.append("speed bar did not come back after the event")
	if _stage(fx).visible:
		errors.append("stage still visible after the event")
	_free(fx)
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_board() -> Dictionary:
	var fx := _mount(_pickup())
	if fx.is_empty():
		return { "ok": false, "error": "mount failed" }
	var combat := fx["combat"] as CombatBoardScreen
	var errors: Array = []
	var board := combat.get_node("%Board") as TileMapLayer
	if board.get_used_cells().size() != 30:
		errors.append("board drew %d cells, wanted 30 (6 x 5)" % board.get_used_cells().size())
	var last_actors: Array = combat.get("_last_actors")
	if last_actors.size() != 2:
		errors.append("screen holds %d actors, wanted the 2 row Echoes" % last_actors.size())
	var tokens: Array = (combat.get_node("%TokenLayer") as Node).get("_tokens")
	if tokens.size() != 2:
		errors.append("token layer holds %d tokens, wanted 2" % tokens.size())
	_free(fx)
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _tokens_of(fx: Dictionary) -> Array:
	return (fx["combat"].get_node("%TokenLayer") as Node).get("_tokens")


static func _drawn_cell_errors(combat: CombatBoardScreen, row: Array, errors: Array) -> void:
	var layer := combat.get_node("%TokenLayer") as CombatTokenLayer
	var board := combat.get_node("%Board") as TileMapLayer
	for entry: Dictionary in row:
		var tile: Dictionary = entry["tile"]
		var want := board.map_to_local(Vector2i(int(tile["col"]), int(tile["row"])))
		var got := layer.display_cell_position(str(entry["id"]))
		if got == Vector2.INF or not got.is_equal_approx(want):
			errors.append("token %s is drawn at %s, wanted %s" % [entry["id"], got, want])


static func _row_errors(fx: Dictionary, row: Array, errors: Array) -> void:
	var ids: Array = []
	var cells: Array = []
	for tok: Dictionary in _tokens_of(fx):
		ids.append(str(tok["actor_id"]))
		cells.append(tok["grid_pos"])
		if str(tok["faction"]) != "echo":
			errors.append("a %s token is drawn" % tok["faction"])
		if float(tok["hp_ratio"]) <= 0.0:
			errors.append("a dead actor token is drawn")
	var want_ids: Array = row.map(func(e: Dictionary) -> String: return str(e["id"]))
	if ids != want_ids:
		errors.append("token ids %s, row ids %s" % [ids, want_ids])
	for i in mini(cells.size(), row.size()):
		if cells[i] != row[i]["tile"]:
			errors.append("token %d is at %s, tile is %s" % [i, cells[i], row[i]["tile"]])
	if str((fx["combat"].get_node("%TokenLayer") as Node).get("_active_actor_id")) != "":
		errors.append("a token has the selection ring in the pickup event")


static func _t_row_tokens() -> Dictionary:
	var fx := _mount(_pickup())
	if fx.is_empty():
		return { "ok": false, "error": "mount failed" }
	var errors: Array = []
	var snap := _pickup()
	_row_errors(fx, snap["data"]["row"], errors)
	_drawn_cell_errors(fx["combat"], snap["data"]["row"], errors)
	var layer := fx["combat"].get_node("%TokenLayer") as CanvasItem
	if not layer.visible:
		errors.append("token layer is hidden")
	var held: Array = fx["combat"].get("_last_actors")
	if held.size() != 2 or held[0]["grid_pos"] != snap["data"]["row"][0]["tile"]:
		errors.append("_last_actors does not hold the row actors on their tiles")
	_free(fx)
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


## Entering from a fight: tokens already drawn at fight cells must not slide to the tiles.
static func _t_no_stale_slide() -> Dictionary:
	var fx := _mount(_encounter())
	if fx.is_empty():
		return { "ok": false, "error": "mount failed" }
	var errors: Array = []
	(fx["realm"] as RealmShell).set_snapshot(_pickup())
	_drawn_cell_errors(fx["combat"], _pickup()["data"]["row"], errors)
	_free(fx)
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_leave() -> Dictionary:
	var fx := _mount(_pickup())
	if fx.is_empty():
		return { "ok": false, "error": "mount failed" }
	var combat := fx["combat"] as CombatBoardScreen
	var barks := combat.get_node_or_null("%BarkPopupLayer") as BarkPopupLayer
	var errors: Array = []
	if barks != null:
		barks.show_barks([{ "actor_id": "a1", "bark_line": "Hm.", "kind": "bark" }])
		if (barks.get("_active_popups") as Dictionary).is_empty():
			errors.append("control: no bark popup existed before the leave, the check proves nothing")
	(fx["realm"] as RealmShell).set_snapshot(_encounter())
	if _tokens_of(fx).size() != 3:
		errors.append("after the event the board holds %d tokens, wanted the 3 encounter actors" % _tokens_of(fx).size())
	if barks != null and not (barks.get("_active_popups") as Dictionary).is_empty():
		errors.append("a bark popup outlived the event")
	var layer := combat.get_node("%TokenLayer") as CombatTokenLayer
	var board := combat.get_node("%Board") as TileMapLayer
	for actor: Dictionary in _actors():
		var gp: Dictionary = actor["grid_pos"]
		var want := board.map_to_local(Vector2i(int(gp["col"]), int(gp["row"])))
		if not layer.display_cell_position(str(actor["id"])).is_equal_approx(want):
			errors.append("token %s did not return to its fight cell" % actor["id"])
	_free(fx)
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_repeat() -> Dictionary:
	var fx := _mount(_pickup())
	if fx.is_empty():
		return { "ok": false, "error": "mount failed" }
	var errors: Array = []
	var before: Array = _tokens_of(fx).duplicate(true)
	var realm := fx["realm"] as RealmShell
	realm.set_snapshot(_pickup())
	realm.set_snapshot(_pickup("sit_a", 1, "intro"))
	if _tokens_of(fx) != before:
		errors.append("a repeat snapshot changed the tokens")
	var swapped := _pickup()
	swapped["data"]["pack"] = { "slots": [] }
	realm.set_snapshot(swapped)
	_row_errors(fx, _pickup()["data"]["row"], errors)
	_drawn_cell_errors(fx["combat"], _pickup()["data"]["row"], errors)
	_free(fx)
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


## The real builder output: a won fight, row tiles from PickupPlacement.
static func _t_real_snapshot() -> Dictionary:
	var snap := PickupRealBoard.snapshot("empty")
	if snap.is_empty():
		return { "ok": false, "error": "the fixture fight did not reach the event" }
	var row: Array = snap["data"]["row"]
	var fx := _mount(snap)
	if fx.is_empty():
		return { "ok": false, "error": "mount failed" }
	var errors: Array = []
	if row.is_empty():
		errors.append("the real snapshot has an empty row")
	# The idle picture has the chooser on its end tile (R6b); the others stand on their row tiles.
	var drawn: Array = row.duplicate(true)
	var end_cell: Dictionary = PickupEventPlan.build(snap)["chooser_end_cell"]
	for e: Dictionary in drawn:
		if bool(e["is_chooser"]):
			e["tile"] = end_cell
	_row_errors(fx, drawn, errors)
	_drawn_cell_errors(fx["combat"], drawn, errors)
	_free(fx)
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_controls() -> Dictionary:
	var intro := _pickup("sit_a", 1, "intro")
	var idle := _pickup("sit_a", 1, "idle")
	var fx := _mount(intro)
	if fx.is_empty():
		return { "ok": false, "error": "mount failed" }
	var realm := fx["realm"] as RealmShell
	var controls := _stage(fx).controls()
	var sent: Array = []
	realm.action_requested.connect(func(action: Dictionary) -> void: sent.append(action))
	var errors: Array = []
	var skip := controls.skip_button()
	var cont := controls.continue_button()
	# This fixture has no look values, so no intro can be drawn: Skip shows at once and fully.
	if not skip.visible or cont.visible or absf(skip.modulate.a - 1.0) > 0.001:
		errors.append("intro without a plan must show Skip only, at full opacity")
	skip.pressed.emit()
	realm.set_snapshot(idle)
	if skip.visible or not cont.visible or absf(cont.modulate.a - 1.0) > 0.001:
		errors.append("idle phase must show Continue only, at full opacity")
	cont.pressed.emit()
	if sent != [(intro["actions"] as Dictionary)["overlay.skip"], (idle["actions"] as Dictionary)["cta.continue"]]:
		errors.append("sent %s, wanted the two actions of the snapshots" % [sent])
	realm.set_snapshot(_encounter())
	if controls.is_shown() or skip.visible or cont.visible:
		errors.append("the controls stay visible after the event")
	_free(fx)
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


## The hand-built snapshot has no `pointer_look`, so no plan and no close can be drawn: Continue is relayed at once and the stage content hides.
static func _t_close_cut() -> Dictionary:
	var idle := _pickup("sit_a", 1, "idle")
	var fx := _mount(idle)
	if fx.is_empty():
		return { "ok": false, "error": "mount failed" }
	var realm := fx["realm"] as RealmShell
	var stage := _stage(fx)
	var sent: Array = []
	realm.action_requested.connect(func(action: Dictionary) -> void: sent.append(action))
	var errors: Array = []
	stage.controls().advance(1.0)
	stage.controls().continue_button().pressed.emit()
	if sent != [(idle["actions"] as Dictionary)["cta.continue"]]:
		errors.append("sent %s, wanted the snapshot's cta.continue at once" % [sent])
	if stage.is_closing() or not stage.is_closed() or stage.is_processing() or stage.pack_strip().visible or stage.controls().visible:
		errors.append("a cut left a clock or the content (closing %s, closed %s, strip %s, controls %s)" % [stage.is_closing(), stage.is_closed(), stage.pack_strip().visible, stage.controls().visible])
	_free(fx)
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_controls_build() -> Dictionary:
	var fx := _mount(_pickup("sit_a", 1, "idle"))
	if fx.is_empty():
		return { "ok": false, "error": "mount failed" }
	var controls := _stage(fx).controls()
	var skip := controls.skip_button()
	var cont := controls.continue_button()
	var errors: Array = []
	if skip.custom_minimum_size.x < 96.0 or skip.custom_minimum_size.y < 48.0:
		errors.append("Skip is %s, under 96x48" % skip.custom_minimum_size)
	if cont.custom_minimum_size.x < 96.0 or cont.custom_minimum_size.y < 56.0:
		errors.append("Continue is %s, under 96x56" % cont.custom_minimum_size)
	for button: Button in [skip, cont]:
		if button.theme_type_variation != &"PickupControlButton":
			errors.append("%s is %s, wanted the built PickupControlButton look" % [button.name, button.theme_type_variation])
	if skip.text != PickupUiText.line("btn.skip") or cont.text != PickupUiText.line("btn.continue"):
		errors.append("the texts are '%s' and '%s', wanted the PickupUiText lines" % [skip.text, cont.text])
	if controls.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		errors.append("the controls slot blocks the mouse")
	# Not a debug-only node: the script has no build gate, so a release build has the same controls.
	var source := FileAccess.get_file_as_string("res://ui/screens/combat/PickupControls.gd")
	if source.contains("is_debug_build") or source.contains("queue_free"):
		errors.append("PickupControls.gd gates itself on the build")
	_free(fx)
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_stage_relays_only() -> Dictionary:
	var fx := _mount(_pickup())
	if fx.is_empty():
		return { "ok": false, "error": "mount failed" }
	var stage := _stage(fx)
	var errors: Array = []
	# U7: the stage itself relays the one action of a chosen pack tile or a closed card; no node below it declares one.
	var nodes: Array = stage.find_children("*", "", true, false)
	for node: Node in nodes:
		for sig in node.get_signal_list():
			if str(sig["name"]) == "action_requested":
				errors.append("%s declares action_requested" % node.name)
	var sent: Array = []
	(fx["realm"] as RealmShell).action_requested.connect(func(action: Dictionary) -> void: sent.append(action))
	(fx["realm"] as RealmShell).set_snapshot(_pickup())
	(fx["realm"] as RealmShell).set_snapshot(_pickup("sit_b", 3))
	if not sent.is_empty():
		errors.append("snapshots alone sent %d actions" % sent.size())
	_free(fx)
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_source_scan() -> Dictionary:
	var errors: Array = []
	for path: String in _NEW_FILES:
		var text := FileAccess.get_file_as_string(path)
		if text.is_empty():
			errors.append("%s unreadable" % path)
		for word: String in _BANNED_WORDS:
			if text.contains(word):
				errors.append("%s contains %s" % [path, word])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_no_back_slot() -> Dictionary:
	var errors: Array = []
	for phase in ["intro", "idle"]:
		var actions: Dictionary = _pickup("sit_a", 1, phase)["actions"]
		if actions.has("nav.back"):
			errors.append("%s snapshot carries a Back slot" % phase)
	var fx := _mount(_pickup())
	if fx.is_empty():
		return { "ok": false, "error": "mount failed" }
	if (fx["combat"].get_node("%BackButton") as Control).visible:
		errors.append("Back button visible during the event")
	_free(fx)
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }
