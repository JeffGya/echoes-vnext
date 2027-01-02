extends TestSuite
class_name SummonPriceUITests

## V2-ECONOMY-004 Summon price card. Each test mounts the real SummonScreen.tscn and feeds it a
## hand-built snapshot with the field names of FlowSummonState. The screen must show the snapshot
## values as given and compute no price.

const SummonScreenScene := preload("res://ui/screens/sanctum/SummonScreen.tscn")


static func register(runner: CoreTestRunner) -> void:
	TestSuite.add(runner, "summon_price_ui", SummonPriceUITests)


static func _snapshot(over: Dictionary = {}) -> Dictionary:
	var data := {
		"title": "Summon Echo",
		"ase_balance": 700,
		"ase_rate_per_hour_hint": 4.0,
		"living_count": 7,
		"village_ceiling": 14,
		"price_flat": false,
		"selected_grade": "uncalled",
		"summon_disabled": false,
		"batch_prices": [145, 175, 210, 250, 300, 360, 430, 430, 430, 430],
		"batch_totals": [145, 320, 530, 780, 1080, 1440, 1870, 2300, 2730, 3160],
		"batch_affordable_max": 3,
		"ase_short_by": 0,
		"summon_grade_options": [
			{ "key": "uncalled", "label": "Uncalled", "enabled": true, "ase_cost": 145, "ase_cost_after": 175 },
			{ "key": "called", "label": "Called", "enabled": false, "ase_cost": 235, "ase_cost_after": 265 },
			{ "key": "chosen", "label": "Chosen", "enabled": false, "ase_cost": 485, "ase_cost_after": 515 },
		],
		"pending_summon_reveals": [],
	}
	data.merge(over, true)
	return {
		"type": "flow.summon",
		"data": data,
		"actions": { "cta.summon": { "type": "sanctum.summon", "slot": "cta.summon", "disabled": false } },
	}


func _screen(over: Dictionary = {}) -> Control:
	var s := mount(SummonScreenScene)
	s.call("set_snapshot", _snapshot(over))
	return s


static func _off(s: Control, node_name: String) -> bool:
	return (node(s, node_name) as BaseButton).disabled


func t_card_shows_count_two_prices_and_one_reason() -> Dictionary:
	var s := _screen()
	eq("living line", text_of(s, "LivingLabel"), "7 living in the village")
	eq("next price", text_of(s, "NextPriceLabel"), "145 Ase")
	eq("after price", text_of(s, "AfterPriceLabel"), "175 Ase")
	eq("reason line", text_of(s, "ReasonLabel"), SummonPriceText.text("price_card", "reason_rising"))
	eq("the reason line must stay on one line", (node(s, "ReasonLabel") as Label).autowrap_mode, TextServer.AUTOWRAP_OFF)
	return done()


func t_flat_price_uses_the_flat_reason() -> Dictionary:
	var s := _screen({ "price_flat": true, "living_count": 14 })
	eq("flat reason", text_of(s, "ReasonLabel"), SummonPriceText.text("price_card", "reason_flat"))
	return done()


func t_total_is_the_snapshot_value_never_a_product() -> Dictionary:
	# Totals that are not count x price: a screen that multiplies would show a different number.
	var s := _screen({ "batch_totals": [145, 321, 533, 780, 1080, 1440, 1870, 2300, 2730, 3160] })
	press(s, "PlusButton")
	press(s, "PlusButton")
	eq("total", text_of(s, "TotalLabel"), "533 Ase")
	return done()


func t_stepper_and_max_clamp_to_affordable_max() -> Dictionary:
	var s := _screen()
	for i in 8:
		press(s, "PlusButton")
	eq("plus must stop at the affordable max", text_of(s, "CountValueLabel"), "3")
	yes("plus must be disabled at the max", _off(s, "PlusButton"))
	yes("Max must be disabled at the max", _off(s, "MaxButton"))
	for i in 8:
		press(s, "MinusButton")
	eq("minus must stop at 1", text_of(s, "CountValueLabel"), "1")
	yes("minus must be disabled at 1", _off(s, "MinusButton"))
	press(s, "MaxButton")
	eq("count after Max", text_of(s, "CountValueLabel"), "3")
	eq("total after Max", text_of(s, "TotalLabel"), "530 Ase")
	# A summon spent Ase: the new snapshot allows 1 only, the count follows it.
	s.call("set_snapshot", _snapshot({ "batch_affordable_max": 1 }))
	eq("count must follow a lower affordable max", text_of(s, "CountValueLabel"), "1")
	return done()


func t_short_line_and_disabled_button_when_nothing_affordable() -> Dictionary:
	var s := _screen({ "ase_balance": 100, "batch_affordable_max": 0, "summon_disabled": true, "ase_short_by": 45 })
	eq("short line", text_of(s, "ShortLabel"), "Need 45 more Ase")
	yes("the Summon button must be disabled", _off(s, "SummonButton"))
	eq("the count stays at 1", text_of(s, "CountValueLabel"), "1")
	s.call("set_snapshot", _snapshot())
	eq("short line must clear when the player can pay", text_of(s, "ShortLabel"), "")
	yes("the Summon button must be enabled when the player can pay", not _off(s, "SummonButton"))
	return done()


func t_summon_sends_the_chosen_count() -> Dictionary:
	var s := mount(SummonScreenScene)
	var seen: Array = []
	s.connect("action_requested", func(a: Dictionary) -> void: seen.append(a))
	s.call("set_snapshot", _snapshot())
	press(s, "PlusButton")
	press(s, "SummonButton")
	eq("action count", seen.size(), 1)
	if seen.size() == 1:
		var a: Dictionary = seen[0]
		eq("action type", str(a.get("type", "")), "sanctum.summon")
		eq("action summon count", int(a.get("count", 0)), 2)
		eq("action grade", str(a.get("grade", "")), "uncalled")
	return done()


func t_called_and_chosen_shown_but_locked() -> Dictionary:
	var s := _screen()
	# A grade option without the key stays locked (Called and Chosen).
	var bare := _snapshot()
	for o: Dictionary in bare["data"]["summon_grade_options"]:
		o.erase("enabled")
	s.call("set_snapshot", bare)
	yes("a missing enabled key must keep Called locked", _off(s, "GradeCalledButton"))
	yes("a missing enabled key must keep Chosen locked", _off(s, "GradeChosenButton"))
	s.call("set_snapshot", _snapshot())
	yes("Uncalled must be enabled", not _off(s, "GradeUncalledButton"))
	yes("Called must be locked", _off(s, "GradeCalledButton"))
	yes("Chosen must be locked", _off(s, "GradeChosenButton"))
	yes("Uncalled must be pressed", (node(s, "GradeUncalledButton") as Button).button_pressed)
	yes("Called must not be pressed", not (node(s, "GradeCalledButton") as Button).button_pressed)
	# Locked grades show no price anywhere.
	var texts := text_of(s, "NextPriceLabel") + text_of(s, "AfterPriceLabel") + text_of(s, "TotalLabel")
	yes("locked grade price 235 shown: " + texts, not texts.contains("235"))
	yes("locked grade price 485 shown: " + texts, not texts.contains("485"))
	return done()


func t_enabled_flag_unlocks_a_grade_card() -> Dictionary:
	var snap := _snapshot()
	for o: Dictionary in snap["data"]["summon_grade_options"]:
		if str(o["key"]) == "called":
			o["enabled"] = true
	var s := mount(SummonScreenScene)
	s.call("set_snapshot", snap)
	yes("flipping enabled must unlock the Called card", not _off(s, "GradeCalledButton"))
	yes("flipping enabled on Called must leave Chosen locked", _off(s, "GradeChosenButton"))
	return done()


func t_no_discount_wording_and_no_id_in_copy_or_screen() -> Dictionary:
	var body: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/ui/summon_price_text.json"))
	var lines: Array[String] = []
	for g: String in ["price_card", "summon", "grade"]:
		for value: Variant in (body[g] as Dictionary).values():
			lines.append(str(value).to_lower())
	var s := _screen({ "living_count": 6 })
	for n: String in ["LivingLabel", "NextLabel", "NextPriceLabel", "AfterLabel", "AfterPriceLabel", "ReasonLabel", "ShortLabel", "TotalLabel"]:
		lines.append(text_of(s, n).to_lower())
	for line in lines:
		for w: String in ["cheaper", "discount", "sale", "house", "echo_"]:
			yes("'%s' in '%s'" % [w, line], not line.contains(w))
	return done()


func t_copy_table_has_every_key_the_screen_reads() -> Dictionary:
	var keys := {
		"price_card": ["living_line", "next_label", "after_label", "price", "reason_rising", "reason_flat"],
		"summon": ["count_label", "max_button", "short_line"],
		"grade": ["label", "locked_hint"],
	}
	for group: String in keys:
		for key: String in keys[group]:
			yes("missing copy key %s.%s" % [group, key], not SummonPriceText.text(group, key).is_empty())
	return done()
