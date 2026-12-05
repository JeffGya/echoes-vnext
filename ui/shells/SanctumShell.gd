extends Control

class_name SanctumShell

@onready var overlay_root: Control = %OverlayRoot
# WorldLayer.follow_viewport_enabled (in the .tscn) is what lets the Camera2D move the board.
# Without it the camera changes only the viewport canvas transform, which a CanvasLayer ignores.
@onready var _world_layer: CanvasLayer = $WorldLayer
@onready var spatial_layer: Control = $WorldLayer/SpatialLayer
@onready var spatial_view: Node2D = $WorldLayer/SpatialLayer/SpatialView
@onready var camera: BoardCameraController = $WorldLayer/SpatialLayer/SpatialView/Camera2D
@onready var spatial_renderer: Node2D = $WorldLayer/SpatialLayer/SpatialView/SanctumSpatialRenderer2
@onready var _ui_layer: CanvasLayer = $UILayer
@onready var _overlay_container: Control = $UILayer/Control
@onready var _chrome_layer: CanvasLayer = $ChromeLayer
@onready var _notification_layer: CanvasLayer = $NotificationLayer
@onready var _notification_overlay: ColorRect = %NotificationOverlay
@onready var _notification_anchor: MarginContainer = %NotificationAnchor
@onready var _notification_panel: PanelContainer = %NotificationPanel
@onready var _notification_body_scroll: ScrollContainer = %NotificationBodyScroll
@onready var _notification_title: Label = %NotificationTitle
@onready var _notification_body: Label = %NotificationBody
@onready var _notification_detail: Label = %NotificationDetail
@onready var _notification_amount: Label = %NotificationAmount
@onready var _notification_dismiss: Button = %NotificationDismiss
@onready var _bottom_rail: Control = %BottomRail
@onready var _inventory_button: Button = %InventoryButton
@onready var _inventory_panels: Control = %InventoryPanels
@onready var _party_button: Button = %PartyButton
@onready var _summon_button: Button = %SummonButton
@onready var _realm_button: Button = %RealmButton
@onready var _vows_button: Button = %VowsButton
@onready var _weaving_button: Button = %WeavingButton
@onready var _zoom: ThreadZoom = %ThreadZoom

signal action_requested(action: Dictionary)
signal modal_requested(modal_id: StringName, payload: Dictionary)

const ItemUiText := preload("res://ui/components/ItemUiText.gd")

var _active_overlay: Control = null
var _layout: Dictionary = {}
var _active_modal_id: StringName = &""
var _active_modal_payload: Dictionary = {}
var _blocking_modal_active_check: Callable = Callable()
## D-55: what the Sanctum string last showed. Only _settle_moments() calls observe().
var _moments := ThreadMomentMemory.new()
var _realm_snap: Dictionary = {}  # the Realm Select snapshot on screen; its arrivals wait here under a modal
var _moment_plan: Dictionary = {}  # a plan that waits for the guards (zoom idle, no modal, string visible)
var _moment_snap: Dictionary = {}  # the last Sanctum snapshot a visible string displayed
var _campaign_id := ""  # the campaign the memory belongs to (note_campaign)
var _settle_serial := 0  # counts settles: a deferred settle of an older snapshot must not run after a newer one
var _debug_moment := false  # TEMPORARY (S13): a made-up moment is on the string
# Nav actions cached from the last flow.sanctum snapshot.
# The shell owns the persistent nav bar so all sanctum-family screens share it.
var _cached_nav: Dictionary = {}

# Start zoom. Wheel, pinch and the Z levels are all on BoardCameraController, set in
# SanctumShell.tscn (decisions.md #95).
const _DEFAULT_ZOOM := 2.0 # decisions.md #71

# Tells a board tap from a drag from a pinch. Fed from _input because the STOP chrome over the
# board takes presses before any Control on the board could see them.
var _pointer := BoardPointerTracker.new()
# False when the press that started the gesture landed on a panel: a drag there pans nothing.
var _drag_pans := true
var _current_snap_type := ""
var _echo_detail_open := false
var _featured_echo_id := ""
var _institutions_open := false
var _placement_mode := false
var _placement_building_id := ""
var _placement_selected_cell: Variant = null  # Vector2i or null
var _placement_valid_cells: Array = []
var _placement_floor_cells: Array = []
var _placement_occupied_cells: Array = []
var _saved_camera_position := Vector2.ZERO
var _saved_camera_zoom := Vector2.ONE
var _detail_zoom := Vector2(2.9, 2.9)
var _camera_tween: Tween
var _nav_bar_tween: Tween
var _notification_tween: Tween
var _notification_queue: Array = []
var _current_notification_id: String = ""

const _TONE_VARIATIONS: Dictionary = {
	"neutral":  &"SanctumNoticeNeutral",
	"positive": &"SanctumNoticePositive",
	"warning":  &"SanctumNoticeWarning",
	"negative": &"SanctumNoticeNegative",
}
const _TONE_AMOUNT_COLORS: Dictionary = {
	"neutral":  Color(0.176, 0.416, 0.310, 1),
	"positive": Color(0.176, 0.416, 0.310, 1),
	"warning":  Color(0.478, 0.310, 0.059, 1),
	"negative": Color(0.549, 0.157, 0.141, 1),
}
const _TONE_OVERLAY_COLORS: Dictionary = {
	"neutral":  Color(0.12, 0.20, 0.22, 0.45),
	"positive": Color(0.08, 0.18, 0.10, 0.45),
	"warning":  Color(0.22, 0.16, 0.04, 0.45),
	"negative": Color(0.22, 0.08, 0.06, 0.45),
}

# Camera clamp (Phase B)
const TILE_W := 72.0
const TILE_H := 36.0
const FLOOR_PAD := Vector2(240.0, 240.0) # wide enough to show full valid placement zone beyond floor edges
const _RAIL_HEIGHT := 88
const _RAIL_GAP := 8
const _CHROME_EDGE_INSET := 16
const _RAIL_SIDE_MARGIN := 16
const _RAIL_MAX_WIDTH := 980.0
const _NOTIFICATION_TOP_GAP := 32.0
const _NOTIFICATION_RAIL_GAP := 8.0
const _NOTIFICATION_COMPACT_MAX_WIDTH := 560.0
const _NOTIFICATION_STANDARD_MAX_WIDTH := 640.0
const _NOTIFICATION_WIDE_MAX_WIDTH := 720.0
const _NOTIFICATION_COMPACT_HEIGHT := 240.0
const _NOTIFICATION_STANDARD_HEIGHT := 260.0
const _NOTIFICATION_WIDE_HEIGHT := 280.0

# PackedScenes will be preloaded later
var _scene_by_flow_type: Dictionary = {}
var _sanctum_scene := preload("res://ui/screens/sanctum/SanctumScreen.tscn")
var _summon_scene := preload("res://ui/screens/sanctum/SummonScreen.tscn")
var _echo_party_scene := preload("res://ui/screens/sanctum/EchoPartyScreen.tscn")
var _realm_scene := preload("res://ui/screens/realm/RealmSelectScreen.tscn")
var _vow_scene := preload("res://ui/screens/sanctum/VowScreen.tscn")  # VOW-001
var _weaving_rite_scene := preload("res://ui/screens/sanctum/WeavingRiteScreen.tscn")  # V2-WEAVE-002
var _modal_scene_by_id: Dictionary = {
	&"summon_reveal": preload("res://ui/overlays/SummonRevealOverlay.tscn"),
	&"rank_up": preload("res://ui/overlays/RankUpOverlay.tscn"),
	&"awakening": preload("res://ui/overlays/sanctum/AwakeningModal.tscn"),
	&"companion_invite": preload("res://ui/overlays/sanctum/CompanionInviteModal.tscn"),
	&"vow_moment": preload("res://ui/overlays/sanctum/VowMomentModal.tscn"),
	&"institution_detail": preload("res://ui/overlays/sanctum/InstitutionDetailModal.tscn"),
	&"calling_info": preload("res://ui/overlays/sanctum/CallingInfoModal.tscn"),
	&"inventory.discard": preload("res://ui/overlays/ItemDiscardModal.tscn"),
}

func _ready() -> void:
	_zoom.route_requested.connect(action_requested.emit)
	_zoom.finished.connect(_on_zoom_finished)
	_pointer.tap.connect(_on_pointer_tap)
	_pointer.drag_pan.connect(_on_pointer_drag_pan)
	_scene_by_flow_type = {
		"flow.sanctum": _sanctum_scene,
		"flow.summon": _summon_scene,
		"flow.echo_party": _echo_party_scene,
		"flow.realm_select": _realm_scene,
		"flow.vow_manage": _vow_scene,  # VOW-001
		"flow.weaving_rite": _weaving_rite_scene,  # V2-WEAVE-002
	}

	_center_spatial_view()
	spatial_layer.resized.connect(_on_spatial_layer_resized)

	var levels := Array(camera.zoom_levels)
	camera.configure_zoom_range(levels.min(), levels.max(), _DEFAULT_ZOOM)
	_recompute_floor_bounds()
	camera.reclamp()
	# CanvasLayer does not inherit visibility from its Control parent.
	# Sync world, UI, chrome, and notification layers whenever the shell changes.
	visibility_changed.connect(_sync_ui_layer_visibility)
	_sync_ui_layer_visibility()
	_bind_nav_bar()
	_inventory_button.pressed.connect(Callable(_inventory_panels, "toggle_sanctum"))
	_inventory_panels.action_requested.connect(_on_overlay_action_requested)
	_inventory_panels.modal_requested.connect(_on_overlay_modal_requested)
	_inventory_panels.open_state_changed.connect(_on_inventory_state_changed)
	_bind_inventory_button()
	_notification_panel.visible = false
	_notification_panel.modulate.a = 0.0
	_notification_overlay.visible = false
	_notification_dismiss.pressed.connect(_dismiss_notification)
	_update_safe_layout_frames()

func _sync_ui_layer_visibility() -> void:
	var effective_visible := is_visible_in_tree()
	_world_layer.visible = effective_visible
	_ui_layer.visible = effective_visible
	_chrome_layer.visible = effective_visible
	_notification_layer.visible = effective_visible
	# Camera2D.enabled is independent of node visibility in Godot 4.
	# Disable it when SanctumShell is hidden so it does not affect the viewport
	# while RealmShell (or any other screen) is active.
	camera.enabled = effective_visible
	if not effective_visible:
		_pointer.reset()
		if _zoom != null:
			_zoom.finish_now()


# A release lost to a focus change would leave a finger counted or a drag owned.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_pointer.reset()


func set_snapshot(snap: Dictionary) -> void:
	_current_snap_type = str(snap.get("type", ""))
	if _current_snap_type != "flow.sanctum":
		_pointer.reset()
	# The board view (and its echo detail) guards Space; Summon, Vows, Weaving and Echo Party need
	# Space on their own buttons.
	camera.guard_space_on_buttons = _current_snap_type == "flow.sanctum"
	_active_modal_id = &""
	_active_modal_payload = {}

	# 1) Update spatial background (read-only visual layer)
	# For now this is a stub. Later we will add proper renderer script.
	if spatial_renderer != null and spatial_renderer.has_method("render"):
		spatial_renderer.call("render", snap)
		_recompute_floor_bounds()
		if not _echo_detail_open:
			_center_camera_on_floor()

	# 2) Swap overlay UI based on flow snapshot type
	_show_overlay_for_type(_current_snap_type, snap)
	_inventory_panels.set_snapshot(snap)
	_on_inventory_state_changed()

	# 3) Cache nav actions from flow.sanctum and rebuild the persistent shell nav bar.
	# The cache is safe: cta.enter_stage (only conditional action) can only change via
	# flow.realm_select, which always returns to flow.sanctum before the player sees the
	# nav again — so the cache is never stale.
	if _current_snap_type == "flow.sanctum":
		var actions_v: Variant = snap.get("actions", {})
		if actions_v is Dictionary:
			_cached_nav = {}
			var actions_dict: Dictionary = actions_v
			for k: String in actions_dict.keys():
				if k.begins_with("nav.") or k.begins_with("cta."):
					var val: Variant = actions_dict[k]
					if val is Dictionary:
						_cached_nav[k] = val
			_bind_nav_bar()
	elif _echo_detail_open:
		_restore_echo_detail_shell_state()
	_update_rail_tone(_current_snap_type)
	_maybe_show_return_notice(snap)

func set_layout(layout: Dictionary) -> void:
	if _zoom != null:
		_zoom.finish_now()
	_finish_string_moments()
	_layout = layout.duplicate(true)
	_update_safe_layout_frames()
	_refresh_active_modal_layout()

func modal_scene_for(modal_id: StringName) -> PackedScene:
	var scene_v: Variant = _modal_scene_by_id.get(modal_id, null)
	return scene_v if scene_v is PackedScene else null

func set_blocking_modal_active_check(check: Callable) -> void:
	_blocking_modal_active_check = check

func on_modal_dismissed(modal_id: StringName) -> void:
	if modal_id == &"inventory.discard":
		_inventory_panels.note_discard_modal_closed()
	_run_moments(_sanctum_string())
	_run_result_arrival()
	if _active_modal_id != modal_id:
		return
	_active_modal_id = &""
	_active_modal_payload = {}

## The gap between the rail top and the content above it.
func rail_gap() -> int:
	return _RAIL_GAP


func bottom_content_exclusion() -> int:
	return _bottom_chrome_inset() + _RAIL_HEIGHT + _RAIL_GAP
	
func _show_overlay_for_type(snap_type: String, snap: Dictionary) -> void:
	if not _scene_by_flow_type.has(snap_type):
		push_warning("SanctumShell: no overlay mapped for snapshot type: " + snap_type)
		return
	
	var packed: PackedScene = _scene_by_flow_type[snap_type]
	if packed == null:
		return
	
	# A zoom is running: the screen waits for its end, the latest snapshot wins.
	if _zoom.is_zooming():
		_zoom.hold_snapshot(snap_type, snap)
		return
	# The route of a zoom came back: the zoom takes the new overlay if it is the expected one, else it ends.
	if _zoom.is_awaiting_swap():
		var expected := "flow.weaving_rite" if _zoom.direction() == ThreadZoom.Dir.IN else "flow.sanctum"
		if snap_type == expected and _active_overlay != null and _active_overlay.scene_file_path != packed.resource_path:
			var back_plan := _plan_moments(snap)
			_active_overlay = _instance_overlay(packed, snap)
			_zoom.arm(_active_overlay)
			_update_safe_layout_frames()
			_settle_moments(snap, back_plan)
			return
		_zoom.finish_now()
	
	var plan := _plan_moments(snap)
	# If the same overlay scene is already active, refresh it in place.
	if _active_overlay != null and _active_overlay.scene_file_path == packed.resource_path:
		if _active_overlay.has_method("set_snapshot"):
			_active_overlay.call("set_snapshot", snap)
		_update_safe_layout_frames()
		_settle_moments(snap, plan)
		_announce_result_arrivals(snap)
		return
	
	# Otherwise replace overlay
	if _active_overlay != null:
		if _echo_detail_open:
			_restore_echo_detail_shell_state()
		_active_overlay.queue_free()
		_active_overlay = null
		
	_active_overlay = _instance_overlay(packed, snap)
	_update_safe_layout_frames()
	# A new screen has no final layout yet: the moments start after it.
	call_deferred("_settle_deferred", snap, plan, _settle_serial)
	_announce_result_arrivals(snap)


func _instance_overlay(packed: PackedScene, snap: Dictionary) -> Control:
	var overlay := packed.instantiate() as Control
	overlay_root.add_child(overlay)
	# Bubble action_requested up to AppRoot
	if overlay.has_signal("action_requested"):
		var ok := overlay.connect("action_requested", Callable(self, "_on_overlay_action_requested"))
		if ok != OK:
			push_warning("SanctumShell: failed to connect overlay action_requested (err=%d)" % ok)
	if overlay.has_signal("thread_zoom_requested"):
		overlay.connect("thread_zoom_requested", Callable(self, "_on_thread_zoom_requested"))
	if overlay.has_method("thread_string"):
		var string := overlay.call("thread_string") as ThreadString
		string.notice_dismissed.connect(_on_thread_notice_dismissed)
		string.moments_finished.connect(_on_thread_moments_finished)
	if overlay.has_signal("modal_requested"):
		var modal_ok := overlay.connect("modal_requested", Callable(self, "_on_overlay_modal_requested"))
		if modal_ok != OK:
			push_warning("SanctumShell: failed to connect overlay modal_requested (err=%d)" % modal_ok)
	if overlay.has_signal("echo_detail_closed"):
		var close_ok := overlay.connect("echo_detail_closed", Callable(self, "_on_overlay_echo_detail_closed"))
		if close_ok != OK:
			push_warning("SanctumShell: failed to connect echo_detail_closed (err=%d)" % close_ok)
	# Give snapshot to overlay
	if overlay.has_method("set_snapshot"):
		overlay.call("set_snapshot", snap)
	if overlay.has_method("set_layout"):
		overlay.call("set_layout", _layout)
	return overlay


func _on_thread_zoom_requested(action: Dictionary) -> void:
	if _active_overlay == null:
		return
	var dir := ThreadZoom.Dir.IN if _current_snap_type == "flow.sanctum" else ThreadZoom.Dir.BACK
	_finish_string_moments()
	_zoom.request(action, dir, _active_overlay)


func _on_zoom_finished() -> void:
	var held := _zoom.take_held()
	if not held.is_empty():
		_show_overlay_for_type(str(held["type"]), held["snap"])
		_update_safe_layout_frames()
	_drain_deferred_snapshot()
	_run_moments(_sanctum_string())


# ---- Thread moments (D-55) ----
# Order for each displayed Sanctum snapshot: plan, the string shows the snapshot, play, observe. Only _settle_moments() calls observe().

## Clears the memory and the tag: a new campaign must not diff against the old one.
func reset_moments() -> void:
	_moments = ThreadMomentMemory.new()
	_realm_snap = {}
	_moment_plan = {}
	_moment_snap = {}
	if _active_overlay != null and _active_overlay.has_method("thread_string"):
		(_active_overlay.call("thread_string") as ThreadString).set_notice("", "")


## id: the campaign of the next Sanctum-family snapshot. A different id resets the moments. The same id (the menu, then Continue)
## keeps them, so Continue does not replay what the player saw.
func note_campaign(id: String) -> void:
	if id == _campaign_id:
		return
	_campaign_id = id
	reset_moments()


## The Sanctum screen's string while a flow.sanctum snapshot is the current one. Null in every other case.
func sanctum_string() -> ThreadString:
	return _sanctum_string()


func _sanctum_string() -> ThreadString:
	if _active_overlay == null or _current_snap_type != "flow.sanctum" or not _active_overlay.has_method("thread_string"):
		return null
	return _active_overlay.call("thread_string") as ThreadString


## The Realm Select Thread result block while a flow.realm_select snapshot is current. Null in every other case.
func realm_result_block() -> Control:
	if _active_overlay == null or _current_snap_type != "flow.realm_select" or not _active_overlay.has_method("result_block"):
		return null
	return _active_overlay.call("result_block") as Control


## Realm Select: the beads the player has not seen arrive play once. The memory then skips them in the Sanctum plan.
## Nothing plays under a blocking modal; the beads stay unannounced and play when the modal closes.
func _announce_result_arrivals(snap: Dictionary) -> void:
	if str(snap.get("type", "")) != "flow.realm_select":
		return
	_realm_snap = snap
	call_deferred("_run_result_arrival")  # a new screen has no final layout yet


func _run_result_arrival() -> void:
	var block := realm_result_block()
	if block == null or _realm_snap.is_empty() or _blocking_modal_open() or not block.is_visible_in_tree():
		return
	var keys := ThreadMomentPlan.result_arrivals(_moments, _realm_snap)
	if keys.is_empty():
		return
	block.call("play_arrival", keys)
	_moments.announce(keys)


func _blocking_modal_open() -> bool:
	return _blocking_modal_active_check.is_valid() and bool(_blocking_modal_active_check.call())


func _finish_string_moments() -> void:
	var string := _sanctum_string()
	if string != null:
		string.finish_moments()


func _moments_allowed(string: ThreadString) -> bool:
	return not _zoom.is_busy() and not _blocking_modal_open() and string.is_visible_in_tree() and string.can_play_moments()


## Empty result: this snapshot is no Sanctum snapshot, or the string is mid-moment and holds it (it hands it back at the end).
func _plan_moments(snap: Dictionary) -> Dictionary:
	if str(snap.get("type", "")) != "flow.sanctum":
		return {}
	var string := _sanctum_string()
	if string != null and string.is_moment_busy():
		return {}
	return ThreadMomentPlan.plan(_moments, snap)


## The queued settle of a new screen. serial is the settle count at queue time: any settle since then showed a newer snapshot.
func _settle_deferred(snap: Dictionary, plan: Dictionary, serial: int) -> void:
	if serial == _settle_serial:
		_settle_moments(snap, plan)


## The string already shows snap. Plays what the guards allow, then observes. A snapshot a hidden string showed is not observed.
func _settle_moments(snap: Dictionary, plan: Dictionary) -> void:
	_settle_serial += 1
	var string := _sanctum_string()
	if plan.is_empty() or string == null or not string.is_visible_in_tree():
		return
	_moment_snap = snap
	if not ThreadMomentPlan.is_empty(plan):
		_moment_plan = plan
	elif not _moment_plan.is_empty() and str(_moment_plan["final_sig"]) != str(plan["final_sig"]):
		_moment_plan = {}
	_run_moments(string)
	_moments.observe(snap)


## Starts the waiting plan, or brings the tag back for events the player has not dismissed. Safe to call at any time.
func _run_moments(string: ThreadString) -> void:
	if string == null or _moment_snap.is_empty() or string.is_moment_busy() or not _moments_allowed(string):
		return
	if not _moment_plan.is_empty():
		if str(_moment_plan["final_sig"]) != ThreadMomentPlan.signature(_moment_snap):
			_moment_plan = {}
		else:
			var waiting := _moment_plan
			_moment_plan = {}
			if not string.play_moments(waiting):
				_moment_plan = waiting
			return
	var notice := ThreadMomentPlan.pending_notice(_moment_snap)
	if notice.is_empty():
		if string.notice_key() != "":
			string.set_notice("", "")  # a tag of an older snapshot or campaign
	elif string.notice_key() != str(notice["key"]):
		string.set_notice(str(notice["key"]), str(notice["text"]))


func _on_thread_moments_finished() -> void:
	call_deferred("_drain_deferred_snapshot")


## A snapshot that came during a moment: show it and run the same order for it.
func _drain_deferred_snapshot() -> void:
	var string := _sanctum_string()
	if string == null or string.is_moment_busy() or _zoom.is_busy():
		return
	var snap := string.take_deferred_snapshot()
	if snap.is_empty():
		return
	var plan := ThreadMomentPlan.plan(_moments, snap)
	string.set_snapshot(snap)
	_settle_moments(snap, plan)


func _on_thread_notice_dismissed(_kind: String) -> void:
	if _debug_moment:
		return
	_on_overlay_action_requested({ "type": "sanctum.thread.events_seen" })


## TEMPORARY debug (remove at S13): plays a made-up { before, after } moment on the Sanctum string. No dispatch, no save, no memory change.
## The real rows and the real tag come back when it ends. False: nothing played.
func play_debug_moment(fixture: Dictionary) -> bool:
	var string := _sanctum_string()
	if string == null or fixture.is_empty():
		return false
	var memory := ThreadMomentMemory.new()
	memory.observe(fixture["before"])
	var plan := ThreadMomentPlan.plan(memory, fixture["after"])
	string.set_notice("", "")
	string.set_snapshot(fixture["before"])
	string.set_snapshot(fixture["after"])
	_debug_moment = true
	string.moments_finished.connect(show_real_thread_snapshot, CONNECT_ONE_SHOT)  # before play: reduced motion ends it at once
	if string.play_moments(plan):
		return true
	if string.moments_finished.is_connected(show_real_thread_snapshot):
		string.moments_finished.disconnect(show_real_thread_snapshot)
	show_real_thread_snapshot()
	return false


## TEMPORARY debug (remove at S13): the real rows and the real tag after a made-up moment.
func show_real_thread_snapshot() -> void:
	_debug_moment = false
	var string := _sanctum_string()
	if string == null or string.is_moment_busy() or _moment_snap.is_empty():
		return
	string.set_snapshot(_moment_snap)
	var notice := ThreadMomentPlan.pending_notice(_moment_snap)
	string.set_notice(str(notice.get("key", "")), str(notice.get("text", "")))

func _update_safe_layout_frames() -> void:
	var safe: Vector4 = _layout.get("safe_insets", Vector4.ZERO)
	var safe_left := int(ceilf(safe.x))
	var safe_right := int(ceilf(safe.z))
	if _bottom_rail != null:
		var bottom_inset := _bottom_chrome_inset()
		var logical_size_v: Variant = _layout.get("logical_size", Vector2(1280, 720))
		var logical_size: Vector2 = logical_size_v if logical_size_v is Vector2 else Vector2(1280, 720)
		var viewport_w := maxf(320.0, float(logical_size.x))
		var available_w := maxf(320.0, viewport_w - float(safe_left + safe_right + (_RAIL_SIDE_MARGIN * 2)))
		var rail_w := minf(_RAIL_MAX_WIDTH, available_w)
		var rail_left := float(safe_left + _RAIL_SIDE_MARGIN) + maxf(0.0, (available_w - rail_w) * 0.5)
		_bottom_rail.offset_top = -float(_RAIL_HEIGHT + bottom_inset)
		_bottom_rail.offset_bottom = -float(bottom_inset)
		_bottom_rail.offset_left = rail_left
		_bottom_rail.offset_right = rail_left + rail_w
	_update_notification_layout()
	if _inventory_panels != null:
		_inventory_panels.set_layout(_layout)
		_inventory_panels.set_bottom_content_exclusion(bottom_content_exclusion())
	if _active_overlay != null:
		if _active_overlay.has_method("set_bottom_content_exclusion"):
			_active_overlay.call("set_bottom_content_exclusion", bottom_content_exclusion())
		if _active_overlay.has_method("set_layout"):
			_active_overlay.call("set_layout", _layout)

func _update_notification_layout() -> void:
	if _notification_anchor == null:
		return
	var logical_size_v: Variant = _layout.get("logical_size", Vector2(1280, 720))
	var logical_size: Vector2 = logical_size_v if logical_size_v is Vector2 else Vector2(1280, 720)
	var safe: Vector4 = _layout.get("safe_insets", Vector4.ZERO)
	var safe_left := maxf(16.0, ceilf(safe.x))
	var safe_top := maxf(16.0, ceilf(safe.y))
	var safe_right := maxf(16.0, ceilf(safe.z))
	var safe_bottom := maxf(16.0, ceilf(safe.w))
	var profile: StringName = _layout.get("profile", &"standard")
	var width_cap := _NOTIFICATION_STANDARD_MAX_WIDTH
	var height_cap := _NOTIFICATION_STANDARD_HEIGHT
	match profile:
		&"compact":
			width_cap = _NOTIFICATION_COMPACT_MAX_WIDTH
			height_cap = _NOTIFICATION_COMPACT_HEIGHT
		&"wide":
			width_cap = _NOTIFICATION_WIDE_MAX_WIDTH
			height_cap = _NOTIFICATION_WIDE_HEIGHT
	var available_width := maxf(0.0, logical_size.x - safe_left - safe_right)
	var card_width := minf(width_cap, available_width)
	var card_left := safe_left + maxf(0.0, (available_width - card_width) * 0.5)
	var card_top := safe_top + _NOTIFICATION_TOP_GAP
	var rail_top := logical_size.y - safe_bottom - float(_RAIL_HEIGHT)
	var available_height := maxf(0.0, rail_top - _NOTIFICATION_RAIL_GAP - card_top)
	var card_height := minf(height_cap, available_height)
	_notification_anchor.offset_left = card_left
	_notification_anchor.offset_top = card_top
	_notification_anchor.offset_right = card_left + card_width
	_notification_anchor.offset_bottom = card_top + card_height
	if _notification_body_scroll != null:
		_notification_body_scroll.custom_minimum_size.y = 72.0 if profile == &"compact" else 88.0

enum _PressHit { OPEN_BOARD, PANEL, INTERACTIVE }

# Space+drag stays with BoardCameraController (space_drag_pan), so a Space press never starts a gesture here.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	_pointer.note_touch(event)
	if _is_primary_press(event) and not _begin_board_press(_event_position(event)):
		return
	if _pointer.handle_event(event):
		get_viewport().set_input_as_handled()


static func _event_position(event: InputEvent) -> Vector2:
	if event is InputEventMouse:
		return (event as InputEventMouse).position
	return (event as InputEventScreenTouch).position


static func _is_primary_press(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		return mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	return event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed


# True when a press may start a tap or drag. A press on a button, field or other control that takes
# input never does; a press on a panel can tap but not pan.
func _begin_board_press(point: Vector2) -> bool:
	if not _can_accept_spatial_pointer_input() or Input.is_key_pressed(KEY_SPACE):
		return false
	var hit := _classify_press(point)
	_drag_pans = hit == _PressHit.OPEN_BOARD
	return hit != _PressHit.INTERACTIVE


# Walks the visible chrome instead of asking the viewport for its hovered control: a touch press
# arrives before the hover has moved to it.
func _classify_press(point: Vector2) -> int:
	var result: int = _PressHit.OPEN_BOARD
	var pending: Array[Node] = [_ui_layer, _chrome_layer, _notification_layer]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		var control := node as Control
		if control != null:
			if not control.visible:
				continue
			var local := control.get_global_transform_with_canvas().affine_inverse() * point
			var inside := Rect2(Vector2.ZERO, control.size).has_point(local)
			if control.clip_contents and not inside:
				continue
			if inside and control.mouse_filter != Control.MOUSE_FILTER_IGNORE:
				if _control_or_ancestor_is_interactive(control):
					return _PressHit.INTERACTIVE
				if control is PanelContainer or control is Panel or control is ScrollContainer or control is ColorRect:
					result = _PressHit.PANEL
		pending.append_array(node.get_children())
	return result


func _on_pointer_tap(pos: Vector2) -> void:
	if _echo_detail_open:
		_try_switch_or_close_echo_detail_at_viewport_point(pos)
	elif _placement_mode:
		_try_placement_tap(pos)
	else:
		_try_open_occupant_at_viewport_point(pos)


func _on_pointer_drag_pan(screen_delta: Vector2) -> void:
	if _drag_pans:
		camera.drag_pan(screen_delta)

func _can_accept_spatial_pointer_input() -> bool:
	if _blocking_modal_open():
		return false
	return _current_snap_type == "flow.sanctum" and not _zoom.is_busy()

func _bottom_chrome_inset() -> int:
	var safe: Vector4 = _layout.get("safe_insets", Vector4.ZERO)
	return maxi(_CHROME_EDGE_INSET, int(ceilf(safe.w)))

func _control_or_ancestor_is_interactive(control: Control) -> bool:
	var current := control
	while current != null:
		if current is BaseButton or current is LineEdit or current is TextEdit \
				or current is Range or current is ItemList or current is Tree or current is ThreadString:
			return true
		current = current.get_parent() as Control
	return false


# ---- HELPERS ----
func _on_overlay_action_requested(action: Dictionary) -> void:
	if _zoom.is_busy():
		return
	var action_type := str(action.get("type", ""))
	# Intercept placement mode lifecycle — do NOT forward to FlowRuntime.
	if action_type == "ui.enter_placement_mode":
		var payload_v: Variant = action.get("payload", {})
		var payload: Dictionary = payload_v if payload_v is Dictionary else {}
		var inst_id    := str(payload.get("institution_id", ""))
		var cells_v: Variant  = payload.get("valid_cells", [])
		var floor_v: Variant  = payload.get("floor_cells", [])
		var occ_v: Variant    = payload.get("occupied_cells", [])
		var cells: Array      = cells_v if cells_v is Array else []
		var floor_cells: Array = floor_v if floor_v is Array else []
		var occ_cells: Array   = occ_v if occ_v is Array else []
		_enter_placement_mode(inst_id, cells, floor_cells, occ_cells)
		return
	if action_type == "ui.exit_placement_mode":
		_exit_placement_mode()
		return
	if action_type == "ui.close_institutions_panel":
		close_institutions_panel()
		return
	if action_type == "ui.toggle_pack_panel":
		_inventory_panels.toggle_pack()
		return
	action_requested.emit(action)

func _on_overlay_modal_requested(modal_id: StringName, payload: Dictionary) -> void:
	if modal_id == &"":
		_active_modal_id = &""
		_active_modal_payload = {}
		return
	_finish_string_moments()
	modal_requested.emit(modal_id, _payload_with_layout(payload))

func on_modal_accepted(modal_id: StringName, payload: Dictionary) -> void:
	_active_modal_id = modal_id
	_active_modal_payload = payload.duplicate(true)

func _refresh_active_modal_layout() -> void:
	if _active_modal_id == &"":
		return
	if not visible:
		return
	modal_requested.emit(_active_modal_id, _payload_with_layout(_active_modal_payload))

func _payload_with_layout(payload: Dictionary) -> Dictionary:
	var next := payload.duplicate(true)
	next["layout"] = _layout.duplicate(true)
	return next


func _on_overlay_echo_detail_closed() -> void:
	_restore_echo_detail_shell_state()

## The Stores button opens the Sanctum panel on the two screens that hold items. The panel is UI-local state, so
## the button is not a snapshot action. Its selected look shows while the panel is open.
func _bind_inventory_button() -> void:
	var usable := _current_snap_type == "flow.sanctum" or _current_snap_type == "flow.echo_party"
	_inventory_button.text = ItemUiText.RAIL_LABEL
	_inventory_button.disabled = not usable
	_inventory_button.theme_type_variation = &"RailButtonSelected" if _inventory_panels.is_sanctum_open() else &"ButtonSecondary"


func _on_inventory_state_changed() -> void:
	_bind_inventory_button()
	if _active_overlay != null:
		if _active_overlay.has_method("set_content_inset_right"):
			_active_overlay.call("set_content_inset_right", _inventory_panels.right_inset())
		if _active_overlay.has_method("set_pack_open"):
			_active_overlay.call("set_pack_open", _inventory_panels.is_pack_open())


func _bind_nav_bar() -> void:
	_bind_button(_party_button, _action_for_slot("nav.echo_party"), "Party")
	_bind_button(_summon_button, _action_for_slot("nav.summon"), "Summon")
	_bind_realm_button()
	_bind_button(_vows_button, _action_for_slot("nav.vow_manage"), "Vows")
	_bind_button(_weaving_button, _action_for_slot("nav.weaving_rite"), "Weaving")

func _maybe_show_return_notice(snap: Dictionary) -> void:
	if _current_snap_type != "flow.sanctum":
		return
	var data_v: Variant = snap.get("data", {})
	if not (data_v is Dictionary):
		return
	var notice_v: Variant = (data_v as Dictionary).get("return_notification", {})
	if not (notice_v is Dictionary) or (notice_v as Dictionary).is_empty():
		return
	push_notification(notice_v as Dictionary)

func push_notification(notif: Dictionary) -> void:
	var notif_id := str(notif.get("id", ""))
	if notif_id.is_empty() or notif_id == _current_notification_id:
		return
	for queued: Variant in _notification_queue:
		if str((queued as Dictionary).get("id", "")) == notif_id:
			return
	if _notification_panel.visible:
		_notification_queue.append(notif)
	else:
		_show_notification(notif)

func _show_notification(notif: Dictionary) -> void:
	_current_notification_id = str(notif.get("id", ""))

	_notification_title.text = str(notif.get("title", ""))
	_notification_body.text = str(notif.get("body", ""))
	var detail := str(notif.get("detail", ""))
	_notification_detail.text = detail
	_notification_detail.visible = not detail.is_empty()
	var amount := str(notif.get("amount", ""))
	_notification_amount.text = amount
	_notification_amount.visible = not amount.is_empty()

	var tone := str(notif.get("tone", "neutral"))
	var variation: StringName = _TONE_VARIATIONS.get(tone, &"SanctumNoticeNeutral")
	_notification_panel.theme_type_variation = variation
	var amount_color: Color = _TONE_AMOUNT_COLORS.get(tone, Color(0.176, 0.416, 0.310, 1))
	_notification_amount.add_theme_color_override("font_color", amount_color)

	var blocking := bool(notif.get("blocking_overlay", false))
	if blocking:
		_notification_overlay.color = _TONE_OVERLAY_COLORS.get(tone, Color(0.12, 0.20, 0.22, 0.45))
		_notification_overlay.visible = true
	else:
		_notification_overlay.visible = false

	if _notification_tween != null and _notification_tween.is_running():
		_notification_tween.kill()
	_notification_panel.visible = true
	_notification_panel.modulate.a = 0.0
	_notification_tween = create_tween()
	_notification_tween.tween_property(_notification_panel, "modulate:a", 1.0, 0.22)

	var auto_dismiss := bool(notif.get("auto_dismiss", true))
	if auto_dismiss:
		var duration := maxf(float(notif.get("duration_seconds", 4.2)), 1.5)
		_notification_tween.tween_interval(duration)
		_notification_tween.tween_property(_notification_panel, "modulate:a", 0.0, 0.25)
		_notification_tween.tween_callback(_on_notification_hidden)

func _on_notification_hidden() -> void:
	_notification_panel.visible = false
	_notification_overlay.visible = false
	_current_notification_id = ""
	if not _notification_queue.is_empty():
		_show_notification(_notification_queue.pop_front() as Dictionary)

func _dismiss_notification() -> void:
	if not _notification_panel.visible:
		return
	if _notification_tween != null and _notification_tween.is_running():
		_notification_tween.kill()
	var tw := create_tween()
	tw.tween_property(_notification_panel, "modulate:a", 0.0, 0.18)
	tw.tween_callback(_on_notification_hidden)


func _bind_button(button: Button, action: Dictionary, fallback_label: String, tooltip: String = "") -> void:
	if button == null:
		return

	var desired_text := fallback_label
	var disabled := true
	if not action.is_empty():
		desired_text = str(action.get("label", fallback_label))
		disabled = bool(action.get("disabled", false))

	button.text = desired_text
	button.disabled = disabled
	button.tooltip_text = tooltip

	var pressed_list: Array = button.pressed.get_connections()
	for conn_v in pressed_list:
		if conn_v is Dictionary:
			var callable_v: Variant = (conn_v as Dictionary).get("callable", Callable())
			if callable_v is Callable:
				var callable: Callable = callable_v
				if callable.is_valid():
					button.pressed.disconnect(callable)

	if not disabled and not action.is_empty():
		button.pressed.connect(_on_overlay_action_requested.bind(action))


func _bind_realm_button() -> void:
	var enter_action := _action_for_slot("cta.enter_stage")
	var realm_select_action := _action_for_slot("nav.realm_select")
	if not enter_action.is_empty() and not bool(enter_action.get("disabled", false)):
		_bind_button(_realm_button, enter_action, "Resume Trial")
		_realm_button.text = "Resume Trial"
		_realm_button.tooltip_text = ""
		return

	_bind_button(_realm_button, realm_select_action, "Choose Realm")
	_realm_button.text = "Choose Realm"
	_realm_button.tooltip_text = ""


func _action_for_slot(slot: String) -> Dictionary:
	var action_v: Variant = _cached_nav.get(slot, {})
	return action_v if action_v is Dictionary else {}


func _update_rail_tone(snap_type: String) -> void:
	if _bottom_rail == null:
		return
	if _echo_detail_open:
		_bottom_rail.modulate = Color(1, 1, 1, 0.72)
		return
	_bottom_rail.modulate = Color(1, 1, 1, 1.0 if snap_type == "flow.sanctum" else 0.86)

# Routes a tap to the correct handler based on the hit occupant kind.
func _try_open_occupant_at_viewport_point(viewport_point: Vector2) -> bool:
	if spatial_renderer == null or not spatial_renderer.has_method("find_occupant_at_viewport_point"):
		return false
	var hit_v: Variant = spatial_renderer.call("find_occupant_at_viewport_point", viewport_point)
	var hit: Dictionary = hit_v if hit_v is Dictionary else {}
	if hit.is_empty():
		return false
	var kind := str(hit.get("kind", "echo"))
	var occupant_id := str(hit.get("id", ""))
	if occupant_id.is_empty():
		return false

	if kind == "ase_flame" or kind == "institution":
		open_institutions_panel()
		return true

	# Echo tap — existing flow
	return _try_open_echo_detail_at_viewport_point_from_hit(hit)


# Legacy helper kept for backward compatibility and clarity.
func _try_open_echo_detail_at_viewport_point(viewport_point: Vector2) -> bool:
	if spatial_renderer == null or not spatial_renderer.has_method("find_occupant_at_viewport_point"):
		return false
	var hit_v: Variant = spatial_renderer.call("find_occupant_at_viewport_point", viewport_point)
	var hit: Dictionary = hit_v if hit_v is Dictionary else {}
	if hit.is_empty():
		return false
	return _try_open_echo_detail_at_viewport_point_from_hit(hit)


func _try_open_echo_detail_at_viewport_point_from_hit(hit: Dictionary) -> bool:
	if _active_overlay == null or not _active_overlay.has_method("open_echo_detail"):
		return false
	var occupant_id := str(hit.get("id", ""))
	if occupant_id.is_empty():
		return false
	# Only save the pre-detail camera state on first open. Switching to another echo while
	# detail is already open must keep the original values so closing still restores the
	# board view the player left, not the already-zoomed-in detail framing.
	if not _echo_detail_open:
		_saved_camera_position = camera.position
		# The ease target, not a mid-ease value, so closing returns to a real zoom level.
		_saved_camera_zoom = camera.zoom_goal()
	_echo_detail_open = true
	_featured_echo_id = occupant_id
	_active_overlay.call("open_echo_detail", occupant_id)
	if spatial_renderer != null and spatial_renderer.has_method("set_featured_occupant"):
		spatial_renderer.call("set_featured_occupant", occupant_id)
	camera.select(occupant_id)
	var occupant_pos_v: Variant = hit.get("position", Vector2.ZERO)
	var occupant_pos: Vector2 = occupant_pos_v if occupant_pos_v is Vector2 else Vector2.ZERO
	_focus_camera_for_echo_detail(occupant_pos, true)
	_update_rail_tone(_current_snap_type)
	return true


# While the detail view is open, a board tap switches to a different echo, re-confirms the
# same echo (no-op), or — on empty space — closes the detail view the same way the back
# button does. Building taps (ase_flame/institution) are ignored here; they have no detail view.
func _try_switch_or_close_echo_detail_at_viewport_point(viewport_point: Vector2) -> bool:
	if spatial_renderer == null or not spatial_renderer.has_method("find_occupant_at_viewport_point"):
		return false
	var hit_v: Variant = spatial_renderer.call("find_occupant_at_viewport_point", viewport_point)
	var hit: Dictionary = hit_v if hit_v is Dictionary else {}
	if hit.is_empty():
		_close_echo_detail_from_board_tap()
		return true
	var kind := str(hit.get("kind", "echo"))
	if kind == "ase_flame" or kind == "institution":
		return false
	var occupant_id := str(hit.get("id", ""))
	if occupant_id.is_empty() or occupant_id == _featured_echo_id:
		return true
	return _try_open_echo_detail_at_viewport_point_from_hit(hit)


# Mirrors the back-button close path (overlay closes its own panel, then the shell restores
# the camera) so tapping empty board space closes detail the same way.
func _close_echo_detail_from_board_tap() -> void:
	if _active_overlay != null and _active_overlay.has_method("close_echo_detail"):
		_active_overlay.call("close_echo_detail")
	_restore_echo_detail_shell_state()


# ---- Institutions panel ----

func open_institutions_panel() -> void:
	if _institutions_open:
		return
	_institutions_open = true
	if _active_overlay != null and _active_overlay.has_method("show_institutions_panel"):
		_active_overlay.call("show_institutions_panel")


func close_institutions_panel() -> void:
	if not _institutions_open:
		return
	_institutions_open = false
	if _active_overlay != null and _active_overlay.has_method("hide_institutions_panel"):
		_active_overlay.call("hide_institutions_panel")


# ---- Placement mode ----

func dismiss_nav_bar(animated: bool = true) -> void:
	if _bottom_rail == null:
		return
	if _nav_bar_tween != null and _nav_bar_tween.is_running():
		_nav_bar_tween.kill()
	if animated:
		_nav_bar_tween = create_tween()
		_nav_bar_tween.set_trans(Tween.TRANS_SINE)
		_nav_bar_tween.set_ease(Tween.EASE_IN)
		_nav_bar_tween.parallel().tween_property(_bottom_rail, "modulate:a", 0.0, 0.2)
	else:
		_bottom_rail.modulate.a = 0.0
	_bottom_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE


func restore_nav_bar(animated: bool = true) -> void:
	if _bottom_rail == null:
		return
	if _nav_bar_tween != null and _nav_bar_tween.is_running():
		_nav_bar_tween.kill()
	if animated:
		_nav_bar_tween = create_tween()
		_nav_bar_tween.set_trans(Tween.TRANS_SINE)
		_nav_bar_tween.set_ease(Tween.EASE_OUT)
		_nav_bar_tween.parallel().tween_property(_bottom_rail, "modulate:a", 1.0, 0.2)
	else:
		_bottom_rail.modulate.a = 1.0
	_bottom_rail.mouse_filter = Control.MOUSE_FILTER_STOP


func _enter_placement_mode(inst_id: String, valid_cells: Array, floor_cells: Array = [], occupied_cells: Array = []) -> void:
	close_institutions_panel()
	dismiss_nav_bar()
	_placement_mode = true
	_placement_building_id = inst_id
	_placement_selected_cell = null
	_placement_valid_cells    = valid_cells
	_placement_floor_cells    = floor_cells
	_placement_occupied_cells = occupied_cells
	# Placement taps and drags reach the pointer tracker through _input and _classify_press, before
	# the GUI pass, so a cell pick does not depend on these layers. They are still set to PASS, so neither
	# full-screen Control (UILayer/Control, the overlay) consumes a press on open map.
	# Buttons inside the overlay (Cancel, Confirm, strip) keep STOP and take their own clicks.
	if _overlay_container != null:
		_overlay_container.mouse_filter = Control.MOUSE_FILTER_PASS
	if _active_overlay != null:
		_active_overlay.mouse_filter = Control.MOUSE_FILTER_PASS
	if spatial_renderer != null and spatial_renderer.has_method("set_valid_placement_cells"):
		spatial_renderer.call("set_valid_placement_cells", valid_cells)
	if _active_overlay != null and _active_overlay.has_method("show_placement_bar"):
		_active_overlay.call("show_placement_bar", inst_id)


func _exit_placement_mode() -> void:
	_placement_mode = false
	_placement_building_id = ""
	_placement_selected_cell = null
	_placement_valid_cells    = []
	_placement_floor_cells    = []
	_placement_occupied_cells = []
	# Restore normal mouse blocking so UI panels capture clicks as intended.
	if _overlay_container != null:
		_overlay_container.mouse_filter = Control.MOUSE_FILTER_STOP
	if _active_overlay != null:
		_active_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	if spatial_renderer != null and spatial_renderer.has_method("clear_placement_mode"):
		spatial_renderer.call("clear_placement_mode")
	if _active_overlay != null and _active_overlay.has_method("hide_placement_bar"):
		_active_overlay.call("hide_placement_bar")
	restore_nav_bar()
	# Sync flag — panel is re-expanded by hide_placement_bar → _expand_institutions_panel.
	_institutions_open = true


func _try_placement_tap(viewport_point: Vector2) -> bool:
	if spatial_renderer == null or not spatial_renderer.has_method("cell_at_viewport_point"):
		return false

	var cell_v: Variant = spatial_renderer.call("cell_at_viewport_point", viewport_point)
	if not (cell_v is Vector2i):
		return false
	var cell: Vector2i = cell_v
	if cell == Vector2i(-999, -999):
		return false

	# Check validity from pre-computed arrays (no save_data needed in UI layer).
	var validity: Dictionary = SanctumLayoutService.check_placement_validity_from_data(
		cell, _placement_floor_cells, _placement_occupied_cells)
	var is_valid: bool = bool(validity.get("valid", false))
	var reason: String = str(validity.get("reason", ""))

	# Compute full floor preview (bridge + 3×3 ring) only for valid cells.
	var bridge_cells: Array = []
	if is_valid:
		bridge_cells = SanctumLayoutService.get_placement_floor_preview(
			cell, _placement_floor_cells)

	# Store selection (null when invalid — Confirm must stay disabled).
	_placement_selected_cell = cell if is_valid else null

	# Show ghost at tapped cell regardless of validity (red-tinted if invalid).
	if spatial_renderer.has_method("set_ghost_building"):
		spatial_renderer.call("set_ghost_building", cell, _placement_building_id, is_valid, bridge_cells)

	# Notify the active overlay (SanctumScreen) so it can update label + toast.
	if _active_overlay != null and _active_overlay.has_method("on_placement_cell_selected"):
		_active_overlay.call("on_placement_cell_selected", cell, is_valid, reason)

	return true


# occupant_pos is in SanctumSpatialRenderer-local space (from the hit dict at the tap site), but
# camera.position is interpreted in SpatialView-local space — spatial_renderer's own position
# offset must be added so the two spaces line up.
func _focus_camera_for_echo_detail(occupant_pos: Vector2, animated: bool) -> void:
	var safe_zoom := Vector2(max(_detail_zoom.x, 0.001), max(_detail_zoom.y, 0.001))
	var horizontal_shift := (spatial_layer.size.x / safe_zoom.x) * 0.20
	var target_position := spatial_renderer.position + occupant_pos - Vector2(horizontal_shift, 0.0)
	_animate_camera_to(target_position, _detail_zoom, animated)


func _restore_echo_detail_shell_state() -> void:
	if not _echo_detail_open:
		return
	_echo_detail_open = false
	_featured_echo_id = ""
	if spatial_renderer != null and spatial_renderer.has_method("set_featured_occupant"):
		spatial_renderer.call("set_featured_occupant", "")
	camera.deselect()
	_animate_camera_to(_saved_camera_position, _saved_camera_zoom, true)
	_update_rail_tone(_current_snap_type)


func _animate_camera_to(target_position: Vector2, target_zoom: Vector2, animated: bool) -> void:
	if _camera_tween != null and _camera_tween.is_running():
		_camera_tween.kill()
	target_position = camera.clamped_position(target_position, target_zoom)
	if not animated:
		# A tween killed above never runs its end callback, so release its hold here.
		camera.cancel_zoom_ease()
		camera.end_screen_animation()
		camera.position = target_position
		camera.zoom = target_zoom
		camera.reclamp()
		return
	camera.begin_screen_animation()
	_camera_tween = create_tween()
	_camera_tween.set_trans(Tween.TRANS_SINE)
	_camera_tween.set_ease(Tween.EASE_OUT)
	_camera_tween.parallel().tween_property(camera, "zoom", target_zoom, 0.42)
	_camera_tween.parallel().tween_property(camera, "position", target_position, 0.42)
	_camera_tween.tween_callback(camera.end_screen_animation)
	_camera_tween.tween_callback(camera.reclamp)
	
func _center_camera_on_floor() -> void:
	if spatial_renderer == null:
		return

	var floor := spatial_renderer.get_node_or_null("Floor")
	if floor == null:
		return

	if floor is TileMapLayer:
		var tm := floor as TileMapLayer
		var rect: Rect2i = tm.get_used_rect()
		if rect.size == Vector2i.ZERO:
			return

		# center tile in tile coords
		var center_cell := rect.position + Vector2i(rect.size.x / 2, rect.size.y / 2)

		# convert to local pixels (TileMapLayer local space)
		var center_local := tm.map_to_local(center_cell)

		# Move the whole renderer so this point becomes (0,0) of SpatialView
		# (tm.position is included because map_to_local is local-to-tm, not including tm.position)
		spatial_renderer.position = -(tm.position + center_local)

		# Sanctum snapshots arrive every second or two (bank timer, drift). Re-centering after the
		# player has moved the camera would undo their pan on the next refresh.
		if not camera.has_manual_override:
			camera.position = Vector2.ZERO
		_recompute_floor_bounds()
		camera.reclamp()

func _center_spatial_view() -> void:
	# Put Node2D origin in the middle of the available UI rect
	spatial_view.position = spatial_layer.size * 0.5

func _on_spatial_layer_resized() -> void:
	_center_spatial_view()
	_recompute_floor_bounds()
	camera.reclamp()

# Screen-specific: knows the Floor node path. Computes the floor's pixel footprint (with a
# half-tile expansion so the diamond edges are included) and hands the size to
# BoardCameraController.configure_bounds() — the shared component owns the actual clamp math
# and assumes the caller has centered content on local origin (see _center_camera_on_floor()).
func _recompute_floor_bounds() -> void:
	if spatial_renderer == null:
		camera.configure_bounds(Vector2.ZERO, FLOOR_PAD.x)
		return

	var floor := spatial_renderer.get_node_or_null("Floor")
	if floor == null or not (floor is TileMapLayer):
		camera.configure_bounds(Vector2.ZERO, FLOOR_PAD.x)
		return

	var tm := floor as TileMapLayer
	var rect_cells: Rect2i = tm.get_used_rect()
	if rect_cells.size == Vector2i.ZERO:
		camera.configure_bounds(Vector2.ZERO, FLOOR_PAD.x)
		return

	# Corners in cell space
	var c0 := rect_cells.position
	var c1 := rect_cells.position + Vector2i(rect_cells.size.x, 0)
	var c2 := rect_cells.position + Vector2i(0, rect_cells.size.y)
	var c3 := rect_cells.position + rect_cells.size

	# Convert corners to TileMapLayer-local pixels
	var p0 := tm.map_to_local(c0)
	var p1 := tm.map_to_local(c1)
	var p2 := tm.map_to_local(c2)
	var p3 := tm.map_to_local(c3)

	# Find min/max in TileMapLayer-local
	var min_x : Variant = min(p0.x, p1.x, p2.x, p3.x)
	var max_x : Variant = max(p0.x, p1.x, p2.x, p3.x)
	var min_y : Variant = min(p0.y, p1.y, p2.y, p3.y)
	var max_y : Variant = max(p0.y, p1.y, p2.y, p3.y)

	# Expand to include full tile footprint (diamond half extents)
	var half := Vector2(TILE_W * 0.5, TILE_H * 0.5)
	min_x -= half.x
	max_x += half.x
	min_y -= half.y
	max_y += half.y

	var size := Vector2(max_x - min_x, max_y - min_y)
	camera.configure_bounds(size, FLOOR_PAD.x)
