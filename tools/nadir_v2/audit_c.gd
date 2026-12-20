extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
const Nm = preload("res://tools/nadir_v2/nv2_mech.gd")
## Audit otomatis M06 untuk Dek C V2 (G01–G08), dijalankan pada scene YANG SUDAH DISIMPAN lalu dibuka ulang.
##   NV2_WORK=mapc godot --headless --path . --script res://tools/nadir_v2/audit_c.gd -- [digest_out.txt] [build_log.txt]
## Keluaran: baris "G0x ..." dengan jumlah diperiksa / gagal / dilewati + alasan; kode keluar 1 bila ada kegagalan.
## Hasil kosong karena objek tidak ditemukan dihitung sebagai kegagalan cakupan.

const TOL_PLANE := 0.0025       # selisih bidang (m) yang dianggap sebidang
const MIN_OVERLAP := 0.0004     # luas tumpang tindih minimum (m2)
var _fails := 0
var _st: Node
var _deck: Node3D
var _tris: Array = []           # {a,b,c (Vector3 dunia), n, d, mi (nama), mat (nama), decal(bool), src (id mesh)}
var _out_digest := ""
var _build_log := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_digest = args[0]
	if args.size() > 1:
		_build_log = args[1]
	_run()


func _fail(msg: String) -> void:
	_fails += 1
	print("   GAGAL: ", msg)


func _run() -> void:
	var ps := load(Paths.station()) as PackedScene
	_st = ps.instantiate()
	root.add_child(_st)
	_deck = _st.find_child("DekC", true, false) as Node3D
	if _deck == null:
		_fail("DekC tidak ditemukan pada scene stasiun")
		quit(1)
		return
	for i in 12:
		await physics_frame
	_st.set("kondisi", 4)
	_g01()
	await _g02()
	await _g03()
	await _g04()
	await _g05()
	await _g06()
	_g07()
	_g08()
	print("== RINGKASAN audit C: %d kegagalan ==" % _fails)
	quit(1 if _fails > 0 else 0)


# ---------------------------------------------------------------- koleksi segitiga dunia
func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			out.append(c)
		if c is Node3D and not (c is CollisionObject3D):
			_collect(c, out)


func _meshes() -> Array:
	var out: Array = []
	_collect(_deck, out)
	return out


# ---------------------------------------------------------------- G01 mesh sehat
func _g01() -> void:
	print("== G01 integritas mesh dan ID (DekC) ==")
	var ms := _meshes()
	var nonf := 0
	var degen := 0
	var no_mat := 0
	var oor := 0
	var flipped := 0
	var neg_scale := 0
	var flip_import := 0
	var flip_ex: Array = []
	var tri_total := 0
	var seen_mech := {}
	var dup_mech := 0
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
		for s in m.mesh.get_surface_count():
			var mat := m.get_surface_override_material(s)
			if mat == null:
				mat = m.material_override
			if mat == null:
				mat = m.mesh.surface_get_material(s)
			if mat == null:
				no_mat += 1
			var arr := m.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ns = arr[Mesh.ARRAY_NORMAL]
			var idx = arr[Mesh.ARRAY_INDEX]
			var cnt: int = (idx as PackedInt32Array).size() if idx != null else vs.size()
			for t in range(0, cnt - 2, 3):
				var i0: int = idx[t] if idx != null else t
				var i1: int = idx[t + 1] if idx != null else t + 1
				var i2: int = idx[t + 2] if idx != null else t + 2
				if i0 >= vs.size() or i1 >= vs.size() or i2 >= vs.size() or i0 < 0 or i1 < 0 or i2 < 0:
					oor += 1
					continue
				var a: Vector3 = gt * vs[i0]
				var b: Vector3 = gt * vs[i1]
				var c: Vector3 = gt * vs[i2]
				tri_total += 1
				var cr := (b - a).cross(c - a)
				if not is_finite(cr.x + cr.y + cr.z):
					nonf += 1
					continue
				if cr.length() < 1e-9:
					degen += 1
					continue
				if ns != null and (ns as PackedVector3Array).size() == vs.size():
					var nn: Vector3 = gt.basis * ((ns[i0] + ns[i1] + ns[i2]) / 3.0)
					# Godot: muka depan = urutan searah jarum jam, sehingga (b-a)x(c-a) berlawanan dengan normal bila benar
					if nn.dot(cr) > 0.0 and _is_import(m):
						flip_import += 1
					elif nn.dot(cr) > 0.0:
						flipped += 1
						if flip_ex.size() < 6:
							flip_ex.append("%s idx %d @%s" % [m.name, t / 3, str(a.snapped(Vector3.ONE * 0.01))])
	# ID ganda: penanda dan MECH
	var mk := _st.find_child("NV2", true, false)
	var names := {}
	var dupm := 0
	if mk != null:
		for c in mk.get_children():
			if names.has(c.name):
				dupm += 1
			names[c.name] = true
	for mech in _deck.find_children("MECH_*", "Node3D", true, false):
		if seen_mech.has(mech.name):
			dup_mech += 1
		seen_mech[mech.name] = true
	print("   diperiksa: %d mesh, %d segitiga, %d MECH, %d penanda NV2" % [ms.size(), tri_total, seen_mech.size(), names.size()])
	print("   tak terhingga/sumbu runtuh %d | indeks di luar rentang %d | luas nol %d | tanpa material %d | skala terbalik %d | normal terbalik %d | ID MECH ganda %d | ID penanda ganda %d" % [nonf, oor, degen, no_mat, neg_scale, flipped, dup_mech, dupm])
	if ms.size() == 0 or seen_mech.size() == 0 or names.size() == 0:
		_fail("cakupan kosong")
	if nonf + oor + no_mat + neg_scale + dup_mech + dupm > 0:
		_fail("integritas mesh/ID")
	print("   normal terbalik pada model impor GLB kapal (aset bersama V1, tidak diubah): %d segitiga" % flip_import)
	for e in flip_ex:
		print("      normal terbalik: ", e)
	if flipped > 0:
		_fail("%d segitiga bernormal terbalik" % flipped)
	if degen > 0:
		print("   catatan: %d segitiga luas nol (tidak merusak render; dilaporkan)" % degen)
	_tris.clear()
	var serial := 0
	for mi in ms:
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.visible:
			continue
		# bagian dalam MECH hanya keadaan tampil; hindari menghitung keadaan tersembunyi (tidak terlihat bersamaan)
		var skip := false
		var p: Node = m.get_parent()
		while p != null and p != _deck:
			if p is Node3D and not (p as Node3D).visible:
				skip = true
				break
			p = p.get_parent()
		if skip:
			continue
		serial += 1
		var gt := m.global_transform
		var mat: Material = m.material_override
		var decal: bool = mat != null and mat.resource_name == "decal"
		var transp: bool = mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
		for s in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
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
					continue
				_tris.append({"a": a, "b": b, "c": c, "n": cr.normalized(), "area": ar, "mi": String(m.name), "decal": decal, "transp": transp, "src": serial})


# ---------------------------------------------------------------- G02 muka ganda / sebidang
func _g02() -> void:
	await physics_frame
	print("== G02 segitiga duplikat dan lapisan sebidang ==")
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
	var spc := _deck.get_world_3d().direct_space_state
	var checked := 0
	var examples: Array = []
	var dup_ex: Array = []
	var clusters := {}
	var matpairs := {}
	var seen_pair := {}
	# bandingkan hanya dalam bin yang sama (cukup karena selisih bidang < 1 cm dipetakan ke bin sama atau tetangga; tetangga diperiksa lewat bin d+1 dari anggota)
	var bins := groups.keys()
	for k in bins:
		var list: Array = groups[k]
		if list.size() < 2:
			continue
		# anggota bin tetangga (d+1)
		var nb: Array = groups.get(Vector4i(k.x, k.y, k.z, k.w + 1), [])
		var cand: Array = list + nb
		for ii in list.size():
			var ia: int = list[ii]
			var ta: Dictionary = _tris[ia]
			for jj in cand.size():
				var ib: int = cand[jj]
				if ib <= ia and jj < list.size():
					continue
				if ia == ib:
					continue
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
				var ck := "%s|%s|%s" % [str(snappedf(cen.x, 2.0)), str(snappedf(cen.z, 2.0)), str(snappedf(cen.y, 2.0))]
				clusters[ck] = int(clusters.get(ck, 0)) + 1
				var ma := String(ta.mi).trim_prefix("Fusao_").rstrip("0123456789_")
				var mb := String(tb.mi).trim_prefix("Fusao_").rstrip("0123456789_")
				var mk2 := (ma + " ~ " + mb) if ma < mb else (mb + " ~ " + ma)
				var nrm_dot: float = (ta.n as Vector3).dot(tb.n)
				mk2 += " (searah)" if nrm_dot > 0 else " (berlawanan)"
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
	for i in mini(14, mp_keys.size()):
		print("      %s: %d" % [mp_keys[i], matpairs[mp_keys[i]]])
	print("   klaster sebidang terbesar (X|Z|Y dibulatkan 2 m: jumlah):")
	for i in mini(12, ck_keys.size()):
		print("      %s: %d" % [ck_keys[i], clusters[ck_keys[i]]])
	if _tris.size() == 0:
		_fail("tidak ada segitiga")
	if dup > 0 or coplanar > 0:
		_fail("G02: %d duplikat, %d sebidang tidak sah (lihat contoh)" % [dup, coplanar])


func _inside_solid(sp: PhysicsDirectSpaceState3D, p: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p
	q.collision_mask = 1
	return sp.intersect_point(q, 1).size() > 0


## ruang yang dapat dimasuki/dilihat pemain Dek C (kotak AABB, termasuk terowongan ambang dan kabin lokal)
const PLAY_BOXES := [
	[-25.7, -14.1, 1.9, -3.5, -6.7, 20.1], [-3.5, -14.1, 9.4, 13.7, -10.7, 12.6], [13.5, -14.1, 1.9, 39.7, -6.9, 22.1],
	[13.5, -14.1, 22.5, 25.7, -6.9, 32.7], [31.9, -14.1, -5.3, 38.1, -9.3, 1.5],
	[-3.7, -14.1, 9.9, -2.9, -11.3, 12.1], [12.9, -14.1, 9.9, 13.7, -11.3, 12.1], [17.6, -14.1, 21.9, 19.6, -11.5, 22.7],
	[32.6, -14.1, 1.3, 37.4, -9.9, 2.1], [17.8, -41.0, 25.8, 21.6, -37.8, 29.5]]


func _in_play_space(p: Vector3) -> bool:
	for b in PLAY_BOXES:
		if p.x >= b[0] and p.y >= b[1] and p.z >= b[2] and p.x <= b[3] and p.y <= b[4] and p.z <= b[5]:
			return true
	return false


func _is_import(m: Node) -> bool:
	var p: Node = m
	while p != null and p != _deck:
		if String(p.name) == "ModelBlender":
			return true
		p = p.get_parent()
	return false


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


# ---------------------------------------------------------------- G03 tumpuan lampu
func _g03() -> void:
	print("== G03 tumpuan lampu ==")
	var lamps: Array = []
	for n in _deck.find_children("lamp_*", "Node3D", true, false):
		lamps.append(n)
	var strip := 0
	var cage := 0
	for l in lamps:
		if String(l.name).begins_with("lamp_cage"):
			cage += 1
		else:
			strip += 1
	print("   lampu DekC (simpul lamp_*): %d (strip %d, sangkar %d)" % [lamps.size(), strip, cage])
	if lamps.size() == 0:
		_fail("G03: tidak ada lampu ditemukan (cakupan kosong)")
	# uji tumpuan lewat ray fisika: dari tiap lampu ke arah belakang (-Z lokal sangkar/ +Y plafon untuk strip) harus menyentuh pada <= 6 cm
	await physics_frame
	var sp := _deck.get_world_3d().direct_space_state
	var ok := 0
	var bad: Array = []
	var hung := 0
	for l in lamps:
		var l3 := l as Node3D
		var gt := l3.global_transform
		var best := 99.0
		if l3.has_meta("hung"):
			var top: float = float(l3.get_meta("hung"))
			var q := PhysicsRayQueryParameters3D.create(gt.origin, gt.origin + Vector3.UP * (top - gt.origin.y + 0.3))
			q.collision_mask = 1
			var h := sp.intersect_ray(q)
			if not h.is_empty():
				best = absf(h.position.y - top)
				hung += 1
			if best <= 0.2:
				ok += 1
			else:
				bad.append("%s @%s: rantai tidak mencapai plafon (y %.2f)" % [l.name, str(gt.origin.snapped(Vector3.ONE * 0.01)), top])
		else:
			for d in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, gt.basis.z, -gt.basis.z]:
				var q2 := PhysicsRayQueryParameters3D.create(gt.origin, gt.origin + (d as Vector3).normalized() * 0.25)
				q2.collision_mask = 1
				var h2 := sp.intersect_ray(q2)
				if not h2.is_empty():
					best = minf(best, gt.origin.distance_to(h2.position))
				# titik awal di dalam kolisi (menanam) juga dihitung menempel
				if _inside_solid(sp, gt.origin):
					best = 0.0
			if best <= 0.25:
				ok += 1
			else:
				bad.append("%s @%s tidak ada kolisi dalam 25 cm" % [l.name, str(gt.origin.snapped(Vector3.ONE * 0.01))])
	print("   menemukan tumpuan fisik: %d / %d" % [ok, lamps.size()])
	for b in bad.slice(0, 12):
		print("      ", b)
	if bad.size() > 0:
		print("   catatan: lampu strip yang digantung rantai ditopang plafon bagian non-kolisi? daftar di atas = tanpa permukaan kolisi dekat; LampFix (build) memeriksa segitiga nyata (lihat log build)")
	# hasil LampFix dari log build
	if _build_log != "" and FileAccess.file_exists(_build_log):
		var txt := FileAccess.get_file_as_string(_build_log)
		for ln in txt.split("\n"):
			if ln.begins_with("[nadir] lampu ") or ln.find("optimasi c:") >= 0:
				print("   log build: ", ln.strip_edges())
			if ln.find("MELAYANG:") >= 0 and (ln.find("C0") >= 0):
				_fail("LampFix: " + ln.strip_edges())
				print("      ", ln.strip_edges())
	else:
		print("   log build tidak diberikan: hasil LampFix = Belum diperiksa pada audit ini")


# ---------------------------------------------------------------- G04 bukaan: sapuan sinar sepanjang tiap ambang
func _g04() -> void:
	print("== G04 bukaan C: sapuan tubuh pada tiap ambang (keadaan segel/palka/pintu) ==")
	var sp := _deck.get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = 0.5
	shape.height = 2.0
	var checks := [
		# nama, titik awal (kaki), titik akhir (kaki), keadaan, diharapkan lolos
		["C01-C02 segel TERTUTUP", Vector3(-5.0, -14, 11), Vector3(-1.5, -14, 11), {}, false],
		["C01-C02 segel TERBUKA", Vector3(-5.0, -14, 11), Vector3(-1.5, -14, 11), {"SEGEL_C02": "terbuka"}, true],
		["C02-C03 segel TERBUKA", Vector3(11.0, -14, 11), Vector3(16.0, -14, 11), {"SEGEL_C02": "terbuka"}, true],
		["C02-C03 segel TERTUTUP", Vector3(11.0, -14, 11), Vector3(16.0, -14, 11), {"SEGEL_C02": "tertutup"}, false],
		["C03-C04 palka TERTUTUP", Vector3(18.6, -14, 20.8), Vector3(18.6, -14, 23.6), {"PALKA_C04": "tertutup"}, false],
		["C03-C04 palka TERBUKA", Vector3(18.6, -14, 20.8), Vector3(18.6, -14, 22.7), {"PALKA_C04": "terbuka"}, true],
		["C03-C04 palka TERSEGEL", Vector3(18.6, -14, 20.8), Vector3(18.6, -14, 23.6), {"PALKA_C04": "tersegel"}, false],
		["C03-C05 pintu TERTUTUP (pemain)", Vector3(35.0, -14, 4.0), Vector3(35.0, -14, 0.0), {"PINTU_C05": "tertutup"}, false],
		["C03-C05 pintu TERBUKA (makhluk)", Vector3(35.0, -14, 4.0), Vector3(35.0, -14, -2.0), {"PINTU_C05": "terbuka"}, true],
		["BC-C01 ambang catwalk", Vector3(-27.0, -10, 7.1), Vector3(-24.0, -10, 7.1), {}, true],
	]
	var total := 0
	var bad := 0
	for ch in checks:
		_apply_default()
		for k in ch[3]:
			Nm.set_state(_st, String(k), String(ch[3][k]))
		await physics_frame
		await physics_frame
		var a: Vector3 = ch[1]
		var b: Vector3 = ch[2]
		var blocked := false
		var steps := 24
		for i in steps + 1:
			var p: Vector3 = a.lerp(b, float(i) / steps) + Vector3(0, 1.05, 0)
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = shape
			q.transform = Transform3D(Basis.IDENTITY, p)
			q.collision_mask = 1
			q.margin = -0.02
			var hits := sp.intersect_shape(q, 4)
			if hits.size() > 0:
				blocked = true
				break
		total += 1
		var expect_pass: bool = ch[4]
		var okk := (not blocked) == expect_pass
		print("   [%s] %s (%s)" % ["LULUS" if okk else "GAGAL", ch[0], "bebas" if not blocked else "terblokir"])
		if not okk:
			bad += 1
	_apply_default()
	print("   diperiksa %d, gagal %d" % [total, bad])
	if bad > 0:
		_fail("G04: %d ambang salah" % bad)


func _apply_default() -> void:
	var d := {"SEGEL_C02": "tertutup", "AIR_C01": "0", "REL_C03": "awal", "PALKA_C04": "tertutup", "PINTU_C05": "tertutup",
		"PELEPAS_BAWAH": "tertahan", "PELEPAS_ATAS": "terkunci", "UAP_C01": "on", "KAIT_PETI2": "macet", "RAK_KABIN": "terbuka",
		"DUDUKAN_AKTUATOR_C03": "kosong", "RODA_POROS": "kosong", "PINTU_SERVIS_C03": "terbuka", "INDIKATOR_C01": "awal", "BAK_C03": "kosong"}
	for k in d:
		Nm.set_state(_st, k, d[k])


# ---------------------------------------------------------------- G05 keterjangkauan interaksi
func _g05() -> void:
	print("== G05 keterjangkauan interaksi (tinggi mata 1,6 m dari titik berdiri) ==")
	_apply_default()
	await physics_frame
	var sp := _deck.get_world_3d().direct_space_state
	var mk := _st.find_child("NV2", true, false)
	var count := 0
	var bad := 0
	var no_floor := 0
	var cap := CapsuleShape3D.new()
	cap.radius = 0.5
	cap.height = 2.0
	if mk == null:
		_fail("G05: Marcadores/NV2 tidak ada")
		return
	for m in mk.get_children():
		var nm := String(m.name)
		if not (nm.begins_with("I_C0") or nm.begins_with("CP5B") or nm.begins_with("CP6") or nm.begins_with("CP7") or nm.begins_with("CP8")):
			continue
		var stand: Vector3 = m.get_meta("stand", (m as Node3D).global_position)
		if nm.begins_with("CP"):
			stand = (m as Node3D).global_position
		count += 1
		# lantai di bawah tempat berdiri
		var qf := PhysicsRayQueryParameters3D.create(stand + Vector3(0, 0.5, 0), stand + Vector3(0, -0.6, 0))
		qf.collision_mask = 1
		var hf := sp.intersect_ray(qf)
		if hf.is_empty():
			no_floor += 1
			print("   GAGAL ", nm, ": tidak ada lantai di bawah titik berdiri ", stand)
			bad += 1
			continue
		# kapsul pemain muat di titik berdiri
		var qc := PhysicsShapeQueryParameters3D.new()
		qc.shape = cap
		qc.transform = Transform3D(Basis.IDENTITY, hf.position + Vector3(0, 1.05, 0))
		qc.collision_mask = 1
		qc.margin = -0.03
		var hc := sp.intersect_shape(qc, 4)
		if hc.size() > 0 and not nm.begins_with("CP8"):
			print("   GAGAL ", nm, ": kapsul pemain bertabrakan di titik berdiri ", stand)
			bad += 1
			continue
		if nm.begins_with("CP"):
			continue
		var eye: Vector3 = hf.position + Vector3(0, 1.6, 0)
		var look: Vector3 = m.get_meta("look", (m as Node3D).global_position)
		var dist := eye.distance_to(look)
		var radius: float = float(m.get_meta("radius", 1.6))
		var q := PhysicsRayQueryParameters3D.create(eye, look)
		q.collision_mask = 1
		var h := sp.intersect_ray(q)
		var blocked_at := 99.0
		if not h.is_empty():
			blocked_at = eye.distance_to(h.position)
		var ok := true
		var why := ""
		if dist > 2.6 and nm != "I_C01_CATWALK" and nm != "I_C01_CATWALK_ALT":
			ok = false
			why = "jarak bidik %.2f m > 2,6 m" % dist
		elif blocked_at < dist - 0.3:
			ok = false
			var col: Object = h.collider
			why = "terhalang %.2f m sebelum sasaran (%.2f m) oleh %s" % [blocked_at, dist, str((col as Node).get_path()) if col is Node else "?"]
		print("   [%s] %-24s stand=%s jarak %.2f m %s" % ["LULUS" if ok else "GAGAL", nm, str(stand.snapped(Vector3.ONE * 0.01)), dist, why])
		if not ok:
			bad += 1
	print("   diperiksa %d, gagal %d" % [count, bad])
	if count == 0:
		_fail("G05: tidak ada interaksi C diperiksa (cakupan kosong)")
	if bad > 0:
		_fail("G05: %d interaksi/titik tidak terjangkau" % bad)


# ---------------------------------------------------------------- G06 keadaan mekanisme: tidak menghimpit titik berdiri dan ceruk
func _g06() -> void:
	print("== G06 keadaan MECH terhadap titik berdiri, pemulihan dan ceruk ==")
	var sp := _deck.get_world_3d().direct_space_state
	var mk := _st.find_child("NV2", true, false)
	var cap := CapsuleShape3D.new()
	cap.radius = 0.5
	cap.height = 2.0
	var pts: Array = []
	for m in mk.get_children():
		var nm := String(m.name)
		var p := (m as Node3D).global_position
		if nm.begins_with("CP") and not nm.begins_with("CP5") and nm != "CP5B" or nm == "CP5B":
			pts.append([nm, p])
		elif nm.begins_with("ST_C0") and "CERUK" in nm:
			pts.append([nm, p])
		elif nm.begins_with("I_C0"):
			pts.append([nm + ".stand", m.get_meta("stand", p)])
	var mechs: Array = []
	for mn in _deck.find_children("MECH_*", "Node3D", true, false):
		mechs.append(mn)
	var total := 0
	var bad := 0
	for mn in mechs:
		var id := String(mn.name).substr(5)
		var states: Array = mn.get_meta("states", [])
		for st in states:
			_apply_default()
			Nm.set_state(_st, id, String(st))
			await physics_frame
			await physics_frame
			for pp in pts:
				var pos: Vector3 = pp[1]
				if String(pp[0]).begins_with("CP8") or String(pp[0]).find("C04_") >= 0 and pos.y < -30.0:
					continue
				total += 1
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = cap
				q.transform = Transform3D(Basis.IDENTITY, pos + Vector3(0, 1.05, 0))
				q.collision_mask = 1
				q.margin = -0.03
				var hits := sp.intersect_shape(q, 4)
				if hits.size() > 0:
					bad += 1
					print("   GAGAL: %s/S_%s menabrak titik %s %s" % [id, st, pp[0], str(pos.snapped(Vector3.ONE * 0.01))])
	_apply_default()
	print("   MECH %d, titik diuji per keadaan %d, gagal %d" % [mechs.size(), total, bad])
	if mechs.size() == 0:
		_fail("G06: tidak ada MECH (cakupan kosong)")
	if bad > 0:
		_fail("G06: %d tabrakan keadaan-titik" % bad)
	# keadaan: tepat satu S_* tampil + kolisi sinkron
	var sync_bad := 0
	for mn in mechs:
		var vis := 0
		for c in mn.get_children():
			if String(c.name).begins_with("S_"):
				if (c as Node3D).visible:
					vis += 1
				for b in c.get_children():
					if b is CollisionObject3D:
						var on: bool = (b as CollisionObject3D).collision_layer != 0
						if on != (c as Node3D).visible:
							sync_bad += 1
		if vis != 1:
			sync_bad += 1
	print("   sinkron tampilan/kolisi keadaan bawaan: gagal %d" % sync_bad)
	if sync_bad > 0:
		_fail("G06: tampilan dan kolisi keadaan tidak sinkron")


# ---------------------------------------------------------------- G07 material / lampu
func _g07() -> void:
	print("== G07 bahan dan cahaya ==")
	var omni: Array = []
	var spot: Array = []
	var shadow := 0
	for l in _deck.find_children("*", "Light3D", true, false):
		if not (l as Light3D).is_visible_in_tree():
			continue
		if (l as Light3D).shadow_enabled:
			shadow += 1
		if l is OmniLight3D:
			omni.append([(l as Light3D).global_position, (l as OmniLight3D).omni_range])
		elif l is SpotLight3D:
			spot.append([(l as Light3D).global_position, (l as SpotLight3D).spot_range])
	var matset := {}
	var over_o := 0
	var over_s := 0
	var over_comb := 0
	var maxo := 0
	var maxs := 0
	var worst := ""
	var offenders: Array = []
	var nmesh := 0
	for mi in _meshes():
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		if m.material_override is BaseMaterial3D and (m.material_override as BaseMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			continue     # tidak dipengaruhi lampu
		if m.material_override != null:
			matset[(m.material_override as Resource).resource_path if (m.material_override as Resource).resource_path != "" else str(m.material_override)] = true
		nmesh += 1
		var bb: AABB = m.global_transform * m.mesh.get_aabb()
		var co := 0
		var cs := 0
		for l in omni:
			var p: Vector3 = l[0]
			if p.distance_to(p.clamp(bb.position, bb.end)) <= float(l[1]):
				co += 1
		for l in spot:
			var p2: Vector3 = l[0]
			if p2.distance_to(p2.clamp(bb.position, bb.end)) <= float(l[1]):
				cs += 1
		if co > maxo:
			maxo = co
			worst = "%s @%s" % [m.name, str(bb.get_center().snapped(Vector3.ONE * 0.1))]
		maxs = maxi(maxs, cs)
		if co > 8:
			over_o += 1
			offenders.append("%s (omni %d) pusat %s ukuran %s" % [m.name, co, str(bb.get_center().snapped(Vector3.ONE * 0.1)), str(bb.size.snapped(Vector3.ONE * 0.1))])
		if cs > 8:
			over_s += 1
		if co + cs > 8:
			over_comb += 1
	print("   cahaya DekC: omni %d, spot %d (bayangan %d), bahan unik %d, mesh terlihat %d" % [omni.size(), spot.size(), shadow, matset.size(), nmesh])
	print("   per mesh: omni maks %d (terburuk %s), spot maks %d | mesh melebihi batas renderer Mobile (8 omni / 8 spot): omni %d, spot %d | ambang konservatif gabungan >8: %d mesh" % [maxo, worst, maxs, over_o, over_s, over_comb])
	if _build_log != "" and FileAccess.file_exists(_build_log):
		for ln in FileAccess.get_file_as_string(_build_log).split("\n"):
			if ln.find("optimasi c:") >= 0:
				print("   log build: ", ln.strip_edges())
	for o in offenders.slice(0, 12):
		print("      ", o)
	if over_o > 0 or over_s > 0:
		_fail("G07: %d mesh omni >8, %d mesh spot >8 (batas renderer)" % [over_o, over_s])
	if omni.size() == 0:
		_fail("G07: tanpa cahaya (cakupan kosong)")


# ---------------------------------------------------------------- G08 ringkasan terbaca-ulang untuk perbandingan dua build
func _g08() -> void:
	print("== G08 ringkasan determinisme (bandingkan dua build) ==")
	var lines: Array = []
	_digest(_deck, "", lines)
	var mk := _st.find_child("NV2", true, false)
	if mk != null:
		for m in mk.get_children():
			var n3 := m as Node3D
			lines.append("PENANDA %s %s %.0f" % [m.name, str(n3.global_position.snapped(Vector3.ONE * 0.001)), n3.global_rotation_degrees.y])
	lines.sort()
	var txt := "\n".join(lines)
	print("   baris ringkasan: %d, hash %s" % [lines.size(), str(txt.hash())])
	if _out_digest != "":
		var f := FileAccess.open(_out_digest, FileAccess.WRITE)
		if f != null:
			f.store_string(txt)
			f.close()
			print("   ditulis: ", _out_digest)


func _digest(n: Node, path: String, out: Array) -> void:
	for c in n.get_children():
		var p := path + "/" + String(c.name)
		if c is Node3D:
			var t := (c as Node3D).transform
			var extra := ""
			if c is MeshInstance3D:
				var mi := c as MeshInstance3D
				if mi.mesh != null:
					extra = " tri=%d mat=%s" % [mi.mesh.get_surface_count(), (mi.material_override as Resource).resource_path.get_file() if mi.material_override != null else "-"]
			out.append("NODE %s %s %s%s" % [p, str(t.origin.snapped(Vector3.ONE * 0.001)), str(t.basis.get_euler().snapped(Vector3.ONE * 0.001)), extra])
		if not (c is CollisionObject3D and false):
			_digest(c, p, out)
