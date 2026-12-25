extends SceneTree
## Melihat peta kampanye V3 dengan kamera terbang bebas, tanpa musuh dan tanpa menyentuh simpanan.
##   godot --path . --script res://tools/nv3/lihat_peta3.gd            WASD terbang, Q/E turun-naik, Shift cepat, 1-5 pindah, Esc keluar
##   godot --path . --resolution 1600x1000 --script res://tools/nv3/lihat_peta3.gd -- foto <folder>     denah tiap sayap dari atas
const PETA := "res://scenes/levels/nadir_v2/v3/stasiun_nadir.tscn"
const TITIK := [["Sayap Hunian", "H01"], ["Kantin", "H03"], ["Sayap Karantina", "R01"], ["Dek Mesin", "M02"], ["Sarang Induk", "M06"]]
const Kamera := preload("res://scripts/nv2/world/kamera_bebas.gd")
var kam: Node3D
var ruang := {}
var _tekan := {}


func _initialize() -> void:
	_mulai.call_deferred()


func _mulai() -> void:
	for w: String in K3Denah.SAYAP:
		for r: Array in K3Denah.SAYAP[w]:
			ruang[r[0]] = Vector3(r[2] + r[4] / 2.0, K3Denah.Y[w] + 1.7, r[3] + r[5] / 2.0)
	var peta: Node3D = (load(PETA) as PackedScene).instantiate()
	root.add_child(peta)
	root.use_occlusion_culling = false                 # kamera bisa menembus dinding: penghalang pandang membuang lantai yang sebenarnya ada
	var arg := OS.get_cmdline_user_args()
	if arg.size() > 1 and arg[0] == "foto":
		await _denah(arg[1])
		quit()
		return
	root.title = "NEREVOID - peta V3"
	kam = Kamera.new()
	root.add_child(kam)
	var senter := OmniLight3D.new()
	senter.omni_range = 9.0
	senter.light_energy = 0.7
	kam.add_child(senter)
	kam.keluar.connect(quit)
	var lapis := CanvasLayer.new()
	var teks := Label.new()
	teks.text = "WASD terbang   Q/E turun/naik   Shift cepat   Esc keluar\n"
	for i in TITIK.size():
		teks.text += "%d %s   " % [i + 1, TITIK[i][0]]
	teks.position = Vector2(20, 16)
	teks.add_theme_font_size_override("font_size", 20)
	teks.add_theme_constant_override("outline_size", 6)
	teks.add_theme_color_override("font_outline_color", Color.BLACK)
	lapis.add_child(teks)
	root.add_child(lapis)
	kam.global_position = ruang["H01"]


func _process(_dt: float) -> bool:
	if kam != null:
		for i in TITIK.size():
			var t := Input.is_key_pressed(KEY_1 + i)
			if t and not _tekan.get(i, false):
				kam.global_position = ruang[TITIK[i][1]]
			_tekan[i] = t
	return false


func _denah(folder: String) -> void:
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.near = 0.02
	c.far = 7.0
	root.add_child(c)
	c.current = true
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-70, 30, 0)
	l.light_energy = 1.6
	root.add_child(l)
	for w: String in K3Denah.SAYAP:
		var b := Rect2()
		for r: Array in K3Denah.SAYAP[w]:
			var q := Rect2(r[2], r[3], r[4], r[5])
			b = q if b.size == Vector2.ZERO else b.merge(q)
		c.global_position = Vector3(b.get_center().x, K3Denah.Y[w] + 2.75, b.get_center().y)
		c.rotation_degrees = Vector3(-90, 0, 0)
		c.size = maxf(b.size.y, b.size.x / 1.6) + 2.0
		for i in 60:
			await process_frame
		root.get_texture().get_image().save_jpg(folder + "/denah_" + w + ".jpg", 0.92)
