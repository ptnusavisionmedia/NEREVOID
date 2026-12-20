extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
const Bake = preload("res://tools/nadir_v2/bake_nav.gd")
const NavBerat = preload("res://tools/nadir_v2/nav_berat.gd")
## Uji JARAK navmesh ke benda padat (INT-PETA): titik jalur yang DAPAT DICAPAI (pusat poligon + titik sudut yang tersambung ke titik
## awal lewat jalur navmesh; pulau di atas lemari/rak tidak dihitung) pada jaring biasa (dari CP0) dan jaring berat (dari SP_C03-03,
## tempat Penghantam muncul) tidak boleh lebih dekat dari batas ke kolisi statis, sehingga Penghantam (r 0,65) tidak macet di sudut.
## Jarak = radius silinder tegak (tinggi 0,9 m mulai 0,6 m di atas permukaan navmesh: di atas tanjakan tangga dan tepi pelat, di bawah
## plafon) terbesar yang masih bebas dari kolisi statis; resolusi 5 cm. Batas: biasa >= 0,30 m (agen bake r 0,4, toleransi satu sel 0,1 m pada simplifikasi tepi), berat >= 0,8 m.
## Untuk jaring berat, jalur C05 -> K-2 utara/selatan -> lingkar putar juga diuji ada dan disampel tiap 0,25 m.
##   godot --headless --path . --script res://tools/nadir_v2/uji_nav_jarak.gd -- [kond=4]       (NV2_WORK=<nama> untuk build pribadi)

var _gagal := 0
var _st: Node3D
var _map: RID
var _berat: Dictionary = {}


func _initialize() -> void:
	_run()


func _tunggu() -> void:
	var it0 := NavigationServer3D.map_get_iteration_id(_map)
	NavigationServer3D.map_force_update(_map)
	if not _berat.is_empty():
		NavBerat.sinkron(_berat)
		NavigationServer3D.map_force_update(_berat["map"])
	for i in 60:
		await physics_frame
		if NavigationServer3D.map_get_iteration_id(_map) >= it0 + 2 and i >= 3:
			break
	for i in 4:
		await physics_frame


func _marker(n: String) -> Node3D:
	return _st.find_child(n, true, false) as Node3D


func _run() -> void:
	var kond := 4
	for a in OS.get_cmdline_user_args():
		if a.begins_with("kond="):
			kond = int(a.substr(5))
	_st = (load(Paths.station()) as PackedScene).instantiate() as Node3D
	root.add_child(_st)
	for i in 8:
		await physics_frame
	_st.set("kondisi", kond)
	# --- buka semua pintu/tautan (keadaan pertama di meta `aktif`) dan pasang jaring
	var nm1 := load(Paths.nav_dir() + "nadir_v2_nav_%d.res" % kond) as NavigationMesh
	var reg := NavigationRegion3D.new()
	reg.navigation_mesh = nm1
	root.add_child(reg)
	await physics_frame
	_map = reg.get_navigation_map()
	NavigationServer3D.map_set_cell_size(_map, nm1.cell_size)
	NavigationServer3D.map_set_cell_height(_map, nm1.cell_height)
	for l in _st.find_children("NavLink_*", "NavigationLink3D", true, false):
		(l as NavigationLink3D).enabled = true
	# rel: hanya keadaan 'awal' (rel maju memotong lintasan tengah)
	_berat = NavBerat.buat(_st, kond)
	for i in 3:
		await _tunggu()
	# --- pose uji sama dengan bake: benda padat pintu tertutup tidak relevan karena kolisi statis dipakai apa adanya; pakai pose bake
	Bake.pose_bake(_st)
	await physics_frame
	await physics_frame
	var sp := _st.get_world_3d().direct_space_state
	var cp0 := _marker("CP0").global_position
	var sp3 := _marker("SP_C03-03").global_position
	await _ukur("biasa (r bake 0,4)", nm1, 0.3, sp, cp0, false)
	var nmb := load(Paths.nav_dir() + "nadir_v2_nav_%d_berat.res" % kond) as NavigationMesh
	await _ukur("berat (r bake %.2f; Penghantam r 0,65)" % nmb.agent_radius, nmb, 0.8, sp, sp3, true)
	# --- jalur Penghantam di hanggar: pintu terbuka (keadaan pertama di meta `aktif`), bukan pose bake
	_buka_semua()
	await physics_frame
	await physics_frame
	# --- jalur Penghantam di hanggar
	var k2u := _marker("ST_K2_C03_UTARA")
	var k2s := _marker("ST_K2_C03_SELATAN")
	var tujuan := {
		"C05 > K-2 utara (kaki)": (k2u.get_meta("kaki_awal") as Vector3),
		"C05 > K-2 selatan (kaki)": (k2s.get_meta("kaki_awal") as Vector3),
		"C05 > lingkar barat": _marker("ST_C03_LINGKAR_BARAT").global_position,
		"C05 > lingkar timur": _marker("ST_C03_LINGKAR_TIMUR").global_position,
	}
	for nama in tujuan:
		var to: Vector3 = tujuan[nama]
		var a := _dekat(nmb, sp3)
		var b := _dekat(nmb, to)
		var p: PackedVector3Array = NavBerat.jalur(_berat, a, b)
		var ok := p.size() >= 2 and (p[p.size() - 1] as Vector3).distance_to(b) < 0.6
		var minj := 9.0
		if ok:
			for q in _sampel(p, 0.25):
				minj = minf(minj, _jarak(sp, q, 0.8))
		var lulus := ok and minj >= 0.75
		if not lulus:
			_gagal += 1
		print("[%s] jalur Penghantam %s: ada=%s panjang %.1f m, jarak minimum sepanjang jalur %.2f m (batas 0,75)" % ["LULUS" if lulus else "GAGAL", nama, str(ok), _panjang(p), minj])
	print("== RINGKASAN uji_nav_jarak (kondisi %d): GAGAL=%d ==" % [kond, _gagal])
	quit(1 if _gagal > 0 else 0)


func _buka_semua() -> void:
	for m in _st.find_children("MECH_*", "Node3D", true, false):
		var st := ""
		for c in m.get_children():
			if c is NavigationLink3D:
				var ak: Variant = c.get_meta("aktif", [])
				if ak.size() > 0:
					st = String(ak[ak.size() - 1])      # keadaan menyambung (untuk C05: 'terbuka')
		if st == "":
			continue
		for s in m.get_children():
			if String(s.name).begins_with("S_"):
				var on: bool = String(s.name) == "S_" + st
				(s as Node3D).visible = on
				for b in s.find_children("*", "CollisionObject3D", true, false):
					(b as CollisionObject3D).collision_layer = 1 if on else 0


func _panjang(p: PackedVector3Array) -> float:
	var s := 0.0
	for i in range(1, p.size()):
		s += p[i].distance_to(p[i - 1])
	return s


func _sampel(p: PackedVector3Array, step: float) -> Array:
	var out: Array = []
	for i in range(1, p.size()):
		var d := p[i].distance_to(p[i - 1])
		var n := maxi(1, int(d / step))
		for k in n:
			out.append(p[i - 1].lerp(p[i], float(k) / n))
	out.append(p[p.size() - 1])
	return out


func _dekat(nm: NavigationMesh, p: Vector3) -> Vector3:
	var vs := nm.get_vertices()
	var best := p
	var bd := 1e9
	for pi in nm.get_polygon_count():
		var poly := nm.get_polygon(pi)
		var c := Vector3.ZERO
		for idx in poly:
			c += vs[idx]
		c /= maxi(1, poly.size())
		var d := c.distance_to(p)
		if d < bd:
			bd = d
			best = c
	return best


func _ukur(label: String, nm: NavigationMesh, lim: float, sp: PhysicsDirectSpaceState3D, seed_pos: Vector3, berat: bool) -> void:
	var vs := nm.get_vertices()
	var seed := _dekat(nm, seed_pos)
	var pts: Array = []
	for pi in nm.get_polygon_count():
		var poly := nm.get_polygon(pi)
		var c := Vector3.ZERO
		for idx in poly:
			c += vs[idx]
		pts.append(c / maxi(1, poly.size()))
	# keterjangkauan: jalur dari seed ke pusat poligon (satu per ~10 poligon cukup untuk komponen utama; semuanya diperiksa)
	var reach: Array = []
	for c in pts:
		var p: PackedVector3Array
		if berat:
			p = NavBerat.jalur(_berat, seed, c)
		else:
			p = NavigationServer3D.map_get_path(_map, seed, c, true, 1)
		if p.size() >= 2 and (p[p.size() - 1] as Vector3).distance_to(c) < 0.6:
			reach.append(c)
	var bad := 0
	var worst := 99.0
	var ex: Array = []
	for c in reach:
		var m := _jarak(sp, c, lim)
		if m < lim:
			bad += 1
			worst = minf(worst, m)
			if ex.size() < 6:
				ex.append("%s jarak~%.2f" % [str((c as Vector3).snapped(Vector3.ONE * 0.01)), m])
	# titik sudut poligon yang tercapai (tepi jaring = jarak terdekat ke dinding)
	var bad_v := 0
	var cnt_v := 0
	var worst_v := 99.0
	var reach_set := {}
	for c in reach:
		reach_set[Vector3i(int(round(c.x * 2)), int(round(c.y * 2)), int(round(c.z * 2)))] = true
	for pi in nm.get_polygon_count():
		var poly := nm.get_polygon(pi)
		var c2 := Vector3.ZERO
		for idx in poly:
			c2 += vs[idx]
		c2 /= maxi(1, poly.size())
		if not reach_set.has(Vector3i(int(round(c2.x * 2)), int(round(c2.y * 2)), int(round(c2.z * 2)))):
			continue
		for idx in poly:
			cnt_v += 1
			var m2 := _jarak(sp, vs[idx], lim)
			if m2 < lim:
				bad_v += 1
				worst_v = minf(worst_v, m2)
				if ex.size() < 10:
					ex.append("sudut %s jarak~%.2f" % [str((vs[idx] as Vector3).snapped(Vector3.ONE * 0.01)), m2])
	var ok := bad == 0 and bad_v == 0
	if not ok:
		_gagal += 1
	print("[%s] jaring %s: %d dari %d poligon tercapai dari titik awal; pusat poligon melanggar %d, sudut poligon melanggar %d dari %d; jarak terburuk pusat %.2f / sudut %.2f m (batas %.2f)" % ["LULUS" if ok else "GAGAL", label, reach.size(), pts.size(), bad, bad_v, cnt_v, worst if bad > 0 else lim, worst_v if bad_v > 0 else lim, lim])
	for e in ex:
		print("     contoh: ", e)
	await physics_frame


## radius silinder terbesar (resolusi 5 cm) yang bebas pada titik navmesh p, dibatasi lim
func _jarak(sp: PhysicsDirectSpaceState3D, p: Vector3, lim: float) -> float:
	var center: Vector3 = p + Vector3(0, 1.05, 0)
	if _bebas(sp, center, lim):
		return lim
	var r := lim - 0.05
	while r > 0.0 and not _bebas(sp, center, r):
		r -= 0.05
	return maxf(r, 0.0)


func _bebas(sp: PhysicsDirectSpaceState3D, c: Vector3, r: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = 0.9
	q.shape = sh
	q.transform = Transform3D(Basis.IDENTITY, c)
	q.collision_mask = 1
	return sp.intersect_shape(q, 1).is_empty()
