extends SceneTree
## Audit peta V3 (docs/nv3/KONTRAK.md §2 "Lulus bila"). Keluar 1 bila ada yang gagal.
##   NV2_WORK=v3 godot --headless --path . --script res://tools/nadir_v2/audit_v3.gd
## Diperiksa: penanda (jumlah, meta), tempat berdiri/musuh/muncul bebas tabrakan dan di navmesh, tumpuan, bukaan pintu kosong,
## arena M06, air kolam, lampu per mesh, keterjangkauan semua ruang (pintu D_* terbuka), berkas navmesh, dan data V2 kanonik.
## Lalu kapsul pemain (r 0,5, t 2,0, move_and_slide, snap 0,35, 46 derajat) digeser menurut jalur navmesh antar semua titik berdiri dan
## lewat tiap ambang D_* serta sambungan A02/B05/C01, supaya undakan yang tidak bisa dinaiki pemain ketahuan.
## Bidang sebidang (G02) dan benda melayang diperiksa alat terpisah: audit_g02_v3.gd, dump_benda_v3.gd + audit_melayang.py.

const Paths = preload("res://tools/nadir_v2/paths.gd")
const Bake = preload("res://tools/nadir_v2/bake_nav.gd")
const JP := {"H01": 2, "H02": 3, "H03": 5, "H04": 5, "H05": 6, "H06": 5, "H07": 4, "R01": 2, "R02": 3, "R03": 5, "R04": 4, "R05": 3, "R06": 6, "R07": 5,
	"M01": 2, "M02": 5, "M03": 3, "M04": 6, "M05": 4, "M06": 6, "A01": 2, "A03r": 1, "A04": 1, "A05a": 1, "B01": 3, "B02": 1, "B03": 3, "B05": 3, "C01": 3, "C03": 4}
const JS := {"H01": 3, "H03": 4, "H04": 2, "H05": 3, "H06": 2, "H07": 1, "R01": 3, "R02": 2, "R03": 3, "R04": 4, "R06": 2, "R07": 4, "M01": 3, "M02": 4, "M04": 3, "M05": 2, "M06": 8}
const NAMA := ["K_PETI_H02", "K_LOG_H02", "K_PETI_R05", "K_LOG_R05", "K_PETI_M03", "K_LOG_M03", "K_BEBAN_H04", "K_BRANKAS_H06", "K_TAKARAN_R03", "K_KATUP1_R04",
	"K_KATUP2_R04", "K_KATUP3_R04", "K_KETUKAN_H07", "K_TEKANAN_M05", "K_TURBIN_M02", "K_AKUMULATOR_M06", "K_UAP1_M06", "K_UAP2_M06", "K_UAP3_M06", "K_LIFT_LFH",
	"K_LIFT_LFR", "K_LIFT_LFM", "K_SEGEL_B04", "K_SEKERING_A04", "K_KUNCIAKI_C03", "L_H05", "L_R02", "L_M04", "L_B01", "T_H02", "T_R05", "T_M03", "T_LFH", "T_LFR", "T_LFM", "T_INDUK",
	"D_A02_H01", "D_H01_H02", "D_H01_H03", "D_H03_H04", "D_H01_H05", "D_H01_H06", "D_H05_H06", "D_H01_H07", "D_H01_LFH", "D_R01_LFR", "D_R01_R02", "D_R02_R03",
	"D_R01_R03", "D_R01_R04", "D_R04_R07", "D_R07_R06", "D_R01_R06", "D_R01_R05", "D_R05_B05", "D_M01_LFM", "D_M01_M02", "D_M01_M03", "D_M01_M04", "D_M04_M05", "D_M01_M05",
	"D_M01_M06", "D_M01_C01"]

var gagal := {}
var sp: PhysicsDirectSpaceState3D


func _initialize() -> void:
	_run()


func _g(k: String, t: String) -> void:
	if not gagal.has(k):
		gagal[k] = []
	gagal[k].append(t)


func _lapor(k: String, ket: String) -> void:
	var a: Array = gagal.get(k, [])
	print("[%s] %s%s" % ["LULUS" if a.is_empty() else "GAGAL", k, " " + ket if ket != "" else ""])
	for i in mini(a.size(), 25):
		print("     - ", a[i])
	if a.size() > 25:
		print("     ... dan %d lagi" % (a.size() - 25))


func _kapsul(p: Vector3, r: float, t := 1.7) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = r
	c.height = t
	q.shape = c
	q.transform.origin = p + Vector3(0, t / 2.0 + 0.06, 0)
	return sp.intersect_shape(q, 4)


## satu titik dituju lewat jalur navmesh; "" bila sampai
func _tempuh(b: CharacterBody3D, map: RID, ke: Vector3) -> String:
	var jl := NavigationServer3D.map_get_path(map, b.global_position - Vector3(0, 1.05, 0), ke, true)
	if jl.is_empty():
		return "tanpa jalur"
	if Vector2(jl[-1].x - ke.x, jl[-1].z - ke.z).length() > 0.4:
		return "navmesh putus di %s" % jl[-1].snapped(Vector3.ONE * 0.01)
	var i := 0
	var terbaik := INF
	var diam := 0
	var dt := 1.0 / Engine.physics_ticks_per_second
	for langkah in 6000:
		var kaki := b.global_position - Vector3(0, 1.05, 0)
		var d := Vector2(jl[i].x - kaki.x, jl[i].z - kaki.z)
		if d.length() < (0.3 if i < jl.size() - 1 else 0.45) and absf(jl[i].y - kaki.y) < 0.8:
			if i == jl.size() - 1:
				return ""
			i += 1
			terbaik = INF
			diam = 0
			continue
		if d.length() < terbaik - 0.01:
			terbaik = d.length()
			diam = 0
		else:
			diam += 1
			if diam > 45:
				return "berhenti di %s menuju %s" % [kaki.snapped(Vector3.ONE * 0.01), jl[i].snapped(Vector3.ONE * 0.01)]
		var arah := d.normalized() * 3.4
		b.velocity.x = arah.x
		b.velocity.z = arah.y
		if not b.is_on_floor():
			b.velocity.y -= 9.8 * dt
		b.move_and_slide()
		if langkah % 300 == 299:
			await physics_frame
	return "terlalu lama"


func _jalan(st: Node, M: Dictionary, map: RID) -> void:
	var b := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var kap := CapsuleShape3D.new()
	kap.radius = 0.5
	kap.height = 2.0
	cs.shape = kap
	b.add_child(cs)
	b.collision_layer = 8
	b.collision_mask = 5
	b.floor_max_angle = deg_to_rad(46.0)
	b.floor_snap_length = 0.35
	st.add_child(b)
	var n_jalur := 0
	for dek: Array in [["H", "T_H02", Vector3(-20, 0, 11)], ["R", "T_R05", Vector3(-23, -6, 2.8)], ["M", "T_M03", Vector3(-20.4, -14, 13.4)]]:
		var tuju: Array = []                              # [urut, nama, titik]
		for n: String in M:
			var m := M[n] as Marker3D
			var rm := String(m.get_meta("room"))
			var dk := rm.substr(2, 1) if rm.begins_with("LF") else rm.substr(0, 1)
			if n.begins_with("D_"):
				var p := m.global_position
				if absf(p.y - (dek[2] as Vector3).y) > 1.0 or not n.contains("_" + dek[0]):
					continue
				var s := Vector3(0, 0, 1.2) if m.get_meta("sumbu") == "x" else Vector3(1.2, 0, 0)
				for k in 3:                                    # menyeberang ambang bolak-balik
					tuju.append(["%s %d" % [n, k], n, p + s * (1.0 if k == 1 else -1.0)])
			elif dk == dek[0]:
				tuju.append(["%s %s" % [rm, n], n, m.get_meta("stand", m.global_position)])
		tuju.sort_custom(func(x, y): return x[0] < y[0])
		tuju.append(["", "sambungan V2", dek[2]])
		tuju.append(["", dek[1], (M[dek[1]] as Node3D).global_position])
		var dari: String = dek[1]
		b.global_position = (M[dek[1]] as Node3D).global_position + Vector3(0, 1.07, 0)
		b.velocity = Vector3.ZERO
		for t: Array in tuju:
			await physics_frame
			var h: String = await _tempuh(b, map, t[2])
			n_jalur += 1
			if h != "":
				_g("jalan pemain", "%s ke %s %s: %s" % [dari, t[1], t[2], h])
				b.global_position = NavigationServer3D.map_get_closest_point(map, t[2]) + Vector3(0, 1.2, 0)
				b.velocity = Vector3.ZERO
			dari = t[1]
	# titik kampanye di ruang V2: harus tersambung ke jalur utama, lalu 5 m terakhirnya dijalani kapsul
	const PUSAT := [Vector3(-20, 0, 11), Vector3(1, 0, 6), Vector3(15, 0, 5.5), Vector3(14, -6, 14), Vector3(-1, -6, 14), Vector3(-17.8, -6, 3), Vector3(-23, -6, 2.8),
		Vector3(-20.4, -14, 13.4), Vector3(0, -14, 12), Vector3(15.6, -14, 11), Vector3(38, -14, 10.4)]
	for n: String in M:
		var m := M[n] as Marker3D
		if n.begins_with("D_") or not String(m.get_meta("room")).substr(0, 1) in ["A", "B", "C"]:
			continue
		var tj: Vector3 = m.get_meta("stand", m.global_position)
		var jalur := PackedVector3Array()
		for c: Vector3 in PUSAT:
			var q := NavigationServer3D.map_get_path(map, NavigationServer3D.map_get_closest_point(map, c), tj, true)
			if q.size() > 1 and Vector2(q[-1].x - tj.x, q[-1].z - tj.z).length() < 0.45 and absf(q[-1].y - tj.y) < 0.6 and (jalur.is_empty() or q.size() < jalur.size()):
				jalur = q
		n_jalur += 1
		if jalur.is_empty():
			_g("jalan pemain", "%s %s tidak tersambung ke jalur utama" % [n, tj])
			continue
		var sisa := 5.0
		var awal := jalur[0]
		for i in range(jalur.size() - 1, 0, -1):
			var d := jalur[i].distance_to(jalur[i - 1])
			if d >= sisa:
				awal = jalur[i].move_toward(jalur[i - 1], sisa)
				break
			sisa -= d
		b.global_position = awal + Vector3(0, 1.1, 0)
		b.velocity = Vector3.ZERO
		await physics_frame
		var hs: String = await _tempuh(b, map, tj)
		if hs != "":
			_g("jalan pemain", "%s %s: %s" % [n, tj, hs])
	b.queue_free()
	await physics_frame
	_lapor("jalan pemain", "%d jalur, kapsul r 0,5 t 2,0" % n_jalur)


func _run() -> void:
	var st: Node = (load(Paths.station()) as PackedScene).instantiate()
	root.add_child(st)
	for i in 8:
		await physics_frame
	Bake.pose_bake(st)
	for i in 3:
		await physics_frame
	sp = root.world_3d.direct_space_state
	var mk := st.get_node_or_null("Marcadores/NV3")
	if mk == null:
		print("[GAGAL] Marcadores/NV3 tidak ada")
		quit(1)
		return
	var M := {}
	for m in mk.get_children():
		M[String(m.name)] = m
	# --- penanda dan jumlah
	for n: String in NAMA:
		if not M.has(n):
			_g("penanda", n + " tidak ada")
	for k: String in JP:
		for i in JP[k]:
			if not M.has("P_%s_%d" % [k, i + 1]):
				_g("penanda", "P_%s_%d tidak ada" % [k, i + 1])
	for k: String in JS:
		for i in JS[k]:
			if not M.has("S_%s_%d" % [k, i + 1]):
				_g("penanda", "S_%s_%d tidak ada" % [k, i + 1])
	for n: String in M:
		for k: String in ["room", "yaw", "stand", "pasang"] + (["lebar", "tinggi", "sumbu", "a", "b"] if n.begins_with("D_") else []):
			if not (M[n] as Node).has_meta(k):
				_g("penanda", n + " tanpa meta " + k)
	_lapor("penanda", "%d buah" % M.size())
	# --- navmesh
	var maps := {}
	for suf: String in ["", "_berat"]:
		for k in 5:
			var pn := Paths.nav_dir() + "nadir_v2_nav_%d%s.res" % [k, suf]
			if not ResourceLoader.exists(pn):
				_g("berkas navmesh", pn + " tidak ada")
			elif (load(pn) as NavigationMesh).get_polygon_count() < 100:
				_g("berkas navmesh", pn + " nyaris kosong")
			elif k == 0:
				var map := NavigationServer3D.map_create()
				NavigationServer3D.map_set_use_async_iterations(map, false)
				NavigationServer3D.map_set_cell_size(map, (load(pn) as NavigationMesh).cell_size)
				NavigationServer3D.map_set_cell_height(map, (load(pn) as NavigationMesh).cell_height)
				var rg := NavigationServer3D.region_create()
				NavigationServer3D.region_set_use_async_iterations(rg, false)
				NavigationServer3D.region_set_map(rg, map)
				NavigationServer3D.region_set_navigation_mesh(rg, load(pn))
				NavigationServer3D.map_set_active(map, true)
				maps[suf] = map
	_lapor("berkas navmesh", "")
	for i in 6:
		await physics_frame
	for mp: RID in maps.values():
		NavigationServer3D.map_force_update(mp)
	# --- berdiri, musuh, muncul
	var asal := Vector3.INF
	var titik: Array = []
	for n: String in M:
		var m := M[n] as Marker3D
		var p: Vector3 = m.get_meta("stand", m.global_position)
		var r := 0.36
		if n.begins_with("S_"):
			r = 0.68
		elif n == "T_INDUK":
			r = 1.6
		var h := _kapsul(p, r, 1.7 if r < 1.0 else 3.3)
		if not h.is_empty():
			_g("bebas tabrakan", "%s %s kena %s" % [n, p, (h[0].collider as Node).get_path().get_concatenated_names().right(60)])
		var bw := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.4, 0), p - Vector3(0, 0.3, 0)))
		if bw.is_empty() or absf((bw.position as Vector3).y - p.y) > 0.06:
			_g("bebas tabrakan", "%s berdiri %s tidak di lantai (%s)" % [n, p, "kosong" if bw.is_empty() else str(snappedf(bw.position.y, 0.01))])
		titik.append([n, p])
		if n == "T_H02":
			asal = p
	_lapor("bebas tabrakan", "%d titik" % titik.size())
	if maps.has(""):
		for t: Array in titik:
			var c := NavigationServer3D.map_get_closest_point(maps[""], t[1])
			var d := Vector2(c.x - t[1].x, c.z - t[1].z).length()
			if d > 0.25 or absf(c.y - t[1].y) > 0.5:
				_g("di navmesh", "%s %s berjarak %.2f" % [t[0], t[1], d])
	_lapor("di navmesh", "")
	# --- keterjangkauan: tiap dek dari ruang amannya (pintu D_* terbuka) dan keluar ke A02, B05, C01
	if maps.has(""):
		var awal := {"H": "T_H02", "R": "T_R05", "M": "T_M03"}
		var luar := {"H": Vector3(-20, 0, 11), "R": Vector3(-23, -6, 2.8), "M": Vector3(-20.4, -14, 13.4)}
		for t: Array in titik + [["A02", luar.H], ["B05", luar.R], ["C01", luar.M]]:
			var rm: String = (M[t[0]] as Node).get_meta("room") if M.has(t[0]) else {"A02": "H01", "B05": "R01", "C01": "M01"}[t[0]]
			var dek := rm.substr(2, 1) if rm.begins_with("LF") else rm.substr(0, 1)
			if not awal.has(dek):
				continue
			var s: Vector3 = (M[awal[dek]] as Node3D).global_position
			var jl := NavigationServer3D.map_get_path(maps[""], s, t[1], true)
			if jl.is_empty() or Vector2(jl[-1].x - t[1].x, jl[-1].z - t[1].z).length() > 0.4 or absf(jl[-1].y - t[1].y) > 0.6:
				_g("terjangkau", "%s dari %s (ujung %s)" % [t[0], awal[dek], str(jl[-1]) if jl.size() else "-"])
	_lapor("terjangkau", "")
	if maps.has("_berat"):
		for n: String in ["S_H01_1", "S_R04_1", "S_M01_1", "S_M06_1", "T_INDUK"]:
			var p2 := (M[n] as Node3D).global_position
			var c2 := NavigationServer3D.map_get_closest_point(maps["_berat"], p2)
			if Vector2(c2.x - p2.x, c2.z - p2.z).length() > 0.3 or absf(c2.y - p2.y) > 0.5:
				_g("navmesh berat", "%s berjarak %.2f" % [n, c2.distance_to(p2)])
	_lapor("navmesh berat", "")
	if maps.has(""):
		await _jalan(st, M, maps[""])
	# --- tumpuan
	for n: String in M:
		var m2 := M[n] as Marker3D
		var ps := String(m2.get_meta("pasang", ""))
		var p3 := m2.global_position
		if ps in ["meja", "lantai"]:
			var h2 := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p3 + Vector3(0.013, 0.12, 0.013), p3 + Vector3(0.013, -0.12, 0.013)))
			if h2.is_empty() or absf((h2.position as Vector3).y - (p3.y - float(m2.get_meta("tebal", 0.0)))) > 0.03:
				_g("tumpuan", "%s %s: %s" % [n, p3, "kosong" if h2.is_empty() else "y %.3f" % h2.position.y])
		else:
			var a := -m2.global_transform.basis.z
			var h3 := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p3 + a * 0.12, p3 - a * 0.12))
			if h3.is_empty() or absf(((h3.position as Vector3) - p3).dot(a)) > 0.03:
				_g("tumpuan", "%s %s: dinding %s" % [n, p3, "kosong" if h3.is_empty() else str(h3.position)])
	_lapor("tumpuan", "")
	# --- bukaan pintu kosong
	for n: String in M:
		if not n.begins_with("D_"):
			continue
		var d3 := M[n] as Marker3D
		var w: float = d3.get_meta("lebar")
		var t3: float = d3.get_meta("tinggi")
		var q := PhysicsShapeQueryParameters3D.new()
		var bx := BoxShape3D.new()
		var x: bool = d3.get_meta("sumbu") == "x"
		bx.size = Vector3(w - 0.1, t3 - 0.12, 2.0) if x else Vector3(2.0, t3 - 0.12, w - 0.1)
		q.shape = bx
		q.transform.origin = d3.global_position + Vector3(0, t3 / 2.0, 0)
		for h4 in sp.intersect_shape(q, 4):
			_g("bukaan pintu", "%s terhalang %s" % [n, (h4.collider as Node).get_path().get_concatenated_names().right(60)])
	_lapor("bukaan pintu", "")
	# --- jarak dari titik V2
	var I: Array = []
	for m5 in st.find_children("I_*", "Marker3D", true, false):
		if m5.has_meta("stand"):
			I.append([String(m5.name), m5.get_meta("stand")])
	for n: String in M:
		var rm2 := String(M[n].get_meta("room", ""))
		if n.begins_with("D_") or rm2.substr(0, 1) not in ["A", "B", "C"]:
			continue
		var s3: Vector3 = M[n].get_meta("stand")
		for i5: Array in I:
			if i5[1] is Vector3 and absf((i5[1] as Vector3).y - s3.y) < 1.5 and (i5[1] as Vector3).distance_to(s3) < 1.2:
				_g("jarak titik V2", "%s ke %s %.2f" % [n, i5[0], (i5[1] as Vector3).distance_to(s3)])
	_lapor("jarak titik V2", "")
	# --- arena, air
	var ar := PhysicsShapeQueryParameters3D.new()
	var ab := BoxShape3D.new()
	ab.size = Vector3(14, 3.0, 13)
	ar.shape = ab
	ar.transform.origin = Vector3(-33.8, -12.4, -23.6)
	for h6 in sp.intersect_shape(ar, 3):
		_g("arena M06", "terhalang " + String((h6.collider as Node).name))
	_lapor("arena M06", "14 x 13 m")
	var air := st.find_children("K3_AIR_R04", "MeshInstance3D", true, false)
	if air.size() != 1:
		_g("air R04", "%d node" % air.size())
	_lapor("air R04", "")
	# --- lampu per mesh (semua dek, seperti batas renderer Mobile)
	var L: Array = []
	for l in st.find_children("*", "OmniLight3D", true, false) + st.find_children("*", "SpotLight3D", true, false):
		if (l as Light3D).is_visible_in_tree():
			L.append([(l as Node3D).global_position, l.omni_range if l is OmniLight3D else l.spot_range, str(st.get_path_to(l)).get_slice("/", 0)])
	var maks := 0
	var lintas := {}      # info: termasuk lampu dek di atas/bawahnya (V2 pun melebihi 8 dengan ukuran ini)
	for mi: MeshInstance3D in st.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var bb: AABB = mi.global_transform * mi.get_aabb()
		var c6 := 0
		var semua := 0
		var dekku := str(st.get_path_to(mi)).get_slice("/", 0)
		if not dekku.begins_with("Dek"):
			continue
		for l2: Array in L:
			var dekat := (l2[0] as Vector3).clamp(bb.position, bb.end)
			if dekat.distance_to(l2[0]) < float(l2[1]):
				semua += 1
				if l2[2] == dekku:
					c6 += 1
		lintas[dekku] = maxi(int(lintas.get(dekku, 0)), semua)
		maks = maxi(maks, c6)
		if c6 > 8 and str(st.get_path_to(mi)).get_slice("/", 0) in ["DekH", "DekR", "DekM"]:
			_g("lampu per mesh", "%s %d" % [str(st.get_path_to(mi)).right(70), c6])
	_lapor("lampu per mesh", "maks %d dari dek sendiri; semua dek %s" % [maks, lintas])
	print("AUDIT V3: ", "LULUS" if gagal.is_empty() else "GAGAL pada " + ", ".join(gagal.keys()))
	quit(0 if gagal.is_empty() else 1)
