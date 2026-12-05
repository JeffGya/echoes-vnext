extends Control

const SaveIntegrityTestsScript := preload("res://tests/SaveIntegrityTests.gd")
const LeadershipEmotionTestsScript := preload("res://tests/LeadershipEmotionTests.gd")
const SanctumPulseTestsScript := preload("res://tests/SanctumPulseTests.gd")
const FoundationUITestsScript := preload("res://tests/FoundationUITests.gd")
const MovementContractTestsScript := preload("res://tests/MovementContractTests.gd")
const MovementPathTestsScript := preload("res://tests/MovementPathTests.gd")
const MovementSlice2ContractTestsScript := preload("res://tests/MovementSlice2ContractTests.gd")
const CombatPressureTestsScript := preload("res://tests/CombatPressureTests.gd")
const MovementOptionTestsScript := preload("res://tests/MovementOptionTests.gd")
const MovementArbitrationTestsScript := preload("res://tests/MovementArbitrationTests.gd")
const MovementProfileTestsScript := preload("res://tests/MovementProfileTests.gd")
const MovementHazardTestsScript := preload("res://tests/MovementHazardTests.gd")
const MovementExecutorTestsScript := preload("res://tests/MovementExecutorTests.gd")
const CombatActivationTestsScript := preload("res://tests/CombatActivationTests.gd")
const PursueEscapeTestsScript := preload("res://tests/PursueEscapeTests.gd")
const GuideSpiritActivationTestsScript := preload("res://tests/GuideSpiritActivationTests.gd")
const ProtectCustodyTestsScript := preload("res://tests/ProtectCustodyTests.gd")
const SpatialModeGoalTestsScript := preload("res://tests/SpatialModeGoalTests.gd")
const StagePartyMovementTestsScript := preload("res://tests/StagePartyMovementTests.gd")
const CombatObjectiveLabelTestsScript := preload("res://tests/CombatObjectiveLabelTests.gd")
const PaceUITestsScript := preload("res://tests/PaceUITests.gd")
const ResolvePayoutUITestsScript := preload("res://tests/ResolvePayoutUITests.gd")
const StageStopUITestsScript := preload("res://tests/StageStopUITests.gd")

@onready var snapshot_view: RichTextLabel = %SnapshotView
@onready var renderer: UISnapshotRenderer = %UISnapshotRenderer
@onready var debug_overlay: Control = %DebugOverlay
@onready var debug_panel: DebugPanel = %DebugPanel
@onready var debug_scene_menu: DebugSceneMenu = %DebugSceneMenu
@onready var debug_toggle: Button = %DebugToggle
@onready var perf_readout: PerfReadout = %PerfReadout  # TEMPORARY (remove at S13 of V2-WEAVE-003)
@onready var actions_container: Control = %ActionsContainer
@onready var fallback_root: Control = %FallbackRoot
@onready var econ_bank_timer: Timer = $EconBankTimer
@onready var screen_host: Control = %ScreenHost
@onready var modal_host: Control = %ModalHost
@onready var responsive_layout: Node = %ResponsiveLayoutController
@onready var save_recovery_notice: Control = %SaveRecoveryNotice
@onready var save_recovery_message: Label = %SaveRecoveryMessage
@onready var save_recovery_timer: Timer = %SaveRecoveryTimer

var runtime: FlowRuntime

var _last_log_index: int = 0
var _current_layout: Dictionary = {}
var _modal_owner: Control = null

## The slot every screen uses for its own back affordance. The Android Back handler
## dispatches this action and nothing else (register D78).
const BACK_SLOT: String = "nav.back"
## The pickup event has no `nav.back`; its own step back is the slot `back` (`pickup.swap.cancel`, only in the swap phases).
const PICKUP_BACK_SLOT: String = "back"

## The snapshot on screen. Used by the Android Back handler and the bank timer.
var _last_snapshot: Dictionary = {}

var logger: StructuredLogger
var config_service: ConfigService

# Flow-owned runtime
var flow_ctx: FlowContext
var flow_machine: FlowStateMachine

# INFRA-001: Two-shell router. All bespoke screens live inside their respective shell.
# SanctumShell — flow.sanctum, flow.summon, flow.echo_party, flow.realm_select
# RealmShell   — flow.stage_map, flow.stage, flow.encounter, flow.pickup, flow.resolve
var _sanctum_shell: SanctumShell
var _sanctum_shell_scene := preload("res://ui/shells/SanctumShell.tscn")

var _realm_shell: RealmShell
var _realm_shell_scene := preload("res://ui/shells/RealmShell.tscn")

var _active_onboarding_screen: Control
var _save_error_screen: Control
var _save_error_scene := preload("res://ui/screens/boot/SaveErrorScreen.tscn")
var _onboarding_scene_by_type: Dictionary = {
	"flow.onboarding_invocation": preload("res://ui/screens/onboarding/InvocationScreen.tscn"),
	"flow.onboarding_anansi": preload("res://ui/screens/onboarding/AnansiWebScreen.tscn"),
	"flow.onboarding_choose_name": preload("res://ui/screens/onboarding/ForgottenNameScreen.tscn"),
	"flow.onboarding_meeting": preload("res://ui/screens/onboarding/ForgottenNameScreen.tscn"),
	"flow.onboarding_empty_sanctum": preload("res://ui/screens/onboarding/FirstSanctumEncounterScreen.tscn"),
	"flow.onboarding_name_sanctum": preload("res://ui/screens/onboarding/SanctumNamingScreen.tscn"),
	"flow.keeper_call": preload("res://ui/screens/onboarding/KeeperIntroScreen.tscn"),
	"flow.keeper_rewind": preload("res://ui/screens/onboarding/KeeperIntroScreen.tscn"),
	"flow.keeper_thread_return": preload("res://ui/screens/onboarding/KeeperIntroScreen.tscn"),
	"flow.keeper_awakening": preload("res://ui/screens/onboarding/KeeperIntroScreen.tscn"),
	"flow.keeper_weaving": preload("res://ui/screens/onboarding/KeeperIntroScreen.tscn"),
	"flow.keeper_keeping": preload("res://ui/screens/onboarding/KeeperIntroScreen.tscn"),
}

func _ready():
	if responsive_layout.has_method("current_layout"):
		var layout_v: Variant = responsive_layout.call("current_layout")
		_current_layout = layout_v if layout_v is Dictionary else {}
	if responsive_layout.has_signal("layout_changed"):
		responsive_layout.connect("layout_changed", Callable(self, "_on_layout_changed"))
	if modal_host.has_signal("action_requested"):
		modal_host.connect("action_requested", Callable(self, "_on_ui_action_selected"))
	if modal_host.has_signal("modal_dismissed"):
		modal_host.connect("modal_dismissed", Callable(self, "_on_modal_dismissed"))

	var cmdline_args := OS.get_cmdline_user_args()
	var is_test_run := cmdline_args.size() > 0 and cmdline_args[0].to_lower() in ["tests", "test"]
	# Root is the single source of truth in tests/TestSaveHarness.gd::root().
	var runtime_save_path := (TestSaveHarness.root() + "headless_runtime_slot.json") if is_test_run else SaveSchema.DEFAULT_SAVE_PATH

	# Bind renderer to UI elements it can update.
	renderer.bind_view(snapshot_view, actions_container)
	renderer.action_selected.connect(_on_ui_action_selected)
	
	logger = StructuredLogger.new()
	# TEMP: debug by default until DebugPanel controls log level
	logger.set_level("debug")
	
	config_service = ConfigService.new()
	runtime = FlowRuntime.new(logger, config_service, runtime_save_path)
	var snap := runtime.boot()
	econ_bank_timer.wait_time = float(_get_sanctum_bank_interval_seconds())
	econ_bank_timer.timeout.connect(_on_econ_bank_timer_timeout)
	save_recovery_timer.timeout.connect(_hide_save_recovery_notice)
	_render_snapshot(snap)
	_show_save_recovery_notice(snap)
	
	# Connect debug panel to AppRoot
	debug_panel.command_submitted.connect(_on_debug_command)
	debug_scene_menu.scene_check_requested.connect(_on_scene_check_requested)
	debug_scene_menu.scene_apply_requested.connect(_on_scene_apply_requested)
	debug_scene_menu.command_run_requested.connect(_on_debug_command)
	debug_toggle.visible = OS.is_debug_build()
	debug_toggle.pressed.connect(_toggle_debug_overlay)

	_flush_logs_to_console()

	# Headless CI: run tests when launched with `-- tests` argument
	if is_test_run:
		_run_tests(cmdline_args)
		get_tree().quit()

func _show_save_recovery_notice(snap: Dictionary) -> void:
	var meta_v: Variant = snap.get("meta", {})
	var meta: Dictionary = meta_v if meta_v is Dictionary else {}
	var recovery_v: Variant = meta.get("save_recovery", {})
	if not (recovery_v is Dictionary) or (recovery_v as Dictionary).is_empty():
		return
	var recovery: Dictionary = recovery_v
	save_recovery_message.text = str(recovery.get(
		"message",
		"Your campaign was recovered from a verified backup."
	))
	save_recovery_notice.visible = true
	save_recovery_timer.start()

func _hide_save_recovery_notice() -> void:
	save_recovery_notice.visible = false

# Economy bank timer.
func _on_econ_bank_timer_timeout() -> void:
	if not _can_run_econ_bank_timer():
		return

	# Capture authoritative balance BEFORE settle
	var save_ref: Dictionary = runtime.get_save_data()
	var econ_before := EconomyService.new(save_ref)
	var before := econ_before.get_ase()

	# Perform settlement
	var snap := _dispatch_settle_now("bank.interval")
	_render_snapshot(snap)

	# Read authoritative balance AFTER settle
	var econ_after := EconomyService.new(runtime.get_save_data())
	var after := econ_after.get_ase()

	var delta := after - before

	_debug_print("[bank.interval] +%d Ase → total = %d" % [delta, after])

	_flush_logs_to_console()
	
func _get_sanctum_bank_interval_seconds() -> int:
	var balance: Dictionary = config_service.get_balance()
	var data_v = balance.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	var econ_v = data.get("economy", {})
	var econ_cfg: Dictionary = econ_v as Dictionary if econ_v is Dictionary else {}
	return int(econ_cfg.get("sanctum_bank_interval_seconds", 300))

func _flush_logs_to_console() -> void:
	var logs := logger.get_logs()
	for i in range(_last_log_index, logs.size()):
		print(LogFormatter.format(logs[i]))
	_last_log_index = logs.size()
	
func _on_ui_action_selected(action: Dictionary) -> void:
	var snap := runtime.dispatch(action)
	_render_snapshot(snap)
	_flush_logs_to_console()

func _on_layout_changed(layout: Dictionary) -> void:
	_current_layout = layout.duplicate(true)
	if _active_onboarding_screen != null and _active_onboarding_screen.has_method("set_layout"):
		_active_onboarding_screen.call("set_layout", _current_layout)
	if _save_error_screen != null and _save_error_screen.has_method("set_layout"):
		_save_error_screen.call("set_layout", _current_layout)
	if _sanctum_shell != null and _sanctum_shell.has_method("set_layout"):
		_sanctum_shell.set_layout(_current_layout)
	if _realm_shell != null and _realm_shell.has_method("set_layout"):
		_realm_shell.set_layout(_current_layout)
	
func _can_run_econ_bank_timer() -> bool:
	var snap_type := str(_last_snapshot.get("type", ""))
	return runtime != null and runtime.has_ready_campaign() and snap_type not in [
		"", FlowStateIds.SPLASH, FlowStateIds.MAIN_MENU, "flow.config_error", "flow.save_error",
	]

func _sync_econ_bank_timer() -> void:
	var should_run := _can_run_econ_bank_timer()
	var is_running := not econ_bank_timer.is_stopped()
	if should_run == is_running:
		return

	var snap_type := str(_last_snapshot.get("type", ""))
	if should_run:
		econ_bank_timer.start()
		logger.debug(-1, "economy.bank_timer.started", "Bank timer started", {
			"snapshot_type": snap_type,
			"interval_seconds": econ_bank_timer.wait_time,
		})
	else:
		econ_bank_timer.stop()
		logger.debug(-1, "economy.bank_timer.stopped", "Bank timer stopped", { "snapshot_type": snap_type })
	
## Debug tools work in debug builds only. The build kind is a parameter so a test can pass false.
static func debug_allowed(is_debug_build: bool) -> bool:
	return is_debug_build


## The one entry for typed commands and the Run buttons. The gate comes first: a release build runs nothing.
func _on_debug_command(command: String) -> void:
	if not debug_allowed(OS.is_debug_build()):
		_debug_print("debug: the console works in debug builds only.")
		_flush_logs_to_console()
		return
	var cmd := command.strip_edges()
	_log_debug_cmd_in(cmd)
	if cmd.is_empty():
		return

	var parts := cmd.split(" ", false)
	if parts.is_empty():
		return

	var head := parts[0].to_lower()

	# -------------------------
	# tests
	# -------------------------
	if head == "tests" or head == "test":
		_run_tests(parts)
		return

	# -------------------------
	# seed shortcuts (SANCTUM-002 / debug only)
	# -------------------------
	if head == "seed":
		_run_seed_command(parts)
		return

	# -------------------------
	# economy shortcuts
	# -------------------------
	if head == "ase" or head == "ekwan":
		_run_currency_command(head, parts)
		return

	# -------------------------
	# echo shortcuts (SANCTUM-002 / debug only)
	# -------------------------
	if head == "echo":
		_run_echo_command(parts)
		return
		
	# -------------------------
	# inventory play-test producer (V2-ITEM-001a / debug only)
	# -------------------------
	if head == "inventory":
		_run_inventory_command(parts)
		return

	# -------------------------
	# recipe price check and payment (debug only)
	# -------------------------
	if head == "recipe":
		_run_recipe_command(parts)
		return

	# TEMPORARY (remove when V2-SANCTUM-004 wires the clock): Thread grant and age (debug only)
	if head == "thread":
		_run_thread_command(parts)
		return

	# TEMPORARY (remove at S13 of V2-WEAVE-003): reduced motion switch for the session
	if head == "reduced":
		_run_reduced_command(parts)
		return

	# TEMPORARY (remove at S13 of V2-WEAVE-003): frame-time readout for the phone test (S11)
	if head == "perf":
		_run_perf_command(parts)
		return

	# -------------------------
	# pickup debug scenes (V2-ITEM-001b C10 / debug only)
	# -------------------------
	if head == "pickup":
		_run_pickup_command(parts)
		return

	# -------------------------
	# summon shortcut (SANCTUM-002 / debug only)
	# -------------------------
	if head == "summon":
		_run_summon_command(parts)
		return

	# -------------------------
	# emotion (EMOTION-001)
	# -------------------------
	if head == "emotion":
		_run_emotion_command(parts)
		return

	# -------------------------
	# hero_info (archetype system)
	# -------------------------
	if head == "hero_info" or head == "hero":
		_run_hero_info_command(parts)
		return

	# -------------------------
	# combat_objective dev toggle (COMBAT-006)
	# -------------------------
	if head == "combat_objective":
		_run_combat_objective_command(parts)
		return

	if head == "stopshort":
		_run_stop_short_command(parts)
		return

	# -------------------------
	# vow shortcuts (VOW-001 / debug only)
	# -------------------------
	if head == "vow":
		_run_vow_command(parts)
		return

	# -------------------------
	# spawn_ally dev command (V2-STAGE-004 Phase 4 S12 / debug only)
	# -------------------------
	if head == "spawn_ally":
		_run_spawn_ally_command()
		return

	# -------------------------
	# force_claimant_combat dev command (V2-STAGE-004 Phase 4 S13 / debug only)
	# -------------------------
	if head == "force_claimant_combat":
		_run_force_claimant_combat_command()
		return

	# -------------------------
	# force_charge_pressure dev command (V2-STAGE-004 Phase 4 S13 / debug only)
	# -------------------------
	if head == "force_charge_pressure":
		_run_force_charge_pressure_command(parts)
		return

	# -------------------------
	# force_recruit dev toggle (V2-STAGE-004 Phase 4 S14 / debug only)
	# -------------------------
	if head == "force_recruit":
		_run_force_recruit_command(parts)
		return

	# -------------------------
	# guide dev command (V2-COMBAT-003 / debug only) — the ONE player-side entry to the
	# headless guidance source. V2-COMBAT-004 replaces it with the real ping interface.
	# -------------------------
	if head == "guide":
		_run_guide_command(parts)
		return

	# -------------------------
	# rankup dev command (debug only) — forces a progression rank-up via
	# debug.progression.force_rank_up, for verifying the rank-up bark/UI reaction.
	# -------------------------
	if head == "rankup":
		_run_rankup_command(parts)
		return

	# -------------------------
	# institution shortcuts (V2-SANCTUM-002 / debug only)
	# -------------------------
	if head == "institution" or head == "inst":
		_run_institution_command(parts)
		return

	# -------------------------
	# realm dev command (debug only) — select a realm directly for board comparison,
	# without playing through the realms before it.
	# -------------------------
	if head == "realm":
		_run_realm_command(parts)
		return

	_debug_print("Unknown command: " + cmd)
	_debug_print("Try: tests | ase show | ase add 10 [reason] | ase spend 5 [reason] | ekwan show | ekwan add 1 | ekwan spend 1 | emotion [echo_id] | emotion set <echo_id> <fear|fear_base|morale> <0-100> | stopshort [on|off] | hero_info <echo_id> | combat_objective <combat|purify_shrine|recover|protect|endure|pursue|guide_spirit|show> (guide_spirit also takes [protect|escort] [join|nojoin]) | vow unlock <vow_id> | institution unlock <hearth|training_grounds|all> | spawn_ally | force_claimant_combat | force_charge_pressure [on|off] | force_recruit <success|fail|clear> | guide <hold|advance|protect|withdraw|engage|show|clear> [subject_id] | rankup [echo_id] | realm select <realm.01|realm.02> | realm show | recipe check|pay <type_id> <grade|ungraded> [make|upgrade] | inventory produce [direct|gather|event|arm] | pickup scene check|apply <event_now|arm> [yes] | thread grant <count> [virtue] [clean|compromised|broken] | thread age [steps] [trigger_id] (the thread commands are TEMPORARY: remove when V2-SANCTUM-004 wires the clock) | thread moment <promotion|cap|arrival|unravel|forgiveness> (TEMPORARY, S13: plays a made-up moment on the live Sanctum string; on Realm Select, only arrival, on the result block) | reduced on|off (TEMPORARY, S13: reduced motion for this session) | perf on|off|reset (TEMPORARY, S13: frame-time readout)")
	
	_flush_logs_to_console()
	
func _toggle_debug_overlay() -> void:
	_set_debug_overlay_open(not debug_overlay.visible)

## The only writer of the overlay's visibility (F1, the DBG button and the close after an apply all come here).
## A release build never opens it.
func _set_debug_overlay_open(open: bool) -> void:
	var show_it := open and debug_allowed(OS.is_debug_build())
	debug_overlay.visible = show_it
	if show_it:
		debug_scene_menu.show_place(DebugScenarios.place_of_snapshot_type(str(_last_snapshot.get("type", ""))))
	else:
		debug_scene_menu.reset()

func _on_scene_check_requested(scene: String, options: Dictionary) -> void:
	var result := _dispatch_pickup_scene("check", scene, options, false)
	debug_scene_menu.show_check_block(DebugSceneReport.block_of("check", result))
	_flush_logs_to_console()

## The menu emits this only after the Yes press, so `confirm` is true here. The console path `pickup scene apply ... yes` also sends true.
func _on_scene_apply_requested(scene: String, options: Dictionary) -> void:
	var result := _dispatch_pickup_scene("apply", scene, options, true)
	var block := DebugSceneReport.block_of("apply", result)
	debug_scene_menu.show_apply_block(block)
	_flush_logs_to_console()
	if scene == DebugSceneReport.SCENE_EVENT_NOW and str(block["state"]) == DebugSceneReport.STATE_APPLIED:
		_set_debug_overlay_open(false)

func _debug_print(line: String) -> void:
	debug_panel.output.append_text(line + "\n")
	_log_debug_cmd_out(line)

func _log_debug_cmd_in(cmd: String) -> void:
	logger.info(-1, "debug.cmd.in", "Debug command", { "cmd": cmd })

func _log_debug_cmd_out(line: String) -> void:
	logger.info(-1, "debug.cmd.out", "Debug output", { "line": line })
	
func _log_debug_cmd_err(line: String) -> void:
	logger.info(-1, "debug.cmd.err", "Debug error", { "line": line })

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		# F1 is consistent. You can add backtick later if you want.
		if event.keycode == KEY_F1:
			_toggle_debug_overlay()
			get_viewport().set_input_as_handled()

## Android system Back / browser back (register D78).
##
## `application/config/quit_on_go_back` is set false in `project.godot`, so the SceneTree no
## longer ends the session on this notification. Without a handler here Back would instead do
## nothing at all, which is also wrong: on a phone the gesture is reflexive.
##
## Back goes back one screen if the current snapshot offers one, and otherwise does nothing.
## It never quits, and it never invents a control the screen does not already have — it
## dispatches the screen's own `nav.back` action (in the open pickup event, its own `back` action),
## so it can only reach states the player could already reach by tapping.
##
## A blocking modal swallows Back. Only a modal that offers `handle_go_back` reacts (the return
## confirmation closes like Stay). Others persist until decided (`sanctum.companion_invite`).
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_go_back_request()

func _handle_go_back_request() -> void:
	if modal_host != null and modal_host.has_method("has_active_modal") and bool(modal_host.call("has_active_modal")):
		if modal_host.has_method("handle_go_back"):
			modal_host.call("handle_go_back")
		return
	var back := back_action_of(_last_snapshot)
	if not back.is_empty():
		_on_ui_action_selected(back)


## The action system Back dispatches for `snapshot`, or {} for none. `nav.back` of the screen; in the open pickup event (a `flow.pickup`
## snapshot with no `nav.back`) its own `back` slot. A disabled slot gives {}.
static func back_action_of(snapshot: Dictionary) -> Dictionary:
	var actions_v: Variant = snapshot.get("actions", {})
	var actions: Dictionary = actions_v if actions_v is Dictionary else {}
	var in_pickup := str(snapshot.get("type", "")) == FlowStateIds.PICKUP and not actions.has(BACK_SLOT)
	var back_v: Variant = actions.get(PICKUP_BACK_SLOT if in_pickup else BACK_SLOT, null)
	if not (back_v is Dictionary) or bool((back_v as Dictionary).get("disabled", false)):
		return {}
	return back_v

func _dispatch_settle_now(source: String) -> Dictionary:
	var now_unix := int(Time.get_unix_time_from_system())
	var settle_action: Dictionary = {
		"type": "economy.settle_time",
		"now_unix": now_unix,
		"source": source
	}
	# We don't need the returned snapshot right now for debug,
	# but dispatch ensures Core settles and logs deterministically.
	return runtime.dispatch(settle_action)

func _run_tests(parts: Array) -> void:
	# INVESTIGATION TOOL — `tests fearprobe` runs the Absolute Fear Rule reachability
	# probe instead of the suite. Not part of the regular suite: it prints a report
	# rather than asserting, and drives dozens of full encounters.
	if parts.size() > 1 and str(parts[1]).to_lower() == "fearprobe":
		var probe_runner := CoreTestRunner.new()
		FearReachabilityProbe.register(probe_runner)
		probe_runner.run_all()
		return
	# INVESTIGATION TOOL — `tests pursueprobe` runs the PURSUE-encounter timing probe
	# instead of the suite. Not part of the regular suite: it prints a timing report
	# rather than asserting.
	if parts.size() > 1 and str(parts[1]).to_lower() == "pursueprobe":
		var pursue_probe_runner := CoreTestRunner.new()
		PursueTimingProbe.register(pursue_probe_runner)
		pursue_probe_runner.run_all()
		return
	# INVESTIGATION TOOL — `tests terrainprobe` measures cut-off walkable regions per virtue
	# (V2-COMBAT-003 terrain work). Prints a table rather than asserting.
	if parts.size() > 1 and str(parts[1]).to_lower() == "terrainprobe":
		var terrain_probe_runner := CoreTestRunner.new()
		TerrainRegionProbe.register(terrain_probe_runner)
		terrain_probe_runner.run_all()
		return
	# INVESTIGATION TOOL — `tests purifyprobe [tag]` drives 20 seeded PURIFY_SHRINE encounters
	# and dumps outcome + purifier goals (V2-COMBAT-003 phase 7b). Reports, never asserts.
	if parts.size() > 1 and str(parts[1]).to_lower() == "purifyprobe":
		var purify_probe_runner := CoreTestRunner.new()
		PurifyOutcomeProbe.register(purify_probe_runner)
		purify_probe_runner.run_all()
		return
	# INVESTIGATION TOOL — `tests spatialprobe <arm>` dumps the live movement options'
	# exposure/congestion/cohesion fields and a per-turn decision log for all seven modes.
	if parts.size() > 1 and str(parts[1]).to_lower() == "spatialprobe":
		var spatial_probe_runner := CoreTestRunner.new()
		SpatialTermProbe.register(spatial_probe_runner)
		spatial_probe_runner.run_all()
		return
	# INVESTIGATION TOOL — `tests guidanceprobe [dist]` counts the five guidance responses
	# across many hundreds of Echo turns and prints the contest distribution the five
	# thresholds are chosen from. Reports, never asserts.
	if parts.size() > 1 and str(parts[1]).to_lower() == "guidanceprobe":
		var guidance_probe_runner := CoreTestRunner.new()
		BehaviorResponseProbe.register(guidance_probe_runner)
		guidance_probe_runner.run_all()
		return
	# V2-INFRA-003: `tests <filter>` runs only suites whose reported name matches.
	# Registration below is cheap (just appends {name, fn} to CoreTestRunner._tests);
	# the 173s cost is entirely inside run_all(). So we always register everything,
	# then — if a filter was given — trim runner._tests down to matching suites
	# before run_all() ever executes a single test.
	var runner := CoreTestRunner.new()
	EconomyTests.register(runner)
	SanctumSummonTests.register(runner)
	PartyTests.register(runner)
	ActorTests.register(runner)
	EchoSchemaTests.register(runner)
	ActorStatInitTests.register(runner)
	DerivedStatTests.register(runner)
	BehaviorModuleTests.register(runner)
	MeleeTests.register(runner)  # ACTOR-004
	BehaviorArbiterTests.register(runner)  # ACTOR-005
	StructureTests.register(runner)        # ACTOR-006
	MoraleInfluenceTests.register(runner)  # ACTOR-007
	KODeathTests.register(runner)          # ACTOR-008
	EmotionTests.register(runner)
	LeadershipEmotionTestsScript.register(runner)
	SanctumPulseTestsScript.register(runner)
	FoundationUITestsScript.register(runner)
	VectorTests.register(runner)
	DirectiveTests.register(runner)  # DIRECTIVE-001
	GridTests.register(runner)       # GRID-001
	# V2-COMBAT-002 slice 1: shared movement contracts + weighted path primitives
	MovementContractTestsScript.register(runner)
	MovementPathTestsScript.register(runner)
	# V2-COMBAT-002 slice 2: dormant pressure, route options, and complete-candidate arbitration
	MovementSlice2ContractTestsScript.register(runner)
	CombatPressureTestsScript.register(runner)
	MovementOptionTestsScript.register(runner)
	MovementArbitrationTestsScript.register(runner)
	# V2-COMBAT-002 slice 3: dormant movement capacity profile derivation
	MovementProfileTestsScript.register(runner)
	# V2-COMBAT-002 slice 3: dormant fixed-hazard behavior (unstable/binding/burning)
	MovementHazardTestsScript.register(runner)
	# V2-COMBAT-002 slice 3: dormant edge-by-edge movement executor
	MovementExecutorTestsScript.register(runner)
	CombatActivationTestsScript.register(runner)  # V2-COMBAT-002 Slice 3: activation coordinator
	# V2-COMBAT-002 slice 4: dormant shared PURSUE long-axis escape authority
	PursueEscapeTestsScript.register(runner)
	# V2-COMBAT-002 slice 4: dormant non-joining GUIDE spirit activation
	GuideSpiritActivationTestsScript.register(runner)
	# V2-COMBAT-002 slice 4: dormant PROTECT totem carry/custody adapter
	ProtectCustodyTestsScript.register(runner)
	SpatialModeGoalTestsScript.register(runner)  # V2-COMBAT-002 Slice 4: spatial modes + cutoff
	StagePartyMovementTestsScript.register(runner)  # V2-COMBAT-002 Slice 5: dormant stage party adapter
	CombatStateTests.register(runner)        # COMBAT-001 + COMBAT-002
	CombatInitiativeTests.register(runner)   # V2-COMBAT-001: readiness score (morale-tier)
	CombatConsequenceTests.register(runner)  # V2-COMBAT-001: guard routing, hesitation band
	CombatSupportLedgerTests.register(runner) # V2-COMBAT-00x (S14b): support/defensive attribution
	CombatServiceTests.register(runner) # COMBAT-003
	CombatRoundTests.register(runner)     # COMBAT-004
	CombatSnapshotTests.register(runner) # COMBAT-007
	CombatTokenPresentationTests.register(runner)
	CombatObjectiveLabelTestsScript.register(runner)
	PaceUITestsScript.register(runner)
	ResolvePayoutUITestsScript.register(runner)
	InventoryUITests.register(runner)  # V2-ITEM-001a step 8: inventory UI
	StageStopUITestsScript.register(runner)
	RetreatTests.register(runner)        # UI-004
	ArchetypeTests.register(runner)      # 9-archetype personality system
	MaturityExpressionTests.register(runner)  # V2-PROG-006
	RealmModelTests.register(runner)     # REALM-001
	ObjectiveModelTests.register(runner) # REALM-002
	StageModelTests.register(runner)     # REALM-002
	EconomyRewardTests.register(runner)  # ECONOMY-004
	StageProgressionTests.register(runner)  # REALM-004
	RealmRewardTests.register(runner)       # REALM-005
	ProgressionTests.register(runner)       # PROG-003
	EchoPartyRadarTests.register(runner)  # UI stat profile
	CallingTests.register(runner)           # PROG-007
	SkillDefinitionTests.register(runner)   # PROG-008
	CallingBehaviorTests.register(runner)   # PROG-009
	ExclusiveActionTests.register(runner)   # PROG-009
	CooldownTests.register(runner)          # PROG-009
	PassiveIdentityTests.register(runner)   # PROG-009
	SkillLoadoutTests.register(runner)      # PROG-009
	SkillReachTests.register(runner)        # follow-up #6 PR0
	StopShortServiceTests.register(runner)
	StopShortWiringTests.register(runner)
	StopShortSearchTests.register(runner)
	SocialGraphTests.register(runner)  # BOND-001
	BondTriggerTests.register(runner)  # BOND-002
	VowServiceTests.register(runner)  # VOW-001
	SaveBridgeTests.register(runner)  # V2-MIG-002
	SaveIntegrityTestsScript.register(runner)
	ThreadServiceTests.register(runner)                      # V2-WEAVE-001
	WeavingRiteTests.register(runner)  # V2-WEAVE-002
	WeaveThreadCharacterizationTests.register(runner)  # V2-WEAVE-003 step 1
	ReserveLooseTests.register(runner)  # V2-WEAVE-003 step 4
	ReserveUnwiredTests.register(runner)  # V2-WEAVE-003 step 4
	DebugThreadTests.register(runner)  # V2-WEAVE-003 step 4b
	ReserveSnapshotTests.register(runner)  # V2-WEAVE-003 step 5
	ReserveEventsTests.register(runner)  # V2-WEAVE-003 step 7 backend
	ThreadAssetTests.register(runner)  # V2-WEAVE-003 step 7 S1
	RopeSimTests.register(runner)  # V2-WEAVE-003 step 7 S6a
	ThreadStringUITests.register(runner)  # V2-WEAVE-003 step 7 S2 and S3
	ThreadZoomTests.register(runner)  # V2-WEAVE-003 step 7 S7
	preload("res://tests/ThreadMomentTests.gd").register(runner)  # V2-WEAVE-003 step 7 S8
	preload("res://tests/ThreadStringMotionTests.gd").register(runner)  # V2-WEAVE-003 step 7 S6b
	StageExploreTests.register(runner)    # V2-STAGE-001
	StageObjectiveTests.register(runner)  # V2-STAGE-002
	IntelPersistenceTests.register(runner) # V2-INTEL-001
	OnboardingTests.register(runner)
	VoiceTests.register(runner)           # V2-VOICE-001
	InstitutionTests.register(runner)     # V2-SANCTUM-002
	SanctumLayoutTests.register(runner)  # V2-SANCTUM-002: layout + occupant placement
	SummonPriceUITests.register(runner)  # V2-ECONOMY-004: Summon price card
	BoardCameraInputTests.register(runner)  # V2-COMBAT-003.5 camera unification: input routing
	CombatCameraSelectTests.register(runner)  # follow-up #15: combat selection-lock camera
	BoardCameraPointerTests.register(runner)  # Story 3 phase C: Sanctum tap versus drag
	StageCameraSelectTests.register(runner)  # Story 3 phase D: Stage Exploration camera
	BoardPointerTrackerTests.register(runner)  # Story 3 phase A: shared board pointer tracker
	ContinuityTests.register(runner)     # V2-CONTINUITY-001
	SkillUnlockTests.register(runner)    # V2-PROG-009
	ContactModelTests.register(runner)  # V2-STAGE-003
	SituationResolutionServiceTests.register(runner)  # V2-STAGE-004
	UnifiedResolveTests.register(runner)              # V2-STAGE-004 unified resolve snapshot
	# V2-STAGE-004 Phase 2
	StageTerrainTests.register(runner)       # V2-STAGE-004-P2: terrain generation + connectivity
	DirectiveConfigTests.register(runner)    # V2-STAGE-004-P2: directive traversal config
	TraversalModelTests.register(runner)     # V2-STAGE-004-P2: party traversal + step_budget
	# V2-STAGE-004 Phase 3a
	CombatTerrainTests.register(runner)      # V2-STAGE-004-P3a: combat-terrain placement + movement
	# V2-STAGE-004 Phase 3 — per-mode win/lose (RECOVER / PROTECT / ENDURE)
	ObjectiveCombatTests.register(runner)    # V2-STAGE-004-P3: objective win/lose conditions
	CombatRoundtripIntegrationTests.register(runner)  # V2-STAGE-004-P3: real combat round loop on irregular terrain (id-keyed wiring)
	# V2-STAGE-004 Phase 5
	StageExploreP5Tests.register(runner)     # V2-STAGE-004-P5: directive composite, party_preview emotional_status, situation_pending.choices, travel-beat
	# V2-STAGE-004 Phase 4 (S16a) — recruitment + contact-actor unit tests
	RecruitmentServiceTests.register(runner)     # V2-STAGE-004-P4 S14: earned-return recruit chance + promotion
	ContactActorBuilderTests.register(runner)    # V2-STAGE-004-P4 S12: temporary-ally combat actor builder
	# V2-STAGE-004 Phase 4 (S16b) — seam + exclusion tests (ally auto-join, claimant-forced
	# combat, charge-pressure bump, ally recruit offer compute-once, projection shapes)
	Stage004SeamTests.register(runner)
	DivergenceDetectorTests.register(runner)  # V2-PROG-012 Phase 4: divergence detection
	DecisionTraceTests.register(runner)  # V2-COMBAT-003 phase 8a: causal Decision Trace + player-safe projection
	MovementStyleServiceTests.register(runner)  # V2-COMBAT-003.5 Phase 3b: movement_style selection
	LiveMovementStyleTests.register(runner)  # V2-COMBAT-003.5 Phase 3c: live per-turn option producer
	GuidanceResponseTests.register(runner)  # V2-COMBAT-003 phase 8b: the five guidance responses
	CombatDivergenceBarkTests.register(runner)  # V2-PROG-012 Phase 5: divergence bark content + wiring
	GuidanceBarkTests.register(runner)  # V2-COMBAT-003 phase 9: TEMPORARY bark surface for the Echo's answer to guidance (V2-COMBAT-004 removes it)
	ConversationRepairTests.register(runner)  # V2-PROG-012 Phase 8: conversation repairs (npc_line overwrite, storyweight truncation)
	DirectiveCharacterizationTests.register(runner)  # V2-DIRECTIVE-002 phase A: Directive accessor, registry lists, guard, no-literal scan
	ContactConfigLiteralTests.register(runner)  # V2-DIRECTIVE-002 S4a: contact literals read config
	ContactBidScalingTests.register(runner)  # V2-DIRECTIVE-002 S4b: contact bids scale by Judgment and fear
	IdentityIntegrityTests.register(runner)  # V2-PROG-012 Phase 9: canonical vector/virtue/calling identity tables
	BarkPopupLayerTests.register(runner)  # V2-PROG-012 playtest fix: combat_divergence bark visual distinctness
	FlowFingerprintTests.register(runner)  # V2-INFRA-003: seven resolution-mode characterization fingerprints
	FlowFingerprintSeekTests.register(runner)  # V2-DIRECTIVE-002 phase D: the same seven fingerprints under Seek
	FlowTransactionTests.register(runner)  # V2-INFRA-003 Phase 2B: single-flush-per-dispatch + action registration proof
	FlowSnapshotFingerprintTests.register(runner)  # V2-INFRA-003 Phase 3 entry gate: sanctum/stage_explore fingerprints + snapshot purity probes
	SnapshotContractTests.register(runner)  # V2-INFRA-003 Phase 3 Slice B1: universal snapshot contract (type/meta.t/data/actions)
	VentureCharacterizationTests.register(runner)  # V2-INFRA-003: characterization guard for complete_stage / retreat / scout-return / contact-resolve
	EconomyCharacterizationTests.register(runner)  # V2-ECONOMY-004 phase 1: what the stage and encounter payers pay today
	ItemPacksCharacterizationTests.register(runner)  # V2-ITEM-001a step 1: packs, leave settle, defeat and path-end bank with item-free rows
	InventorySaveTests.register(runner)  # V2-ITEM-001a step 2: data.inventory config block and the inventory save block (repair, round trip)
	InventoryServiceTests.register(runner)  # V2-ITEM-001a step 3: InventoryService (intake order, discard, snapshot, validate)
	ItemPacksTests.register(runner)  # V2-ITEM-001a step 4: item rows in the packs (seam, leave draws, held pieces, defeat, path end)
	InventoryActionTests.register(runner)  # V2-ITEM-001a step 5: inventory.discard.apply, debug.inventory.produce, data.inventory in the Sanctum snapshot
	InventoryMoveTests.register(runner)  # V2-ITEM-001 step 7: slots, moves, merges and count discards (service level)
	InventoryPathTests.register(runner)  # V2-ITEM-001 step 7: inventory.move.apply, the discard rules on a path, the saved one-discard mark
	RecipeCostTests.register(runner)  # recipe price contract: RecipeCostService and EconomyService.pay_cost
	RiskProbeTests.register(runner)  # V2-ECONOMY-004 phase 5: do player choices change pace outcome and Echo loss (measures, asserts no design number)
	CombatBaselineTests.register(runner)  # V2-INFRA-003 Phase 6 entry gate: per-round emotion, transition sequence, combat flush reasons, tick-bound retreat, dormant encounter actions
	CombatMaturityBaselineTests.register(runner)  # V2-COMBAT-003 Phase 3: Whole-band baseline scenario — first fixture with a Standing 4+ Echo, whole-vs-nascent expression-output divergence
	BehaviorCharacterizationTests.register(runner)  # V2-COMBAT-003 Phase 1: characterization of movement-starvation, actor.idle-while-moved, enemy refusal, spatial-term zeroing, purify delegation, silent legacy fallback, health_ratio divergence
	PendingResultTests.register(runner)  # V2-INFRA-003 Phase 8B: the durable run result — four outcomes, survives a quit (real reboot off disk), routing + one-shot consumption
	PickupCharacterizationTests.register(runner)  # V2-ITEM-001b step C0: _state_ends, read_echo, the seam, a won fight, discard clear sites, pending-result consume
	FindsRulesTests.register(runner)  # V2-ITEM-001b step C1: finds cap, slot chance, count roll, validator
	PickupPickTests.register(runner)  # V2-ITEM-001b step C4: pick rule appeal, freeze, order, validate_pick
	DirectiveLeaveFlagTests.register(runner)  # V2-ITEM-001b step C3: confirm_leave_items reader
	PickupRulesTests.register(runner)  # V2-ITEM-001b step C5: chooser draw, pointer plan, capacity cases, reaction class, swap legality
	PickupStateTests.register(runner)  # V2-ITEM-001b step C6: seam cap and take flag, event record and stamp, swap, clear_path_marks
	PickupSnapshotTests.register(runner)  # V2-ITEM-001b step C7: flow.pickup snapshot shape, actions per phase, tone, swap keys, purity
	PickupActionTests.register(runner)  # V2-ITEM-001b step C8: the seven pickup.* actions, refusals, one swap, session never saved
	PickupFlowTests.register(runner)  # V2-ITEM-001b step C9: the event in a real won fight, hold rule, end mark, Resolve, reload
	PickupDebugTests.register(runner)  # V2-ITEM-001b step C10: debug producer modes event and arm, scene check and apply
	PickupDebugMenuTests.register(runner)  # V2-ITEM-001b step U11a: debug scene menu formatter and confirm state
	PickupDebugMenuSceneTests.register(runner)  # V2-ITEM-001b step U11a: debug scene menu scene, signals and AppRoot wiring
	PickupProbeTests.register(runner)  # V2-ITEM-001b step C11: probes P1 finds chance, P2 pick rule Standing 1 vs 9, P3 real freeze rate (env-gated)
	PickupUnwiredTests.register(runner)  # V2-ITEM-001b step C12: code markers of the unwired register match follow-ups.md
	PickupUiHostTests.register(runner)  # V2-ITEM-001b step U1: flow.pickup routes to the combat board, the empty stage, the Skip and Continue controls (U9-2; the debug placeholder is gone)
	PickupUiTextTests.register(runner)  # V2-ITEM-001b step U2: pickup text module, proposed-copy fixture, theme variations, contrast
	PickupPlannerTests.register(runner)  # V2-ITEM-001b step U3: pure intro timeline and swap planners
	PickupPackStripTests.register(runner)  # V2-ITEM-001b step U4: the Travel pack strip, tone, tokens, 24 px above the EchoBar
	PickupCameraFrameTests.register(runner)  # V2-ITEM-001b R2b: pickup camera framing (D-73), planner and real board host
	PickupFindsLayerTests.register(runner)  # V2-ITEM-001b R3: finds on their board tiles during the pickup event
	PickupBarkTests.register(runner)  # V2-ITEM-001b R4: the chooser bark over the row token in the idle picture
	PickupIntroTests.register(runner)  # V2-ITEM-001b R6d: the intro bark, the skip transition and reduced motion
	PickupInputTests.register(runner)  # V2-ITEM-001b U7: taps, keys, the details card, the camera floor, the allowance tooltips (suite pickup_ui, `input_*`; two tests in inventory_ui)
	PickupItemsTests.register(runner)  # V2-ITEM-001b R6c: the finds reveal, are carried to the chooser's head and fly into the pack strip (suite pickup_ui, `items_*`)
	PickupWalkTests.register(runner)  # V2-ITEM-001b R6b: the chooser walks its legs on the token layer; the idle picture
	PickupPointerTests.register(runner)  # V2-ITEM-001b R6a: the intro clock and the drifting pointer mote (no selection ring)
	# REGISTER LAST, ALWAYS. V2-COMBAT-003 phase 10 owner decision 7: this suite reads the
	# legacy-selector ledger every earlier suite fills, so it must run after all of them.
	MovementFallbackGuardTests.register(runner)

	# Isolated runs only: copy the serial run's ledger-clearing rule (tests/LegacyLedgerFile.gd).
	# This needs the full registration order, so it runs before the filter trims the runner.
	LegacyLedgerFile.install_serial_wipe(runner)

	# Suite filter: "tests" with no argument runs everything, unchanged. "tests <filter>"
	# matches the suite's reported name (text before "/" in each test's registered name,
	# the same grouping used for the "✅ suite — N passed" lines below) case-insensitively,
	# substring match, so "tests snapshot" catches snapshot_purity, snapshot_contract, and
	# snapshot_fingerprint together.
	#
	# "tests =<a>,<b>,..." is an exact-match mode, additive: a leading "=" switches from
	# substring containment to case-insensitive suite-name EQUALITY, comma-separated, so a
	# caller (scripted/sharded runs) can select suites whose names collide as substrings of
	# each other (e.g. "combat_roundtrip" vs. sibling suites containing "combat") without
	# pulling those siblings in. Ordinary "tests <filter>" behaviour is unchanged.
	var suite_filter := ""
	if parts.size() > 1:
		suite_filter = str(parts[1]).strip_edges().to_lower()

	var exact_mode := suite_filter.begins_with("=")
	var exact_names: Array = []
	if exact_mode:
		for n in suite_filter.substr(1).split(","):
			var trimmed := str(n).strip_edges()
			if not trimmed.is_empty():
				exact_names.append(trimmed)

	if not suite_filter.is_empty():
		var known_suites: Array = []
		var matched_tests: Array = []
		var matched_suites: Array = []
		for t in runner._tests:
			var rname := str(t.get("name", "unnamed"))
			var slash_idx := rname.find("/")
			var suite_name := rname.substr(0, slash_idx) if slash_idx >= 0 else rname
			if not known_suites.has(suite_name):
				known_suites.append(suite_name)
			var is_match := exact_names.has(suite_name.to_lower()) if exact_mode else suite_name.to_lower().find(suite_filter) >= 0
			if is_match:
				matched_tests.append(t)
				if not matched_suites.has(suite_name):
					matched_suites.append(suite_name)

		if matched_tests.is_empty():
			known_suites.sort()
			_debug_print("No suite matches filter '%s'. Available suites:" % suite_filter)
			for s in known_suites:
				_debug_print("  " + str(s))
			_flush_logs_to_console()
			return

		# Exact mode requests a list of specific suite names (scripted/sharded callers). If ANY
		# requested name matched zero tests — a typo or a stale name after a suite rename — that
		# suite's tests silently vanish from the total with no error otherwise. Fail loudly, same
		# severity as the "no suite matches" case above, rather than let one bad name pass silently.
		if exact_mode:
			var matched_suites_lower: Array = []
			for s in matched_suites:
				matched_suites_lower.append(str(s).to_lower())
			var unmatched_names: Array = []
			for requested in exact_names:
				if not matched_suites_lower.has(requested):
					unmatched_names.append(requested)
			if not unmatched_names.is_empty():
				known_suites.sort()
				_debug_print("Exact-match filter requested suite name(s) that matched NOTHING: %s. Available suites:" % ", ".join(unmatched_names))
				for s in known_suites:
					_debug_print("  " + str(s))
				_flush_logs_to_console()
				return

		runner._tests = matched_tests
		matched_suites.sort()
		_debug_print("Filter '%s' applied — running %d suite(s): %s" % [
			suite_filter, matched_suites.size(), ", ".join(matched_suites)
		])

	# Sharded runs: load the other shards' legacy-selector ledgers before the guard suite runs
	# (ECHOES_LEGACY_LEDGER_IN, see tests/LegacyLedgerFile.gd). Unset in every other run.
	for ledger_line in LegacyLedgerFile.merge_from_env():
		_debug_print(str(ledger_line))

	var result: Dictionary = runner.run_all()
	# Isolated runs (ECHOES_TEST_SAVE_DIR set): write this process's ledger for the merge step.
	var ledger_dump_report := LegacyLedgerFile.dump_if_isolated()
	if not ledger_dump_report.is_empty():
		_debug_print(ledger_dump_report)
	_debug_print("Tests: %d total, %d passed, %d failed" % [
		int(result.get("total", 0)),
		int(result.get("passed", 0)),
		int(result.get("failed", 0))
	])

	var results: Array = result.get("results", [])

	# Group by suite prefix (text before first "/") for compact, scannable output.
	var suite_order: Array = []
	var suite_map: Dictionary = {}  # suite → { passed, failed, failures[] }
	for r in results:
		var rname := str(r.get("name", "unnamed"))
		var slash_idx := rname.find("/")
		var suite := rname.substr(0, slash_idx) if slash_idx >= 0 else rname
		if not suite_map.has(suite):
			suite_order.append(suite)
			suite_map[suite] = { "passed": 0, "failed": 0, "failures": [] }
		if bool(r.get("ok", false)):
			suite_map[suite]["passed"] += 1
		else:
			suite_map[suite]["failed"] += 1
			(suite_map[suite]["failures"] as Array).append(
				"  ❌ " + rname + " — " + str(r.get("error", "unknown error"))
			)

	for suite in suite_order:
		var s: Dictionary = suite_map[suite]
		var n_pass := int(s.get("passed", 0))
		var n_fail := int(s.get("failed", 0))
		if n_fail == 0:
			_debug_print("✅ %s — %d passed" % [suite, n_pass])
		else:
			_debug_print("❌ %s — %d passed, %d failed" % [suite, n_pass, n_fail])
			for fail_line in (s.get("failures", []) as Array):
				_debug_print(str(fail_line))

	for known_line in CoreTestRunner.format_known_failure_lines(results):
		_debug_print(str(known_line))

	for timing_line in CoreTestRunner.format_timing_report(results, 20):
		_debug_print(str(timing_line))

	_flush_logs_to_console()

func _run_echo_command(parts: Array) -> void:
	# Usage:
	#   echo gentest
	if parts.size() < 2:
		_debug_print("Usage: echo gentest")
		return

	var op := str(parts[1]).to_lower()
	if op != "gentest":
		_debug_print("Unknown echo op: %s (use gentest)" % op)
		return

	# Capture log window so we can print the structured payload to the debug panel.
	var start_idx := _last_log_index

	var snap := runtime.dispatch({ "type": "debug.echo.gen_test" })
	_render_snapshot(snap)

	# Print payload from the debug.echo.gen_test log (if present)
	var logs := logger.get_logs()
	for i in range(start_idx, logs.size()):
		var e: Dictionary = logs[i]
		if str(e.get("type", "")) == "debug.echo.gen_test":
			# now extract payload, but we’ll discover its key next
			var p_v: Variant = e.get("data", {})
			var p: Dictionary = p_v if p_v is Dictionary else {}

			_debug_print("EchoFactory gen test:")
			_debug_print("seed_root = %s" % str(p.get("seed_root", "")))
			_debug_print("path_a = %s" % str(p.get("path_a", "")))
			_debug_print("path_b = %s" % str(p.get("path_b", "")))
			_debug_print("fp1 = %s" % str(p.get("fingerprint_1", "")))
			_debug_print("fp2 = %s" % str(p.get("fingerprint_2", "")))
			_debug_print("fp3 = %s" % str(p.get("fingerprint_3", "")))
			_debug_print("same_path_equal = %s" % str(p.get("same_path_equal", false)))
			_debug_print("diff_path_differs = %s" % str(p.get("diff_path_differs", false)))
			break

	_flush_logs_to_console()

func _run_seed_command(parts: Array) -> void:
	# Usage:
	#   seed show
	#   seed set <seed_string>
	#   seed reset <seed_string>
	if parts.size() < 2:
		_debug_print("Usage: seed show | seed set <seed> | seed reset <seed>")
		return

	var op := str(parts[1]).to_lower()

	if op == "show":
		var snap := runtime.dispatch({ "type": "debug.seed.show" })
		_render_snapshot(snap)

		# Print the seed values explicitly (do not rely on LogFormatter payload rendering)
		var save_ref: Dictionary = runtime.get_save_data()
		var camp_v : Variant = save_ref.get("campaign", {})
		var camp: Dictionary = camp_v if camp_v is Dictionary else {}
		var seed_root := str(camp.get("seed_root", ""))
		var seed_source := str(camp.get("seed_source", ""))
		var root_seed := int(camp.get("root_seed", 0))

		_debug_print("seed_root = %s" % seed_root)
		_debug_print("seed_source = %s" % seed_source)
		_debug_print("root_seed = %d" % root_seed)

		_flush_logs_to_console()
		return

	if op != "set" and op != "reset":
		_debug_print("Unknown seed op: %s (use show/set/reset)" % op)
		return

	if parts.size() < 3:
		_debug_print("Missing seed string. Example: seed %s my-seed-123" % op)
		return

	var seed_str := str(parts[2]).strip_edges()
	if seed_str.is_empty():
		_debug_print("Seed cannot be empty.")
		return

	var action_type := "debug.seed.set" if op == "set" else "debug.seed.reset"
	var snap := runtime.dispatch({
		"type": action_type,
		"seed_root": seed_str
	})

	_render_snapshot(snap)

	# Print updated seed values explicitly
	var save_ref: Dictionary = runtime.get_save_data()
	var camp_v : Variant = save_ref.get("campaign", {})
	var camp: Dictionary = camp_v if camp_v is Dictionary else {}
	var seed_root2 := str(camp.get("seed_root", ""))
	var seed_source2 := str(camp.get("seed_source", ""))
	var root_seed2 := int(camp.get("root_seed", 0))

	_debug_print("seed_root = %s" % seed_root2)
	_debug_print("seed_source = %s" % seed_source2)
	_debug_print("root_seed = %d" % root_seed2)

	_flush_logs_to_console()

func _run_summon_command(parts: Array) -> void:
	# Usage: summon [count]
	var count := 1
	if parts.size() >= 2:
		count = max(1, int(parts[1]))
	count = min(count, 10)

	var now_unix := int(Time.get_unix_time_from_system())
	var snap := runtime.dispatch({
		"type": "sanctum.summon",
		"count": count,
		"now_unix": now_unix
	})
	_render_snapshot(snap)

	# print result
	var save_ref: Dictionary = runtime.get_save_data()
	var sanctum: Dictionary = (save_ref.get("sanctum", {}) as Dictionary)
	var roster: Array = sanctum.get("roster", [])
	var summon_count := int(sanctum.get("summon_count", 0))
	var econ_after := EconomyService.new(save_ref)

	_debug_print("Summon x%d → roster=%d summon_count=%d ase=%d" % [
		count, roster.size(), summon_count, econ_after.get_ase()
	])

	_flush_logs_to_console()

# EMOTION-001: emotion debug command
# Usage:
#   emotion          — print emotion block for all roster echoes
#   emotion <echo_id> — print emotion block for a specific echo by id
func _run_emotion_command(parts: Array) -> void:
	if parts.size() >= 2 and str(parts[1]) == "set":
		_run_emotion_set_command(parts)
		return
	var save_ref: Dictionary = runtime.get_save_data()
	var sanctum: Dictionary = (save_ref.get("sanctum", {}) as Dictionary)
	var roster: Array = sanctum.get("roster", []) as Array

	if roster.is_empty():
		_debug_print("emotion: roster is empty")
		_flush_logs_to_console()
		return

	var target_id := ""
	if parts.size() >= 2:
		target_id = str(parts[1]).strip_edges()

	var found := false
	for echo_v in roster:
		if not (echo_v is Dictionary):
			continue
		var echo: Dictionary = echo_v as Dictionary
		var eid := str(echo.get("id", ""))

		if target_id != "" and eid != target_id:
			continue

		var _emo := EmotionService.get_emotion(echo)
		_debug_print("emotion | id=%s name=%s faith=%d morale_base=%d morale_current=%d tier=%s fear=%d" % [
			eid,
			str(echo.get("name", "?")),
			int(_emo.get("faith",          50)),
			int(_emo.get("morale_base",    50)),
			int(_emo.get("morale_current", 50)),
			EmotionService.get_morale_tier(int(_emo.get("morale_current", 50))),
			int(_emo.get("fear_current",   0))
		])
		found = true

		if target_id != "":
			break

	if target_id != "" and not found:
		_debug_print("emotion: echo_id '%s' not found in roster" % target_id)

	_flush_logs_to_console()

# Usage:
#   hero_info <echo_id> — print archetype, bias, dialogue key, bark, traits, vectors, stats
func _run_hero_info_command(parts: Array) -> void:
	if parts.size() < 2:
		_debug_print("Usage: hero_info <echo_id>")
		_flush_logs_to_console()
		return

	var target_id := str(parts[1]).strip_edges()
	var save_ref: Dictionary = runtime.get_save_data()
	var sanctum: Dictionary  = save_ref.get("sanctum", {}) as Dictionary
	var roster: Array        = sanctum.get("roster", []) as Array

	for echo_v in roster:
		if not (echo_v is Dictionary):
			continue
		var echo: Dictionary = echo_v as Dictionary
		if str(echo.get("id", "")) != target_id:
			continue

		var arch  := str(echo.get("archetype_birth", ""))
		var bias  := PersonalityArchetype.combat_bias(arch)
		var dkey  := PersonalityArchetype.dialogue_key(arch)
		var t_v   := echo.get("traits", {}) as Dictionary
		var tier  := ShoutBank.get_tier(int(t_v.get("courage", 0)), int(t_v.get("wisdom", 0)), int(t_v.get("faith", 0)))
		var bark  := ShoutBank.get_shout("arrival", arch, tier)
		var stats := echo.get("stats", {}) as Dictionary
		var vs    := echo.get("vector_scores", {}) as Dictionary
		var dom_v := str(echo.get("dominant_vector", "?"))

		_debug_print("[hero_info] id=%s  name=%s  arch=%s  bias=%s  dialogue=%s" % [
			target_id, str(echo.get("name", "?")), arch, bias, dkey
		])
		_debug_print("  traits: courage=%d wisdom=%d faith=%d" % [
			int(t_v.get("courage", 0)), int(t_v.get("wisdom", 0)), int(t_v.get("faith", 0))
		])
		_debug_print("  vectors: dominant=%s  (vanguard=%d protector=%d seeker=%d pillar=%d)" % [
			dom_v,
			int(vs.get("vanguard", 0)), int(vs.get("protector", 0)),
			int(vs.get("seeker", 0)),   int(vs.get("pillar", 0))
		])
		_debug_print("  stats: hp=%d atk=%d def=%d agi=%d speed=%d" % [
			int(stats.get("max_hp", 0)), int(stats.get("atk", 0)), int(stats.get("def", 0)),
			int(stats.get("agi", 0)),    int(stats.get("speed", 0))
		])
		_debug_print("  Bark: \"%s\"" % bark)
		_flush_logs_to_console()
		return

	_debug_print("hero_info: echo_id '%s' not found in roster" % target_id)
	_flush_logs_to_console()


# COMBAT-006: dev toggle for encounter objective.
# Usage: combat_objective <combat|purify_shrine|recover|protect|endure|pursue|guide_spirit|show>
# V2-STAGE-004 P3c: for guide_spirit, optional 3rd/4th tokens force the two seeded rolls:
#   combat_objective guide_spirit [protect|escort] [join|nojoin]
# Omitting them clears both dev fields to "" (seeded). Any non-guide mode also clears both.
func _run_combat_objective_command(parts: Array) -> void:
	var valid_modes: Array = [
		EncounterResolutionModes.COMBAT,
		EncounterResolutionModes.PURIFY_SHRINE,
		EncounterResolutionModes.RECOVER,
		EncounterResolutionModes.PROTECT,
		EncounterResolutionModes.ENDURE,
		EncounterResolutionModes.PURSUE,
		EncounterResolutionModes.GUIDE_SPIRIT,
	]
	if parts.size() < 2:
		_debug_print("Usage: combat_objective <combat|purify_shrine|recover|protect|endure|pursue|guide_spirit|show> | guide_spirit [protect|escort] [join|nojoin]")
		return
	var op: String = parts[1].to_lower()
	if op == "show":
		var current: String = runtime.flow_ctx.dev_combat_objective
		if current.is_empty():
			_debug_print("combat_objective: using default (resolved from stage objective)")
		else:
			_debug_print("combat_objective: override = %s" % current)
		var gm: String = runtime.flow_ctx.dev_guide_mode
		var gj: String = runtime.flow_ctx.dev_guide_joins
		_debug_print("guide_mode override: %s | guide_joins override: %s" % [
			("seeded" if gm.is_empty() else gm), ("seeded" if gj.is_empty() else gj)])
		return
	if op in valid_modes:
		runtime.flow_ctx.dev_combat_objective = op
		# V2-STAGE-004 P3c: guide_spirit sub-tokens force the two seeded rolls; any other
		# mode clears both back to "" (seeded).
		if op == EncounterResolutionModes.GUIDE_SPIRIT:
			var forced_mode: String = ""
			var forced_joins: String = ""
			if parts.size() >= 3:
				var m: String = str(parts[2]).to_lower()
				if m == "protect" or m == "escort":
					forced_mode = m
				else:
					_debug_print("Ignoring unknown guide mode token '%s' (use protect|escort)" % m)
			if parts.size() >= 4:
				var j: String = str(parts[3]).to_lower()
				if j == "join" or j == "nojoin":
					forced_joins = j
				else:
					_debug_print("Ignoring unknown guide joins token '%s' (use join|nojoin)" % j)
			runtime.flow_ctx.dev_guide_mode = forced_mode
			runtime.flow_ctx.dev_guide_joins = forced_joins
			_debug_print("guide overrides: mode=%s joins=%s" % [
				("seeded" if forced_mode.is_empty() else forced_mode),
				("seeded" if forced_joins.is_empty() else forced_joins)])
		else:
			runtime.flow_ctx.dev_guide_mode = ""
			runtime.flow_ctx.dev_guide_joins = ""
		# Reset encounter state so next entry uses the new objective.
		runtime.flow_ctx.encounter_ctx = null
		runtime.flow_ctx.encounter_machine = null
		_debug_print("combat_objective set to: %s — encounter reset, re-enter combat to apply" % op)
	else:
		_debug_print("Unknown mode '%s'. Use: combat|purify_shrine|recover|protect|endure|pursue|guide_spirit" % op)
	_flush_logs_to_console()


# ────────────────────────────────────────────────────────────────────────────
# V2-STAGE-004 Phase 4 dev commands — manual testing aids for the conversation-RNG-
# gated combat seams. Dev-only; each command guards the "must be exploring a stage"
# precondition here (before dispatching) so the player-facing message always reaches
# the debug panel, mirroring the guide_spirit dev-override precedent's determinism.
# ────────────────────────────────────────────────────────────────────────────

# V2-ITEM-001a: adds placeholder items for a play test (debug builds only). Usage: inventory produce [direct|gather]
# `direct` puts them in the Sanctum or the pack; `gather` adds them to the packs of a live path.
func _run_inventory_command(parts: PackedStringArray) -> void:
	# The producer is a play-test tool. A release build refuses; the core action is unchanged.
	if not OS.is_debug_build():
		_debug_print("inventory: this command works in debug builds only.")
		_flush_logs_to_console()
		return
	if parts.size() < 2 or parts[1].to_lower() != "produce":
		_debug_print(_PICKUP_USAGE)
		_flush_logs_to_console()
		return
	var mode := parts[2].to_lower() if parts.size() > 2 else "direct"
	if not ["direct", "gather", "event", "arm"].has(mode):
		_debug_print("inventory produce: mode must be direct, gather, event or arm.")
		_flush_logs_to_console()
		return
	var payload := { "mode": mode }
	if mode == "event" or mode == "arm":
		var parsed := parse_pickup_options(parts, 3, false)
		if not parsed["ok"]:
			_debug_print(str(parsed["usage"]))
			_flush_logs_to_console()
			return
		payload.merge(parsed["payload"])
	var start_idx := _last_log_index
	var snap := runtime.dispatch({ "type": "debug.inventory.produce", "payload": payload })
	_render_snapshot(snap)
	var denied := _log_of("debug.inventory.produce.denied", start_idx)
	if not denied.is_empty():
		var d: Dictionary = denied["data"]
		_debug_print("inventory produce (%s) denied: %s %s" % [mode, str(d.get("reason_key", "")), str(d.get("text", ""))])
	else:
		_debug_print("inventory produce (%s): see the log lines for what was added or refused." % mode)
	_flush_logs_to_console()


const _PICKUP_USAGE := "Usage: inventory produce [direct|gather] | inventory produce event|arm [ids=a,b] [grades=g1,g2] [count=N] [rank=C] [standing=N] [chooser=<id>] [fallen=<id>] [cap=N] [held=a,b] [swapused]"
const _PICKUP_SCENE_USAGE := "Usage: pickup scene check <event_now|arm> [options] | pickup scene apply <event_now|arm> yes [options] (options as in inventory produce event; scenes also take frozen and fullpack)"


## Pure parse of the `key=value` words of a pickup scene or producer command, from index `from`.
## Returns { ok, usage, payload }. Flags: swapused; frozen and fullpack only when `scene_flags` (pickup scene commands).
static func parse_pickup_options(parts: PackedStringArray, from: int, scene_flags: bool = true) -> Dictionary:
	var payload := {}
	var lists := { "ids": "ids", "grades": "grades", "held": "held" }
	var numbers := { "count": "count", "cap": "cap", "standing": "chooser_standing" }
	var texts := { "rank": "rank", "chooser": "chooser_id", "fallen": "fallen" }
	var flags := { "swapused": "swap_used", "frozen": "frozen", "fullpack": "full_pack" }
	for i in range(from, parts.size()):
		var word := parts[i]
		if flags.has(word.to_lower()):
			if not scene_flags and word.to_lower() != "swapused":
				return { "ok": false, "usage": _PICKUP_USAGE, "payload": {} }
			payload[flags[word.to_lower()]] = true
			continue
		var kv := word.split("=", true, 1)
		var key := kv[0].to_lower()
		if kv.size() != 2 or kv[1].is_empty():
			return { "ok": false, "usage": _PICKUP_USAGE, "payload": {} }
		if lists.has(key):
			payload[lists[key]] = Array(kv[1].split(",", false))
		elif numbers.has(key) and kv[1].is_valid_int():
			payload[numbers[key]] = kv[1].to_int()
		elif texts.has(key):
			payload[texts[key]] = kv[1].to_upper() if key == "rank" else kv[1]
		else:
			return { "ok": false, "usage": _PICKUP_USAGE, "payload": {} }
	return { "ok": true, "usage": "", "payload": payload }


## The newest log entry of `type` at or after `from`, or {}.
func _log_of(type: String, from: int) -> Dictionary:
	return _newest_log(logger.get_logs(), type, from)


static func _newest_log(logs: Array, type: String, from: int) -> Dictionary:
	for i in range(logs.size() - 1, from - 1, -1):
		if str((logs[i] as Dictionary).get("type", "")) == type:
			return logs[i]
	return {}


## The console lines of a scene result (see `_dispatch_pickup_scene`). Pure: no dispatch, no state.
static func pickup_scene_lines(verb: String, confirm: bool, result: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var kind := str(result.get("kind", ""))
	if kind == "gate":
		lines.append("pickup: this command works in debug builds only.")
		return lines
	var d: Dictionary = result.get("report", {})
	if kind != "report":
		lines.append("pickup scene %s: refused (%s)." % [verb, str(d.get("reason_key", "see the log"))])
		return lines
	lines.append("pickup scene %s %s: %s" % [verb, str(d.get("scene", "")), "ready" if bool(d.get("ok", false)) else "NOT ready"])
	for line in d.get("errors", []):
		lines.append("  ERROR: " + str(line))
	for row in d.get("setup", []):
		lines.append("  - " + str((row as Dictionary).get("text", "")))
		for c in (row as Dictionary).get("commands", []):
			lines.append("      command: " + str(c))
	if verb == "apply" and not confirm and bool(d.get("ok", false)):
		lines.append("  Nothing changed. Add the word yes to apply: pickup scene apply %s yes" % str(d.get("scene", "")))
	return lines


## Checks or applies a pickup debug scene for the console and the F1 menu (debug builds only: it refuses BEFORE any
## dispatch). `verb` is "check" or "apply"; `confirm` is sent for apply only. The caller flushes the logs.
## Returns pure data: { kind, report, frozen_not_reached }.
##   kind "gate":   release build, nothing sent; report {}.
##   kind "denied": nothing ran (bad verb, unknown scene, missing fixture), core logged no answer, or the apply
##                  could not open the event; report = data of `debug.pickup.scene.denied` or `debug.pickup.not_opened`
##                  ({ reason_key, ... }) or {}.
##   kind "report": report = data of `debug.pickup.scene.check` or `.apply`
##                  ({ scene, ok, errors, keys, setup } and, for apply, applied and confirmed).
##   frozen_not_reached = data of `debug.pickup.scene.frozen_not_reached` ({ chooser, standing }) for apply, else {}.
func _dispatch_pickup_scene(verb: String, scene: String, options: Dictionary, confirm: bool) -> Dictionary:
	if not OS.is_debug_build():
		return { "kind": "gate", "report": {}, "frozen_not_reached": {} }
	if verb != "check" and verb != "apply":
		return { "kind": "denied", "report": { "reason_key": "bad_verb" }, "frozen_not_reached": {} }
	var start_idx := _last_log_index
	var payload := { "scene": scene, "options": options }
	if verb == "apply":
		payload["confirm"] = confirm
	var snap := runtime.dispatch({ "type": "debug.pickup.scene." + verb, "payload": payload })
	_render_snapshot(snap)
	var result := pickup_scene_result(verb, logger.get_logs(), start_idx)
	return pickup_scene_checked(verb, scene, result, str(snap.get("type", "")))


## An applied "event now" must leave the pickup snapshot open. If it did not, the result is a `not_opened` denial. Pure.
static func pickup_scene_checked(verb: String, scene: String, result: Dictionary, snapshot_type: String) -> Dictionary:
	if verb != "apply" or scene != DebugSceneReport.SCENE_EVENT_NOW or str(result.get("kind", "")) != "report":
		return result
	var report: Dictionary = result.get("report", {})
	if not bool(report.get("applied", false)) or snapshot_type == FlowStateIds.PICKUP:
		return result
	return { "kind": "denied", "report": { "reason_key": "not_opened" }, "frozen_not_reached": {} }


## Reads the answer of one scene dispatch from the log lines at or after `from`. Pure.
## An apply that logged `debug.pickup.not_opened` is a denial even when core also logged the apply line.
static func pickup_scene_result(verb: String, logs: Array, from: int) -> Dictionary:
	if verb == "apply":
		var not_opened := _newest_log(logs, "debug.pickup.not_opened", from)
		if not not_opened.is_empty():
			return { "kind": "denied", "report": not_opened.get("data", {}), "frozen_not_reached": {} }
	var entry := _newest_log(logs, "debug.pickup.scene." + verb, from)
	if entry.is_empty():
		var denied: Dictionary = _newest_log(logs, "debug.pickup.scene.denied", from).get("data", {})
		return { "kind": "denied", "report": denied, "frozen_not_reached": {} }
	var frozen: Dictionary = {}
	if verb == "apply":
		frozen = _newest_log(logs, "debug.pickup.scene.frozen_not_reached", from).get("data", {})
	return { "kind": "report", "report": entry["data"], "frozen_not_reached": frozen }


# Checks or applies a pickup debug scene (debug builds only). `apply` changes the save only with the word `yes`.
func _run_pickup_command(parts: PackedStringArray) -> void:
	if not OS.is_debug_build():
		_debug_print("pickup: this command works in debug builds only.")
		_flush_logs_to_console()
		return
	var verb := parts[2].to_lower() if parts.size() > 2 else ""
	if parts.size() < 4 or parts[1].to_lower() != "scene" or (verb != "check" and verb != "apply"):
		_debug_print(_PICKUP_SCENE_USAGE)
		_flush_logs_to_console()
		return
	var confirm := verb == "apply" and parts.size() > 4 and parts[4].to_lower() == "yes"
	var parsed := parse_pickup_options(parts, 5 if confirm else 4)
	if not parsed["ok"]:
		_debug_print(_PICKUP_SCENE_USAGE)
		_flush_logs_to_console()
		return
	var result := _dispatch_pickup_scene(verb, parts[3].to_lower(), parsed["payload"], confirm)
	for line in pickup_scene_lines(verb, confirm, result):
		_debug_print(line)
	_flush_logs_to_console()


const _RECIPE_USAGE := "Usage: recipe check|pay <type_id> <grade|ungraded> [make|upgrade]"


## Pure parse of the console words. Returns { ok, usage, payload }; a fifth word after the route is ignored.
static func parse_recipe_command(parts: PackedStringArray) -> Dictionary:
	var op := parts[1].to_lower() if parts.size() > 1 else ""
	var route := parts[4].to_lower() if parts.size() > 4 else "make"
	if (op != "check" and op != "pay") or parts.size() < 4 or (route != "make" and route != "upgrade"):
		return { "ok": false, "usage": _RECIPE_USAGE, "payload": {} }
	return { "ok": true, "usage": "", "payload": { "op": op, "type_id": parts[2], "grade": parts[3], "route": route } }


# Checks or pays a placeholder recipe price (debug builds only).
func _run_recipe_command(parts: PackedStringArray) -> void:
	if not OS.is_debug_build():
		_debug_print("recipe: this command works in debug builds only.")
		_flush_logs_to_console()
		return
	var parsed := parse_recipe_command(parts)
	if not parsed["ok"]:
		_debug_print(str(parsed["usage"]))
		_flush_logs_to_console()
		return
	var payload: Dictionary = parsed["payload"]
	var op: String = payload["op"]
	var route: String = payload["route"]
	var start_idx := _last_log_index
	var snap := runtime.dispatch({ "type": "debug.recipe.run", "payload": payload })
	_render_snapshot(snap)
	var logs := logger.get_logs()
	for i in range(start_idx, logs.size()):
		var e: Dictionary = logs[i]
		var d: Dictionary = e.get("data", {}) if e.get("data", {}) is Dictionary else {}
		if str(e.get("type", "")) == "debug.recipe.run.denied":
			_debug_print("recipe %s denied: %s" % [op, str(d.get("reason_key", ""))])
		elif str(e.get("type", "")) == "debug.recipe.run":
			var cost: Dictionary = d.get("cost", {})
			var line := "recipe %s %s %s %s: key=%s | price Ekwan %s, Ase %s | before Ekwan %d, Ase %d" % [
				op, parts[2], parts[3], route, str(d.get("reason_key", "")),
				str(cost.get("ekwan", "-")), str(cost.get("ase", "-")),
				int(d["before"]["ekwan"]), int(d["before"]["ase"])]
			if op == "pay":
				line += " | after Ekwan %d, Ase %d | paid=%s" % [int(d["after"]["ekwan"]), int(d["after"]["ase"]), str(d.get("paid", false))]
			_debug_print(line)
	_flush_logs_to_console()


# TEMPORARY (remove when V2-SANCTUM-004 wires the clock)
const _THREAD_GRANT_USAGE := "Usage: thread grant <count> [virtue] [clean|compromised|broken]"
const _THREAD_AGE_USAGE := "Usage: thread age [steps] [trigger_id]"
const _THREAD_TIERS := ["clean", "compromised", "broken"]


# TEMPORARY (remove when V2-SANCTUM-004 wires the clock)
## Pure parse. Returns { ok, usage, action }. The runtime checks the upper limits and the virtue name.
static func parse_thread_command(parts: PackedStringArray) -> Dictionary:
	var op := parts[1].to_lower() if parts.size() > 1 else ""
	if op == "grant":
		if parts.size() < 3 or parts.size() > 5 or not parts[2].is_valid_int() or int(parts[2]) < 1:
			return { "ok": false, "usage": _THREAD_GRANT_USAGE, "action": {} }
		var payload := { "count": int(parts[2]) }
		var extra: Array = []
		for i in range(3, parts.size()):
			extra.append(parts[i].to_lower())
		if extra.size() == 2:
			if not _THREAD_TIERS.has(extra[1]):
				return { "ok": false, "usage": _THREAD_GRANT_USAGE, "action": {} }
			payload["virtue"] = extra[0]
			payload["tier"] = extra[1]
		elif extra.size() == 1:
			payload["tier" if _THREAD_TIERS.has(extra[0]) else "virtue"] = extra[0]
		return { "ok": true, "usage": "", "action": { "type": "debug.thread.grant", "payload": payload } }
	if op == "age":
		if parts.size() > 4 or (parts.size() > 2 and (not parts[2].is_valid_int() or int(parts[2]) < 1)):
			return { "ok": false, "usage": _THREAD_AGE_USAGE, "action": {} }
		var payload := { "steps": int(parts[2]) if parts.size() > 2 else 1 }
		if parts.size() > 3:
			payload["trigger_id"] = parts[3]
		return { "ok": true, "usage": "", "action": { "type": "debug.thread.age", "payload": payload } }
	return { "ok": false, "usage": _THREAD_GRANT_USAGE + " | " + _THREAD_AGE_USAGE.trim_prefix("Usage: "), "action": {} }


# TEMPORARY (remove when V2-SANCTUM-004 wires the clock)
## Turns the debug.thread.* log entries (from `from` on) into console lines.
static func thread_console_lines(logs: Array, from: int) -> Array:
	var lines: Array = []
	for i in range(from, logs.size()):
		var e: Dictionary = logs[i]
		var d: Dictionary = e.get("data", {}) if e.get("data", {}) is Dictionary else {}
		match str(e.get("type", "")):
			"debug.thread.grant":
				lines.append("thread grant: granted %s | tier %s | cap %d | held %d | loose %d" % [
					", ".join(PackedStringArray(d.get("granted", []))), str(d.get("tier", "")),
					int(d.get("cap", 0)), int(d.get("held", 0)), int(d.get("loose", 0))])
			"debug.thread.grant.denied":
				lines.append("thread grant denied: %s" % str(d.get("reason", "")))
			"debug.thread.age.denied":
				lines.append("thread age denied: %s" % str(d.get("reason", "")))
			"debug.thread.age":
				var line := "thread age step %d of %d | trigger_id %s | loose_before_call %d | ignored_repeat %s | skipped %s%s | aged %s | coming_undone %s | forgiven %s" % [
					int(d.get("step", 0)), int(d.get("steps", 0)), str(d.get("trigger_id", "")),
					int(d.get("loose_before_call", 0)), str(d.get("ignored_repeat", false)), str(d.get("skipped", false)),
					(" (%s)" % str(d.get("skip_reason", ""))) if bool(d.get("skipped", false)) else "",
					str(d.get("aged", [])), str(d.get("coming_undone", [])), str(d.get("forgiven", []))]
				lines.append(line)
				if str(d.get("note", "")) != "":
					lines.append("  note: " + str(d["note"]))
				for u_v in d.get("unravelled", []):
					var u: Dictionary = u_v if u_v is Dictionary else {}
					lines.append("  unravelled: thread_id %s | virtue %s | quality_tier %s | echo_ids %s" % [
						str(u.get("thread_id", "")), str(u.get("virtue", "")), str(u.get("quality_tier", "")), str(u.get("echo_ids", []))])
	return lines


# TEMPORARY (remove at S13 of V2-WEAVE-003)
const _MOMENT_USAGE := "Usage: thread moment <promotion|cap|arrival|unravel|forgiveness>"


# TEMPORARY (remove at S13 of V2-WEAVE-003)
## Made-up { before, after } Sanctum snapshots for one Thread moment. Pure. Empty when the name is unknown.
static func thread_moment_fixture(kind: String) -> Dictionary:
	var held_before: Array = [1, 2, 3, 4]
	var loose_before: Array = [5, "6!"]
	var cap_before := 4
	var after := { "held": [2, 3, 4, 5], "loose": ["6!"], "cap": 4, "events": [] }
	match kind:
		"promotion":
			pass
		"cap":
			held_before = [1, 2]
			loose_before = []
			after = { "held": [1, 2], "loose": [], "cap": 5, "events": [] }
		"arrival":
			after = { "held": [1, 2, 3, 4], "loose": [5, "6!", 7], "cap": 4, "events": [] }
		"unravel":
			after = { "held": [1, 2, 3, 4], "loose": [5], "cap": 4, "events": [_moment_event(6, false)] }
		"forgiveness":
			after = { "held": [1, 2, 3, 4], "loose": [5, 6], "cap": 4, "events": [_moment_event(6, true)] }
		_:
			return {}
	return { "before": _moment_snapshot(held_before, loose_before, cap_before, []),
		"after": _moment_snapshot(after["held"], after["loose"], int(after["cap"]), after["events"]) }


static func _moment_event(seq: int, forgiven: bool) -> Dictionary:
	return { "thread_id": "debug", "arrived_seq": seq, "virtue": "wisdom", "quality_tier": "clean", "forgiven": forgiven, "t": 7 }


## A loose key given as the string "6!" is a coming-undone ball.
static func _moment_snapshot(held: Array, loose: Array, cap: int, events: Array) -> Dictionary:
	var virtues := ["courage", "wisdom", "humility", "truth"]
	var h: Array = []
	for k in held:
		h.append({ "virtue": virtues[int(k) % 4], "quality_tier": "clean", "arrived_seq": int(k) })
	var l: Array = []
	for k in loose:
		var text := str(k)
		var seq := int(text.trim_suffix("!"))
		l.append({ "virtue": virtues[seq % 4], "quality_tier": "clean", "arrived_seq": seq, "step": "last_step" if text.ends_with("!") else "loose" })
	return { "type": "flow.sanctum", "data": { "thread_held": h, "thread_loose": l, "thread_reserve_cap": cap, "thread_unseen_events": events }, "actions": {} }


# TEMPORARY (remove at S13 of V2-WEAVE-003)
## Plays a made-up moment on the live Sanctum string. No dispatch and no save. The real snapshot comes back at the end.
func _run_thread_moment_command(parts: PackedStringArray) -> void:
	var kind := parts[2].to_lower() if parts.size() > 2 else ""
	var block: Control = _sanctum_shell.realm_result_block() if _sanctum_shell != null else null
	if block != null:
		_run_realm_arrival_command(kind, block)
		return
	var fixture := thread_moment_fixture(kind)
	var string: ThreadString = _sanctum_shell.sanctum_string() if _sanctum_shell != null else null
	if fixture.is_empty():
		_debug_print(_MOMENT_USAGE)
	elif string == null or not string.is_visible_in_tree():
		_debug_print("thread moment: open the Sanctum first. The string must be on screen.")
	elif not string.can_play_moments() or string.is_moment_busy():
		_debug_print("thread moment: the string is busy or not ready. Try again in a moment.")
	elif _sanctum_shell.play_debug_moment(fixture):
		_debug_print("thread moment %s: playing (made-up data, nothing is saved)." % parts[2].to_lower())
	else:
		_debug_print("thread moment: the plan did not play.")
	_flush_logs_to_console()


# TEMPORARY (remove at S13 of V2-WEAVE-003)
## Realm Select is on screen: only "arrival" plays, on the Thread result block (every bead in it). Nothing is saved or announced.
func _run_realm_arrival_command(kind: String, block: Control) -> void:
	if kind != "arrival":
		_debug_print("thread moment: on Realm Select only 'arrival' plays (on the result block). Open the Sanctum for the others.")
	elif bool(block.call("is_arrival_busy")):
		_debug_print("thread moment: the arrival is still playing. Try again in a moment.")
	elif block.call("play_arrival_all"):
		_debug_print("thread moment arrival: playing on the Realm Select result block (nothing is saved).")
	else:
		_debug_print("thread moment arrival: the result block has no beads. Earn Threads in a realm first.")
	_flush_logs_to_console()


# TEMPORARY (remove at S13 of V2-WEAVE-003)
func _run_perf_command(parts: PackedStringArray) -> void:
	var arg := parts[1].to_lower() if parts.size() > 1 else ""
	if arg == "on" or arg == "off":
		perf_readout.set_on(arg == "on")
	elif arg == "reset":
		perf_readout.reset()
	_debug_print("perf readout: %s%s" % ["on" if perf_readout.visible else "off", "" if arg in ["on", "off", "reset"] else " | Usage: perf on|off|reset"])
	_flush_logs_to_console()


# TEMPORARY (remove at S13 of V2-WEAVE-003)
func _run_reduced_command(parts: PackedStringArray) -> void:
	var arg := parts[1].to_lower() if parts.size() > 1 else ""
	if arg == "on" or arg == "off":
		StopMarkMotion.reduced = arg == "on"
	_debug_print("reduced motion: %s%s" % ["on" if StopMarkMotion.reduced else "off", "" if arg in ["on", "off"] else " | Usage: reduced on|off"])
	_flush_logs_to_console()


# TEMPORARY (remove when V2-SANCTUM-004 wires the clock)
func _run_thread_command(parts: PackedStringArray) -> void:
	if not OS.is_debug_build():
		_debug_print("thread: this command works in debug builds only.")
		_flush_logs_to_console()
		return
	# TEMPORARY (remove at S13 of V2-WEAVE-003): the "moment" console branch
	if parts.size() > 1 and parts[1].to_lower() == "moment":
		_run_thread_moment_command(parts)
		return
	var parsed := parse_thread_command(parts)
	if not parsed["ok"]:
		_debug_print(str(parsed["usage"]))
		_flush_logs_to_console()
		return
	var start_idx := _last_log_index
	var snap := runtime.dispatch(parsed["action"])
	_render_snapshot(snap)
	for line in thread_console_lines(logger.get_logs(), start_idx):
		_debug_print(str(line))
	_flush_logs_to_console()


# S12: stages a synthetic temporary_ally contact so the next encounter fought in this
# stage auto-joins it. Usage: spawn_ally
func _run_spawn_ally_command() -> void:
	if str(runtime.flow_ctx.last_snapshot.get("type", "")) != "flow.stage_explore":
		_debug_print("spawn_ally: only usable while exploring a stage (flow.stage_explore).")
		_flush_logs_to_console()
		return
	var snap := runtime.dispatch({ "type": "debug.ally.spawn" })
	_render_snapshot(snap)
	_debug_print("Ally staged — it will join the next encounter.")
	_flush_logs_to_console()


# S13: replicates the claimant-hostile branch — forces immediate combat with
# combat_intro_reason="claimant_hostile". Usage: force_claimant_combat
func _run_force_claimant_combat_command() -> void:
	if str(runtime.flow_ctx.last_snapshot.get("type", "")) != "flow.stage_explore":
		_debug_print("force_claimant_combat: only usable while exploring a stage (flow.stage_explore).")
		_flush_logs_to_console()
		return
	var snap := runtime.dispatch({ "type": "debug.claimant.force_combat" })
	_render_snapshot(snap)
	_debug_print("Hostile Claimant combat forced — entering flow.encounter.")
	_flush_logs_to_console()


# S13: sets/clears explore_map.hostile_charge_sit_id, consumed by the next protect/endure
# objective combat. Usage: force_charge_pressure [on|off]  (default on)
func _run_force_charge_pressure_command(parts: Array) -> void:
	if str(runtime.flow_ctx.last_snapshot.get("type", "")) != "flow.stage_explore":
		_debug_print("force_charge_pressure: only usable while exploring a stage (flow.stage_explore).")
		_flush_logs_to_console()
		return
	var op := "on"
	if parts.size() >= 2:
		op = str(parts[1]).to_lower()
	if op != "on" and op != "off":
		_debug_print("Usage: force_charge_pressure [on|off]")
		_flush_logs_to_console()
		return
	var on := (op == "on")
	var snap := runtime.dispatch({ "type": "debug.charge_pressure.set", "on": on })
	_render_snapshot(snap)
	if on:
		_debug_print("Charge pressure ON — next protect/endure objective combat is harder.")
	else:
		_debug_print("Charge pressure OFF.")
	_flush_logs_to_console()


func _run_emotion_set_command(parts: Array) -> void:
	if parts.size() < 5 or not ["fear", "fear_base", "morale"].has(str(parts[3])) or not str(parts[4]).is_valid_int():
		_debug_print("Usage: emotion set <echo_id> <fear|fear_base|morale> <0-100>")
		_flush_logs_to_console()
		return
	var snap := runtime.dispatch({
		"type": "debug.emotion.set", "echo_id": str(parts[2]), "field": str(parts[3]), "value": int(str(parts[4])),
	})
	_render_snapshot(snap)
	_flush_logs_to_console()


# stopshort         — status: the override, balance.json, and the running encounter
# stopshort on|off  — override data.actor.stop_short.enabled from the NEXT encounter start
func _run_stop_short_command(parts: Array) -> void:
	if parts.size() == 1:
		_debug_print(runtime.stop_short_status_line())
		return
	var mode: String = str(parts[1]).to_lower()
	if parts.size() > 2 or not (mode == "on" or mode == "off"):
		_debug_print("Usage: stopshort [on|off]  (no argument = status; takes effect at the next encounter start)")
		return
	var snap := runtime.dispatch({ "type": "debug.stop_short.set", "mode": mode })
	_render_snapshot(snap)
	_debug_print("stopshort: %s from the next encounter start" % mode)
	_flush_logs_to_console()


# S14: forces the ally recruit-offer roll outcome via flow_ctx.dev_force_recruit
# (draw-then-override, honored in
# RecruitmentConsequenceService.compute_ally_recruit_offer_if_eligible).
# Usage: force_recruit <success|fail|clear>
func _run_force_recruit_command(parts: Array) -> void:
	if parts.size() < 2:
		_debug_print("Usage: force_recruit <success|fail|clear>")
		_flush_logs_to_console()
		return
	var op := str(parts[1]).to_lower()
	match op:
		"success":
			runtime.flow_ctx.dev_force_recruit = "success"
			_debug_print("force_recruit: override = success — next earned-return ally offer rolls a guaranteed success.")
		"fail":
			runtime.flow_ctx.dev_force_recruit = "fail"
			_debug_print("force_recruit: override = fail — next earned-return ally offer rolls a guaranteed failure (no offer).")
		"clear":
			runtime.flow_ctx.dev_force_recruit = ""
			_debug_print("force_recruit: override cleared — using seeded roll.")
		_:
			_debug_print("Unknown force_recruit op '%s'. Use: success|fail|clear" % op)
	_flush_logs_to_console()


# V2-COMBAT-003: sets the headless Keeper suggestion (flow_ctx.dev_guidance). The
# suggestion stays active until cleared, and each Echo answers it on her own turn with
# one of Align / Interpret / Hesitate / Object / Refuse — watch actor.guidance_response
# in the log. Every preset is a §9 movement purpose plus, where one exists, the plan
# that serves it; an optional subject id narrows it to one target.
# Usage: guide <hold|advance|protect|withdraw|engage|show|clear> [subject_id]
const _GUIDE_PRESETS: Dictionary = {
	"hold":     {"purpose": "hold",     "action_type": "actor.guard"},
	"advance":  {"purpose": "advance",  "action_type": "actor.move"},
	"protect":  {"purpose": "protect",  "action_type": "protect_ally"},
	"withdraw": {"purpose": "withdraw", "action_type": "actor.move"},
	"engage":   {"purpose": "engage",   "action_type": "melee_attack"},
}

func _run_guide_command(parts: Array) -> void:
	if parts.size() < 2:
		_debug_print("Usage: guide <%s|show|clear> [subject_id]" % "|".join(_GUIDE_PRESETS.keys()))
		_flush_logs_to_console()
		return
	var op := str(parts[1]).to_lower()
	if op == "clear":
		var snap := runtime.dispatch({ "type": "debug.guidance.set", "guidance": {} })
		_render_snapshot(snap)
		_debug_print("guide: cleared — no suggestion is active.")
	elif op == "show":
		var active: Dictionary = runtime.flow_ctx.dev_guidance
		_debug_print("guide: %s" % ("none" if active.is_empty() else str(active)))
	elif _GUIDE_PRESETS.has(op):
		var preset: Dictionary = (_GUIDE_PRESETS[op] as Dictionary).duplicate()
		preset["guidance_id"] = op
		preset["subject_id"] = str(parts[2]) if parts.size() > 2 else ""
		preset["recipient_ids"] = []
		var snap := runtime.dispatch({ "type": "debug.guidance.set", "guidance": preset })
		_render_snapshot(snap)
		_debug_print("guide: suggesting '%s' to every Echo until cleared." % op)
	else:
		_debug_print("Unknown guide op '%s'. Use: %s|show|clear" % [op, "|".join(_GUIDE_PRESETS.keys())])
	_flush_logs_to_console()


# Usage: rankup [echo_id]
# Dispatches debug.progression.force_rank_up. echo_id is optional (empty forces the
# core-side default target).
func _run_rankup_command(parts: Array) -> void:
	var echo_id := str(parts[1]) if parts.size() > 1 else ""
	var snap := runtime.dispatch({ "type": "debug.progression.force_rank_up", "echo_id": echo_id })
	_render_snapshot(snap)
	_debug_print("rankup: forced rank-up%s." % (" for '%s'" % echo_id if not echo_id.is_empty() else ""))
	_flush_logs_to_console()


func _run_currency_command(currency: String, parts: Array) -> void:
	# Usage:
	#   ase show
	#   ase add <amount> [reason...]
	#   ase spend <amount> [reason...]
	# Same for ekwan.
	if parts.size() < 2:
		_debug_print("Usage: %s show | %s add <amount> [reason] | %s spend <amount> [reason]" % [currency, currency, currency])
		return

	var op := str(parts[1]).to_lower()

	# We need the authoritative save dictionary to mutate.
	# Add this method in FlowRuntime if it doesn't exist yet: runtime.get_save_data()
	var save_ref: Dictionary = runtime.get_save_data()
	var econ := EconomyService.new(save_ref)

	# Use runtime tick if available; otherwise fall back to 0 (still deterministic but less informative).
	var t := 0
	if runtime.has_method("get_tick"):
		t = int(runtime.get_tick())

	if op == "show":
		if currency == "ase":
			_dispatch_settle_now("debug.before_show")
			_debug_print("Ase = %d" % econ.get_ase())
		else:
			_debug_print("Ekwan = %d" % econ.get_ekwan())
		return

	if op != "add" and op != "spend":
		_debug_print("Unknown %s op: %s (use show/add/spend)" % [currency, op])
		return

	if parts.size() < 3:
		_debug_print("Missing amount. Example: %s %s 10" % [currency, op])
		return

	var amount := int(parts[2])

	# Reason: everything after amount joined with spaces; optional.
	var reason := ""
	if parts.size() > 3:
		reason = " ".join(parts.slice(3))
	else:
		reason = "debug.%s.%s" % [currency, op]

	if currency == "ase":
		if op == "add":
			var snap := runtime.dispatch({
				"type": "economy.ase.add",
				"amount": amount,
				"reason": reason
			})
			_render_snapshot(snap)
			var econ_after := EconomyService.new(runtime.get_save_data())
			_debug_print("Ase now = %d" % econ_after.get_ase())
		else:
			var now_unix := int(Time.get_unix_time_from_system())
			var snap := runtime.dispatch({
				"type": "economy.ase.spend",
				"amount": amount,
				"reason": reason,
				"now_unix": now_unix
			})
			_render_snapshot(snap)
			
			var econ_after := EconomyService.new(runtime.get_save_data())
			_debug_print("Ase now = %d" % econ_after.get_ase())
			
	else:
		if op == "add":
			econ.add_ekwan(amount, reason, logger, t)
			_debug_print("Ekwan now = %d" % econ.get_ekwan())
		else:
			var ok2 := econ.spend_ekwan(amount, reason, logger, t)
			_debug_print("Spend ok = %s | Ekwan now = %d" % [str(ok2), econ.get_ekwan()])

	# Optional: if you have a safe “refresh snapshot without transition” method later, call it here.
	_flush_logs_to_console()

# INFRA-001: Two-branch router. Sanctum-family → SanctumShell, venture-family → RealmShell.
# All screen preloading and routing lives inside each shell.
const SANCTUM_FAMILY: Array = [
	"flow.sanctum",
	"flow.summon",
	"flow.echo_party",
	"flow.realm_select",   # REALM-001
	"flow.vow_manage",     # VOW-001
	"flow.weaving_rite",   # V2-WEAVE-002
]
const VENTURE_FAMILY: Array = [
	"flow.stage_map",
	"flow.stage",
	"flow.stage_explore",  # V2-STAGE-001
	"flow.encounter",
	"flow.keeper_trial",
	"flow.pickup",         # V2-ITEM-001b: a snapshot type only, hosted on the combat board
	"flow.resolve",
]
const ONBOARDING_FAMILY: Array = [
	"flow.onboarding_invocation",
	"flow.onboarding_anansi",
	"flow.onboarding_choose_name",
	"flow.onboarding_meeting",
	"flow.onboarding_empty_sanctum",
	"flow.onboarding_name_sanctum",
	"flow.keeper_call",
	"flow.keeper_rewind",
	"flow.keeper_thread_return",
	"flow.keeper_awakening",
	"flow.keeper_weaving",
	"flow.keeper_keeping",
]

func _render_snapshot(snap: Dictionary) -> void:
	_last_snapshot = snap
	_sync_econ_bank_timer()
	var snap_type := str(snap.get("type", ""))
	if snap_type == "flow.save_error":
		if _save_error_screen == null:
			_save_error_screen = _save_error_scene.instantiate() as Control
			screen_host.add_child(_save_error_screen)
			if _save_error_screen.has_method("set_layout"):
				_save_error_screen.call("set_layout", _current_layout)
		_show_screen(_save_error_screen)
		_save_error_screen.call("set_snapshot", snap)
		return

	if snap_type in ONBOARDING_FAMILY:
		var packed_v: Variant = _onboarding_scene_by_type.get(snap_type, null)
		var packed: PackedScene = packed_v if packed_v is PackedScene else null
		if packed == null:
			push_warning("AppRoot: no onboarding scene mapped for snapshot type: " + snap_type)
			return
		if _active_onboarding_screen == null or _active_onboarding_screen.scene_file_path != packed.resource_path:
			if _active_onboarding_screen != null:
				_active_onboarding_screen.queue_free()
				_active_onboarding_screen = null
			_active_onboarding_screen = packed.instantiate() as Control
			screen_host.add_child(_active_onboarding_screen)
			if _active_onboarding_screen.has_method("set_layout"):
				_active_onboarding_screen.call("set_layout", _current_layout)
			if _active_onboarding_screen.has_signal("action_requested"):
				_active_onboarding_screen.connect("action_requested", Callable(self, "_on_ui_action_selected"))
		_show_screen(_active_onboarding_screen)
		if _active_onboarding_screen.has_method("set_snapshot"):
			_active_onboarding_screen.call("set_snapshot", snap)
		return

	if snap_type in SANCTUM_FAMILY:
		if _sanctum_shell == null:
			_sanctum_shell = _sanctum_shell_scene.instantiate() as SanctumShell
			screen_host.add_child(_sanctum_shell)
			_sanctum_shell.set_blocking_modal_active_check(Callable(modal_host, "has_active_modal"))
			_sanctum_shell.action_requested.connect(_on_ui_action_selected)
			if _sanctum_shell.has_signal("modal_requested"):
				_sanctum_shell.connect("modal_requested", Callable(self, "_on_shell_modal_requested").bind(_sanctum_shell))
			_sanctum_shell.set_layout(_current_layout)
		_sanctum_shell.note_campaign(campaign_id_of(runtime.get_save_data()))
		_show_screen(_sanctum_shell)
		_sanctum_shell.set_snapshot(snap)
		return

	if snap_type in VENTURE_FAMILY:
		if _realm_shell == null:
			_realm_shell = _realm_shell_scene.instantiate() as RealmShell
			screen_host.add_child(_realm_shell)
			_realm_shell.action_requested.connect(_on_ui_action_selected)
			if _realm_shell.has_signal("modal_requested"):
				_realm_shell.connect("modal_requested", Callable(self, "_on_shell_modal_requested").bind(_realm_shell))
			_realm_shell.set_layout(_current_layout)
		_show_screen(_realm_shell)
		_realm_shell.set_snapshot(snap)
		return

	# No bespoke screen found for this snapshot type — fall back to UISnapshotRenderer.
	_hide_bespoke_screens()
	renderer.render(snap)

func _show_screen(screen: Control) -> void:
	screen_host.visible = true
	fallback_root.visible = false
	snapshot_view.visible = false
	actions_container.visible = false

	# Hide only the other screens. Hiding the shown one and showing it again would fire
	# visibility_changed on every snapshot, and screens reset state on that signal.
	for other in [_sanctum_shell, _realm_shell, _active_onboarding_screen, _save_error_screen]:
		if other != null and other != screen:
			(other as Control).visible = false

	screen.visible = true

func _on_shell_modal_requested(modal_id: StringName, payload: Dictionary, shell: Control) -> void:
	_present_shell_modal(modal_id, payload, shell)

func _present_shell_modal(modal_id: StringName, payload: Dictionary, shell: Control) -> bool:
	if shell == null or not is_instance_valid(shell) or not shell.has_method("modal_scene_for"):
		return false
	var scene_v: Variant = shell.call("modal_scene_for", modal_id)
	var scene: PackedScene = scene_v if scene_v is PackedScene else null
	if scene == null:
		return false
	if not modal_host.has_method("present_modal_for_id"):
		return false
	var previous_id := &""
	if modal_host.has_method("active_modal_id"):
		previous_id = modal_host.call("active_modal_id")
	if previous_id != &"" and (_modal_owner == null or not is_instance_valid(_modal_owner) or _modal_owner != shell):
		return false
	var accepted := bool(modal_host.call("present_modal_for_id", modal_id, scene, payload))
	if accepted and previous_id == &"":
		_modal_owner = shell
	if accepted and shell.has_method("on_modal_accepted"):
		shell.call("on_modal_accepted", modal_id, payload)
	return accepted

func _on_modal_dismissed(modal_id: StringName) -> void:
	if _modal_owner != null and is_instance_valid(_modal_owner) and _modal_owner.has_method("on_modal_dismissed"):
		_modal_owner.call("on_modal_dismissed", modal_id)
	_modal_owner = null

func _run_vow_command(parts: Array) -> void:
	# Usage (VOW-001 debug only):
	#   vow unlock <vow_id>      — unlock a vow at tier 1
	#   vow pledge <vow_id>      — force-pledge a vow at tier 1 (bypasses realm check)
	#   vow break                — force-break the active vow
	#   vow status               — show active vow, unlocked list, realm block state
	if parts.size() < 2:
		_debug_print("Usage: vow unlock <vow_id> | vow pledge <vow_id> | vow break | vow status")
		_flush_logs_to_console()
		return

	var op := str(parts[1]).to_lower()
	var save_ref: Dictionary = runtime.get_save_data()
	var t := 0
	if runtime.has_method("get_tick"):
		t = int(runtime.get_tick())

	if op == "unlock":
		if parts.size() < 3:
			_debug_print("Usage: vow unlock <vow_id>  |  known: tikoro_nko_agyina")
			_flush_logs_to_console()
			return
		var vow_id := str(parts[2])
		var snap := runtime.dispatch({ "type": "debug.vow.unlock", "vow_id": vow_id })
		_render_snapshot(snap)
		_debug_print("Vow unlocked (tier 1): %s" % vow_id)
		_debug_print("  Use 'vow pledge %s' to pledge it." % vow_id)

	elif op == "pledge":
		# Force-pledge: bypasses realm_in_progress check for testing.
		if parts.size() < 3:
			_debug_print("Usage: vow pledge <vow_id>  |  known: tikoro_nko_agyina")
			_flush_logs_to_console()
			return
		var vow_id := str(parts[2])
		var cfg: Dictionary = runtime.flow_ctx.config_service.get_balance()
		var ok := VowService.pledge_vow(vow_id, 1, cfg, save_ref, runtime.flow_ctx, logger, t)
		if ok:
			var snap := runtime.dispatch({ "type": "debug.vow.unlock", "vow_id": vow_id })  # refresh snapshot
			_render_snapshot(snap)
			_debug_print("Vow pledged (tier 1): %s" % vow_id)
		else:
			_debug_print("Pledge failed — vow may not be unlocked yet or one is already active. Try 'vow unlock %s' first." % vow_id)

	elif op == "break":
		var cfg: Dictionary = runtime.flow_ctx.config_service.get_balance()
		var summary := VowService.break_vow(cfg, save_ref, runtime.flow_ctx, runtime.econ, logger, t)
		if summary.is_empty():
			_debug_print("No active vow to break.")
		else:
			var snap := runtime.dispatch({ "type": "debug.vow.unlock", "vow_id": "" })  # refresh snapshot
			_render_snapshot(snap)
			_debug_print("Vow broken: %s (tier %d)" % [str(summary.get("vow_id", "?")), int(summary.get("tier", 1))])
			_debug_print("  Ase lost: %d | Morale delta: %d | Fear delta: %d" % [
				int(summary.get("ase_spent", 0)),
				int(summary.get("morale_delta", 0)),
				int(summary.get("fear_delta", 0))
			])

	elif op == "status":
		var active := VowService.get_active_vow(save_ref)
		var unlocked := VowService.get_unlocked_vows(save_ref)
		if active.is_empty():
			_debug_print("Active vow: none")
		else:
			_debug_print("Active vow: %s (tier %d, pledged at realm '%s')" % [
				str(active.get("vow_id", "?")),
				int(active.get("tier", 1)),
				str(active.get("pledged_at_realm", "?"))
			])
		if unlocked.is_empty():
			_debug_print("Unlocked vows: none")
		else:
			for entry_v in unlocked:
				if not (entry_v is Dictionary):
					continue
				var entry: Dictionary = entry_v
				_debug_print("  - %s (max tier %d, found at '%s')" % [
					str(entry.get("vow_id", "?")),
					int(entry.get("max_tier_unlocked", 1)),
					str(entry.get("discovered_realm", "?"))
				])
		# Show whether pledging is currently blocked
		var realm_blocked := false
		var realms_v: Variant = save_ref.get("realms", {})
		if realms_v is Dictionary:
			var realms: Dictionary = realms_v
			for rid in realms:
				var rm_v: Variant = realms[rid]
				if rm_v is Dictionary and str((rm_v as Dictionary).get("status", "")) == "active":
					_debug_print("  ⚠ Realm '%s' is active — pledging blocked (use 'vow pledge <id>' to bypass)" % rid)
					realm_blocked = true
					break
		if not realm_blocked and active.is_empty():
			_debug_print("  Pledging is open.")
	else:
		_debug_print("Unknown vow op: %s" % op)
		_debug_print("Usage: vow unlock <vow_id> | vow pledge <vow_id> | vow break | vow status")

	_flush_logs_to_console()


func _run_institution_command(parts: Array) -> void:
	# Usage (V2-SANCTUM-002 debug only):
	#   institution unlock <hearth|training_grounds|all>
	#   institution lock   <hearth|training_grounds|all>
	#   institution status
	const KNOWN_IDS := ["hearth", "training_grounds"]
	if parts.size() < 2:
		_debug_print("Usage: institution unlock <hearth|training_grounds|all> | institution lock <id|all> | institution status")
		_flush_logs_to_console()
		return

	var op := str(parts[1]).to_lower()
	var save_ref: Dictionary = runtime.get_save_data()
	var sanctum_v: Variant = save_ref.get("sanctum", {})
	var sanctum: Dictionary = sanctum_v if sanctum_v is Dictionary else {}
	var institutions_v: Variant = sanctum.get("institutions", {})
	var institutions: Dictionary = institutions_v if institutions_v is Dictionary else {}

	var target := str(parts[2]).to_lower() if parts.size() >= 3 else ""
	var targets: Array = KNOWN_IDS if target == "all" or target.is_empty() else [target]

	if op == "unlock":
		# "unlock" means make it a candidate — Continuity threshold met, not yet placed.
		# The player still goes through the full Establish → placement flow.
		if target.is_empty():
			_debug_print("Usage: institution unlock <hearth|training_grounds|all>")
			_flush_logs_to_console()
			return
		# Set Continuity high enough for all requested institutions.
		# training_grounds needs 2; hearth needs 1.
		var needed_continuity := 1
		for iid in targets:
			if iid == "training_grounds":
				needed_continuity = 2
		var current_continuity := int(sanctum.get("continuity", 0))
		if current_continuity < needed_continuity:
			sanctum["continuity"] = needed_continuity
			_debug_print("Continuity set to %d (was %d)" % [needed_continuity, current_continuity])
		for iid in targets:
			if not institutions.has(iid):
				_debug_print("Unknown institution: %s  (known: %s)" % [iid, ", ".join(KNOWN_IDS)])
				continue
			_debug_print("Institution now a candidate: %s — tap Establish in the panel to place it." % iid)
		var snap := runtime.dispatch({ "type": "flow.go_state", "to": "flow.sanctum" })
		_render_snapshot(snap)

	elif op == "lock":
		if target.is_empty():
			_debug_print("Usage: institution lock <hearth|training_grounds|all>")
			_flush_logs_to_console()
			return
		for iid in targets:
			if not institutions.has(iid):
				_debug_print("Unknown institution: %s" % iid)
				continue
			institutions[iid]["unlocked"] = false
			_debug_print("Institution locked: %s" % iid)
		var snap := runtime.dispatch({ "type": "flow.go_state", "to": "flow.sanctum" })
		_render_snapshot(snap)

	elif op == "status":
		for iid in KNOWN_IDS:
			if institutions.has(iid):
				var inst: Dictionary = institutions[iid]
				var pos_v: Variant = inst.get("position", {})
				var pos: Dictionary = pos_v if pos_v is Dictionary else {}
				_debug_print("  %s — unlocked=%s condition=%s pos=(%d,%d)" % [
					iid,
					str(inst.get("unlocked", false)),
					str(inst.get("condition", "neglected")),
					int(pos.get("x", 0)),
					int(pos.get("y", 0))
				])
			else:
				_debug_print("  %s — not in save_data" % iid)
	else:
		_debug_print("Unknown institution op: %s" % op)
		_debug_print("Usage: institution unlock <hearth|training_grounds|all> | institution lock <id|all> | institution status")

	_flush_logs_to_console()


# realm dev command (debug only) — dispatches the real "flow.select_realm" action, the same
# action Realm Select sends. No new field: it reads/writes flow_ctx.realm_id and
# save_data["realms"], both already used by RealmService.
#   realm select <realm.01|realm.02>
#   realm show
func _run_realm_command(parts: Array) -> void:
	const KNOWN_IDS := ["realm.01", "realm.02"]
	if parts.size() < 2:
		_debug_print("Usage: realm select <realm.01|realm.02> | realm show")
		_flush_logs_to_console()
		return

	var op := str(parts[1]).to_lower()

	if op == "show":
		var realm_id := str(runtime.flow_ctx.realm_id)
		if realm_id.is_empty():
			_debug_print("realm: no active realm.")
		else:
			var model: Dictionary = RealmService.get_active(runtime.flow_ctx)
			_debug_print("realm: %s (virtue=%s, stages=%d)" % [
				realm_id,
				str(model.get("virtue", "")),
				(model.get("stages", []) as Array).size(),
			])

	elif op == "select":
		if parts.size() < 3:
			_debug_print("Usage: realm select <realm.01|realm.02>")
			_flush_logs_to_console()
			return
		var target := str(parts[2]).to_lower()
		if not KNOWN_IDS.has(target):
			_debug_print("Unknown realm id: %s  (known: %s)" % [target, ", ".join(KNOWN_IDS)])
			_flush_logs_to_console()
			return
		var snap := runtime.dispatch({ "type": "flow.select_realm", "realm_id": target })
		_render_snapshot(snap)
		# handle_select_realm denies the switch (opening Realm not finished yet) without
		# touching flow_ctx.realm_id — compare before/after instead of re-checking the gate.
		if str(runtime.flow_ctx.realm_id) != target:
			_debug_print("realm select: denied for '%s' — Realms are locked until the opening Realm is complete. Check the log for realm.select.denied." % target)
		else:
			var model: Dictionary = RealmService.get_active(runtime.flow_ctx)
			_debug_print("realm select: now on %s (virtue=%s, stages=%d)" % [
				target,
				str(model.get("virtue", "")),
				(model.get("stages", []) as Array).size(),
			])

	else:
		_debug_print("Unknown realm op: %s" % op)
		_debug_print("Usage: realm select <realm.01|realm.02> | realm show")

	_flush_logs_to_console()


## Names one campaign for the Thread moments. A New Game makes a new seed and a new creation time; the menu and Continue keep both.
static func campaign_id_of(save: Dictionary) -> String:
	var camp_v: Variant = save.get("campaign", {})
	var meta_v: Variant = save.get("meta", {})
	var camp: Dictionary = camp_v if camp_v is Dictionary else {}
	var meta: Dictionary = meta_v if meta_v is Dictionary else {}
	return "%s|%d" % [str(camp.get("seed_root", "")), int(meta.get("created_at_unix", 0))]


func _hide_bespoke_screens() -> void:
	screen_host.visible = false
	fallback_root.visible = true
	snapshot_view.visible = true
	actions_container.visible = true
	if _sanctum_shell != null:
		_sanctum_shell.visible = false
	if _realm_shell != null:
		_realm_shell.visible = false
	if _active_onboarding_screen != null:
		_active_onboarding_screen.visible = false
	if _save_error_screen != null:
		_save_error_screen.visible = false
