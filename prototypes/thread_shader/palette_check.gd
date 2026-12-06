extends SceneTree
# Spike. Loads the palette .tres and checks all 30 cells against the preview-page JSON (hex round trip).

func _init() -> void:
	var pal: Resource = load("res://prototypes/thread_shader/thread_palette_round2.tres")
	var src: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://prototypes/thread_shader/tools/round2_palette_from_preview.json"))
	var bad := 0
	var n := 0
	for v in pal.virtues:
		for t in pal.tiers:
			var r: PackedColorArray = pal.ramp(v, t)
			for i in 3:
				n += 1
				if r[i].to_html(false).to_upper() != String(src["new"][v][t][i]).trim_prefix("#").to_upper():
					bad += 1
					print("MISMATCH ", v, "/", t, " ", i, " ", r[i].to_html(false), " vs ", src["new"][v][t][i])
	print("PALETTE cells=", pal.virtues.size() * pal.tiers.size(), " colours_checked=", n, " mismatches=", bad, " rows(3,", pal.virtues.size() * pal.tiers.size(), ") tex=", pal.make_palette_texture().get_size())
	quit()
