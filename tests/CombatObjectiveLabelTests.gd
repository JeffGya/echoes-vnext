extends RefCounted
class_name CombatObjectiveLabelTests

## Confirms the pre-battle modal label (_format_objective_label) and the live
## ObjectiveBanner's static instruction text (_objective_instruction_text, the shared
## source both surfaces call) cannot diverge — the divergence this test exists to catch
## already shipped unnoticed once.

const CombatScene := preload("res://ui/screens/combat/CombatBoardScreen.tscn")
const RealmScene := preload("res://ui/shells/RealmShell.tscn")
const PursueExitCue := preload("res://ui/screens/combat/CombatPursueExitCue.gd")


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("combat_ui/objective_instruction_text_combat", Callable(CombatObjectiveLabelTests, "_t_instruction_combat"))
	runner.register_test("combat_ui/objective_instruction_text_purify_shrine", Callable(CombatObjectiveLabelTests, "_t_instruction_purify_shrine"))
	runner.register_test("combat_ui/objective_instruction_text_pursue", Callable(CombatObjectiveLabelTests, "_t_instruction_pursue"))
	runner.register_test("combat_ui/objective_instruction_text_recover", Callable(CombatObjectiveLabelTests, "_t_instruction_recover"))
	runner.register_test("combat_ui/objective_instruction_text_endure", Callable(CombatObjectiveLabelTests, "_t_instruction_endure"))
	runner.register_test("combat_ui/objective_instruction_text_protect_with_name", Callable(CombatObjectiveLabelTests, "_t_instruction_protect_with_name"))
	runner.register_test("combat_ui/objective_instruction_text_protect_fallback", Callable(CombatObjectiveLabelTests, "_t_instruction_protect_fallback"))
	runner.register_test("combat_ui/objective_instruction_text_guide_spirit_escort_with_name", Callable(CombatObjectiveLabelTests, "_t_instruction_guide_spirit_escort_with_name"))
	runner.register_test("combat_ui/objective_instruction_text_guide_spirit_protect_with_name", Callable(CombatObjectiveLabelTests, "_t_instruction_guide_spirit_protect_with_name"))
	runner.register_test("combat_ui/objective_instruction_text_guide_spirit_fallback", Callable(CombatObjectiveLabelTests, "_t_instruction_guide_spirit_fallback"))
	runner.register_test("combat_ui/format_objective_label_matches_shared_text_all_modes", Callable(CombatObjectiveLabelTests, "_t_format_label_matches_shared_text_all_modes"))
	runner.register_test("combat_ui/pursue_warning_matches_escape_area", Callable(CombatObjectiveLabelTests, "_t_pursue_warning_matches_escape_area"))
	runner.register_test("combat_ui/pursue_warning_fallbacks", Callable(CombatObjectiveLabelTests, "_t_pursue_warning_fallbacks"))
	runner.register_test("combat_ui/pursue_rounds_left_matches_playable_rounds", Callable(CombatObjectiveLabelTests, "_t_pursue_rounds_left"))
	runner.register_test("combat_ui/pursue_exit_follows_camera_and_clears", Callable(CombatObjectiveLabelTests, "_t_pursue_exit_camera"))
	runner.register_test("combat_ui/pursue_exit_clears_on_resolve", Callable(CombatObjectiveLabelTests, "_t_pursue_exit_resolve"))
	runner.register_test("combat_ui/start_marks_drawn_and_gone", Callable(CombatObjectiveLabelTests, "_t_start_marks_drawn_and_gone"))
	runner.register_test("combat_ui/start_marks_end_with_round_one_and_the_last_arrival", Callable(CombatObjectiveLabelTests, "_t_start_marks_lifetime"))


static func _check(actual: String, expected: String, label: String) -> Dictionary:
	if actual != expected:
		return { "ok": false, "error": "%s: expected \"%s\", got \"%s\"" % [label, expected, actual] }
	return { "ok": true }


static func _t_pursue_warning_matches_escape_area() -> Dictionary:
	var wide := { "w": 72, "h": 18 }
	var tall := { "w": 5, "h": 12 }
	var square := { "w": 10, "h": 10 }
	var right := _exit_area("right", 70, 5)
	var bottom := _exit_area("bottom", 2, 10)
	var left := _exit_area("left", 0, 4)
	var top := _exit_area("top", 3, 0)
	# Bounds, extraction area, column, row and expected geometric distance.
	var cases := [
		[wide, right, 60, 0, 10], [wide, right, 0, 5, 70], [wide, right, 71, 0, 5],
		[wide, right, 69, 5, 1], [wide, right, 70, 5, 0], [wide, right, 71, 6, 0],
		[tall, bottom, 0, 4, 6], [tall, bottom, 2, 0, 10],
		[tall, bottom, 2, 9, 1], [tall, bottom, 2, 10, 0], [tall, bottom, 2, 11, 0],
		[square, left, 0, 1, 3], [square, left, 9, 4, 8],
		[square, left, 2, 4, 1], [square, left, 1, 4, 0], [square, left, 0, 5, 0],
		[square, top, 3, 9, 8], [square, top, 3, 2, 1],
		[square, top, 3, 1, 0], [square, top, 4, 0, 0],
	]
	var mounted := PaceUITests._mount(CombatScene)
	var screen := mounted[1] as CombatBoardScreen
	for entry: Array in cases:
		var error := _pursue_warning_error(screen, entry[0], entry[1], { "col": entry[2], "row": entry[3] }, entry[4])
		if not error.is_empty():
			mounted[0].free()
			return { "ok": false, "error": "%s: %s" % [str(entry), error] }
	mounted[0].free()
	return { "ok": true }


static func _t_pursue_warning_fallbacks() -> Dictionary:
	var mounted := PaceUITests._mount(CombatScene)
	var screen := mounted[1] as CombatBoardScreen
	var grid := { "board_cols": 6, "board_rows": 14 }
	var known_exit := { "col": 2, "row": 12 }
	var area := _exit_area("bottom", 2, 12)
	var cases := [
		["configured pad", area, known_exit, 0, true, false],
		["missing quarry", area, known_exit, -1, false, false],
		["dead quarry", area, known_exit, -1, true, true],
		["missing position", area, {}, -1, true, false],
		["missing board and exit", {}, known_exit, -1, true, false],
	]
	for entry: Array in cases:
		var error := _pursue_warning_error(screen, {}, entry[1], entry[2], entry[3], grid, entry[4], entry[5])
		if not error.is_empty():
			mounted[0].free()
			return { "ok": false, "error": "%s: %s" % [entry[0], error] }
	mounted[0].free()
	return { "ok": true }


static func _pursue_warning_error(
	screen: CombatBoardScreen, bounds: Dictionary, area: Dictionary, position: Dictionary, expected_distance: int,
	grid: Dictionary = {}, has_quarry: bool = true, quarry_dead: bool = false
) -> String:
	var terrain := { "bounds": bounds } if not bounds.is_empty() else {}
	var ctx := _pursue_context(terrain, position, grid, has_quarry, quarry_dead)
	var encounter := ctx.encounter_ctx
	var quarry: Dictionary = encounter.actors[1] if has_quarry else {}
	var logger := StructuredLogger.new()
	logger.set_level("off")
	encounter.pursue_exit = area
	CombatRoundObjectiveService.new(ctx, ctx.config_service, logger).apply_pursue_quarry_escape(quarry, encounter, 1)
	var snapshot := EncounterSnapshotBuilder.build_round_snapshot(ctx, 1)
	screen.set_snapshot(snapshot)
	var distance: int = snapshot["data"]["objective_state"]["quarry_distance_to_exit"]
	if distance != expected_distance:
		return "exit distance was %d, expected %d" % [distance, expected_distance]
	var cue := screen.get_node("%PursueExitCue") as PursueExitCue
	if cue.visible != (expected_distance >= 0) or cue.floor_ink.visible != cue.visible:
		return "exit label and floor have the wrong visibility"
	if expected_distance >= 0:
		if snapshot["data"]["objective_state"]["quarry_exit"] != area:
			return "snapshot did not mark the expected exit area"
		if cue._tiles.size() != 4:
			return "marked %d tiles, expected 4" % cue._tiles.size()
		for cell: Dictionary in area["cells"]:
			if not cue._tiles.has(cue.board.map_to_local(Vector2i(cell["col"], cell["row"]))):
				return "floor missed an exit tile"
		if cue._near != (expected_distance == 1):
			return "the one-tile warning did not match the quarry distance"
	var progress := (screen.get_node("%ProgressLabel") as Label).text
	if progress != "0 of 3 rounds held  ·  8 rounds left":
		return "first active round showed '%s'" % progress
	var instruction := screen.get_node("%PursueInstruction") as Label
	if not instruction.visible or instruction.text != "Keep an Echo beside it each round.":
		return "containment instruction was missing"
	var expected_escape := expected_distance == 0
	if bool(encounter.combat_state["quarry_escaped"]) != expected_escape:
		return "the quarry's turn escape decision disagreed with the warning"
	var result := CombatState.check_end_condition(encounter.actors, encounter.resolution_mode, encounter.combat_state)
	if (str(result["reason"]) == "quarry_escaped") != expected_escape:
		return "the combat result disagreed with the escape decision"
	return ""


static func _exit_area(edge: String, col: int, row: int) -> Dictionary:
	return { "edge": edge, "cells": [
		{ "col": col, "row": row }, { "col": col, "row": row + 1 },
		{ "col": col + 1, "row": row }, { "col": col + 1, "row": row + 1 },
	] }


static func _pursue_context(
	terrain: Dictionary, position: Dictionary, grid: Dictionary = {},
	has_quarry: bool = true, quarry_dead: bool = false
) -> FlowContext:
	var ctx := FlowContext.new()
	ctx.config_service = ConfigService.new()
	ctx.config_service._balance = { "data": { "grid": grid, "combat": { "retreat_ase_cost": 10 } } }
	var encounter := EncounterContext.new()
	ctx.encounter_ctx = encounter
	encounter.encounter_id = "test_pursue_warning"
	encounter.resolution_mode = EncounterResolutionModes.PURSUE
	encounter.terrain = terrain
	encounter.actors = [{ "id": "echo", "name": "Echo", "faction": "echo", "grid_pos": { "col": 2, "row": 2 } }]
	if has_quarry:
		var quarry := { "id": "quarry", "name": "Quarry", "faction": "enemy", "is_quarry": true, "is_dead": quarry_dead }
		if not position.is_empty():
			quarry["grid_pos"] = position
		encounter.actors.append(quarry)
	encounter.objective_params = { "window_turns": 8, "contain_rounds": 3 }
	encounter.combat_state = {
		"objective": EncounterResolutionModes.PURSUE, "round_phase": "in_round", "round_counter": 1,
		"quarry_escaped": false, "objective_params": encounter.objective_params,
	}
	return ctx


static func _t_pursue_rounds_left() -> Dictionary:
	var mounted := PaceUITests._mount(CombatScene)
	var screen := mounted[1] as CombatBoardScreen
	var ctx := _pursue_context({ "bounds": { "w": 6, "h": 9 } }, { "col": 2, "row": 2 })
	var encounter := ctx.encounter_ctx
	encounter.pursue_exit = _exit_area("bottom", 2, 7)
	var state := encounter.combat_state
	var error := ""
	var cases := [
		[false, "idle", 0, false, 8, "0 of 3 rounds held  ·  8 rounds left"],
		[true, "in_round", 5, false, 4, "1 of 3 rounds held  ·  4 rounds left"],
		[true, "idle", 7, false, 1, "1 of 3 rounds held  ·  Last round"],
		[true, "in_round", 8, false, 1, "1 of 3 rounds held  ·  Last round"],
		[true, "idle", 8, true, 0, "1 of 3 rounds held"],
	]
	for entry: Array in cases:
		state["round_phase"] = entry[1]
		state["round_counter"] = entry[2]
		state["combat_over"] = entry[3]
		state["contain_counter"] = 1
		encounter.combat_state = state if entry[0] else {}
		var snapshot := EncounterSnapshotBuilder.build_round_snapshot(ctx, 1)
		screen.set_snapshot(snapshot)
		var shown := (screen.get_node("%ProgressLabel") as Label).text
		if int(snapshot["data"]["objective_state"].get("pursue_rounds_left", -1)) != entry[4] or shown != entry[5]:
			error = "%s showed '%s', expected '%s'" % [entry.slice(0, 4), shown, entry[5]]
			break
		if (screen.get_node("%PursueExitCue") as Control).visible == bool(entry[3]):
			error = "exit label has the wrong visibility for the combat phase"
			break
	mounted[0].free()
	return { "ok": error.is_empty(), "error": error }


static func _t_pursue_exit_camera() -> Dictionary:
	var mounted := PaceUITests._mount(CombatScene)
	var screen := mounted[1] as CombatBoardScreen
	var cue := screen.get_node("%PursueExitCue") as PursueExitCue
	var normal_style := cue.get_theme_stylebox("panel")
	var terrain := {
		"bounds": { "w": 7, "h": 24 },
		"plateaus": [{ "cells": [[2, 2], [3, 3], [3, 21], [3, 22], [3, 23], [4, 22], [4, 23]] }],
	}
	var ctx := _pursue_context(terrain, { "col": 3, "row": 21 })
	ctx.encounter_ctx.pursue_exit = _exit_area("bottom", 3, 22)
	var snapshot := EncounterSnapshotBuilder.build_round_snapshot(ctx, 1)
	screen.set_snapshot(snapshot)
	var label := cue.get_node("ExitLabel") as Label
	var camera := screen.camera
	camera.zoom = Vector2.ONE
	camera.position = cue.board.to_global(cue.board.map_to_local(Vector2i(3, 22)))
	camera.force_update_scroll()
	cue._process(0)
	var error := ""
	if label.text != "Exit  ·  Quarry 1 tile away":
		error = "near exit label showed '%s'" % label.text
	elif cue.near_style == null or cue.get_theme_stylebox("panel") != cue.near_style:
		error = "the exit did not use the scene-authored near style"
	elif label.mouse_filter != Control.MOUSE_FILTER_IGNORE or cue.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		error = "exit label blocked input"
	elif cue._tiles.size() != 4 or cue._threshold.size() != 4:
		error = "floor marked a void tile or missed an accessible entrance"
	else:
		camera.position = cue.board.to_global(cue.board.map_to_local(Vector2i(2, 2)))
		camera.force_update_scroll()
		cue._process(0)
		if not label.text.ends_with("  Exit") or label.text.begins_with("Exit") or not screen.get_rect().encloses(cue.get_rect()):
			error = "offscreen exit did not show a direction in the viewport"
		elif cue.get_theme_stylebox("panel") != normal_style:
			error = "the offscreen exit did not restore the normal style"
		snapshot["data"]["objective_state"] = { "type": "combat" }
		screen.set_snapshot(snapshot)
		if cue.visible or cue.floor_ink.visible or (screen.get_node("%PursueInstruction") as Label).visible:
			error = "PURSUE presentation carried over into another objective"
	mounted[0].free()
	return { "ok": error.is_empty(), "error": error }


static func _t_pursue_exit_resolve() -> Dictionary:
	var mounted := PaceUITests._mount(RealmScene)
	var realm := mounted[1] as RealmShell
	var ctx := _pursue_context({ "bounds": { "w": 6, "h": 9 } }, { "col": 2, "row": 6 })
	ctx.encounter_ctx.pursue_exit = _exit_area("bottom", 2, 7)
	realm.set_snapshot(EncounterSnapshotBuilder.build_round_snapshot(ctx, 1))
	var combat := realm.get("_active_overlay") as CombatBoardScreen
	var cue := combat.get_node("%PursueExitCue") as PursueExitCue
	var was_visible := cue.visible and cue.floor_ink.visible
	realm.set_snapshot({ "type": "flow.resolve", "data": {}, "actions": {} })
	var cleared := not cue.visible and not cue.floor_ink.visible and not cue.is_processing()
	mounted[0].free()
	return { "ok": was_visible and cleared, "error": "exit cue should clear when Resolve opens over the combat board" }


static func _t_start_marks_drawn_and_gone() -> Dictionary:
	var mounted := PaceUITests._mount(CombatScene)
	var screen := mounted[1] as CombatBoardScreen
	var marks := screen.get_node("%StartMarksFloor") as CombatStartMarks
	var board := screen.get_node("%Board") as TileMapLayer
	var data := {
		"party": [{ "col": 0, "row": 1 }],
		"enemy": [{ "cells": [{ "col": 5, "row": 1 }], "post": { "col": 5, "row": 1 } }],
		"arrival": [{ "col": 5, "row": 2 }], "style": "courage",
	}
	marks.present(board, data)
	var drawn: bool = marks.party_cells().size() == 1 and marks.enemy_cells().size() == 1 \
		and marks.arrival_cells() == [Vector2i(5, 2)]
	# Art of any size may fill the post slot.
	marks.post_texture = ImageTexture.create_from_image(Image.create_empty(20, 90, false, Image.FORMAT_RGBA8))
	marks.clear()
	marks.present(board, data)
	var with_art: bool = marks.enemy_cells().size() == 1
	marks.present(board, {})
	var gone: bool = marks.party_cells().is_empty() and marks.enemy_cells().is_empty() and marks.arrival_cells().is_empty()
	mounted[0].free()
	return { "ok": drawn and with_art and gone, "error": "drawn %s, with art %s, gone %s" % [drawn, with_art, gone] }


static func _t_start_marks_lifetime() -> Dictionary:
	var ectx := EncounterContext.new()
	ectx.resolution_mode = EncounterResolutionModes.COMBAT
	ectx.start_areas = {
		"party": [{ "col": 0, "row": 1 }],
		"enemy": [{ "cells": [{ "col": 5, "row": 1 }], "post": { "col": 5, "row": 1 } }],
	}
	var state := { "objective_params": {}, "round_counter": 1 }
	var build := func(round: int, phase: String) -> Dictionary:
		return EncounterSnapshotBuilder._build_start_marks(ectx, state, round, phase, false, "courage")
	var first: Dictionary = build.call(1, "actor_turn")
	var after: Dictionary = build.call(1, "round_end")
	ectx.resolution_mode = EncounterResolutionModes.ENDURE
	var endure: Dictionary = build.call(3, "actor_turn")
	state["all_waves_spawned"] = true
	var endure_done: Dictionary = build.call(3, "actor_turn")
	var ok: bool = first.get("party", []).size() == 1 and first.get("enemy", []).size() == 1 and after.is_empty() \
		and endure.get("party", []).is_empty() and endure.get("enemy", []).size() == 1 and endure_done.is_empty()
	return { "ok": ok, "error": "first %s, after %s, endure %s, endure done %s" % [first, after, endure, endure_done] }


static func _t_instruction_combat() -> Dictionary:
	return _check(
		CombatBoardScreen._objective_instruction_text("combat", {}),
		"Defeat all enemies",
		"combat"
	)


static func _t_instruction_purify_shrine() -> Dictionary:
	return _check(
		CombatBoardScreen._objective_instruction_text("purify_shrine", {}),
		"Purify the shrine",
		"purify_shrine"
	)


static func _t_instruction_pursue() -> Dictionary:
	return _check(
		CombatBoardScreen._objective_instruction_text("pursue", {}),
		"Contain the quarry",
		"pursue"
	)


static func _t_instruction_recover() -> Dictionary:
	return _check(
		CombatBoardScreen._objective_instruction_text("recover", {}),
		"Hold the relic ground",
		"recover"
	)


static func _t_instruction_endure() -> Dictionary:
	return _check(
		CombatBoardScreen._objective_instruction_text("endure", {}),
		"Survive the onslaught",
		"endure"
	)


static func _t_instruction_protect_with_name() -> Dictionary:
	return _check(
		CombatBoardScreen._objective_instruction_text("protect", { "entity_name": "Kwame" }),
		"Protect Kwame",
		"protect with name"
	)


static func _t_instruction_protect_fallback() -> Dictionary:
	return _check(
		CombatBoardScreen._objective_instruction_text("protect", { "entity_name": "" }),
		"Protect the totem",
		"protect fallback"
	)


static func _t_instruction_guide_spirit_escort_with_name() -> Dictionary:
	return _check(
		CombatBoardScreen._objective_instruction_text("guide_spirit", {
			"guide_mode": "escort",
			"spirit_name": "Ama",
		}),
		"Guide Ama to safety",
		"guide_spirit escort with name"
	)


static func _t_instruction_guide_spirit_protect_with_name() -> Dictionary:
	return _check(
		CombatBoardScreen._objective_instruction_text("guide_spirit", {
			"guide_mode": "protect",
			"spirit_name": "Ama",
		}),
		"Keep Ama calm",
		"guide_spirit protect with name"
	)


static func _t_instruction_guide_spirit_fallback() -> Dictionary:
	var escort_result := _check(
		CombatBoardScreen._objective_instruction_text("guide_spirit", {
			"guide_mode": "escort",
			"spirit_name": "",
		}),
		"Guide the spirit to safety",
		"guide_spirit escort fallback"
	)
	if not bool(escort_result.get("ok", false)):
		return escort_result
	return _check(
		CombatBoardScreen._objective_instruction_text("guide_spirit", {
			"guide_mode": "protect",
			"spirit_name": "",
		}),
		"Keep the spirit calm",
		"guide_spirit protect fallback"
	)


## The strongest form of the divergence guard: _format_objective_label (the pre-battle
## modal's builder) must equal _objective_instruction_text (the source the live banner
## also calls) for every mode, including the name/fallback branches. Since both are pure
## static string logic with no Node/scene access, this runs headless with no scene tree.
static func _t_format_label_matches_shared_text_all_modes() -> Dictionary:
	var cases: Array[Dictionary] = [
		{ "type": "combat" },
		{ "type": "purify_shrine" },
		{ "type": "pursue" },
		{ "type": "recover" },
		{ "type": "endure" },
		{ "type": "protect", "entity_name": "Kwame" },
		{ "type": "protect", "entity_name": "" },
		{ "type": "guide_spirit", "guide_mode": "escort", "spirit_name": "Ama" },
		{ "type": "guide_spirit", "guide_mode": "protect", "spirit_name": "Ama" },
		{ "type": "guide_spirit", "guide_mode": "escort", "spirit_name": "" },
		{ "type": "guide_spirit", "guide_mode": "protect", "spirit_name": "" },
	]

	for obj_state in cases:
		var obj_type: String = str(obj_state.get("type", ""))
		var modal_text: String = CombatBoardScreen._format_objective_label(obj_state)
		var shared_text: String = CombatBoardScreen._objective_instruction_text(obj_type, obj_state)
		if modal_text != shared_text:
			return {
				"ok": false,
				"error": "Divergence for %s: modal=\"%s\" shared=\"%s\"" % [obj_state, modal_text, shared_text],
			}

	return { "ok": true }
