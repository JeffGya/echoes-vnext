# res://tests/PathRulesTests.gd
# Balance core B (point 7): replay by choice, position, growth limit, one payment per enemy, retreat
# chance and the saved fight weight. Suite name: path_rules.

extends RefCounted
class_name PathRulesTests


static func register(runner: CoreTestRunner) -> void:
	for name in ["replay_positions", "storyweight_follows_position", "place_limit",
			"fixed_fight_pays_once", "replay_pays_less_than_new", "replay_thread_count",
			"retreat_chance", "fight_weight_saved", "finds_keep_list_place", "config_checked",
			"finished_card_asks", "replay_panel"]:
		runner.register_test("path_rules/" + name, Callable(PathRulesTests, "_t_" + name))


static func _config() -> ConfigService:
	var cfg := ConfigService.new()
	cfg.load_balance()
	cfg.load_realms()
	return cfg


static func _ctx() -> FlowContext:
	var ctx := FlowContext.new()
	ctx.config_service = _config()
	ctx.campaign_seed = CampaignSeed.new(4711)
	ctx.save_data = { "realms": {} }
	var logger := StructuredLogger.new()
	logger.set_level("warn")
	ctx.logger = logger
	return ctx


static func _data(ctx: FlowContext) -> Dictionary:
	return ctx.config_service.get_balance()["data"]


static func _result(problems: Array) -> Dictionary:
	return { "ok": problems.is_empty(), "error": "; ".join(problems) }


static func _complete(ctx: FlowContext, realm_id: String) -> void:
	var model: Dictionary = ctx.save_data["realms"][realm_id]
	model["status"] = RealmModel.STATUS_COMPLETED
	model["is_completed"] = true


## Enter, complete and read one run of realm.01.
static func _run(ctx: FlowContext, choice: String) -> Dictionary:
	var model: Dictionary = RealmService.get_or_create("realm.01", ctx, 1, {}, choice)
	_complete(ctx, "realm.01")
	return model


static func _t_replay_positions() -> Dictionary:
	var ctx := _ctx()
	var got: Array = []
	for choice in ["harder", "", "harder", "harder", "as_it_was", "harder"]:
		var model := _run(ctx, choice)
		got.append("%s:%d" % [RealmService.replay_mode(model), int(model["difficulty_position"])])
		# The save file turns every number into a float.
		ctx.save_data = JSON.parse_string(JSON.stringify(ctx.save_data))
	var want := [":1", "as_it_was:1", "harder:2", "harder:3", "as_it_was:1", "harder:4"]
	return _result([] if got == want else ["positions %s, expected %s" % [str(got), str(want)]])


static func _t_storyweight_follows_position() -> Dictionary:
	var ctx := _ctx()
	var prog: Dictionary = _data(ctx)["progression"]
	var rate := float(prog["realm_xp_multiplier_per_realm"])
	var m: Array = []
	# run_index says "third Realm started"; the played position is 1.
	ctx.save_data["realms"]["realm.01"] = { "run_index": 2, "difficulty_position": 1, "run_count": 0 }
	if not is_equal_approx(ProgressionService.get_realm_xp_multiplier("realm.01", ctx.save_data, prog, 0.6), 1.0):
		m.append("position 1 must give factor 1.0")
	ctx.save_data["realms"]["realm.01"] = { "run_index": 0, "difficulty_position": 3, "run_count": 1, "replay_mode": "harder" }
	if not is_equal_approx(ProgressionService.get_realm_xp_multiplier("realm.01", ctx.save_data, prog, 0.6), 1.0 + 2.0 * rate):
		m.append("harder at position 3 must give the full factor of position 3")
	ctx.save_data["realms"]["realm.01"]["replay_mode"] = "as_it_was"
	if not is_equal_approx(ProgressionService.get_realm_xp_multiplier("realm.01", ctx.save_data, prog, 0.6), (1.0 + 2.0 * rate) * 0.6):
		m.append("as it was must take the storyweight factor")
	return _result(m)


static func _t_place_limit() -> Dictionary:
	var ctx := _ctx()
	var data := _data(ctx)
	var replay: Dictionary = data["replay"]
	var m: Array = []
	var model := { "run_count": 1, "replay_mode": "as_it_was", "difficulty_position": 3, "stage_count": 3 }
	# Position 3, first path: level 4 = Standing 2.0 (three levels are one Standing).
	var place := StoryweightRules.place_standing(model, {}, 0, data)
	if not is_equal_approx(place, 2.0):
		m.append("place standing %s, expected 2.0" % str(place))
	for c in [[1, 1.0], [2, 1.0], [3, 0.5], [4, 0.0]]:
		if not is_equal_approx(StoryweightRules.place_share(c[0], place, replay), c[1]):
			m.append("Standing %d must take %s" % [c[0], str(c[1])])
	for free in [{ "run_count": 0 }, { "run_count": 1, "replay_mode": "harder" }]:
		var other: Dictionary = model.duplicate()
		other.merge(free, true)
		if StoryweightRules.place_standing(other, {}, 0, data) >= 0.0:
			m.append("%s must have no limit" % str(free))
	# The award of a cleared path.
	var roster: Array = []
	for rank in [2, 3, 4]:
		roster.append({ "id": "e%d" % rank, "rank": rank, "level": 1, "xp_total": 0 })
	var save := { "sanctum": { "roster": roster, "active_party_ids": ["e2", "e3", "e4"] } }
	ProgressionService.award_post_combat_xp(save, {}, true, false, data["progression"], {}, null, 1, 1.0, true, place, replay)
	var paid: Array = roster.map(func(e: Dictionary) -> int: return int(e["xp_total"]))
	if not (paid[0] > 0 and paid[1] > 0 and paid[1] < paid[0] and paid[2] == 0):
		m.append("path clear paid %s to Standing 2, 3 and 4" % str(paid))
	return _result(m)


static func _t_fixed_fight_pays_once() -> Dictionary:
	var ctx := _ctx()
	ctx.realm_id = "realm.01"
	ctx.stage_id = "stage.0"
	ctx.encounter_id = "realm.01.stage.0.sit.2"
	ctx.save_data["realms"]["realm.01"] = { "stages": [ { "index": 0 } ] }
	var ledger := ContributionLedgerService.new(ctx, ctx.logger)
	var m: Array = []
	if not ledger._take_first_payment("enemy_0"):
		m.append("the first defeat of an enemy must pay")
	ctx.save_data = JSON.parse_string(JSON.stringify(ctx.save_data))
	if ledger._take_first_payment("enemy_0"):
		m.append("the same enemy in a later try must not pay")
	if not ledger._take_first_payment("enemy_1"):
		m.append("another enemy of the same fight must pay")
	ctx.encounter_id = "realm.01.stage.0.sit.3"
	if not ledger._take_first_payment("enemy_0"):
		m.append("another fight must pay")
	return _result(m)


static func _t_replay_pays_less_than_new() -> Dictionary:
	var ctx := _ctx()
	var data := _data(ctx)
	var m: Array = []
	var old_factor := RewardCalc.replay_factor(1, data["rewards"], null, 0, RealmService.REPLAY_AS_IT_WAS, 0.7)
	if old_factor >= 1.0 or float(data["replay"]["storyweight_factor"]) >= 1.0:
		m.append("as it was must pay less Ase, Ekwan and Storyweight than a new Realm")
	if ConfigService.get_replay_harder_factor(ctx.config_service) <= old_factor:
		m.append("harder must pay more than as it was")
	return _result(m)


static func _t_replay_thread_count() -> Dictionary:
	var ctx := _ctx()
	var cfg: Dictionary = _data(ctx)["threads"]
	var segments: Array = [ { "stage_index": 0, "quality_tier": "clean" } ]
	var counts: Array = []
	for mode in ["as_it_was", "harder"]:
		var save := { "sanctum": {}, "realms": { "realm.01": { "virtue": "courage", "run_count": 1,
			"replay_mode": mode, "realm_recovery_segments": segments } } }
		counts.append(ThreadService.crystallize_threads("realm.01", save, cfg, 1, ctx.logger, 1).size())
	return _result([] if counts == [1, 3] else ["thread counts %s, expected [1, 3]" % str(counts)])


static func _unit(faction: String, speed: int, agi: int) -> Dictionary:
	return { "faction": faction, "stats": { "speed": speed, "agi": agi } }


static func _t_retreat_chance() -> Dictionary:
	var ctx := _ctx()
	var m: Array = []
	# [party speed, party agility, enemy speed, enemy agility, chance after the opening Realm]
	for c in [[7, 10, 7, 10, 50], [8, 11, 6, 8, 65], [5, 8, 11, 10, 35], [18, 20, 6, 8, 95]]:
		var actors := [_unit("echo", c[0], c[1]), _unit("enemy", c[2], c[3])]
		var got := int(RetreatService.chance_tier(actors, ctx.config_service, "realm.01").get("success_pct", -1))
		if got != c[4]:
			m.append("%s gave %d" % [str(c), got])
	var slow := [_unit("echo", 5, 10), _unit("enemy", 7, 10)]
	for realm_id in [RealmService.PROLOGUE_REALM_ID, ""]:
		if not RetreatService.chance_tier(slow, ctx.config_service, realm_id).is_empty():
			m.append("'%s' must keep the speed gate" % realm_id)
	return _result(m)


static func _t_fight_weight_saved() -> Dictionary:
	var stage := { "explore_map": { "situations": [ { "id": "sit.1", "weight": "light" }, { "id": "sit.11" } ] } }
	var m: Array = []
	if EncounterSetupService.situation_weight(stage, "realm.01.stage.0.sit.1") != "light":
		m.append("the saved weight of sit.1 was not read")
	if EncounterSetupService.situation_weight(stage, "realm.01.stage.0.sit.11") != "":
		m.append("sit.11 has no saved weight")
	return _result(m)


static func _t_finds_keep_list_place() -> Dictionary:
	var ctx := _ctx()
	var m: Array = []
	for c in [["realm.01", 1.0], ["realm.02", 1.25]]:
		ctx.realm_id = c[0]
		ctx.save_data["realms"] = { c[0]: { "status": RealmModel.STATUS_ACTIVE, "difficulty_position": 5 } }
		var got := ActiveStageService.get_finds_scale(ctx, ctx.config_service)
		if not is_equal_approx(got, float(c[1])):
			m.append("%s at position 5: finds scale %s, expected %s" % [c[0], str(got), str(c[1])])
	return _result(m)


static func _t_config_checked() -> Dictionary:
	var data := _data(_ctx())
	var m: Array = []
	if not ConfigValidator.validate_replay(data).is_empty() \
			or not ConfigValidator.validate_retreat_chance(data["combat"]["retreat_chance"]).is_empty():
		m.append("the shipped blocks must be valid")
	var bad: Dictionary = (data["replay"] as Dictionary).duplicate()
	bad.erase("harder_factor")
	if ConfigValidator.validate_replay({ "replay": bad }).is_empty():
		m.append("a missing harder_factor passed")
	var bad_retreat: Dictionary = (data["combat"]["retreat_chance"] as Dictionary).duplicate()
	bad_retreat["min_pct"] = 99
	if ConfigValidator.validate_retreat_chance(bad_retreat).is_empty():
		m.append("min_pct above max_pct passed")
	return _result(m)


const RealmScreenScene := preload("res://ui/screens/realm/RealmSelectScreen.tscn")
const PanelScene := preload("res://ui/overlays/realm/EngagementModal.tscn")


## A finished Realm card opens the panel, by mouse or keyboard. Other cards enter at once and take no focus.
static func _t_finished_card_asks() -> Dictionary:
	var mounted := StageStopUITests._mount(RealmScreenScene)
	var screen: Control = mounted[1]
	var sent: Array = []
	var asked: Array = []
	screen.connect("action_requested", func(a: Dictionary) -> void: sent.append(a))
	screen.connect("modal_requested", func(id: StringName, payload: Dictionary) -> void:
		asked.append([id, payload]))
	screen.call("set_snapshot", { "data": { "realms": [
		{ "id": "realm.01", "name": "One", "virtue": "courage", "status": "completed", "locked": false },
		{ "id": "realm.02", "name": "Two", "virtue": "wisdom", "status": "not_started", "locked": false },
	] }, "actions": {} })
	# The scene's placeholder card is still in the list, queued for deletion.
	var cards: Array = screen.find_child("RealmList", true, false).get_children().filter(
		func(c: Node) -> bool: return not c.is_queued_for_deletion())
	var m: Array = []
	if (cards[0] as Control).focus_mode != Control.FOCUS_ALL or (cards[1] as Control).focus_mode != Control.FOCUS_NONE:
		m.append("only the finished card takes the keyboard focus")
	var key := InputEventAction.new()
	key.action = "ui_accept"
	key.pressed = true
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	(cards[0] as Control).gui_input.emit(key)
	(cards[0] as Control).gui_input.emit(click)
	(cards[1] as Control).gui_input.emit(click)
	if asked.size() != 2 or asked[0][0] != &"realm.replay" or str(asked[0][1].get("replay_realm_id", "")) != "realm.01":
		m.append("panel requests: %s" % str(asked))
	if sent != [{ "type": "flow.select_realm", "realm_id": "realm.02" }]:
		m.append("actions: %s" % str(sent))
	mounted[0].free()
	return _result(m)


## The approved words, no choice focused at the start, each button's own choice, and Escape changes nothing.
static func _t_replay_panel() -> Dictionary:
	var mounted := StageStopUITests._mount(PanelScene)
	var panel := mounted[1] as EngagementModal
	var sent: Array = []
	var closed: Array = []
	panel.action_requested.connect(func(a: Dictionary) -> void: sent.append(a))
	panel.dismiss_requested.connect(func() -> void: closed.append(true))
	panel.present({ "replay_realm_id": "realm.01", "realm_name": "One",
		"layout": { "logical_size": Vector2(1280, 720) } })
	StageStopUITests._settle_layout(panel)
	var m: Array = []
	var row := panel.find_child("ButtonRow", true, false) as TwoChoiceButtons
	var words: Array = []
	for button in [row.secondary_button(), row.primary_button()]:
		words.append((button.find_child("Title", true, false) as Label).text)
		words.append((button.find_child("Subtitle", true, false) as Label).text)
	if words != ["As it was", "1 Thread · Fewer rewards", "Harder", "Up to 3 Threads"]:
		m.append("words: %s" % str(words))
	if row.primary_button().theme_type_variation != row.secondary_button().theme_type_variation:
		m.append("one choice has its own look")
	if panel.focus_mode != Control.FOCUS_ALL:
		m.append("the card must hold the first focus")
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	panel._input(escape)
	if closed.size() != 1 or not sent.is_empty():
		m.append("Escape must close and send nothing")
	row.secondary_button().pressed.emit()
	row.primary_button().pressed.emit()
	var modes: Array = sent.map(func(a: Dictionary) -> String: return str(a.get("replay_mode", "")))
	if modes != ["as_it_was", "harder"]:
		m.append("modes: %s" % str(modes))
	mounted[0].free()
	return _result(m)
