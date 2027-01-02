extends RefCounted
class_name FoundationUITests

const LayoutController := preload("res://ui/components/ResponsiveLayoutController.gd")
const ModalHostScene := preload("res://ui/components/ModalHost.tscn")
const ResponsiveHelpers := preload("res://tests/ui_responsive/ResponsiveUITestHelpers.gd")
const FakeLayoutReceiverScript := preload("res://tests/ui_responsive/FakeLayoutReceiver.gd")
const TestModalFixtureScene := preload("res://tests/ui_responsive/TestModalFixture.tscn")
const SaveErrorScene := preload("res://ui/screens/boot/SaveErrorScreen.tscn")
const InvocationScene := preload("res://ui/screens/onboarding/InvocationScreen.tscn")
const AnansiScene := preload("res://ui/screens/onboarding/AnansiWebScreen.tscn")
const ForgottenNameScene := preload("res://ui/screens/onboarding/ForgottenNameScreen.tscn")
const FirstSanctumScene := preload("res://ui/screens/onboarding/FirstSanctumEncounterScreen.tscn")
const SanctumNamingScene := preload("res://ui/screens/onboarding/SanctumNamingScreen.tscn")
const KeeperIntroScene := preload("res://ui/screens/onboarding/KeeperIntroScreen.tscn")
const LivingTreeTheme := preload("res://assets/theme/LivingTreeSystem.tres")
const PrebattleModalScene := preload("res://ui/overlays/realm/PrebattleModal.tscn")
const EngagementModalScene := preload("res://ui/overlays/realm/EngagementModal.tscn")
const ContactModalScene := preload("res://ui/overlays/realm/ContactModal.tscn")
const SituationModalScene := preload("res://ui/overlays/realm/SituationModal.tscn")
const ReturnHomeModalScene := preload("res://ui/overlays/realm/ReturnHomeModal.tscn")
const CallingInfoModalScene := preload("res://ui/overlays/sanctum/CallingInfoModal.tscn")
const CompanionInviteModalScene := preload("res://ui/overlays/sanctum/CompanionInviteModal.tscn")
const InstitutionDetailModalScene := preload("res://ui/overlays/sanctum/InstitutionDetailModal.tscn")
const VowMomentModalScene := preload("res://ui/overlays/sanctum/VowMomentModal.tscn")
const RankUpOverlayScene := preload("res://ui/overlays/RankUpOverlay.tscn")
const SummonRevealOverlayScene := preload("res://ui/overlays/SummonRevealOverlay.tscn")
const ResolveScene := preload("res://ui/screens/venture/ResolveScreen.tscn")
const RealmCardScene := preload("res://ui/components/RealmCardItem.tscn")

const _CLICK_SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(960, 540), Vector2i(1536, 864)]

class InvalidActorConfig extends ConfigService:
	func load_actors(_logger: StructuredLogger = null, _t: int = -1) -> bool:
		return false

static func register(runner: CoreTestRunner) -> void:
	runner.register_test("foundation_ui/desktop_scale_profile_matrix", Callable(FoundationUITests, "_t_desktop_scale_profile_matrix"))
	runner.register_test("foundation_ui/mobile_profile_caps", Callable(FoundationUITests, "_t_mobile_profile_caps"))
	runner.register_test("foundation_ui/device_profile_detection", Callable(FoundationUITests, "_t_device_profile_detection"))
	runner.register_test("foundation_ui/safe_area_insets_are_logical", Callable(FoundationUITests, "_t_safe_area_insets_are_logical"))
	runner.register_test("foundation_ui/expanded_device_regression_matrix", Callable(FoundationUITests, "_t_expanded_device_regression_matrix"))
	runner.register_test("foundation_ui/live_resize_uses_new_safe_transform", Callable(FoundationUITests, "_t_live_resize_uses_new_safe_transform"))
	runner.register_test("foundation_ui/wide_bounds_grow_while_ui_scale_caps", Callable(FoundationUITests, "_t_wide_bounds_grow_while_ui_scale_caps"))
	runner.register_test("foundation_ui/app_root_layers_and_full_rect_host", Callable(FoundationUITests, "_t_app_root_layers_and_full_rect_host"))
	runner.register_test("foundation_ui/app_root_layout_forwarding_contract", Callable(FoundationUITests, "_t_app_root_layout_forwarding_contract"))
	runner.register_test("foundation_ui/modal_host_one_active_contract", Callable(FoundationUITests, "_t_modal_host_one_active_contract"))
	runner.register_test("foundation_ui/modal_keeps_focus_from_a_text_field", Callable(FoundationUITests, "_t_modal_keeps_focus_from_a_text_field"))
	runner.register_test("foundation_ui/modal_dismissal_notifies_owner_once", Callable(FoundationUITests, "_t_modal_dismissal_notifies_owner_once"))
	runner.register_test("foundation_ui/modal_host_backdrop_and_trap_contract", Callable(FoundationUITests, "_t_modal_host_backdrop_and_trap_contract"))
	runner.register_test("foundation_ui/keeper_intro_body_text_uses_the_width", _t_keeper_intro_body_text_uses_the_width)
	runner.register_test("foundation_ui/keeper_intro_thread_lane_lets_clicks_through", _t_keeper_intro_thread_lane_lets_clicks_through)
	runner.register_test("foundation_ui/invocation_every_point_continues_once", _t_invocation_every_point_continues_once)
	runner.register_test("foundation_ui/realm_card_every_part_presses_once", _t_realm_card_every_part_presses_once)
	runner.register_test("foundation_ui/realm_card_locked_does_not_press", _t_realm_card_locked_does_not_press)
	runner.register_test("foundation_ui/realm_card_status_text_and_theme_key", _t_realm_card_status_text_and_theme_key)
	runner.register_test("foundation_ui/onboarding_boot_safe_frames_and_targets", Callable(FoundationUITests, "_t_onboarding_boot_safe_frames_and_targets"))
	runner.register_test("foundation_ui/onboarding_boot_scroll_and_cta_contract", Callable(FoundationUITests, "_t_onboarding_boot_scroll_and_cta_contract"))
	runner.register_test("foundation_ui/realm_modal_living_tree_contrast_and_buttons", Callable(FoundationUITests, "_t_realm_modal_living_tree_contrast_and_buttons"))
	runner.register_test("foundation_ui/blocking_modal_living_tree_cta_styles", Callable(FoundationUITests, "_t_blocking_modal_living_tree_cta_styles"))
	runner.register_test("foundation_ui/resolve_modal_geometry_compact_and_wide", Callable(FoundationUITests, "_t_resolve_modal_geometry_compact_and_wide"))
	runner.register_test("foundation_ui/gold_button_variations_have_readable_states", Callable(FoundationUITests, "_t_gold_button_variations_have_readable_states"))
	runner.register_test("foundation_ui/bank_timer_stays_off_on_boot_failure", _t_bank_timer_stays_off_on_boot_failure)
	runner.register_test("foundation_ui/bank_timer_starts_and_stops_with_play", _t_bank_timer_starts_and_stops_with_play)
	runner.register_test("foundation_ui/bank_timer_on_loaded_and_recovered_campaigns", _t_bank_timer_on_loaded_and_recovered_campaigns)
	runner.register_test("foundation_ui/bank_timer_updates_visible_sanctum_ase", _t_bank_timer_updates_visible_sanctum_ase)

static func _t_gold_button_variations_have_readable_states() -> Dictionary:
	var theme := load("res://assets/theme/LivingTreeSystem.tres") as Theme
	if theme == null:
		return { "ok": false, "error": "Theme did not load" }
	for variation in ["ButtonPrimary", "ButtonGhost"]:
		if theme.get_type_variation_base(variation) != &"Button":
			return { "ok": false, "error": "%s is not a Button variation in the theme" % variation }
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var fill := theme.get_stylebox(state, variation) as StyleBoxFlat
			var font_key := "font_color" if state == "normal" else "font_%s_color" % state
			var ratio := _contrast_ratio(theme.get_color(font_key, variation), fill.bg_color)
			if ratio < 4.5:
				return { "ok": false, "error": "%s %s label contrast %.2f is below 4.5:1" % [variation, state, ratio] }
		var focus := theme.get_stylebox("focus", variation) as StyleBoxFlat
		var rest := theme.get_stylebox("normal", variation) as StyleBoxFlat
		var focus_fill := focus.bg_color if focus.draw_center else rest.bg_color
		var focus_ratio := _contrast_ratio(theme.get_color("font_focus_color", variation), focus_fill)
		if focus_ratio < 4.5:
			return { "ok": false, "error": "%s focus label contrast %.2f is below 4.5:1" % [variation, focus_ratio] }
		var ring_ratio := _contrast_ratio(focus.border_color, focus_fill)
		if focus.border_width_left < 2 or ring_ratio < 3.0:
			return { "ok": false, "error": "%s focus ring is missing or weak: width %d contrast %.2f" % [variation, focus.border_width_left, ring_ratio] }
	return { "ok": true }

static func _t_bank_timer_stays_off_on_boot_failure() -> Dictionary:
	return _with_bank_timer_app(func(app: Node, timer: Timer) -> String:
		for failure in ["configuration", "corrupt", "unsupported", "first_write"]:
			var path := TestSaveHarness.fresh_save_path(failure + ".json", "bank_timer")
			var config := ConfigService.new()
			var blocked_pending := path + ".pending_a"
			var expected_type := "flow.save_error"
			match failure:
				"configuration":
					config = InvalidActorConfig.new()
					expected_type = "flow.config_error"
				"corrupt":
					if not _write_bank_test_file(path, "{truncated"):
						return "Could not prepare corrupt save"
				"unsupported":
					var unsupported := SaveService.make_new_save(12346)
					unsupported["schema_version"] = SaveSchema.SCHEMA_VERSION + 1
					if not _write_bank_test_file(path, JSON.stringify(unsupported)):
						return "Could not prepare unsupported save"
				"first_write":
					if DirAccess.make_dir_absolute(blocked_pending) != OK:
						return "Could not block the first write"

			var runtime := _bank_test_runtime(config, path)
			var snapshot := runtime.boot()
			app.set("runtime", runtime)
			app.call("_render_snapshot", snapshot)
			var error := _expect_bank_timer_off(app, timer, runtime, failure)
			if error.is_empty() and snapshot.get("type") != expected_type:
				error = "%s fixture did not reach %s" % [failure, expected_type]
			if error.is_empty() and runtime.has_ready_campaign():
				error = "%s was marked ready despite failing boot" % failure
			if error.is_empty():
				# Screen type alone is insufficient. The runtime must have opened a campaign.
				app.call("_render_snapshot", {"type": "test.bank_play", "data": {}, "actions": {}})
				error = _expect_bank_timer_off(app, timer, runtime, failure + " with a play screen")
			if DirAccess.dir_exists_absolute(blocked_pending):
				DirAccess.remove_absolute(blocked_pending)
			TestSaveHarness.remove_save_artifacts(path)
			if not error.is_empty():
				return error
		return ""
	)

static func _t_bank_timer_starts_and_stops_with_play() -> Dictionary:
	var path := TestSaveHarness.fresh_save_path("new.json", "bank_timer")
	var result := _with_bank_timer_app(func(app: Node, timer: Timer) -> String:
		var runtime := _bank_test_runtime(ConfigService.new(), path)
		var splash := runtime.boot()
		app.set("runtime", runtime)
		app.call("_render_snapshot", splash)
		var error := _expect_bank_timer_off(app, timer, runtime, "splash")
		if not error.is_empty():
			return error
		app.call("_on_ui_action_selected", splash["actions"]["main.cta_primary"])
		var play: Dictionary = app.get("_last_snapshot")
		if play.get("type") != FlowStateIds.ONBOARDING_INVOCATION or timer.is_stopped():
			return "New game did not start the timer in onboarding"

		var menu := runtime.dispatch({"type": "flow.go_state", "to": FlowStateIds.MAIN_MENU})
		var config_error := FlowRuntime._build_config_error_snapshot(runtime.get_tick())
		var save_error := config_error.duplicate(true)
		save_error["type"] = "flow.save_error"
		for blocked in [splash, menu, config_error, save_error, {}]:
			app.call("_render_snapshot", play)
			if timer.is_stopped():
				return "Timer failed to start before testing stop"
			app.call("_render_snapshot", blocked)
			error = _expect_bank_timer_off(app, timer, runtime, str(blocked.get("type", "empty response")))
			if not error.is_empty():
				return error
		return ""
	)
	TestSaveHarness.remove_save_artifacts(path)
	return result

static func _t_bank_timer_on_loaded_and_recovered_campaigns() -> Dictionary:
	return _with_bank_timer_app(func(app: Node, timer: Timer) -> String:
		for mode in ["primary", "backup", "backup_retry"]:
			var path := TestSaveHarness.fresh_save_path(mode + ".json", "bank_timer")
			var error := _check_bank_timer_on_continue(app, timer, path, mode)
			if DirAccess.dir_exists_absolute(path + ".pending_a"):
				DirAccess.remove_absolute(path + ".pending_a")
			TestSaveHarness.remove_save_artifacts(path)
			if not error.is_empty():
				return "%s: %s" % [mode, error]
		return ""
	)

static func _bank_test_campaign(offline_seconds: int) -> Dictionary:
	var save := SaveService.make_new_save(12346)
	save["first_boot"] = false
	save["sanctum"]["name"] = "Bank Test House"
	save["onboarding"]["chapter_one_complete"] = true
	save["onboarding"]["keeper_intro_complete"] = true
	save["sanctum"]["ase_flame"]["awakened"] = true
	save["economy"]["last_offline_unix"] = int(Time.get_unix_time_from_system()) - offline_seconds
	return save

static func _check_bank_timer_on_continue(app: Node, timer: Timer, path: String, mode: String) -> String:
	var save := _bank_test_campaign(8 * 3600)
	var target := path if mode == "primary" else path + ".bak1"
	if not _write_bank_test_file(target, JSON.stringify(save)):
		return "Could not prepare campaign"
	if mode != "primary" and not _write_bank_test_file(path, "{truncated"):
		return "Could not prepare corrupt primary"
	if mode == "backup_retry" and DirAccess.make_dir_absolute(path + ".pending_a") != OK:
		return "Could not block backup promotion"
	var runtime := _bank_test_runtime(ConfigService.new(), path)
	var splash := runtime.boot()
	if splash.get("type") != FlowStateIds.SPLASH or not runtime.has_ready_campaign():
		return "Boot did not open the campaign"
	if splash["meta"].has("save_recovery") != (mode != "primary"):
		return "Unexpected recovery notice"
	if runtime.flow_ctx.save_request != (mode == "backup_retry"):
		return "Unexpected save retry state on boot"

	app.set("runtime", runtime)
	app.call("_render_snapshot", splash)
	app.call("_on_ui_action_selected", splash["actions"]["main.cta_primary"])
	var menu: Dictionary = app.get("_last_snapshot")
	if menu.get("type") != FlowStateIds.MAIN_MENU or not timer.is_stopped():
		return "Expected the timer to stay off in Main Menu"
	var ase_before := runtime.econ.get_ase()
	app.call("_on_ui_action_selected", menu["actions"]["main.cta_primary"])
	var sanctum: Dictionary = app.get("_last_snapshot")
	if sanctum.get("type") != FlowStateIds.SANCTUM or timer.is_stopped():
		return "Continue did not reach the Sanctum and start the timer"
	if runtime.get_save_data()["sanctum"]["name"] != "Bank Test House" or runtime.econ.get_ase() <= ase_before:
		return "Continue did not retain the campaign and apply offline earnings"

	var interval := timer.wait_time
	var economy_config := ConfigService.get_economy_cfg(runtime.config_service)
	if interval != float(economy_config["sanctum_bank_interval_seconds"]):
		return "The bank timer did not use the configured interval"
	timer.start(37.0)
	timer.wait_time = interval
	app.call("_on_ui_action_selected", {"type": "flow.go_state", "to": FlowStateIds.REALM_SELECT})
	var realm: Dictionary = app.get("_last_snapshot")
	if realm.get("type") != FlowStateIds.REALM_SELECT or not is_equal_approx(timer.time_left, 37.0):
		return "Navigation restarted or stopped the running countdown"
	var realm_before := realm.duplicate(true)

	runtime.get_save_data()["economy"]["last_settle_unix"] = int(Time.get_unix_time_from_system()) - int(interval)
	ase_before = runtime.econ.get_ase()
	var tick := runtime.get_tick()
	timer.timeout.emit()
	var settlements := runtime.logger.get_logs().filter(func(event: Dictionary) -> bool:
		return event["type"] == "economy.settle" and event["data"].get("source") == "bank.interval"
	)
	if runtime.get_tick() != tick + 1 or settlements.size() != 1:
		return "Timeout did not dispatch exactly one bank settlement"
	var elapsed: int = settlements[0]["data"]["delta_seconds_used"]
	var rate := float(economy_config["ase_online_per_min_base"]) / 60.0
	var expected_gain := EconomyAccrualService.compute_online_settle_gain(elapsed, rate, 1.0)
	if expected_gain <= 0 or runtime.econ.get_ase() != ase_before + expected_gain or timer.is_stopped():
		return "The timeout did not credit Ase once and keep the timer running"
	if app.get("_last_snapshot") != realm_before:
		return "The timeout changed the Realm Select screen data"
	app.call("_on_ui_action_selected", {"type": "flow.go_state", "to": FlowStateIds.SANCTUM})
	var shell := app.get("_sanctum_shell") as SanctumShell
	var screen := shell.get("_active_overlay") as SanctumScreen
	if screen == null or screen.ase_label.text != str(runtime.econ.get_ase()):
		return "Returning to Sanctum did not show the credited balance"
	return ""

static func _t_bank_timer_updates_visible_sanctum_ase() -> Dictionary:
	var path := TestSaveHarness.fresh_save_path("visible_ase.json", "bank_timer")
	var result := _with_bank_timer_app(func(app: Node, timer: Timer) -> String:
		var save := _bank_test_campaign(0)
		save["economy"]["ase"] = 100
		if not _write_bank_test_file(path, JSON.stringify(save)):
			return "Could not prepare the Sanctum campaign"
		var runtime := _bank_test_runtime(ConfigService.new(), path)
		var splash := runtime.boot()
		app.set("runtime", runtime)
		app.call("_render_snapshot", splash)
		app.call("_on_ui_action_selected", splash["actions"]["main.cta_primary"])
		var menu: Dictionary = app.get("_last_snapshot")
		app.call("_on_ui_action_selected", menu["actions"]["main.cta_primary"])
		var shell := app.get("_sanctum_shell") as SanctumShell
		var screen := shell.get("_active_overlay") as SanctumScreen if shell != null else null
		if screen == null or not screen.ase_label.is_visible_in_tree() or timer.is_stopped():
			return "Expected a visible Sanctum balance and a running bank timer"
		if screen.ase_label.text != "100" or runtime.econ.get_ase() != 100:
			return "The fixture did not start with 100 Ase"

		for elapsed_seconds: int in [int(timer.wait_time), 0, 7200]:
			var error := _check_visible_ase_after_timeout(app, timer, runtime, screen, elapsed_seconds)
			if not error.is_empty():
				return "%d seconds: %s" % [elapsed_seconds, error]
		return ""
	)
	TestSaveHarness.remove_save_artifacts(path)
	return result

static func _check_visible_ase_after_timeout(app: Node, timer: Timer, runtime: FlowRuntime, screen: SanctumScreen, elapsed_seconds: int) -> String:
	var before := runtime.econ.get_ase()
	var previous: Dictionary = app.get("_last_snapshot")
	var expected := previous.duplicate(true)
	var previous_pulse: Tween = screen.get("_ase_tween")
	var previous_tick := runtime.get_tick()
	var time_left := timer.time_left
	runtime.get_save_data()["economy"]["last_settle_unix"] = int(Time.get_unix_time_from_system()) - elapsed_seconds
	timer.timeout.emit()
	if runtime.get_tick() != previous_tick + 1 or not is_equal_approx(timer.time_left, time_left):
		return "The timeout did not settle once and keep the countdown"

	var config := ConfigService.get_economy_cfg(runtime.config_service)
	var rate := float(config["ase_online_per_min_base"]) / 60.0
	var gain := EconomyAccrualService.compute_online_settle_gain(mini(elapsed_seconds, 3600), rate, 1.0)
	var after := before + gain
	var loaded := SaveService.load_from_file(runtime.save_path)
	if loaded["status"] != SaveService.LOAD_LOADED or runtime.econ.get_ase() != after or int(loaded["data"]["economy"]["ase"]) != after:
		return "The account and primary save did not record the expected balance of %d" % after
	if screen.ase_label.text != str(after):
		return "Sanctum shows %s Ase after banking, but the account and save hold %d" % [screen.ase_label.text, after]
	if int(previous["data"]["ase_balance"]) != before:
		return "The bank timeout changed the previous screen response"
	expected["data"]["ase_balance"] = after
	if app.get("_last_snapshot") != expected:
		return "The bank timeout changed screen data other than Ase"
	var pulse: Tween = screen.get("_ase_tween")
	if gain == 0 and pulse != previous_pulse:
		return "The balance pulsed after zero gain"
	if gain > 0 and (pulse == null or pulse == previous_pulse):
		return "The balance did not pulse after a gain"
	return ""

static func _expect_bank_timer_off(app: Node, timer: Timer, runtime: FlowRuntime, label: String) -> String:
	if not timer.is_stopped():
		return "%s left the bank timer running" % label
	var tick := runtime.get_tick()
	var save_before := runtime.get_save_data().duplicate(true)
	var log_count := runtime.logger.get_logs().size()
	var screen_before: Dictionary = app.get("_last_snapshot")
	var files_before := _bank_test_save_files(runtime.save_path)
	timer.timeout.emit()
	if runtime.get_tick() != tick or runtime.get_save_data() != save_before:
		return "%s accepted a late bank timeout" % label
	if runtime.logger.get_logs().size() != log_count or app.get("_last_snapshot") != screen_before:
		return "%s changed the runtime or screen after a late bank timeout" % label
	if _bank_test_save_files(runtime.save_path) != files_before:
		return "%s changed save files after a late bank timeout" % label
	return ""

static func _with_bank_timer_app(check: Callable) -> Dictionary:
	# Use the running AppRoot so the test emits the production signal connection.
	var tree := Engine.get_main_loop() as SceneTree
	var app := tree.current_scene
	var timer := app.get_node_or_null("EconBankTimer") as Timer if app != null else null
	if timer == null or not timer.timeout.is_connected(app._on_econ_bank_timer_timeout):
		return {"ok": false, "error": "Running AppRoot bank timer missing"}
	var previous_runtime: FlowRuntime = app.get("runtime")
	var previous_screen: Dictionary = app.get("_last_snapshot")
	var previous_time_left := timer.time_left
	var previous_wait_time := timer.wait_time
	var previous_screens: Dictionary = {}
	for field in ["_save_error_screen", "_active_onboarding_screen", "_sanctum_shell", "_realm_shell"]:
		previous_screens[field] = app.get(field)
		app.set(field, null)
	var error: String = check.call(app, timer)
	for field in previous_screens:
		var test_screen: Control = app.get(field)
		if is_instance_valid(test_screen):
			test_screen.free()
		app.set(field, previous_screens[field])
	app.set("runtime", previous_runtime)
	app.call("_render_snapshot", previous_screen)
	if previous_time_left > 0.0:
		timer.start(previous_time_left)
	else:
		timer.stop()
	timer.wait_time = previous_wait_time
	return {"ok": error.is_empty(), "error": error}

static func _bank_test_runtime(config: ConfigService, path: String) -> FlowRuntime:
	var logger := StructuredLogger.new()
	logger.set_level("debug")
	return FlowRuntime.new(logger, config, path)

static func _write_bank_test_file(path: String, contents: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(contents)
	return true

static func _bank_test_save_files(path: String) -> Dictionary:
	var files: Dictionary = {}
	for suffix in TestSaveHarness.artifact_suffixes():
		if FileAccess.file_exists(path + suffix):
			files[suffix] = FileAccess.get_sha256(path + suffix)
	return files

static func _t_desktop_scale_profile_matrix() -> Dictionary:
	var cases := [
		{ "size": Vector2(960, 540), "scale": 1.0, "profile": &"compact", "logical": Vector2(960, 540) },
		{ "size": Vector2(1280, 720), "scale": 1.0, "profile": &"standard", "logical": Vector2(1280, 720) },
		{ "size": Vector2(1600, 900), "scale": 1.25, "profile": &"standard", "logical": Vector2(1280, 720) },
		{ "size": Vector2(1920, 1080), "scale": 1.25, "profile": &"wide", "logical": Vector2(1536, 864) },
		{ "size": Vector2(2560, 1440), "scale": 1.25, "profile": &"wide", "logical": Vector2(2048, 1152) },
		{ "size": Vector2(3440, 1440), "scale": 1.25, "profile": &"wide", "logical": Vector2(2752, 1152) },
	]
	for c in cases:
		var layout: Dictionary = LayoutController.calculate_layout(c["size"])
		var got_scale := float(layout.get("ui_scale", 0.0))
		if absf(got_scale - float(c["scale"])) > 0.001:
			return { "ok": false, "error": "Expected %s scale %.2f, got %.3f" % [str(c["size"]), float(c["scale"]), got_scale] }
		if layout.get("profile", &"") != c["profile"]:
			return { "ok": false, "error": "Expected %s profile %s, got %s" % [str(c["size"]), str(c["profile"]), str(layout.get("profile", &""))] }
		var logical: Vector2 = layout.get("logical_size", Vector2.ZERO)
		if logical.distance_to(c["logical"]) > 0.01:
			return { "ok": false, "error": "Expected %s logical %s, got %s" % [str(c["size"]), str(c["logical"]), str(logical)] }
	return { "ok": true }

static func _t_mobile_profile_caps() -> Dictionary:
	var phone: Dictionary = LayoutController.calculate_layout(Vector2(1920, 1080), Rect2i(), &"phone")
	if absf(float(phone.get("ui_scale", 0.0)) - 2.0) > 0.001:
		return { "ok": false, "error": "Expected phone scale cap 2.0, got %s" % str(phone.get("ui_scale", 0.0)) }
	if phone.get("logical_size", Vector2.ZERO).distance_to(Vector2(960, 540)) > 0.01:
		return { "ok": false, "error": "Expected phone logical target 960x540, got %s" % str(phone.get("logical_size", Vector2.ZERO)) }
	if not bool(phone.get("is_mobile", false)):
		return { "ok": false, "error": "Expected phone is_mobile=true" }

	var tablet: Dictionary = LayoutController.calculate_layout(Vector2(1920, 1080), Rect2i(), &"tablet")
	if absf(float(tablet.get("ui_scale", 0.0)) - 1.5) > 0.001:
		return { "ok": false, "error": "Expected tablet scale cap 1.5, got %s" % str(tablet.get("ui_scale", 0.0)) }
	if tablet.get("logical_size", Vector2.ZERO).distance_to(Vector2(1280, 720)) > 0.01:
		return { "ok": false, "error": "Expected tablet logical target 1280x720, got %s" % str(tablet.get("logical_size", Vector2.ZERO)) }
	if not bool(tablet.get("is_mobile", false)):
		return { "ok": false, "error": "Expected tablet is_mobile=true" }
	return { "ok": true }

static func _t_safe_area_insets_are_logical() -> Dictionary:
	var layout: Dictionary = LayoutController.calculate_layout(
		Vector2(1920, 1080),
		Rect2i(60, 30, 1800, 1000),
		&"desktop",
		Transform2D(Vector2(0.5, 0.0), Vector2(0.0, 0.5), Vector2(-10.0, -20.0))
	)
	var insets: Vector4 = layout.get("safe_insets", Vector4.ZERO)
	if insets.distance_to(Vector4(30, 15, 30, 25)) > 0.01:
		return { "ok": false, "error": "Expected transformed logical insets (30,15,30,25), got %s" % str(insets) }

	var invalid: Dictionary = LayoutController.calculate_layout(
		Vector2(1280, 720),
		Rect2i(-1, 0, 1280, 720),
		&"desktop"
	)
	if invalid.get("safe_insets", Vector4.ONE) != Vector4.ZERO:
		return { "ok": false, "error": "Expected invalid safe area to produce zero insets" }
	return { "ok": true }

static func _t_expanded_device_regression_matrix() -> Dictionary:
	for c in ResponsiveHelpers.desktop_matrix():
		var layout: Dictionary = LayoutController.calculate_layout(c["size"])
		var result: Dictionary = ResponsiveHelpers.assert_layout_case(layout, c)
		if not bool(result.get("ok", false)):
			return result
	for c in ResponsiveHelpers.device_safe_matrix():
		var scale := float(c["scale"])
		var inverse := Transform2D(Vector2(1.0 / scale, 0.0), Vector2(0.0, 1.0 / scale), Vector2.ZERO)
		var layout: Dictionary = LayoutController.calculate_layout(c["size"], c["safe"], c["device"], inverse)
		var result: Dictionary = ResponsiveHelpers.assert_layout_case(layout, c)
		if not bool(result.get("ok", false)):
			return result
	return { "ok": true }

static func _t_device_profile_detection() -> Dictionary:
	var phone := LayoutController.detect_device_profile(Vector2i(2532, 1170), 460, Vector2i(1280, 720), true)
	if phone != &"phone":
		return { "ok": false, "error": "Expected high-DPI 6in mobile screen to detect phone, got %s" % str(phone) }
	var tablet := LayoutController.detect_device_profile(Vector2i(2732, 2048), 264, Vector2i(1366, 1024), true)
	if tablet != &"tablet":
		return { "ok": false, "error": "Expected high-DPI 13in mobile screen to detect tablet, got %s" % str(tablet) }
	var fallback_phone := LayoutController.detect_device_profile(Vector2i(1920, 840), 0, Vector2i(960, 540), true)
	if fallback_phone != &"phone":
		return { "ok": false, "error": "Expected aspect fallback to detect phone, got %s" % str(fallback_phone) }
	var high_res_fallback_phone := LayoutController.detect_device_profile(Vector2i(2340, 1080), 0, Vector2i(1170, 540), true)
	if high_res_fallback_phone != &"phone":
		return { "ok": false, "error": "Expected high-resolution phone aspect fallback to detect phone, got %s" % str(high_res_fallback_phone) }
	var desktop := LayoutController.detect_device_profile(Vector2i(2560, 1440), 110, Vector2i(1600, 900), false)
	if desktop != &"desktop":
		return { "ok": false, "error": "Expected non-mobile large screen to detect desktop, got %s" % str(desktop) }
	var min_desktop := LayoutController.detect_device_profile(Vector2i(2560, 1440), 110, Vector2i(960, 540), false)
	if min_desktop != &"desktop":
		return { "ok": false, "error": "Expected 960x540 non-mobile window to stay desktop, got %s" % str(min_desktop) }
	return { "ok": true }

static func _t_live_resize_uses_new_safe_transform() -> Dictionary:
	var safe_rect := Rect2i(125, 50, 1795, 1030)
	var stale_from_1600 := Transform2D(Vector2(1.0 / 1.5, 0.0), Vector2(0.0, 1.0 / 1.5), Vector2.ZERO)
	var current_for_1920 := Transform2D(Vector2(1.0 / 1.25, 0.0), Vector2(0.0, 1.0 / 1.25), Vector2.ZERO)
	var stale_layout: Dictionary = LayoutController.calculate_layout(
		Vector2(1920, 1080),
		safe_rect,
		&"desktop",
		stale_from_1600
	)
	var final_layout: Dictionary = LayoutController.calculate_runtime_layout_after_scale(
		Vector2(1920, 1080),
		safe_rect,
		&"desktop",
		current_for_1920
	)
	var stale_insets: Vector4 = stale_layout.get("safe_insets", Vector4.ZERO)
	var final_insets: Vector4 = final_layout.get("safe_insets", Vector4.ZERO)
	if stale_insets.distance_to(Vector4(83.333, 33.333, 0, 0)) > 0.01:
		return { "ok": false, "error": "Stale transform fixture unexpected: %s" % str(stale_insets) }
	if final_insets.distance_to(Vector4(100, 40, 0, 0)) > 0.01:
		return { "ok": false, "error": "Expected resized safe insets to use new 1.25x transform, got %s" % str(final_insets) }
	if final_insets == stale_insets:
		return { "ok": false, "error": "Expected final safe insets to differ from stale transform result" }
	return { "ok": true }

static func _t_wide_bounds_grow_while_ui_scale_caps() -> Dictionary:
	var standard: Dictionary = LayoutController.calculate_layout(Vector2(1920, 1080))
	var ultra: Dictionary = LayoutController.calculate_layout(Vector2(3440, 1440))
	if float(standard.get("ui_scale", 0.0)) != float(ultra.get("ui_scale", 0.0)):
		return { "ok": false, "error": "Expected wide desktop scale cap to remain stable" }
	var standard_size: Vector2 = standard.get("logical_size", Vector2.ZERO)
	var ultra_size: Vector2 = ultra.get("logical_size", Vector2.ZERO)
	if ultra_size.x <= standard_size.x or ultra_size.y <= standard_size.y:
		return { "ok": false, "error": "Expected ultrawide logical/spatial bounds to grow" }
	if standard.get("profile", &"") != &"wide" or ultra.get("profile", &"") != &"wide":
		return { "ok": false, "error": "Expected both large desktop layouts to stay wide profile" }
	return { "ok": true }

static func _t_app_root_layers_and_full_rect_host() -> Dictionary:
	var app_root_scene := load("res://ui/Approot.tscn") as PackedScene
	var root := app_root_scene.instantiate() as Control if app_root_scene != null else null
	if root == null:
		return { "ok": false, "error": "Failed to instantiate AppRoot scene" }
	var content_layer := root.get_node_or_null("ContentLayer") as CanvasLayer
	var modal_layer := root.get_node_or_null("ModalLayer") as CanvasLayer
	var debug_layer := root.get_node_or_null("OverlayRoot") as CanvasLayer
	var screen_host := root.get_node_or_null("ContentLayer/ContentRoot/ScreenHost") as Control
	var fallback_root := root.get_node_or_null("ContentLayer/ContentRoot/FallbackRoot") as Control
	if content_layer == null or content_layer.layer != 10:
		root.free()
		return { "ok": false, "error": "Expected ContentLayer layer 10" }
	if modal_layer == null or modal_layer.layer != 40:
		root.free()
		return { "ok": false, "error": "Expected ModalLayer layer 40" }
	if debug_layer == null or debug_layer.layer != 128:
		root.free()
		return { "ok": false, "error": "Expected OverlayRoot debug/recovery layer 128" }
	if screen_host == null:
		root.free()
		return { "ok": false, "error": "Expected ScreenHost under ContentRoot" }
	if fallback_root == null:
		root.free()
		return { "ok": false, "error": "Expected FallbackRoot under ContentRoot" }
	if screen_host.anchor_left != 0.0 or screen_host.anchor_top != 0.0 or screen_host.anchor_right != 1.0 or screen_host.anchor_bottom != 1.0:
		root.free()
		return { "ok": false, "error": "Expected ScreenHost full rect anchors" }
	if fallback_root.anchor_left != 0.0 or fallback_root.anchor_top != 0.0 or fallback_root.anchor_right != 1.0 or fallback_root.anchor_bottom != 1.0:
		root.free()
		return { "ok": false, "error": "Expected FallbackRoot full rect anchors" }
	root.free()
	return { "ok": true }

static func _t_app_root_layout_forwarding_contract() -> Dictionary:
	var app_root_scene := load("res://ui/Approot.tscn") as PackedScene
	var root := app_root_scene.instantiate() as Control if app_root_scene != null else null
	if root == null:
		return { "ok": false, "error": "Failed to instantiate AppRoot scene" }
	var onboarding := FakeLayoutReceiverScript.new() as Control
	var save_error := FakeLayoutReceiverScript.new() as Control
	root.set("_active_onboarding_screen", onboarding)
	root.set("_save_error_screen", save_error)
	root.add_child(onboarding)
	root.add_child(save_error)
	var action_count := 0
	onboarding.action_requested.connect(func(_action: Dictionary): action_count += 1)
	save_error.action_requested.connect(func(_action: Dictionary): action_count += 1)
	var layout := {
		"profile": &"compact",
		"logical_size": Vector2(960, 540),
		"safe_insets": Vector4(60, 0, 60, 32),
		"ui_scale": 2.0,
		"is_mobile": true,
	}
	root.call("_on_layout_changed", layout)
	var onboarding_layouts: Array = onboarding.get("received_layouts")
	var save_error_layouts: Array = save_error.get("received_layouts")
	if onboarding_layouts.size() != 1:
		root.free()
		return { "ok": false, "error": "Expected layout forwarded once to onboarding receiver" }
	if save_error_layouts.size() != 1:
		root.free()
		return { "ok": false, "error": "Expected layout forwarded once to Save Error receiver" }
	if (onboarding_layouts[0] as Dictionary).get("safe_insets", Vector4.ZERO) != layout["safe_insets"]:
		root.free()
		return { "ok": false, "error": "Onboarding receiver got wrong safe insets" }
	if action_count != 0:
		root.free()
		return { "ok": false, "error": "Layout change emitted an action unexpectedly" }
	root.free()
	return { "ok": true }

# A text field outside an open card takes the focus (the debug menu). Before the repair the card and
# the field took it from each other until the game ended.
static func _t_modal_keeps_focus_from_a_text_field() -> Dictionary:
	var fixture := _make_in_tree_modal_host_fixture()
	var viewport := fixture.get("viewport") as SubViewport
	var host := fixture.get("host") as Control
	if viewport == null or host == null or not host.call("present_modal_for_id", &"card", TestModalFixtureScene, {}):
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Failed to present the fixture card" }
	var field := LineEdit.new()
	viewport.add_child(field)
	var first := viewport.gui_get_focus_owner()
	field.edit()
	host.call("_contain_focus")  # the deferred step of the next frame
	var ok: bool = viewport.gui_get_focus_owner() == first
	_free_modal_host_fixture(fixture)
	return { "ok": ok, "error": "" if ok else "The card did not get its focus back" }


static func _t_modal_host_one_active_contract() -> Dictionary:
	var fixture := _make_in_tree_modal_host_fixture()
	var viewport := fixture.get("viewport") as SubViewport
	var host := fixture.get("host") as Control
	var underlying := fixture.get("underlying") as Button
	if viewport == null or host == null or underlying == null:
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Failed to create in-tree ModalHost fixture" }
	if not host.is_node_ready():
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "ModalHost fixture did not enter the tree and run _ready" }
	var scene_a := TestModalFixtureScene
	var scene_b := _make_basic_modal_scene()
	var dim_backdrop := host.get_node("DimBackdrop") as Control
	var input_blocker := host.get_node("InputBlocker") as Control
	if dim_backdrop.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected DimBackdrop to ignore input" }
	if input_blocker.mouse_filter != Control.MOUSE_FILTER_STOP:
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected full-root input blocker to stop input" }
	underlying.grab_focus()
	if viewport.gui_get_focus_owner() != underlying:
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected underlying control to own focus before modal presentation" }
	if not host.call("present_modal_for_id", &"first", scene_a, { "value": 1 }):
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected first modal to present" }
	var active := host.get("_active_modal") as Control
	if active == null or int(active.get("present_calls")) != 1 or int((active.get("last_payload") as Dictionary).get("value", 0)) != 1:
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected modal present(payload) to be called with value 1" }
	if not host.visible or not host.has_active_modal():
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected host visible with active modal" }
	if host.call("active_modal_id") != &"first":
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected active modal id to be first" }
	var first_button := active.get_node_or_null("%FirstButton") as Button
	var second_button := active.get_node_or_null("%SecondButton") as Button
	if first_button == null or second_button == null or viewport.gui_get_focus_owner() != first_button:
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected modal presentation to focus its safest first authored action" }
	second_button.grab_focus()
	if viewport.gui_get_focus_owner() != second_button:
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected second modal action to accept focus before refresh" }
	if not host.call("present_modal_for_id", &"first", scene_a, { "value": 2 }):
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected same modal id to update active modal" }
	active = host.get("_active_modal") as Control
	if active == null or int(active.get("present_calls")) != 2 or int((active.get("last_payload") as Dictionary).get("value", 0)) != 2:
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected same-ID update to call present(payload) on active modal" }
	if viewport.gui_get_focus_owner() != second_button:
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Same-ID refresh stole valid focus from the current modal action" }
	if host.call("present_modal_for_id", &"second", scene_b, {}):
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected different modal id to be rejected while one is active" }
	if host.call("active_modal_id") != &"first":
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected rejected different id not to disturb active modal" }
	underlying.grab_focus()
	if viewport.gui_get_focus_owner() == underlying or not _is_descendant_of(viewport.gui_get_focus_owner(), active):
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected focus trap to return external focus to an action inside the modal" }
	var dismissed_instance := active
	host.call("dismiss_modal")
	if host.visible or host.has_active_modal():
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected host hidden after dismiss" }
	if dismissed_instance != null and is_instance_valid(dismissed_instance) and dismissed_instance.visible:
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected outgoing modal hidden before queued deletion" }
	if viewport.gui_get_focus_owner() != underlying:
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected dismiss to restore focus to the control active before modal presentation" }
	_free_modal_host_fixture(fixture)
	return { "ok": true }

static func _t_modal_host_backdrop_and_trap_contract() -> Dictionary:
	var fixture := _make_in_tree_modal_host_fixture()
	var viewport := fixture.get("viewport") as SubViewport
	var host := fixture.get("host") as Control
	var underlying := fixture.get("underlying") as Button
	var input_probe := fixture.get("input_probe") as _UnhandledInputProbe
	if viewport == null or host == null or underlying == null or input_probe == null:
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Failed to create in-tree ModalHost input fixture" }
	var dim_backdrop := host.get_node("DimBackdrop") as Control
	var input_blocker := host.get_node("InputBlocker") as Control
	var modal_slot := host.get_node("InputBlocker/ModalSlot") as Control
	if dim_backdrop.anchor_left != 0.0 or dim_backdrop.anchor_top != 0.0 or dim_backdrop.anchor_right != 1.0 or dim_backdrop.anchor_bottom != 1.0:
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected modal backdrop full viewport anchors" }
	if input_blocker.anchor_left != 0.0 or input_blocker.anchor_top != 0.0 or input_blocker.anchor_right != 1.0 or input_blocker.anchor_bottom != 1.0:
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected modal input blocker full viewport anchors" }
	if modal_slot.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected ModalSlot to ignore pointer input outside modal content" }
	var underlying_presses := 0
	underlying.pressed.connect(func(): underlying_presses += 1)
	underlying.grab_focus()
	if not host.call("present_modal_for_id", &"fixture", TestModalFixtureScene, { "value": 7 }):
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected fixture modal to present" }
	var active := host.get("_active_modal") as Control
	if active == null:
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected active modal instance" }
	var first_button := active.get_node_or_null("%FirstButton") as Button
	var second_button := active.get_node_or_null("%SecondButton") as Button
	if first_button == null or second_button == null or first_button.focus_mode == Control.FOCUS_NONE:
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected authored focusable controls inside modal fixture" }
	var pointer_position := Vector2(72, 52)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = pointer_position
	press.global_position = pointer_position
	press.pressed = true
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = pointer_position
	release.global_position = pointer_position
	release.pressed = false
	viewport.push_input(press)
	viewport.push_input(release)
	if underlying_presses != 0:
		host.dismiss_modal()
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Full-root modal blocker allowed pointer activation beneath the modal" }
	var blocked_action := InputEventAction.new()
	blocked_action.action = &"ui_cancel"
	blocked_action.pressed = true
	viewport.push_input(blocked_action)
	if input_probe.action_count != 0:
		host.dismiss_modal()
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "ModalHost allowed a global action to reach underlying unhandled input" }
	var actions: Array[Dictionary] = []
	host.action_requested.connect(func(action: Dictionary): actions.append(action.duplicate(true)))
	active.action_requested.emit({ "type": "fixture.action", "value": 7 })
	if actions.size() != 1 or str(actions[0].get("type", "")) != "fixture.action" or int(actions[0].get("value", 0)) != 7:
		host.dismiss_modal()
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected ModalHost to forward modal action signal with payload-derived value" }
	active.dismiss_requested.emit()
	if host.has_active_modal() or host.visible:
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected dismiss signal to close active modal" }
	_free_modal_host_fixture(fixture)
	return { "ok": true }

static func _t_modal_dismissal_notifies_owner_once() -> Dictionary:
	var app_root_scene := load("res://ui/Approot.tscn") as PackedScene
	var app_root := app_root_scene.instantiate() as Control if app_root_scene != null else null
	if app_root == null:
		return { "ok": false, "error": "Failed to instantiate AppRoot scene" }
	var fixture := _make_in_tree_modal_host_fixture()
	var host := fixture.get("host") as Control
	var shell_a := _TestModalShell.new()
	var shell_b := _TestModalShell.new()
	var scene_a := TestModalFixtureScene
	var scene_b := _make_basic_modal_scene()
	if host == null or not host.is_node_ready():
		app_root.free()
		shell_a.free()
		shell_b.free()
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected owner-notification test to use a ready in-tree ModalHost" }
	shell_a.scene_by_id[&"first"] = scene_a
	shell_b.scene_by_id[&"first"] = scene_a
	shell_b.scene_by_id[&"second"] = scene_b
	app_root.modal_host = host
	host.connect("modal_dismissed", Callable(app_root, "_on_modal_dismissed"))
	if not bool(app_root.call("_present_shell_modal", &"first", { "value": 1 }, shell_a)):
		app_root.free()
		shell_a.free()
		shell_b.free()
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected first shell modal request to present" }
	if not bool(app_root.call("_present_shell_modal", &"first", { "value": 2 }, shell_a)):
		app_root.free()
		shell_a.free()
		shell_b.free()
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected owning shell same-ID request to refresh active modal" }
	if bool(app_root.call("_present_shell_modal", &"first", { "value": 3 }, shell_b)):
		app_root.free()
		shell_a.free()
		shell_b.free()
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected cross-shell same-ID request to be rejected" }
	if bool(app_root.call("_present_shell_modal", &"second", {}, shell_b)):
		app_root.free()
		shell_a.free()
		shell_b.free()
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected different-ID request to be rejected while first is active" }
	if host.call("active_modal_id") != &"first":
		app_root.free()
		shell_a.free()
		shell_b.free()
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected rejected request not to disturb active modal ID" }
	if shell_a.accepted_requests.size() != 2:
		app_root.free()
		shell_a.free()
		shell_b.free()
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected owner to receive initial and same-ID acceptance callbacks" }
	if int((shell_a.accepted_requests[1].get("payload", {}) as Dictionary).get("value", 0)) != 2:
		app_root.free()
		shell_a.free()
		shell_b.free()
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected same-ID acceptance to carry refreshed payload" }
	if not shell_b.accepted_requests.is_empty():
		app_root.free()
		shell_a.free()
		shell_b.free()
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Rejected shell must not receive modal acceptance" }
	host.call("dismiss_modal")
	host.call("dismiss_modal")
	if shell_a.dismissed_ids != [&"first"]:
		app_root.free()
		shell_a.free()
		shell_b.free()
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected original owner to receive one dismissal, got %s" % str(shell_a.dismissed_ids) }
	if not shell_b.dismissed_ids.is_empty():
		app_root.free()
		shell_a.free()
		shell_b.free()
		_free_modal_host_fixture(fixture)
		return { "ok": false, "error": "Expected rejected/same-ID requester not to replace original owner" }
	app_root.free()
	shell_a.free()
	shell_b.free()
	_free_modal_host_fixture(fixture)
	return { "ok": true }

static func _t_onboarding_boot_safe_frames_and_targets() -> Dictionary:
	var phone_case: Dictionary = ResponsiveHelpers.device_safe_matrix()[1]
	var inverse := Transform2D(Vector2(0.5, 0.0), Vector2(0.0, 0.5), Vector2.ZERO)
	var layout: Dictionary = LayoutController.calculate_layout(phone_case["size"], phone_case["safe"], phone_case["device"], inverse)
	var scenes: Array[PackedScene] = [
		SaveErrorScene,
		InvocationScene,
		AnansiScene,
		ForgottenNameScene,
		FirstSanctumScene,
		SanctumNamingScene,
		KeeperIntroScene,
	]
	for scene in scenes:
		var result: Dictionary = ResponsiveHelpers.inspect_scene_controls(scene, layout)
		if not bool(result.get("ok", false)):
			return result
	return { "ok": true }

static func _t_onboarding_boot_scroll_and_cta_contract() -> Dictionary:
	var save_scroll: Dictionary = ResponsiveHelpers.assert_scroll_present(SaveErrorScene, NodePath("SafeFrame/ScrollContainer"))
	if not bool(save_scroll.get("ok", false)):
		return save_scroll
	var meeting_scroll: Dictionary = ResponsiveHelpers.assert_scroll_present(ForgottenNameScene, NodePath("SafeFrame/ContentRoot/MeetingRoot/InfoScroll"))
	if not bool(meeting_scroll.get("ok", false)):
		return meeting_scroll
	var meeting_cta: Dictionary = ResponsiveHelpers.assert_button_outside_scroll(ForgottenNameScene, &"MeetingContinue")
	if not bool(meeting_cta.get("ok", false)):
		return meeting_cta
	var keeper_scroll: Dictionary = ResponsiveHelpers.assert_scroll_present(KeeperIntroScene, NodePath("SafeFrame/ContentRoot/NarratorPanel/NarratorMargin/NarratorVBox/BodyScroll"))
	if not bool(keeper_scroll.get("ok", false)):
		return keeper_scroll
	var keeper_cta: Dictionary = ResponsiveHelpers.assert_button_outside_scroll(KeeperIntroScene, &"CtaButton")
	if not bool(keeper_cta.get("ok", false)):
		return keeper_cta
	return { "ok": true }

static func _t_realm_modal_living_tree_contrast_and_buttons() -> Dictionary:
	var fixture_host := _ready_fixture_host()
	if fixture_host == null:
		return { "ok": false, "error": "Ready fixture host unavailable for realm modal contrast test" }
	var viewport := SubViewport.new()
	viewport.size = Vector2i(960, 540)
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	fixture_host.add_child(viewport)
	var layout := {
		"profile": &"compact",
		"logical_size": Vector2(960, 540),
		"safe_insets": Vector4.ZERO,
	}
	var cases: Array[Dictionary] = [
		{
			"name": "PrebattleModal",
			"scene": PrebattleModalScene,
			"payload": {
				"layout": layout,
				"objective_label": "Recover the stolen story",
				"intro_line": "The grove holds its breath.",
				"enter_action": { "type": "combat.start" },
				"retreat_action": { "type": "combat.retreat" },
				"retreat_enabled": true,
				"retreat_label": "Retreat",
			},
			"pairs": [
				["SafeFrame/Center/Card/Content/ObjectiveLabel", "SafeFrame/Center/Card"],
				["SafeFrame/Center/Card/Content/IntroLineLabel", "SafeFrame/Center/Card"],
			],
			"primary": ["SafeFrame/Center/Card/Content/ButtonRow/EnterCombatButton"],
			"secondary": ["SafeFrame/Center/Card/Content/ButtonRow/RetreatButton"],
		},
		{
			"name": "EngagementModal",
			"scene": EngagementModalScene,
			"payload": {
				"layout": layout,
				"pending": {
					"revealed": true,
					"is_objective": false,
					"type": "combat",
				},
				"engage_action": { "type": "stage.engage_situation" },
				"ignore_action": { "type": "stage.ignore_situation" },
			},
			"pairs": [
				["SafeFrame/Center/Card/Content/TitleLabel", "SafeFrame/Center/Card"],
				["SafeFrame/Center/Card/Content/BodyLabel", "SafeFrame/Center/Card"],
			],
			"primary": ["SafeFrame/Center/Card/Content/ButtonRow/PrimaryButton"],
			"secondary": ["SafeFrame/Center/Card/Content/ButtonRow/SecondaryButton"],
		},
		{
			"name": "ContactModal",
			"scene": ContactModalScene,
			"payload": {
				"layout": layout,
				"contact": {
					"name": "Ama",
					"role_label": "Witness",
					"npc_line": "The road remembers every footstep.",
					"fear": 50,
					"morale": 50,
				},
				"data": {
					"contact_responses": [{
						"echo_id": "echo.ama",
						"echo_name": "Akua",
						"calling": "Keeper",
						"emotional_status": "grounded",
						"response_text": "Then let us answer with care.",
					}],
				},
				"actions": {
					"cta.disengage_contact": { "type": "stage.disengage_contact" },
					"cta.speak_response.echo.ama": { "type": "stage.speak_response" },
				},
			},
			"pairs": [
				["SafeFrame/Center/Card/Content/NameLabel", "SafeFrame/Center/Card"],
				["SafeFrame/Center/Card/Content/BodyScroll/Body/NPCZone/NPCZoneContent/LineLabel", "SafeFrame/Center/Card/Content/BodyScroll/Body/NPCZone"],
				["SafeFrame/Center/Card/Content/BodyScroll/Body/Options/OptionCard0/CardContent/EchoNameLabel", "SafeFrame/Center/Card/Content/BodyScroll/Body/Options/OptionCard0"],
				["SafeFrame/Center/Card/Content/BodyScroll/Body/Options/OptionCard0/CardContent/ResponseLabel", "SafeFrame/Center/Card/Content/BodyScroll/Body/Options/OptionCard0"],
			],
			"primary": ["SafeFrame/Center/Card/Content/ButtonRow/ConfirmButton"],
			"secondary": ["SafeFrame/Center/Card/Content/ButtonRow/DisengageButton"],
		},
		{
			"name": "SituationModal",
			"scene": SituationModalScene,
			"payload": {
				"layout": layout,
				"result": {
					"type": "omen",
					"result_text": "The sign settles into memory.",
				},
			},
			"pairs": [
				["SafeFrame/Center/Card/Content/TitleLabel", "SafeFrame/Center/Card"],
				["SafeFrame/Center/Card/Content/BodyLabel", "SafeFrame/Center/Card"],
			],
			"primary": ["SafeFrame/Center/Card/Content/ContinueButton"],
			"secondary": [],
		},
	]
	for case in cases:
		var root := (case["scene"] as PackedScene).instantiate() as Control
		if root == null:
			viewport.free()
			return { "ok": false, "error": "Failed to instantiate %s" % str(case["name"]) }
		root.theme = LivingTreeTheme
		viewport.add_child(root)
		root.call("present", case["payload"])
		_force_control_layout(root)
		for pair_v in case["pairs"]:
			var pair: Array = pair_v
			var label := root.get_node_or_null(NodePath(str(pair[0]))) as Label
			var panel := root.get_node_or_null(NodePath(str(pair[1]))) as PanelContainer
			if label == null or panel == null:
				root.free()
				viewport.free()
				return { "ok": false, "error": "%s contrast fixture path missing: %s" % [str(case["name"]), str(pair)] }
			var ratio := _contrast_ratio(label.get_theme_color("font_color"), _effective_panel_color(panel))
			if ratio < 4.5:
				root.free()
				viewport.free()
				return { "ok": false, "error": "%s %s contrast %.2f is below 4.5:1" % [str(case["name"]), label.name, ratio] }
		for path_v in case["primary"]:
			var button := root.get_node_or_null(NodePath(str(path_v))) as Button
			var failure := _assert_realm_primary_button(button, str(case["name"]))
			if not failure.is_empty():
				root.free()
				viewport.free()
				return { "ok": false, "error": failure }
		for path_v in case["secondary"]:
			var button := root.get_node_or_null(NodePath(str(path_v))) as Button
			var card := root.get_node("SafeFrame/Center/Card") as PanelContainer
			var failure := _assert_realm_secondary_button(button, _effective_panel_color(card), str(case["name"]))
			if not failure.is_empty():
				root.free()
				viewport.free()
				return { "ok": false, "error": failure }
		root.free()
	viewport.free()
	return { "ok": true }

static func _t_blocking_modal_living_tree_cta_styles() -> Dictionary:
	var fixture_host := _ready_fixture_host()
	if fixture_host == null:
		return { "ok": false, "error": "Ready fixture host unavailable for blocking modal CTA test" }
	var viewport := SubViewport.new()
	viewport.size = Vector2i(960, 540)
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	fixture_host.add_child(viewport)
	var cases: Array[Dictionary] = [
		{
			"name": "ReturnHomeModal",
			"scene": ReturnHomeModalScene,
			"surface": "SafeFrame/Center/Card",
			"labels": [
				["SafeFrame/Center/Card/Content/TitleLabel", &"RealmModalTitle"],
				["SafeFrame/Center/Card/Content/SubtitleLabel", &"RealmModalMeta"],
				["SafeFrame/Center/Card/Content/BodyLabel", &"RealmModalBody"],
			],
			"buttons": [
				["SafeFrame/Center/Card/Content/ContinueButton", &"RealmModalPrimaryButton"],
			],
		},
		{
			"name": "CallingInfoModal",
			"scene": CallingInfoModalScene,
			"surface": "SafeFrame/Center/Panel",
			"labels": [],
			"buttons": [
				["SafeFrame/Center/Panel/Margin/Root/CallingInfoClose", &"SanctumModalPrimaryButton"],
			],
		},
		{
			"name": "CompanionInviteModal",
			"scene": CompanionInviteModalScene,
			"surface": "SafeFrame/Center/CompanionInviteCard",
			"labels": [],
			"buttons": [
				["SafeFrame/Center/CompanionInviteCard/CompanionInviteMargin/CompanionInviteVBox/CompanionButtonRow/CompanionDeclineButton", &"SanctumModalSecondaryDarkButton"],
				["SafeFrame/Center/CompanionInviteCard/CompanionInviteMargin/CompanionInviteVBox/CompanionButtonRow/CompanionAcceptButton", &"SanctumModalPrimaryButton"],
			],
		},
		{
			"name": "InstitutionDetailModal",
			"scene": InstitutionDetailModalScene,
			"surface": "SafeFrame/Center/Panel",
			"labels": [],
			"buttons": [
				["SafeFrame/Center/Panel/Margin/Stack/BodyScroll/BodyStack/InstDetailOccupantList/OccupantRowTemplate/OccupantRemoveButton", &"SanctumModalSecondaryWarmButton"],
				["SafeFrame/Center/Panel/Margin/Stack/BodyScroll/BodyStack/EchoAssignPicker/PickerMargin/PickerStack/PickerList/PickerRowTemplate", &"SanctumModalSecondaryWarmButton"],
				["SafeFrame/Center/Panel/Margin/Stack/BodyScroll/BodyStack/EchoAssignPicker/PickerMargin/PickerStack/PickerCancelButton", &"SanctumModalSecondaryWarmButton"],
				["SafeFrame/Center/Panel/Margin/Stack/FooterButtons/InstDetailAssignButton", &"SanctumModalPrimaryButton"],
				["SafeFrame/Center/Panel/Margin/Stack/FooterButtons/InstDetailEstablishButton", &"SanctumModalPrimaryButton"],
				["SafeFrame/Center/Panel/Margin/Stack/FooterButtons/InstDetailBackButton", &"SanctumModalSecondaryWarmButton"],
			],
		},
		{
			"name": "VowMomentModal",
			"scene": VowMomentModalScene,
			"surface": "SafeFrame/Center/Panel",
			"labels": [],
			"buttons": [
				["SafeFrame/Center/Panel/Margin/Root/ButtonRow/SecondaryButton", &"SanctumModalSecondaryDarkButton"],
				["SafeFrame/Center/Panel/Margin/Root/ButtonRow/PrimaryButton", &"SanctumModalPrimaryButton"],
			],
		},
		{
			"name": "RankUpOverlay",
			"scene": RankUpOverlayScene,
			"surface": "SafeFrame/Center/Panel",
			"labels": [],
			"buttons": [
				["SafeFrame/Center/Panel/Margin/Root/ConfirmPanel/ButtonRow/CancelButton", &"SanctumModalSecondaryWarmButton"],
				["SafeFrame/Center/Panel/Margin/Root/ConfirmPanel/ButtonRow/ConfirmButton", &"SanctumModalPrimaryButton"],
				["SafeFrame/Center/Panel/Margin/Root/RevealPanel/ContinueButton", &"SanctumModalPrimaryButton"],
				["SafeFrame/Center/Panel/Margin/Root/CallingPanel/ConfirmCallingButton", &"SanctumModalPrimaryButton"],
				["SafeFrame/Center/Panel/Margin/Root/CallingPanel/DeferButton", &"SanctumModalSecondaryWarmButton"],
			],
		},
		{
			"name": "SummonRevealOverlay",
			"scene": SummonRevealOverlayScene,
			"surface": "SafeFrame/Center/Panel",
			"labels": [],
			"buttons": [
				["SafeFrame/Center/Panel/PanelMargin/Root/ButtonRow/NavButtons/PrevButton", &"SanctumModalSecondaryWarmButton"],
				["SafeFrame/Center/Panel/PanelMargin/Root/ButtonRow/NavButtons/NextButton", &"SanctumModalSecondaryWarmButton"],
				["SafeFrame/Center/Panel/PanelMargin/Root/ButtonRow/DismissButton", &"SanctumModalPrimaryButton"],
			],
		},
	]
	for case in cases:
		var root := (case["scene"] as PackedScene).instantiate() as Control
		if root == null:
			viewport.free()
			return { "ok": false, "error": "Failed to instantiate %s" % str(case["name"]) }
		root.theme = LivingTreeTheme
		viewport.add_child(root)
		root.visible = true
		_force_control_layout(root)
		var surface := root.get_node_or_null(NodePath(str(case["surface"]))) as Control
		if surface == null:
			root.free()
			viewport.free()
			return { "ok": false, "error": "%s card surface is missing" % str(case["name"]) }
		var surface_color := _effective_panel_color(surface)
		for label_v in case["labels"]:
			var label_case: Array = label_v
			var label := root.get_node_or_null(NodePath(str(label_case[0]))) as Label
			var expected_variation: StringName = label_case[1]
			if label == null or label.theme_type_variation != expected_variation:
				root.free()
				viewport.free()
				return { "ok": false, "error": "%s label role is unresolved at %s" % [str(case["name"]), str(label_case[0])] }
			var label_ratio := _contrast_ratio(label.get_theme_color("font_color"), surface_color)
			if label_ratio < 4.5:
				root.free()
				viewport.free()
				return { "ok": false, "error": "%s %s contrast %.2f is below 4.5:1" % [str(case["name"]), label.name, label_ratio] }
		for button_v in case["buttons"]:
			var button_case: Array = button_v
			var button := root.get_node_or_null(NodePath(str(button_case[0]))) as Button
			var expected_variation: StringName = button_case[1]
			var failure := _assert_scoped_modal_button(button, expected_variation, surface_color, str(case["name"]))
			if not failure.is_empty():
				root.free()
				viewport.free()
				return { "ok": false, "error": failure }
		root.free()
	viewport.free()
	return { "ok": true }

static func _t_resolve_modal_geometry_compact_and_wide() -> Dictionary:
	var fixture_host := _ready_fixture_host()
	if fixture_host == null:
		return { "ok": false, "error": "Ready fixture host unavailable for Resolve geometry test" }
	var viewport := SubViewport.new()
	viewport.size = Vector2i(960, 540)
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	fixture_host.add_child(viewport)
	var resolve := ResolveScene.instantiate() as Control
	if resolve == null:
		viewport.free()
		return { "ok": false, "error": "Failed to instantiate ResolveScreen" }
	resolve.theme = LivingTreeTheme
	viewport.add_child(resolve)
	var breakdown: Array = []
	for i in range(14):
		breakdown.append({
			"label": "Recovered thread %02d" % i,
			"delta": 1 + i,
			"currency": "ase",
		})
	resolve.call("present", {
		"layout": {
			"profile": &"compact",
			"logical_size": Vector2(960, 540),
			"safe_insets": Vector4.ZERO,
		},
		"snapshot": {
			"type": "flow.resolve",
			"meta": { "t": 1 },
			"data": {
				"victory": true,
				"reason": "all_enemies_defeated",
				"summary_line": "The party returns carrying the recovered story.",
				"rank": "A",
				"ase_awarded": 120,
				"enemies_defeated": 7,
				"echoes_survived": 4,
				"round_ended": 8,
				"reward_breakdown": breakdown,
				"ledger_seen": false,
				"emotion_summary": [],
			},
			"actions": {
				"cta.continue": { "type": "flow.go_state", "label": "To Sanctum" },
				"cta.next_stage": { "type": "flow.go_state", "label": "Continue" },
			},
		},
	})
	_force_control_layout(resolve)
	var card := resolve.get_node_or_null("%ResultCard") as Control
	var header := resolve.get_node_or_null("%HeaderSection") as VBoxContainer
	var scroll := resolve.get_node_or_null("%ScrollContainer") as ScrollContainer
	var content := resolve.get_node_or_null("%CardContent") as VBoxContainer
	var footer := resolve.get_node_or_null("%ButtonRow") as HBoxContainer
	var footer_surface := resolve.get_node_or_null("%FooterSurface") as PanelContainer
	var primary := resolve.get_node_or_null("%NextStageButton") as Button
	var secondary := resolve.get_node_or_null("%SanctumButton") as Button
	if card == null or header == null or scroll == null or content == null or footer == null or footer_surface == null or primary == null or secondary == null:
		resolve.free()
		viewport.free()
		return { "ok": false, "error": "Resolve authored card/header/body/footer controls are incomplete" }
	if _is_descendant_of(header, scroll) or _is_descendant_of(footer, scroll):
		resolve.free()
		viewport.free()
		return { "ok": false, "error": "Resolve header/footer must remain fixed outside BodyScroll" }
	var compact_card_rect := card.get_global_rect()
	if compact_card_rect.position.x < 16.0 or compact_card_rect.position.y < 16.0 \
			or compact_card_rect.end.x > 944.0 or compact_card_rect.end.y > 524.0:
		resolve.free()
		viewport.free()
		return { "ok": false, "error": "Resolve compact card escaped the 16-unit safe frame: %s" % str(compact_card_rect) }
	if compact_card_rect.size.x < 660.0 or compact_card_rect.size.x > 700.0:
		resolve.free()
		viewport.free()
		return { "ok": false, "error": "Resolve compact card width %.1f did not use the available view" % compact_card_rect.size.x }
	if scroll.size.x < compact_card_rect.size.x - 80.0 or content.size.x < scroll.size.x - 24.0:
		resolve.free()
		viewport.free()
		return { "ok": false, "error": "Resolve compact body collapsed horizontally; card=%.1f scroll=%.1f content=%.1f" % [compact_card_rect.size.x, scroll.size.x, content.size.x] }
	if footer.size.y > 72.0 or primary.size.y > 72.0 or secondary.size.y > 72.0:
		resolve.free()
		viewport.free()
		return { "ok": false, "error": "Resolve footer button expanded vertically; footer=%.1f primary=%.1f secondary=%.1f" % [footer.size.y, primary.size.y, secondary.size.y] }
	if primary.custom_minimum_size.y < 56.0 or secondary.custom_minimum_size.y < 56.0:
		resolve.free()
		viewport.free()
		return { "ok": false, "error": "Resolve footer actions are below the 56-unit target" }
	var vbar := scroll.get_v_scroll_bar()
	if vbar == null or vbar.max_value <= vbar.page:
		resolve.free()
		viewport.free()
		return { "ok": false, "error": "Resolve long compact content does not produce reachable vertical scrolling" }
	var compact_button_height := primary.size.y
	viewport.size = Vector2i(1536, 864)
	resolve.call("set_layout", {
		"profile": &"wide",
		"logical_size": Vector2(1536, 864),
		"safe_insets": Vector4.ZERO,
	})
	_force_control_layout(resolve)
	var wide_card_rect := card.get_global_rect()
	if wide_card_rect.size.x < 820.0 or wide_card_rect.size.x > 860.0:
		resolve.free()
		viewport.free()
		return { "ok": false, "error": "Resolve wide card did not hold its readable 840-unit cap: %.1f" % wide_card_rect.size.x }
	if wide_card_rect.size.x <= compact_card_rect.size.x or scroll.size.x <= 700.0:
		resolve.free()
		viewport.free()
		return { "ok": false, "error": "Resolve wide profile did not expose a wider body" }
	if absf(primary.size.y - compact_button_height) > 0.5:
		resolve.free()
		viewport.free()
		return { "ok": false, "error": "Resolve primary action scaled vertically between compact and wide" }
	var primary_failure := _assert_realm_primary_button(primary, "ResolveScreen")
	var secondary_failure := _assert_realm_secondary_button(secondary, _effective_panel_color(footer_surface), "ResolveScreen")
	resolve.free()
	viewport.free()
	if not primary_failure.is_empty():
		return { "ok": false, "error": primary_failure }
	if not secondary_failure.is_empty():
		return { "ok": false, "error": secondary_failure }
	return { "ok": true }

static func _assert_realm_primary_button(button: Button, owner_name: String) -> String:
	if button == null:
		return "%s primary button missing" % owner_name
	if button.theme_type_variation != &"RealmModalPrimaryButton":
		return "%s primary button does not use scoped RealmModalPrimaryButton" % owner_name
	var normal := button.get_theme_stylebox("normal") as StyleBoxFlat
	var focus := button.get_theme_stylebox("focus") as StyleBoxFlat
	if normal == null or focus == null:
		return "%s primary button styles are unresolved" % owner_name
	if normal.bg_color.a < 0.95:
		return "%s primary button is not a filled gold action" % owner_name
	var normal_ratio := _contrast_ratio(button.get_theme_color("font_color"), normal.bg_color)
	var focus_ratio := _contrast_ratio(button.get_theme_color("font_focus_color"), focus.bg_color)
	if normal_ratio < 4.5 or focus_ratio < 4.5:
		return "%s primary button contrast failed; normal=%.2f focus=%.2f" % [owner_name, normal_ratio, focus_ratio]
	return ""

static func _assert_realm_secondary_button(button: Button, surface: Color, owner_name: String) -> String:
	if button == null:
		return "%s secondary button missing" % owner_name
	if button.theme_type_variation != &"RealmModalSecondaryButton":
		return "%s secondary button does not use scoped RealmModalSecondaryButton" % owner_name
	var normal := button.get_theme_stylebox("normal") as StyleBoxFlat
	if normal == null:
		return "%s secondary button style is unresolved" % owner_name
	if normal.bg_color.a > 0.15:
		return "%s secondary button incorrectly uses a filled gold surface" % owner_name
	if normal.border_color.a < 0.7:
		return "%s secondary button is missing its gold border" % owner_name
	var composite := _composite_over(normal.bg_color, surface)
	var ratio := _contrast_ratio(button.get_theme_color("font_color"), composite)
	if ratio < 4.5:
		return "%s secondary button contrast %.2f is below 4.5:1" % [owner_name, ratio]
	return ""

static func _assert_scoped_modal_button(
	button: Button,
	expected_variation: StringName,
	surface: Color,
	owner_name: String
) -> String:
	if button == null:
		return "%s CTA is missing" % owner_name
	if button.theme_type_variation != expected_variation:
		return "%s %s uses %s instead of scoped %s" % [
			owner_name,
			button.name,
			str(button.theme_type_variation),
			str(expected_variation),
		]
	var normal := button.get_theme_stylebox("normal") as StyleBoxFlat
	var focus := button.get_theme_stylebox("focus") as StyleBoxFlat
	if normal == null or focus == null:
		return "%s %s has an unresolved normal or focus style" % [owner_name, button.name]
	var is_primary := expected_variation == &"RealmModalPrimaryButton" or expected_variation == &"SanctumModalPrimaryButton"
	if is_primary:
		if normal.bg_color.a < 0.95 or focus.bg_color.a < 0.95:
			return "%s %s primary action is not filled in normal and focus states" % [owner_name, button.name]
	else:
		if normal.bg_color.a > 0.15 or focus.bg_color.a > 0.2:
			return "%s %s secondary action is too visually filled" % [owner_name, button.name]
		if normal.border_color.a < 0.7 or focus.border_color.a < 0.7:
			return "%s %s secondary action lacks a resolved border" % [owner_name, button.name]
	var normal_surface := _composite_over(normal.bg_color, surface)
	var focus_surface := _composite_over(focus.bg_color, surface)
	var normal_ratio := _contrast_ratio(button.get_theme_color("font_color"), normal_surface)
	var focus_ratio := _contrast_ratio(button.get_theme_color("font_focus_color"), focus_surface)
	if normal_ratio < 4.5 or focus_ratio < 4.5:
		return "%s %s CTA contrast failed; normal=%.2f focus=%.2f" % [
			owner_name,
			button.name,
			normal_ratio,
			focus_ratio,
		]
	return ""

static func _input_viewport(window: Vector2i) -> SubViewport:
	var fixture_host := _ready_fixture_host()
	if fixture_host == null:
		return null
	var viewport := SubViewport.new()
	viewport.size = window
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	fixture_host.add_child(viewport)
	return viewport

static func _push_mouse(viewport: SubViewport, pos: Vector2, pressed: bool, device := 0) -> void:
	var event := InputEventMouseButton.new()
	event.device = device
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = pos
	event.global_position = pos
	event.pressed = pressed
	viewport.push_input(event)

static func _push_click(viewport: SubViewport, pos: Vector2) -> void:
	_push_mouse(viewport, pos, true)
	_push_mouse(viewport, pos, false)

## A real press reaches the game as a touch and a mouse event: one of the two is the engine's copy (device -1).
static func _push_press_with_twin(viewport: SubViewport, pos: Vector2, from_touch: bool) -> void:
	for pressed in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.device = 0 if from_touch else -1
		touch.position = pos
		touch.pressed = pressed
		viewport.push_input(touch)
		_push_mouse(viewport, pos, pressed, -1 if from_touch else 0)

## The Keeper intro with its one line already typed, so the CTA shows.
static func _typed_keeper_intro(viewport: SubViewport, step: String) -> KeeperIntroScreen:
	var screen := KeeperIntroScene.instantiate() as KeeperIntroScreen
	viewport.add_child(screen)
	screen.set_layout({ "profile": &"standard", "safe_insets": Vector4.ZERO, "logical_size": Vector2(viewport.size) })
	screen.set_snapshot({ "type": "flow.keeper_thread_return", "actions": { "cta.continue": { "type": "fixture.continue", "label": "Continue" } },
		"data": { "step": step, "title": "Title", "lines": [""], "selected_virtue": "courage", "first_thread_id": "t1", "ase_flame": {} } })
	screen.call("_stop_typewriter")
	screen.call("_on_typewriter_finished")
	_force_control_layout(screen)
	return screen

static func _t_keeper_intro_body_text_uses_the_width() -> Dictionary:
	var errors: Array[String] = []
	for window in _CLICK_SIZES:
		var viewport := _input_viewport(window)
		if viewport == null:
			return { "ok": false, "error": "fixture host missing" }
		var screen := _typed_keeper_intro(viewport, "call")
		var label := screen.get_node("%BodyLabel") as Label
		var scroll := label.get_parent() as ScrollContainer
		label.text = "The house is quiet tonight. Someone is waiting at the door, and they want to know if you will let them in."
		_force_control_layout(screen)
		var bar := scroll.get_v_scroll_bar().get_combined_minimum_size().x
		if label.size.x < scroll.size.x - bar - 0.5:
			errors.append("%s: body is %.1f wide in a %.1f scroll area" % [window, label.size.x, scroll.size.x])
		if label.get_line_count() > 3:
			errors.append("%s: one sentence takes %d lines" % [window, label.get_line_count()])
		viewport.free()
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }

static func _t_keeper_intro_thread_lane_lets_clicks_through() -> Dictionary:
	var errors: Array[String] = []
	for window in _CLICK_SIZES:
		for step in ["thread_returns", "first_weaving"]:
			var viewport := _input_viewport(window)
			if viewport == null:
				return { "ok": false, "error": "fixture host missing" }
			var screen := _typed_keeper_intro(viewport, step)
			var emitted: Array = []
			screen.action_requested.connect(func(action: Dictionary): emitted.append(action))
			var button := screen.get_node("%CtaButton") as Button
			var rect := button.get_global_rect()
			for share in [0.05, 0.5, 0.95]:
				emitted.clear()
				_push_click(viewport, rect.position + rect.size * Vector2(share, 0.5))
				if not button.visible or emitted.size() != 1:
					errors.append("%s %s: click at %.2f of the CTA gave %d actions" % [window, step, share, emitted.size()])
			var thread := screen.get_node("%ThreadString") as ThreadString
			var caught: Array = []
			for row in thread.rows():
				row.gui_input.connect(func(event: InputEvent): caught.append(event))
				_push_click(viewport, row.get_global_rect().get_center())
			if thread.rows().is_empty() or not caught.is_empty():
				errors.append("%s %s: %d beads caught %d events" % [window, step, thread.rows().size(), caught.size()])
			# The lane cannot take the wheel now, so its content must fit the screen.
			var content := (screen.get_node("%ThreadStringHost") as Control).custom_minimum_size.y
			if content > float(window.y):
				errors.append("%s %s: lane content %.1f is taller than the screen" % [window, step, content])
			viewport.free()
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }

static func _t_invocation_every_point_continues_once() -> Dictionary:
	var errors: Array[String] = []
	for window in _CLICK_SIZES:
		var viewport := _input_viewport(window)
		if viewport == null:
			return { "ok": false, "error": "fixture host missing" }
		var screen := InvocationScene.instantiate() as InvocationScreen
		viewport.add_child(screen)
		screen.set_layout({ "profile": &"standard", "safe_insets": Vector4.ZERO, "logical_size": Vector2(window) })
		screen.set_snapshot({ "actions": { "cta.continue": { "type": "fixture.continue" } } })
		_force_control_layout(screen)
		var emitted: Array = []
		screen.action_requested.connect(func(action: Dictionary): emitted.append(action))
		var points := {
			"centre": Vector2(window) * 0.5,
			"margin corner": Vector2(4, 4),
			"inner corner": Vector2(window) - Vector2(40, 40),
			"title": (screen.find_child("TitleLabel", true, false) as Control).get_global_rect().get_center(),
			"hint": (screen.get_node("%HintLabel") as Control).get_global_rect().get_center(),
		}
		for point_name in points:
			for from_touch in [false, true]:
				emitted.clear()
				_push_press_with_twin(viewport, points[point_name], from_touch)
				if emitted.size() != 1:
					errors.append("%s %s (%s): %d actions" % [window, point_name, "touch" if from_touch else "mouse", emitted.size()])
		for button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT, MOUSE_BUTTON_RIGHT]:
			emitted.clear()
			var click := InputEventMouseButton.new()
			click.button_index = button_index
			click.position = points["centre"]
			click.pressed = true
			viewport.push_input(click)
			var want := 1 if button_index == MOUSE_BUTTON_RIGHT else 0
			if emitted.size() != want:
				errors.append("%s mouse button %d: %d actions, wanted %d" % [window, button_index, emitted.size(), want])
			click = click.duplicate()
			click.pressed = false
			viewport.push_input(click)
		var key := InputEventKey.new()
		key.keycode = KEY_A
		key.pressed = true
		var pad := InputEventJoypadButton.new()
		pad.button_index = JOY_BUTTON_A
		pad.pressed = true
		for event in [key, pad]:
			emitted.clear()
			viewport.push_input(event)
			if emitted.size() != 1:
				errors.append("%s %s: %d actions" % [window, event.get_class(), emitted.size()])
		viewport.free()
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }

static func _t_realm_card_every_part_presses_once() -> Dictionary:
	var viewport := _input_viewport(Vector2i(960, 540))
	if viewport == null:
		return { "ok": false, "error": "fixture host missing" }
	var card := RealmCardScene.instantiate() as RealmCardItem
	viewport.add_child(card)
	card.setup({ "id": "fixture.realm", "name": "Realm", "virtue": "courage" })
	card.size = Vector2(300, 240)
	_force_control_layout(card)
	var pressed: Array = []
	card.card_pressed.connect(func(realm_id: String): pressed.append(realm_id))
	var picture := (card.get_node("%ImagePlaceholder") as Control).get_global_rect()
	var points := {
		"picture": picture.position + picture.size * 0.2,
		"picture mark": picture.get_center(),
		"name": (card.get_node("%RealmName") as Control).get_global_rect().get_center(),
		"status": (card.get_node("%StatusLabel") as Control).get_global_rect().get_center(),
	}
	var errors: Array[String] = []
	for point_name in points:
		pressed.clear()
		_push_click(viewport, points[point_name])
		if pressed != ["fixture.realm"]:
			errors.append("%s: card_pressed gave %s" % [point_name, pressed])
	viewport.free()
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }

static func _t_realm_card_locked_does_not_press() -> Dictionary:
	var viewport := _input_viewport(Vector2i(960, 540))
	if viewport == null:
		return { "ok": false, "error": "fixture host missing" }
	var card := RealmCardScene.instantiate() as RealmCardItem
	viewport.add_child(card)
	card.size = Vector2(300, 240)
	var pressed: Array = []
	card.card_pressed.connect(func(realm_id: String): pressed.append(realm_id))
	var errors: Array[String] = []
	for locked in [true, false]:
		card.setup({ "id": "fixture.realm", "name": "Realm", "virtue": "courage", "locked": locked })
		_force_control_layout(card)
		var want: Array = [] if locked else ["fixture.realm"]
		for part in ["%ImagePlaceholder", "%RealmName", "%StatusLabel"]:
			pressed.clear()
			_push_click(viewport, (card.get_node(part) as Control).get_global_rect().get_center())
			if pressed != want:
				errors.append("locked %s, %s: card_pressed gave %s" % [locked, part, pressed])
	viewport.free()
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }

static func _t_realm_card_status_text_and_theme_key() -> Dictionary:
	var viewport := _input_viewport(Vector2i(960, 540))
	if viewport == null:
		return { "ok": false, "error": "fixture host missing" }
	var card := RealmCardScene.instantiate() as RealmCardItem
	viewport.add_child(card)
	var errors: Array[String] = []
	for case in [
		[RealmModel.STATUS_NOT_STARTED, false, "Not started", &"StatusBadge.NotStarted"],
		[RealmModel.STATUS_ACTIVE, false, "In progress", &"StatusBadge.InProgress"],
		[RealmModel.STATUS_COMPLETED, false, "Completed", &"StatusBadge.Completed"],
		[RealmModel.STATUS_ACTIVE, true, "Locked", &"StatusBadge.Locked"],
	]:
		card.setup({ "id": "fixture.realm", "status": case[0], "locked": case[1] })
		var label := card.get_node("%StatusLabel") as Label
		if label.text != case[2] or label.theme_type_variation != case[3]:
			errors.append("%s locked %s: '%s' %s" % [case[0], case[1], label.text, label.theme_type_variation])
	viewport.free()
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }

static func _make_in_tree_modal_host_fixture() -> Dictionary:
	var fixture_host := _ready_fixture_host()
	if fixture_host == null:
		return {}
	var viewport := SubViewport.new()
	viewport.size = Vector2i(960, 540)
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	fixture_host.add_child(viewport)
	var surface := Control.new()
	surface.name = "ModalTestSurface"
	surface.set_position(Vector2.ZERO)
	surface.set_size(Vector2(960, 540))
	viewport.add_child(surface)
	var underlying := Button.new()
	underlying.name = "UnderlyingButton"
	underlying.focus_mode = Control.FOCUS_ALL
	underlying.mouse_filter = Control.MOUSE_FILTER_STOP
	underlying.text = "Underlying"
	underlying.set_position(Vector2(24, 24))
	underlying.set_size(Vector2(160, 56))
	surface.add_child(underlying)
	var input_probe := _UnhandledInputProbe.new()
	input_probe.name = "UnderlyingInputProbe"
	surface.add_child(input_probe)
	var host := ModalHostScene.instantiate() as Control
	if host == null:
		viewport.free()
		return {}
	host.theme = LivingTreeTheme
	surface.add_child(host)
	_force_control_layout(surface)
	return {
		"viewport": viewport,
		"surface": surface,
		"underlying": underlying,
		"input_probe": input_probe,
		"host": host,
	}

static func _free_modal_host_fixture(fixture: Dictionary) -> void:
	var viewport := fixture.get("viewport") as SubViewport
	if viewport != null and is_instance_valid(viewport):
		viewport.free()

static func _ready_fixture_host() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return null
	return tree.current_scene.get_node_or_null("UISnapshotRenderer")

static func _force_control_layout(root: Node) -> void:
	for _pass_index in range(4):
		root.propagate_notification(Control.NOTIFICATION_RESIZED)
		root.propagate_notification(Container.NOTIFICATION_SORT_CHILDREN)

static func _is_descendant_of(node: Node, ancestor: Node) -> bool:
	if node == null or ancestor == null:
		return false
	var current := node.get_parent()
	while current != null:
		if current == ancestor:
			return true
		current = current.get_parent()
	return false

static func _effective_panel_color(panel: Control) -> Color:
	var style := panel.get_theme_stylebox("panel") as StyleBoxFlat
	if style == null:
		return Color.TRANSPARENT
	var modulate := panel.self_modulate
	return Color(
		style.bg_color.r * modulate.r,
		style.bg_color.g * modulate.g,
		style.bg_color.b * modulate.b,
		style.bg_color.a * modulate.a
	)

static func _composite_over(foreground: Color, background: Color) -> Color:
	var alpha := foreground.a + background.a * (1.0 - foreground.a)
	if alpha <= 0.0:
		return Color.TRANSPARENT
	return Color(
		(foreground.r * foreground.a + background.r * background.a * (1.0 - foreground.a)) / alpha,
		(foreground.g * foreground.a + background.g * background.a * (1.0 - foreground.a)) / alpha,
		(foreground.b * foreground.a + background.b * background.a * (1.0 - foreground.a)) / alpha,
		alpha
	)

static func _contrast_ratio(a: Color, b: Color) -> float:
	var lighter := maxf(_relative_luminance(a), _relative_luminance(b))
	var darker := minf(_relative_luminance(a), _relative_luminance(b))
	return (lighter + 0.05) / (darker + 0.05)

static func _relative_luminance(color: Color) -> float:
	return 0.2126 * _linear_channel(color.r) + 0.7152 * _linear_channel(color.g) + 0.0722 * _linear_channel(color.b)

static func _linear_channel(channel: float) -> float:
	return channel / 12.92 if channel <= 0.04045 else pow((channel + 0.055) / 1.055, 2.4)

static func _make_basic_modal_scene() -> PackedScene:
	var root := Control.new()
	root.name = "TestModal"
	root.focus_mode = Control.FOCUS_ALL
	var packed := PackedScene.new()
	packed.pack(root)
	root.free()
	return packed

class _TestModalShell:
	extends Control

	var scene_by_id: Dictionary = {}
	var dismissed_ids: Array = []
	var accepted_requests: Array = []

	func modal_scene_for(modal_id: StringName) -> PackedScene:
		var scene_v: Variant = scene_by_id.get(modal_id, null)
		return scene_v if scene_v is PackedScene else null

	func on_modal_accepted(modal_id: StringName, payload: Dictionary) -> void:
		accepted_requests.append({
			"id": modal_id,
			"payload": payload.duplicate(true),
		})

	func on_modal_dismissed(modal_id: StringName) -> void:
		dismissed_ids.append(modal_id)

class _UnhandledInputProbe:
	extends Node

	var action_count: int = 0

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventAction and (event as InputEventAction).pressed:
			action_count += 1
