class_name DebugSceneMenu
extends PanelContainer

## The F1 debug menu (V2-ITEM-001b U11a, D-100). Presentation only: it draws the records of `DebugScenarios`,
## holds the choices, a `DebugSceneState` and the block it was given, and it emits signals. AppRoot answers
## `scene_*` signals and calls `show_check_block` or `show_apply_block` in the same frame. The apply signal comes only
## from the Yes press. The slot counts below are the rows that exist in the .tscn: a record needs no layout code,
## but it must fit them (extra scenarios, options or commands are not drawn).

signal scene_check_requested(scene: String, options: Dictionary)
signal scene_apply_requested(scene: String, options: Dictionary)
signal command_run_requested(command: String)

const SCENARIO_SLOTS := 4
const OPTION_SLOTS := 4
const COMMAND_SLOTS := 6

const VARIATION_ON := &"DebugButtonOn"
const VARIATION_OFF := &"DebugButtonOff"

# PROPOSAL (Jeff): debug-only texts.
const TEXT_SANCTUM := "Sanctum"
const TEXT_PATH := "Path"
const TEXT_COMBAT := "Combat"
const TEXT_ON := "%s: on"
const TEXT_OFF := "%s: off"
const TEXT_MINUS := "-"
const TEXT_PLUS := "+"
const TEXT_CHECK := "Check"
const TEXT_APPLY := "Apply"
const TEXT_YES := "Yes, apply"
const TEXT_CANCEL := "Cancel"
const TEXT_RUN := "Run"
const TEXT_SETUP_PREFIX := "- "

var _machine := DebugSceneState.new()
var _block: Dictionary = DebugSceneReport.idle_block()
var _place: String = DebugScenarios.PLACE_PATH
var _records: Array = []
var _scene_index := 0
var _values: Dictionary = {}
var _commands: Array[String] = []
var _tab_buttons: Array[Button] = []

@onready var _tab_sanctum: Button = %TabSanctum
@onready var _tab_path: Button = %TabPath
@onready var _tab_combat: Button = %TabCombat
@onready var _scenario_rows: Control = $Body/ScenarioRows
@onready var _option_grid: Control = $Body/OptionGrid
@onready var _check_button: Button = %SceneCheckButton
@onready var _apply_button: Button = %ApplyButton
@onready var _yes_button: Button = %YesButton
@onready var _cancel_button: Button = %CancelButton
@onready var _action_row: Control = %ActionRow
@onready var _status_label: Label = %StatusLabel
@onready var _errors_label: Label = %ErrorsLabel
@onready var _freeze_label: Label = %FreezeLabel
@onready var _setup_label: Label = %SetupLabel
@onready var _command_rows: Control = %CommandRows


func _ready() -> void:
	_tab_sanctum.text = TEXT_SANCTUM
	_tab_path.text = TEXT_PATH
	_tab_combat.text = TEXT_COMBAT
	_tab_buttons = [_tab_sanctum, _tab_path, _tab_combat]  # same order as DebugScenarios.PLACES
	for i in DebugScenarios.PLACES.size():
		_tab_buttons[i].pressed.connect(_on_tab_pressed.bind(str(DebugScenarios.PLACES[i])))
	for i in SCENARIO_SLOTS:
		(_scenario_rows.get_child(i) as Button).pressed.connect(_on_scenario_pressed.bind(i))
	for i in OPTION_SLOTS:
		var cell := _option_grid.get_child(i)
		(cell.get_node("Toggle") as Button).pressed.connect(_on_toggle_pressed.bind(i))
		(cell.get_node("Minus") as Button).pressed.connect(_on_step_pressed.bind(i, -1))
		(cell.get_node("Plus") as Button).pressed.connect(_on_step_pressed.bind(i, 1))
		(cell.get_node("Minus") as Button).text = TEXT_MINUS
		(cell.get_node("Plus") as Button).text = TEXT_PLUS
	_check_button.text = TEXT_CHECK
	_apply_button.text = TEXT_APPLY
	_yes_button.text = TEXT_YES
	_cancel_button.text = TEXT_CANCEL
	_check_button.pressed.connect(_on_check_pressed)
	_apply_button.pressed.connect(_on_apply_pressed)
	_yes_button.pressed.connect(_on_yes_pressed)
	_cancel_button.pressed.connect(_on_cancel_pressed)
	for i in COMMAND_SLOTS:
		var run := _command_rows.get_child(i).get_node("Run") as Button
		run.text = TEXT_RUN
		run.pressed.connect(_on_run_pressed.bind(i))
	apply_build(OS.is_debug_build())
	show_place(DebugScenarios.PLACE_PATH)


## The menu exists for debug builds only (D-100 a). The dispatch gate stays in AppRoot.
static func visible_for_build(is_debug_build: bool) -> bool:
	return is_debug_build


func apply_build(is_debug_build: bool) -> void:
	visible = visible_for_build(is_debug_build)


## Opens a place on its first scenario, with no block and no confirm. `records` is for tests: empty means the
## shipped records of the place.
func show_place(place: String, records: Array = []) -> void:
	_place = place
	_records = records if not records.is_empty() else DebugScenarios.for_place(place)
	_scene_index = 0
	reset()


## Back to the first state: no block, no confirm. The place, the scenario and the choices stay. AppRoot calls it on every
## open and close.
func reset() -> void:
	_machine.reset()
	_block = DebugSceneReport.idle_block()
	_render()


## The options of the current scenario, as sent to core. A toggle is present only when on, a stepper always, and an
## option whose `requires` toggle is off is absent.
func options() -> Dictionary:
	var out: Dictionary = {}
	for opt_v in _record().get("options", []):
		var opt: Dictionary = opt_v
		if not _shown(opt):
			continue
		var value: Variant = _value_of(opt)
		if str(opt["type"]) == DebugScenarios.TYPE_STEPPER or bool(value):
			out[str(opt["key"])] = true if str(opt["type"]) == DebugScenarios.TYPE_TOGGLE else value
	return out


## The answer to `scene_check_requested`.
func show_check_block(block: Dictionary) -> void:
	_machine.check_result(str(block.get("state", "")) == DebugSceneReport.STATE_OK)
	_block = block
	_render()


## The answer to `scene_apply_requested`: a block with state applied, refused or denied.
func show_apply_block(block: Dictionary) -> void:
	_block = block
	_render()


func _record() -> Dictionary:
	var rec: Dictionary = {}
	if _scene_index < _records.size():
		rec = _records[_scene_index]
	return rec


func _is_scene() -> bool:
	return str(_record().get("kind", "")) == DebugScenarios.KIND_SCENE


func _value_of(opt: Dictionary) -> Variant:
	return _values.get(str(opt["key"]), opt["default"])


func _shown(opt: Dictionary) -> bool:
	var requires := str(opt.get("requires", ""))
	return requires == "" or bool(_values.get(requires, false))


func _choice_changed() -> void:
	_machine.option_toggled()
	_block = DebugSceneReport.idle_block()
	_render()


func _on_tab_pressed(place: String) -> void:
	show_place(place)


func _on_scenario_pressed(index: int) -> void:
	if index >= _records.size():
		return
	_scene_index = index
	_choice_changed()


func _option(index: int) -> Dictionary:
	var opts: Array = _record().get("options", [])
	var opt: Dictionary = {}
	if index < opts.size():
		opt = opts[index]
	return opt


func _on_toggle_pressed(index: int) -> void:
	var opt := _option(index)
	if opt.is_empty() or str(opt["type"]) != DebugScenarios.TYPE_TOGGLE:
		return
	_values[str(opt["key"])] = not bool(_value_of(opt))
	_choice_changed()


func _on_step_pressed(index: int, step: int) -> void:
	var opt := _option(index)
	if opt.is_empty() or str(opt["type"]) != DebugScenarios.TYPE_STEPPER:
		return
	var current := int(_value_of(opt))
	var next := clampi(current + step, int(opt["min"]), int(opt["max"]))
	if next == current:
		return
	_values[str(opt["key"])] = next
	_choice_changed()


func _on_check_pressed() -> void:
	if not _is_scene():
		return
	_machine.check_pressed()
	_block = DebugSceneReport.idle_block()
	_render()
	scene_check_requested.emit(str(_record()["id"]), options())


func _on_apply_pressed() -> void:
	_machine.press_apply()
	_render()


func _on_cancel_pressed() -> void:
	_machine.cancel()
	_render()


func _on_yes_pressed() -> void:
	if not _is_scene() or _machine.press_yes() != DebugSceneState.EMIT_APPLY_CONFIRMED:
		return
	scene_apply_requested.emit(str(_record()["id"]), options())


func _on_run_pressed(slot: int) -> void:
	if slot < _commands.size():
		command_run_requested.emit(_commands[slot])


## The shown block: a denied, refused or applied block as given, any other block in the machine's state.
func _render() -> void:
	var shown := _block
	if not (str(_block["state"]) in [DebugSceneReport.STATE_DENIED, DebugSceneReport.STATE_REFUSED, DebugSceneReport.STATE_APPLIED]):
		shown = DebugSceneReport.with_state(_block, _machine.state)
	for i in _tab_buttons.size():
		_look(_tab_buttons[i], str(DebugScenarios.PLACES[i]) == _place)
	for i in SCENARIO_SLOTS:
		var row := _scenario_rows.get_child(i) as Button
		row.visible = i < _records.size()
		if row.visible:
			row.text = str((_records[i] as Dictionary)["label"])
			row.set_pressed_no_signal(i == _scene_index)
			_look(row, i == _scene_index)
	_render_options()
	var scene := _is_scene()
	var state := _machine.state
	_action_row.visible = scene
	_check_button.visible = scene
	_apply_button.visible = scene and state != DebugSceneReport.STATE_CONFIRM
	_apply_button.disabled = state != DebugSceneReport.STATE_OK
	_yes_button.visible = scene and state == DebugSceneReport.STATE_CONFIRM
	_cancel_button.visible = _yes_button.visible
	_status_label.visible = scene
	_status_label.text = str(shown["status"])
	var errors: Array = shown["errors"] if scene else []
	var setup: Array = shown["setup"] if scene else []
	var warning: Array = [shown["freeze_warning"]] if scene and str(shown["freeze_warning"]) != "" else []
	_set_lines(_errors_label, errors, "")
	_set_lines(_freeze_label, warning, "")
	_set_lines(_setup_label, setup, TEXT_SETUP_PREFIX)
	_commands.clear()
	if scene:
		for entry_v in shown["commands"]:
			_commands.append(str((entry_v as Dictionary)["command"]))
	else:
		for command_v in _record().get("commands", []):
			_commands.append(str(command_v))
	for i in COMMAND_SLOTS:
		var cmd_row := _command_rows.get_child(i) as Control
		cmd_row.visible = i < _commands.size()
		if cmd_row.visible:
			(cmd_row.get_node("Text") as Label).text = _commands[i]


func _render_options() -> void:
	for i in OPTION_SLOTS:
		var cell := _option_grid.get_child(i) as Control
		var opt := _option(i)
		cell.visible = not opt.is_empty() and _shown(opt)
		if not cell.visible:
			continue
		var is_toggle := str(opt["type"]) == DebugScenarios.TYPE_TOGGLE
		var value: Variant = _value_of(opt)
		var toggle := cell.get_node("Toggle") as Button
		toggle.visible = is_toggle
		if is_toggle:
			toggle.set_pressed_no_signal(bool(value))
			toggle.text = (TEXT_ON if bool(value) else TEXT_OFF) % str(opt["label"])
			_look(toggle, bool(value))
		for stepper_name in ["StepLabel", "Minus", "Value", "Plus"]:
			(cell.get_node(stepper_name) as Control).visible = not is_toggle
		if not is_toggle:
			(cell.get_node("StepLabel") as Label).text = str(opt["label"])
			(cell.get_node("Value") as Label).text = str(value)
			(cell.get_node("Minus") as Button).disabled = int(value) <= int(opt["min"])
			(cell.get_node("Plus") as Button).disabled = int(value) >= int(opt["max"])


func _look(button: Button, on: bool) -> void:
	button.set_pressed_no_signal(on)
	button.theme_type_variation = VARIATION_ON if on else VARIATION_OFF


func _set_lines(label: Label, lines: Array, prefix: String) -> void:
	label.visible = not lines.is_empty()
	label.text = "\n".join(lines.map(func(l: Variant) -> String: return prefix + str(l)))
