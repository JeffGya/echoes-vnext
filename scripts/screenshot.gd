# Renders a chosen UI screen state to a PNG (ANSWERS.md #65).
#
# Usage (1920x1080 is the reference composition size, AGENTS.md "UI Rules"):
#   xvfb-run -a -s '-screen 0 1920x1080x24' godot --path <checkout> --rendering-driver opengl3 \
#       --resolution 1920x1080 --script res://scripts/screenshot.gd -- <fixture|all|list> [out_dir]
#
#   <fixture>  one key of FIXTURES; "all" renders every fixture; "list" prints the keys.
#   [out_dir]  an absolute directory; default user://screenshots. Output: <out_dir>/<fixture>.png.
#   [profile]  compact, standard or wide: forces that layout profile. Output: <fixture>_<profile>.png.
#
# On macOS, run it from a real window without xvfb:
#   godot --path <checkout> --resolution 1920x1080 --script res://scripts/screenshot.gd -- <fixture> <out_dir>
# Godot's --headless mode cannot render screenshots (dummy renderer, null texture).
#
# The layer hierarchy (RealmShell on layer 10, ModalHost on layer 40, as in Approot.tscn) lives
# in screenshot_harness.tscn (AGENTS.md "Build structure in .tscn"). This script only instances it,
# feeds it a hand-built snapshot and saves the frame. It never boots FlowRuntime, so it writes no save and does not touch the test save
# directory. Step real_pickup:<kind>[:idle|intro][:<variant>][:seed=<n>]; a seed makes core place the row again (pickup_idle_axis_a
# seed 0 gives the row axis, falling to the right; pickup_idle_axis_b seed 1 the col axis, rising to the right).
# EXCEPTION: the fixtures pickup_pack_*, pickup_idle_* and pickup_intro_* play a real won fight through
# FlowRuntime (tests/fixtures/PickupRealBoard.gd) and publish its real flow.pickup snapshot. pickup_idle_* then set only
# the event keys reaction (plus, none) or frozen; the board stays real. pickup_intro_* publish the real first (intro) snapshot. Run them with
# ECHOES_TEST_SAVE_DIR=<fresh dir>; they write and delete save files there. ECHOES_CLIP_EXTRA=<frames> keeps the app running that many frames after the shot (for --write-movie recordings). Fixture pickup_host stays the hand-built U1 frame.
# Step real_resolve:<scene>[:<variant>] publishes the real held Resolve card (after pickup.continue) of the same real fight (PickupRealBoard); step scroll_top scrolls its body up.
# EXCEPTION 2: the fixtures debugmenu_* instance the REAL ui/Approot.tscn (real DebugPanel, DebugSceneMenu, DBG button) over a real path board
# (PickupDebugTests._live) and press the real buttons. Steps: dbg:open (DBG button), dbg:sanctum (move the runtime to the Sanctum), dbg:press:<UniqueName> (a menu button), dbg:tab:<sanctum|path|combat>, dbg:scenario:<1-4>, dbg:toggle:<option cell 1-4>.
# The root file name gets the size: <fixture>_<W>x<H>.png. AppRoot boots its own runtime first (reads user://saves/slot_01.json, creates it when absent); the fixture then
# swaps in the test runtime, so the playing save is not changed after boot. Run with ECHOES_TEST_SAVE_DIR=<fresh dir>.
#   godot --path . --resolution 1280x720 --script res://scripts/screenshot.gd -- debugmenu_idle <out_dir>   (also 960x540)
# A fixture's snapshots are applied in order; a flow.resolve snapshot opens as the
# resolve modal over the board before it. To add a screen state, add a FIXTURES entry.
# A fixture copies the snapshot contract; update it when that contract changes.
extends SceneTree

const InventoryUIFixtures := preload("res://tests/fixtures/InventoryUIFixtures.gd")
const PickupRealBoard := preload("res://tests/fixtures/PickupRealBoard.gd")
const HarnessScene := preload("res://scripts/screenshot_harness.tscn")
const SanctumHarnessScene := preload("res://scripts/screenshot_harness_sanctum.tscn")
const AppRootScene := preload("res://ui/Approot.tscn")
const SETTLE_FRAMES := 45


func _initialize() -> void:
	_run()


func _run() -> void:
	# The root enters the tree after _initialize; nodes added before that never get _ready.
	await process_frame
	var args := OS.get_cmdline_user_args()
	var which := str(args[0]) if args.size() > 0 else "list"
	var out_dir := str(args[1]) if args.size() > 1 else "user://screenshots"
	var profile := str(args[2]) if args.size() > 2 else ""
	var fixtures := _fixtures()
	if which == "list" or (which != "all" and not fixtures.has(which)):
		print("Fixtures: all, ", ", ".join(PackedStringArray(fixtures.keys())))
		quit(0 if which == "list" else 1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	var names: Array = fixtures.keys() if which == "all" else [which]
	for fixture_name in names:
		await _render_fixture(str(fixture_name), fixtures[fixture_name], out_dir, profile)
	quit(0)


func _render_fixture(fixture_name: String, snapshots: Array, out_dir: String, profile: String = "") -> void:
	if fixture_name.begins_with("debugmenu_"):
		await _render_debug_menu(fixture_name, snapshots, out_dir)
		return
	var layout := ResponsiveLayoutController.calculate_layout(Vector2(root.size))
	if not profile.is_empty():
		layout["profile"] = StringName(profile)
	ResponsiveLayoutController.apply_content_scale_size(root, layout)
	if fixture_name.begins_with("copy_"):
		await _render_copy_part(fixture_name, out_dir, profile, layout)
		return
	if fixture_name == "u5_glyphs":
		await _render_u5_glyphs(out_dir, profile, layout)
		return
	if fixture_name.begins_with("keeper_thread_"):
		await _render_keeper_intro(fixture_name, snapshots, out_dir, profile, layout)
		return

	# A fixture of flow.summon snapshots needs the Sanctum shell, which owns that screen.
	var sanctum_fixture: bool = fixture_name.begins_with("summon_") or fixture_name.begins_with("invs_") or fixture_name.begins_with("weave_")
	var harness := (SanctumHarnessScene if sanctum_fixture else HarnessScene).instantiate()
	root.add_child(harness)
	var shell := harness.get_node("ContentLayer/SanctumShell" if sanctum_fixture else "ContentLayer/RealmShell") as Control
	var modal_host := harness.get_node("ModalLayer/ModalHost") as Control
	shell.modal_requested.connect(func(modal_id: StringName, payload: Dictionary) -> void:
		modal_host.call("present_modal_for_id", modal_id, shell.call("modal_scene_for", modal_id), payload))

	shell.call("set_layout", layout)
	for snap in snapshots:
		if snap is Dictionary and snap.has("_modal"):
			var req: Dictionary = snap["_modal"]
			modal_host.call("present_modal_for_id", req["id"], shell.call("modal_scene_for", req["id"]), req["payload"])
		elif snap is String and (snap as String).begins_with("real_pickup:"):
			var real_parts: PackedStringArray = (snap as String).split(":")
			var real_phase := "idle"
			var real_variant := ""
			var real_seed := ""
			for token in real_parts.slice(2):
				if token.begins_with("seed="):
					real_seed = token.substr(5)
				elif token == "idle" or token == "intro":
					real_phase = token
				else:
					real_variant = token
			var real_snap: Dictionary = PickupRealBoard.snapshot(real_parts[1], real_phase, real_variant, real_seed)
			if real_snap.is_empty():
				push_error("real_pickup fixture %s did not reach the pickup event" % real_parts[1])
			else:
				shell.call("set_snapshot", real_snap)
		elif snap is String and (snap as String).begins_with("real_resolve:"):
			var res_parts: PackedStringArray = (snap as String).split(":")
			var res_snap: Dictionary = PickupRealBoard.snapshot(res_parts[1], "resolve", res_parts[2] if res_parts.size() > 2 else "", "")
			var res_event_v: Variant = (res_snap.get("data", {}) as Dictionary).get("pickup_result", null)
			if res_snap.is_empty() or not (res_event_v is Dictionary):
				push_error("real_resolve fixture %s did not reach a Resolve card with pickup_result" % res_parts[1])
			else:
				var res_event: Dictionary = res_event_v
				print("REAL pickup_result: taken %d, left %d, lost %d, dropped %s" % [(res_event["taken"] as Array).size(),
					(res_event["left"] as Array).size(), (res_event["lost"] as Array).size(), "yes" if not (res_event["dropped"] as Dictionary).is_empty() else "no"])
				if res_parts[1] == "frozen" and (res_event["lost"] as Array).is_empty():
					push_error("real_resolve:frozen: the chooser did not freeze, so this still is NOT a frozen card")
				shell.call("set_snapshot", res_snap)
		elif snap is String and (snap as String).begins_with("u6b_after_fired:"):
			# TEMPORARY U6b: wait for the real hazard_effect_fired signal, then the given frames, so the shot always catches the numbers.
			var u6_wait_screen := harness.find_child("Board", true, false).owner
			var u6_fired := [false]
			u6_wait_screen.connect("hazard_effect_fired", func() -> void: u6_fired[0] = true, CONNECT_ONE_SHOT)
			var u6_guard := 0
			while not u6_fired[0] and u6_guard < 600:
				await process_frame
				u6_guard += 1
			for _w in range(int((snap as String).substr(16))):
				await process_frame
		elif snap is String and (snap as String).begins_with("u6b_shot:"):
			# TEMPORARY U6b: one lossless frame mid-flight.
			root.get_texture().get_image().save_png(out_dir.path_join((snap as String).substr(9) + ".png"))
			var u6_fl := harness.find_child("FeedbackLayer", true, false)
			var u6_vis := 0
			for u6_n in u6_fl.get_children():
				if (u6_n as Control).visible:
					u6_vis += 1
					print("U6B number %s at %s alpha %.2f" % [(u6_n as Label).text, str((u6_n as Control).global_position), (u6_n as Control).modulate.a])
			print("U6B visible numbers %d of pool %d" % [u6_vis, u6_fl.get_child_count()])
		elif snap is String and (snap as String).begins_with("wait:"):
			for _w in range(int((snap as String).substr(5))):
				await process_frame
		elif snap is String and (snap as String).begins_with("camlog:"):
			# TEMPORARY U4b: one line per frame, camera and drawn token as board cells (x.xx is the part inside the cell).
			var cam_screen := harness.find_child("Board", true, false).owner
			var cam_board := harness.find_child("Board", true, false) as TileMapLayer
			var cam := harness.find_child("BoardCamera", true, false) as Camera2D
			var cam_party := harness.find_child("PartyTokenLayer", true, false)
			for _w in range(int((snap as String).substr(7))):
				var cam_cell := Vector2(cam_board.local_to_map(cam_board.to_local(cam.position)))
				var tok := cam_board.local_to_map(cam_party.call("display_position") as Vector2)
				print("CAM f=%d camera_cell=%s token_cell=%s hold=%s" % [Engine.get_frames_drawn(), cam_cell, tok, str(cam_screen.get("_cam_hold"))])
				await process_frame
		elif snap is String and (snap as String).begins_with("u5_banner:"):
			# TEMPORARY V2-STAGE-010 U5: show banner line N on the real label, to check the fit.
			var banner_screen := harness.find_child("Board", true, false).owner
			var banner_lbl := banner_screen.get("_travel_snippet_lbl") as Label
			banner_lbl.text = str(StageWhyText._data["ambush"]["banner"][int((snap as String).substr(10))])
			banner_lbl.visible = true
			banner_lbl.modulate = Color.WHITE
			print("BANNER line=%s label_width=%.0f label_height=%.0f wrap=%d" % [banner_lbl.text, banner_lbl.size.x, banner_lbl.size.y, banner_lbl.autowrap_mode])
		elif snap is String and (snap as String) == "u6b_sig":
			# TEMPORARY V2-STAGE-010 U6b: print the engine frame of both effect signals.
			var u6_screen := harness.find_child("Board", true, false).owner
			u6_screen.connect("hazard_effect_planned", func() -> void: print("U6B f=%d SIGNAL hazard_effect_planned" % Engine.get_frames_drawn()))
			u6_screen.connect("hazard_effect_fired", func() -> void: print("U6B f=%d SIGNAL hazard_effect_fired" % Engine.get_frames_drawn()))
			print("U6B token_play_at_start=%s" % str(u6_screen.get("_token_play")))
		elif snap is String and (snap as String) == "u5_mark_only":
			shell.call("_on_stop_beat", &"mark")
		elif snap is String and (snap as String).begins_with("u5_why_open"):
			# TEMPORARY V2-STAGE-010 U5: play the stop beat, then open the why card on the mark holder as a tap would.
			shell.call("_on_stop_beat", &"mark")
			await process_frame
			shell.call("_toggle_why", shell.get("_stop_holder"))
		elif snap is String and (snap as String).begins_with("ambushlog:"):
			# TEMPORARY V2-STAGE-010 U5: one line per frame while the ambush hand-off runs, plus every signal the screen sends.
			var am_screen := harness.find_child("Board", true, false).owner
			var am_board := harness.find_child("Board", true, false) as TileMapLayer
			var am_cam := harness.find_child("BoardCamera", true, false) as Camera2D
			var am_party := harness.find_child("PartyTokenLayer", true, false)
			var am_banner := am_screen.get_node("%TravelSnippetLabel") as Label
			var am_flash := am_screen.get("_transition_flash") as ColorRect
			var am_adv := am_screen.get_node("%AdvanceButton") as Button
			var am_ret := am_screen.get_node("%ReturnButton") as Button
			am_screen.connect("action_requested", func(a: Dictionary) -> void: print("AMB f=%d SIGNAL action_requested %s" % [Engine.get_frames_drawn(), str(a.get("type", ""))]))
			am_screen.connect("modal_requested", func(id: StringName, _p: Dictionary) -> void: print("AMB f=%d SIGNAL modal_requested %s" % [Engine.get_frames_drawn(), id]))
			for _w in range(int((snap as String).substr(10))):
				print("AMB f=%d camera_cell=%s token_cell=%s banner=%s a=%.2f flash_a=%.2f advance_disabled=%s return_disabled=%s" % [Engine.get_frames_drawn(),
					Vector2(am_board.local_to_map(am_board.to_local(am_cam.position))), am_board.local_to_map(am_party.call("display_position") as Vector2),
					am_banner.visible, am_banner.modulate.a, am_flash.modulate.a, am_adv.disabled, am_ret.disabled])
				await process_frame
		elif snap is String and (snap as String).begins_with("hzlog:"):
			# TEMPORARY U4c: one line per frame, token position in board cells, hazard cell tile and slot 0 alphas.
			var hz_board := harness.find_child("Board", true, false) as TileMapLayer
			var hz_party := harness.find_child("PartyTokenLayer", true, false)
			var hz_slot := harness.find_child("Slot0", true, false) as Node2D
			var hz_cell := Vector2i(3, 1)
			for _w in range(int((snap as String).substr(6))):
				var tp := hz_party.call("display_position") as Vector2
				var tc := hz_board.local_to_map(tp)
				var cc := hz_board.map_to_local(Vector2i(3, 1))
				print("HZ f=%d token_dy_from_hazard_cell=%.1f cell=%s board_src=%d coord=%s slot=%s old=%.2f tight=%.2f unst=%.2f burnA=%.2f burnB=%.2f" % [Engine.get_frames_drawn(),
					tp.y - cc.y, tc, hz_board.get_cell_source_id(hz_cell), hz_board.get_cell_atlas_coords(hz_cell), hz_slot.visible,
					(hz_slot.get_node("Old") as Sprite2D).modulate.a if (hz_slot.get_node("Old") as Sprite2D).visible else 0.0,
					(hz_slot.get_node("Tight") as Sprite2D).modulate.a if (hz_slot.get_node("Tight") as Sprite2D).visible else 0.0,
					(hz_slot.get_node("CueUnstable") as Sprite2D).modulate.a if (hz_slot.get_node("CueUnstable") as Sprite2D).visible else 0.0,
					(hz_slot.get_node("CueBurnGouache") as Sprite2D).modulate.a if (hz_slot.get_node("CueBurnGouache") as Sprite2D).visible else 0.0,
					(hz_slot.get_node("CueBurnPlain") as Sprite2D).modulate.a if (hz_slot.get_node("CueBurnPlain") as Sprite2D).visible else 0.0])
				await process_frame
		elif snap is String:
			_run_step(harness, snap)
		else:
			shell.call("set_snapshot", snap)
		await process_frame
	for _i in range(SETTLE_FRAMES):
		await process_frame

	var file_name := fixture_name if profile.is_empty() else "%s_%s" % [fixture_name, profile]
	var path := out_dir.path_join(file_name + ".png")
	var err := root.get_texture().get_image().save_png(path)
	print("SHOT %s -> %s (err=%d)" % [fixture_name, ProjectSettings.globalize_path(path), err])
	# Video proof: run godot with --write-movie <file.avi> --fixed-fps 30 and ECHOES_CLIP_EXTRA=<frames>; the extra frames
	# keep the scene alive after the shot so a recording shows the motion.
	var clip_extra := int(OS.get_environment("ECHOES_CLIP_EXTRA")) if OS.get_environment("ECHOES_CLIP_EXTRA").is_valid_int() else 0
	for _c in range(clip_extra):
		await process_frame
	harness.queue_free()
	StopMarkMotion.reduced = false
	await process_frame


## The real AppRoot over a real path board, driven through its own buttons. A step that cannot run pushes an error, so a wrong still is never silent.
func _render_debug_menu(fixture_name: String, steps: Array, out_dir: String) -> void:
	var env: Dictionary = PickupDebugTests._live(fixture_name, 4, 2)
	if not bool(env["ok"]):
		push_error("%s: no real path board (%s)" % [fixture_name, str(env.get("error", ""))])
		return
	var rt: FlowRuntime = env["rt"]
	var app := AppRootScene.instantiate()
	root.add_child(app)
	await process_frame
	app.set("runtime", rt)
	app.set("logger", rt.logger)  # AppRoot reads the answers of a dispatch from its own logger: it must be the swapped runtime's
	app.set("_last_log_index", rt.logger.get_logs().size())  # the read position belongs to that logger too
	app.call("_render_snapshot", rt.flow_ctx.last_snapshot)
	for _i in range(10):
		await process_frame
	var menu: Control = app.get("debug_scene_menu")
	for step in steps:
		var parts := str(step).split(":")
		if parts[1] == "open":
			(app.get("debug_toggle") as Button).pressed.emit()
		elif parts[1] == "sanctum":
			rt.dispatch({ "type": "flow.go_state", "to": FlowStateIds.SANCTUM })
			app.call("_render_snapshot", rt.flow_ctx.last_snapshot)
			if str(rt.flow_ctx.last_snapshot.get("type", "")) != FlowStateIds.SANCTUM:
				push_error("%s: the runtime is not in the Sanctum" % fixture_name)
		elif parts[1] == "tab":
			(menu.get_node("%Tab" + parts[2].capitalize()) as Button).pressed.emit()
		elif parts[1] == "scenario":
			(menu.get_node("Body/ScenarioRows/Scenario" + parts[2]) as Button).pressed.emit()
		elif parts[1] == "toggle":
			(menu.get_node("Body/OptionGrid/Cell%s/Toggle" % parts[2]) as Button).pressed.emit()
		elif parts[1] == "press":
			(menu.get_node("%" + parts[2]) as Button).pressed.emit()
			print("MENU %s after %s: %s" % [fixture_name, parts[2], (menu.get_node("%StatusLabel") as Label).text])
		await process_frame
	for _i in range(SETTLE_FRAMES):
		await process_frame
	var shot_size := Vector2i(root.size)
	var path := out_dir.path_join("%s_%dx%d.png" % [fixture_name, shot_size.x, shot_size.y])
	var err := root.get_texture().get_image().save_png(path)
	print("SHOT %s -> %s (err=%d)" % [fixture_name, ProjectSettings.globalize_path(path), err])
	app.queue_free()
	await process_frame
	PickupFlowTests._done(env)


# ── Fixtures ────────────────────────────────────────────────────────────────

## V2-WEAVE-003 D-41d: the Keeper intro screen with its First Thread bead. The screen is not hosted by a shell in this harness,
## so the fixture instances the real KeeperIntroScreen scene directly and gives it the hand-built snapshot.
func _render_keeper_intro(fixture_name: String, snapshots: Array, out_dir: String, profile: String, layout: Dictionary) -> void:
	var screen := (load("res://ui/screens/onboarding/KeeperIntroScreen.tscn") as PackedScene).instantiate() as Control
	root.add_child(screen)
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	await process_frame
	screen.call("set_layout", layout)
	screen.call("set_snapshot", snapshots[0])
	# The narrator text types out in real time (0.02 s a letter), so wait for the clock, not for frames.
	await create_timer(4.0).timeout
	# In this harness the narrator body label collapses to 1 px wide (same on HEAD, so not caused by the bead). Give it the width so the shot is readable.
	(screen.get_node("%BodyLabel") as Label).custom_minimum_size.x = 800
	await process_frame
	await process_frame
	var file_name := fixture_name if profile.is_empty() else "%s_%s" % [fixture_name, profile]
	var path := out_dir.path_join(file_name + ".png")
	var err := root.get_texture().get_image().save_png(path)
	print("SHOT %s -> %s (err=%d)" % [fixture_name, ProjectSettings.globalize_path(path), err])
	screen.queue_free()
	await process_frame


## TEMPORARY V2-STAGE-010 U5: the seven stop glyphs at the card size and at the why-card size of this layout, on a dark
## and a parchment plate. Also writes a greyscale copy for the lightness check.
func _render_u5_glyphs(out_dir: String, profile: String, layout: Dictionary) -> void:
	var cfg: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var pres: Dictionary = (((cfg as Dictionary)["data"] as Dictionary)["stages"] as Dictionary)["presentation"]
	var logical: Vector2 = layout.get("logical_size", Vector2(1280, 720))
	var back := ColorRect.new()
	back.color = Color(0.239, 0.353, 0.278)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(back)
	var y := 24.0
	for token in ["glyph_card", "glyph_why"]:
		var px := StopGlyphs.size_px(pres, token, logical.y)
		for plate in [Color("#2B2A33"), Color("#F3E7D3")]:
			var row := HBoxContainer.new()
			row.position = Vector2(24, y)
			row.add_theme_constant_override("separation", 12)
			back.add_child(row)
			var label := Label.new()
			label.text = "%s %d px at %d high" % [token, int(px), int(logical.y)]
			label.custom_minimum_size = Vector2(260, 0)
			row.add_child(label)
			for kind in StopGlyphs.KINDS:
				var holder := ColorRect.new()
				holder.color = plate
				holder.custom_minimum_size = Vector2(px + 16, px + 16)
				row.add_child(holder)
				var tr := TextureRect.new()
				tr.texture = StopGlyphs.texture(kind)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				tr.position = Vector2(8, 8)
				tr.size = Vector2(px, px)
				holder.add_child(tr)
			y += px + 28.0
	for _i in range(SETTLE_FRAMES):
		await process_frame
	var file_name := "u5_glyphs" if profile.is_empty() else "u5_glyphs_%s" % profile
	var img := root.get_texture().get_image()
	img.save_png(out_dir.path_join(file_name + ".png"))
	img.convert(Image.FORMAT_L8)
	img.save_png(out_dir.path_join(file_name + "_grey.png"))
	print("SHOT %s -> %s" % [file_name, ProjectSettings.globalize_path(out_dir)])
	back.queue_free()
	await process_frame


## V2-WEAVE-003 S12: the approved Thread words on the Realm Select result block.
func _render_copy_part(fixture_name: String, out_dir: String, profile: String, layout: Dictionary) -> void:
	var back := ColorRect.new()
	back.color = Color(0.239, 0.353, 0.278)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(back)
	var logical: Vector2 = layout.get("logical_size", Vector2(1280, 720))
	if fixture_name == "copy_result_block":
		var block := (load("res://ui/components/ThreadResultBlock.tscn") as PackedScene).instantiate() as Control
		back.add_child(block)
		block.position = Vector2(40, 40)
		block.custom_minimum_size.x = minf(900.0, logical.x - 80.0)
		block.call("set_logical_height", int(logical.y))
		var held: Array = []
		for i in 4:
			held.append({ "id": "t.%d" % i, "virtue": ["courage", "truth", "wisdom", "empathy"][i], "quality_tier": "clean", "arrived_seq": i })
		var loose: Array = [{ "id": "t.4", "virtue": "humility", "quality_tier": "compromised", "arrived_seq": 4, "step": "loose" }]
		block.call("set_snapshot", { "last_threads_result": { "earned_count": 5, "entered_held": held, "entered_loose": loose, "decision": "weave_one" },
			"thread_count": 5, "thread_held_count": 4, "thread_cap": 4, "thread_loose_count": 1 })
	for _i in range(SETTLE_FRAMES):
		await process_frame
	var file_name := fixture_name if profile.is_empty() else "%s_%s" % [fixture_name, profile]
	var path := out_dir.path_join(file_name + ".png")
	var err := root.get_texture().get_image().save_png(path)
	print("SHOT %s -> %s (err=%d)" % [fixture_name, ProjectSettings.globalize_path(path), err])
	back.queue_free()
	await process_frame


func _keeper_thread_snapshot(virtue: String, step: String) -> Dictionary:
	return { "type": "flow.keeper_thread_return", "meta": { "t": 1 }, "actions": {
			"cta.continue": { "type": "flow.keeper.continue", "slot": "cta.continue", "label": "Continue" } },
		"data": { "step": step, "title": "[WORKING] First Thread", "lines": ["[WORKING] A First Thread returns carrying %s, ember-warm and unfinished." % virtue.capitalize()],
			"selected_virtue": virtue, "first_thread_id": "thread_first", "sanctum_layout": {}, "sanctum_occupants": [], "ase_flame": {} } }


func _fixtures() -> Dictionary:
	var recover := { "type": "recover", "hold_progress": 1, "hold_required": 3 }
	var endure := { "type": "endure", "round": 4, "rounds_required": 8, "waves_remaining": 2 }
	var escort := { "type": "guide_spirit", "guide_mode": "escort", "spirit_name": "Nana", "destination_reached": false }
	var fx := InventoryUIFixtures
	var keeper := {}
	for v in ["courage", "wisdom", "leadership", "acceptance", "humility", "forgiveness", "truth", "generosity", "compassion", "empathy"]:
		keeper["keeper_thread_" + v] = [_keeper_thread_snapshot(v, "thread_returns")]
	keeper["keeper_thread_weaving_courage"] = [_keeper_thread_snapshot("courage", "first_weaving")]
	var table := {
		"invs_sanctum": [fx.sanctum_snap(fx.standard()), "inv:toggle_sanct", "inv:select:sanctum:0"],
		"invs_sanctum_empty_details": [fx.sanctum_snap(fx.standard()), "inv:toggle_sanct"],
		"invs_both_panels": [fx.sanctum_snap(fx.standard()), "inv:toggle_sanct", "inv:toggle_pack", "inv:select:pack:0"],
		"invs_stack_selected": [fx.sanctum_snap(fx.standard()), "inv:toggle_sanct", "inv:select:sanctum:3"],
		"invs_party_pack": [fx.party_snap(fx.standard()), "inv:toggle_pack", "inv:select:pack:0"],
		"invs_party_closed": [fx.party_snap(fx.standard())],
		"invr_path": [fx.path_snap(fx.inventory(20, 4, [], [fx.piece(0, "gear", "g2", 3, "Test gear G"), fx.piece(1, "relic", "g3", 0, "Test relic H"), fx.piece(2, "gear", "g1", 4, "Test gear I"), fx.stack(3, "consumable", 4, 20, "Test potion C")], fx.path_data(false))), "inv:toggle_pack", "inv:select:pack:1"],
		"invr_path_used": [fx.path_snap(fx.inventory(20, 4, [], [fx.piece(0, "gear", "g2", 3, "Test gear G")], fx.path_data(true))), "inv:toggle_pack", "inv:select:pack:0"],
		"invr_leave_confirm": [_combat(6, { "type": "recover" }), _return_home_modal({ "ase": 4, "ekwan": 0, "overcome": 1, "total": 3, "nothing_new": false,
			"items_at_risk": [fx.report_row("gear", "g2", 1, "held", "", 1, "Test gear A"), fx.report_row("relic", "g3", 4, "held", "", 1, "Test relic B"),
				fx.report_row("consumable", "", -1, "gathered", "", 5, "Test potion C")] })],
		"invr_leave_result": [_combat(6, { "type": "recover" }), _items_card(_return_card("some", 7, 2), fx.items_block()), "skip_motion"],
		"invr_leave_result_midmotion": [_combat(6, { "type": "recover" }), _items_card(_return_card("some", 7, 2), fx.items_block())],
		"invr_defeat_items": [_combat(7, { "type": "recover" }), _defeat_items(), "skip_motion"],
		"invr_stage_clear_items": [_combat(6, { "type": "recover" }), _items_card(_payout_stage_end(true), fx.items_block()), "skip_motion"],
		"invs_refusal": [fx.sanctum_snap(fx.full_both()), "inv:toggle_sanct", "inv:toggle_pack", "inv:select:pack:1",
			fx.sanctum_snap(_refused(fx.full_both(), "move", "container_full"))],
		"invs_refusal_slot": [fx.sanctum_snap(fx.standard()), "inv:toggle_sanct", "inv:select:sanctum:0",
			fx.sanctum_snap(_refused(fx.standard(), "move", "slot_taken"))],
		"invr_path_refused": [fx.path_snap(fx.inventory(20, 4, [], [fx.piece(0, "gear", "g2", 3, "Test gear G"), fx.piece(1, "relic", "g3", 0, "Test relic H")], fx.path_data(false))),
			"inv:toggle_pack", "inv:select:pack:0",
			fx.path_snap(_refused(fx.inventory(20, 4, [], [fx.piece(0, "gear", "g2", 3, "Test gear G"), fx.piece(1, "relic", "g3", 0, "Test relic H")], fx.path_data(false)), "discard", "bad_state"))],
		"invs_party_lv0": [fx.party_snap(fx.inventory(20, 4, [], [])), "inv:toggle_pack"],
		"invs_party_lv2": [fx.party_snap(fx.inventory(20, 4, [], [fx.piece(0, "gear", "g1", 0, "A"), fx.piece(1, "gear", "g1", 1, "B"), fx.piece(2, "relic", "g2", 2, "C")])), "inv:toggle_pack"],
		"invs_party_lv3": [fx.party_snap(fx.full_both()), "inv:toggle_pack"],
		"invr_path_lv0": [fx.path_snap(fx.inventory(20, 4, [], [], fx.path_data(false))), "inv:toggle_pack"],
		"invr_path_lv2": [fx.path_snap(fx.inventory(20, 4, [], [fx.piece(0, "gear", "g1", 0, "A"), fx.piece(1, "gear", "g1", 1, "B"), fx.piece(2, "relic", "g2", 2, "C")], fx.path_data(false))), "inv:toggle_pack"],
		"invr_path_lv3": [fx.path_snap(fx.inventory(20, 4, [], [fx.piece(0, "gear", "g1", 0, "A"), fx.piece(1, "gear", "g1", 1, "B"), fx.piece(2, "relic", "g2", 2, "C"), fx.piece(3, "gear", "g1", 3, "D")], fx.path_data(false))), "inv:toggle_pack"],
		"invr_discard_stack": [_combat(6, { "type": "recover" }), { "_modal": { "id": &"inventory.discard", "payload": {
			"row": fx.stack(2, "consumable", 12, 20, "Test potion C"), "box": "pack", "slot": 2, "stack": true, "count_max": 12, "path": true } } }],
		"invs_both_full": [fx.sanctum_snap(fx.full_both()), "inv:toggle_sanct", "inv:toggle_pack", "inv:select:pack:1"],
		"combat_pace_full":    [_combat(3, _with(recover, "pace_state", "full"))],
		"combat_pace_partial": [_combat(6, _with(recover, "pace_state", "partial"))],
		"combat_pace_none":    [_combat(9, _with(recover, "pace_state", "none"))],
		"combat_no_pace":      [_combat(4, endure)],
		"combat_escort_pace_partial": [_combat(7, _with(escort, "pace_state", "partial"))],
		"combat_initiative_full": [_combat_initiative(_with(escort, "pace_state", "partial"))],
		"resolve_escort_win":  [_combat(9, escort),
			_resolve(true, "spirit_escorted", 9, "S", { "pace_state": "full", "pace_changed_rank": false })],
		"resolve_pace_win":    [_combat(6, recover),
			_resolve(true, "relic_secured", 6, "B", { "pace_state": "partial", "pace_changed_rank": false })],
		"resolve_pace_win_rank_changed": [_combat(4, recover),
			_resolve(true, "relic_secured", 4, "A", { "pace_state": "full", "pace_changed_rank": true })],
		"resolve_pace_win_zero": [_combat(10, recover),
			_resolve(true, "relic_secured", 10, "C", { "pace_state": "none", "pace_changed_rank": false })],
		"resolve_no_pace_win": [_combat(8, endure), _resolve(true, "endured", 8, "B", {})],
		"resolve_pace_defeat": [_combat(7, recover), _resolve(false, "all_echoes_dead", 7, "F", {})],
		"resolve_ledger_closed": [_combat(6, recover), _payout_stage_end(true), "skip_motion"],
		"resolve_ledger_open_fight": [_combat(6, recover), _payout_repeat_defeat()],
		"resolve_stage_end": [_combat(6, recover), _payout_stage_end(false), "skip_motion"],
		"resolve_stage_end_first_view": [_combat(6, recover), _payout_stage_end(false), "freeze_motion"],
		"resolve_stage_earlier_death": [_combat(6, recover), _payout_stage_earlier_death(), "skip_motion"],
		"resolve_stage_home_lost": [_combat(6, recover), _payout_stage_end(true), "skip_motion"],
		"resolve_stage_home_all": [_combat(6, recover), _payout_stage_all_home(), "skip_motion"],
		"resolve_midstage_win_no_rows": [_combat(6, recover), _payout_midstage_win(), "skip_motion"],
		"resolve_midstage_event": [_combat(6, recover), _payout_midstage_event(), "skip_motion"],
		# U10-3: the REAL held Resolve snapshot that `pickup.continue` returns after a real won fight (PickupRealBoard, scene[:variant]), with its real `data.pickup_result`.
		# The step prints the real bucket counts. Neighbours to compare: invr_stage_clear_items, invr_defeat_items, resolve_midstage_win_no_rows.
		# Render each at 1920x1080 and at 960x540 (--resolution 960x540, another out_dir). Run with ECHOES_TEST_SAVE_DIR=<fresh dir>.
		"resolve_pickup_taken_midpath": [_combat(6, recover), "real_resolve:empty", "skip_motion", "wait:4", "scroll_top"],
		"resolve_pickup_left_mixed": [_combat(6, recover), "real_resolve:gathered", "skip_motion", "wait:4", "scroll_top"],
		"resolve_pickup_left_only": [_combat(6, recover), "real_resolve:many", "skip_motion", "wait:4", "scroll_top"],
		"resolve_pickup_frozen": [_combat(6, recover), "real_resolve:frozen", "skip_motion", "wait:4", "scroll_top"],
		"resolve_pickup_swapped": [_combat(6, recover), "real_resolve:gathered:swapped_gathered", "skip_motion", "wait:4", "scroll_top"],
		"resolve_pickup_stage_clear": [_combat(6, recover), "real_resolve:stage_clear", "skip_motion", "wait:4", "scroll_top"],
		"resolve_pickup_many": [_combat(6, recover), "real_resolve:eight", "skip_motion", "wait:4", "scroll_top"],
		"resolve_pickup_reduced": ["reduced:1", _combat(6, recover), "real_resolve:gathered", "wait:4", "scroll_top"],
		"resolve_defeat_consolation": [_combat(7, recover), _payout_defeat()],
		"resolve_retreat_zero": [_combat(7, recover), _payout_retreat_zero()],
		"carry_return_home": [_combat(6, recover), _return_home_modal({ "ase": 4, "ekwan": 2, "overcome": 1, "total": 3, "nothing_new": false })],
		"carry_return_home_ase_only": [_combat(6, recover), _return_home_modal({ "ase": 4, "ekwan": 0, "overcome": 1, "total": 3, "nothing_new": false })],
		"carry_return_home_nothing_new": [_combat(6, recover), _return_home_modal({ "ase": 0, "ekwan": 0, "overcome": 1, "total": 3, "nothing_new": true })],
		"carry_return_home_failed": [_combat(6, recover), _return_home_modal({}, true)],
		"return_card_none": [_combat(6, recover), _return_card("none", 0, 0)],
		"return_card_some": [_combat(6, recover), _return_card("some", 7, 2)],
		"return_card_all": [_combat(6, recover), _return_card("all", 14, 4)],
		"return_card_ekwan_only": [_combat(6, recover), _return_card_ekwan_only(), "skip_motion"],
		"return_card_nothing_new": [_combat(6, recover), _return_card("nothing_new", 0, 0)],
		"retreat_card_no_reenter": [_combat(6, recover), _retreat_card(false)],
		"retreat_card_reenter": [_combat(6, recover), _retreat_card(true)],
		"retreat_button": [_prebattle({})],
		"retreat_disabled_price": [_prebattle({ "retreat_affordable": false })],
		"retreat_denied": [_prebattle({ "retreat_affordable": false,
			"retreat_denied": { "reason": "insufficient_ase", "ase_cost": 10, "ase_balance": 4 } })],
		"resolve_tooltip_replay": [_combat(6, recover), _payout_stage_end(false), "skip_motion", "focus_cause:1"],
		"resolve_defeat_tooltip": [_combat(7, recover), _payout_defeat(), "focus_cause:0"],
		"return_card_empty_leave": [_combat(6, recover), _return_card_empty_leave()],
		"resolve_tooltip_open": [_combat(6, recover), _payout_stage_end(false), "skip_motion", "focus_cause:2"],
		"standoff_first": [_combat(6, recover), _standoff_card(1, false, "unknown", [], [])],
		"standoff_second": [_combat(6, recover), _standoff_card(2, true, "blocked", [], [])],
		"standoff_froze_two": [_combat(6, recover), _standoff_card(2, true, "froze", ["Ama", "Kofi"], [])],
		"standoff_calm": [_combat(6, recover), _standoff_card(3, true, "froze", ["Ama", "Kofi"], ["Ama", "Kofi"])],
		"standoff_fight_gone": [_combat(6, recover), _standoff_card(3, true, "froze", ["Ama", "Kofi"], ["Ama", "Kofi"], false)],
		# U11a S4: the F1 debug scene menu on the real AppRoot (see EXCEPTION 2 above). Render each at 1280x720 and 960x540.
		"debugmenu_idle": ["dbg:open"],
		"debugmenu_checked_ok": ["dbg:open", "dbg:toggle:3", "dbg:press:SceneCheckButton"],
		"debugmenu_confirm": ["dbg:open", "dbg:press:SceneCheckButton", "dbg:press:ApplyButton"],
		"debugmenu_worst": ["dbg:open", "dbg:toggle:1", "dbg:toggle:2", "dbg:toggle:3", "dbg:press:SceneCheckButton", "dbg:press:ApplyButton"],
		"debugmenu_failed": ["dbg:sanctum", "dbg:open", "dbg:tab:path", "dbg:press:SceneCheckButton"],
		"debugmenu_arm": ["dbg:open", "dbg:scenario:2", "dbg:press:SceneCheckButton"],
		"debugmenu_tab_sanctum": ["dbg:open", "dbg:tab:sanctum"],
		"debugmenu_tab_combat": ["dbg:open", "dbg:tab:combat"],
		"debugmenu_hazard": ["dbg:open", "dbg:scenario:4"],  # TEMPORARY V2-STAGE-010 (D-94)
		"pickup_host": [_pickup_host()],
		"pickup_pack_empty": ["real_pickup:empty"],
		"pickup_pack_near": ["real_pickup:near"],
		"pickup_pack_full": ["real_pickup:full"],
		"pickup_idle_plus": ["real_pickup:empty:idle:plus"],
		"pickup_idle_none": ["real_pickup:full:idle:none"],
		"pickup_idle_frozen": ["real_pickup:near:idle:frozen"],
		"pickup_intro_many": ["real_pickup:many:intro"],
		"pickup_intro_many_b": ["real_pickup:many:intro:seed=1"],
		"pickup_intro_pointer": ["real_pickup:many:intro:seed=0"],
		"pickup_intro_pointer_b": ["real_pickup:many:intro:seed=1"],
		# Fixed-time stills of the mote (seed 0, 5 Echoes, chooser index 2: path 3.79 s, P0 0.5 s; intro time = path time + 0.5).
		# 2.5 = path 2.0, mid-glide on the return leg; 1.7 = path 1.2, the first half turn; 4.49 = 0.2 s into the landing; 4.89 = end of the hold.
		"pickup_intro_pointer_t1": ["real_pickup:many:intro:seed=0", "pointer_at:2.5"],
		"pickup_intro_pointer_turn": ["real_pickup:many:intro:seed=0", "pointer_at:1.7"],
		"pickup_intro_pointer_land": ["real_pickup:many:intro:seed=0", "pointer_at:4.49"],
		"pickup_intro_pointer_hold": ["real_pickup:many:intro:seed=0", "pointer_at:4.89"],
		# R6b stills (seed 0): end of the first leg (the out leg), and the plan total, where the chooser stands on chooser_end_cell. Both read the plan.
		# R6c stills: the first taken find at its reveal, mid-flight, and the intro end (strip filled, tone changed). `empty` has two taken finds.
		"pickup_intro_empty_clip": ["real_pickup:empty:intro:seed=0"],
		"pickup_intro_reduced": ["reduced:1", "real_pickup:empty:intro:seed=0"],
		"pickup_intro_bark": ["real_pickup:empty:intro:seed=0", "pointer_at_bark"],
		"pickup_intro_reduced_hold": ["reduced:1", "real_pickup:empty:intro:seed=0", "pointer_at_find:0:hold"],
		"pickup_intro_reduced_flight": ["reduced:1", "real_pickup:empty:intro:seed=0", "pointer_at_find:0:flight"],
		"pickup_intro_reduced_end": ["reduced:1", "real_pickup:empty:intro:seed=0", "pointer_at_total"],
		"pickup_intro_reveal": ["real_pickup:empty:intro:seed=0", "pointer_at_find:0:reveal"],
		"pickup_intro_carry": ["real_pickup:empty:intro:seed=0", "pointer_at_find:0:lift"],
		"pickup_intro_hold": ["real_pickup:empty:intro:seed=0", "pointer_at_find:0:hold"],
		"pickup_intro_flight": ["real_pickup:empty:intro:seed=0", "pointer_at_find:0:flight"],
		"pickup_intro_end": ["real_pickup:empty:intro:seed=0", "pointer_at_total"],
		"pickup_intro_reveal_many": ["real_pickup:many:intro:seed=0", "pointer_at_find:0:reveal"],
		"pickup_intro_flight_many": ["real_pickup:many:intro:seed=0", "pointer_at_find:0:flight"],
		"pickup_intro_end_many": ["real_pickup:many:intro:seed=0", "pointer_at_total"],
		"pickup_intro_walk_out": ["real_pickup:many:intro:seed=0", "pointer_at_leg_end"],
		"pickup_intro_walk_end": ["real_pickup:many:intro:seed=0", "pointer_at_total"],
		"pickup_intro_empty": ["real_pickup:empty:intro"],
		"pickup_intro_near": ["real_pickup:near:intro"],
		"pickup_intro_full": ["real_pickup:full:intro"],
		"pickup_intro_axis_a": ["real_pickup:empty:intro:seed=0"],
		"pickup_intro_axis_b": ["real_pickup:empty:intro:seed=1"],
		"pickup_idle_many": ["real_pickup:many:idle:none"],
		"pickup_idle_many_b": ["real_pickup:many:idle:none:seed=1"],
		"pickup_idle_axis_a": ["real_pickup:empty:idle:plus:seed=0"],
		"pickup_idle_axis_b": ["real_pickup:empty:idle:plus:seed=1"],
		"pickup_idle_zoomed_out": ["real_pickup:empty:idle:plus", "cam_zoom:0.3", "cam_frame"],
		"pickup_select_find": ["real_pickup:many:idle:none", "select_find:0"],
		"pickup_select_find_last": ["real_pickup:many:idle:none", "select_find:2"],
		"pickup_select_pack": ["real_pickup:many:idle:none", "select_pack:0"],
		"pickup_select_pack_last": ["real_pickup:many:idle:none", "select_pack:last"],
		"pickup_select_pack_2": ["real_pickup:many:idle:none", "select_pack:1"],
		"pickup_select_pack_3": ["real_pickup:many:idle:none", "select_pack:2"],
		"pickup_select_find_row": ["real_pickup:many:idle:none", "select_find:row"],
		"pickup_select_pack_gathered": ["real_pickup:empty:idle:plus", "select_pack:0"],
		"pickup_focus_find": ["real_pickup:many:idle:none", "focus_at:find:0"],
		"pickup_focus_pack": ["real_pickup:many:idle:none", "focus_at:pack:0"],
		"pickup_focus_token": ["real_pickup:many:idle:none", "focus_at:token:swap"],
		"pickup_swap_card_enabled": ["real_pickup:many:idle:none", "select_find:0"],
		"pickup_swap_card_pack": ["real_pickup:many:idle:none", "select_pack:0"],
		"pickup_swap_card_blocked_room": ["real_pickup:near:idle:none", "select_pack:0", "focus_at:swap"],
		"pickup_swap_card_blocked_same": ["real_pickup:twins:idle:none", "select_find:0", "focus_at:swap"],
		"pickup_swap_card_frozen": ["real_pickup:near:idle:frozen", "select_pack:0"],
		"pickup_swap_card_used": ["real_pickup:many:idle:swapped", "select_pack:0", "focus_at:swap"],
		"pickup_swap_pick_find": ["real_pickup:many:idle:swap_pick"],
		"pickup_swap_pick_pack": ["real_pickup:many:idle:swap_pick_pack"],
		"pickup_swap_pick_twin_line": ["real_pickup:many:idle:swap_pick_twin", "swap_tap:twin"],
		"pickup_swap_pick_focus": ["real_pickup:many:idle:swap_pick", "swap_tab:2"],
		# The same stills for the small size: render them with `--resolution 960x540` (the layout profile follows the window size).
		"pickup_swap_pick_find_960": ["real_pickup:many:idle:swap_pick"],
		"pickup_swap_pick_twin_line_960": ["real_pickup:many:idle:swap_pick_twin", "swap_tap:twin"],
		"pickup_swap_pick_focus_960": ["real_pickup:many:idle:swap_pick", "swap_tab:2"],
		# The swap preview (U8 step 6): two ghosts, the rest dim, the confirm bar right of the pack strip. `_960`: render with `--resolution 960x540`.
		"pickup_swap_preview_find": ["real_pickup:many:idle:swap_preview_find"],
		"pickup_swap_preview_pack": ["real_pickup:many:idle:swap_preview_pack"],
		"pickup_swap_preview_gathered": ["real_pickup:gathered:idle:swap_preview_gathered"],
		"pickup_swap_preview_find_960": ["real_pickup:many:idle:swap_preview_find"],
		# The swap confirm (U8 step 7). Two real snapshots from one fight: the preview, then the one `cta.confirm` publishes (step `next_snapshot`); `trade_at:<t>`
		# stops the trade clock at <t> seconds (`fly_mid` = the middle of the flight or the fade, `end` = everything at rest, the done line showing and held).
		# `swap_done_*` is the first snapshot after a reload with the swap spent (no trade, no line). The `_960` stills: render with `--resolution 960x540`.
		# Clip (whole trade, real time): ECHOES_CLIP_EXTRA=90 godot --path <checkout> --resolution 1280x720 --write-movie <out>.avi --fixed-fps 30 --script res://scripts/screenshot.gd -- pickup_swap_trade_clip <out_dir>
		"pickup_swap_trade_mid": ["real_pickup:many:idle:swap_preview_find", "next_snapshot", "trade_at:fly_mid"],
		"pickup_swap_trade_start_slot2": ["real_pickup:many:idle:swap_preview_mid", "next_snapshot", "trade_at:0.01"],
		"pickup_swap_trade_start_packmid": ["real_pickup:many:idle:swap_preview_pack_mid", "next_snapshot", "trade_at:0.01"],
		"pickup_swap_trade_mid_packmid": ["real_pickup:many:idle:swap_preview_pack_mid", "next_snapshot", "trade_at:fly_mid"],
		"pickup_swap_trade_mid_slot2": ["real_pickup:many:idle:swap_preview_mid", "next_snapshot", "trade_at:fly_mid"],
		"pickup_swap_done_slot2": ["real_pickup:many:idle:swap_preview_mid", "next_snapshot", "trade_at:end"],
		"pickup_swap_trade_mid_gathered": ["real_pickup:gathered:idle:swap_preview_gathered", "next_snapshot", "trade_at:fly_mid"],
		"pickup_swap_done_held": ["real_pickup:many:idle:swap_preview_find", "next_snapshot", "trade_at:end"],
		"pickup_swap_done_gathered": ["real_pickup:gathered:idle:swap_preview_gathered", "next_snapshot", "trade_at:end"],
		"pickup_swap_done_held_960": ["real_pickup:many:idle:swap_preview_find", "next_snapshot", "trade_at:end"],
		"pickup_swap_done_gathered_960": ["real_pickup:gathered:idle:swap_preview_gathered", "next_snapshot", "trade_at:end"],
		"pickup_swap_after_reload": ["real_pickup:many:idle:swap_done_find"],
		"pickup_swap_after_reload_gathered": ["real_pickup:gathered:idle:swap_done_gathered"],
		"pickup_swap_trade_reduced": ["reduced:1", "real_pickup:many:idle:swap_preview_find", "next_snapshot", "trade_at:fly_mid"],
		"pickup_swap_done_reduced": ["reduced:1", "real_pickup:many:idle:swap_preview_find", "next_snapshot", "trade_at:end"],
		"pickup_swap_pulse_peak": ["real_pickup:many:intro", "next_snapshot", "pulse_at:peak"],
		"pickup_swap_trade_clip": ["real_pickup:many:idle:swap_preview_find", "wait:20", "next_snapshot"],
		"pickup_swap_trade_clip_gathered": ["real_pickup:gathered:idle:swap_preview_gathered", "wait:20", "next_snapshot"],
		"pickup_swap_trade_clip_reduced": ["reduced:1", "real_pickup:many:idle:swap_preview_find", "wait:20", "next_snapshot"],
		# Skip and Continue (U9 step 2). `pickup_skip_intro`: intro clock stopped at 2.5 s, Skip fully shown. `pickup_continue_idle`: idle, no swap on offer, Continue shown.
		# `pickup_continue_idle_swap`: idle with the swap offered, Continue beside the Travel pack. The `_960` stills: render with `--resolution 960x540`.
		"pickup_skip_intro": ["real_pickup:many:intro:seed=0", "pointer_at:2.5"],
		"pickup_skip_intro_960": ["real_pickup:many:intro:seed=0", "pointer_at:2.5"],
		"pickup_continue_idle": ["real_pickup:empty:idle:none"],
		"pickup_continue_idle_swap": ["real_pickup:many:idle:none"],
		"pickup_continue_idle_swap_960": ["real_pickup:many:idle:none"],
		# The intro ends by itself (U9 step 3). `relay_skip` stands in for AppRoot: the board's relayed `pickup.skip` publishes the stashed real idle snapshot.
		# `pickup_intro_natural_end`: the clock is run to the plan total in one tick, the stage sends the snapshot's own overlay.skip, the idle picture shows with Continue.
		# Clip (real time, the intro plays and ends by itself): ECHOES_CLIP_EXTRA=450 godot --path <checkout> --resolution 1280x720 --write-movie <out>.avi --fixed-fps 30 --script res://scripts/screenshot.gd -- pickup_intro_natural_end_clip <out_dir>
		"pickup_intro_natural_end": ["real_pickup:many:intro:seed=0", "relay_skip", "pointer_at_total"],
		"pickup_intro_natural_end_clip": ["real_pickup:many:intro:seed=0", "relay_skip"],
		# The leave prompt (U9 step 4). `press_continue` presses the real Continue control (after its arm guard): the default Directive asks, so the prompt shows and nothing is sent.
		# `press_stay` then presses Stay: idle again with Continue. `_960`: render with `--resolution 960x540`.
		"pickup_leave_prompt": ["real_pickup:many:idle", "press_continue"],
		"pickup_leave_prompt_960": ["real_pickup:many:idle", "press_continue"],
		"pickup_leave_stay": ["real_pickup:many:idle", "press_continue", "press_stay"],
		# The close at Continue (U9 step 5). `many`: the Directive asks, so `press_continue` then `press_leave` start the close (kind `many`: pack full, three finds on the ground,
		# the chooser holds one up; the board draws no held item, see follow-ups). `close_at:mid` stops the close clock a quarter into the close, `close_at:end` runs it to the end:
		# the stage content hides, the board is bare, then the stage sends its `cta.continue`. `relay_resolve:<kind>` stands in for AppRoot: it builds the real Resolve snapshot of that kind
		# and opens it (the resolve modal over the board) when the board relays `pickup.continue`. The `_960` still: render with `--resolution 960x540`.
		# `pickup_close_reduced`: reduced motion, a cut: the bare board at once.
		# Clip (the close, then Resolve opening, real time): ECHOES_CLIP_EXTRA=90 godot --path <checkout> --resolution 1280x720 --write-movie <out>.avi --fixed-fps 30 --script res://scripts/screenshot.gd -- pickup_close_clip <out_dir>
		"pickup_close_mid": ["real_pickup:many:idle", "press_continue", "press_leave", "close_at:mid"],
		"pickup_close_960": ["real_pickup:many:idle", "press_continue", "press_leave", "close_at:mid"],
		"pickup_close_end": ["real_pickup:many:idle", "press_continue", "press_leave", "close_at:end"],
		"pickup_handover": ["real_pickup:many:idle", "relay_resolve:many", "press_continue", "press_leave", "close_at:end"],
		"pickup_close_reduced": ["reduced:1", "real_pickup:many:idle", "press_continue", "press_leave"],
		"pickup_close_clip": ["real_pickup:many:idle", "relay_resolve:many", "wait:20", "press_continue", "press_leave"],
		"pickup_hit_overlay": ["real_pickup:many:idle:none", "hit_overlay"],
		"pickup_hit_overlay_floor": ["real_pickup:many:idle:none", "cam_zoom_by:0.05", "hit_overlay"],
		"pickup_select_clip": ["real_pickup:many:idle:none", "wait:20", "select_find:0", "wait:40", "select_find:1", "wait:40", "select_pack:0", "wait:40",
			"focus_at:find:2", "wait:40", "select_none"],
		"warning_level_1": [_combat_stall(1, "")],
		"warning_level_2": [_combat_stall(2, "Ama")],
		"prebattle_stalled": [_prebattle({ "stalled_before": true })],
		"fight_won_packs": [_combat(6, recover), _payout_fight_won_packs(), "skip_motion"],
		"found_money_card": [_combat(6, recover), _found_money_card()],
		"defeat_packs_lost": [_combat(7, recover), _payout_defeat_packs_lost()],
		"carry_packs_gathered": [_combat(6, recover), _return_home_modal(_preview(12, 3))],
		"carry_packs_empty": [_combat(6, recover), _return_home_modal(_preview(0, 0))],
		"summon_price_rising":   [_summon({})],
		"summon_price_flat":     [_summon({ "living_count": 14, "price_flat": true, "batch_affordable_max": 1,
			"batch_prices": [430, 430, 430, 430, 430, 430, 430, 430, 430, 430],
			"batch_totals": [430, 860, 1290, 1720, 2150, 2580, 3010, 3440, 3870, 4300],
			"ase_balance": 500,
			"summon_grade_options": _summon_grades(430, 430) })],
		"weave_select_empty":    [_weave_sanctum(), _weave("select", false, false)],
		"weave_select_echo":     [_weave_sanctum(), _weave("select", true, false)],
		"weave_select_thread":   [_weave_sanctum(), _weave("select", false, true)],
		"weave_invitation":      [_weave_sanctum(), _weave("invitation", true, true)],
		"weave_sanctum_threads": [_weave_sanctum_threads()],
		"summon_price_short":    [_summon({ "ase_balance": 100, "batch_affordable_max": 0, "summon_disabled": true, "ase_short_by": 45 })],
	}
	for n in ["copy_result_block"]:
		keeper[n] = [{}]
	table.merge(keeper)
	var hz := [
		{ "type": "unstable", "col": 1, "row": 1, "triggered": false },
		{ "type": "binding", "col": 2, "row": 3, "triggered": false },
		{ "type": "binding", "col": 3, "row": 2, "triggered": true },
		{ "type": "burning", "col": 6, "row": 2, "triggered": false },
	]
	table["stage_hazards_known"] = [_stage_hazards(hz, [])]
	table["stage_hazards_hidden_control"] = [_stage_hazards([], hz)]
	table["stage_floor_all_base_prob0"] = [_stage_hazards([], []), "floor_prob0", _with(_stage_hazards([], []), "meta", { "t": 2 })]
	for n in ["stage_floor_var2_only", "stage_floor_var2_mixed"]:
		table[n] = [_stage_hazards([], []), "floor_" + n.trim_prefix("stage_floor_"), _with(_stage_hazards([], []), "meta", { "t": 2 })]
	table["combat_board_new_floor"] = [_combat(3, recover)]
	# TEMPORARY V2-STAGE-010 U4 review fixtures: one frozen frame of a beat, `hz_still:<type>:<mode>:<tighten>:<q seconds>`.
	var still_cases := {
		"u4_cue_unstable_early": ["unstable", "missed", 0, 0.04], "u4_cue_unstable_peak": ["unstable", "missed", 0, 0.25],
		"u4_cue_unstable_late": ["unstable", "missed", 0, 0.7],
		"u4_cue_burning_early": ["burning", "missed", 0, 0.04], "u4_cue_burning_peak": ["burning", "missed", 0, 0.2],
		"u4_cue_burning_peak_plain": ["burning", "missed", 0, 0.3], "u4_cue_burning_late": ["burning", "missed", 0, 0.7],
		"u4_cue_binding_relaxed": ["binding", "missed", 1, 0.0], "u4_cue_binding_mid": ["binding", "missed", 1, 0.09],
		"u4_cue_binding_tightened": ["binding", "missed", 1, 0.6],
		"u4_noticed_hold": ["unstable", "noticed", 0, 0.05], "u4_noticed_swap_mid": ["unstable", "noticed", 0, 0.2],
		"u4_noticed_done": ["unstable", "noticed", 0, 0.5],
		"u4_missed_swap_mid": ["unstable", "missed", 0, 0.04], "u4_missed_after_swap": ["unstable", "missed", 0, 0.1],
	}
	for n in still_cases:
		var c: Array = still_cases[n]
		var hz_known := [{ "type": c[0], "col": 3, "row": 1, "triggered": c[2] == 1 or c[1] == "missed" }]
		var hz_beats := [{ "type": c[0], "col": 3, "row": 1, "step_index": 1, "mode": c[1], "echo_id": "" }]
		table[n] = [_stage_hazards([], []), _stage_walk(hz_known, hz_beats), "hz_still:%s:%s:%d:%s" % [c[0], c[1], c[2], str(c[3])]]
	# Clips: `clip_mark` prints the engine frame of the walk start. Beats play in real time (30 fps in the movie writer).
	for n in [["u4_clip_noticed_unstable", "unstable", "noticed", false], ["u4_clip_missed_unstable", "unstable", "missed", true],
			["u4_clip_missed_burning", "burning", "missed", true], ["u4_clip_missed_binding", "binding", "missed", true]]:
		var cl_known := [{ "type": n[1], "col": 3, "row": 1, "triggered": n[3] }]
		var cl_beats := [{ "type": n[1], "col": 3, "row": 1, "step_index": 1, "mode": n[2], "echo_id": "" }]
		table[n[0]] = [_stage_hazards([], []), "wait:20", "clip_mark:" + n[0], _stage_walk(cl_known, cl_beats)]
	# TEMPORARY V2-STAGE-010 U4b fixtures: token push and token impact. Clips use the same clip_mark flow as U4.
	var push_known := [{ "type": "unstable", "col": 3, "row": 1, "triggered": true }]
	var push_path := [{ "col": 3, "row": 1 }, { "col": 2, "row": 1 }]
	table["u4b_clip_push_plain"] = [_stage_hazards([], []), "wait:20", "clip_mark:u4b_clip_push_plain",
		_stage_walk_path(push_known, [{ "type": "unstable", "col": 3, "row": 1, "step_index": 1, "mode": "missed", "echo_id": "", "trapped": false }], push_path, { "col": 2, "row": 1 }, "slipped"), "camlog:90"]
	table["u4b_clip_push_trap"] = [_stage_hazards([], []), "wait:20", "clip_mark:u4b_clip_push_trap",
		_stage_walk_path(push_known, [{ "type": "unstable", "col": 3, "row": 1, "step_index": 1, "mode": "missed", "echo_id": "", "trapped": true }], push_path, { "col": 2, "row": 1 }, "slipped"), "camlog:90"]
	# TEMPORARY V2-STAGE-010 U5: the ambush hand-off. The trapped push from (3,1) to (2,1), then the banner, the flash and the engage.
	# `passed` shows the normal popup for the same situation after a retreat.
	for n in ["ambush", "ambush_passed"]:
		var am := _stage_walk_path(push_known, [{ "type": "unstable", "col": 3, "row": 1, "step_index": 1, "mode": "missed", "echo_id": "", "trapped": true }], push_path, { "col": 2, "row": 1 }, "slipped")
		am["data"]["situations"] = [{ "id": "ambush.0.1", "type": "combat", "pos": { "col": 2, "row": 1 }, "revealed": true, "resolved": false,
			"is_objective": false, "passed": n == "ambush_passed", "ambush": true }]
		am["data"]["situation_pending"] = { "situation_id": "ambush.0.1", "revealed": true, "type": "combat", "is_objective": false,
			"intel_clues": [], "choices": [], "intel_quality": "", "enemy_estimate": "" }
		am["actions"] = { "cta.advance_turn": {}, "cta.engage_situation": { "type": "stage.engage_situation", "situation_id": "ambush.0.1", "label": "Enter", "slot": "cta.engage_situation" },
			"cta.ignore_situation": { "type": "stage.ignore_situation", "situation_id": "ambush.0.1", "label": "Ignore", "slot": "cta.ignore_situation" } }
		table["u5_clip_" + n] = [_stage_hazards([], []), "wait:20", "clip_mark:u5_clip_" + n, am, "ambushlog:150"]
	for n in ["binding", "burning"]:
		table["u4b_clip_" + n] = [_stage_hazards([], []), "wait:20", "clip_mark:u4b_clip_" + n,
			_stage_walk_path([{ "type": n, "col": 3, "row": 1, "triggered": true }], [{ "type": n, "col": 3, "row": 1, "step_index": 1, "mode": "missed", "echo_id": "" }],
				[{ "col": 3, "row": 1 }], { "col": 3, "row": 1 }, "held" if n == "binding" else "burned"), "camlog:60"]
	# TEMPORARY V2-STAGE-010 U5: why card per hazard note, the party-card arch, and the glyph sheet.
	for n in ["noticed", "missed", "slipped", "held", "burned", "unstable_held"]:
		var wk := [{ "type": "binding" if n == "held" else ("burning" if n == "burned" else "unstable"), "col": 3, "row": 1, "triggered": n != "noticed" }]
		var ws := _stage_walk_path(wk, [], [{ "col": 3, "row": 1 }], { "col": 3, "row": 1 }, "held" if n == "unstable_held" else n)
		if n == "unstable_held":
			wk[0]["type"] = "unstable"
		ws["data"]["party_preview"] = [{ "name": "Ama", "rank": 1, "calling_origin": "x", "emotional_status": "grounded" },
			{ "name": "Kofi", "rank": 1, "calling_origin": "x", "emotional_status": "grounded" }, { "name": "Yaa", "rank": 1, "calling_origin": "x", "emotional_status": "grounded" }]
		ws["data"]["stop"] = { "kind": "held_up", "col": 3, "row": 1, "echo_id": "" }
		ws["data"]["travel_why"] = { "cause": "terrain", "purpose_family": "advance", "route_character": "direct", "stop_kind": "held_up",
			"named_echo_name": "Kofi" if n == "noticed" else "", "echo_reason_class": "", "hazard_note": "held" if n == "unstable_held" else n }
		table["u5_why_" + n] = [_stage_hazards([], []), "wait:20", ws, "wait:20", "u5_why_open", "wait:70"]
		if n == "held":
			table["u5_party_mark"] = [_stage_hazards([], []), "wait:20", ws, "wait:20", "u5_mark_only"]
		if n == "noticed":
			# TEMPORARY V2-STAGE-010 U5: the mark on a named Echo card (Kofi), for the cap-size check.
			var named_ws: Dictionary = ws.duplicate(true)
			named_ws["data"]["stop"]["kind"] = "capacity_spent"
			named_ws["data"]["stop"]["echo_id"] = "u5_kofi"
			table["u5_echo_mark"] = [_stage_hazards([], []), "wait:20", named_ws, "wait:20", "u5_mark_only"]
	# TEMPORARY V2-STAGE-010 U5: why card with the log row, the slowing row and the derived rows. Kofi (id u5_kofi) is the noticing Echo.
	# Production-shaped states: known hazard, beats and path agree; known_slowing is false whenever a hazard row or an effect shows.
	var wl_path := [{ "col": 3, "row": 1 }]
	var wl_pass := [{ "col": 4, "row": 4 }, { "col": 7, "row": 7 }]
	var wl_off := { "type": "unstable", "col": 5, "row": 5, "step_index": 1, "mode": "noticed", "echo_id": "u5_kofi" }
	var wl_on := { "type": "unstable", "col": 3, "row": 1, "step_index": 1, "mode": "noticed", "echo_id": "u5_kofi" }
	var wl_miss := { "type": "binding", "col": 3, "row": 1, "step_index": 1, "mode": "missed", "echo_id": "" }
	var wl_miss_u := { "type": "unstable", "col": 3, "row": 1, "step_index": 1, "mode": "missed", "echo_id": "" }
	var wl_miss_f := { "type": "burning", "col": 3, "row": 1, "step_index": 1, "mode": "missed", "echo_id": "" }
	# [beats, note, log, slowing, reason, known type, triggered, path]
	var wl_cases := {
		"log_missed_binding": [[wl_miss], "held", "missed_binding", false, "", "binding", true, wl_path],
		"log_missed_burning": [[wl_miss_f], "burned", "missed_burning", false, "", "burning", true, wl_path],
		"log_missed_triggered": [[wl_miss_u], "slipped", "missed_triggered", false, "", "unstable", true, wl_path],
		"log_missed_triggered_held": [[wl_miss_u], "held", "missed_triggered", false, "", "unstable", true, wl_path],
		"log_noticed_avoided": [[wl_off], "", "noticed_avoided", false, "", "unstable", false, wl_pass],
		"known_slowing": [[], "", "", true, "", "binding", true, wl_path],
		"derived_noticed": [[wl_on], "", "", false, "", "unstable", false, wl_path],
		"derived_missed": [[wl_miss], "", "", false, "", "binding", true, wl_path],
		"worst_case": [[wl_miss_u], "slipped", "missed_triggered", false, "fear", "unstable", true, wl_path],
	}
	for n in wl_cases:
		var wlc: Array = wl_cases[n]
		var wl_end: Dictionary = (wlc[7] as Array).back()
		var wl_cell: Dictionary = wl_off if n == "log_noticed_avoided" else { "col": 3, "row": 1 }
		var wlw := _stage_walk_path([{ "type": wlc[5], "col": wl_cell["col"], "row": wl_cell["row"], "triggered": wlc[6] }], wlc[0], wlc[7], wl_end, wlc[1])
		wlw["data"]["party_preview"] = [{ "id": "u5_ama", "name": "Ama", "rank": 1, "calling_origin": "x", "emotional_status": "grounded" },
			{ "id": "u5_kofi", "name": "Kofi", "rank": 1, "calling_origin": "x", "emotional_status": "grounded" },
			{ "id": "u5_yaa", "name": "Yaa", "rank": 1, "calling_origin": "x", "emotional_status": "grounded" }]
		wlw["data"]["stop"] = { "kind": "held_up", "col": wl_end["col"], "row": wl_end["row"], "echo_id": "" }
		wlw["data"]["travel_why"] = { "cause": "terrain", "purpose_family": "advance", "route_character": "direct", "stop_kind": "held_up",
			"named_echo_name": "Kofi" if wlc[4] != "" else "", "echo_reason_class": wlc[4], "hazard_note": wlc[1], "hazard_log": wlc[2], "known_slowing": wlc[3],
			"hazard_log_echo_id": "u5_kofi" if wlc[2] == "noticed_avoided" else "" }
		table["u5_why_" + n] = [_stage_hazards([], []), "wait:20", wlw, "wait:20", "u5_why_open", "wait:70"]
	table["u5_glyphs"] = []
	for bi in range(3):
		table["u5_banner_%d" % bi] = [_stage_hazards([], []), "wait:20", "u5_banner:%d" % bi, "wait:10"]
	# TEMPORARY V2-STAGE-010 U4c fixtures: approach and reveal. The walk is (3,0) to the hazard cell (3,1), one step; hzlog prints every frame.
	for n in ["unstable", "burning", "binding"]:
		var ap_known := [{ "type": n, "col": 3, "row": 1, "triggered": true }]
		var ap_beats := [{ "type": n, "col": 3, "row": 1, "step_index": 1, "mode": "missed", "echo_id": "" }]
		var ap_path: Array = [{ "col": 3, "row": 1 }, { "col": 2, "row": 1 }] if n == "unstable" else [{ "col": 3, "row": 1 }]
		var ap_party: Dictionary = { "col": 2, "row": 1 } if n == "unstable" else { "col": 3, "row": 1 }
		table["u4c_clip_" + n] = [_stage_hazards([], []), "wait:20", "clip_mark:u4c_clip_" + n,
			_stage_walk_path(ap_known, ap_beats, ap_path, ap_party, "slipped" if n == "unstable" else ("held" if n == "binding" else "burned")), "hzlog:70"]
	var nt_known := [{ "type": "unstable", "col": 3, "row": 1, "triggered": false }]
	var nt_beats := [{ "type": "unstable", "col": 3, "row": 1, "step_index": 1, "mode": "noticed", "echo_id": "" }]
	# Long walk: five steps of 0.1 s, the last one enters the hazard cell and is lengthened to the 0.30 s approach minimum.
	for n in ["unstable", "burning", "binding"]:
		var lg_known := [{ "type": n, "col": 3, "row": 1, "triggered": true }]
		var lg_beats := [{ "type": n, "col": 3, "row": 1, "step_index": 5, "mode": "missed", "echo_id": "" }]
		var lg_path: Array = [{ "col": 2, "row": 0 }, { "col": 1, "row": 0 }, { "col": 1, "row": 1 }, { "col": 2, "row": 1 }, { "col": 3, "row": 1 }]
		if n == "unstable":
			lg_path.append({ "col": 2, "row": 1 })
		table["u4c_clip_%s_long" % n] = [_stage_hazards([], []), "wait:20", "clip_mark:u4c_clip_%s_long" % n,
			_stage_walk_path(lg_known, lg_beats, lg_path, { "col": 2, "row": 1 } if n == "unstable" else { "col": 3, "row": 1 },
				"slipped" if n == "unstable" else ("held" if n == "binding" else "burned")), "hzlog:90"]
	# TEMPORARY U4c-2: a hazard known from an earlier Advance (no beat). The board shows it before the walk; binding starts relaxed.
	for n in ["unstable", "burning", "binding"]:
		var kn_path: Array = [{ "col": 2, "row": 0 }, { "col": 1, "row": 0 }, { "col": 1, "row": 1 }, { "col": 2, "row": 1 }, { "col": 3, "row": 1 }]
		if n == "unstable":
			kn_path.append({ "col": 2, "row": 1 })
		table["u4c_known_" + n] = [_stage_hazards([{ "type": n, "col": 3, "row": 1, "triggered": false }], []), "wait:20", "clip_mark:u4c_known_" + n,
			_stage_walk_path([{ "type": n, "col": 3, "row": 1, "triggered": true }], [], kn_path, { "col": 2, "row": 1 } if n == "unstable" else { "col": 3, "row": 1 },
				"slipped" if n == "unstable" else ("held" if n == "binding" else "burned")), "hzlog:90"]
	table["u4c_clip_plain"] = [_stage_hazards([], []), "wait:20", "clip_mark:u4c_clip_plain", _stage_walk_path([], [], [{ "col": 3, "row": 1 }], { "col": 3, "row": 1 }, ""), "hzlog:60"]
	table["u4c_clip_noticed"] = [_stage_hazards([], []), "wait:20", "clip_mark:u4c_clip_noticed",
		_stage_walk_path(nt_known, nt_beats, [{ "col": 3, "row": 1 }, { "col": 3, "row": 2 }], { "col": 3, "row": 2 }, ""), "hzlog:70"]
	# TEMPORARY V2-STAGE-010 U6b: a burn on a party of 5 (hand-built snapshots with the keys the builder writes; presentation read from data/balance.json).
	# A burn hurts every Echo: loss = max(1, ceil(max_hp x hp_share)), the core formula of StageHazardService.add_stage_damage.
	# Even bar index (0, 2, 4) shoots right, odd (1, 3) shoots left. Statuses after: 0 and 3 "pressed", the others unchanged.
	var u6_ids := ["u6_e0", "u6_e1", "u6_e2", "u6_e3", "u6_e4"]
	var u6_names := ["Ama", "Kofi", "Yaa", "Kwame", "Efua"]
	var u6_max := [80, 64, 72, 100, 90]
	var u6_before := [80, 52, 72, 60, 90]
	var u6_after_status := ["pressed", "grounded", "grounded", "pressed", "grounded"]
	var u6_pres: Dictionary = {}
	var u6_share := 0.05
	var u6_cfg: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	if u6_cfg is Dictionary:
		var u6_stages: Dictionary = ((u6_cfg as Dictionary).get("data", {}) as Dictionary).get("stages", {})
		var u6_p: Dictionary = u6_stages.get("presentation", {})
		for k in u6_p:
			if not str(k).begins_with("_comment"):
				u6_pres[k] = u6_p[k]
		u6_share = float((((u6_stages.get("hazards", {}) as Dictionary).get("effects", {}) as Dictionary).get("burning", {}) as Dictionary).get("hp_share", u6_share))
	# One burn turn: returns [snapshot before, snapshot after, hp after per Echo]. The amount per Echo is the core formula.
	var u6_turn := func(before_hp: Array) -> Array:
		var pre := _stage_hazards([{ "type": "burning", "col": 3, "row": 1, "triggered": false }], [])
		var walk := _stage_walk_path([{ "type": "burning", "col": 3, "row": 1, "triggered": true }],
			[{ "type": "burning", "col": 3, "row": 1, "step_index": 1, "mode": "missed", "echo_id": "" }], [{ "col": 3, "row": 1 }], { "col": 3, "row": 1 }, "burned")
		var pre_party: Array = []
		var post_party: Array = []
		var rows: Array = []
		var after_hp: Array = []
		for i in range(5):
			var loss := maxi(1, int(ceil(float(u6_max[i]) * u6_share - 0.000001)))
			var after: int = before_hp[i] - loss
			after_hp.append(after)
			print("U6B fixture %s max_hp=%d hp_share=%s loss=%d hp %d -> %d" % [u6_names[i], u6_max[i], str(u6_share), loss, before_hp[i], after])
			pre_party.append({ "id": u6_ids[i], "name": u6_names[i], "rank": 1, "calling_origin": "x", "emotional_status": "grounded", "hp": before_hp[i], "max_hp": u6_max[i] })
			post_party.append({ "id": u6_ids[i], "name": u6_names[i], "rank": 1, "calling_origin": "x", "emotional_status": u6_after_status[i], "hp": after, "max_hp": u6_max[i] })
			rows.append({ "col": 3, "row": 1, "step_index": 1, "echo_id": u6_ids[i], "amount": loss, "hp_before": before_hp[i], "hp_after": after, "max_hp": u6_max[i] })
		pre["data"]["party_preview"] = pre_party
		pre["data"]["presentation"] = u6_pres
		walk["data"]["party_preview"] = post_party
		walk["data"]["presentation"] = u6_pres
		walk["data"]["hazard_damage"] = rows
		walk["data"]["travel_why"]["hazard_log"] = "missed_burning"
		walk["data"]["stop"] = { "kind": "held_up", "col": 3, "row": 1, "echo_id": "" }
		return [pre, walk, after_hp]
	var u6_t1: Array = u6_turn.call(u6_before)
	table["u6b_hazard_hit"] = [u6_t1[0], "wait:60", "u6b_sig", "clip_mark:u6b_hazard_hit", u6_t1[1], "wait:150"]
	var u6_t2: Array = u6_turn.call(u6_t1[2])
	# TEMPORARY U6b: a second burn on the same Echoes (different hp_before), so the shots differ from turn 1.
	table["u6b_hazard_hit2"] = [u6_t1[0], "wait:60", "clip_mark:u6b_hazard_hit2", u6_t1[1], "wait:150", u6_t2[0], "wait:30", u6_t2[1], "wait:150"]
	# TEMPORARY U6b: one lossless still while the numbers fly (colour check).
	for u6_k in [12, 19, 26]:
		table["u6b_still_%d" % u6_k] = [u6_t1[0], "wait:60", "u6b_sig", u6_t1[1], "u6b_after_fired:%d" % u6_k, "u6b_shot:still_%d" % u6_k]
	return table


func _summon_grades(uncalled: int, after: int) -> Array:
	return [
		{ "key": "uncalled", "label": "Uncalled", "enabled": true, "ase_cost": uncalled, "ase_cost_after": after },
		{ "key": "called", "label": "Called", "enabled": false, "ase_cost": uncalled + 90, "ase_cost_after": after + 90 },
		{ "key": "chosen", "label": "Chosen", "enabled": false, "ase_cost": uncalled + 340, "ase_cost_after": after + 340 },
	]


func _weave_sanctum() -> Dictionary:
	return { "type": "flow.sanctum", "meta": { "t": 1 }, "data": {}, "actions": {} }


## The Sanctum with the string: 4 held, 3 loose, cap 6 (the same Threads as _weave). The Thread tap action is what the string needs.
func _weave_sanctum_threads() -> Dictionary:
	var w := _weave("select", false, false)["data"] as Dictionary
	return { "type": "flow.sanctum", "meta": { "t": 1 }, "data": { "thread_held": w["thread_reserve"], "thread_loose": w["thread_loose"], "thread_reserve_cap": 6 },
		"actions": { "nav.weaving_rite": { "type": "weave.enter_rite", "label": "Weaving", "slot": "nav.weaving_rite", "disabled": false } } }


## flow.weaving_rite as FlowWeavingRiteState builds it (D-52): 4 held, 3 loose, cap 6, 4 roster Echoes.
func _weave(phase: String, echo: bool, thread: bool) -> Dictionary:
	var held: Array = []
	for i in 4:
		held.append({ "id": "t.%d" % i, "virtue": ["courage", "truth", "wisdom", "empathy"][i], "quality_tier": ["clean", "compromised", "broken", "clean"][i], "arrived_seq": i })
	var loose: Array = []
	for j in 3:
		loose.append({ "id": "t.l%d" % j, "virtue": "truth", "quality_tier": "broken", "arrived_seq": 10 + j, "step": "loose" })
	var cands: Array = []
	for k in 4:
		cands.append({ "id": "e.%d" % k, "name": ["Akua", "Kweku", "Yaw", "Ama"][k], "standing": 1 + k, "calling": ["okofor", "aduro", "okomfo", "kra-soro"][k], "calling_origin": "uncalled" })
	return { "type": "flow.weaving_rite", "meta": { "t": 2 },
		"data": { "phase": phase, "thread_reserve": held, "thread_loose": loose, "thread_reserve_cap": 6,
			"selected_thread_id": "t.1" if thread else "", "echo_candidates": cands,
			"selected_echo": { "id": "e.1", "name": "Kweku", "standing": 2, "calling_origin": "uncalled" } if echo else {},
			"invitation_lines": ["[WORKING] line one", "[WORKING] line two"] if phase == "invitation" else [],
			"outcome": "", "aftermath_lines": [], "non_chosen": [] },
		"actions": { "nav.back": { "type": "flow.go_state", "to": "flow.sanctum", "label": "Back", "slot": "nav.back", "disabled": false },
			"cta.begin_rite": { "type": "weave.begin_rite", "label": "Begin Rite", "slot": "cta.begin_rite", "disabled": phase != "invitation" },
			"cta.confirm": { "type": "weave.confirm", "label": "Confirm", "slot": "cta.confirm", "disabled": true } } }


# FlowSummonState.build_snapshot data keys, V2-ECONOMY-004 Phase 5.5. Defaults: 7 living, 700 Ase.
func _summon(over: Dictionary) -> Dictionary:
	var data := {
		"title": "Summon Echo", "ase_balance": 700, "ase_rate_per_hour_hint": 4.0, "living_count": 7,
		"village_ceiling": 14, "price_flat": false, "selected_grade": "uncalled", "summon_disabled": false,
		"batch_prices": [145, 175, 210, 250, 300, 360, 430, 430, 430, 430],
		"batch_totals": [145, 320, 530, 780, 1080, 1440, 1870, 2300, 2730, 3160],
		"batch_affordable_max": 3, "ase_short_by": 0,
		"summon_grade_options": _summon_grades(145, 175), "pending_summon_reveals": [],
	}
	for k in over.keys():
		data[k] = over[k]
	return { "type": "flow.summon", "data": data, "actions": { "cta.summon": { "type": "sanctum.summon", "slot": "cta.summon" } } }


## V2-STAGE-010 U1-U3 review: 9 x 5 board, plateaus cols 0-3 and 6-8, bridge (4,2)-(5,2); col 8 and row 4 unexplored.
## The bridge cell (4,2) touches the tightened binding (3,2); the bridge cell (5,2) touches the burning cell (6,2).
func _stage_hazards(known: Array, hidden: Array) -> Dictionary:
	var explored := {}
	for c in range(8):
		for r in range(4):
			explored["%d,%d" % [c, r]] = true
	for c in [0, 1, 2, 3, 6, 7, 8]:
		explored.erase("%d,4" % c)
	return { "type": "flow.stage_explore", "meta": { "t": 1 },
		"data": { "map_width": 9, "map_height": 5, "party_pos": { "col": 3, "row": 0 }, "step_budget": 5, "effective_steps": 5,
			"party_preview": [], "situations": [], "explored_cells": explored,
			"known_hazards": known, "hidden_hazards": hidden,
			"terrain": { "bounds": { "w": 9, "h": 5 }, "islands": [],
				"plateaus": [{ "col": 0, "row": 0, "w": 4, "h": 5 }, { "col": 6, "row": 0, "w": 3, "h": 5 }],
				"bridges": [{ "col": 4, "row": 2, "w": 2, "h": 1, "kind": StageTerrain.BRIDGE_KIND_CONNECT }] } },
		"actions": {} }


## TEMPORARY U4 review: the walk of `_stage_hazards` from (3,0) to (3,2) over the cell (3,1), one turn, with beats.
func _stage_walk(known: Array, beats: Array) -> Dictionary:
	var d := _stage_hazards(known, [])
	d["meta"] = { "t": 2 }
	d["data"]["party_pos"] = { "col": 3, "row": 2 }
	d["data"]["traveled_path"] = [{ "col": 3, "row": 1 }, { "col": 3, "row": 2 }]
	d["data"]["turn_count"] = 1
	d["data"]["hazard_beats"] = beats
	return d


## TEMPORARY U4b: like _stage_walk, with the path and the end cell given.
func _stage_walk_path(known: Array, beats: Array, path: Array, party: Dictionary, note: String = "") -> Dictionary:
	var d := _stage_walk(known, beats)
	d["data"]["travel_why"] = { "hazard_note": note }
	d["data"]["party_pos"] = party
	d["data"]["traveled_path"] = path
	return d


func _with(d: Dictionary, key: String, value: Variant) -> Dictionary:
	var out := d.duplicate(true)
	out[key] = value
	return out


func _actors() -> Array:
	return [
		_actor("e1", "Ama", "echo", 2, 5, 18, 22),
		_actor("e2", "Kofi", "echo", 3, 6, 12, 20),
		_actor("e3", "Esi", "echo", 2, 7, 20, 20),
		_actor("m1", "Hollow", "enemy", 6, 2, 9, 14),
		_actor("m2", "Hollow", "enemy", 7, 3, 14, 14),
	]


func _actor(id: String, actor_name: String, faction: String, col: int, row: int, hp: int, max_hp: int) -> Dictionary:
	return {
		"id": id, "name": actor_name, "faction": faction,
		"grid_pos": { "col": col, "row": row },
		"hp": hp, "current_hp": hp, "max_hp": max_hp,
		"emotional_status": "grounded",
	}


func _combat(round_num: int, objective_state: Dictionary) -> Dictionary:
	return {
		"type": "flow.encounter",
		"meta": { "t": 1 },
		"data": {
			"encounter_id": "screenshot",
			"board_cols": 10, "board_rows": 10,
			"round": round_num,
			"round_phase": "actor_turn",
			"combat_over": false,
			"actors": _actors(),
			"current_actor_id": "",
			"objective_state": objective_state,
		},
		"actions": {},
	}


## U1 host fixture: the flow.pickup shape (board keys and actors, idle phase) with no event content.
func _pickup_host() -> Dictionary:
	return {
		"type": "flow.pickup",
		"meta": { "t": 1 },
		"data": {
			"phase": "idle", "situation_id": "screenshot_pickup", "run_count": 1,
			"encounter_id": "screenshot", "board_cols": 10, "board_rows": 10,
			"terrain": {}, "placement_seed": 0, "actors": _actors(),
		},
		"actions": { "cta.continue": { "type": "pickup.continue", "slot": "cta.continue" } },
	}


## Eight initiative rows: five echoes, the escorted spirit and two enemies, with some action text.
func _combat_initiative(objective_state: Dictionary) -> Dictionary:
	var snap := _combat(5, objective_state)
	var actors: Array = _actors()
	actors.append(_actor("e4", "Yaw", "echo", 3, 4, 16, 20))
	actors.append(_actor("e5", "Abena", "echo", 2, 3, 20, 24))
	actors.append(_actor("s1", "Nana", "spirit", 4, 5, 10, 10))
	var order: Array = []
	for a in ["e1", "m1", "e2", "s1", "e3", "m2", "e4", "e5"]:
		for actor in actors:
			if actor["id"] == a:
				order.append({ "id": a, "name": actor["name"] })
	snap["data"]["actors"] = actors
	snap["data"]["initiative_order"] = order
	snap["data"]["active_initiative_index"] = 3
	snap["data"]["action_results"] = [
		{ "source_id": "e1", "action_type": "melee_attack", "target_name": "Hollow", "damage": 6 },
		{ "source_id": "m1", "action_type": "actor.move", "target_name": "Ama" },
		{ "source_id": "e2", "action_type": "actor.guard" },
	]
	return snap


func _resolve(victory: bool, reason: String, round_ended: int, rank: String, pace: Dictionary) -> Dictionary:
	var breakdown: Array = []
	if victory:
		breakdown.append({ "label": "3 echoes survived", "delta": 15, "currency": "ase" })
	else:
		breakdown.append({ "label": "Base objectives", "delta": 40, "currency": "ase" })
		breakdown.append({ "label": "Defeat penalty", "delta": -30, "currency": "ase" })
	var total := 0
	for row in breakdown:
		total += int(row["delta"])
	var data := {
		"victory": victory,
		"reason": reason,
		"rank": rank,
		"ase_awarded": total,
		"enemies_defeated": 2,
		"echoes_survived": 3 if victory else 0,
		"round_ended": round_ended,
		"reward_breakdown": breakdown,
		"emotion_summary": [],
		"actors": _actors(),
	}
	data.merge(pace)
	var actions := { "cta.continue": { "type": "flow.go_state", "slot": "cta.continue", "label": "To Sanctum" } }
	return { "type": "flow.resolve", "meta": { "t": 2 }, "data": data, "actions": actions }


## U7 steps on the pickup board. select_find:<k> / select_pack:<k> (or last) / select_none set `data.selected` the way the builder writes it and
## publish the snapshot again; focus_at:find:<k>, focus_at:pack:<k> or focus_at:token:swap or focus_at:swap (the card's Swap button; a blocked one then shows its reason) puts the keyboard focus there; cam_zoom_by:<f>
## zooms the camera by a factor (it stops at the minimum); hit_overlay draws the hit targets (circles of the real hit radius, `_pickup_find_half`) and the 8 px gap rings over
## the finds. The overlay exists only here, in the harness. U8: `swap_tab:<n>` pushes n real Tab key presses into the viewport (the swap pick cursor: 1 = the origin,
## 2 = the first legal partner); `swap_tap:twin` taps the first twin of the pick through the stage (`tap_swap`, the funnel of a tap, a key and a pack tile).
func _run_pickup_input_step(harness: Node, parts: PackedStringArray) -> void:
	var stage := harness.find_child("PickupEventStage", true, false)
	var board := stage.get_parent() if stage != null else null
	if board == null:
		push_error("step %s: no pickup board" % parts[0])
		return
	var layer := board.get_node("%PickupFindsLayer") as PickupFindsLayer
	var strip := (stage as PickupEventStage).pack_strip()
	var snap: Dictionary = (board.get("_pickup_snap") as Dictionary).duplicate(true)
	var data: Dictionary = snap["data"]
	match parts[0]:
		"select_find":
			var k := int(parts[1]) if parts[1] != "row" else _find_nearest_row(board, layer)
			data["selected"] = { "id": layer.find_id_at(k), "side": "find" }
			board.call("set_snapshot", snap)
		"select_pack":
			var slots: Array = (data["pack"] as Dictionary)["slots"]
			var at := slots.size() - 1 if parts[1] == "last" else int(parts[1])
			data["selected"] = { "id": str(slots[at]["id"]), "side": "pack" }
			board.call("set_snapshot", snap)
		"select_none":
			data["selected"] = {}
			board.call("set_snapshot", snap)
		"focus_at":
			match parts[1]:
				"find":
					layer.set_focus_index(int(parts[2]))
				"pack":
					strip.focus_targets()[2 + int(parts[2])].grab_focus()
				"token":
					(strip.get_node("%SwapToken") as Control).grab_focus()
				"swap":
					(stage as PickupEventStage).card().swap_button().grab_focus()
		"swap_tab":
			for _n in int(parts[1]):
				var tab := InputEventKey.new()
				tab.keycode = KEY_TAB
				tab.physical_keycode = KEY_TAB
				tab.pressed = true
				board.get_viewport().push_input(tab, false)
		"swap_tap":
			var items: Dictionary = PickupSwapPlan.modes(snap)["items"]
			for id: String in items:
				if str((items[id] as Dictionary)["mode"]) == PickupSwapPlan.MODE_TWIN:
					(stage as PickupEventStage).tap_swap(id)
					break
		"next_snapshot":
			# The snapshot the next real action publishes, kept by PickupRealBoard when it built the one before (the confirm of the preview, the skip of the intro).
			if PickupRealBoard.stash.is_empty():
				push_error("step next_snapshot: no stashed snapshot")
			else:
				board.call("set_snapshot", (PickupRealBoard.stash[0] as Dictionary).duplicate(true))
		"press_continue":
			var controls := (stage as PickupEventStage).controls()
			controls.advance(1.0)
			controls.continue_button().pressed.emit()
		"press_stay":
			(stage as PickupEventStage).swap_bar().leave_bar().primary_button().pressed.emit()
		"press_leave":
			(stage as PickupEventStage).swap_bar().leave_bar().secondary_button().pressed.emit()
		"close_at":
			# Stops the close clock at a moment, so the PNG shows that exact moment: `mid` = a quarter of the close, `end` = its end (the stage then sends its cta.continue), or seconds.
			var closing_stage := stage as PickupEventStage
			var close_plan := closing_stage.close_plan()
			if close_plan.is_empty():
				push_error("step close_at: no close started (press_continue, and press_leave when the prompt shows)")
			else:
				var close_len := float(close_plan["total"])
				var close_to := close_len * 0.25 if parts[1] == "mid" else (close_len if parts[1] == "end" else float(parts[1]))
				closing_stage.advance_close(maxf(close_to - closing_stage.close_time(), 0.0))
				closing_stage.set_process(false)
		"relay_resolve":
			var resolve_snap: Dictionary = PickupRealBoard.snapshot(parts[1], "resolve", "", "")
			if resolve_snap.is_empty():
				push_error("step relay_resolve: no real resolve snapshot for %s" % parts[1])
			else:
				var realm_shell := harness.get_node("ContentLayer/RealmShell")
				board.connect("action_requested", func(action: Dictionary) -> void:
					if str(action.get("type", "")) == "pickup.continue":
						print("RELAY pickup.continue -> the real Resolve snapshot")
						realm_shell.call("set_snapshot", resolve_snap.duplicate(true)))
		"relay_skip":
			board.connect("action_requested", func(action: Dictionary) -> void:
				if str(action.get("type", "")) == "pickup.skip" and not PickupRealBoard.stash.is_empty():
					print("RELAY pickup.skip -> the stashed idle snapshot")
					board.call("set_snapshot", (PickupRealBoard.stash[0] as Dictionary).duplicate(true)))
		"trade_at":
			# Stops the trade clock at a moment and the done line's clock with it, so the PNG shows that exact moment.
			var st := stage as PickupEventStage
			var trade := st.trade_plan()
			if trade.is_empty():
				push_error("step trade_at: no trade played (the snapshot before was not the preview)")
			else:
				var at := float(trade["len"]) * 0.5 if parts[1] == "fly_mid" else (float(trade["total"]) if parts[1] == "end" else float(parts[1]))
				st.advance_trade(maxf(at - st.trade_time(), 0.0))
				st.set_process(false)
				st.swap_bar().set_process(false)
		"pulse_at":
			# Stops the swap token pulse at its peak and freezes its clock.
			if not strip.is_pulsing():
				push_error("step pulse_at: the swap token does not pulse")
			else:
				strip.advance_pulse(PickupSwapPlan.PULSE_PEAK_AT * strip.pulse_length())
				strip.set_process(false)
		"cam_zoom_by":
			var cam := board.get("camera") as Camera2D
			cam.call("_zoom_by", float(parts[1]), Vector2(root.size) * 0.5)
			print("CAM zoom now %s (minimum %s)" % [cam.zoom.x, cam.get("_min_zoom")])
			# Probe: why the minimum is what it is. The floor is (48 + 8) / the nearest pair of ground finds in board px.
			var tiles := board.get("_board") as TileMapLayer
			var pts: Array = []
			for f: Dictionary in PickupFindsLayer.ground_finds(data):
				pts.append(tiles.map_to_local(Vector2i(int(f["tile"]["col"]), int(f["tile"]["row"]))))
			var pairs: Array = []
			for i in pts.size():
				for j in range(i + 1, pts.size()):
					pairs.append("%d-%d: %.1f" % [i, j, (pts[i] as Vector2).distance_to(pts[j] as Vector2)])
			print("FLOOR _pickup_zoom_floor %s, board-fit minimum %s, pair distances (board px) %s" % [board.get("_pickup_zoom_floor"),
				board.call("_min_zoom_for_span", board.get("_board_span_px")), pairs])
		"hit_overlay":
			var overlay := Control.new()
			overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
			overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stage.add_child(overlay)
			overlay.draw.connect(func() -> void:
				var half := float(board.call("_pickup_find_half"))
				for c: Vector2 in layer.screen_centers():
					overlay.draw_arc(c, half, 0.0, TAU, 48, Color(1.0, 0.25, 0.25, 0.95), 2.0)
					overlay.draw_arc(c, half + PickupHitRules.GAP, 0.0, TAU, 48, Color(0.3, 0.8, 1.0, 0.8), 1.0))
			overlay.queue_redraw()


## The find whose screen centre lies nearest to the middle of the Echo tokens (select_find:row).
func _find_nearest_row(board: Node, layer: PickupFindsLayer) -> int:
	var tokens := board.get_node("%TokenLayer") as CombatTokenLayer
	var xf := tokens.get_global_transform_with_canvas()
	var sum := Vector2.ZERO
	var n := 0
	for a: Dictionary in board.get("_last_actors"):
		var at := tokens.display_cell_position(str(a["id"]))
		if at != Vector2.INF:
			sum += xf * at
			n += 1
	var middle := sum / maxf(float(n), 1.0)
	var best := 0
	var centers := layer.screen_centers()
	for i in centers.size():
		if (centers[i] as Vector2).distance_to(middle) < (centers[best] as Vector2).distance_to(middle):
			best = i
	print("ROW middle %s, find %d at %s" % [middle, best, centers[best]])
	return best


## A fixture step that is a String acts on the live scene. "focus_cause:N" focuses the Nth (i) button.
func _run_step(harness: Node, step: String) -> void:
	var parts := step.split(":")
	if parts[0] == "clip_mark":
		print("CLIPMARK %s frame=%d" % [parts[1], Engine.get_frames_drawn()])
	if parts[0] == "hz_still":
		# TEMPORARY U4 review: end the walk so the beat is released, freeze its slot and draw it at q seconds.
		var hz_screen := harness.find_child("Board", true, false).owner
		(hz_screen.get("_travel_tween") as Tween).custom_step(10.0)
		for tw in hz_screen.get("_fx_tweens"):
			if tw != null:
				(tw as Tween).kill()
		hz_screen.call("_apply_fx", float(parts[4]), 0, { "type": parts[1], "mode": parts[2], "tighten": parts[3] == "1" })
	if parts[0] == "floor_prob0":
		# Proof that the TileSet value drives the board: a copy with Probability 0 on the variations, the .tres untouched.
		var board := harness.find_child("Board", true, false) as TileMapLayer
		board.tile_set = BoardTileSetTests.tweaked_set([55, 0, 0, 0], [true, true, true, true])
		board.owner.set("_last_paint_key", "")
	if parts[0] == "floor_var2_only" or parts[0] == "floor_var2_mixed":
		# Temporary review step: no-repeat flags off, so the board shows variation 2 alone or variation 2 beside base.
		var board2 := harness.find_child("Board", true, false) as TileMapLayer
		var probs := [0, 0, 1, 0] if parts[0] == "floor_var2_only" else [1, 0, 1, 0]
		board2.tile_set = BoardTileSetTests.tweaked_set(probs, [false, false, false, false])
		board2.owner.set("_last_paint_key", "")
	if parts[0] == "inv":
		var panels := harness.find_child("InventoryPanels", true, false)
		if panels == null:
			return
		if parts[1] == "toggle_sanct":
			panels.call("toggle_sanctum")
		elif parts[1] == "toggle_pack":
			panels.call("toggle_pack")
		elif parts[1] == "select":
			panels.call("_on_slot_chosen", parts[2], int(parts[3]))
	if parts[0] == "cam_zoom" or parts[0] == "cam_frame":
		var board_camera := harness.find_child("BoardCamera", true, false) as Camera2D
		if board_camera != null and board_camera.owner != null and parts[0] == "cam_zoom":
			# The opening tween would overwrite the zoom, so it is killed first.
			board_camera.owner.call("_kill_pickup_camera_tween")
			board_camera.zoom = Vector2(float(parts[1]), float(parts[1]))
			print("CAM zoom before reframe: %s" % board_camera.zoom.x)
		if board_camera != null and board_camera.owner != null and parts[0] == "cam_frame":
			board_camera.owner.call("frame_pickup_camera", false)
			print("CAM zoom after reframe: %s" % board_camera.zoom.x)
	if parts[0] in ["select_find", "select_pack", "select_none", "focus_at", "hit_overlay", "cam_zoom_by", "swap_tab", "swap_tap", "next_snapshot", "trade_at", "pulse_at", "relay_skip", "press_continue", "press_stay", "press_leave", "close_at", "relay_resolve"]:
		_run_pickup_input_step(harness, parts)
	if parts[0] == "reduced":
		# reduced:1 sets the project's reduced-motion flag (before the snapshot, so the plan is built reduced); it is cleared after the shot.
		StopMarkMotion.reduced = parts[1] == "1"
	if parts[0] == "pointer_at_bark":
		# Moves the intro clock to just after the chooser's bark time (the plan's `bark.t0`) and stops it.
		var bark_stage := harness.find_child("PickupEventStage", true, false)
		if bark_stage != null:
			var bark_plan: Dictionary = bark_stage.call("plan")
			var bark_at := float((bark_plan.get("bark", {}) as Dictionary).get("t0", 0.0)) + 0.05
			bark_stage.call("advance", maxf(bark_at - float(bark_stage.call("clock_time")), 0.0))
			bark_stage.set_process(false)
	if parts[0] == "pointer_at_find":
		# pointer_at_find:<k>:<phase> moves the intro clock to a moment of the k-th taken find (in the order the chooser takes them) and
		# stops it. phase: reveal (middle of the flip), lift (middle of the carry), hold (middle of the hold at the head), flight (middle), landed (the end of the flight). Reads the plan.
		var find_stage := harness.find_child("PickupEventStage", true, false)
		if find_stage != null:
			var find_plan: Dictionary = find_stage.call("plan")
			var taken: Array = (find_plan.get("finds", []) as Array).filter(func(f: Dictionary) -> bool: return bool(f["walked"]) and not bool(f["is_try"]))
			taken.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["lift0"]) < float(b["lift0"]))
			var k := int(parts[1])
			if k < taken.size():
				var f: Dictionary = taken[k]
				var at := 0.0
				match parts[2]:
					"reveal":
						at = float(f["reveal"]) + float(f["reveal_len"]) * 0.5
					"lift":
						at = (float(f["lift0"]) + float(f["lift1"])) * 0.5
					"hold":
						at = (float(f["lift1"]) + float(f["fly0"])) * 0.5
					"flight":
						at = (float(f["fly0"]) + float(f["fly1"])) * 0.5
					_:
						at = float(f["fly1"])
				find_stage.call("advance", maxf(at - float(find_stage.call("clock_time")), 0.0))
				find_stage.set_process(false)
	if parts[0] in ["pointer_advance", "pointer_at", "pointer_at_leg_end", "pointer_at_total"]:
		# pointer_advance:<s> moves the intro clock on by <s> in one tick; pointer_at:<t> moves it to the intro time <t> and then
		# stops it, so the PNG shows that exact moment (later frames would add time). pointer_at_leg_end moves it to the end of the
		# chooser's first leg and pointer_at_total to the plan total: both read the plan, so the stills follow the config.
		var stage := harness.find_child("PickupEventStage", true, false)
		if stage != null:
			var plan: Dictionary = stage.call("plan")
			var now := float(stage.call("clock_time"))
			var delta := 0.0
			match parts[0]:
				"pointer_advance":
					delta = float(parts[1])
				"pointer_at":
					delta = maxf(float(parts[1]) - now, 0.0)
				"pointer_at_leg_end":
					delta = maxf(float((plan["legs"] as Array)[0]["t1"]) - now, 0.0) if not (plan.get("legs", []) as Array).is_empty() else 0.0
				"pointer_at_total":
					delta = maxf(float(plan.get("total", now)) - now, 0.0)
			stage.call("advance", delta)
			if parts[0] != "pointer_advance":
				stage.set_process(false)
	if parts[0] == "freeze_motion":
		for node in harness.find_children("*", "Control", true, false):
			if node.has_method("skip_motion") and node.get("_motion") != null:
				(node.get("_motion") as Tween).pause()
	if parts[0] == "scroll_top":
		# The first-time ledger scrolls the card body down to the Echo rows; the item row sits above them.
		for node in harness.find_children("ScrollContainer", "ScrollContainer", true, false):
			if (node as Control).is_visible_in_tree():
				(node as ScrollContainer).scroll_vertical = 0
	if parts[0] == "skip_motion":
		for node in harness.find_children("*", "Control", true, false):
			if node.has_method("skip_motion"):
				node.call("skip_motion")
	if parts[0] == "focus_cause":
		var buttons := harness.find_children("CauseButton", "Button", true, false)
		var visible_buttons := buttons.filter(func(b: Node) -> bool: return (b as Button).is_visible_in_tree())
		var index := int(parts[1]) if parts.size() > 1 else 0
		if index < visible_buttons.size():
			(visible_buttons[index] as Button).grab_focus()


func _row(label: String, delta: int, cause: String, params: Dictionary = {}) -> Dictionary:
	return { "label": label, "delta": delta, "currency": "ase", "cause": cause, "params": params }


## Fixture amounts are arbitrary. The real values come from EconomyService.
func _payout_data(victory: bool, reason: String, rank: String, rows: Array, seen: bool) -> Dictionary:
	var total := 0
	for row in rows:
		total += int(row["delta"])
	return {
		"victory": victory, "reason": reason, "rank": rank, "ase_awarded": total, "ekwan_awarded": 0,
		"enemies_defeated": 3, "echoes_survived": 3 if victory else 0, "round_ended": 6,
		"reward_breakdown": rows, "ledger_seen": seen, "actors": _actors(),
		"emotion_summary": [
			{ "echo_id": "e1", "name": "Ama", "pre_emotional_status": "grounded", "post_emotional_status": "radiant", "direction": "lift" },
			{ "echo_id": "e2", "name": "Kofi", "pre_emotional_status": "grounded", "post_emotional_status": "uncertain", "direction": "fall" },
			{ "echo_id": "e3", "name": "Esi", "pre_emotional_status": "grounded", "post_emotional_status": "grounded", "direction": "steady" },
		],
	}


func _payout_snap(data: Dictionary) -> Dictionary:
	var actions := { "cta.continue": { "type": "flow.go_state", "slot": "cta.continue", "label": "To Sanctum" } }
	return { "type": "flow.resolve", "meta": { "t": 2 }, "data": data, "actions": actions }


## A mid-stage win pays nothing and has no rows: the Direction E card. Three Echoes, all alive.
func _payout_midstage_win() -> Dictionary:
	var data := _payout_data(true, "relic_secured", "A", [], true)
	data["pace_state"] = "partial"
	return _payout_snap(data)


## The same card with every line present: a shaken Echo, an overcome objective, intel, a whole Thread.
func _payout_midstage_event() -> Dictionary:
	var snap := _payout_midstage_win()
	snap["data"]["emotion_summary"][1]["direction"] = "fall"
	snap["data"]["intel_gained"] = 1
	snap["data"]["thread_whole"] = true
	snap["data"]["objective_overcome"] = { "index": 1, "type": "recover", "label": "A lost keepsake is recovered." }
	return snap


func _payout_stage_end(seen: bool) -> Dictionary:
	var snap := _payout_midstage_win()
	var stage_rows := [
		_row("Base objectives", 90, "objectives_overcome", { "overcome": 2, "total": 3, "realm_scale": 1.0 }),
		_row("Redo penalty", -58, "replay", { "factor": 0.35 }),
		_row("Echoes home", 4, "echoes_alive", { "alive": 2, "started": 3, "lost": ["Kofi"], "cap": 10, "replay": true }),
		_row("Settled when you left", 0, "settled_on_leave", { "settled_ase": 20, "settled_ekwan": 3 }),
	]
	snap["data"]["ledger_seen"] = seen
	snap["data"]["echoes_survived"] = 2
	snap["data"]["stage_payout_rows"] = stage_rows
	snap["data"]["stage_payout_ase"] = 16
	snap["data"]["stage_payout_ekwan"] = 4
	snap["actions"]["cta.next_stage"] = { "type": "flow.complete_stage", "slot": "cta.next_stage", "label": "Continue" }
	return snap


func _payout_stage_all_home() -> Dictionary:
	var snap := _payout_stage_end(true)
	var rows: Array = snap["data"]["stage_payout_rows"]
	rows[2] = _row("Echoes home", 6, "echoes_alive", { "alive": 3, "started": 3, "lost": [], "cap": 10, "replay": false })
	snap["data"]["echoes_survived"] = 3
	return snap


## Yaw died in an earlier fight: params.lost names him, no row of this fight carries him.
func _payout_stage_earlier_death() -> Dictionary:
	var snap := _payout_stage_end(true)
	var rows: Array = snap["data"]["stage_payout_rows"]
	rows[2] = _row("Echoes home", 6, "echoes_alive", { "alive": 3, "started": 4, "lost": ["Yaw"], "cap": 10, "replay": false })
	snap["data"]["echoes_survived"] = 3
	return snap


func _payout_repeat_defeat() -> Dictionary:
	return _payout_snap(_payout_data(false, "all_echoes_dead", "F", [_row("Repeat defeat", 0, "repeat_defeat")], false))


func _payout_defeat() -> Dictionary:
	var rows := [
		_row("Base objectives", 40, "defeat_consolation", { "part": "base" }),
		_row("Defeat penalty", -30, "defeat_consolation", { "part": "penalty" }),
		_row("Redo penalty", -1, "replay", { "factor": 0.9 }),
	]
	return _payout_snap(_payout_data(false, "all_echoes_dead", "F", rows, false))


func _payout_retreat_zero() -> Dictionary:
	var data := _payout_data(false, "", "F", [_row("Nothing overcome yet", 0, "nothing_overcome_yet")], false)
	data["run_type"] = "scout_return"
	data["intel_count"] = 0
	data["actors"] = _actors()
	return _payout_snap(data)


## The standoff card, built by the real producer so the fixture follows the contract.
func _standoff_card(count: int, can_sanctum: bool, cause: String, froze: Array, calmed: Array, fight_returns: bool = true) -> Dictionary:
	return VentureResolveSnapshotBuilder.build_standoff_snapshot({ "standoff_count": count, "can_go_sanctum": can_sanctum,
		"cause": cause, "froze_names": froze, "calmed_names": calmed, "fight_returns": fight_returns }, 3)


## A quiet fight: the round snapshot with stall_level (and the Echo that froze at level 2).
func _combat_stall(level: int, froze_name: String) -> Dictionary:
	var snap := _combat(11, { "type": "combat" })
	snap["data"]["stall_level"] = level
	snap["data"]["stall_froze_name"] = froze_name
	return snap


func _preview(ase: int, ekwan: int) -> Dictionary:
	return { "ase": ase, "ekwan": ekwan, "overcome": 1, "total": 3, "nothing_new": ase + ekwan == 0,
		"gathered": { "ase": ase, "ekwan": ekwan, "rows": [], "has_fight_rows": ase > 0, "has_found_rows": false } }


## A mid-path fight win: the mid-stage card plus the one encounter_gathered row.
func _payout_fight_won_packs() -> Dictionary:
	var snap := _payout_midstage_win()
	snap["data"]["reward_breakdown"] = [_row("Fight won", 6, "encounter_gathered", { "kind": "combat", "gathered_ase": 6 })]
	snap["data"]["ase_awarded"] = 0
	snap["data"]["ledger_seen"] = false
	return snap


func _found_money_card() -> Dictionary:
	var snap := VentureResolveSnapshotBuilder.build_situation_resolve_snapshot({ "type": "money" }, "A small purse lay in the grass.", [], [], 12, 2)
	snap["data"]["actors"] = _actors()
	return snap


func _payout_defeat_packs_lost() -> Dictionary:
	var snap := _payout_defeat()
	snap["data"]["reward_breakdown"].append(_row("Packs lost", 0, "packs_lost", { "lost_ase": 12, "lost_ekwan": 0 }))
	return snap


func _refused(inv: Dictionary, action: String, reason: String) -> Dictionary:
	var copy := inv.duplicate(true)
	copy["refused"] = { "action": action, "reason": reason }
	return copy


func _items_card(snap: Dictionary, items: Dictionary) -> Dictionary:
	snap["data"]["items"] = items
	return snap


func _defeat_items() -> Dictionary:
	var snap := _payout_defeat()
	var lost: Array = []
	for r in InventoryUIFixtures.items_block()["kept"] + InventoryUIFixtures.items_block()["lost"]:
		var row: Dictionary = (r as Dictionary).duplicate()
		row["reason_key"] = "defeat"
		lost.append(row)
	snap["data"]["reward_breakdown"].append(_row("Packs lost", 0, "packs_lost", { "lost_ase": 0, "lost_ekwan": 0, "items": lost }))
	return snap


## The confirmation opens before the action. `failed` builds the failed-escape display instead.
func _return_home_modal(carry: Dictionary, failed: bool = false) -> Dictionary:
	if failed:
		return { "_modal": { "id": &"realm.return_home", "payload": {
			"result": { "success": false, "message": "It was not possible to escape at the moment. Move on, we can try again later." } } } }
	return { "_modal": { "id": &"realm.return_home", "payload": {
		"confirm": true, "action": { "type": "stage.return_home" }, "carry": carry } } }


## The card after a return: the outcome in words, then the amounts. The ledger row has no label here.
func _return_card(outcome: String, ase: int, ekwan: int) -> Dictionary:
	var data := _payout_data(false, "", "F", [_row("Settled when you left", ase, "settle_" + outcome)], true)
	data["run_type"] = "scout_return"
	data["intel_count"] = 2
	data["settle_outcome"] = outcome
	data["ase_awarded"] = ase
	data["ekwan_awarded"] = ekwan
	data["actors"] = _actors()
	return _payout_snap(data)


## Ekwan above 0 and no other row: the ledger that opens holds only the total and the Ekwan line.
func _return_card_ekwan_only() -> Dictionary:
	var snap := _return_card("some", 0, 5)
	snap["data"]["ledger_seen"] = false
	return snap


## Left with nothing completed: the core still sends settle_outcome "nothing_new"; the card shows the row only.
func _return_card_empty_leave() -> Dictionary:
	var snap := _return_card("nothing_new", 0, 0)
	snap["data"]["reward_breakdown"] = [_row("Nothing overcome yet", 0, "nothing_overcome_yet", { "overcome": 0, "total": 3 })]
	return snap


## The card after a combat retreat: words only and one button.
func _retreat_card(can_reenter: bool) -> Dictionary:
	return { "type": "flow.resolve", "meta": { "t": 1 }, "actions": { "cta.continue": {
		"type": "stage.retreat_return", "label": "Leave", "slot": "cta.continue" } },
		"data": { "run_type": "retreat_return", "surface": "retreat_return", "retreat_outcome": "pulled_back", "can_reenter": can_reenter } }


## A pre-combat snapshot: the shell shows the pre-battle modal with the retreat button.
func _prebattle(extra: Dictionary) -> Dictionary:
	var snap := _combat(1, { "type": "combat" })
	var actors: Array = _actors()
	for a in actors:
		if a["faction"] == "echo":
			a["emotional_status"] = "grounded"
	snap["data"]["actors"] = actors
	snap["data"]["round_phase"] = "pre_combat"
	snap["data"]["retreat_eligible"] = true
	snap["data"]["retreat_ase_cost"] = 10
	snap["data"]["retreat_affordable"] = true
	snap["data"].merge(extra, true)
	snap["actions"] = {
		"cta.combat_init": { "type": "combat.init", "slot": "cta.combat_init", "label": "Start Combat" },
		"cta.retreat": { "type": "encounter.retreat", "slot": "cta.retreat", "ase_cost": 10 } }
	return snap
