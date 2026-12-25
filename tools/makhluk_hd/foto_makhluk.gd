# Tangkapan layar makhluk di Godot dengan cahaya redup dan pose berjalan (jendela nyata).
# godot --path . --resolution 1280x720 --script res://tools/makhluk_hd/foto_makhluk.gd -- <folder keluaran>
extends SceneTree

const DIR := "res://assets/nadir/models/makhluk/"
const JALAN := {"pahaL": Vector3(28, 0, 0), "betisL": Vector3(-16, 0, 0), "pahaR": Vector3(-20, 0, 0), "betisR": Vector3(-26, 0, 0),
	"lenganL": Vector3(-14, 0, -4), "hastaL": Vector3(16, 0, 0), "lenganR": Vector3(48, 0, 4), "hastaR": Vector3(24, 0, 0), "badan": Vector3(-6, 5, 0), "kepala": Vector3(6, -6, 5)}
var dunia: Node3D
var kam: Camera3D
var kel: String


func _initialize() -> void:
	kel = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(kel)
	_jalan()


func _makhluk(nama: String, pos: Vector3, yaw: float, pose: Dictionary) -> Node3D:
	var m := (load(DIR + nama + ".glb") as PackedScene).instantiate() as Node3D
	dunia.add_child(m)
	m.position = pos
	m.rotation_degrees.y = yaw
	for k: String in pose:
		var n := m.find_child(k, true, false) as Node3D
		if n != null:
			n.rotation_degrees = pose[k]
	return m


func _lampu(pos: Vector3, warna: Color, energi: float, jarak: float) -> void:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_color = warna
	o.light_energy = energi
	o.omni_range = jarak
	o.shadow_enabled = true
	dunia.add_child(o)


func _ruang(uk: float, t: float) -> void:
	dunia = Node3D.new()
	root.add_child(dunia)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.01, 0.014, 0.016)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.32, 0.42, 0.45)
	e.ambient_light_energy = 0.16
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.fog_enabled = true
	e.fog_light_color = Color(0.03, 0.05, 0.055)
	e.fog_density = 0.02
	we.environment = e
	dunia.add_child(we)
	var bh := StandardMaterial3D.new()
	bh.albedo_color = Color(0.16, 0.18, 0.18)
	bh.roughness = 0.45
	for d: Array in [[Vector3(uk, 0.2, uk), Vector3(0, -0.1, 0)], [Vector3(uk, t, 0.2), Vector3(0, t / 2, uk * 0.32)]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = d[0]
		mi.mesh = b
		mi.material_override = bh
		mi.position = d[1]
		dunia.add_child(mi)
	kam = Camera3D.new()
	kam.fov = 60
	dunia.add_child(kam)


func _jepret(nama: String, dari: Vector3, ke: Vector3, senter := 0.0) -> void:
	kam.look_at_from_position(dari, ke)
	kam.current = true
	var s: SpotLight3D = null
	if senter > 0.0:
		s = SpotLight3D.new()
		s.light_color = Color(1, 0.95, 0.86)
		s.light_energy = senter
		s.spot_range = 16
		s.spot_angle = 26
		s.shadow_enabled = true
		kam.add_child(s)
		s.position = Vector3(0.15, -0.12, 0)
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(kel.path_join(nama + ".jpg"), 0.92)
	print("FOTO ", nama)
	if s != null:
		s.free()


func _jalan() -> void:
	await process_frame
	_ruang(14, 4)
	_lampu(Vector3(-2.2, 2.9, -1.2), Color(1.0, 0.72, 0.42), 1.5, 7)
	_lampu(Vector3(2.8, 2.6, 1.6), Color(0.35, 0.8, 0.85), 1.6, 7)
	_makhluk("awak_a", Vector3(-1.05, 0, 0.2), 8, JALAN)
	_makhluk("awak_b", Vector3(0.1, 0, 0.7), -4, {"lenganL": Vector3(20, 0, 0), "hastaL": Vector3(30, 0, 0), "pahaR": Vector3(18, 0, 0), "betisR": Vector3(-14, 0, 0)})
	_makhluk("awak_c", Vector3(1.15, 0, 0.1), -14, JALAN)
	await _jepret("godot_awak", Vector3(0, 1.62, -2.7), Vector3(0, 1.0, 0.3))
	await _jepret("godot_awak_senter", Vector3(-0.1, 1.62, -1.75), Vector3(0.05, 1.25, 0.5), 3.0)
	dunia.free()
	_ruang(14, 4)
	_lampu(Vector3(-2.4, 3.0, -1.4), Color(1.0, 0.72, 0.42), 1.7, 8)
	_lampu(Vector3(2.8, 2.8, 1.6), Color(0.35, 0.8, 0.85), 1.9, 8)
	_makhluk("selam_berat", Vector3(-1.35, 0, 0.3), 12, JALAN)
	_makhluk("selam_berat", Vector3(-0.1, 0, 1.5), 155, {})
	_makhluk("pemburu", Vector3(1.25, 0, 0.3), -16, JALAN)
	_makhluk("anakan", Vector3(0.1, 0, -0.75), 25, {"kaki1": Vector3(0, 16, -10), "kaki3": Vector3(0, -14, 0), "kaki5": Vector3(0, 14, 10)})
	_makhluk("anakan", Vector3(0.75, 0, -0.95), -30, {"kaki2": Vector3(0, 16, -10), "kaki4": Vector3(0, -14, 0), "kaki6": Vector3(0, 14, 10)})
	await _jepret("godot_lain", Vector3(0, 1.62, -3.3), Vector3(0, 1.0, 0.3))
	await _jepret("godot_pemburu_senter", Vector3(0.7, 1.62, -1.5), Vector3(1.15, 1.6, 0.3), 3.0)
	await _jepret("godot_anakan_senter", Vector3(0.4, 1.25, -2.1), Vector3(0.42, 0.15, -0.8), 2.4)
	dunia.free()
	_ruang(14, 4)                        # lebih terang, memeriksa rincian dan sisi belakang
	_lampu(Vector3(-2.4, 2.8, -2.4), Color(1.0, 0.88, 0.74), 4.0, 9)
	_lampu(Vector3(2.4, 2.6, -2.0), Color(0.7, 0.9, 1.0), 3.0, 9)
	_makhluk("pemburu", Vector3(-1.5, 0, 0.2), 200, {})
	_makhluk("selam_berat", Vector3(-0.35, 0, 0.2), -6, {})
	_makhluk("awak_c", Vector3(0.7, 0, 0.2), -10, {})
	_makhluk("awak_a", Vector3(1.6, 0, 0.2), 190, {})
	await _jepret("godot_rinci", Vector3(0, 1.62, -2.3), Vector3(0, 1.25, 0.2))
	await _jepret("godot_rinci_helm", Vector3(-0.35, 1.7, -0.95), Vector3(-0.35, 1.72, 0.2))
	dunia.free()
	_ruang(26, 7)
	_lampu(Vector3(-4.5, 5.4, -3.5), Color(1.0, 0.70, 0.40), 3.2, 13)
	_lampu(Vector3(5.0, 5.0, 1.5), Color(0.35, 0.8, 0.85), 3.2, 13)
	var a := _makhluk("induk", Vector3.ZERO, 8, {})
	await _jepret("godot_induk_tertutup", Vector3(0, 1.62, -7.2), Vector3(0, 2.2, 0))
	for k: Array in [["cangkangL", Vector3(0, 68, 0)], ["cangkangR", Vector3(0, -68, 0)], ["lenganL", Vector3(42, 0, -8)], ["hastaL", Vector3(30, 0, 0)], ["lenganR", Vector3(26, 0, 12)], ["hastaR", Vector3(26, 0, 0)], ["kepala", Vector3(8, 0, 4)]]:
		(a.find_child(k[0], true, false) as Node3D).rotation_degrees = k[1]
	_lampu(Vector3(0, 2.0, -1.9), Color(1.0, 0.45, 0.15), 1.4, 5)
	await _jepret("godot_induk_terbuka", Vector3(0.6, 1.62, -7.0), Vector3(0, 2.2, 0))
	quit()
