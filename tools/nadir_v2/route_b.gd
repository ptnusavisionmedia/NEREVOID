extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
## Uji rute Dek B + poros BC (V2.2) dengan kapsul setara pemain (r=0,5, t=2, 5 m/s, gravitasi proyek).
##   NV2_WORK=<nama> godot --headless --path . --script res://tools/nadir_v2/route_b.gd
## Pintu diatur per keadaan MECH_<ID>/S_<keadaan> (sama seperti runtime: satu S_* tampak, kolisi lainnya mati).
## Waypoint [x, z]; y dibaca dari lantai. Gagal bila tidak maju > 0,15 m dalam 2 detik.
## Pembuktian permukaan: kolisi lantai membawa meta "permukaan" (grate/rubber) yang dicuplik sepanjang jalan.

const Y := -6.0

# jalur kisi dari bordes AB (CP2) -> B01 -> B02 -> galeri B03 (CP3)
const KISI := [[27.8, 11.0], [25.7, 11.0], [24.0, 11.2], [21.0, 11.2], [17.0, 11.3], [12.5, 11.5], [11.0, 12.3], [9.1, 12.3], [8.2, 12.3],
	[5.5, 12.4], [3.0, 12.5], [2.2, 12.5], [1.8, 13.4], [1.5, 14.0], [0.5, 14.0], [-1.0, 14.0], [-2.5, 14.0]]
# jalur karet melewati dudukan roda dan modul
const KARET := [[27.8, 11.0], [25.7, 11.0], [24.0, 11.4], [23.5, 14.5], [21.5, 17.2], [20.5, 17.2], [18.4, 17.2], [14.0, 17.3], [11.2, 16.5],
	[10.4, 15.7], [9.1, 15.7], [8.2, 15.7], [6.0, 15.7], [3.6, 15.7], [2.0, 14.6], [1.5, 14.0], [0.5, 14.0], [-1.0, 14.0], [-2.5, 14.0]]
# galeri -> memutari deflektor -> celah partisi -> koridor utara -> J07 -> arsip (CP4)
const LAB_UTARA := [[-2.5, 14.0], [-3.5, 12.4], [-4.4, 12.4], [-5.5, 12.7], [-6.5, 13.0], [-8.0, 11.0], [-10.0, 10.4], [-11.0, 10.8], [-14.0, 10.3],
	[-16.5, 9.0], [-17.8, 7.5], [-17.8, 6.4], [-17.8, 5.7], [-17.8, 4.5], [-17.8, 2.8]]
# arsip -> gudang -> pemijak aktuator -> BC -> catwalk C01
const GUDANG_BC := [[-17.8, 2.8], [-19.5, 2.4], [-21.0, 2.8], [-22.1, 2.8], [-23.2, 2.6], [-26.2, 2.4], [-27.3, 3.0], [-28.0, 4.6], [-28.0, 5.7], [-28.0, 7.1],
	[-29.05, 8.6], [-29.05, 10.6], [-28.0, 12.6], [-26.95, 10.5], [-26.95, 8.6], [-27.5, 7.1], [-25.9, 7.1], [-24.6, 7.1]]
# lab: jalur selatan sampai kotak J08 (kaca barat)
const LAB_SELATAN := [[-5.5, 12.8], [-7.6, 13.1], [-7.8, 15.2], [-7.8, 17.3], [-10.5, 17.3], [-13.0, 17.3], [-14.6, 15.4], [-14.6, 14.6], [-17.0, 16.5], [-19.0, 16.5], [-20.3, 18.0]]
# lab: utara sampai J08 lewat sisi barat tangki kecil
const LAB_BARAT := [[-11.0, 10.8], [-14.6, 10.9], [-16.8, 10.3], [-18.4, 13.0], [-19.0, 15.5], [-20.3, 18.0]]
const J04 := [[24.0, 11.4], [22.3, 10.9]]
const SOKET := [[5.5, 12.4], [2.2, 12.5]]
const T10 := [[-2.5, 14.0], [-2.5, 11.8]]
const T12_JAM := [[-17.8, 2.8], [-17.7, -0.9], [-16.5, -0.9], [-18.9, -0.9]]
const T18 := [[-23.2, 2.6], [-26.2, 2.4], [-27.6, 3.7]]
const PENAHAN_SISI := [[-7.9, 14.8], [-8.0, 13.0], [-6.5, 13.0], [-5.5, 12.7]]

var _body: CharacterBody3D
var _st: Node
var _fails := 0
var _gravity := 9.8
var _seen: Dictionary = {}


func _initialize() -> void:
	_run()


func _mech(id: String) -> Node:
	return _st.find_child("MECH_" + id, true, false)


func _set_mech(id: String, state: String) -> void:
	var m := _mech(id)
	if m == null:
		print("  [!] MECH_%s tidak ditemukan" % id)
		_fails += 1
		return
	var found := false
	for c in m.get_children():
		if String(c.name).begins_with("S_"):
			var on := String(c.name) == "S_" + state
			found = found or on
			(c as Node3D).visible = on
			for b in c.find_children("*", "CollisionObject3D", true, false):
				(b as CollisionObject3D).collision_layer = 1 if on else 0
	if not found:
		print("  [!] MECH_%s tidak punya S_%s" % [id, state])
		_fails += 1
	# nv2_ (INT-PETA): tautan navigasi MECH menyambung hanya pada keadaan di meta `aktif` (seperti mech_runtime)
	for lk in m.get_children():
		if lk is NavigationLink3D:
			var ak: Variant = lk.get_meta("aktif", [])
			(lk as NavigationLink3D).enabled = state in ak


func _pintu(k: String) -> void:
	for id in ["PINTU_LAB", "PINTU_B04", "PINTU_GUDANG", "PINTU_BC"]:
		_set_mech(id, k)


func _spawn(x: float, y: float, z: float) -> void:
	_body.velocity = Vector3.ZERO
	_body.global_position = Vector3(x, y + 1.15, z)


func _sample() -> void:
	var sp := _body.get_world_3d().direct_space_state
	var p := _body.global_position
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3(0, -1.6, 0))
	var r := sp.intersect_ray(q)
	if r.has("collider"):
		var c: Object = r["collider"]
		if c.has_meta("permukaan"):
			_seen[String(c.get_meta("permukaan"))] = int(_seen.get(String(c.get_meta("permukaan")), 0)) + 1


func _walk(name: String, pts: Array, y0: float, expect_block := false, expect_surface := "") -> bool:
	_seen.clear()
	_spawn(pts[0][0], y0, pts[0][1])
	for i in 30:
		await physics_frame
	var ok := true
	var last_y := y0
	var frames := 0
	for k in range(1, pts.size()):
		var tx: float = pts[k][0]
		var tz: float = pts[k][1]
		var t := 0.0
		var stall := 0.0
		var last := Vector2(_body.global_position.x, _body.global_position.z)
		while true:
			await physics_frame
			var p := _body.global_position
			var d := Vector3(tx - p.x, 0, tz - p.z)
			if d.length() < 0.3:
				break
			d = d.normalized()
			_body.velocity.x = d.x * 5.0
			_body.velocity.z = d.z * 5.0
			if not _body.is_on_floor():
				_body.velocity.y -= _gravity * (1.0 / 60.0)
			_body.move_and_slide()
			frames += 1
			if frames % 6 == 0:
				_sample()
			t += 1.0 / 60.0
			stall += 1.0 / 60.0
			var cur := Vector2(_body.global_position.x, _body.global_position.z)
			if cur.distance_to(last) > 0.15:
				last = cur
				stall = 0.0
			if stall > 2.0 or t > 25.0:
				ok = false
				break
			if _body.global_position.y < y0 - 25.0:
				ok = false
				break
		if not ok:
			var p2 := _body.global_position
			if expect_block:
				print("  [%s] diblokir di (%.1f, %.1f, %.1f) menuju (%.1f, %.1f)  [sesuai harapan]" % [name, p2.x, p2.y, p2.z, tx, tz])
				return true
			print("  [%s] GAGAL menuju wp#%d (%.2f, %.2f); posisi (%.2f, %.2f, %.2f)" % [name, k, tx, tz, p2.x, p2.y, p2.z])
			_fails += 1
			return false
		last_y = _body.global_position.y - 1.15
	if expect_block:
		print("  [%s] GAGAL: seharusnya terblokir tetapi sampai (y=%.2f)" % [name, last_y])
		_fails += 1
		return false
	if expect_surface != "" and not _seen.has(expect_surface):
		print("  [%s] GAGAL: permukaan '%s' tidak pernah diinjak (terlihat: %s)" % [name, expect_surface, str(_seen)])
		_fails += 1
		return false
	print("  [%s] LULUS, y akhir %.2f (%d waypoint) permukaan=%s" % [name, last_y, pts.size(), str(_seen)])
	return true


func _rev(a: Array) -> Array:
	var b := a.duplicate()
	b.reverse()
	return b


func _run() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	var ps := load(Paths.station()) as PackedScene
	_st = ps.instantiate()
	root.add_child(_st)
	_body = CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = CapsuleShape3D.new()
	_body.add_child(cs)
	root.add_child(_body)
	for i in 10:
		await physics_frame
	_st.set("kondisi", 4)
	await physics_frame

	print("== Pintu per keadaan bawaan (tertutup) ==")
	await _walk("B02 -> B03 (PINTU_LAB tertutup)", [[2.0, 14.0], [-1.0, 14.0]], Y, true)
	await _walk("B03 -> B04 (PINTU_B04 tertutup)", [[-17.8, 8.0], [-17.8, 4.5]], Y, true)
	await _walk("B04 -> B05 (PINTU_GUDANG tertutup)", [[-19.5, 2.8], [-24.0, 2.8]], Y, true)
	await _walk("B05 -> BC (PINTU_BC tertutup)", [[-28.0, 3.0], [-28.0, 7.0]], Y, true)
	await _walk("B01 -> B02 lewat kisi (bukaan selalu terbuka)", KISI.slice(0, 11), Y)
	await _walk("B01 -> B02 lewat karet (bukaan selalu terbuka)", KARET.slice(0, 16), Y)

	print("== Semua pintu terbuka (S_terbuka) ==")
	_pintu("terbuka")
	await physics_frame
	await _walk("RUTE KISI: bordes AB -> B01 -> B02 -> galeri B03", KISI, Y, false, "kisi")
	await _walk("RUTE KARET: bordes AB -> B01s -> roda/modul -> B02 -> galeri", KARET, Y, false, "karet")
	await _walk("balik galeri -> B02 -> B01 -> bordes AB (kisi)", _rev(KISI), Y)
	await _walk("balik galeri -> B02 -> B01 -> bordes AB (karet)", _rev(KARET), Y)
	var lab_all: Array = LAB_UTARA + GUDANG_BC.slice(1)
	await _walk("galeri -> lab -> arsip -> gudang -> BC -> C01", LAB_UTARA + GUDANG_BC.slice(1), Y)
	await _walk("balik C01 -> BC -> gudang -> arsip -> lab -> galeri", _rev(lab_all), -10.0)
	await _walk("sakelar J04 (22.3, 10.9)", J04, Y)
	await _walk("soket B02 (2.2, 12.5)", SOKET, Y)
	await _walk("terminal J06 (-2.5, 11.8)", T10, Y)
	await _walk("arsip: pembaca, pemutar, koper", T12_JAM, Y)
	await _walk("gudang: aktuator dari utara dan barat", T18, Y)
	await _walk("kembali dari transduser ke galeri (sisi penahan)", PENAHAN_SISI, Y)

	print("== Sekat lab, posisi A (daun timur) ==")
	_set_mech("SEKAT_LAB", "A")
	await physics_frame
	await _walk("lab selatan, sekat A", LAB_SELATAN, Y)
	await _walk("lab barat via utara, sekat A", LAB_BARAT, Y)
	print("== Sekat lab, posisi B (daun selatan) ==")
	_set_mech("SEKAT_LAB", "B")
	await physics_frame
	await _walk("lab selatan, sekat B", LAB_SELATAN, Y)
	await _walk("lab barat via utara, sekat B", LAB_BARAT, Y)
	await _walk("lab: lintasan penyelam diblokir daun B", [[-19.0, 14.8], [-10.0, 14.8]], Y, true)
	_set_mech("SEKAT_LAB", "A")

	print("== B06 tidak dapat dimasuki ==")
	await _walk("B03 -> B06 lewat kaca (barat J08)", [[-20.3, 18.0], [-26.0, 18.0]], Y, true)
	await _walk("B03 -> B06 lewat kaca (celah selatan)", [[-20.3, 16.6], [-26.0, 16.6]], Y, true)
	await _walk("B03 -> B06 lewat kaca (celah utara)", [[-20.3, 19.4], [-26.0, 19.4]], Y, true)

	print("== Kembali ke keadaan bawaan ==")
	_pintu("tertutup")
	await physics_frame
	await _walk("B05 -> BC kembali tertutup", [[-28.0, 3.0], [-28.0, 7.0]], Y, true)
	await _nav_cek()
	print("== Ringkasan: %d kegagalan ==" % _fails)
	quit(1 if _fails > 0 else 0)


## navmesh hasil bake_nav.gd (kondisi 4, pintu dibake terbuka): jalur antar titik penting dek B harus ada; B06 tidak terjangkau
func _nav_cek() -> void:
	print("== Navmesh (nadir_v2_nav_4.res dibake dengan pintu TERTUTUP; tautan menyambung saat pintu dibuka) ==")
	_pintu("terbuka")
	var path := Paths.nav_dir() + "nadir_v2_nav_4.res"
	if not ResourceLoader.exists(path):
		print("  [Terhalang] navmesh belum dibake: ", path)
		_fails += 1
		return
	var nm := load(path) as NavigationMesh
	var reg := NavigationRegion3D.new()
	reg.navigation_mesh = nm
	root.add_child(reg)
	for i in 6:
		await physics_frame
	var map := reg.get_navigation_map()
	NavigationServer3D.map_set_cell_size(map, 0.2)
	NavigationServer3D.map_set_cell_height(map, 0.15)
	var tunggu := 0
	while NavigationServer3D.map_get_iteration_id(map) == 0 and tunggu < 600:
		await physics_frame
		tunggu += 1
	for i in 30:
		await physics_frame   # sinkronisasi region ke peta memerlukan beberapa bingkai setelah iterasi pertama
	print("  peta navigasi siap setelah %d bingkai (iterasi %d)" % [tunggu + 30, NavigationServer3D.map_get_iteration_id(map)])
	var pairs := [
		["AB bordes -> CP3 galeri", Vector3(27.8, Y, 11.0), Vector3(-2.5, Y, 14.0), true],
		["CP3 -> J07 stand", Vector3(-2.5, Y, 14.0), Vector3(-11.0, Y, 10.8), true],
		["J07 -> CP4 arsip", Vector3(-11.0, Y, 10.8), Vector3(-17.8, Y, 2.8), true],
		["CP4 -> aktuator B05", Vector3(-17.8, Y, 2.8), Vector3(-26.2, Y, 2.4), true],
		["aktuator -> CP5 bordes BC", Vector3(-26.2, Y, 2.4), Vector3(-28.0, Y, 7.2), true],
		["CP5 -> catwalk C01 (BC bawah)", Vector3(-28.0, Y, 7.2), Vector3(-24.6, -10.0, 7.1), true],
		["B01 karet roda -> B02 soket", Vector3(18.4, Y, 17.2), Vector3(2.2, Y, 12.5), true],
		["lab selatan -> J08", Vector3(-10.5, Y, 17.3), Vector3(-20.3, Y, 18.0), true],
		["B03 -> interior B06 (harus TIDAK terjangkau)", Vector3(-20.3, Y, 18.0), Vector3(-28.0, Y, 19.0), false]]
	for pr in pairs:
		# titik disaring ke permukaan navmesh (permukaan nav 0.25 m di atas lantai)
		var a: Vector3 = NavigationServer3D.map_get_closest_point(map, pr[1])
		var b: Vector3 = NavigationServer3D.map_get_closest_point(map, pr[2])
		var p: PackedVector3Array = NavigationServer3D.map_get_path(map, a, b, true)
		var ok := p.size() > 1 and (p[p.size() - 1] as Vector3).distance_to(b) < 1.2
		if pr[3]:
			if ok:
				print("  [%s] LULUS (%d titik jalur)" % [pr[0], p.size()])
			else:
				print("  [%s] GAGAL: jalur %s" % [pr[0], "kosong" if p.size() < 2 else "berhenti di " + str(p[p.size() - 1])])
				_fails += 1
		else:
			if ok:
				print("  [%s] GAGAL: terjangkau" % pr[0])
				_fails += 1
			else:
				print("  [%s] LULUS (tidak terjangkau)" % pr[0])
