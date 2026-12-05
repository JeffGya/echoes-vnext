class_name ThreadSlotItem
extends Control

# One Thread bead. Layers: tie, ball, tint, outline, glass, holes, rope stubs.
# The shared Thread block, used by the Sanctum string and the Weave screen (LESSONS #47).
# Size comes only from set_bead_size(); the caller takes it from ThreadRopeTuning.

const STATE_HELD := &"held"
const STATE_LOOSE := &"loose"
const STATE_LAST_STEP := &"last_step"
const STATE_EMPTY := &"empty"

## Selection marker. Selected = round ring. Inspected = square-cornered ring (a loose Thread looked at, not chosen).
const MARK_NONE := &""
const MARK_SELECTED := &"selected"
const MARK_INSPECTED := &"inspected"

const _TUNING := preload("res://assets/ui/thread/thread_rope_tuning.tres")

## The art is authored at this bubble width (px). Bubble width is bubble_width_share of the bead size.
const ART_WIDTH := 320.0
const BUBBLE_ASPECT := 345.0 / 320.0
## Hole width is palette.hole_ratio of the ready ball width: 0.28 gives the 70 px hole the spike showed Jeff.
const READY_BALL_WIDTH := 253.0
# Authored-art geometry in the 320 px art, not tunable: READY_BALL_WIDTH, HOLE_SQUASH, READY_BALL_POS, TIE_GAP.
const HOLE_SQUASH := 0.45
const READY_BALL_POS := Vector2(-0.43, -1.73)
const TIE_GAP := 22.4

const TIERS: Array[String] = ["clean", "compromised", "broken"]
const BALLS := {
	"ready": {
		"clean": preload("res://assets/ui/thread/ball_ready_clean.png"),
		"compromised": preload("res://assets/ui/thread/ball_ready_compromised.png"),
		"broken": preload("res://assets/ui/thread/ball_ready_broken.png"),
	},
	"loose": {
		"clean": preload("res://assets/ui/thread/ball_loose_clean.png"),
		"compromised": preload("res://assets/ui/thread/ball_loose_compromised.png"),
		"broken": preload("res://assets/ui/thread/ball_loose_broken.png"),
	},
	"undone": {
		"clean": preload("res://assets/ui/thread/ball_undone_clean.png"),
		"compromised": preload("res://assets/ui/thread/ball_undone_compromised.png"),
		"broken": preload("res://assets/ui/thread/ball_undone_broken.png"),
	},
}

@onready var _art: Node2D = %Art
@onready var _ties: Node2D = %Ties
@onready var _tie_top: Sprite2D = %TieTop
@onready var _tie_bottom: Sprite2D = %TieBottom
@onready var _ball: Sprite2D = %Ball
@onready var _ball_from: Sprite2D = %BallFrom
@onready var _shell: Node2D = %Shell
@onready var _tint: Sprite2D = %Tint
@onready var _hole_top: Sprite2D = %HoleTop
@onready var _hole_bottom: Sprite2D = %HoleBottom
@onready var _stub_top: Sprite2D = %RopeStubTop
@onready var _stub_bottom: Sprite2D = %RopeStubBottom
@onready var _ring_selected: Panel = %SelectedRing
@onready var _ring_inspected: Panel = %InspectedRing

var _state: StringName = STATE_EMPTY
var _virtue := ""
var _tier := "clean"
var _bead_px := 0
var _cotton_applied := false
var _marker: StringName = MARK_NONE
var _crossfading := false


func _ready() -> void:
	_apply_cotton_once()
	_apply_state()
	_apply_marker()
	if _bead_px > 0:
		_apply_size()


## entry: {virtue, quality_tier, ...}. state: held, loose, last_step or empty. Entry ids are never read.
func bind(entry: Dictionary, state: StringName) -> void:
	_state = state
	_virtue = str(entry.get("virtue", "")).to_lower()
	var tier := str(entry.get("quality_tier", "broken"))
	_tier = tier if tier in TIERS else "broken"
	if state == STATE_EMPTY:
		tooltip_text = ""
	else:
		tooltip_text = ThreadUiText.tag(_virtue, _tier)
	if is_node_ready():
		_apply_state()


func set_marker(marker: StringName) -> void:
	_marker = marker
	if is_node_ready():
		_apply_marker()


func marker() -> StringName:
	return _marker


func setup_empty() -> void:
	bind({}, STATE_EMPTY)


func state() -> StringName:
	return _state


func virtue() -> String:
	return _virtue


func tier() -> String:
	return _tier


## Texture the ball shows for the current state, or null for an empty slot.
func ball_texture() -> Texture2D:
	var kind := ball_kind(_state)
	return null if kind.is_empty() else (BALLS[kind][_tier] as Texture2D)


static func ball_kind(state: StringName) -> String:
	match state:
		STATE_HELD:
			return "ready"
		STATE_LOOSE:
			return "loose"
		STATE_LAST_STEP:
			return "undone"
	return ""


func set_bead_size(px: int) -> void:
	_bead_px = px
	if is_node_ready():
		_apply_size()


func bead_size() -> int:
	return _bead_px


func _apply_size() -> void:
	var bubble_w := _TUNING.bubble_width_share * float(_bead_px)
	var item_size := Vector2(bubble_w, bubble_w * BUBBLE_ASPECT)
	custom_minimum_size = item_size
	size = item_size
	pivot_offset = item_size * 0.5
	_art.position = item_size * 0.5
	_art.scale = Vector2.ONE * (bubble_w / ART_WIDTH)
	var palette := ThreadMaterial.palette()
	var hole_scale_x := palette.hole_ratio * READY_BALL_WIDTH / float(_hole_top.texture.get_width())
	for hole in [_hole_top, _hole_bottom]:
		hole.scale = Vector2(hole_scale_x, hole_scale_x * HOLE_SQUASH)
	_tint.modulate = Color(palette.glass_tint_color, palette.glass_tint_opacity)
	var ring_size := item_size * _TUNING.ring_scale
	for ring in [_ring_selected, _ring_inspected]:
		ring.size = ring_size
		ring.position = (item_size - ring_size) * 0.5


## Moments (D-55). A loose ball turns into a ready ball: BallFrom shows the old picture of the same virtue and tier and fades out
## while the ball, the bubble and (reversed) the ties fade the other way. end_crossfade() restores the plain state.
func begin_crossfade(from_state: StringName) -> void:
	var kind := ball_kind(from_state)
	if kind.is_empty() or ball_kind(_state).is_empty():
		return
	_crossfading = true
	_ball_from.texture = BALLS[kind][_tier]
	_ball_from.position = Vector2.ZERO
	ThreadMaterial.apply(_ball_from, _virtue, _tier)
	var half := _ball_from.texture.get_height() * 0.5 + TIE_GAP
	_tie_top.position.y = -half
	_tie_bottom.position.y = half
	_ball_from.visible = true
	if _state == STATE_HELD:
		_ties.visible = true
	set_crossfade(0.0)


## p: 0 shows the old picture, 1 the new one.
func set_crossfade(p: float) -> void:
	if not _crossfading:
		return
	var a := clampf(p, 0.0, 1.0)
	_ball.modulate.a = a
	_ball_from.modulate.a = 1.0 - a
	if _state == STATE_HELD:
		_shell.modulate.a = a
		_ties.modulate.a = 1.0 - a


func crossfade_active() -> bool:
	return _crossfading


func crossfade_from_alpha() -> float:
	return _ball_from.modulate.a if _ball_from.visible else 0.0


func end_crossfade() -> void:
	_crossfading = false
	_ball_from.visible = false
	_ball_from.modulate.a = 1.0
	_ball.modulate.a = 1.0
	_shell.modulate.a = 1.0
	_ties.modulate.a = 1.0
	_apply_state()


## A ball or bubble that appears: fades in and grows from from_scale. p 1 restores the plain look.
func set_appear(p: float, from_scale: float) -> void:
	var a := clampf(p, 0.0, 1.0)
	_art.modulate.a = a
	scale = Vector2.ONE * lerpf(from_scale, 1.0, a)


func appear_alpha() -> float:
	return _art.modulate.a


func _apply_marker() -> void:
	_ring_selected.visible = _marker == MARK_SELECTED
	_ring_inspected.visible = _marker == MARK_INSPECTED


func _apply_cotton_once() -> void:
	if _cotton_applied:
		return
	_cotton_applied = true
	for node in [_tie_top, _tie_bottom, _stub_top, _stub_bottom]:
		ThreadMaterial.apply_cotton(node)


func _apply_state() -> void:
	var kind := ball_kind(_state)
	_ball.visible = not kind.is_empty()
	_shell.visible = _state == STATE_HELD or _state == STATE_EMPTY
	_ties.visible = _state == STATE_LOOSE or _state == STATE_LAST_STEP
	if kind.is_empty():
		return
	_ball.texture = BALLS[kind][_tier]
	_ball.position = READY_BALL_POS if kind == "ready" else Vector2.ZERO
	ThreadMaterial.apply(_ball, _virtue, _tier)
	if _ties.visible:
		var half := _ball.texture.get_height() * 0.5 + TIE_GAP
		_tie_top.position.y = -half
		_tie_bottom.position.y = half
