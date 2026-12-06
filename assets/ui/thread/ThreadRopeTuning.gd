class_name ThreadRopeTuning
extends Resource
# Rope feel (D-26) and relative bead sizes (D-40) as data. Edit thread_rope_tuning.tres only.

@export_group("Rope motion (D-26). Forces scale by segment_length / ref_pitch")
@export var gravity: float
@export var damping: float
@export var iters: int
@export var bend: float
@export var mass: float
@export var spring: float
@export var tap: float
@export var settle: float
@export var stepout: float

@export_group("Rope feel, prototype values (D-26)")
@export var ref_pitch: float  # the prototype builds the rope at pitch 36 units; forces scale by segment_length / ref_pitch
@export var sway_base: float
@export var sway_peak: float
@export var sway_width: float  # bell width in segments
@export var drag_max_reach_segments: float
@export var drag_damping_ratio: float
@export var tug_stiffness: float
@export var tug_damping_ratio: float
@export var settle_start_fraction: float
@export var settle_extra_damping: float
@export var settle_rest_pull: float
@export var sleep_speed: float
@export var sleep_still_steps: int
@export var sleep_min_awake: float

@export_group("Rope input and reduced motion (working values, for Jeff to tune)")
@export var tap_slop_px: float  # pointer travel under this on the tassel is a tap, over it a drag
@export var tap_sway_scale: float  # times the tap value; negative sways toward the left, into the screen
@export var shiver_scale: float  # forgiveness shiver strength, share of a tap
@export var reduced_nudge_seconds: float  # D-28: the short nudge that confirms a tap
@export var reduced_nudge_share: float  # nudge distance, share of bead size
@export var tilt_share: float  # share of the local rope angle a bead takes; 0 keeps beads upright
@export var tilt_max_deg: float  # a bead never tilts more than this
@export var tassel_tilt_share: float  # share of the rope angle at the last node the tassel takes; below tilt_share so it turns less than the beads
@export var tassel_tilt_max_deg: float  # the tassel never tilts more than this; it pivots at the knot

@export_group("Node mass, per kind of node (prototype TM)")
@export var mass_ready: float
@export var mass_empty: float
@export var mass_loose: float  # also "undone"
@export var mass_tassel: float

@export_group("Bead size, share of logical height (D-40)")
@export var sanctum_share: float
@export var sanctum_floor: int
@export var sanctum_cap: int
@export var sanctum_loose_max: int  # D-19: loose balls drawn before the +N chip; D-48: the height can lower it
@export var sanctum_bottom_margin: int  # D-48: free space kept between the string and the bottom inset
@export var weave_share: float
@export var weave_floor: int
@export var weave_cap: int

@export_group("Rope lane (D-53): one rope at the right edge of both screens")
@export var pin_top_share: float  # Weave: the pin top sits this share of the logical height below the screen top
@export var pin_top_floor: int
@export var pin_top_cap: int

@export_group("Pitch, share of bead size")
@export var pitch_held: float
@export var pitch_sanctum_loose: float
@export var pitch_weave_floor: float  # Weave: a pitch never goes under this (a 48 unit target plus the 8 unit gap)

@export_group("String layout, shares of bead size (M3 geom)")
@export var layout_pad_share: float
@export var layout_pad_min: int
@export var layout_top: float
@export var layout_first_slot: float
@export var layout_half_bubble: float
@export var layout_loose_gap: float
@export var layout_loose_half: float
@export var layout_chip_gap: float
@export var layout_chip_height: float
@export var layout_chip_height_min: int
@export var layout_chip_width: float
@export var layout_chip_width_min: int
@export var layout_knot_gap: float
@export var layout_tassel_width: float

@export_group("Thread block (shares of bead size unless stated)")
@export var bubble_width_share: float
@export var rope_art_width: float  # px of the rope art across its width, in the 320 px art
@export var chip_font: float
@export var chip_font_min: int
@export var chip_margin: float
@export var chip_margin_min: int
@export var chip_corner: float  # share of chip height
@export var tassel_attach: float
@export var pin_radius: float
@export var pin_radius_min: int
@export var pin_overlap_share: float  # Sanctum: share of the pin diameter that sinks into the card above (the pin draws over the card edge)
@export var string_gap_share: float  # gap between the string lane and the panel beside it
@export var string_gap_min: int

@export_group("Weave name tag and selection ring")
@export var tag_width_share: float  # share of the logical height
@export var tag_width_floor: float
@export var tag_width_cap: float
@export var tag_stepout_room: float  # share of bead size kept free left of the rope for the step-out
@export var tag_gap: float  # px between the tag and that free room
@export var ring_scale: float  # selection ring size, share of the bubble size

@export_group("Realm Select result block (shares of bead size)")
@export var result_group_gap: float
@export var result_bead_gap: float
@export var result_text_min_width: float
@export var result_pad_x: float
@export var result_pad_y: float

@export_group("Sanctum to Weave zoom (D-28, D-51)")
@export var zoom_delay_seconds: float  # tap sway before the zoom starts
@export var zoom_seconds: float
@export var zoom_reveal_share: float  # the balls and tassel the Sanctum hides fade in over this share of the zoom
@export var zoom_swap_timeout_seconds: float  # no new screen by then: the zoom is dropped, the route stays
@export var zoom_sanctum_fade_share: float  # the Sanctum cards fade out over this first share of the eased zoom (D-54)
@export var zoom_weave_fade_share: float  # the Weave card fades in over this last share; the two shares must not overlap
@export var zoom_ghost_alpha: float  # a card above this alpha counts as seen; the tests use it to find ghosting

@export_group("Moments (D-55)")
@export var moment_start_delay_seconds: float  # pause before the first step
@export var moment_gap_seconds: float  # pause between steps
@export var moment_glide_seconds: float  # rows glide to the new layout
@export var moment_promote_crossfade_seconds: float  # loose picture to ready picture (D-16)
@export var moment_slot_open_seconds: float  # a new empty bubble opens
@export var moment_slot_open_from_scale: float  # start scale of an opening bubble or arriving ball
@export var moment_arrival_seconds: float  # one arriving ball appears
@export var moment_arrival_stagger_seconds: float  # start gap between arriving balls
@export var moment_arrival_stagger_max: int  # balls beyond this share the last start
@export var moment_unravel_fade_seconds: float  # an unravelled ball fades out
@export var moment_forgive_tighten_seconds: float  # coming-undone picture to loose picture
@export var moment_forgive_shiver_delay_seconds: float  # shiver starts this long after the tighten starts
@export var moment_tag_fade_seconds: float  # the notice tag fades in
@export var moment_shiver_promote: float  # rope sway strength, share of a tap
@export var moment_shiver_cap: float  # rope sway strength, share of a tap
@export var moment_shiver_arrival: float  # rope sway strength, share of a tap
@export var moment_shiver_unravel: float  # rope sway strength, share of a tap
@export var moment_events_max: int  # event moments animated in one plan; the rest are silent
@export var moment_tag_min_gap: int  # floor of the clear space between the notice tag and a card above it
@export var moment_tag_min_gap_share: float  # that gap as a share of the logical height
@export var moment_tag_min_gap_cap: int

@export_group("Other")
@export var tassel_scale: float
@export var hit_strip_min: int


## Ease in and out, cubic. t is clamped to 0..1.
func zoom_ease(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3.0) / 2.0


## Sanctum card alpha at Weave share w (0 Sanctum, 1 Weave): 1 at w = 0, 0 once w reaches the first share.
func zoom_sanctum_alpha(w: float) -> float:
	return 1.0 - clampf(w / maxf(zoom_sanctum_fade_share, 0.001), 0.0, 1.0)


## Weave card alpha at Weave share w: 0 until the last share starts, 1 at w = 1.
func zoom_weave_alpha(w: float) -> float:
	var share := maxf(zoom_weave_fade_share, 0.001)
	return clampf((w - (1.0 - share)) / share, 0.0, 1.0)


## Progress 0..1 of arriving item j (0-based) at time t. Items past the stagger limit start with the last staggered one.
func arrival_progress(j: int, t: float) -> float:
	var start := moment_arrival_stagger_seconds * float(mini(j, maxi(moment_arrival_stagger_max, 1) - 1))
	if moment_arrival_seconds <= 0.0:
		return 1.0 if t >= start else 0.0
	return clampf((t - start) / moment_arrival_seconds, 0.0, 1.0)


## Time for `count` arriving items to finish.
func arrival_total(count: int) -> float:
	if count <= 0:
		return 0.0
	return moment_arrival_seconds + moment_arrival_stagger_seconds * float(mini(count, maxi(moment_arrival_stagger_max, 1)) - 1)


## The least clear space between the Sanctum notice tag and any card above it.
func tag_min_gap(logical_height: int) -> float:
	return float(clampi(roundi(moment_tag_min_gap_share * float(logical_height)), moment_tag_min_gap, moment_tag_min_gap_cap))


## mode: "sanctum" or "weave". Pure; rounds to whole pixels.
func bead_size(mode: String, logical_height: int) -> int:
	var h := float(logical_height)
	match mode:
		"sanctum":
			return clampi(roundi(h * sanctum_share), sanctum_floor, sanctum_cap)
		"weave":
			return clampi(roundi(h * weave_share), weave_floor, weave_cap)
	push_error("ThreadRopeTuning: unknown mode '%s'" % mode)
	return sanctum_floor


## Weave name tag width.
func weave_tag_width(logical_height: int) -> float:
	return clampf(roundf(tag_width_share * float(logical_height)), tag_width_floor, tag_width_cap)


## Weave: distance from the screen top to the pin top. The Sanctum pin moves here during the zoom.
func weave_pin_top(logical_height: int) -> int:
	return clampi(roundi(pin_top_share * float(logical_height)), pin_top_floor, pin_top_cap)


## Width of the string lane for a bead size.
func lane_width(bead: int) -> int:
	var pad := maxi(layout_pad_min, roundi(layout_pad_share * float(bead)))
	return maxi(hit_strip_min, roundi(bubble_width_share * float(bead) + 2.0 * pad))


## The lane both screens keep free at the right edge. It is the Weave lane: the rope centre is the same on Sanctum and Weave.
func edge_lane_width(logical_height: int) -> int:
	return lane_width(bead_size("weave", logical_height))


## Distance between bead centres along the rope. kind: "held", "weave_held", "sanctum_loose" or "weave_loose".
func pitch(kind: String, bead: int) -> float:
	match kind:
		"held":
			return pitch_held * bead
		"weave_held":
			return maxf(pitch_held * bead, pitch_weave_floor)
		"sanctum_loose":
			return pitch_sanctum_loose * bead
		"weave_loose":
			return maxf(pitch_sanctum_loose * bead, pitch_weave_floor)
	push_error("ThreadRopeTuning: unknown pitch kind '%s'" % kind)
	return float(bead)


## One mass per node kind, in order. Kinds: "pin" (1.0, never used by RopeSim), "ready", "empty", "loose", "undone", "tassel".
func node_masses(kinds: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in kinds:
		match str(k):
			"pin":
				out.append(1.0)
			"ready":
				out.append(mass_ready)
			"empty":
				out.append(mass_empty)
			"loose", "undone":
				out.append(mass_loose)
			"tassel":
				out.append(mass_tassel)
			_:
				push_error("ThreadRopeTuning: unknown node kind '%s'" % str(k))
				out.append(1.0)
	return out


## Every key RopeSim.configure() reads, from the resource.
func rope_params() -> Dictionary:
	var keys := ["gravity", "damping", "iters", "bend", "mass", "spring", "tap", "settle", "stepout", "ref_pitch", "sway_base",
		"sway_peak", "sway_width", "drag_max_reach_segments", "drag_damping_ratio", "tug_stiffness", "tug_damping_ratio",
		"settle_start_fraction", "settle_extra_damping", "settle_rest_pull", "sleep_speed", "sleep_still_steps", "sleep_min_awake"]
	var out := {}
	for k in keys:
		out[k] = get(k)
	return out
