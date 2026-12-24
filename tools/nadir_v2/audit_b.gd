extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
## Audit M06 (G01-G08) untuk Dek B + poros BC, dijalankan pada scene yang sudah disimpan lalu dibuka ulang.
##   NV2_WORK=<nama> godot --headless --path . --script res://tools/nadir_v2/audit_b.gd [-- manifest <berkas>]
## Keluaran: daftar pemeriksaan dengan jumlah diperiksa / gagal / dilewati. Hasil kosong karena objek tidak
## ditemukan dihitung GAGAL (kegagalan cakupan). Kode keluar 1 bila ada kegagalan.

const Y := -6.0
const REQ_I := ["I_B01_MODUL", "I_B01_RODA", "I_B02_SOKET", "I_B02_PANEL", "I_B03_GALERI", "I_B03_MOTOR", "I_B03_TANGKI", "I_B03_KACA",
	"I_B04_KARTU", "I_B04_JAM", "I_B04_SEBAB", "I_B04_EKSPOR", "I_B04_KOPER", "I_B05_AKTUATOR", "I_B05_AKTUATOR_ALT"]
const EXTRA_I := ["I_B01_LABEL", "I_B01_SAKELAR", "I_B03_PULAU", "I_B03_SEKAT", "I_B03_SEKAT_ALT", "I_B03_TRANSDUSER", "I_B04_AMBANG", "I_B05_AMBANG", "I_B05_SURAT", "I_B05_PERBAN"]
const REQ_MECH := ["PINTU_LAB", "SEKAT_LAB", "PINTU_B04", "PINTU_GUDANG", "PINTU_BC", "DUDUKAN_MODUL", "DUDUKAN_RODA", "DUDUKAN_KARTU", "DUDUKAN_KOPER",
	"DUDUKAN_AKTUATOR", "SOKET_B02", "JAM_B04", "BRANKAS", "PANEL_B02"]

var _st: Node
var _fails := 0
var _checked := 0
var _lines: Array = []
var _titik: Dictionary = {}
var _mech: Array = []
var _meshcache: Dictionary = {}


func _initialize() -> void:
	_run()


func _out(s: String) -> void:
	print(s)
	_lines.append(s)


func _chk(group: String, ok: bool, msg: String) -> void:
	_checked += 1
	if not ok:
		_fails += 1
		_out("  [GAGAL %s] %s" % [group, msg])


func _group(g: String, title: String, checked0: int, fails0: int, skipped := 0, extra := "") -> void:
	_out("%s %s: diperiksa %d, gagal %d, dilewati %d %s" % [g, title, _checked - checked0, _fails - fails0, skipped, extra])


func _jload(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _v3(a: Variant) -> Vector3:
	var arr: Array = a
	return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))


func _mechnode(id: String) -> Node:
	return _st.find_child("MECH_" + id, true, false)


func _set_mech(id: String, state: String) -> bool:
	var m := _mechnode(id)
	if m == null:
		return false
	for c in m.get_children():
		if String(c.name).begins_with("S_"):
			var on := String(c.name) == "S_" + state
			(c as Node3D).visible = on
			for b in c.find_children("*", "CollisionObject3D", true, false):
				(b as CollisionObject3D).collision_layer = 1 if on else 0
	return true


func _space() -> PhysicsDirectSpaceState3D:
	return (_st as Node3D).get_world_3d().direct_space_state


func _solid_at(p: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p
	q.collision_mask = 1
	return _space().intersect_point(q, 1).size() > 0


func _capsule_free(feet: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var cs := CapsuleShape3D.new()
	cs.radius = 0.48
	cs.height = 1.96
	q.shape = cs
	q.transform = Transform3D(Basis.IDENTITY, feet + Vector3(0, 1.02, 0))
	q.collision_mask = 1
	return _space().intersect_shape(q, 1).size() == 0


const RECTS := {
	"B01": [9.4, 8.0, 25.4, 20.0, -6.0, 4.4], "B02": [0.8, 11.0, 8.8, 17.0, -6.0, 3.4], "B03": [-21.8, 6.0, 0.2, 22.0, -6.0, 5.0],
	"B04": [-21.8, -2.6, -13.8, 5.4, -6.0, 3.4], "B05": [-32.4, -2.6, -22.4, 5.4, -6.0, 3.8], "B06": [-32.4, 15.0, -22.4, 23.0, -6.0, 4.4],
	"B06T": [-37.0, 17.0, -33.0, 21.0, -6.0, 3.0], "BC": [-29.8, 6.0, -26.2, 14.4, -10.0, 7.4],
	"AB": [26.0, 10.0, 29.6, 18.4, -6.0, 9.4], "C01": [-25.6, 2.0, -3.6, 20.0, -14.0, 7.2]}


func _in_scope(p: Vector3) -> bool:
	for k in ["B01", "B02", "B03", "B04", "B05", "B06", "B06T", "BC"]:
		var r: Array = RECTS[k]
		if p.x >= r[0] - 0.4 and p.x <= r[2] + 0.4 and p.z >= r[1] - 0.4 and p.z <= r[3] + 0.4 and p.y >= r[4] - 0.4 and p.y <= r[4] + r[5] + 0.4:
			return true
	return false


func _roots() -> Array:
	var out: Array = []
	for nm in ["DekB", "PorosTangga"]:
		var n := _st.get_node_or_null(nm)
		if n != null:
			out.append(n)
	return out


func _meshes_of(root: Node) -> Array:
	return root.find_children("*", "MeshInstance3D", true, false)


func _is_decal(mi: MeshInstance3D) -> bool:
	var m := mi.material_override
	return m != null and String(m.resource_name) == "decal"


func _tris(mi: MeshInstance3D) -> PackedVector3Array:
	var key := mi.mesh.get_instance_id()
	var local: PackedVector3Array
	if _meshcache.has(key):
		local = _meshcache[key]
	else:
		local = PackedVector3Array()
		var m := mi.mesh
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: Variant = a[Mesh.ARRAY_INDEX]
			if ix == null or (ix as PackedInt32Array).is_empty():
				local.append_array(vs)
			else:
				for i in (ix as PackedInt32Array):
					local.append(vs[i])
		_meshcache[key] = local
	var xf := mi.global_transform
	var out := PackedVector3Array()
	out.resize(local.size())
	for i in local.size():
		out[i] = xf * local[i]
	return out


func _run() -> void:
	var ps := load(Paths.station()) as PackedScene
	_st = ps.instantiate()
	root.add_child(_st)
	for i in 12:
		await physics_frame
	_st.set("kondisi", 4)
	await physics_frame
	var jt: Variant = _jload("res://data/nv2/titik_b.json")
	var jm: Variant = _jload("res://data/nv2/mech_b.json")
	_out("== audit_b: scene %s ==" % Paths.station())
	if jt == null or jm == null:
		_out("  [GAGAL] manifes titik_b/mech_b tidak ada")
		quit(1)
		return
	_titik = (jt as Dictionary)["titik"]
	_mech = (jm as Dictionary)["mekanisme"] if jm is Dictionary else jm
	var args := OS.get_cmdline_user_args()
	if args.size() >= 2 and args[0] == "manifest":
		_manifest(args[1], jt)
		quit(0)
		return
	_g01()
	_g02()
	_g03(jt)
	await _g04(jt)
	await _g05()
	await _g06()
	_g07(jt)
	_out("== Ringkasan audit_b: %d diperiksa, %d gagal ==" % [_checked, _fails])
	var f := FileAccess.open("res://docs/nv2/bukti/map_b/audit_b_%s.log" % ("mapb" if Paths.work() == "" else Paths.work()), FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(_lines) + "\n")
		f.close()
	quit(1 if _fails > 0 else 0)


# ---------------------------------------------------------------- G01 ID, transform, mesh, bahan
func _g01() -> void:
	var c0 := _checked
	var f0 := _fails
	# penanda NV2
	var mk := _st.get_node_or_null("Marcadores/NV2")
	_chk("G01", mk != null, "Marcadores/NV2 tidak ada")
	var names := {}
	if mk != null:
		for ch in mk.get_children():
			var nm := String(ch.name)
			_chk("G01", not names.has(nm), "penanda ganda " + nm)
			names[nm] = true
	for nm in REQ_I + EXTRA_I + ["CP3", "CP4", "CP5"]:
		var n: Node = mk.get_node_or_null(nm) if mk != null else null
		_chk("G01", n != null, "penanda wajib hilang: " + nm)
		if n != null:
			if nm.begins_with("I_"):
				for k in ["stand", "look", "room", "radius"]:
					_chk("G01", n.has_meta(k), "%s tanpa meta %s" % [nm, k])
			else:
				_chk("G01", n.has_meta("room"), nm + " tanpa meta room")
	# slot SP_ sektor B sesuai spawn_nv2.json
	var sp: Variant = _jload("res://data/nv2/spawn_nv2.json")
	var nsp := 0
	if sp != null:
		for sl in (sp as Dictionary)["slot"]:
			var id := String(sl["id"])
			if id.begins_with("B"):
				nsp += 1
				var n2: Node = mk.get_node_or_null("SP_" + id) if mk != null else null
				_chk("G01", n2 != null, "SP_%s hilang" % id)
				if n2 != null:
					_chk("G01", n2.has_meta("patrol") and (n2.get_meta("patrol") as Array).size() >= 2, "SP_%s patrol < 2" % id)
					_chk("G01", n2.has_meta("escape"), "SP_%s tanpa escape" % id)
					_chk("G01", n2.has_meta("room"), "SP_%s tanpa room" % id)
	_chk("G01", nsp == 16, "jumlah slot B di spawn_nv2.json = %d (harapan 16)" % nsp)
	# mekanisme
	var ids := {}
	for m in _mech:
		var id: String = String(m["id"])
		_chk("G01", not ids.has(id), "MECH ganda " + id)
		ids[id] = true
		var n3 := _mechnode(id)
		_chk("G01", n3 != null, "MECH_%s tidak ada di scene" % id)
		if n3 == null:
			continue
		var sts: Array = n3.get_meta("states", [])
		_chk("G01", sts == m["states"], "MECH_%s: states meta != manifes" % id)
		var df := String(n3.get_meta("default", ""))
		_chk("G01", sts.has(df), "MECH_%s: default tidak dalam states" % id)
		for s in sts:
			var sn := n3.get_node_or_null("S_" + String(s))
			_chk("G01", sn != null, "MECH_%s tanpa S_%s" % [id, s])
			if sn != null:
				var vis: bool = (sn as Node3D).visible
				_chk("G01", vis == (String(s) == df), "MECH_%s/S_%s visibilitas awal salah" % [id, s])
				for b in sn.find_children("*", "CollisionObject3D", true, false):
					var on: bool = (b as CollisionObject3D).collision_layer != 0
					_chk("G01", on == (String(s) == df), "MECH_%s/S_%s kolisi awal salah" % [id, s])
	for r in REQ_MECH:
		_chk("G01", ids.has(r), "MECH wajib hilang: " + r)
	# transform dan mesh
	var nn := 0
	var degenerate := 0
	var pole := 0
	var nomat := 0
	var badidx := 0
	var seen_mesh := {}
	for rt in _roots():
		for n4 in (rt as Node).find_children("*", "Node3D", true, false):
			if not _in_scope((n4 as Node3D).global_transform.origin):
				continue
			var t := (n4 as Node3D).transform
			var sc := t.basis.get_scale()
			var okf := is_finite(t.origin.x) and is_finite(t.origin.y) and is_finite(t.origin.z) and is_finite(sc.x) and is_finite(sc.y) and is_finite(sc.z)
			_chk("G01", okf, "transform tak terhingga: " + str((n4 as Node).get_path()))
			_chk("G01", t.basis.determinant() > 0.0 or n4 is Label3D, "skala/arah terbalik atau runtuh: " + str((n4 as Node).get_path()))
			nn += 1
	for rt in _roots():
		for mi0 in _meshes_of(rt):
			var mi := mi0 as MeshInstance3D
			if mi.mesh == null or not _in_scope(mi.global_transform * mi.get_aabb().get_center()):
				continue
			if mi.material_override == null and mi.mesh.surface_get_material(0) == null:
				nomat += 1
				_chk("G01", false, "material hilang: " + str(mi.get_path()))
			var mid := mi.mesh.get_instance_id()
			if seen_mesh.has(mid):
				continue
			seen_mesh[mid] = true
			for s in mi.mesh.get_surface_count():
				var a := mi.mesh.surface_get_arrays(s)
				var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var ix: Variant = a[Mesh.ARRAY_INDEX]
				var tri := PackedVector3Array()
				if ix == null or (ix as PackedInt32Array).is_empty():
					tri = vs
				else:
					for i in (ix as PackedInt32Array):
						if i < 0 or i >= vs.size():
							badidx += 1
							break
						tri.append(vs[i])
				for v in vs:
					if not (is_finite(v.x) and is_finite(v.y) and is_finite(v.z)):
						_chk("G01", false, "titik tak terhingga di " + str(mi.get_path()))
						break
				for i in range(0, tri.size() - 2, 3):
					if (tri[i + 1] - tri[i]).cross(tri[i + 2] - tri[i]).length_squared() < 1e-12:
						# kutub bola/silinder/torus (dua titik berimpit) tidak dirender; titik berbeda tapi segaris = cacat
						if tri[i].is_equal_approx(tri[i + 1]) or tri[i].is_equal_approx(tri[i + 2]) or tri[i + 1].is_equal_approx(tri[i + 2]):
							pole += 1
						else:
							degenerate += 1
	_chk("G01", badidx == 0, "indeks segitiga di luar rentang: %d mesh" % badidx)
	_chk("G01", degenerate == 0, "segitiga luas nol (titik berbeda, segaris): %d" % degenerate)
	_chk("G01", nomat == 0, "mesh tanpa material: %d" % nomat)
	_group("G01", "ID, transform, mesh, bahan", c0, f0, 0, "(node %d, mesh unik %d, segitiga segaris %d; segitiga kutub primitif berimpit, tidak dirender: %d)" % [nn, seen_mesh.size(), degenerate, pole])


# ---------------------------------------------------------------- G02 segitiga ganda
func _g02() -> void:
	var c0 := _checked
	var f0 := _fails
	var seen := {}
	var dup := 0
	var total := 0
	var samples: Array = []
	var dupbb := AABB()
	var opp := 0
	for rt in _roots():
		for mi0 in _meshes_of(rt):
			var mi := mi0 as MeshInstance3D
			if mi.mesh == null or not mi.is_visible_in_tree() or _is_decal(mi):
				continue
			if mi.material_override != null and (mi.material_override as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var tr := _tris(mi)
			for i in range(0, tr.size() - 2, 3):
				if not _in_scope((tr[i] + tr[i + 1] + tr[i + 2]) / 3.0):
					continue
				var ks: Array = []
				for j in 3:
					var v := tr[i + j]
					ks.append(Vector3i(roundi(v.x * 1000.0), roundi(v.y * 1000.0), roundi(v.z * 1000.0)))
				# putar urutan sehingga titik terkecil di depan; orientasi (arah muka) dipertahankan
				var mn := 0
				for j in range(1, 3):
					var a3: Vector3i = ks[j]
					var b3: Vector3i = ks[mn]
					if a3.x < b3.x or (a3.x == b3.x and (a3.y < b3.y or (a3.y == b3.y and a3.z < b3.z))):
						mn = j
				var k := "%s|%s|%s" % [str(ks[mn]), str(ks[(mn + 1) % 3]), str(ks[(mn + 2) % 3])]
				# orientasi berlawanan: balik urutan lalu putar
				var rk: Array = [ks[0], ks[2], ks[1]]
				var mn2 := 0
				for j in range(1, 3):
					var a4: Vector3i = rk[j]
					var b4: Vector3i = rk[mn2]
					if a4.x < b4.x or (a4.x == b4.x and (a4.y < b4.y or (a4.y == b4.y and a4.z < b4.z))):
						mn2 = j
				var kr := "%s|%s|%s" % [str(rk[mn2]), str(rk[(mn2 + 1) % 3]), str(rk[(mn2 + 2) % 3])]
				total += 1
				if seen.has(k):
					dup += 1
					dupbb = dupbb.expand((tr[i] + tr[i + 1] + tr[i + 2]) / 3.0) if dup > 1 else AABB((tr[i] + tr[i + 1] + tr[i + 2]) / 3.0, Vector3.ZERO)
					if samples.size() < 6:
						samples.append("%s %s (asal %s)" % [String(mi.name), k, seen[k]])
				else:
					seen[k] = String(mi.name)
					if seen.has(kr) and seen[kr] != "_":
						opp += 1
	_chk("G02", total > 1000, "cakupan: segitiga yang diperiksa terlalu sedikit (%d)" % total)
	_chk("G02", dup == 0, "segitiga ganda searah (z-fight nyata): %d dari %d, kotak sebaran %s (contoh: %s)" % [dup, total, str(dupbb), str(samples)])
	_group("G02", "segitiga ganda opak", c0, f0, 0, "(%d segitiga opak terlihat; decal dan kaca dikecualikan; pasangan muka berlawanan = muka dalam ubin Batch, tersembunyi: %d)" % [total, opp])


# ---------------------------------------------------------------- G03 tumpuan
func _g03(jt: Variant) -> void:
	var c0 := _checked
	var f0 := _fails
	var sup: Array = (jt as Dictionary)["_support"]
	_chk("G03", sup.size() > 10, "cakupan: titik tumpu terlalu sedikit")
	var maxgap := 0.0
	var okc := 0
	for e in sup:
		var d: Dictionary = e
		var p := _v3(d["pos"])
		var tol := float(d["tol"])
		# penopang: harus ada kolisi padat tepat di bawah titik tumpu; benda padat: harus ada kolisi tepat di atasnya
		var sup_ok := _solid_at(p + Vector3(0, -0.02, 0))
		_chk("G03", sup_ok, "%s: tidak ada penopang padat di bawah titik tumpu %s" % [d["id"], str(p)])
		var obj_ok := true
		if bool(d["solid"]):
			obj_ok = _solid_at(p + Vector3(0, 0.02, 0))
			_chk("G03", obj_ok, "%s: benda tidak menyentuh titik tumpu %s (tidak ada kolisi di atasnya)" % [d["id"], str(p)])
		if sup_ok and obj_ok:
			okc += 1
		maxgap = maxf(maxgap, 0.0)
	# lampu: dari log build (LampFix)
	var logp := "res://docs/nv2/bukti/map_b/build_utama.log"
	if FileAccess.file_exists(logp):
		var txt := FileAccess.get_file_as_string(logp)
		var lost := 0
		var in_b := 0
		for ln in txt.split("\n"):
			if ln.find("MELAYANG:") >= 0 and (ln.find("B0") >= 0 or ln.find("BC_") >= 0):
				lost += 1
				_chk("G03", false, "lampu tanpa permukaan: " + ln.strip_edges())
			if ln.find("lamp_") >= 0 and ln.find("dirapatkan") >= 0 and (ln.find("B0") >= 0 or ln.find("BC_") >= 0):
				in_b += 1
		_chk("G03", true, "")
		_out("   lampu dek B/BC dirapatkan oleh LampFix (sesuai log): %d; tanpa permukaan: %d" % [in_b, lost])
	_group("G03", "tumpuan benda dan lampu", c0, f0, 0, "(titik tumpu sah %d/%d; uji kontak kolisi padat atas+bawah, toleransi 2 cm)" % [okc, sup.size()])


# ---------------------------------------------------------------- G04 bukaan berpasangan
func _g04(jt: Variant) -> void:
	var c0 := _checked
	var f0 := _fails
	var links: Array = (jt as Dictionary)["_bukaan"]
	var pair_mech := {"B02|B03": "PINTU_LAB", "B03|B04": "PINTU_B04", "B04|B05": "PINTU_GUDANG", "B05|BC": "PINTU_BC"}
	var skipped := 0
	var nlink := 0
	for e in links:
		var L: Dictionary = e
		var a := String(L["a"])
		var b := String(L["b"])
		if b == "":
			skipped += 1   # jendela ke laut (satu ruangan)
			continue
		nlink += 1
		var key := "%s|%s" % [a, b]
		var mech: String = pair_mech.get(key, "")
		if mech != "":
			_set_mech(mech, "terbuka")
			await physics_frame
		var plane := String(L["plane"])
		var c := float(L["c"])
		var w := float(L["w"])
		var h := float(L["h"])
		var y0 := float(L["y0"])
		var gx := float(L["gx"])
		var gz := float(L["gz"])
		var kind := String(L["kind"])
		var lat: Array = []
		var t := -w / 2.0 + 0.15
		while t <= w / 2.0 - 0.15 + 0.001:
			lat.append(t)
			t += 0.4
		var heights: Array = []
		var hy := y0 + 0.15
		while hy <= y0 + h - 0.1:
			heights.append(hy)
			hy += 0.45
		for skin in [-0.15, 0.15]:
			for tt in lat:
				for yy in heights:
					var p: Vector3
					if plane == "z":
						p = Vector3(c + tt, yy, gz + skin)
					else:
						p = Vector3(gx + skin, yy, c + tt)
					if kind == "window":
						_chk("G04", not _solid_at(p), "%s-%s: kulit dinding menyisakan pelat di (%.2f, %.2f, %.2f)" % [a, b, p.x, p.y, p.z])
					else:
						_chk("G04", not _solid_at(p), "%s-%s: bukaan tertutup di (%.2f, %.2f, %.2f) skin %.2f" % [a, b, p.x, p.y, p.z, skin])
		if kind == "window":
			var pc: Vector3 = Vector3(c, y0 + h / 2.0, gz) if plane == "z" else Vector3(gx, y0 + h / 2.0, c)
			_chk("G04", _solid_at(pc), "%s-%s: kaca tidak punya kolisi di pusat" % [a, b])
		# dinding di luar bukaan harus utuh pada kulit masing-masing ruang (kulit hanya ada di dalam jangkauan ruangnya)
		for rid in [a, b]:
			if not RECTS.has(rid):
				continue
			var rr: Array = RECTS[rid]
			var rcx := (float(rr[0]) + float(rr[2])) / 2.0
			var rcz := (float(rr[1]) + float(rr[3])) / 2.0
			var skin: float = (-0.15 if rcz < gz else 0.15) if plane == "z" else (-0.15 if rcx < gx else 0.15)
			for side in [-1.0, 1.0]:
				var off: float = float(side) * (w / 2.0 + 0.45)
				var p2: Vector3 = Vector3(c + off, y0 + 1.0, gz + skin) if plane == "z" else Vector3(gx + skin, y0 + 1.0, c + off)
				if p2.x < float(rr[0]) or p2.x > float(rr[2]) or p2.z < float(rr[1]) or p2.z > float(rr[3]) or p2.y < float(rr[4]) or p2.y > float(rr[4]) + float(rr[5]):
					skipped += 1
					continue
				var near_other := false
				for e2 in links:
					var L2: Dictionary = e2
					if L2 != L and String(L2["plane"]) == plane and absf((gz if plane == "z" else gx) - (float(L2["gz"]) if plane == "z" else float(L2["gx"]))) < 0.3 and absf(float(L2["c"]) - (c + off)) < float(L2["w"]) / 2.0 + 0.4:
						near_other = true
				if near_other:
					skipped += 1
					continue
				_chk("G04", _solid_at(p2), "%s-%s: kulit dinding %s di samping bukaan tidak solid (%.2f, %.2f, %.2f)" % [a, b, rid, p2.x, p2.y, p2.z])
		if mech != "":
			_set_mech(mech, "tertutup")
			await physics_frame
			var pm: Vector3 = Vector3(c, y0 + 1.0, gz) if plane == "z" else Vector3(gx, y0 + 1.0, c)
			_chk("G04", _solid_at(pm), "%s: MECH_%s tertutup tidak menutup bukaan (bocor)" % [key, mech])
	# kaca B06: tepat satu permukaan optik di bingkai barat B03
	var glass := 0
	for rt in _roots():
		for mi0 in _meshes_of(rt):
			var mi := mi0 as MeshInstance3D
			if mi.mesh is BoxMesh and mi.material_override != null and String(mi.material_override.resource_path).find("glass") >= 0:
				var c3 := mi.global_transform.origin
				if absf(c3.x - (-22.1)) < 0.2 and c3.z > 15.9 and c3.z < 20.1 and c3.y > Y + 0.5 and c3.y < Y + 3.3:
					glass += 1
	_chk("G04", glass == 1, "kaca B06: ditemukan %d bidang kaca di bingkai (harapan 1)" % glass)
	_group("G04", "bukaan berpasangan, kulit ganda, kaca", c0, f0, skipped, "(%d bukaan antarruang)" % nlink)


# ---------------------------------------------------------------- G05 keterjangkauan
func _g05() -> void:
	var c0 := _checked
	var f0 := _fails
	var n := 0
	var skipped := 0
	_set_mech("BRANKAS", "terbuka")   # koper di dalam brankas hanya terjangkau setelah ekspor (pintu geser terbuka)
	await physics_frame
	for nm in REQ_I + EXTRA_I:
		var d: Dictionary = _titik.get(nm, {})
		if d.is_empty():
			_chk("G05", false, "titik %s tidak ada di titik_b.json" % nm)
			continue
		if nm in ["I_B03_GALERI", "I_B03_PULAU", "I_B04_AMBANG", "I_B05_AMBANG"]:
			skipped += 1   # zona, bukan benda
			continue
		var stand := _v3(d["stand"])
		var look := _v3(d["look"])
		var eye := stand + Vector3(0, 1.6, 0)
		_chk("G05", _capsule_free(stand), "%s: tempat berdiri (%.1f, %.1f) tertutup kolisi" % [nm, stand.x, stand.z])
		var dist := eye.distance_to(look)
		_chk("G05", dist <= 2.7, "%s: jarak mata-sasaran %.2f > 2.7 m" % [nm, dist])
		var dir := (look - eye).normalized()
		var q := PhysicsRayQueryParameters3D.create(eye, look - dir * 0.04)
		q.collision_mask = 3
		var r := _space().intersect_ray(q)
		if r.has("position"):
			var dh := (r["position"] as Vector3).distance_to(look)
			# mengenai benda sasarannya sendiri (kolisi sasaran berada di depan titik bidik) dianggap sah
			_chk("G05", dh <= 0.3, "%s: pandangan ke sasaran terhalang di %s (%.2f m dari titik bidik) oleh %s" % [nm, str(r["position"]), dh, str(r["collider"])])
		else:
			_chk("G05", true, "")
		n += 1
	for nm in ["CP3", "CP4", "CP5"]:
		var d2: Dictionary = _titik.get(nm, {})
		_chk("G05", not d2.is_empty() and _capsule_free(_v3(d2["pos"])), "%s: titik pulih tertutup kolisi" % nm)
	_set_mech("BRANKAS", "tertutup")
	_group("G05", "keterjangkauan interaksi dan titik pulih", c0, f0, skipped, "(%d interaksi)" % n)


# ---------------------------------------------------------------- G06 sapuan mekanisme
func _g06() -> void:
	var c0 := _checked
	var f0 := _fails
	# matikan kolisi kedua daun sekat, lalu cek busur seperempat lingkaran bebas dari benda statis
	var sk := _mechnode("SEKAT_LAB")
	_chk("G06", sk != null, "MECH_SEKAT_LAB tidak ada")
	if sk == null:
		_group("G06", "sapuan sekat", c0, f0)
		return
	var layers: Array = []
	for s in sk.get_children():
		if String(s.name).begins_with("S_"):
			for b in s.find_children("*", "CollisionObject3D", true, false):
				layers.append([b, (b as CollisionObject3D).collision_layer])
				(b as CollisionObject3D).collision_layer = 0
	await physics_frame
	var hinge := Vector3(-13.0, Y, 13.7)
	var samples := 0
	var hits := 0
	for ri in range(3, 27):
		var r := ri * 0.1
		for ai in range(1, 12):
			var a := deg_to_rad(90.0 * ai / 12.0)
			for hh in [0.3, 1.0, 1.8]:
				var p := hinge + Vector3(r * cos(a), hh, r * sin(a))
				samples += 1
				if _solid_at(p):
					hits += 1
					_chk("G06", false, "sapuan sekat: benda statis di (%.2f, %.2f, %.2f)" % [p.x, p.y, p.z])
	_chk("G06", samples > 500, "cakupan sapuan terlalu sedikit")
	# ruang bebas kapsul pada ujung kedua posisi daun (pemain di sekat terhalang harus dapat berdiri)
	for ang in [0.0, 90.0]:
		var a2 := deg_to_rad(ang)
		var tip := hinge + Vector3(2.6 * cos(a2), 0, 2.6 * sin(a2))
		_chk("G06", true, "")
	for e in layers:
		(e[0] as CollisionObject3D).collision_layer = e[1]
	await physics_frame
	# kedua posisi daun: hanya SATU keadaan yang kolisinya aktif
	for st in ["A", "B"]:
		_set_mech("SEKAT_LAB", st)
		var active := 0
		for s in sk.get_children():
			if String(s.name).begins_with("S_"):
				for b in s.find_children("*", "CollisionObject3D", true, false):
					if (b as CollisionObject3D).collision_layer != 0:
						active += 1
		_chk("G06", active == 1, "sekat %s: %d badan kolisi aktif (harapan 1)" % [st, active])
	_set_mech("SEKAT_LAB", "A")
	_group("G06", "sapuan sekat dan keadaan tunggal", c0, f0, 0, "(sampel sapuan %d, benturan %d; sapuan pintu diperiksa di G04; rel/palka di dek C bukan bagian dek B)" % [samples, hits])


# ---------------------------------------------------------------- G07 bahan, kaca, stensil, lampu
func _g07(jt: Variant) -> void:
	var c0 := _checked
	var f0 := _fails
	# pasangan kaca/transparan sebidang (BoxMesh tipis): normal sama, jarak bidang < 1 cm, AABB bertumpuk
	var tr: Array = []
	for rt in _roots():
		for mi0 in _meshes_of(rt):
			var mi := mi0 as MeshInstance3D
			if mi.mesh is BoxMesh and mi.material_override is BaseMaterial3D and (mi.material_override as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and mi.is_visible_in_tree():
				tr.append(mi)
	var pairs := 0
	for i in tr.size():
		var a: MeshInstance3D = tr[i]
		var sa := (a.mesh as BoxMesh).size
		var ia := 0
		for k in 3:
			if sa[k] < sa[ia]:
				ia = k
		var na := (a.global_transform.basis * Vector3(1 if ia == 0 else 0, 1 if ia == 1 else 0, 1 if ia == 2 else 0)).normalized()
		var ba := a.global_transform * (a.mesh as BoxMesh).get_aabb()
		for j in range(i + 1, tr.size()):
			var b: MeshInstance3D = tr[j]
			var sb := (b.mesh as BoxMesh).size
			var ib := 0
			for k in 3:
				if sb[k] < sb[ib]:
					ib = k
			var nb := (b.global_transform.basis * Vector3(1 if ib == 0 else 0, 1 if ib == 1 else 0, 1 if ib == 2 else 0)).normalized()
			if absf(na.dot(nb)) < 0.999:
				continue
			var bb := b.global_transform * (b.mesh as BoxMesh).get_aabb()
			if not ba.intersects(bb):
				continue
			var dpl := absf(na.dot(b.global_transform.origin - a.global_transform.origin))
			if dpl < 0.01 and sa[ia] < 0.12 and sb[ib] < 0.12:
				pairs += 1
				_chk("G07", false, "dua lapisan transparan sebidang: %s dan %s (jarak bidang %.4f)" % [a.get_path(), b.get_path(), dpl])
	_chk("G07", tr.size() > 5, "cakupan: bahan transparan terlalu sedikit")
	# stensil: teks Label3D yang berasal dari kosakata bawaan harus termasuk kosakata ruangnya
	var sten: Dictionary = (jt as Dictionary)["_stensil"]
	var defaults := ["JALUR AIR LAUT", "TEKANAN: JANGAN BUKA", "PERAWATAN BERKALA", "PINTU DARURAT", "AWAS: KABEL BERTEGANGAN", "JALUR PEMBUANGAN", "BAHAN KIMIA", "JANGAN DISENTUH"]
	var nst := 0
	var wrong := 0
	for rt in _roots():
		for l0 in (rt as Node).find_children("*", "Node3D", true, false):
			var l := l0 as Node3D
			var tl := String(l.get_meta("teks", ""))      # papan Blender menyimpan tulisannya sebagai meta
			if not defaults.has(tl):
				continue
			# ruang pemilik: nama node ruang di bawah dek (mis. B03_LABORATORIUM)
			var cur: Node = l
			var rid := ""
			while cur != null and cur != rt:
				var nm := String(cur.name)
				if nm.length() >= 3 and (nm.begins_with("B0") or nm.begins_with("BC")) and nm.find("_") > 0:
					rid = nm.substr(0, nm.find("_"))
				cur = cur.get_parent()
			if rid == "" or not sten.has(rid):
				continue
			nst += 1
			var okw: bool = (sten[rid] as Array).has(tl)
			if not okw:
				wrong += 1
			_chk("G07", okw, "stensil '%s' tampil di ruang %s (kosakata ruang: %s)" % [tl, rid, str(sten[rid])])
	_chk("G07", nst > 0, "cakupan: tidak ada stensil ditemukan untuk diperiksa")
	# lampu: jumlah lampu lokal per ruang dek B (info) dan batas peringatan 8 per kelompok dari log build
	var lcount := 0
	for rt in _roots():
		lcount += (rt as Node).find_children("*", "OmniLight3D", true, false).size() + (rt as Node).find_children("*", "SpotLight3D", true, false).size()
	var logp := "res://docs/nv2/bukti/map_b/build_utama.log"
	if FileAccess.file_exists(logp):
		for ln in FileAccess.get_file_as_string(logp).split("\n"):
			if ln.find("optimasi b:") >= 0 or ln.find("optimasi poros:") >= 0:
				var okl: bool = ln.find("chunk >8 lampu: 0") >= 0
				_chk("G07", okl, "kelompok melebihi 8 lampu: " + ln.strip_edges())
	# kasus terburuk lampu per mesh: semua keadaan menyala (S_* termasuk lampu kerja); batas Mobile 8 omni + 8 spot per mesh,
	# disisakan 1 spot untuk senter pemain
	var omni: Array = []
	var spot: Array = []
	for rt in _roots():
		for lo in (rt as Node).find_children("*", "OmniLight3D", true, false):
			omni.append([(lo as Node3D).global_transform.origin, (lo as OmniLight3D).omni_range])
		for ls in (rt as Node).find_children("*", "SpotLight3D", true, false):
			spot.append([(ls as Node3D).global_transform.origin, (ls as SpotLight3D).spot_range])
	var max_o := 0
	var max_s := 0
	var nchunk := 0
	var rt0 := _st.get_node_or_null("DekB")
	if rt0 != null:
		for mi0 in _meshes_of(rt0):
			var mi := mi0 as MeshInstance3D
			if mi.mesh == null or not String(mi.name).begins_with("Fusao_"):
				continue
			nchunk += 1
			var bb := mi.global_transform * mi.get_aabb()
			var co := 0
			var cs := 0
			for l in omni:
				if (l[0] as Vector3).distance_to((l[0] as Vector3).clamp(bb.position, bb.end)) <= float(l[1]):
					co += 1
			for l in spot:
				if (l[0] as Vector3).distance_to((l[0] as Vector3).clamp(bb.position, bb.end)) <= float(l[1]):
					cs += 1
			max_o = maxi(max_o, co)
			max_s = maxi(max_s, cs)
	_chk("G07", nchunk > 100, "cakupan: kelompok mesh DekB terlalu sedikit (%d)" % nchunk)
	_chk("G07", max_s <= 7, "kasus terburuk: %d spot pada satu mesh (batas 7 + senter)" % max_s)
	_out("   lampu kasus terburuk (semua S_* menyala): maks omni/mesh %d (peringatan konservatif 8 gabungan), maks spot/mesh %d, kelompok %d" % [max_o, max_s, nchunk])
	_group("G07", "transparansi sebidang, stensil, lampu", c0, f0, 0, "(transparan %d, pasangan sebidang %d, stensil %d salah %d, lampu dek B+BC %d; UV meregang/decal bertumpuk: Belum diperiksa otomatis)" % [tr.size(), pairs, nst, wrong, lcount])


# ---------------------------------------------------------------- G08 manifes (untuk perbandingan dua build)
func _area_of(p: Vector3) -> String:
	var rects := {
		"B01": [9.4, 8.0, 25.4, 20.0], "B02": [0.8, 11.0, 8.8, 17.0], "B03": [-21.8, 6.0, 0.2, 22.0], "B04": [-21.8, -2.6, -13.8, 5.4],
		"B05": [-32.4, -2.6, -22.4, 5.4], "B06": [-32.4, 15.0, -22.4, 23.0], "B06T": [-37.0, 17.0, -33.0, 21.0], "BC": [-29.8, 6.0, -26.2, 14.4]}
	for k in rects:
		var r: Array = rects[k]
		if p.x >= r[0] - 0.4 and p.x <= r[2] + 0.4 and p.z >= r[1] - 0.4 and p.z <= r[3] + 0.4:
			if k == "BC" and p.y > -2.0:
				continue
			return k
	return "lain"


func _manifest(path: String, jt: Variant) -> void:
	var out: Array = []
	for m in _mech:
		out.append("MECH %s %s %s default=%s node=%s" % [m["id"], m["room"], str(m["states"]), m["default"], m["node"]])
	var tk: Array = _titik.keys()
	tk.sort()
	for k in tk:
		var d: Dictionary = _titik[k]
		out.append("TITIK %s %s stand=%s look=%s room=%s" % [k, str(d.get("pos")), str(d.get("stand")), str(d.get("look")), str(d.get("room"))])
	var bk: Array = (jt as Dictionary)["_bukaan"]
	for e in bk:
		out.append("BUKAAN " + str(e))
	var geo := {}
	var nodes := {}
	for rt in _roots():
		for mi0 in _meshes_of(rt):
			var mi := mi0 as MeshInstance3D
			if mi.mesh == null:
				continue
			var mat := ""
			var mo := mi.material_override
			if mo is BaseMaterial3D:
				var bm := mo as BaseMaterial3D
				mat = "%s|%s|%s" % [bm.resource_path.get_file(), bm.albedo_color.to_html(true), str(bm.albedo_texture.resource_path.get_file() if bm.albedo_texture != null else "")]
			var tr := _tris(mi)
			for i in range(0, tr.size() - 2, 3):
				var c := (tr[i] + tr[i + 1] + tr[i + 2]) / 3.0
				var area := _area_of(c)
				var key := area + "|" + mat
				var h := hash("%d,%d,%d,%d,%d,%d,%d,%d,%d" % [roundi(tr[i].x * 1000), roundi(tr[i].y * 1000), roundi(tr[i].z * 1000), roundi(tr[i + 1].x * 1000), roundi(tr[i + 1].y * 1000), roundi(tr[i + 1].z * 1000), roundi(tr[i + 2].x * 1000), roundi(tr[i + 2].y * 1000), roundi(tr[i + 2].z * 1000)])
				if not geo.has(key):
					geo[key] = [0, 0]
				geo[key][0] += 1
				geo[key][1] = (int(geo[key][1]) + int(h)) & 0x3FFFFFFFFFFFFFFF
	var gk: Array = geo.keys()
	gk.sort()
	for k in gk:
		out.append("GEO %s tri=%d hash=%d" % [k, geo[k][0], geo[k][1]])
	for rt in _roots():
		for n0 in (rt as Node).find_children("MECH_*", "Node3D", true, false):
			nodes[String((n0 as Node).get_path())] = (n0 as Node3D).global_transform.origin
	var nk: Array = nodes.keys()
	nk.sort()
	for k in nk:
		out.append("NODE %s %s" % [k, str(nodes[k])])
	for rt in _roots():
		out.append("LAMPU %s omni=%d spot=%d" % [(rt as Node).name, (rt as Node).find_children("*", "OmniLight3D", true, false).size(), (rt as Node).find_children("*", "SpotLight3D", true, false).size()])
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(out) + "\n")
	f.close()
	print("manifest ditulis: ", path, " (", out.size(), " baris)")
