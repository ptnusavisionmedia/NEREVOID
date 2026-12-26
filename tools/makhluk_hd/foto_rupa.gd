# Lembar periksa rupa makhluk di Godot. Dua sumber: proyek (res://) atau folder kerja (tanpa impor).
# godot --path . --resolution 480x600 --script res://tools/makhluk_hd/foto_rupa.gd -- <folder keluaran> <nama,nama> [mode=lembar|strip:klip|dekat] [kerja=folder] [terang=1]
extends SceneTree

const DIR := "res://assets/nadir/models/makhluk/"
var kel := ""
var kerja := ""
var terang := false
var dunia: Node3D
var kam: Camera3D
var senter: SpotLight3D


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	kel = a[0]
	var mode := "lembar"
	for x in a.slice(2):
		if x.begins_with("mode="):
			mode = x.substr(5)
		if x.begins_with("kerja="):
			kerja = x.substr(6)
		if x == "terang=1":
			terang = true
	DirAccess.make_dir_recursive_absolute(kel)
	_jalan(a[1].split(","), mode)


func _tx(p: String) -> ImageTexture:
	var im := Image.load_from_file(p)
	if im.get_width() > 1024:
		im.resize(im.get_width() / 2, im.get_height() / 2, Image.INTERPOLATE_LANCZOS)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


func _muat(nama: String) -> Node3D:
	if kerja == "":
		return (load(DIR + nama + ".glb") as PackedScene).instantiate()
	var d := GLTFDocument.new()
	var s := GLTFState.new()
	d.append_from_file(kerja + "/glb/" + nama + ".glb", s)
	var n := d.generate_scene(s, 60)
	var b := StandardMaterial3D.new()
	b.albedo_texture = _tx(kerja + "/tex/" + nama + "_a.png")
	var o := _tx(kerja + "/tex/" + nama + "_o.png")
	b.metallic = 1.0
	b.metallic_texture = o
	b.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	b.roughness_texture = o
	b.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	b.normal_enabled = true
	b.normal_texture = _tx(kerja + "/tex/" + nama + "_n.png")
	b.emission_enabled = true
	b.emission_texture = _tx(kerja + "/tex/" + nama + "_e.png")
	b.emission_energy_multiplier = 1.4
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.mesh.surface_set_material(0, b)
		if m.mesh.get_surface_count() > 1:
			var c: StandardMaterial3D
			if nama == "induk":
				c = b.duplicate()
				c.emission_energy_multiplier = 2.2
			else:
				c = _mata(nama)
			m.mesh.surface_set_material(1, c)
	return n


## bahan mata sementara; yang dipakai game dibuat bahan_rupa.gd
func _mata(nama: String) -> StandardMaterial3D:
	return load("res://bahan_rupa.gd").mata(nama) if ResourceLoader.exists("res://bahan_rupa.gd") else load("res://tools/makhluk_hd/bahan_rupa.gd").mata(nama)


func _omni(p: Vector3, w: Color, e: float, r: float) -> void:
	var o := OmniLight3D.new()
	o.position = p
	o.light_color = w
	o.light_energy = e
	o.omni_range = r
	o.shadow_enabled = true
	dunia.add_child(o)


func _ruang(H: float) -> void:
	dunia = Node3D.new()
	root.add_child(dunia)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.028, 0.032) if not terang else Color(0.2, 0.22, 0.24)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.36, 0.46, 0.5)
	e.ambient_light_energy = 0.3 if not terang else 1.0
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = e
	dunia.add_child(we)
	var bh := StandardMaterial3D.new()
	bh.albedo_color = Color(0.2, 0.22, 0.22)
	bh.roughness = 0.6
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(H * 24, 0.2, H * 24)
	mi.mesh = b
	mi.material_override = bh
	mi.position.y = -0.1
	dunia.add_child(mi)
	var k := 1.0 if not terang else 1.6
	_omni(Vector3(-1.4, 1.7, -1.0) * H, Color(1.0, 0.78, 0.52), 2.2 * k, H * 5)
	_omni(Vector3(1.6, 1.5, 1.1) * H, Color(0.35, 0.8, 0.9), 2.8 * k, H * 5)
	kam = Camera3D.new()
	kam.fov = 34
	dunia.add_child(kam)
	senter = SpotLight3D.new()
	senter.light_color = Color(1, 0.95, 0.86)
	senter.light_energy = 2.2 * k
	senter.spot_range = H * 8
	senter.spot_angle = 24
	senter.shadow_enabled = true
	kam.add_child(senter)
	senter.position = Vector3(0.18, -0.15, 0)


func _ambil(az: float, el: float, pusat: Vector3, jauh: float) -> Image:
	var a := deg_to_rad(az)
	var e := deg_to_rad(el)
	kam.look_at_from_position(pusat + Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e)) * jauh, pusat)
	kam.current = true
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _susun(im: Array, kol: int, berkas: String) -> void:
	var w: int = im[0].get_width()
	var h: int = im[0].get_height()
	var k := Image.create(w * kol, h * ceili(float(im.size()) / kol), false, im[0].get_format())
	for i in im.size():
		k.blit_rect(im[i], Rect2i(0, 0, w, h), Vector2i(i % kol * w, i / kol * h))
	k.save_jpg(kel.path_join(berkas), 0.9)
	print("FOTO ", berkas)


func _pose(ap: AnimationPlayer, k: String, f: float) -> void:
	ap.play(k)
	ap.seek(ap.get_animation(k).length * f, true)
	ap.pause()


func _jalan(nama_: PackedStringArray, mode: String) -> void:
	await process_frame
	var lap: Dictionary = {}
	for nama in nama_:
		var n := _muat(nama)
		_uk(n)
		var H: float = {"awak_a": 1.75, "awak_b": 1.75, "awak_c": 1.75, "selam_berat": 2.0, "pemburu": 2.35, "anakan": 0.5, "induk": 4.5, "perayap": 1.8, "pendengar": 1.9, "penyelam": 1.0, "penghantam": 2.3}[nama]
		var lebar: float = {"anakan": 1.9, "penyelam": 2.6, "induk": 1.25}.get(nama, 1.0)
		_ruang(H)
		dunia.add_child(n)
		var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
		if kerja != "":
			var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(kerja + "/laporan/" + nama + ".json"))
			lap = j["klip"]
		var c := Vector3(0, H * 0.5, 0)
		var J := H * 1.95 * lebar
		var im := []
		if mode == "lembar":
			for v: Array in [[0, 4, "diam", 0.1], [35, 8, "diam", 0.1], [90, 4, "diam", 0.1], [180, 8, "diam", 0.1]]:
				_pose(ap, v[2], v[3])
				im.append(await _ambil(v[0], v[1], c, J))
			var s1 := "serang" if ap.has_animation("serang") else "hantam"
			var s2 := "serang2" if ap.has_animation("serang2") else "sapu"
			var k1: float = lap[s1]["kena"] if lap.has(s1) else 0.46
			var k2: float = lap[s2]["kena"] if lap.has(s2) else 0.45
			for v: Array in [[30, 6, s1, k1 * 0.75], [30, 6, s1, k1 + 0.03], [-35, 6, s2, k2 + 0.03], [20, 4, "teriak", 0.45]] + ([[35, 6, "ancang", 1.0], [35, 6, "terjang", 0.3], [35, 10, "limbung", 0.3], [35, 25, "mati", 1.0]] if ap.has_animation("ancang") else []):
				_pose(ap, v[2], v[3])
				im.append(await _ambil(v[0], v[1], c, J * 1.12))
			for g: String in ["jalan", "lari"]:
				if not ap.has_animation(g):
					continue
				for i in 4:
					_pose(ap, g, i / 4.0)
					im.append(await _ambil(90, 3, c, J * 1.05))
			_susun(im, 4, "LEMBAR_%s.jpg" % nama)
		elif mode == "dekat":
			_pose(ap, "diam", 0.1)
			var kp := Vector3(0, H * 0.86, -H * 0.1)
			var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
			var b := sk.find_bone("kepala")
			if b >= 0:
				kp = sk.global_transform * sk.get_bone_global_pose(b).origin
			lebar = {"anakan": 1.9, "penyelam": 2.0, "induk": 1.4, "pendengar": 1.4, "pemburu": 1.4}.get(nama, 1.9)
			for v: Array in [[0, 0], [40, 4], [90, 0], [150, 10]]:
				im.append(await _ambil(v[0], v[1], kp, H * 0.62 * lebar))
			_pose(ap, "teriak", 0.45)
			kp = sk.global_transform * sk.get_bone_global_pose(b).origin
			im.append(await _ambil(15, 0, kp, H * 0.62 * lebar))
			im.append(await _ambil(-60, 0, kp, H * 0.62 * lebar))
			_susun(im, 3, "DEKAT_%s.jpg" % nama)
		else:
			for k in mode.substr(6).split("+"):
				if not ap.has_animation(k):
					continue
				for i in 8:
					_pose(ap, k, i / (8.0 if k in ["diam", "jalan", "lari", "terjang"] else 7.0))
					im.append(await _ambil(65, 6, c, J * 1.3))
			_susun(im, 8, "STRIP_%s_%s.jpg" % [nama, mode.substr(6).replace("+", "_")])
		dunia.free()
	quit()


func _uk(n: Node3D) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 3.0
