extends SceneTree
## Rasterisasi denah SVG vault ke PNG agar bisa dilihat. Pakai: --script res://tools/nv2/svg2png.gd -- <svg> <png> <lebar>
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var txt := FileAccess.get_file_as_string(a[0])
	var img := Image.new()
	var w := float(a[2])
	# skala dari lebar viewBox
	var re := RegEx.new()
	re.compile("viewBox=\"([0-9.\\-]+) ([0-9.\\-]+) ([0-9.\\-]+) ([0-9.\\-]+)\"")
	var m := re.search(txt)
	var vbw := float(m.get_string(3)) if m else 1000.0
	var err := img.load_svg_from_string(txt, w / vbw)
	print("err=", err, " ", img.get_size())
	img.save_png(a[1])
	quit()
