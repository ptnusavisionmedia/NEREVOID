extends "res://tools/nadir_v2/audit_layang.gd"
## Foto pemeriksaan peta kampanye setinggi mata, tiap ruang ke empat arah (ruang panjang dipotong tiap 6 m), dengan lampu periksa terang
## supaya celah kelihatan. Semua benda yang dipasang saat main ikut tampak.
##   godot --path . --resolution 1280x720 --script res://tools/nadir_v2/foto_audit.gd -- <folder> [ruang,ruang,...|semua] [titik=berkas.json]
## berkas.json: [{"nama": "a", "dari": [x,y,z], "ke": [x,y,z], "fov": 60}]  -> hanya titik itu yang difoto
var kam: Camera3D
var _ruang := {}


func _run() -> void:
	var arg := OS.get_cmdline_user_args()
	var ke_folder: String = arg[0]
	DirAccess.make_dir_recursive_absolute(ke_folder)
	await siapkan(OS.get_environment("NV2_LAYANG_PETA"))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	m.hud.visible = false
	m.pemain._viewmodel.visible = false
	d.ui.visible = false
	kam = Camera3D.new()
	kam.near = 0.04
	root.add_child(kam)
	if OS.get_environment("GELAP") == "":
		var l := OmniLight3D.new()
		l.omni_range = 16.0
		l.light_energy = 1.6
		l.omni_attenuation = 0.6
		kam.add_child(l)
		for we in m.peta.find_children("*", "WorldEnvironment", true, false):
			(we as WorldEnvironment).environment.ambient_light_energy = 1.6
			(we as WorldEnvironment).environment.fog_enabled = false
	for id: String in ["a", "b", "c", "poros", "h", "r", "m"]:
		load("res://tools/nadir_v2/deck_%s.gd" % id).define()
	if arg.size() > 1 and arg[1].begins_with("titik="):
		for t: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(arg[1].substr(6))):
			var a := Vector3(t["dari"][0], t["dari"][1], t["dari"][2])
			await _jepret(a, Vector3(t["ke"][0], t["ke"][1], t["ke"][2]), float(t.get("fov", 70)), ke_folder + "/" + str(t["nama"]))
		quit()
		return
	var mau: Array = Rm.ROOMS.keys() if arg.size() < 2 or arg[1] == "semua" else Array(arg[1].split(","))
	for id: String in mau:
		var R: Dictionary = Rm.ROOMS[id]
		var i := 0
		for s: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
			var lintang: float = (R.z1 - R.z0) if s.x != 0.0 else (R.x1 - R.x0)
			var n := maxi(1, ceili(lintang / 6.5))
			for j in n:
				var v: float = (R.z0 if s.x != 0.0 else R.x0) + lintang * (j + 0.5) / n
				var p := Vector3((R.x0 + 0.45) if s.x > 0 else (R.x1 - 0.45), 0, v) if s.x != 0.0 else Vector3(v, 0, (R.z0 + 0.45) if s.z > 0 else (R.z1 - 0.45))
				p.y = R.y + 1.65
				p = _lapang(p, s, lintang / n)
				await _jepret(p, p + s * 4.0 + Vector3(0, -0.12, 0), 84.0, "%s/%s_%d" % [ke_folder, id, i])
				i += 1
	quit()


## geser kamera menyamping lalu maju sampai tidak berada di dalam benda
func _lapang(p: Vector3, s: Vector3, w: float) -> Vector3:
	var sp: PhysicsDirectSpaceState3D = m.pemain.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var b := SphereShape3D.new()
	b.radius = 0.22
	q.shape = b
	q.collision_mask = 1
	var tepi := Vector3(s.z, 0, s.x)
	for maju: float in [0.0, 0.5, 1.0, 1.6]:
		for g: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.3, -1.3, 2.0, -2.0]:
			if absf(g) > w / 2.0 - 0.3:
				continue
			q.transform.origin = p + s * maju + tepi * g
			if sp.intersect_shape(q, 1).is_empty():
				return q.transform.origin
	return p


func _jepret(p: Vector3, l: Vector3, fov: float, nama: String) -> void:
	m.pemain.global_position = p + Vector3(0, -0.6, 0)
	m.pemain.velocity = Vector3.ZERO
	kam.fov = fov
	kam.global_position = p
	kam.look_at(l, Vector3.UP if absf((l - p).normalized().y) < 0.98 else Vector3.FORWARD)
	kam.current = true
	for i in 6:
		await process_frame
		m.pemain.global_position = p + Vector3(0, -0.6, 0)
	root.get_texture().get_image().save_jpg(nama + ".jpg", 0.88)
	print("foto ", nama)
