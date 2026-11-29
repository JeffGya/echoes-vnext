class_name ItemActionButton
extends Button

## One action button with an optional blocked reason. The 001a panels show the reason as text under the button
## ("inline"); the pickup card shows it in the CauseTooltip ("tooltip"). A blocked button is never `disabled`: it
## keeps focus and hover, so the tooltip can show on keyboard focus. `pressed` still fires; the host checks `is_blocked()`.

const MODE_INLINE := "inline"
const MODE_TOOLTIP := "tooltip"

## Same shape as `PickupPackStrip.token_shown` and `token_hidden`: connect them to `CauseTooltip.show_for` and `release`.
signal reason_shown(anchor: Control, title: String, text: String, pinned: bool)
signal reason_hidden(anchor: Control, force: bool)

## Inline mode writes the reason here. The host assigns it in code. Inline mode only.
var reason_label: Label

var _blocked := false
var _mode := MODE_INLINE
var _title := ""
var _reason := ""
var _open_variation: StringName = &"ItemButtonGold"


func _ready() -> void:
	mouse_entered.connect(_ask.bind(false))
	focus_entered.connect(_ask.bind(false))
	mouse_exited.connect(_let_go.bind(false))
	focus_exited.connect(_let_go.bind(true))
	pressed.connect(_on_pressed)


func is_blocked() -> bool:
	return _blocked


## Keys, all optional: `label`, `variation` (the look when not blocked), `blocked`, `reason_text`, `reason_mode`.
func setup(cfg: Dictionary) -> void:
	if cfg.has("label"):
		text = str(cfg["label"])
	_open_variation = StringName(cfg.get("variation", _open_variation))
	_blocked = bool(cfg.get("blocked", false))
	_mode = str(cfg.get("reason_mode", MODE_INLINE))
	_reason = str(cfg.get("reason_text", "")) if _blocked else ""
	_title = text
	theme_type_variation = &"ItemButtonBlocked" if _blocked else _open_variation
	if reason_label != null:
		reason_label.visible = _blocked and _mode == MODE_INLINE
		reason_label.text = _reason
	if not (_blocked and _mode == MODE_TOOLTIP):
		reason_hidden.emit(self, true)


func _tip_on() -> bool:
	return _blocked and _mode == MODE_TOOLTIP


func _ask(pinned: bool) -> void:
	if _tip_on():
		reason_shown.emit(self, _title, _reason, pinned)


func _let_go(force: bool) -> void:
	if _tip_on():
		reason_hidden.emit(self, force)


func _on_pressed() -> void:
	_ask(true)
