extends SceneTree
# Colour check for the 30 Thread cells (mid colour of each virtue x tier). Prints pairs under 10 dE00 in normal vision,
# deuteranopia and protanopia, and the minimum for each. Informs only: marks are dropped (D-41b).
# Run: godot --headless --path . --script res://tools/ThreadPaletteSheet.gd

const LIMIT := 10.0
# Machado 2009, severity 1.0, applied in linear RGB.
const DEUT := [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]]
const PROT := [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]]


func _init() -> void:
	var pal: ThreadPalette = load("res://assets/ui/thread/thread_palette.tres")
	var names: Array = []
	var cols: Array = []
	for v in pal.virtues:
		for t in pal.tiers:
			names.append("%s/%s" % [v, t])
			cols.append(pal.ramp_for(v, t)["mid"])
	for mode in ["normal", "deuteranopia", "protanopia"]:
		var labs: Array = []
		for c in cols:
			labs.append(_lab(c if mode == "normal" else _sim(c, DEUT if mode == "deuteranopia" else PROT)))
		var low := 999.0
		var under := 0
		for i in cols.size():
			for j in range(i + 1, cols.size()):
				var d := _de00(labs[i], labs[j])
				low = minf(low, d)
				if d < LIMIT:
					under += 1
					print("%s  %.1f  %s  %s" % [mode, d, names[i], names[j]])
		print("%s: pairs under %.0f = %d, minimum dE00 = %.2f" % [mode, LIMIT, under, low])
	quit()


func _sim(c: Color, m: Array) -> Color:
	var l := c.srgb_to_linear()
	var r := clampf(m[0][0] * l.r + m[0][1] * l.g + m[0][2] * l.b, 0.0, 1.0)
	var g := clampf(m[1][0] * l.r + m[1][1] * l.g + m[1][2] * l.b, 0.0, 1.0)
	var b := clampf(m[2][0] * l.r + m[2][1] * l.g + m[2][2] * l.b, 0.0, 1.0)
	return Color(r, g, b).linear_to_srgb()


func _lab(c: Color) -> Array:
	var l := c.srgb_to_linear()
	var x := (0.4124564 * l.r + 0.3575761 * l.g + 0.1804375 * l.b) / 0.95047
	var y := 0.2126729 * l.r + 0.7151522 * l.g + 0.0721750 * l.b
	var z := (0.0193339 * l.r + 0.1191920 * l.g + 0.9503041 * l.b) / 1.08883
	var fx := _f(x)
	var fy := _f(y)
	var fz := _f(z)
	return [116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz)]


func _f(t: float) -> float:
	return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0


# CIEDE2000 (Sharma 2005).
func _de00(a: Array, b: Array) -> float:
	var c1 := sqrt(a[1] * a[1] + a[2] * a[2])
	var c2 := sqrt(b[1] * b[1] + b[2] * b[2])
	var cm := (c1 + c2) / 2.0
	var g := 0.5 * (1.0 - sqrt(pow(cm, 7.0) / (pow(cm, 7.0) + pow(25.0, 7.0))))
	var a1: float = (1.0 + g) * a[1]
	var a2: float = (1.0 + g) * b[1]
	var cp1 := sqrt(a1 * a1 + a[2] * a[2])
	var cp2 := sqrt(a2 * a2 + b[2] * b[2])
	var h1 := fposmod(rad_to_deg(atan2(a[2], a1)), 360.0) if cp1 > 0.0 else 0.0
	var h2 := fposmod(rad_to_deg(atan2(b[2], a2)), 360.0) if cp2 > 0.0 else 0.0
	var dl: float = b[0] - a[0]
	var dc := cp2 - cp1
	var dh := h2 - h1
	if cp1 * cp2 == 0.0:
		dh = 0.0
	elif dh > 180.0:
		dh -= 360.0
	elif dh < -180.0:
		dh += 360.0
	var dhh := 2.0 * sqrt(cp1 * cp2) * sin(deg_to_rad(dh / 2.0))
	var lp: float = (a[0] + b[0]) / 2.0
	var cp := (cp1 + cp2) / 2.0
	var hp := h1 + h2
	if cp1 * cp2 != 0.0:
		if absf(h1 - h2) > 180.0:
			hp += 360.0 if hp < 360.0 else -360.0
		hp /= 2.0
	var t := 1.0 - 0.17 * cos(deg_to_rad(hp - 30.0)) + 0.24 * cos(deg_to_rad(2.0 * hp)) + 0.32 * cos(deg_to_rad(3.0 * hp + 6.0)) - 0.20 * cos(deg_to_rad(4.0 * hp - 63.0))
	var sl := 1.0 + 0.015 * pow(lp - 50.0, 2.0) / sqrt(20.0 + pow(lp - 50.0, 2.0))
	var sc := 1.0 + 0.045 * cp
	var sh := 1.0 + 0.015 * cp * t
	var rt := -2.0 * sqrt(pow(cp, 7.0) / (pow(cp, 7.0) + pow(25.0, 7.0))) * sin(deg_to_rad(60.0 * exp(-pow((hp - 275.0) / 25.0, 2.0))))
	return sqrt(pow(dl / sl, 2.0) + pow(dc / sc, 2.0) + pow(dhh / sh, 2.0) + rt * (dc / sc) * (dhh / sh))
