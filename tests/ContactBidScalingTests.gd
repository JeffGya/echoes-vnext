# res://tests/ContactBidScalingTests.gd
# V2-DIRECTIVE-002 S4b: contact bids scale by Judgment and fear through ONE bid function.
# Names start with `conversation_repair/` so the filter `tests conversation_repair` runs them.

extends RefCounted
class_name ContactBidScalingTests

const ContactModelScript := preload("res://core/realms/ContactModel.gd")
const SCOUT := "directive.scout_carefully"
const SEEK := "directive.seek_signs"


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("conversation_repair/bid_suppression_weakens_with_judgment", Callable(ContactBidScalingTests, "_t_judgment"))
	runner.register_test("conversation_repair/bid_suppression_weakens_with_fear", Callable(ContactBidScalingTests, "_t_fear"))
	runner.register_test("conversation_repair/bid_boost_refused_when_frightened", Callable(ContactBidScalingTests, "_t_boost"))
	runner.register_test("conversation_repair/bid_seek_unchanged", Callable(ContactBidScalingTests, "_t_seek"))
	runner.register_test("conversation_repair/bid_s4_standing_contrast", Callable(ContactBidScalingTests, "_t_standing"))
	runner.register_test("conversation_repair/bid_snapshot_matches_simulation", Callable(ContactBidScalingTests, "_t_parity"))
	runner.register_test("conversation_repair/contact_choices_across_turns", Callable(ContactBidScalingTests, "_t_choices_across_turns"))


static func _fail(msg: String) -> Dictionary:
	return { "ok": false, "error": msg }


static func _cfg() -> ConfigService:
	var cs := ConfigService.new()
	cs.load_balance()
	return cs


static func _fx(cs: ConfigService, directive_id: String) -> Dictionary:
	var entry: Dictionary = ConfigService.get_directives_cfg(cs).get(directive_id, {})
	return entry.get("contact_effects", {})


static func _echo(id: String, calling: String, fear: int, rank: int = 1, storyweight: int = 10) -> Dictionary:
	var e := ConversationRepairTests._make_echo(id, storyweight, storyweight)
	e["calling"] = calling
	e["rank"] = rank
	e["emotion"]["fear_current"] = fear
	return e


# One bid for one Echo. contact role "claimant" aligns with aduro; "witness" aligns with neither
# aduro nor onyamesu.
static func _bid(cs: ConfigService, fx: Dictionary, calling: String, role: String, fear: int, width: float) -> String:
	var echo := _echo("e", calling, fear)
	var bids := ConversationService.compute_bids([echo], { "role": role }, fx, ConfigService.get_contact_bid_cfg(cs), { "e": width })
	return str(bids["e"])


# Shipped numbers: suppression releases when 1 - 1.0*width - 0.6*fear/100 < 0.45.
static func _t_judgment() -> Dictionary:
	var cs := _cfg()
	var fx := _fx(cs, SCOUT)
	var low := _bid(cs, fx, "aduro", "claimant", 10, 0.1)
	var high := _bid(cs, fx, "aduro", "claimant", 10, 0.9)
	if low != "" or high != "alignment":
		return _fail("expected silent at width 0.1 and alignment at width 0.9, got '%s' / '%s'" % [low, high])
	return { "ok": true }


static func _t_fear() -> Dictionary:
	var cs := _cfg()
	var fx := _fx(cs, SCOUT)
	var calm := _bid(cs, fx, "aduro", "claimant", 0, 0.4)
	var uneasy := _bid(cs, fx, "aduro", "claimant", 30, 0.4)
	if calm != "" or uneasy != "alignment":
		return _fail("width 0.4: expected silent at fear 0 and released at fear 30, got '%s' / '%s'" % [calm, uneasy])
	var held := _bid(cs, fx, "aduro", "claimant", 60, 0.0)
	var frightened := _bid(cs, fx, "aduro", "claimant", 60, 0.5)
	if held != "" or frightened != "reactive":
		return _fail("fear 60: expected strong suppression to hold and weak suppression to give reactive, got '%s' / '%s'" % [held, frightened])
	return { "ok": true }


static func _t_boost() -> Dictionary:
	var cs := _cfg()
	var fx := _fx(cs, SCOUT)
	var calm := _bid(cs, fx, "onyamesu", "witness", 0, 0.2)
	var shaken := _bid(cs, fx, "onyamesu", "witness", 50, 0.2)
	var terrified := _bid(cs, fx, "onyamesu", "witness", 60, 0.2)
	if calm != "alignment" or shaken != "" or terrified != "reactive":
		return _fail("boost: expected alignment / refused / reactive, got '%s' / '%s' / '%s'" % [calm, shaken, terrified])
	return { "ok": true }


# Old rule, written out: suppression, reactive, alignment, boost.
static func _old_bid(fx: Dictionary, calling: String, role: String, fear: int) -> String:
	if calling in fx.get("bid_suppression", []):
		return ""
	if fear >= 60:
		return "reactive"
	if ConversationService._is_calling_aligned(calling, role):
		return "alignment"
	if calling in fx.get("bid_boost", []):
		return "alignment"
	return ""


static func _t_seek() -> Dictionary:
	var cs := _cfg()
	var seek_fx := _fx(cs, SEEK)
	if seek_fx.has("bid_suppression") or seek_fx.has("bid_boost"):
		return _fail("Seek Signs now authors a bid list; this test needs an update")
	var party: Array = []
	for i in range(8):
		party.append(_echo("e%d" % i, ["aduro", "okofor", "onyamesu", "okomfo"][i % 4], [0, 20, 59, 60][i % 4] + (i / 4) * 5))
	var widths := { "e0": 0.9, "e1": 0.5, "e2": 0.1, "e3": 0.7 }
	for role in ["claimant", "witness", "charge"]:
		var contact := { "role": role }
		var plain := ConversationService.compute_bids(party, contact, seek_fx)
		var scaled := ConversationService.compute_bids(party, contact, seek_fx, ConfigService.get_contact_bid_cfg(cs), widths)
		if plain != scaled:
			return _fail("Seek bids moved with the bid config: %s vs %s" % [plain, scaled])
		for e: Dictionary in party:
			var want := _old_bid(seek_fx, str(e["calling"]), role, int(e["emotion"]["fear_current"]))
			if str(plain[e["id"]]) != want:
				return _fail("role %s echo %s: old rule '%s', got '%s'" % [role, e["id"], want, plain[e["id"]]])
	# Scout lists with the bid config missing keep today's bids.
	var scout_fx := _fx(cs, SCOUT)
	for e: Dictionary in party:
		var got := str(ConversationService.compute_bids(party, { "role": "claimant" }, scout_fx)[e["id"]])
		var want2 := _old_bid(scout_fx, str(e["calling"]), "claimant", int(e["emotion"]["fear_current"]))
		if got != want2:
			return _fail("Scout without bid config: echo %s old '%s', got '%s'" % [e["id"], want2, got])
	return { "ok": true }


static func _save(party: Array, bonds: Array) -> Dictionary:
	var ids: Array = []
	for e: Dictionary in party:
		ids.append(e["id"])
	return { "sanctum": { "roster": party, "active_party_ids": ids, "bonds": bonds } }


static func _t_standing() -> Dictionary:
	var cs := _cfg()
	var data := ConfigService.get_balance_data(cs)
	var fx := _fx(cs, SCOUT)
	var bid_cfg := ConfigService.get_contact_bid_cfg(cs)
	var party := [
		_echo("lo", "aduro", 10, 1, 10),
		_echo("hi", "aduro", 10, 6, 1000),
		_echo("fr", "okofor", 10, 3, 100),
	]
	var friend_edges: Array = [
		{ "actor_a": "fr", "actor_b": "hi", "strength": 60 },
		{ "actor_a": "fr", "actor_b": "lo", "strength": 60 },
		{ "actor_a": "hi", "actor_b": "lo", "strength": 60 },
	]
	var results: Dictionary = {}
	for label in ["bonded", "unbonded"]:
		var widths := ConversationService.party_widths(_save(party, friend_edges if label == "bonded" else []), data)
		var bids := ConversationService.compute_bids(party, { "role": "claimant" }, fx, bid_cfg, widths)
		results[label] = { "widths": widths, "bids": bids }
	for label in results:
		var r: Dictionary = results[label]
		if str(r["bids"]["lo"]) != "" or str(r["bids"]["hi"]) != "alignment":
			return _fail("%s: Standing 1 should be silent and Standing 6 should bid; widths %s bids %s" % [label, r["widths"], r["bids"]])
	if float(results["bonded"]["widths"]["lo"]) <= float(results["unbonded"]["widths"]["lo"]):
		return _fail("friend bonds did not raise the Standing 1 width: %s vs %s" % [results["bonded"]["widths"], results["unbonded"]["widths"]])
	return { "ok": true }


# Card and simulation for a 2-Echo party, one production engagement per Directive.
static func _card_vs_sim(directive_id: String) -> Dictionary:
	var bak := ConversationRepairTests._capture_save()
	var contact := ContactModelScript.make("contact.bp", "claimant", "courage", "wisdom", 24, 68, "bold", "Nana Adwoa", 2)
	var save := ConversationRepairTests._make_save_with_contact_situation(contact)
	save["stage_context"]["active_directive_id"] = directive_id
	var roster: Array = save["sanctum"]["roster"]
	roster.clear()
	roster.append(_echo("echo.a1", "aduro", 10, 1, 10))
	roster.append(_echo("echo.a2", "aduro", 10, 6, 1000))
	save["sanctum"]["active_party_ids"] = ["echo.a1", "echo.a2"]
	TestSaveHarness.remove_save_artifacts(ConversationRepairTests.TEST_SAVE_PATH)
	var runtime := ConversationRepairTests._make_runtime(save, ConversationRepairTests._make_logger("off"))
	var snap: Dictionary = runtime.dispatch({ "type": "stage.engage_situation", "situation_id": "sit.t1" })
	ConversationRepairTests._restore_save(bak)
	TestSaveHarness.remove_save_artifacts(ConversationRepairTests.TEST_SAVE_PATH)
	var sim: Dictionary = {}
	for r_v in RealmService.selected_stage(runtime.flow_ctx).get("explore_map", {}).get("contact_responses", []):
		sim[str(r_v.get("echo_id", ""))] = str(r_v.get("bid_type", ""))
	var card: Dictionary = {}
	for c_v in snap.get("data", {}).get("contact_echo_bids", []):
		card[str(c_v.get("echo_id", ""))] = str(c_v.get("bid_type", ""))
	return { "sim": sim, "card": card }


static func _t_parity() -> Dictionary:
	for pair in [[SCOUT, "echo.a1", ""], [SCOUT, "echo.a2", "alignment"], [SEEK, "echo.a1", "alignment"]]:
		var r := _card_vs_sim(pair[0])
		if r["sim"].size() != 2 or r["card"] != r["sim"]:
			return _fail("%s: card %s differs from simulation %s" % [pair[0], r["card"], r["sim"]])
		if str(r["card"].get(pair[1], "?")) != pair[2]:
			return _fail("%s: %s expected bid '%s', card %s" % [pair[0], pair[1], pair[2], r["card"]])
	return { "ok": true }


static func _t_choices_across_turns() -> Dictionary:
	var backup := ConversationRepairTests._capture_save()
	for directive_id in [SCOUT, SEEK]:
		for party_size in [2, 3, 4]:
			TestSaveHarness.remove_save_artifacts(ConversationRepairTests.TEST_SAVE_PATH)
			var result := _check_choices(directive_id, party_size)
			if not result.is_empty():
				ConversationRepairTests._restore_save(backup)
				return _fail("%s, party of %d: %s" % [directive_id, party_size, result])
	ConversationRepairTests._restore_save(backup)
	return { "ok": true }


static func _check_choices(directive_id: String, party_size: int) -> String:
	var contact := ContactModelScript.make("contact.choices", "claimant", "courage", "wisdom", 24, 68, "bold", "Nana Adwoa", 3)
	var save := ConversationRepairTests._make_save_with_contact_situation(contact)
	save["stage_context"]["active_directive_id"] = directive_id
	var party := [
		_echo("a", "aduro", 10, 1, 10),
		_echo("b", "aduro", 10, 6, 1000),
		_echo("c", "okofor", 80),
		_echo("d", "okofor", 80),
	].slice(0, party_size)
	var roster_ids := party.map(func(echo: Dictionary) -> String: return str(echo["id"]))
	var active_ids := roster_ids.duplicate()
	active_ids.reverse()
	save["sanctum"]["active_party_ids"] = active_ids
	save["sanctum"]["roster"] = [_echo("reserve", "aduro", 10)] + party
	var runtime := ConversationRepairTests._make_runtime(save, ConversationRepairTests._make_logger())
	var snap := runtime.dispatch({ "type": "stage.engage_situation", "situation_id": "sit.t1" })
	var auto_ids: Array = roster_ids if party_size <= 3 else []
	var error := _check_choices_snapshot(runtime, snap, party, auto_ids, {}, 0)
	if not error.is_empty():
		return "opening: " + error

	if party_size > 3:
		snap = runtime.dispatch({ "type": "stage.consult_echoes", "echo_ids": ["d", "b", "a", "c"] })
		error = _check_choices_snapshot(runtime, snap, party, ["a", "b", "d"], { "c": 1 }, 0)
		if not error.is_empty():
			return "first consultation: " + error

	# Change a current roster value after responses have been offered. The next
	# choice uses the live Echo, and the speak action still uses the stored response.
	party[1]["name"] = "Updated Echo"
	party[1]["emotion"]["fear_current"] = 95
	snap = runtime.dispatch({ "type": "stage.speak_response", "echo_id": "a" })
	var ignored: Dictionary = { "c": 1 } if party_size > 3 else {}
	error = _check_choices_snapshot(runtime, snap, party, auto_ids, ignored, 1)
	if not error.is_empty():
		return "next turn: " + error
	if snap["data"]["contact_echo_bids"][1]["bid_type"] != "reactive" \
		or snap["data"]["contact_echo_bids"][1]["echo_name"] != "Updated Echo":
		return "the next turn did not read the updated Echo"

	if party_size > 3:
		snap = runtime.dispatch({ "type": "stage.consult_echoes", "echo_ids": ["c", "a", "b", "d"] })
		error = _check_choices_snapshot(runtime, snap, party, ["a", "b", "c"], { "c": 1, "d": 1 }, 1)
		if not error.is_empty():
			return "second consultation: " + error
	return ""


static func _check_choices_snapshot(
	runtime: FlowRuntime, snap: Dictionary, party: Array, response_ids: Array, ignored: Dictionary, turn: int
) -> String:
	var stage := RealmService.selected_stage(runtime.flow_ctx)
	var explore: Dictionary = stage["explore_map"]
	var contact: Dictionary = explore["pending_contact"]
	if contact.is_empty() or int(contact["turn_current"]) != turn:
		return "expected contact turn %d" % turn
	if contact.get("ignored_bid_counts", {}) != ignored:
		return "expected ignored bids %s, got %s" % [ignored, contact.get("ignored_bid_counts", {})]
	var config: ConfigService = runtime.flow_ctx.config_service
	var save := runtime.flow_ctx.save_data
	var effects := _fx(config, str(save["stage_context"]["active_directive_id"]))
	var balance := ConfigService.get_balance_data(config)
	var bids := ConversationService.compute_bids(
		party, contact, effects, ConfigService.get_contact_bid_cfg(config),
		ConversationService.party_widths(save, balance)
	)
	var cards: Array = snap["data"]["contact_echo_bids"]
	var card_ids := cards.map(func(card: Dictionary) -> String: return str(card["echo_id"]))
	var party_ids := party.map(func(echo: Dictionary) -> String: return str(echo["id"]))
	if card_ids != party_ids:
		return "expected picker order %s, got %s" % [party_ids, card_ids]
	for card: Dictionary in cards:
		if card["bid_type"] != bids[card["echo_id"]]:
			return "picker bid differs for %s" % card["echo_id"]
	var selected := party.filter(func(echo: Dictionary) -> bool: return echo["id"] in response_ids)
	var expected := ConversationService.generate_responses(
		selected, contact, balance["contact"], ContactResponseService.load_responses(),
		int(snap["meta"]["t"]), bids, float(effects.get("conversation_resonance_bonus", 0.0))
	)
	if explore["contact_responses"] != expected:
		return "stored responses differ from the expected text, order, or scores"
	var displayed: Array = snap["data"]["contact_responses"]
	if displayed.map(func(response: Dictionary) -> String: return str(response["echo_id"])) != response_ids:
		return "expected response order %s" % [response_ids]
	for i in range(displayed.size()):
		for key: String in displayed[i]:
			if displayed[i][key] != expected[i].get(key):
				return "response %s differs on screen for %s" % [key, response_ids[i]]
	var has_picker: bool = snap["actions"].has("cta.consult_echoes")
	if has_picker != response_ids.is_empty():
		return "picker action does not match the response state"
	return ""
