class_name PickupEventStage
extends Control

## The pickup event, drawn over the combat board (V2-ITEM-001b). The stage owns no input and
## never builds an action: it relays the one the strip, the card or a swap pick asks for (U7, U8), and the board forwards it to the shell.
## After a confirmed swap (U8 step 7) it plays the trade: two tiles cross between the ground and the pack slots on a clock of its own, like the intro clock, from the
## pure `PickupSwapPlan.trade`; it also pulses the swap token and shows the done line. An event is named by situation_id + run_count. A repeat snapshot of the same event must not
## restart anything, so state is rebuilt only when the identity changes.

## One tick of the intro clock, with the time in seconds. The host places the pointer mote from it.
signal clock_ticked(t: float)
## `pickup.select` for a chosen pack tile or a closed card, the snapshot's `cta.swap` for an enabled Swap, `pickup.swap.pick` for a tap in the swap pick (`tap_swap`),
## the snapshot's `cta.confirm` or `back` from the two buttons of the swap preview, and its `overlay.skip` or `cta.continue` from the Skip and Continue controls.
## A Continue press that needs the leave prompt (`PickupLeaveRules`) sends nothing: the prompt shows, and only Leave goes on. Continue and Leave do not send at once: the event
## closes first (U9 step 5, `close_ticked`), then the snapshot's own `cta.continue` goes out, once. A reduced-motion close, or one with no plan, is a cut: it goes out at once.
## The intro clock sends the snapshot's `overlay.skip` once when it ends: core leaves `intro` only on `pickup.skip`.
## Finds are chosen by the board (`PickupHitRules`).
signal action_requested(action: Dictionary)
## One tick of the trade: `PickupSwapPlan.trade_frame` at the clock time, and the plan. The board fills the ground mark of the dropped item from it.
signal trade_ticked(frame: Dictionary, plan: Dictionary)
## The trade is over (landed, or cut short): every motion is at its end state.
signal trade_ended()
## One tick of the close: `PickupEventPlan.close_frame` at the close clock, and the close plan. The board draws the chooser's walk back, the fade of the finds and of the bark from it.
signal close_ticked(frame: Dictionary, plan: Dictionary)
## The close is over. `completed` true: it ran to its end (or was a cut), the stage content is hidden and the board shows its plain look; the `cta.continue` follows this signal.
## `completed` false: a snapshot or `clear` cancelled it; nothing was sent.
signal close_ended(completed: bool)

const ItemUiText := preload("res://ui/components/ItemUiText.gd")

@onready var _pack_strip: PickupPackStrip = %PickupPackStrip
@onready var _tooltip: CauseTooltip = %CauseTooltip
@onready var _card_layer: CanvasLayer = %CardLayer
@onready var _card: PickupDetailsCard = %PickupDetailsCard
@onready var _swap_bar: PickupSwapBar = %PickupSwapBar
@onready var _controls: PickupControls = %PickupControls
@onready var _trade_in: Button = %TradeIn
@onready var _trade_out: Button = %TradeOut

var _identity: String = ""
var _starts: int = 0
var _plan: Dictionary = {}
## The plan built at the new identity in any phase, the source of the close: `_plan` is only set by a timed intro and can be left over from an earlier event.
var _event_plan: Dictionary = {}
## `buttons_look` of the plan of this event, or {} when no intro can be drawn. Built at the new identity in every phase: a reload that starts in idle has no `_plan`.
var _buttons_look: Dictionary = {}
var _snapshot: Dictionary = {}
var _t: float = 0.0
var _running: bool = false
## True once `overlay.skip` went out for this event (the clock end or a Skip press); a new identity clears it.
var _skip_sent: bool = false
## The leave prompt shows now, and whether it showed in this event (UI only: core has no leave phase). A new identity and `clear` reset both.
var _leave_open: bool = false
var _leave_asked: bool = false
var _trade: Dictionary = {}
var _trade_t: float = 0.0
var _trade_on: bool = false
var _trade_landed: bool = false
## The close: its plan, its clock, and the snapshot's own `cta.continue` taken at the press. `_closed` stays true after it ended, until a new event or `clear`.
var _close: Dictionary = {}
var _close_t: float = 0.0
var _close_action: Dictionary = {}
var _closing: bool = false
var _closed: bool = false
## Callable(tile: Dictionary) -> { center: Vector2 (screen), edge: float (screen px) }, set by the board; read on every tick, so a camera move shows.
var _locate: Callable = Callable()


func _ready() -> void:
	set_process(false)
	# A CanvasLayer does not follow the visibility of this Control or of its ancestors (a hidden board hides the card layer too).
	visibility_changed.connect(func() -> void: _card_layer.visible = is_visible_in_tree())
	_pack_strip.pack_chosen.connect(func(id: String) -> void:
		if absorb_tap():
			return
		action_requested.emit(PickupHitRules.select_action("pack", id) if not id.is_empty() else PickupHitRules.close_action()))
	_pack_strip.pack_tapped.connect(tap_swap)
	_pack_strip.token_shown.connect(_tooltip.show_for)
	_pack_strip.token_hidden.connect(_tooltip.release)
	_card.close_requested.connect(func() -> void: action_requested.emit(PickupHitRules.close_action()))
	_card.swap_requested.connect(func(action: Dictionary) -> void: action_requested.emit(action))
	_card.swap_button().reason_shown.connect(_tooltip.show_for)
	_card.swap_button().reason_hidden.connect(_tooltip.release)
	_swap_bar.choice_requested.connect(func(action: Dictionary) -> void: action_requested.emit(action))
	_swap_bar.leave_answered.connect(_on_leave_answered)
	_controls.control_requested.connect(_on_control)


func _process(delta: float) -> void:
	advance(delta)
	advance_trade(delta)
	advance_close(delta)


## The strip gets every snapshot: it is idempotent and must follow a swap inside the same event.
func apply_snapshot(snapshot: Dictionary) -> void:
	finish_trade()
	var prev := _snapshot
	var arriving: Dictionary = (snapshot.get("data", {}) as Dictionary) if snapshot.get("data", {}) is Dictionary else {}
	if _closing and (str(arriving.get("phase", "")) != "idle" or PickupSwapPlan.identity_of(arriving) != _identity):
		_cancel_close()
	if _closed and (str(arriving.get("phase", "")) != "idle" or PickupSwapPlan.identity_of(arriving) != _identity):
		_closed = false
		_set_content_hidden(false)
		_controls.hold_continue(_leave_open)
	_pack_strip.apply_snapshot(snapshot)
	_snapshot = snapshot
	var data_v: Variant = snapshot.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	if _leave_open and str(data.get("phase", "")) != "idle":
		_set_leave(false)
	_swap_bar.set_prompt(PickupUiText.line("line.pick") if str(data.get("phase", "")) == PickupSwapPlan.PHASE_PICK else "")
	_show_confirm(snapshot, str(data.get("phase", "")) == PickupSwapPlan.PHASE_PREVIEW)
	_start_trade(prev, snapshot)
	if not bool(PickupEventPlan.board_opts()["reduced"]) and PickupSwapPlan.pulse_due(prev, snapshot):
		_pack_strip.play_token_pulse(PickupEventPlan.swap_look(snapshot))
	var next := PickupSwapPlan.identity_of(data)
	if next == _identity:
		if str(data.get("phase", "")) != "intro":
			_stop()
		_sync_controls()
		return
	_identity = next
	_starts += 1
	_skip_sent = false
	_leave_asked = false
	_set_leave(false)
	_stop()
	var built := PickupEventPlan.build(snapshot, PickupEventPlan.board_opts())
	_event_plan = built
	_buttons_look = (built["buttons_look"] as Dictionary) if bool(built.get("valid", false)) else {}
	if str(data.get("phase", "")) == "intro":
		_start(built)
	_sync_controls()


## Called when the board leaves the event. The next event starts fresh even with the same identity.
func clear() -> void:
	_cancel_close()
	_closed = false
	_set_content_hidden(false)
	_event_plan = {}
	_identity = ""
	_skip_sent = false
	_leave_asked = false
	_set_leave(false)
	_snapshot = {}
	_swap_bar.set_prompt("")
	_swap_bar.set_confirm(false, {}, "", "")
	_swap_bar.hide_line()
	finish_trade(false)
	_pack_strip.stop_pulse()
	_stop()
	_buttons_look = {}
	_controls.clear()
	_card.hide_card()
	_tooltip.hide_tooltip()


## True while the leave prompt shows: the board and the strip take no input meanwhile.
func is_leave_open() -> bool:
	return _leave_open


## True from the press of Continue (or Leave) until the close ends: the board and the strip take no input meanwhile, and a second press does nothing.
func is_closing() -> bool:
	return _closing


## True from the end of the close until a new event or `clear`: the stage content is hidden and the board keeps its plain look.
func is_closed() -> bool:
	return _closed


## A tap that reaches the board or the strip while the leave prompt shows counts as Stay (the played mockup's `outsideClick`). True when it did, so the caller drops the tap.
## While the event closes every tap is taken and dropped, the one rule for both.
func absorb_tap() -> bool:
	if _closing:
		return true
	if not _leave_open:
		return false
	_on_leave_answered(true)
	return true


## A tap or key on an item while a swap is picked (`PickupSwapPlan.tap`): a legal partner sends `pickup.swap.pick`; a twin shows the twin line and
## sends nothing; anything else does nothing. The line stays `swap.line_hold` seconds (0 without the look values: until the pick ends).
func tap_swap(id: String) -> void:
	var tapped := PickupSwapPlan.tap(_snapshot, "", id)
	if tapped["kind"] == PickupSwapPlan.TAP_PICK:
		action_requested.emit(tapped["action"])
	elif tapped["kind"] == PickupSwapPlan.TAP_TWIN:
		_swap_bar.show_line(PickupUiText.refusal(PickupSwapPlan.REFUSAL_SAME), float(PickupEventPlan.swap_look(_snapshot).get("line_hold", 0.0)))


## The intro clock: runs from 0 to `plan.total`, then stops and sends `overlay.skip` once. Public so tests drive time without frames.
## With no valid plan nothing runs and nothing is sent: Skip shows at once and the player presses it.
func advance(delta: float) -> void:
	if not _running:
		return
	var total := float(_plan["total"])
	_t = minf(_t + delta, total)
	_paint_controls()
	clock_ticked.emit(_t)
	if _t >= total:
		_stop()
		_send_skip()


func _on_control(action: Dictionary) -> void:
	if _closing or _closed:
		return
	var type := str(action.get("type", ""))
	_skip_sent = _skip_sent or type == "pickup.skip"
	if type == "pickup.continue" and PickupLeaveRules.needs_prompt(_data(), _leave_asked):
		_leave_asked = true
		_swap_bar.hide_line()
		_card.hide_card()
		_tooltip.hide_tooltip()
		_set_leave(true)
		return
	if type == "pickup.continue":
		_begin_close(action)
		return
	action_requested.emit(action)


## Stay (or a tap anywhere else) closes the prompt and clears a selection made before Continue (one `pickup.select` with no id, only when `data.selected` is set); it sends nothing else.
## Leave sends the snapshot's own `cta.continue`.
func _on_leave_answered(stay: bool) -> void:
	if not _leave_open:
		return
	_set_leave(false)
	var selected_v: Variant = _data().get("selected", {})
	if stay and selected_v is Dictionary and not (selected_v as Dictionary).is_empty():
		action_requested.emit(PickupHitRules.close_action())
	var actions_v: Variant = _snapshot.get("actions", {})
	var action_v: Variant = (actions_v as Dictionary).get("cta.continue") if actions_v is Dictionary else null
	if not stay and action_v is Dictionary and not (action_v as Dictionary).is_empty():
		_begin_close(action_v as Dictionary)


func _set_leave(shown: bool) -> void:
	_leave_open = shown
	_swap_bar.set_leave(shown)
	_controls.hold_continue(shown)


func _data() -> Dictionary:
	var data_v: Variant = _snapshot.get("data", {})
	return data_v if data_v is Dictionary else {}


## The snapshot's own `overlay.skip` (core gives it only in `intro`). The clock is stopped first: the reply may be a snapshot that rebuilds this stage.
func _send_skip() -> void:
	var actions_v: Variant = _snapshot.get("actions", {})
	var skip_v: Variant = (actions_v as Dictionary).get("overlay.skip") if actions_v is Dictionary else null
	if _skip_sent or not (skip_v is Dictionary) or (skip_v as Dictionary).is_empty():
		return
	_skip_sent = true
	action_requested.emit(skip_v)


## Moves the trade clock on. Public so tests and stills drive time without frames. The trade ends at `plan.total`.
func advance_trade(delta: float) -> void:
	if not _trade_on:
		return
	_trade_t = minf(_trade_t + delta, float(_trade["total"]))
	_apply_trade(_trade_t)
	if _trade_t >= float(_trade["total"]):
		_end_trade()


## Puts the trade at its end now (a snapshot came mid-trade, the event ends): the item lands, nothing moves. `show_line` false keeps the done line away.
func finish_trade(show_line: bool = true) -> void:
	if not _trade_on:
		return
	_trade_landed = _trade_landed or not show_line
	_trade_t = float(_trade["total"])
	_apply_trade(_trade_t)
	_end_trade()


## True from the confirm until the items have landed: the board and the strip take no taps and no Back meanwhile.
func is_trading() -> bool:
	return _trade_on and not _trade_landed


func trade_plan() -> Dictionary:
	return _trade


func trade_time() -> float:
	return _trade_t


## `locate`: see `_locate`. The board gives the ground tile geometry; the stage knows the strip.
func set_locator(locate: Callable) -> void:
	_locate = locate


func plan() -> Dictionary:
	return _plan


func clock_time() -> float:
	return _t


func is_clock_running() -> bool:
	return _running


## The confirm bar of the swap preview: the snapshot's own `cta.confirm` and `back`, and the two item names for the screen reader name.
func _show_confirm(snapshot: Dictionary, previewing: bool) -> void:
	var ghosts := PickupSwapPlan.ghosts(snapshot) if previewing else []
	var incoming: Dictionary = PickupSwapPlan.pack_ghost(snapshot).get("item", {})
	var give: Dictionary = (ghosts[0] as Dictionary)["item"] if not ghosts.is_empty() else {}
	var actions_v: Variant = snapshot.get("actions", {})
	_swap_bar.set_confirm(previewing, actions_v if actions_v is Dictionary else {}, ItemUiText.display_name(give), ItemUiText.display_name(incoming))
	_swap_bar.place_confirm(_pack_strip.get_global_rect())


## A trade starts only for the snapshot that follows the preview (`PickupSwapPlan.trade`); any other snapshot, a reload included, starts nothing.
func _start_trade(prev: Dictionary, snapshot: Dictionary) -> void:
	var plan_now := PickupSwapPlan.trade(prev, snapshot, PickupEventPlan.swap_look(snapshot), bool(PickupEventPlan.board_opts()["reduced"]))
	if not bool(plan_now.get("valid", false)):
		return
	_trade = plan_now
	_trade_t = 0.0
	_trade_on = true
	_trade_landed = false
	_pack_strip.set_trading(true)
	_trade_in.call("setup", plan_now["in_row"], {})
	_trade_out.call("setup", plan_now["out_row"], {})
	_apply_trade(0.0)
	_refresh_process()


## The trade at time `t`: the two tiles, the pack slot of the incoming find, and the done line at the landing.
func _apply_trade(t: float) -> void:
	var frame := PickupSwapPlan.trade_frame(_trade, t)
	var from_in := _located(_trade["in_tile"] as Dictionary)
	var to_out := _located(_trade["out_tile"] as Dictionary)
	var slot_in := _pack_strip.slot_global_center(int(_trade["to_slot"]))
	var slot_out := _pack_strip.slot_global_center(int(_trade["from_slot"]))
	_place_flyer(_trade_in, (from_in["center"] as Vector2).lerp(slot_in, float(frame["in_k"])) + Vector2(0.0, float(frame["in_arc"])),
		float(from_in["edge"]), float(frame["in_scale"]), float(frame["fly_alpha"]))
	_place_flyer(_trade_out, slot_out.lerp(to_out["center"] as Vector2, float(frame["out_k"])) + Vector2(0.0, float(frame["out_arc"])),
		float(to_out["edge"]), float(frame["out_scale"]), float(frame["fly_alpha"]))
	_pack_strip.set_trade(int(_trade["to_slot"]), float(frame["dest_alpha"]), float(frame["lit"]), float(_trade["ring_px"]))
	if bool(frame["landed"]) and not _trade_landed:
		_trade_landed = true
		_pack_strip.set_trading(false)
		_swap_bar.show_line(PickupUiText.line("line.swap_done"), float(_trade["line_hold"]))
	trade_ticked.emit(frame, _trade)


func _located(tile: Dictionary) -> Dictionary:
	if _locate.is_valid():
		return _locate.call(tile)
	return { "center": _pack_strip.get_global_rect().get_center(), "edge": _pack_strip.bed_size() }


func _place_flyer(tile: Button, center: Vector2, edge: float, factor: float, alpha: float) -> void:
	tile.visible = alpha > 0.0
	tile.custom_minimum_size = Vector2(edge, edge)
	tile.size = Vector2(edge, edge)
	tile.pivot_offset = tile.size * 0.5
	tile.scale = Vector2.ONE * factor
	# `position`, not `global_position`: a scaled Control's global origin moves with its pivot.
	tile.position = center - global_position - tile.size * 0.5
	tile.modulate.a = alpha


func _end_trade() -> void:
	_trade_on = false
	_trade_landed = true
	_trade_in.visible = false
	_trade_out.visible = false
	_pack_strip.set_trade(-1, 1.0, 0.0, 0.0)
	_pack_strip.set_trading(false)
	trade_ended.emit()
	_refresh_process()


func _refresh_process() -> void:
	set_process(_running or _trade_on or _closing)


## The close (U9 step 5): Continue, or Leave in the prompt, locks the input, hides Continue and the prompt, and plays `PickupEventPlan.close_frame` on a clock of its own.
## `action` is the snapshot's own `cta.continue`; it goes out once, when the close ends. A cut (reduced motion, no plan) ends it here and now.
func _begin_close(action: Dictionary) -> void:
	finish_trade(false)
	_swap_bar.hide_line()
	_card.hide_card()
	_tooltip.hide_tooltip()
	_set_leave(false)
	_controls.hold_continue(true)
	_close_action = action.duplicate(true)
	_closing = true
	_close = PickupEventPlan.close_plan(_event_plan, bool(PickupEventPlan.board_opts()["reduced"]))
	_close_t = 0.0
	if float(_close["total"]) <= 0.0:
		_end_close()
		return
	close_ticked.emit(PickupEventPlan.close_frame(_close, 0.0), _close)
	_refresh_process()


## Moves the close clock on. Public so tests and stills drive time without frames. The close ends at `plan.total`.
func advance_close(delta: float) -> void:
	if not _closing:
		return
	_close_t = minf(_close_t + delta, float(_close["total"]))
	close_ticked.emit(PickupEventPlan.close_frame(_close, _close_t), _close)
	if _close_t >= float(_close["total"]):
		_end_close()


## The end: the content is hidden and the board is told first, then the stored action goes out. Every flag is set before the send, because the reply can rebuild this stage.
func _end_close() -> void:
	var action := _close_action
	_close_action = {}
	_closing = false
	_closed = true
	_set_content_hidden(true)
	_refresh_process()
	close_ended.emit(true)
	if not action.is_empty():
		action_requested.emit(action)


## A snapshot or `clear` while the close runs: stop the clock, drop the action (it is never sent late), show the controls the snapshot says.
func _cancel_close() -> void:
	if not _closing:
		return
	_closing = false
	_close = {}
	_close_t = 0.0
	_close_action = {}
	_controls.hold_continue(_leave_open)
	_refresh_process()
	close_ended.emit(false)


## The strip, the bars and the Skip and Continue slot, hidden after the close so nothing of the event shows under the Resolve card (D-14). The card and the trade tiles are already closed.
func _set_content_hidden(hidden: bool) -> void:
	_pack_strip.visible = not hidden
	_swap_bar.visible = not hidden
	_controls.visible = not hidden


func close_plan() -> Dictionary:
	return _close


func close_time() -> float:
	return _close_t


## The controls follow the snapshot, and in a timed intro the planner frame at the clock time.
func _sync_controls() -> void:
	_controls.apply_snapshot(_snapshot, _buttons_look)
	_paint_controls()


func _paint_controls() -> void:
	if _buttons_look.is_empty() or _plan.is_empty():
		return
	var frame := PickupEventPlan.frame_at(_plan, _t)
	_controls.set_opacity(float(frame["skip_o"]), float(frame["cont_o"]))


func _start(plan: Dictionary) -> void:
	if not bool(plan.get("valid", false)):
		return
	_plan = plan
	_t = 0.0
	_running = true
	_refresh_process()


func _stop() -> void:
	_running = false
	_refresh_process()


func identity() -> String:
	return _identity


func start_count() -> int:
	return _starts


func set_layout(layout: Dictionary) -> void:
	var profile: StringName = layout.get("profile", &"standard")
	_pack_strip.set_profile(profile)
	var insets: Vector4 = layout.get("safe_insets", Vector4.ZERO)
	_swap_bar.set_top_inset(ceilf(insets.y))
	_controls.set_right_inset(ceilf(insets.z))
	_swap_bar.place_confirm(_pack_strip.get_global_rect())


## `bar_top_global`: the top edge of the EchoBar, read by the board from the shell.
func place_pack_strip(bar_top_global: float) -> void:
	_pack_strip.place(bar_top_global)
	_swap_bar.place_confirm(_pack_strip.get_global_rect())
	_controls.place(bar_top_global)


func pack_strip() -> PickupPackStrip:
	return _pack_strip


func card() -> PickupDetailsCard:
	return _card


func swap_bar() -> PickupSwapBar:
	return _swap_bar


func controls() -> PickupControls:
	return _controls


func tooltip() -> CauseTooltip:
	return _tooltip
