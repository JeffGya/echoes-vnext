extends CanvasLayer
class_name PerfReadout

# TEMPORARY (remove at S13 of V2-WEAVE-003): frame-time readout for the phone test (S11).
# Shows fps, average and worst frame time over the last window, and draw calls. Console: perf on | off | reset.

const WINDOW_FRAMES := 120
const SPIKE_MS := 33.4

@onready var _label: Label = %ReadoutLabel

var _times: Array[float] = []
var _worst_ever := 0.0
var _spikes := 0
var _frames := 0


func _ready() -> void:
	visible = false
	set_process(false)


func set_on(on: bool) -> void:
	visible = on
	set_process(on)
	if on:
		reset()


func reset() -> void:
	_times.clear()
	_worst_ever = 0.0
	_spikes = 0
	_frames = 0


func _process(delta: float) -> void:
	var ms := delta * 1000.0
	_times.append(ms)
	if _times.size() > WINDOW_FRAMES:
		_times.pop_front()
	_frames += 1
	_worst_ever = maxf(_worst_ever, ms)
	if ms > SPIKE_MS:
		_spikes += 1
	if _frames % 15 != 0:
		return
	var sum := 0.0
	var worst := 0.0
	for t in _times:
		sum += t
		worst = maxf(worst, t)
	var avg := sum / float(_times.size())
	var win := get_viewport().get_visible_rect().size
	_label.text = "fps %d | avg %.1f ms | worst(120) %.1f ms\nworst ever %.1f ms | frames over %.0f ms: %d of %d\ndraw calls %d | view %dx%d" % [
		roundi(1000.0 / maxf(avg, 0.001)), avg, worst, _worst_ever, SPIKE_MS, _spikes, _frames,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(win.x), int(win.y)]
