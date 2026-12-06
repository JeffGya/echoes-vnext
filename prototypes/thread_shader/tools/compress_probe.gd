extends SceneTree
# Spike. Compresses every art PNG (with mipmaps) in each GPU format, decompresses, writes mip 0 as PNG.
# Run: godot --headless --path <root> --script res://prototypes/thread_shader/tools/compress_probe.gd -- <out_dir>
const FORMATS := {
	"s3tc": [Image.COMPRESS_S3TC, Image.ASTC_FORMAT_4x4],
	"etc2": [Image.COMPRESS_ETC2, Image.ASTC_FORMAT_4x4],
	"bptc": [Image.COMPRESS_BPTC, Image.ASTC_FORMAT_4x4],
	"astc4": [Image.COMPRESS_ASTC, Image.ASTC_FORMAT_4x4],
	"astc8": [Image.COMPRESS_ASTC, Image.ASTC_FORMAT_8x8],
}

func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var dir := "res://prototypes/thread_shader/art/"
	var names: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".png"):
			names.append(f)
	names.sort()
	var raw_total := 0
	var totals := {}
	for n in names:
		var base := Image.load_from_file(dir + n)
		base.convert(Image.FORMAT_RGBA8)
		var m: Image = base.duplicate()
		m.generate_mipmaps()
		raw_total += m.get_data_size()
		for k in FORMATS:
			var img: Image = base.duplicate()
			img.generate_mipmaps()
			var t0 := Time.get_ticks_msec()
			img.compress(FORMATS[k][0], Image.COMPRESS_SOURCE_GENERIC, FORMATS[k][1])
			totals[k] = totals.get(k, 0) + img.get_data_size()
			var derr := img.decompress()
			if derr != OK or img.is_compressed():
				print("DECOMPRESS_FAIL ", k, " ", n, " err=", derr, " fmt=", img.get_format(), " size=", base.get_size())
				continue
			img.convert(Image.FORMAT_RGBA8)
			var mip0: Image = img.get_region(Rect2i(0, 0, base.get_width(), base.get_height()))
			DirAccess.make_dir_recursive_absolute(out + "/" + k)
			mip0.save_png(out + "/" + k + "/" + n)
	print("SIZES rgba8+mips=", raw_total, " ", totals)
	quit()
