extends "res://tools/nadir_v2/audit_int.gd"
## G02 cepat untuk dek baru peta V3. Aturan sama dengan audit_int.gd (2,5 mm, >= 4 cm2, pengecualian sama), tetapi segitiga dikelompokkan
## juga per sel ruang 1 m sehingga selesai dalam hitungan menit. Tiap dek diperiksa bersama ruang V2 yang disambungnya:
##   dek=h (+ A02)   dek=r (+ B05)   dek=m (+ C01)      -> boleh dijalankan paralel, satu proses per dek
##   NV2_WORK=v3 godot --headless --path . --script res://tools/nadir_v2/audit_g02_v3.gd -- dek=h
## Satu pengecualian tambahan: muka yang sisi tampaknya menghadap ke dalam lantai/dinding padat (alas benda) tidak pernah terlihat.
## Juga merinci segitiga sangat kecil (< 0,01 cm2) dan yang benar-benar berluas nol per bahan.

const PASANGAN := {"h": ["DekH", "DekA", AABB(Vector3(-24.1, -0.4, 7.3), Vector3(7.4, 4.2, 9.4))],
	"r": ["DekR", "DekB", AABB(Vector3(-33.1, -6.4, -3.3), Vector3(11.4, 4.6, 9.4))],
	"m": ["DekM", "DekC", AABB(Vector3(-26.3, -14.4, 1.3), Vector3(23.4, 8.0, 19.4))]}
const SEL := 1.0
var _kecil := {}
var _nol := {}


func _koleksi() -> void:
	var dek := "h"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dek="):
			dek = a.substr(4)
	var p: Array = PASANGAN[dek]
	var no := 0
	var flipped := 0
	for nama in [p[0], p[1]]:
		var ms: Array = []
		_collect(_st.get_node(String(nama)), ms)
		for m: MeshInstance3D in ms:
			if m.mesh == null or not m.is_visible_in_tree():
				continue
			no += 1
			var gt := m.global_transform
			var mat: Material = m.material_override
			var decal: bool = mat != null and mat.resource_name == "decal"
			var transp: bool = mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
			if nama == p[1] and not (gt * m.get_aabb()).intersects(p[2]):
				continue
			var src := _path_of(m)
			var bn := String(m.name).trim_prefix("Fusao_").rstrip("0123456789_")
			for s in m.mesh.get_surface_count():
				var arr := m.mesh.surface_get_arrays(s)
				var vs: PackedVector3Array = gt * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
				for t in range(0, idx.size() - 2, 3):
					var a := vs[idx[t]]
					var b := vs[idx[t + 1]]
					var c := vs[idx[t + 2]]
					if nama == p[1] and not (p[2] as AABB).has_point((a + b + c) / 3.0):
						continue
					var cr := (b - a).cross(c - a)
					var ar := cr.length() * 0.5
					if ar < 1e-6:
						_kecil[bn] = int(_kecil.get(bn, 0)) + 1
						if ar < 1e-10:
							_nol[bn] = int(_nol.get(bn, 0)) + 1
						continue
					_tris.append({"a": a, "b": b, "c": c, "n": cr.normalized(), "area": ar, "mi": String(m.name), "decal": decal, "transp": transp, "src": no, "path": src, "baru": nama == p[0]})
	print("dek %s: %d mesh, %d segitiga" % [dek, no, _tris.size()])
	print("   segitiga < 0,01 cm2: ", _urut(_kecil))
	print("   segitiga luas nol (< 1e-10 m2): ", _urut(_nol))


func _urut(d: Dictionary) -> String:
	var k := d.keys()
	k.sort_custom(func(x, y): return d[x] > d[y])
	var n := 0
	for x in k:
		n += int(d[x])
	var s := "%d" % n
	for x in k.slice(0, 14):
		s += " | %s %d" % [x, d[x]]
	return s


func _g02() -> void:
	await physics_frame
	var spc: PhysicsDirectSpaceState3D = (_st as Node3D).get_world_3d().direct_space_state
	var grup := {}
	for i in _tris.size():
		var t: Dictionary = _tris[i]
		var n: Vector3 = t.n
		if n.x < -1e-4 or (absf(n.x) <= 1e-4 and (n.y < -1e-4 or (absf(n.y) <= 1e-4 and n.z < 0.0))):
			n = -n
		var d: float = n.dot(t.a)
		var bb := AABB(t.a, Vector3.ZERO).expand(t.b).expand(t.c)
		var c0 := (bb.position / SEL - Vector3.ONE * 0.003).floor()
		var c1 := (bb.end / SEL + Vector3.ONE * 0.003).floor()
		var kn := Vector3i(roundi(n.x * 40.0), roundi(n.y * 40.0), roundi(n.z * 40.0))
		var db := floori(d / 0.01)
		for x in range(int(c0.x), int(c1.x) + 1):
			for y in range(int(c0.y), int(c1.y) + 1):
				for z in range(int(c0.z), int(c1.z) + 1):
					var tengah := (Vector3(x, y, z) + Vector3.ONE * 0.5) * SEL
					if absf(n.dot(tengah) - d) > 0.88 * SEL:      # sel tidak disentuh bidangnya
						continue
					var k := [kn, db, x, y, z]
					var g: PackedInt32Array = grup.get(k, PackedInt32Array())
					g.append(i)
					grup[k] = g
	print("== G02 dek ini: %d sel bidang ==" % grup.size())
	var lihat := {}
	var dup := 0
	var bid := 0
	var luar := 0
	var kubur := 0
	var tempel := 0
	var v2 := {}
	var pasang := {}
	var contoh := {}
	for k: Array in grup:
		var li: PackedInt32Array = grup[k]
		var nb: PackedInt32Array = grup.get([k[0], int(k[1]) + 1, k[2], k[3], k[4]], PackedInt32Array())
		var semua := li + nb
		for ii in li.size():
			var ta: Dictionary = _tris[li[ii]]
			for jj in range(ii + 1, semua.size()):
				var tb: Dictionary = _tris[semua[jj]]
				var dt := (ta.n as Vector3).dot(tb.n)
				if dt < 0.9998:                                   # berlawanan arah tidak pernah tampak bersamaan
					continue
				var gap := absf((ta.n as Vector3).dot((tb.a as Vector3) - (ta.a as Vector3)))
				if gap > TOL_PLANE or (ta.src == tb.src and gap < 1e-6):
					continue
				if (ta.decal or tb.decal) and not (ta.decal and tb.decal) and gap >= 0.0025 - 1e-6:
					continue
				if (ta.transp or tb.transp) and not (ta.decal and tb.decal):
					continue
				var pk := Vector2i(mini(li[ii], semua[jj]), maxi(li[ii], semua[jj]))
				if lihat.has(pk):
					continue
				lihat[pk] = true
				if _overlap_area(ta, tb) < MIN_OVERLAP:
					continue
				var kembar := gap < 1e-5 and _same_tri(ta, tb)
				if not kembar:
					var cen: Vector3 = ((ta.a as Vector3) + ta.b + ta.c) / 3.0
					if not _in_play_space(cen):
						luar += 1
						continue
					if _inside_solid(spc, cen + (ta.n as Vector3) * 0.02) and _inside_solid(spc, cen - (ta.n as Vector3) * 0.02):
						kubur += 1
						continue
					if _inside_solid(spc, cen - (ta.n as Vector3) * 0.02):      # sisi tampak menempel lantai/dinding (cr mengarah ke dalam)
						tempel += 1
						continue
				if not ta.baru and not tb.baru:                   # kedua benda dari ruang V2: dicatat, tidak menggagalkan
					var kv := "%s ~ %s" % [String(ta.mi).rstrip("0123456789"), String(tb.mi).rstrip("0123456789")]
					v2[kv] = int(v2.get(kv, 0)) + 1
					continue
				if kembar:
					dup += 1
				else:
					bid += 1
				var s := [String(ta.mi).trim_prefix("Fusao_").rstrip("0123456789_"), String(tb.mi).trim_prefix("Fusao_").rstrip("0123456789_")]
				s.sort()
				var ks := " ~ ".join(s)
				pasang[ks] = int(pasang.get(ks, 0)) + 1
				if not contoh.has(ks):
					contoh[ks] = []
				if (contoh[ks] as Array).size() < 6:
					contoh[ks].append("%s n=%s %.1f mm" % [str((((ta.a as Vector3) + ta.b + ta.c) / 3.0).snapped(Vector3.ONE * 0.01)), str((ta.n as Vector3).snapped(Vector3.ONE * 0.01)), gap * 1000.0])
	print("   duplikat %d, sebidang searah %d | dikecualikan: di luar ruang pemain %d, terkubur %d, sisi tampak menempel lantai/dinding %d" % [dup, bid, luar, kubur, tempel])
	for ks in pasang:
		print("   %s: %d" % [ks, pasang[ks]])
		for c in contoh[ks]:
			print("        ", c)
	print("   di ruang sambungan V2 (tidak dinilai): ", v2)
	if dup + bid > 0:
		_fail("G02: %d duplikat, %d sebidang" % [dup, bid])
	if _tris.is_empty():
		_fail("tidak ada segitiga")
