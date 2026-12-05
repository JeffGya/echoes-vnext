extends PanelContainer
# Realm Select: what the last realm payout did to the Thread reserve, plus the current counts.
# Shows until the next payout replaces last_threads_result. Beads are ThreadSlotItem (LESSONS #47).
# All words come from ThreadUiText (approved by Jeff 2026-12-05).
# Arrival (D-55): play_arrival() fades and scales the new beads in. No rope here, so no shiver. The beads always hold their final
# state; the animation only moves alpha and scale, and finish_arrival() puts both back.

const _BEAD_SCENE := preload("res://ui/components/ThreadSlotItem.tscn")
const _TUNING := preload("res://assets/ui/thread/thread_rope_tuning.tres")

const TXT_NEW := ThreadUiText.RESULT_NEW
const TXT_NONE := ThreadUiText.RESULT_NONE
const TXT_HINT := ThreadUiText.RESULT_HINT_FULL
const TXT_TOTALS := ThreadUiText.RESULT_TOTALS

@onready var _margin: MarginContainer = %Margin
@onready var _row: HFlowContainer = %Row
@onready var _held_group: Control = %HeldGroup
@onready var _held_beads: HBoxContainer = %HeldBeads
@onready var _loose_group: Control = %LooseGroup
@onready var _loose_beads: HBoxContainer = %LooseBeads
@onready var _text_box: Control = %TextBox
@onready var _heading: Label = %Heading
@onready var _hint: Label = %Hint
@onready var _totals: Label = %Totals

var _data: Dictionary = {}
var _logical_height := 720
var _held_seqs: Array = []  # arrived_seq of each held bead, in box order
var _loose_seqs: Array = []
var _arrivals: Array = []  # beads that are arriving, in start order
var _arrival_t := 0.0


func set_snapshot(data: Dictionary) -> void:
	_data = data
	if is_node_ready():
		_render()


func set_logical_height(h: int) -> void:
	_logical_height = h
	if is_node_ready():
		_render()


func _ready() -> void:
	set_process(false)
	_render()


func _process(delta: float) -> void:
	advance(delta)


## keys: arrived_seq of the new Threads. Beads in this block with those keys appear one after the other. Returns false when none is here.
## Reduced motion: nothing animates, the final state is already shown (true).
func play_arrival(keys: Array) -> bool:
	finish_arrival()
	var items: Array = []
	for pair in [[_held_beads, _held_seqs], [_loose_beads, _loose_seqs]]:
		var box: HBoxContainer = pair[0]
		for i in mini(box.get_child_count(), (pair[1] as Array).size()):
			if keys.has((pair[1] as Array)[i]):
				items.append(box.get_child(i))
	if items.is_empty():
		return false
	if StopMarkMotion.reduced:
		return true
	_arrivals = items
	_arrival_t = 0.0
	_apply_arrival()
	set_process(true)
	return true


## TEMPORARY (remove at S13 of V2-WEAVE-003): every bead of the block arrives again. For the debug console only.
func play_arrival_all() -> bool:
	return play_arrival(_held_seqs + _loose_seqs)


func is_arrival_busy() -> bool:
	return not _arrivals.is_empty()


## Moves the arrival forward by dt seconds; the last step ends it.
func advance(dt: float) -> void:
	if _arrivals.is_empty():
		set_process(false)
		return
	_arrival_t += dt
	if _arrival_t >= _TUNING.arrival_total(_arrivals.size()):
		finish_arrival()
	else:
		_apply_arrival()


func finish_arrival() -> void:
	for item in _arrivals:
		if is_instance_valid(item):
			(item as ThreadSlotItem).set_appear(1.0, 1.0)
	_arrivals = []
	set_process(false)


func _apply_arrival() -> void:
	for j in _arrivals.size():
		if is_instance_valid(_arrivals[j]):
			(_arrivals[j] as ThreadSlotItem).set_appear(_TUNING.arrival_progress(j, _arrival_t), _TUNING.moment_slot_open_from_scale)


func _render() -> void:
	var bead := _TUNING.bead_size("sanctum", _logical_height)
	_margin.add_theme_constant_override("margin_left", roundi(_TUNING.result_pad_x * bead))
	_margin.add_theme_constant_override("margin_right", roundi(_TUNING.result_pad_x * bead))
	_margin.add_theme_constant_override("margin_top", roundi(_TUNING.result_pad_y * bead))
	_margin.add_theme_constant_override("margin_bottom", roundi(_TUNING.result_pad_y * bead))
	_row.add_theme_constant_override("h_separation", roundi(_TUNING.result_group_gap * bead))
	_text_box.custom_minimum_size.x = _TUNING.result_text_min_width * bead
	for box in [_held_beads, _loose_beads]:
		box.add_theme_constant_override("separation", roundi(_TUNING.result_bead_gap * bead))

	var result_v: Variant = _data.get("last_threads_result", {})
	var result: Dictionary = result_v if result_v is Dictionary else {}
	var earned := int(result.get("earned_count", 0))
	var held := _array_of(result.get("entered_held", []))
	var loose := _array_of(result.get("entered_loose", []))
	_fill(_held_beads, held, ThreadSlotItem.STATE_HELD, bead)
	_fill(_loose_beads, loose, ThreadSlotItem.STATE_LOOSE, bead)
	_held_seqs = _seqs_of(held)
	_loose_seqs = _seqs_of(loose)
	_arrivals = _arrivals.filter(func(item: Variant) -> bool: return is_instance_valid(item) and (item as Node).get_parent() != null)
	_held_group.visible = not held.is_empty()
	_loose_group.visible = not loose.is_empty()
	_heading.text = TXT_NEW % earned if earned > 0 else TXT_NONE
	_heading.theme_type_variation = &"" if earned > 0 else &"SanctumMuted"
	_hint.visible = earned > 0 and str(result.get("decision", "none")) == "weave_one"
	_hint.text = TXT_HINT
	_totals.text = TXT_TOTALS % [int(_data.get("thread_count", 0)), int(_data.get("thread_held_count", 0)),
		int(_data.get("thread_cap", 0)), int(_data.get("thread_loose_count", 0))]


## Reuses bead nodes already in the box; frees extras. Extra beads are added from the scene, not built here.
func _fill(box: HBoxContainer, entries: Array, state: StringName, bead: int) -> void:
	while box.get_child_count() > entries.size():
		var extra := box.get_child(box.get_child_count() - 1)
		box.remove_child(extra)
		extra.queue_free()
	while box.get_child_count() < entries.size():
		box.add_child(_BEAD_SCENE.instantiate())
	for i in entries.size():
		var item := box.get_child(i) as ThreadSlotItem
		var entry: Variant = entries[i]
		var shown: StringName = state
		if state == ThreadSlotItem.STATE_LOOSE and entry is Dictionary and str(entry.get("step", "loose")) == "last_step":
			shown = ThreadSlotItem.STATE_LAST_STEP
		item.bind(entry if entry is Dictionary else {}, shown)
		item.set_bead_size(bead)


static func _seqs_of(entries: Array) -> Array:
	return entries.map(func(e: Variant) -> int: return int((e as Dictionary).get("arrived_seq", -1)) if e is Dictionary else -1)


static func _array_of(v: Variant) -> Array:
	return v if v is Array else []
