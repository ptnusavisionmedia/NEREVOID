extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
const NavBerat = preload("res://tools/nadir_v2/nav_berat.gd")
## Uji NAVIGASI PER PINTU (INT-PETA): untuk tiap NavigationLink3D MECH (pintu/sekat/segel/rel/palka) dan tiap keadaan MECH,
## jalur navmesh antara dua titik di kedua sisi daun HARUS melewati daun saat keadaan menyambung (aktif) dan TIDAK boleh
## melewatinya saat memblokir. "Melewati" = jalur memotong bidang daun di dalam jangkauan daun (AABB kolisi daun + 0,3 m).
## Diuji untuk dua jaring: agen biasa (nadir_v2_nav_<k>.res, layer 1) dan Penghantam (..._berat.res, layer 2), pada satu peta
## navigasi (dua NavigationRegion3D beda layer, tautan layer 3), meniru runtime. Kondisi map: argumen kond=<k> (bawaan 4).
##   godot --headless --path . --script res://tools/nadir_v2/uji_nav_pintu.gd -- [kond=4]    (NV2_WORK=<nama> untuk build pribadi)
## Kode keluar 1 bila ada GAGAL.

var _lulus := 0
var _gagal := 0
var _info := 0
var _kond := 4
var _map: RID
var _berat: Dictionary = {}
var _st: Node3D
var _cent := {}      # sufiks -> Array[Vector3] pusat poligon tiap jaring


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("kond="):
			_kond = int(a.substr(5))
	_run()


func _cek(nama: String, ok: bool, rinci := "") -> void:
	if ok:
		_lulus += 1
		print("[LULUS] %s %s" % [nama, rinci])
	else:
		_gagal += 1
		print("[GAGAL] %s %s" % [nama, rinci])


func _run() -> void:
	var ps := load(Paths.station()) as PackedScene
	_st = ps.instantiate() as Node3D
	root.add_child(_st)
	_st.set("kondisi", _kond)
	for i in 6:
		await physics_frame
	var nav_dir := Paths.nav_dir()
	var meshes := {}
	var regs := {}
	for sufiks in ["", "_berat"]:
		var nm := load(nav_dir + "nadir_v2_nav_%d%s.res" % [_kond, sufiks]) as NavigationMesh
		_cek("navmesh %d%s dimuat" % [_kond, sufiks], nm != null and nm.get_polygon_count() > 0, "poligon=%d" % (nm.get_polygon_count() if nm != null else 0))
		if nm == null:
			quit(1)
			return
		if sufiks == "_berat":
			meshes[sufiks] = nm
			var vs0 := nm.get_vertices()
			var cs0: Array = []
			for pi in nm.get_polygon_count():
				var poly0 := nm.get_polygon(pi)
				var c0 := Vector3.ZERO
				for idx in poly0:
					c0 += vs0[idx]
				cs0.append(c0 / maxi(1, poly0.size()))
			_cent[sufiks] = cs0
			continue
		var r := NavigationRegion3D.new()
		r.navigation_mesh = nm
		r.navigation_layers = 1
		root.add_child(r)
		regs[sufiks] = r
		meshes[sufiks] = nm
		var vs := nm.get_vertices()
		var cs: Array = []
		for pi in nm.get_polygon_count():
			var poly := nm.get_polygon(pi)
			var c := Vector3.ZERO
			for idx in poly:
				c += vs[idx]
			cs.append(c / maxi(1, poly.size()))
		_cent[sufiks] = cs
	await physics_frame
	await physics_frame
	_map = (regs[""] as NavigationRegion3D).get_navigation_map()
	NavigationServer3D.map_set_cell_size(_map, 0.2)      # sama dengan sel bake (hindari galat penggabungan tepi poligon)
	NavigationServer3D.map_set_cell_height(_map, 0.15)
	_berat = NavBerat.buat(_st, _kond)
	for i in 3:
		await _tunggu_peta()
	# kumpulkan MECH berisi tautan
	var daftar: Array = []
	for m in _st.find_children("MECH_*", "Node3D", true, false):
		var links: Array = []
		for c in m.get_children():
			if c is NavigationLink3D:
				links.append(c)
		if links.is_empty():
			continue
		daftar.append([String(m.name).substr(5), m, links])
	_cek("ada MECH bertautan navigasi", daftar.size() >= 10, "jumlah=%d" % daftar.size())
	for e in daftar:
		await _uji_mech(e[0], e[1], e[2])
	# semua tautan: ujung harus berada di navmesh (agen biasa) -- tautan yang ujungnya mengambang tidak menyambung apa-apa
	var tanpa_ujung := 0
	var total_tautan := 0
	for e in daftar:
		for l in e[2]:
			total_tautan += 1
			var xf: Transform3D = (l as Node3D).global_transform
			for p in [xf * (l as NavigationLink3D).start_position, xf * (l as NavigationLink3D).end_position]:
				var q: Vector3 = NavigationServer3D.map_get_closest_point(_map, p)
				if q.distance_to(p) > 0.75:
					tanpa_ujung += 1
					print("   ujung tautan %s/%s jauh dari navmesh: %.2f m @%s" % [e[0], (l as Node).name, q.distance_to(p), str(p.snapped(Vector3.ONE * 0.01))])
	_cek("ujung semua tautan (%d) dekat navmesh (<= 0,75 m)" % total_tautan, tanpa_ujung == 0, "jauh=%d" % tanpa_ujung)
	print("== RINGKASAN uji_nav_pintu (kondisi %d): LULUS=%d GAGAL=%d ==" % [_kond, _lulus, _gagal])
	quit(1 if _gagal > 0 else 0)


func _set_state(links: Array, state: String) -> void:
	for l in links:
		var lk := l as NavigationLink3D
		var aktif: Variant = lk.get_meta("aktif", null)
		var on := false
		if aktif is PackedStringArray or aktif is Array:
			on = state in aktif
		lk.enabled = on


## pusat poligon jaring milik agen yang terdekat dengan p (jarak <= 2,0 m dan beda tinggi < 1,0 m); null bila tak ada
func _snap(p: Vector3, layers: int) -> Variant:
	var cs: Array = _cent["_berat" if layers == 2 else ""]
	var best: Variant = null
	var bd := 2.0
	for c in cs:
		if absf((c as Vector3).y - (p.y + 0.15)) > 0.45:       # lantai yang sama dengan ujung tautan (bukan pelat/platform lain)
			continue
		var d := (c as Vector3).distance_to(p)
		if d < bd:
			bd = d
			best = c
	return best


func _uji_mech(id: String, m: Node3D, links: Array) -> void:
	var states: Array = []
	for x in m.get_meta("states", []):
		states.append(String(x))
	for st in states:
		_set_state(links, st)
		await _tunggu_peta()
		for agen in [["biasa", 1], ["berat", 2]]:
			var layers: int = agen[1]
			for l in links:
				var lk := l as NavigationLink3D
				if (lk.navigation_layers & layers) == 0:
					continue
				var aktif: Array = []
				for x in lk.get_meta("aktif", []):
					aktif.append(String(x))
				var harus_lewat: bool = st in aktif
				var xf: Transform3D = lk.global_transform
				var a: Vector3 = xf * lk.start_position
				var b: Vector3 = xf * lk.end_position
				var dir := (b - a).normalized()
				var P: Variant = _snap(a - dir * 0.4, layers)
				var Q: Variant = _snap(b + dir * 0.4, layers)
				var nama := "%s/%s %s [%s]" % [id, lk.name, st, agen[0]]
				if P == null or Q == null:
					# ruang di sekitar tautan terlalu sempit untuk agen ini: laporan informasi, bukan lulus palsu
					_info += 1
					print("[INFO ] %s titik uji di luar navmesh (P=%s Q=%s): tidak dinilai" % [nama, str(P != null), str(Q != null)])
					continue
				var path: PackedVector3Array
				if layers == 2:
					path = NavBerat.jalur(_berat, P, Q)
				else:
					path = NavigationServer3D.map_get_path(_map, P, Q, true, 1)
				var dp: Vector3 = lk.get_meta("daun_pos", Vector3.ZERO)
				var ds: Vector3 = lk.get_meta("daun_size", Vector3.ZERO)
				var daun := AABB(dp, ds).grow(0.3)
				var lewat := _melewati(path, daun, (a + b) / 2.0, dir)
				var sampai: bool = path.size() >= 2 and path[path.size() - 1].distance_to(Q) < 0.6
				var ok: bool
				var rinci := "jalur=%d titik, panjang %.1f m, sampai=%s, melewati daun=%s" % [path.size(), _panjang(path), str(sampai), str(lewat)]
				if harus_lewat:
					ok = sampai and lewat
				else:
					ok = not lewat
				_cek(nama + (" HARUS melewati" if harus_lewat else " TIDAK boleh melewati"), ok, rinci)


## tautan yang diubah (enabled) baru berlaku setelah peta navigasi menyelesaikan >= 2 iterasi (sampai ~6 bingkai); tunggu itu
func _tunggu_peta() -> void:
	var it0 := NavigationServer3D.map_get_iteration_id(_map)
	var it1: int = NavigationServer3D.map_get_iteration_id(_berat["map"]) if not _berat.is_empty() else 0
	NavigationServer3D.map_force_update(_map)
	if not _berat.is_empty():
		NavBerat.sinkron(_berat)
		NavigationServer3D.map_force_update(_berat["map"])
	for i in 80:
		await physics_frame
		var ok1 := NavigationServer3D.map_get_iteration_id(_map) >= it0 + 2
		var ok2 := _berat.is_empty() or NavigationServer3D.map_get_iteration_id(_berat["map"]) >= it1 + 2
		if ok1 and ok2 and i >= 3:
			break
	for i in 4:
		await physics_frame


func _panjang(p: PackedVector3Array) -> float:
	var s := 0.0
	for i in range(1, p.size()):
		s += p[i].distance_to(p[i - 1])
	return s


## jalur memotong bidang daun (tegak lurus dir, melalui pusat) pada titik yang berada di dalam AABB daun (diperluas)
func _melewati(path: PackedVector3Array, daun: AABB, pusat: Vector3, dir: Vector3) -> bool:
	for i in range(1, path.size()):
		var d0 := (path[i - 1] - pusat).dot(dir)
		var d1 := (path[i] - pusat).dot(dir)
		if d0 == 0.0 and d1 == 0.0:
			continue
		if (d0 <= 0.0 and d1 >= 0.0) or (d0 >= 0.0 and d1 <= 0.0):
			var t := 0.5 if absf(d1 - d0) < 1e-6 else d0 / (d0 - d1)
			var x: Vector3 = path[i - 1].lerp(path[i], clampf(t, 0.0, 1.0))
			var xx := x
			xx.y = clampf(x.y, daun.position.y + 0.01, daun.end.y - 0.01)   # abaikan selisih tinggi navmesh
			if daun.has_point(xx):
				return true
	return false
