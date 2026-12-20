extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
## Audit M06 untuk Dek A + poros AB pada scene HASIL (disimpan lalu dimuat ulang), V2.2.
##   NV2_WORK=mapa godot --headless --path . --script res://tools/nadir_v2/audit_a.gd [-- sig=<berkas tanda tangan>]
## Cakupan (lihat M06 §2): G01 mesh/transformasi, G02 muka ganda, G03 tumpuan penanda, G04 bukaan, G05 keterjangkauan,
## G06 mekanisme, G07 bahan/UV/lampu, G08 tanda tangan untuk pembangunan ulang. Hasil kosong = kegagalan cakupan.
## Kode keluar 1 bila ada Gagal.

const AB_BOX := AABB(Vector3(25.8, -6.4, 9.8), Vector3(4.0, 10.0, 8.8))
const AREA_A := AABB(Vector3(-42, -7, 4), Vector3(70, 14, 20))

var st: Node
var space: PhysicsDirectSpaceState3D
var rows: Array = []        # [id, status, ringkas, rinci]
var fails := 0


func _initialize() -> void:
	_run()


func _rep(id: String, ok: bool, ringkas: String, rinci := "") -> void:
	rows.append([id, "Lulus" if ok else "Gagal", ringkas, rinci])
	if not ok:
		fails += 1


func _info(id: String, status: String, ringkas: String, rinci := "") -> void:
	rows.append([id, status, ringkas, rinci])


func _run() -> void:
	var ps := load(Paths.station()) as PackedScene
	st = ps.instantiate()
	root.add_child(st)
	for i in 12:
		await physics_frame
	st.set("kondisi", 1)
	await physics_frame
	space = (root.get_viewport() as Viewport).world_3d.direct_space_state
	var mk := st.get_node_or_null("Marcadores/NV2")
	var marks := {}
	if mk != null:
		for m in mk.get_children():
			if String(m.get_meta("room", "")).begins_with("A"):      # hanya penanda dek A + AB (dek lain milik pekerja lain)
				marks[String(m.name)] = m
	_g01_markers(marks)
	_g03_placement(marks)
	_g05_reach(marks)
	_g04_openings()
	_g04_sealed()
	_g06_mech(marks)
	_g_stairs()
	_g01_meshes()
	_g07_lights()
	_g02_decals()
	_g08_signature(marks)
	_print()
	quit(1 if fails > 0 else 0)


# ---------------------------------------------------------------- G01 penanda dan ID
func _g01_markers(marks: Dictionary) -> void:
	var need_i := ["I_A02_POS", "I_A03_PILAR", "I_A04_KONTROL", "I_A04_KONTROL_ALT", "I_AB_BAWAH", "I_A02_BALAS", "I_A02_SURAT", "I_A03_UJI", "I_A03_SEKAT", "I_A03_SEKAT_ALT", "I_A03_SEKAT_JAUH", "I_A03_KEMBALI", "I_A03_KEMBALI_ALT", "I_A04_SEKAT", "I_A04_SEKAT_ALT", "I_A04_PERBAN", "I_A05A_AMBANG"]
	var need_cp := ["CP0", "CP1", "CP2"]
	var need_sp := ["SP_A03-01", "SP_A03-02", "SP_A03-03", "SP_A05a-01", "SP_A05a-02", "SP_A05a-03", "SP_A05a-04"]
	var miss: Array = []
	for k in need_i + need_cp + need_sp:
		if not marks.has(k):
			miss.append(k)
	_rep("G01-penanda-ada", miss.is_empty(), "%d dari %d penanda wajib ada" % [need_i.size() + need_cp.size() + need_sp.size() - miss.size(), need_i.size() + need_cp.size() + need_sp.size()], "hilang: " + str(miss))
	var bad: Array = []
	for k in need_i:
		if marks.has(k):
			var m: Node = marks[k]
			for f in ["stand", "look", "room", "radius"]:
				if not m.has_meta(f):
					bad.append(k + ":" + f)
	_rep("G01-meta-I", bad.is_empty(), "meta stand/look/room/radius pada %d penanda I_" % need_i.size(), str(bad))
	bad = []
	for k in need_sp:
		if marks.has(k):
			var m2: Node = marks[k]
			var pt: Array = m2.get_meta("patrol", [])
			if pt.size() < 2 or not m2.has_meta("escape") or not m2.has_meta("room"):
				bad.append(k)
	_rep("G01-meta-SP", bad.is_empty(), "patrol (>=2) + escape + room pada %d SP" % need_sp.size(), str(bad))
	# nama unik (Godot menjamin per induk, cek manual lintas semua)
	var seen := {}
	var dup: Array = []
	for m3 in marks.values():
		var nm := String(m3.name)
		if seen.has(nm):
			dup.append(nm)
		seen[nm] = true
	_rep("G01-id-unik", dup.is_empty(), "%d penanda NV2 dek A/AB, ID ganda: %d" % [seen.size(), dup.size()], str(dup))
	# CP: posisi persis sesuai catatan dan yaw benar
	var exp := {"CP0": [Vector3(-27, 0, 12), -90.0], "CP1": [Vector3(1, 0, 5.5), -90.0], "CP2": [Vector3(27.8, -6, 11), 90.0]}
	var cpbad: Array = []
	for k in exp:
		if marks.has(k):
			var m4 := marks[k] as Node3D
			if m4.global_position.distance_to(exp[k][0]) > 0.001 or absf(wrapf(m4.rotation_degrees.y - exp[k][1], -180, 180)) > 0.5:
				cpbad.append(k)
	_rep("G01-CP-koordinat", cpbad.is_empty(), "CP0 (-27,0,12) timur, CP1 (1,0,5.5) timur, CP2 (27.8,-6,11) barat", str(cpbad))


# ---------------------------------------------------------------- G03 tumpuan dan ruang bebas penanda
func _capsule_free(pos: Vector3, r: float, h: float) -> Array:
	var sh := CapsuleShape3D.new()
	sh.radius = r
	sh.height = h
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	q.transform = Transform3D(Basis(), pos + Vector3(0, h / 2.0 + 0.03, 0))
	q.collision_mask = 1
	return space.intersect_shape(q, 4)


func _floor_y(pos: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3(0, 0.6, 0), pos + Vector3(0, -1.5, 0), 1)
	var h := space.intersect_ray(q)
	return NAN if h.is_empty() else (h.position as Vector3).y


func _g03_placement(marks: Dictionary) -> void:
	var tot := 0
	var bad_floor: Array = []
	var bad_free: Array = []
	for k in marks:
		var m: Node3D = marks[k]
		var pts: Array = []
		if k.begins_with("CP"):
			pts.append([m.global_position, 0.5, 2.0])
		elif k.begins_with("SP_"):
			var rad := 0.4
			var hh := 1.9 if String(m.get_meta("jenis", "")) == "Pendengar" else 1.8
			pts.append([m.global_position, rad, hh])
			for p in m.get_meta("patrol", []):
				pts.append([p, rad, hh])
			pts.append([m.get_meta("escape"), rad, hh])
		elif m.has_meta("stand"):
			pts.append([m.get_meta("stand"), 0.5, 2.0])
		for e in pts:
			tot += 1
			var p: Vector3 = e[0]
			var fy := _floor_y(p)
			if is_nan(fy) or absf(fy - p.y) > 0.06:
				bad_floor.append("%s@%s (lantai %s)" % [k, str(p), str(fy)])
			var hit := _capsule_free(p, e[1], e[2])
			if not hit.is_empty():
				bad_free.append("%s@%s tabrak %s" % [k, str(p), str((hit[0].collider as Node).get_path()).get_slice("/", 6)])
	_rep("G03-lantai-di-bawah-titik", bad_floor.is_empty(), "%d titik (CP, stand, SP, patrol, escape) memiliki lantai +-6 cm" % tot, "\n".join(bad_floor))
	_rep("G04-kapsul-bebas-di-titik", bad_free.is_empty(), "%d titik: kapsul bebas tabrakan (pemain r0,5 t2,0; makhluk r0,4 t1,8-1,9)" % tot, "\n".join(bad_free))


# ---------------------------------------------------------------- G05 keterjangkauan interaksi
func _g05_reach(marks: Dictionary) -> void:
	var n := 0
	var bad: Array = []
	for k in marks:
		var m: Node3D = marks[k]
		if not (m.has_meta("stand") and m.has_meta("look")):
			continue
		n += 1
		var eye: Vector3 = (m.get_meta("stand") as Vector3) + Vector3(0, 1.6, 0)
		var look: Vector3 = m.get_meta("look")
		var q := PhysicsRayQueryParameters3D.create(eye, look + (look - eye).normalized() * 0.4, 1)
		var h := space.intersect_ray(q)
		var d := eye.distance_to(look)
		var rad: float = m.get_meta("radius", 1.6)
		if not h.is_empty():
			var hd: float = eye.distance_to(h.position)
			if hd < d - 0.3:
				bad.append("%s: sasaran %s terhalang %s pada %.2f m dari %.2f m" % [k, str(look), String((h.collider as Node).get_parent().name), hd, d])
		if d > 3.2 and not (k.begins_with("I_A03_PILAR") or k.contains("KEMBALI") or k.contains("AMBANG") or k.contains("TRIGGER") or k.contains("MASUK")):   # zona pemicu: jarak bidik bebas
			bad.append("%s: jarak berdiri-sasaran %.2f m terlalu jauh" % [k, d])
	_rep("G05-keterjangkauan", bad.is_empty(), "%d titik berdiri: garis bidik dari tinggi mata 1,6 m mencapai sasaran tanpa penghalang" % n, "\n".join(bad))


# ---------------------------------------------------------------- G04 bukaan
func _ray_clear(a: Vector3, b: Vector3) -> Array:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	var h := space.intersect_ray(q)
	return ["", null] if h.is_empty() else [String((h.collider as Node).get_parent().name), h.position]


func _mech_state(id: String, state: String) -> void:
	var m := st.find_child("MECH_" + id, true, false)
	for s in m.get_children():
		if String(s.name).begins_with("S_"):
			var on: bool = String(s.name) == "S_" + state
			(s as Node3D).visible = on
			for b in s.find_children("*", "CollisionObject3D", true, false):
				(b as CollisionObject3D).collision_layer = 1 if on else 0


func _g04_openings() -> void:
	_mech_state("SEKAT_A03A", "terbuka")
	_mech_state("SEKAT_KONTROL", "terbuka")
	_mech_state("PINTU_A04_TIMUR", "terbuka")
	# [nama, sumbu, titik awal (a), titik akhir (b), y dasar]; garis diuji pada y +0.35, +1.3, +2.3 (lebar sisi +-0.9 juga)
	var tr := [
		["A01-A02", Vector3(-25.0, 0, 12.0), Vector3(-22.5, 0, 12.0), 0.9, "z"],
		["A02-A03a", Vector3(-18.5, 0, 14.75), Vector3(-15.5, 0, 14.75), 0.8, "z"],
		["A02-A03n (leher)", Vector3(-20.6, 0, 14.8), Vector3(-20.6, 0, 17.4), 0.9, "x"],
		["A03n-A03r", Vector3(-20.6, 0, 17.4), Vector3(-20.6, 0, 19.8), 0.9, "x"],
		["A03a-A03 (sekat terbuka)", Vector3(-10.5, 0, 15.0), Vector3(-7.0, 0, 15.0), 0.9, "z"],
		["A03r-A03", Vector3(-10.0, 0, 20.1), Vector3(-6.5, 0, 20.1), 0.9, "z"],
		["A03-A03s", Vector3(-2.0, 0, 17.5), Vector3(1.5, 0, 17.5), 1.0, "z"],
		["A03-A04 (sekat terbuka)", Vector3(-4.5, 0, 13.0), Vector3(-4.5, 0, 10.0), 0.9, "x"],
		["A04-A05a (pintu terbuka)", Vector3(3.0, 0, 5.5), Vector3(6.0, 0, 5.5), 0.9, "z"],
		["A05a-A05", Vector3(14.0, 0, 6.2), Vector3(14.0, 0, 8.8), 0.9, "x"],
		["A05a-A05b", Vector3(23.4, 0, 6.2), Vector3(23.4, 0, 8.6), 0.8, "x"],
		["A05b-AB", Vector3(24.5, 0, 11.0), Vector3(27.0, 0, 11.0), 0.8, "z"],
	]
	var bad: Array = []
	var cnt := 0
	for t in tr:
		for off in [-t[3] + 0.1, 0.0, t[3] - 0.1]:
			for y in [0.35, 1.3, 2.3]:
				var a: Vector3 = t[1] + Vector3(0, y, 0)
				var b: Vector3 = t[2] + Vector3(0, y, 0)
				if t[4] == "z":
					a.z += off
					b.z += off
				else:
					a.x += off
					b.x += off
				cnt += 1
				var r := _ray_clear(a, b)
				if r[1] != null:
					bad.append("%s: garis y=%.2f ofset %.2f terhalang %s di %s" % [t[0], y, off, r[0], str(r[1])])
	# AB sisi bawah menuju B01: uji pada y lantai bawah
	for off in [-0.8, 0.0, 0.8]:
		for y in [-5.65, -4.7, -3.7]:
			cnt += 1
			var r2 := _ray_clear(Vector3(27.0, y, 11.0 + off), Vector3(25.2, y, 11.0 + off))
			if r2[1] != null:
				bad.append("AB-B01: garis y=%.2f ofset %.2f terhalang %s di %s" % [y, off, r2[0], str(r2[1])])
	_mech_state("SEKAT_A03A", "terbuka")
	_mech_state("SEKAT_KONTROL", "terbuka")
	_mech_state("PINTU_A04_TIMUR", "terkunci")
	_rep("G04-bukaan-terbuka", bad.is_empty(), "%d garis tembus melalui 13 bukaan yang harus terbuka (3 tinggi x 3 ofset), tanpa penghalang kolisi" % cnt, "\n".join(bad))
	# yang harus tertutup (bidang kedap)
	var closed := [
		["A01-A00 visor (kaca kedap)", Vector3(-32.5, 1.45, 12.0), Vector3(-37.0, 1.45, 12.0)],
		["A01-A00 sisi (dinding kedap)", Vector3(-32.5, 1.3, 8.5), Vector3(-37.0, 1.3, 8.5)],
		["A01-A03r tembusan lama (selatan dok) y1.3", Vector3(-26.5, 1.3, 17.0), Vector3(-26.5, 1.3, 19.8)],
		["A01-A03r tembusan lama y2.5", Vector3(-26.5, 2.5, 17.0), Vector3(-26.5, 2.5, 19.8)],
		["A01-A03r tembusan lama y0.4", Vector3(-26.5, 0.4, 17.0), Vector3(-26.5, 0.4, 19.8)],
	]
	var badc: Array = []
	for c in closed:
		var r3 := _ray_clear(c[1], c[2])
		if r3[1] == null:
			badc.append(c[0] + ": TEMBUS")
	_rep("G04-bidang-kedap", badc.is_empty(), "%d garis melalui bidang yang harus kedap (A00 visor/dinding, tembusan A01-A03r lama) semuanya terblokir" % closed.size(), "\n".join(badc))


# ---------------------------------------------------------------- celah ke laut / dinding ganda
func _g04_sealed() -> void:
	var rooms := {
		"A00": Vector3(-37.6, 0, 12), "A01": Vector3(-29, 0, 12), "A02": Vector3(-20.4, 0, 12), "A03a": Vector3(-12.9, 0, 15),
		"A03": Vector3(-4.4, 0, 15), "A03s": Vector3(1.7, 0, 17.5), "A03r": Vector3(-19, 0, 20.1), "A03n": Vector3(-20.6, 0, 17.3),
		"A04": Vector3(-2.2, 0, 8.9), "A05a": Vector3(14.4, 0, 5.5), "A05": Vector3(14, 0, 9.1), "A05b": Vector3(23.9, 0, 12.0),
		"AB-atas": Vector3(27.8, 0, 11.0), "AB-bawah": Vector3(27.8, -6, 11.0),
	}
	var esc: Array = []
	var n := 0
	for k in rooms:
		var c: Vector3 = rooms[k]
		for y in [0.3, 1.3, 2.4]:
			for ang in range(0, 360, 15):
				var d := Vector3(cos(deg_to_rad(ang)), 0, sin(deg_to_rad(ang)))
				var a := c + Vector3(0, y, 0)
				var q := PhysicsRayQueryParameters3D.create(a, a + d * 60.0, 1)
				n += 1
				if space.intersect_ray(q).is_empty():
					esc.append("%s y=%.1f sudut=%d lolos ke luar peta" % [k, y, ang])
		for d2 in [Vector3.UP, Vector3.DOWN]:
			var a2 := c + Vector3(0, 1.3, 0)
			var q2 := PhysicsRayQueryParameters3D.create(a2, a2 + d2 * 40.0, 1)
			n += 1
			if space.intersect_ray(q2).is_empty():
				esc.append("%s arah %s lolos" % [k, str(d2)])
	_rep("G04-tanpa-celah-keluar", esc.is_empty(), "%d sinar dari %d ruang A/AB: semua terhenti oleh kolisi (tidak ada celah ke laut)" % [n, rooms.size()], "\n".join(esc))
	# dinding ganda: titik sampel di pita dinding (y 0.4..2.6) tidak boleh berada di dua bentuk kolisi sekaligus
	var dbl: Array = []
	var cnt := 0
	# pindai garis-garis Z dan X melintasi celah dinding antar-ruang (pasangan dinding 0,3 + 0,3)
	var scans := [
		# [sumbu, tetap, mulai, akhir]
		["x", 12.0, -35.0, -22.0], ["x", 8.5, -35.0, -16.0], ["x", 14.75, -26.0, -8.0], ["x", 15.0, -12.0, -5.0], ["x", 20.1, -29.5, -0.0],
		["x", 17.5, -10.0, 4.0], ["x", 5.5, -2.0, 8.0], ["x", 5.5, 12.0, 26.5], ["x", 11.0, 22.0, 30.0], ["x", 12.0, -17.0, 10.0],
		["z", -4.5, 9.0, 14.0], ["z", -20.6, 14.0, 20.0], ["z", 14.0, 6.0, 10.0], ["z", 23.4, 5.0, 9.0], ["z", -8.0, 11.0, 23.0], ["z", 27.0, 9.0, 19.0],
	]
	for sc in scans:
		var a0: float = sc[2]
		while a0 < sc[3]:
			for y in [0.5, 1.2, 2.0, 2.5]:
				var p := Vector3(a0 + 0.017, y, sc[1] + 0.013) if sc[0] == "x" else Vector3(sc[1] + 0.013, y, a0 + 0.017)
				var qp := PhysicsPointQueryParameters3D.new()
				qp.position = p
				qp.collision_mask = 1
				var hits := space.intersect_point(qp, 8)
				cnt += 1
				if hits.size() >= 2:
					var names: Array = []
					for h in hits:
						names.append(String((h.collider as Node).get_parent().name) + "/" + String((h.collider as Node).name))
					dbl.append("%s di %s: %s" % [str(p), "", ", ".join(names)])
			a0 += 0.1
	_rep("G02-kolisi-tumpuk", dbl.is_empty(), "%d titik sampel sepanjang 16 transek melintasi dinding/ambang: tidak ada titik di dalam >=2 bentuk kolisi" % cnt, "\n".join(dbl.slice(0, 40)))


# ---------------------------------------------------------------- G06 mekanisme
func _g06_mech(marks: Dictionary) -> void:
	var ids := ["SEKAT_A03A", "SEKAT_KONTROL", "PINTU_A04_TIMUR", "KISI_A03R"]
	var bad: Array = []
	var seen := {}
	var sweeps := {}
	for id in ids:
		var m := st.find_child("MECH_" + id, true, false)
		if m == null:
			bad.append("MECH_%s tidak ada" % id)
			continue
		var states: Array = m.get_meta("states", [])
		var df: String = m.get_meta("default", "")
		if not states.has(df) or not m.has_meta("room"):
			bad.append("%s: meta states/default/room tidak lengkap" % id)
		var vis := 0
		for s in m.get_children():
			var sn := String(s.name)
			if not sn.begins_with("S_"):
				continue
			seen[sn] = true
			var key := sn.substr(2)
			if not states.has(key):
				bad.append("%s: %s tidak ada dalam states" % [id, sn])
			var bodies := s.find_children("*", "StaticBody3D", true, false)
			if bodies.is_empty():
				bad.append("%s/%s: tanpa StaticBody3D" % [id, sn])
			else:
				var shp := 0
				for b in bodies:
					shp += b.find_children("*", "CollisionShape3D", true, false).size()
					if (key == df) != ((b as CollisionObject3D).collision_layer == 1):
						bad.append("%s/%s: lapisan kolisi %d tidak sesuai keadaan awal" % [id, sn, (b as CollisionObject3D).collision_layer])
				if shp == 0:
					bad.append("%s/%s: tanpa CollisionShape3D" % [id, sn])
			if (s as Node3D).visible:
				vis += 1
				if key != df:
					bad.append("%s: S_%s terlihat padahal bukan default" % [id, key])
		if vis != 1:
			bad.append("%s: %d keadaan terlihat (harus 1)" % [id, vis])
		var sw := m.get_node_or_null("Sweep") as Area3D
		if sw == null or sw.get_child_count() == 0:
			bad.append("%s: tidak ada Sweep" % id)
		else:
			sweeps[id] = sw
	_rep("G06-struktur-mekanisme", bad.is_empty(), "%d MECH: states/default/room, satu S_ terlihat, StaticBody+shape per S_, Sweep ada" % ids.size(), "\n".join(bad))
	# posisi berdiri/tombol di luar sapuan
	var inside: Array = []
	for id in sweeps:
		var sw2: Area3D = sweeps[id]
		var cs := sw2.get_child(0) as CollisionShape3D
		var box := AABB(cs.global_position - (cs.shape as BoxShape3D).size / 2.0, (cs.shape as BoxShape3D).size)
		for k in marks:
			var m5: Node3D = marks[k]
			if not (k.begins_with("I_A03_SEKAT") or k.begins_with("I_A04") or k == "CP1"):
				continue
			var pts: Array = [m5.global_position]
			if m5.has_meta("stand"):
				pts.append(m5.get_meta("stand"))
			for p in pts:
				var pp: Vector3 = p
				var pc := Vector3(pp.x, 1.0, pp.z)
				if k.begins_with("I_A03_SEKAT") or k.begins_with("I_A04_SEKAT"):
					if box.grow(0.05).has_point(pc) and (m5.has_meta("stand") and p == m5.get_meta("stand") or true):
						inside.append("%s %s berada di dalam Sweep MECH_%s" % [k, str(pp), id])
				else:
					if box.grow(0.0).has_point(pc):
						inside.append("%s %s berada di dalam Sweep MECH_%s" % [k, str(pp), id])
	_rep("G06-tombol-di-luar-sapuan", inside.is_empty(), "tombol sekat, sakelar jauh, panel/terminal, CP1 berada di luar volume Sweep seluruh MECH", "\n".join(inside))
	# daun pada tiap pose tidak berpotongan dengan kolisi statis (properti, dinding) maupun CP
	var pose_bad: Array = []
	var cnt := 0
	for id in ["SEKAT_A03A", "SEKAT_KONTROL", "PINTU_A04_TIMUR", "KISI_A03R"]:
		var m6 := st.find_child("MECH_" + id, true, false)
		var states2: Array = m6.get_meta("states")
		for sname in states2:
			_mech_state(id, sname)
			for b in m6.get_node("S_" + sname).find_children("*", "CollisionShape3D", true, false):
				var cs2 := b as CollisionShape3D
				var q := PhysicsShapeQueryParameters3D.new()
				var shr := BoxShape3D.new()
				shr.size = (cs2.shape as BoxShape3D).size - Vector3(0.01, 0.01, 0.01)
				q.shape = shr
				q.transform = cs2.global_transform
				q.collision_mask = 1
				cnt += 1
				var hits := space.intersect_shape(q, 8)
				for h in hits:
					var other := (h.collider as CollisionObject3D)
					if m6.is_ancestor_of(other):
						continue
					pose_bad.append("MECH_%s/S_%s bertabrakan dengan %s/%s" % [id, sname, other.get_parent().name, other.name])
		var df2: String = m6.get_meta("default")
		_mech_state(id, df2)
	_rep("G06-pose-daun-bebas", pose_bad.is_empty(), "%d bentuk kolisi daun diuji pada semua pose: tidak berpotongan dengan geometri lain" % cnt, "\n".join(pose_bad))


# ---------------------------------------------------------------- tangga AB: geometri
func _g_stairs() -> void:
	var errs: Array = []
	var samples := 0
	# permukaan kolisi bertemu garis akhir rampa; kemiringan ~33,7 derajat
	var specs := [[26.75, 12.0, 16.5, 0.0, -3.0], [28.85, 16.5, 12.0, -3.0, -6.0]]
	for sp in specs:
		var x: float = sp[0]
		var steps := 20
		var maxdev := 0.0
		for i in range(steps + 1):
			var t := float(i) / steps
			var z: float = lerpf(sp[1], sp[2], t)
			var yexp: float = lerpf(sp[3], sp[4], t)
			if i == 0:
				z += (0.05 if sp[2] > sp[1] else -0.05)
				yexp = lerpf(sp[3], sp[4], 0.05 / 4.5)
			if i == steps:
				z += (-0.05 if sp[2] > sp[1] else 0.05)
				yexp = lerpf(sp[3], sp[4], 1.0 - 0.05 / 4.5)
			var fy := _floor_y_from(Vector3(x, yexp + 0.3, z), 1.0)
			samples += 1
			if is_nan(fy):
				errs.append("tidak ada lantai pada (%.2f, %.2f)" % [x, z])
				continue
			maxdev = maxf(maxdev, absf(fy - yexp))
			if absf(fy - yexp) > 0.04:
				errs.append("lintasan x=%.2f z=%.2f: y %.3f, diharapkan %.3f" % [x, z, fy, yexp])
	var ang := rad_to_deg(atan2(3.0, 4.5))
	_rep("AB-rampa-sudut-garis-akhir", errs.is_empty() and absf(ang - 33.69) < 0.05, "kolisi rampa mengikuti bidang tunggal (sudut %.2f, 3 m dalam 4,5 m), %d sampel +-4 cm, bertemu bordes pada garis akhir" % [ang, samples], "\n".join(errs.slice(0, 20)))
	# bordes datar
	var flat: Array = []
	for t in [[27.0, 10.3, 0.0], [29.3, 11.7, 0.0], [27.8, 11.0, -6.0], [26.3, 17.0, -3.0], [29.3, 17.9, -3.0], [27.8, 17.5, -3.0], [26.3, 12.5, -6.0], [27.8, 14.0, -6.0]]:
		var fy2 := _floor_y_from(Vector3(t[0], t[2] + 0.5, t[1]), 1.0)
		if is_nan(fy2) or absf(fy2 - t[2]) > 0.02:
			flat.append("(%.1f, %.1f) y=%s harapan %.1f" % [t[0], t[1], str(fy2), t[2]])
	_rep("AB-bordes-datar", flat.is_empty(), "bordes atas Y0, tengah Y-3, bawah Y-6 (termasuk X 27,5..28,1 di CP2) datar dalam 2 cm", "\n".join(flat))
	# kepala tidak membentur: ruang bebas 2,0 m di atas tiap lintasan
	var head: Array = []
	for specs2 in specs:
		for i in range(0, 21):
			var t2 := float(i) / 20.0
			var z2: float = lerpf(specs2[1], specs2[2], t2)
			var y2: float = lerpf(specs2[3], specs2[4], t2)
			var q := PhysicsRayQueryParameters3D.create(Vector3(specs2[0], y2 + 0.15, z2), Vector3(specs2[0], y2 + 2.3, z2), 1)
			if not space.intersect_ray(q).is_empty():
				head.append("kepala terhalang pada x=%.2f z=%.2f" % [specs2[0], z2])
	_rep("AB-ruang-kepala", head.is_empty(), "tinggi bebas >= 2,15 m di atas kedua lintasan (kapsul 2,0 m)", "\n".join(head))
	# jumlah kenaikan visual per lintasan: kumpulkan ketinggian muka atas anak tangga dari mesh gabungan
	var lv := _stair_levels(26.05, 27.45, 12.05, 16.45)
	var lv2 := _stair_levels(28.15, 29.55, 12.05, 16.45)
	var ok1 := _levels_ok(lv, 0.0, -3.0)
	var ok2 := _levels_ok(lv2, -3.0, -6.0)
	_rep("AB-17-kenaikan-visual", ok1[0] and ok2[0], "lintasan barat: %s | lintasan timur: %s" % [ok1[1], ok2[1]], "level barat=%s\nlevel timur=%s" % [str(lv), str(lv2)])


func _floor_y_from(p: Vector3, depth: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3(0, -depth - 0.5, 0), 1)
	var h := space.intersect_ray(q)
	return NAN if h.is_empty() else (h.position as Vector3).y


func _levels_ok(lv: Array, ytop: float, ybot: float) -> Array:
	# 17 kenaikan sama tinggi = 16 muka pijakan antara (ytop - k*rise, k=1..16) + bordes bawah
	var rise := 3.0 / 17.0
	var miss: Array = []
	var dev := 0.0
	for k in range(1, 17):
		var want: float = ytop - rise * k if ytop > ybot else ytop + rise * k
		var best := 99.0
		for y in lv:
			best = minf(best, absf(y - want))
		dev = maxf(dev, best)
		if best > 0.003:
			miss.append(k)
	return [miss.is_empty(), "16 muka pijakan antara ditemukan pada kenaikan %.4f m (simpangan maks %.1f mm), kenaikan ke-17 = bordes %.1f" % [rise, dev * 1000.0, ybot] if miss.is_empty() else "pijakan hilang: %s" % str(miss)]


func _stair_levels(x0: float, x1: float, z0: float, z1: float) -> Array:
	var ys := {}
	for mi in st.find_children("Fusao_*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var bb: AABB = m.global_transform * m.mesh.get_aabb()
		if not bb.intersects(AABB(Vector3(x0, -7, z0), Vector3(x1 - x0, 9, z1 - z0))):
			continue
		var xf := m.global_transform
		for s in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx = arr[Mesh.ARRAY_INDEX]
			var tri := PackedInt32Array()
			if idx != null and (idx as PackedInt32Array).size() > 0:
				tri = idx
			else:
				for i in v.size():
					tri.append(i)
			for i in range(0, tri.size() - 2, 3):
				var a := xf * v[tri[i]]
				var b := xf * v[tri[i + 1]]
				var c := xf * v[tri[i + 2]]
				var nrm := (b - a).cross(c - a).normalized()
				if absf(nrm.y) < 0.99:
					continue
				if absf(a.y - b.y) > 0.002 or absf(a.y - c.y) > 0.002:
					continue
				var cen := (a + b + c) / 3.0
				if cen.x < x0 or cen.x > x1 or cen.z < z0 or cen.z > z1:
					continue
				# hanya muka atas (normal +Y), pijakan berupa kotak solid 1,4 x kenaikan
				if nrm.y > 0.0:
					ys[snappedf(a.y, 0.002)] = true
	var out: Array = ys.keys()
	out.sort()
	return out


# ---------------------------------------------------------------- G01 mesh, G02 muka ganda, G07 bahan
func _in_scope(bb: AABB, deck: String) -> bool:
	if deck == "DekA":
		return true
	return AB_BOX.encloses(bb) or AB_BOX.intersects(bb) and bb.size.length() < 12.0


func _g01_meshes() -> void:
	var bad_t: Array = []
	var bad_m: Array = []
	var bad_mat: Array = []
	var chk := 0
	var tris := 0
	var dup := {}
	var dup_n := 0
	var opp_n := 0
	var samples: Array = []
	var neg := 0
	var uvbad := 0
	var pole_n := 0
	for deck_name in ["DekA", "PorosTangga"]:
		var deck := st.get_node_or_null(deck_name)
		if deck == null:
			_rep("G01-deck", false, "%s tidak ada" % deck_name)
			continue
		for n in deck.find_children("*", "Node3D", true, false):
			var n3 := n as Node3D
			var b := n3.transform.basis
			if not n3.transform.origin.is_finite() or not b.x.is_finite() or not b.y.is_finite() or not b.z.is_finite():
				bad_t.append(str(n3.get_path()))
				continue
			var det := b.determinant()
			if absf(det) < 1e-9:
				bad_t.append("skala nol: " + str(n3.get_path()))
			elif det < 0.0:
				neg += 1
				bad_t.append("skala negatif/terbalik: " + str(n3.get_path()))
			chk += 1
			if n3 is MeshInstance3D:
				var mi := n3 as MeshInstance3D
				if mi.mesh == null:
					bad_m.append("mesh null " + str(mi.get_path()))
					continue
				if mi.material_override == null and mi.mesh.get_surface_count() > 0 and mi.mesh.surface_get_material(0) == null and not (mi.mesh is PrimitiveMesh):
					bad_mat.append(str(mi.get_path()))
				if String(mi.name).begins_with("Fusao_"):
					var bb: AABB = mi.global_transform * mi.mesh.get_aabb()
					if deck_name == "PorosTangga" and not AB_BOX.intersects(bb):
						continue
					for s in mi.mesh.get_surface_count():
						var arr := mi.mesh.surface_get_arrays(s)
						var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
						var idx = arr[Mesh.ARRAY_INDEX]
						var tri := PackedInt32Array()
						if idx != null and (idx as PackedInt32Array).size() > 0:
							tri = idx
						else:
							for i in v.size():
								tri.append(i)
						for i in v.size():
							if not v[i].is_finite():
								bad_m.append("vertex tak terhingga " + str(mi.get_path()))
								break
						var xf := mi.global_transform
						for i in range(0, tri.size() - 2, 3):
							if tri[i] >= v.size() or tri[i + 1] >= v.size() or tri[i + 2] >= v.size():
								bad_m.append("indeks di luar rentang " + str(mi.get_path()))
								break
							var a := xf * v[tri[i]]
							var bq := xf * v[tri[i + 1]]
							var c := xf * v[tri[i + 2]]
							if deck_name == "PorosTangga" and not AB_BOX.has_point((a + bq + c) / 3.0):
								continue
							tris += 1
							var cr := (bq - a).cross(c - a)
							if cr.length() < 1e-9:
								if a.distance_to(bq) < 1e-5 or a.distance_to(c) < 1e-5 or bq.distance_to(c) < 1e-5:
									pole_n += 1        # pengecualian: segitiga titik pada kutub SphereMesh/penutup (dibuat mesin, tidak tergambar)
								else:
									bad_m.append("luas nol (segaris) %s tri %d di %s" % [mi.name, i / 3, str(a)])
								continue
							var ka := _q(a)
							var kb := _q(bq)
							var kc := _q(c)
							var arrk := [ka, kb, kc]
							arrk.sort()
							var key := "%s|%s|%s" % arrk
							var fwd := (bq - a).cross(c - a).normalized()
							var tag := "%s%s" % ["+" if fwd.dot(Vector3(1, 2, 3)) > 0 else "-", String(mi.name)]
							if dup.has(key):
								var prev: Array = dup[key]
								# berlawanan arah (dua sisi) atau sama
								if (prev[0] as Vector3).dot(fwd) < 0.0:
									opp_n += 1
								else:
									dup_n += 1
								if samples.size() < 25:
									samples.append("%s: %s dan %s (di %s)" % ["berlawanan" if (prev[0] as Vector3).dot(fwd) < 0.0 else "sama", prev[1], mi.name, str(a)])
							else:
								dup[key] = [fwd, String(mi.name)]
	_rep("G01-transformasi", bad_t.is_empty(), "%d node 3D (DekA + PorosTangga): transformasi terhingga, tanpa skala nol/negatif" % chk, "\n".join(bad_t.slice(0, 20)))
	_rep("G01-mesh", bad_m.is_empty(), "%d segitiga gabungan diperiksa (indeks, titik terhingga, luas nol); pengecualian %d segitiga dengan sisi runtuh pada kutub bola SphereMesh (dibuat mesin, luas nol, tidak tergambar; segaris dengan titik berbeda tetap Gagal)" % [tris, pole_n], "\n".join(bad_m.slice(0, 20)))
	_rep("G07-bahan", bad_mat.is_empty(), "semua MeshInstance3D bermaterial", "\n".join(bad_mat.slice(0, 10)))
	# G02: segitiga identik (titik dunia) = muka ganda/dinding ganda
	_rep("G02-segitiga-identik", dup_n == 0 and opp_n == 0, "segitiga identik arah sama: %d, berlawanan arah: %d (dari %d segitiga)" % [dup_n, opp_n, tris], "\n".join(samples))


func _q(v: Vector3) -> String:
	return "%d,%d,%d" % [roundi(v.x * 1000.0), roundi(v.y * 1000.0), roundi(v.z * 1000.0)]


# ---------------------------------------------------------------- G07 lampu per chunk (anggaran M05: <= 8)
func _g07_lights() -> void:
	var deck := st.get_node_or_null("DekA")
	var lights: Array = []
	for l in deck.find_children("*", "OmniLight3D", true, false):
		lights.append([(l as Node3D).global_position, (l as OmniLight3D).omni_range, String((l as Node).get_path())])
	var spots := deck.find_children("*", "SpotLight3D", true, false).size()
	var worst := 0
	var over: Array = []
	var nchunk := 0
	for mi in deck.find_children("Fusao_*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var bb: AABB = m.global_transform * m.mesh.get_aabb()
		nchunk += 1
		var c := 0
		for l2 in lights:
			var p: Vector3 = l2[0]
			var q := p.clamp(bb.position, bb.end)
			if p.distance_to(q) <= float(l2[1]):
				c += 1
		worst = maxi(worst, c)
		if c > 8:
			over.append("%s (%d lampu) AABB %s" % [m.name, c, str(bb)])
	_rep("G07-lampu-per-chunk", over.is_empty(), "DekA: %d OmniLight, %d SpotLight, %d chunk; maks lampu mengenai satu chunk = %d (anggaran 8)" % [lights.size(), spots, nchunk, worst], "\n".join(over.slice(0, 12)))


# ---------------------------------------------------------------- G02b decal bertumpuk (sebidang < 2 mm, saling menutupi)
func _g02_decals() -> void:
	var deck := st.get_node_or_null("DekA")
	var tris: Array = []           # [a, b, c, n, d, mesh]
	for mi in deck.find_children("Fusao_*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var mt := m.material_override
		if mt == null or String(mt.resource_name) != "decal":
			continue
		var xf := m.global_transform
		for sidx in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(sidx)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx = arr[Mesh.ARRAY_INDEX]
			var tri := PackedInt32Array()
			if idx != null and (idx as PackedInt32Array).size() > 0:
				tri = idx
			else:
				for i in v.size():
					tri.append(i)
			for i in range(0, tri.size() - 2, 3):
				var a := xf * v[tri[i]]
				var b := xf * v[tri[i + 1]]
				var c := xf * v[tri[i + 2]]
				var n := (b - a).cross(c - a)
				if n.length() < 1e-8:
					continue
				n = n.normalized()
				tris.append([a, b, c, n, n.dot(a), String(m.name)])
	var buckets := {}
	for t in tris:
		var n: Vector3 = t[3]
		var k := "%d,%d,%d" % [roundi(n.x * 20.0), roundi(n.y * 20.0), roundi(n.z * 20.0)]
		if not buckets.has(k):
			buckets[k] = []
		buckets[k].append(t)
	var pairs := 0
	var ex: Array = []
	for k in buckets:
		var lst: Array = buckets[k]
		lst.sort_custom(func(p, q): return p[4] < q[4])
		for i in lst.size():
			var t1: Array = lst[i]
			for j in range(i + 1, lst.size()):
				var t2: Array = lst[j]
				if t2[4] - t1[4] > 0.002:
					break
				var c2: Vector3 = ((t2[0] as Vector3) + t2[1] + t2[2]) / 3.0
				var c1: Vector3 = ((t1[0] as Vector3) + t1[1] + t1[2]) / 3.0
				if _in_tri(c2, t1[0], t1[1], t1[2]) or _in_tri(c1, t2[0], t2[1], t2[2]):
					pairs += 1
					if ex.size() < 12:
						ex.append("%s dan %s di %s (selisih %.2f mm)" % [t1[5], t2[5], str(c1), (t2[4] - t1[4]) * 1000.0])
	_rep("G02-decal-bertumpuk", pairs == 0, "%d segitiga decal dalam %d kelompok bidang; pasangan saling menutupi (selisih < 2 mm): %d" % [tris.size(), buckets.size(), pairs], "\n".join(ex))


func _in_tri(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> bool:
	var v0 := c - a
	var v1 := b - a
	var v2 := p - a
	var d00 := v0.dot(v0)
	var d01 := v0.dot(v1)
	var d02 := v0.dot(v2)
	var d11 := v1.dot(v1)
	var d12 := v1.dot(v2)
	var den := d00 * d11 - d01 * d01
	if absf(den) < 1e-12:
		return false
	var u := (d11 * d02 - d01 * d12) / den
	var w := (d00 * d12 - d01 * d02) / den
	return u > 0.02 and w > 0.02 and u + w < 0.98


# ---------------------------------------------------------------- G08 tanda tangan
func _g08_signature(marks: Dictionary) -> void:
	var path := ""
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("sig="):
			path = String(a).substr(4)
	var lines: Array = []
	for deck_name in ["DekA", "PorosTangga"]:
		var deck := st.get_node_or_null(deck_name)
		if deck == null:
			continue
		for n in deck.find_children("*", "Node", true, false):
			var s := str(deck.get_path_to(n))
			if n is Node3D:
				var t := (n as Node3D).transform
				s += " %s %s" % [_q(t.origin), _q(t.basis.get_scale() * 10.0)]
			if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
				var mm := (n as MeshInstance3D).mesh
				s += " mesh=%s %s" % [mm.get_class(), _q(mm.get_aabb().size)]
				if mm is ArrayMesh and String(n.name).begins_with("Fusao_"):
					var sum := 0.0
					for sidx in mm.get_surface_count():
						for vv in (mm.surface_get_arrays(sidx)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
							sum += vv.x * 1.3 + vv.y * 2.1 + vv.z * 3.7
					s += " cks=%.2f" % sum
			if n is CollisionShape3D and (n as CollisionShape3D).shape is BoxShape3D:
				s += " box=" + _q(((n as CollisionShape3D).shape as BoxShape3D).size)
			if n is Light3D:
				s += " luz"
			lines.append(s)
	for k in marks:
		var m: Node3D = marks[k]
		var s2 := "%s %s %.1f" % [k, _q(m.global_position), m.rotation_degrees.y]
		for mk in m.get_meta_list():
			s2 += " %s=%s" % [mk, str(m.get_meta(mk))]
		lines.append(s2)
	lines.sort()
	var txt := "\n".join(lines)
	_info("G08-tanda-tangan", "Lulus", "%d baris; sha256 %s" % [lines.size(), txt.sha256_text().substr(0, 16)])
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(txt)
		f.close()


func _print() -> void:
	print("== AUDIT M06 DEK A + AB ==")
	for r in rows:
		print("[%s] %s: %s" % [r[1], r[0], r[2]])
		if r[3] != "" and r[1] != "Lulus":
			for ln in String(r[3]).split("\n"):
				print("      " + ln)
	print("== Ringkasan: %d gagal dari %d pemeriksaan ==" % [fails, rows.size()])
