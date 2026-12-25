extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
## Audit GABUNGAN seluruh stasiun_nadir.tscn (INT-PETA): G02 (segitiga ganda / lapisan sebidang searah di ruang pemain) dengan metode
## yang SAMA dengan audit_c.gd (toleransi bidang 2,5 mm, tumpang tindih >= 4 cm2, kecualikan: berlawanan arah, di luar ruang pemain,
## terkubur di dalam benda padat, dekal/transparan sah), tetapi pada SEMUA dek dan "ruang pemain" = gabungan AABB ST_RUANG_* (+ margin).
## Juga G01 ringkas (tak terhingga, indeks, luas nol, tanpa material, skala terbalik, normal terbalik) pada seluruh stasiun.
##   godot --headless --path . --script res://tools/nadir_v2/audit_int.gd -- [top=N] [nol=1]   (NV2_WORK=<nama> untuk build pribadi)
## Kode keluar 1 bila G02 gagal. Pada build NV2_NOOPT=1 nama mesh asli dipakai untuk atribusi sumber.

const TOL_PLANE := 0.0025
const MIN_OVERLAP := 0.0004
const MARGIN_RUANG := 0.1
var _fails := 0
var _st: Node
var _tris: Array = []
var _ruang: Array = []
var _top := 14
var _ex: Array = []
var _ex_n := {}
var _dump := ""
var _hanya: PackedStringArray = []
var _dump_lines: Array = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("top="):
			_top = int(a.substr(4))
		if a.begins_with("dump="):
			_dump = a.substr(5)
		if a.begins_with("hanya="):                          # cepat: hanya pasangan yang melibatkan mesh bernama ini
			_hanya = a.substr(6).split(",")
		if a.begins_with("ex="):
			_ex = a.substr(3).split(",")
	_run()


func _fail(msg: String) -> void:
	_fails += 1
	print("   GAGAL: ", msg)


func _run() -> void:
	var ps := load(Paths.station()) as PackedScene
	_st = ps.instantiate()
	root.add_child(_st)
	for i in 12:
		await physics_frame
	_st.set("kondisi", 4)
	var nv: Node = _st.find_child("NV2", true, false)
	if nv != null:
		for m in nv.get_children():
			if String(m.name).begins_with("ST_RUANG_") and m.has_meta("min"):
				var mn: Vector3 = m.get_meta("min")
				var mx: Vector3 = m.get_meta("max")
				_ruang.append(AABB(mn, mx - mn).abs().grow(MARGIN_RUANG))
	print("== audit_int: ruang pemain = %d AABB ST_RUANG (margin %.2f m) ==" % [_ruang.size(), MARGIN_RUANG])
	if _ruang.is_empty():
		_fail("tidak ada ST_RUANG_*: cakupan ruang pemain kosong")
	_koleksi()
	await _g02()
	if _dump != "":
		var f := FileAccess.open(_dump, FileAccess.WRITE)
		f.store_string("\n".join(_dump_lines))
		f.close()
	print("== RINGKASAN audit_int: %d kegagalan ==" % _fails)
	quit(1 if _fails > 0 else 0)


func _in_play_space(p: Vector3) -> bool:
	for b in _ruang:
		if (b as AABB).has_point(p):
			return true
	return false


func _is_import(m: Node) -> bool:
	var p: Node = m
	while p != null and p != _st:
		if String(p.name) == "ModelBlender":
			return true
		p = p.get_parent()
	return false


func _path_of(m: Node) -> String:
	var parts: Array = []
	var p: Node = m
	var n := 0
	while p != null and p != _st and n < 4:
		parts.append(String(p.name))
		p = p.get_parent()
		n += 1
	parts.reverse()
	return "/".join(parts)


func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			out.append(c)
		if c is Node3D and not (c is CollisionObject3D) and String(c.name) != "Marcadores":
			_collect(c, out)


func _koleksi() -> void:
	var ms: Array = []
	_collect(_st, ms)
	var serial := 0
	var nonf := 0
	var degen := 0
	var no_mat := 0
	var flipped := 0
	var neg_scale := 0
	for mi in ms:
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var gt := m.global_transform
		if gt.basis.determinant() < 0.0 and not (m.get_parent() is Light3D):
			neg_scale += 1
		if not is_finite(gt.origin.x + gt.origin.y + gt.origin.z) or absf(gt.basis.determinant()) < 1e-9:
			nonf += 1
			continue
		if not m.visible:
			continue
		var skip := false
		var p: Node = m.get_parent()
		while p != null and p != _st:
			if p is Node3D and not (p as Node3D).visible:
				skip = true
				break
			p = p.get_parent()
		if skip:
			continue
		serial += 1
		var mat: Material = m.material_override
		var decal: bool = mat != null and mat.resource_name == "decal"
		var transp: bool = mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
		if mat == null and m.mesh.get_surface_count() > 0 and m.mesh.surface_get_material(0) == null:
			no_mat += 1
		var imp := _is_import(m)
		var src := _path_of(m)
		for s in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ns = arr[Mesh.ARRAY_NORMAL]
			var idx = arr[Mesh.ARRAY_INDEX]
			var cnt: int = (idx as PackedInt32Array).size() if idx != null else vs.size()
			for t in range(0, cnt - 2, 3):
				var i0: int = idx[t] if idx != null else t
				var i1: int = idx[t + 1] if idx != null else t + 1
				var i2: int = idx[t + 2] if idx != null else t + 2
				var a: Vector3 = gt * vs[i0]
				var b: Vector3 = gt * vs[i1]
				var c: Vector3 = gt * vs[i2]
				var cr := (b - a).cross(c - a)
				var ar := cr.length() * 0.5
				if ar < 1e-6:
					degen += 1
					continue
				if ns != null and (ns as PackedVector3Array).size() == vs.size() and not imp:
					var nn: Vector3 = gt.basis * ((ns[i0] + ns[i1] + ns[i2]) / 3.0)
					if nn.dot(cr) > 0.0:
						flipped += 1
				_tris.append({"a": a, "b": b, "c": c, "n": cr.normalized(), "area": ar, "mi": String(m.name), "decal": decal, "transp": transp, "src": serial, "path": src})
	print("== G01 ringkas (seluruh stasiun) ==\n   mesh %d, segitiga bermakna %d | tak terhingga %d | tanpa material %d | skala terbalik %d | normal terbalik (non-impor) %d | luas nol %d" % [ms.size(), _tris.size(), nonf, no_mat, neg_scale, flipped, degen])
	if ms.size() == 0:
		_fail("G01: tidak ada mesh")
	if nonf + no_mat + neg_scale + flipped > 0:
		_fail("G01: integritas mesh")


# ---------------------------------------------------------------- G02 muka ganda / sebidang
func _g02() -> void:
	await physics_frame
	print("== G02 segitiga duplikat dan lapisan sebidang ==")
	var pilih := {}
	for i in _tris.size():
		for h in _hanya:
			if String(_tris[i].mi).contains(h):
				pilih[i] = true
	var groups := {}
	for i in _tris.size():
		var t: Dictionary = _tris[i]
		var n: Vector3 = t.n
		var sg := 1.0
		if n.x < -1e-4 or (absf(n.x) <= 1e-4 and (n.y < -1e-4 or (absf(n.y) <= 1e-4 and n.z < 0.0))):
			sg = -1.0
		var nc := n * sg
		var d: float = nc.dot(t.a)
		var key := Vector3i(roundi(nc.x * 40.0), roundi(nc.y * 40.0), roundi(nc.z * 40.0))
		var db := floori(d / 0.01)
		for dd in [db - 1, db, db + 1]:
			var k2 := Vector4i(key.x, key.y, key.z, dd)
			if not groups.has(k2):
				groups[k2] = []
			if dd == db:
				groups[k2].append(i)
	var dup := 0
	var coplanar := 0
	var opposite := 0
	var outside := 0
	var buried := 0
	var decal_ok := 0
	var spc: PhysicsDirectSpaceState3D = (_st as Node3D).get_world_3d().direct_space_state
	var checked := 0
	var examples: Array = []
	var dup_ex: Array = []
	var clusters := {}
	var matpairs := {}
	var seen_pair := {}
	var pathpairs := {}
	# bandingkan hanya dalam bin yang sama (cukup karena selisih bidang < 1 cm dipetakan ke bin sama atau tetangga; tetangga diperiksa lewat bin d+1 dari anggota)
	var bins := groups.keys()
	for k in bins:
		var list: Array = groups[k]
		if list.size() < 2:
			continue
		# anggota bin tetangga (d+1)
		var nb: Array = groups.get(Vector4i(k.x, k.y, k.z, k.w + 1), [])
		var cand: Array = list + nb
		var cand_h: Array = []
		if not _hanya.is_empty():
			cand_h = cand.filter(func(i): return pilih.has(i))
			if cand_h.is_empty():
				continue
		for ii in list.size():
			var ia: int = list[ii]
			var ta: Dictionary = _tris[ia]
			var lawan: Array = cand if _hanya.is_empty() or pilih.has(ia) else cand_h
			for jj in lawan.size():
				var ib: int = lawan[jj]
				if _hanya.is_empty() and ib <= ia and jj < list.size():
					continue
				if ia == ib:
					continue
				if not _hanya.is_empty():      # tanpa saringan tiap pasangan hanya bertemu sekali; mencatat semuanya memakan 6 GB
					var pk := ia * 1000003 + ib if ia < ib else ib * 1000003 + ia
					if seen_pair.has(pk):
						continue
					seen_pair[pk] = true
				var tb: Dictionary = _tris[ib]
				if absf((ta.n as Vector3).dot(tb.n)) < 0.9998:
					continue
				var gap := absf((ta.n as Vector3).dot((tb.a as Vector3) - (ta.a as Vector3)))
				if gap > TOL_PLANE:
					continue
				if ta.src == tb.src and gap < 1e-6:
					continue
				checked += 1
				var ov := _overlap_area(ta, tb)
				if ov < MIN_OVERLAP:
					continue
				# duplikat murni: sama titik (urutan diabaikan)
				var same := _same_tri(ta, tb)
				if same and gap < 1e-5 and (ta.n as Vector3).dot(tb.n) > 0.0:
					dup += 1
					if dup_ex.size() < 10:
						dup_ex.append("duplikat %s <-> %s @%s" % [ta.mi, tb.mi, str((ta.a as Vector3).snapped(Vector3.ONE * 0.01))])
					continue
				if (ta.decal or tb.decal) and gap >= 0.0025 - 1e-6 and not (ta.decal and tb.decal):
					decal_ok += 1       # dekal 4 mm di atas permukaan: dirancang
					continue
				if (ta.transp or tb.transp) and not (ta.decal and tb.decal) and gap >= 0.0:
					decal_ok += 1
					continue
				# berlawanan arah = bidang kontak dua benda padat yang bersentuhan: tidak ada yang terlihat bersamaan (backface culling)
				if (ta.n as Vector3).dot(tb.n) < 0.0:
					opposite += 1
					continue
				var cen0: Vector3 = ((ta.a as Vector3) + (ta.b as Vector3) + (ta.c as Vector3)) / 3.0
				if not _in_play_space(cen0):
					outside += 1
					continue
				# terkubur di dalam benda padat (kedua sisi di dalam kolisi) = tidak terlihat: bukan cacat visual
				var cen: Vector3 = ((ta.a as Vector3) + (ta.b as Vector3) + (ta.c as Vector3)) / 3.0
				var nrm: Vector3 = ta.n
				var inside_p := _inside_solid(spc, cen + nrm * 0.02)
				var inside_m := _inside_solid(spc, cen - nrm * 0.02)
				if inside_p and inside_m:
					buried += 1
					continue
				coplanar += 1
				if _dump != "":
					_dump_lines.append("%.3f %.3f %.3f|%s|%s|%.1f|%.4f|%s|%s|%s" % [cen.x, cen.y, cen.z, ta.mi, tb.mi, gap * 1000.0, ov, str((ta.n as Vector3).snapped(Vector3.ONE * 0.01)), _tv(ta), _tv(tb)])
				var exk := ""
				for kk in _ex:
					if String(ta.path).contains(kk) or String(tb.path).contains(kk):
						exk = kk
				if exk != "" and int(_ex_n.get(exk, 0)) < 3:
					_ex_n[exk] = int(_ex_n.get(exk, 0)) + 1
					print("      EX %s | %s  n=%s gap=%.1fmm ov=%.4f  A=[%s %s %s]  B=[%s %s %s]" % [ta.path, tb.path, str((ta.n as Vector3).snapped(Vector3.ONE * 0.01)), gap * 1000.0, ov, str((ta.a as Vector3).snapped(Vector3.ONE * 0.001)), str((ta.b as Vector3).snapped(Vector3.ONE * 0.001)), str((ta.c as Vector3).snapped(Vector3.ONE * 0.001)), str((tb.a as Vector3).snapped(Vector3.ONE * 0.001)), str((tb.b as Vector3).snapped(Vector3.ONE * 0.001)), str((tb.c as Vector3).snapped(Vector3.ONE * 0.001))])
				var ck := "%s|%s|%s" % [str(snappedf(cen.x, 2.0)), str(snappedf(cen.z, 2.0)), str(snappedf(cen.y, 2.0))]
				clusters[ck] = int(clusters.get(ck, 0)) + 1
				var ma := String(ta.mi).trim_prefix("Fusao_").rstrip("0123456789_")
				var mb := String(tb.mi).trim_prefix("Fusao_").rstrip("0123456789_")
				var mk2 := (ma + " ~ " + mb) if ma < mb else (mb + " ~ " + ma)
				var nrm_dot: float = (ta.n as Vector3).dot(tb.n)
				mk2 += " (searah)" if nrm_dot > 0 else " (berlawanan)"
				var pk2 := String(ta.path) + " ~ " + String(tb.path)
				pathpairs[pk2] = int(pathpairs.get(pk2, 0)) + 1
				matpairs[mk2] = int(matpairs.get(mk2, 0)) + 1
				if examples.size() < 14:
					examples.append("sebidang gap %.1f mm tumpang %.3f m2: %s <-> %s @%s" % [gap * 1000.0, ov, ta.mi, tb.mi, str((ta.a as Vector3).snapped(Vector3.ONE * 0.01))])
	print("   segitiga %d, pasangan kandidat %d, duplikat %d, sebidang searah di ruang pemain %d | dikecualikan: berlawanan arah (kontak solid) %d, di luar ruang pemain %d, terkubur %d, dekal/transparan sah %d" % [_tris.size(), checked, dup, coplanar, opposite, outside, buried, decal_ok])
	for e in examples:
		print("      ", e)
	var ck_keys := clusters.keys()
	ck_keys.sort_custom(func(a, b): return clusters[a] > clusters[b])
	for e in dup_ex:
		print("      ", e)
	var mp_keys := matpairs.keys()
	mp_keys.sort_custom(func(a, b): return matpairs[a] > matpairs[b])
	print("   pasangan bahan sebidang terbanyak:")
	for i in mini(_top, mp_keys.size()):
		print("      %s: %d" % [mp_keys[i], matpairs[mp_keys[i]]])
	var pp_keys := pathpairs.keys()
	pp_keys.sort_custom(func(a, b): return pathpairs[a] > pathpairs[b])
	print("   pasangan SUMBER (jalur simpul) terbanyak:")
	for i in mini(_top * 2, pp_keys.size()):
		print("      %s: %d" % [pp_keys[i], pathpairs[pp_keys[i]]])
	print("   klaster sebidang terbesar (X|Z|Y dibulatkan 2 m: jumlah):")
	for i in mini(_top, ck_keys.size()):
		print("      %s: %d" % [ck_keys[i], clusters[ck_keys[i]]])
	if _tris.size() == 0:
		_fail("tidak ada segitiga")
	if dup > 0 or coplanar > 0:
		_fail("G02: %d duplikat, %d sebidang tidak sah (lihat contoh)" % [dup, coplanar])


func _tv(t: Dictionary) -> String:
	return "%.4f %.4f %.4f %.4f %.4f %.4f %.4f %.4f %.4f" % [t.a.x, t.a.y, t.a.z, t.b.x, t.b.y, t.b.z, t.c.x, t.c.y, t.c.z]


func _inside_solid(sp: PhysicsDirectSpaceState3D, p: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p
	q.collision_mask = 1
	return sp.intersect_point(q, 1).size() > 0


func _same_tri(a: Dictionary, b: Dictionary) -> bool:
	var pa := [a.a, a.b, a.c]
	var pb := [b.a, b.b, b.c]
	for p in pa:
		var f := false
		for q in pb:
			if (p as Vector3).distance_to(q) < 1e-3:
				f = true
		if not f:
			return false
	return true


## luas tumpang tindih dua segitiga sebidang (clipping Sutherland–Hodgman pada bidang A)
func _overlap_area(a: Dictionary, b: Dictionary) -> float:
	var n: Vector3 = a.n
	var u := ((a.b as Vector3) - (a.a as Vector3)).normalized()
	var v := n.cross(u)
	var o: Vector3 = a.a
	var pa: Array = []
	var pb: Array = []
	for p in [a.a, a.b, a.c]:
		var d: Vector3 = (p as Vector3) - o
		pa.append(Vector2(d.dot(u), d.dot(v)))
	for p in [b.a, b.b, b.c]:
		var d2: Vector3 = (p as Vector3) - o
		pb.append(Vector2(d2.dot(u), d2.dot(v)))
	# pastikan berlawanan arah jarum jam
	if _area2(pa) < 0.0:
		pa.reverse()
	if _area2(pb) < 0.0:
		pb.reverse()
	var out: Array = pa
	for i in 3:
		var p1: Vector2 = pb[i]
		var p2: Vector2 = pb[(i + 1) % 3]
		var input: Array = out
		out = []
		if input.is_empty():
			break
		var s: Vector2 = input[input.size() - 1]
		for e in input:
			var ein := _side(p1, p2, e) >= 0.0
			var sin_ := _side(p1, p2, s) >= 0.0
			if ein:
				if not sin_:
					out.append(_inter(s, e, p1, p2))
				out.append(e)
			elif sin_:
				out.append(_inter(s, e, p1, p2))
			s = e
	if out.size() < 3:
		return 0.0
	return absf(_area2(out)) * 0.5


func _area2(p: Array) -> float:
	var s := 0.0
	for i in p.size():
		var a: Vector2 = p[i]
		var b: Vector2 = p[(i + 1) % p.size()]
		s += a.x * b.y - b.x * a.y
	return s


func _side(a: Vector2, b: Vector2, p: Vector2) -> float:
	return (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)


func _inter(s: Vector2, e: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var d1 := e - s
	var d2 := b - a
	var den := d1.x * d2.y - d1.y * d2.x
	if absf(den) < 1e-12:
		return e
	var t := ((a.x - s.x) * d2.y - (a.y - s.y) * d2.x) / den
	return s + d1 * t


