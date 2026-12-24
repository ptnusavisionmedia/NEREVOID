extends SceneTree
## Audit sambungan pipa pada peta jadi. godot --headless --path . --script res://tools/pipa_hd/audit_pipa.gd -- v1|v2
## P1 badan pipa/saluran tidak menembus dinding, lantai, plafon, atau benda lain
## P2 ujung berkerah rapat pada permukaan padat (bukan di atas bukaan); ujung berflensa menempel pada alat atau pipa lain
## P3 gantungan dan konsol sampai ke permukaan dan tidak terhalang
## P4 dua jalur berbeda tidak saling menembus kecuali pada sambungan yang dirancang

const Pipa = preload("res://tools/pipa_hd/pipa.gd")
const SELUBUNG := {"v1_C01_Riser": 99.0, "v1_C01_Masuk": 1.3}     # membungkus kaki siku pompa (sambungan T), diukur dari ujung akhir

var padat: Array = []        # [aabb, TriangleMesh, invers, nama]
var pipa_: Array = []
var galat := 0
var hitung := {"P1": 0, "P2": 0, "P3": 0, "P4": 0}


func _init() -> void:
	var v: String = OS.get_cmdline_user_args()[0]
	var st: Node = load("res://scenes/levels/%s/stasiun_nadir.tscn" % ("nadir" if v == "v1" else "nadir_v2")).instantiate()
	_kumpul(st, Transform3D.IDENTITY)
	var m := Pipa.manifes()
	var ruas: Array = m.ruas.filter(func(q): return q.v == v)
	var duct: Array = m.duct.filter(func(q): return q.v == v)
	for q in ruas:
		_ruas(q, v, ruas)
	for q in duct:
		_duct(q, ruas)
	_antar(ruas)
	print("RINGKASAN audit_pipa %s: %d ruas, %d saluran | periksa %s | GALAT %d" % [v, ruas.size(), duct.size(), hitung, galat])
	st.free()
	quit(1 if galat > 0 else 0)


func _lapor(k: String, q: Dictionary, t: String) -> void:
	galat += 1
	print("%s %s/%s: %s" % [k, q.ruang, q.get("nama", "Duct"), t])


func _kumpul(n: Node, xf: Transform3D) -> void:
	if n is Node3D:
		if not (n as Node3D).visible:
			return
		xf = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and not (n as MeshInstance3D).mesh is QuadMesh:
		var mi := n as MeshInstance3D
		var mat := mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(0)
		var nm := mat.resource_name if mat != null else ""
		var kunci := nm + " " + (mat.resource_path.get_file() if mat != null else "")
		var tembus: bool = mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and kunci.find("glass") < 0 and kunci.find("grate") < 0
		if not tembus and kunci.find("lamp_cage") < 0:      # pelat lampu kerja memang ditempel 1 cm pada badan pipa
			(pipa_ if nm.begins_with("pipa_") else padat).append([xf * mi.get_aabb(), mi.mesh.generate_triangle_mesh(), xf.affine_inverse(), kunci + "@" + String(mi.name), xf])
	for c in n.get_children():
		_kumpul(c, xf)


## titik kena pertama pada garis a->b atau null
func _kena(isi: Array, a: Vector3, b: Vector3) -> Variant:
	var bb := AABB(a, Vector3.ZERO).expand(b).grow(0.001)
	var hasil: Variant = null
	var dek := INF
	for e in isi:
		if not (e[0] as AABB).intersects(bb) or e[1] == null:
			continue
		var r: Dictionary = (e[1] as TriangleMesh).intersect_segment(e[2] * a, e[2] * b)
		if not r.is_empty():
			var p: Vector3 = e[4] * (r.position as Vector3)
			if a.distance_to(p) < dek:
				dek = a.distance_to(p)
				hasil = [p, e[3]]
	return hasil


func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _basis(d: Vector3) -> Array:
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	return [u, d.cross(u)]


func _potong(poli: Array, awal: float, akhir: float) -> Array:
	var p: Array = poli.duplicate()
	for sisi in 2:
		var s := awal if sisi == 0 else akhir
		while p.size() > 1 and s > 0.0:
			var l: float = p[0].distance_to(p[1])
			if l <= s:
				p.pop_front()
				s -= l
			else:
				p[0] = p[0].move_toward(p[1], s)
				s = 0.0
		p.reverse()
	return p


func _ruas(q: Dictionary, v: String, semua: Array) -> void:
	var r: float = q.r
	var poli: Array = q.poli.map(_v)
	var pot := []
	for i in 2:
		var j: String = q.ujung[i].jenis
		pot.append({"dinding": 0.02, "kotak": 0.02, "lantai": 0.02, "plafon": 0.02, "mesin": 0.03, "tee": 0.1, "bebas": 0.12, "patah": 0.0}[j])
	pot[1] = maxf(pot[1], SELUBUNG.get("%s_%s_%s" % [v, q.ruang, q.nama], 0.0))
	var p := _potong(poli, pot[0], pot[1])
	for i in p.size() - 1:
		var a: Vector3 = p[i]
		var b: Vector3 = p[i + 1]
		if a.distance_to(b) < 0.001:
			continue
		var uw := _basis((b - a).normalized())
		for k in 9:
			var o: Vector3 = Vector3.ZERO if k == 8 else (uw[0] * cos(k * TAU / 8) + uw[1] * sin(k * TAU / 8)) * r * 0.985
			hitung.P1 += 1
			var h: Variant = _kena(padat, a + o, b + o)
			if h != null:
				var y: float = h[0].y
				var x: float = h[0].x
				if q.lewat.any(func(z): return y > z[0] and y < z[1]) or q.lewat_x.any(func(z): return x > z[0] - 0.01 and x < z[1] + 0.01):
					continue
				_lapor("P1", q, "menembus %s di %s" % [h[1], h[0].snappedf(0.01)])
				break
	for e: Dictionary in q.ujung:
		var t := _v(e.p)
		var d := _v(e.d)
		var uw := _basis(d)
		if e.jenis == "kotak":
			hitung.P2 += 1
			if _kena(padat, t - d * 0.01, t + d * 0.1) == null:
				_lapor("P2", q, "kotak tembus tidak menempel dinding di %s" % t)
		elif e.jenis in ["dinding", "lantai", "plafon"]:
			for k in 5:
				var o: Vector3 = Vector3.ZERO if k == 4 else (uw[0] * cos(k * TAU / 4) + uw[1] * sin(k * TAU / 4)) * (r + 0.013)
				hitung.P2 += 1
				var h: Variant = _kena(padat, t + o - d * 0.10, t + o + d * 0.05)
				if h == null or absf((h[0] - t).dot(d)) > 0.02:
					_lapor("P2", q, "ujung %s tidak rapat di %s (%s)" % [e.jenis, t, h])
					break
		elif e.jenis == "mesin":
			var ada := false
			for k in 8:
				var o: Vector3 = (uw[0] * cos(k * TAU / 8) + uw[1] * sin(k * TAU / 8)) * r * 0.8
				hitung.P2 += 1
				ada = ada or _kena(padat, t + o - d * 0.03, t + o + d * (0.05 + float(e.tusuk))) != null
			for o in semua:
				if o != q and o.ruang == q.ruang:
					ada = ada or o.ujung.any(func(z): return _v(z.p).distance_to(t) < 0.02)
			if not ada:
				_lapor("P2", q, "flensa tidak menempel pada alat di %s" % t)
		elif e.jenis == "bebas":
			hitung.P2 += 1
			var ada := _kena(padat, t - d * 0.12, t + d * 0.12) != null
			for k in 8:
				var o: Vector3 = (uw[0] * cos(k * TAU / 8) + uw[1] * sin(k * TAU / 8)) * r * 0.9
				ada = ada or _kena(padat, t + o - d * 0.12, t + o + d * 0.12) != null
			for o in semua:
				if o != q and o.ruang == q.ruang:
					ada = ada or o.ujung.any(func(z): return _v(z.p).distance_to(t) < 0.02)
			if not ada and not SELUBUNG.has("%s_%s_%s" % [v, q.ruang, q.nama]):
				_lapor("P2", q, "ujung polos tidak tersambung di %s" % t)
	for tp: Array in q.tumpu:
		var a := _v(tp[0])
		var b := _v(tp[1])
		var d := (a - b).normalized()
		hitung.P3 += 1
		if _kena(padat, a - d * 0.03, a + d * 0.02) == null:
			_lapor("P3", q, "penumpu tidak menyentuh permukaan di %s" % a)
		var h: Variant = _kena(padat, b, a - d * 0.03)
		if h != null:
			_lapor("P3", q, "penumpu terhalang %s di %s" % [h[1], h[0]])


func _duct(q: Dictionary, ruas: Array) -> void:
	var a := _v(q.a)
	var b := _v(q.b)
	var hy: float = q.h / 2.0
	var hz: float = q.w / 2.0
	for i in 5:
		for j in 5:
			if i % 4 != 0 and j % 4 != 0:
				continue
			hitung.P1 += 1
			var o := Vector3(0, lerpf(-hy, hy, i / 4.0), lerpf(-hz, hz, j / 4.0))
			var h: Variant = _kena(padat, a + o + Vector3(0.02, 0, 0), b + o - Vector3(0.02, 0, 0))
			if h != null:
				_lapor("P1", q, "menembus %s di %s" % [h[1], h[0]])
			hitung.P2 += 1
			if _kena(padat, a + o + Vector3(0.05, 0, 0), a + o - Vector3(0.02, 0, 0)) == null:
				_lapor("P2", q, "kerah barat tidak rapat %s" % (a + o))
			if q.akhir == "dinding" and _kena(padat, b + o - Vector3(0.05, 0, 0), b + o + Vector3(0.02, 0, 0)) == null:
				_lapor("P2", q, "kerah timur tidak rapat %s" % (b + o))
	var kotak := AABB(a - Vector3(0, hy, hz), Vector3(b.x - a.x, q.h, q.w)).grow(0.005)
	for s in ruas:
		if s.ruang != q.ruang:
			continue
		var p: Array = s.poli.map(_v)
		for i in p.size() - 1:
			hitung.P4 += 1
			if kotak.grow(s.r).intersects_segment(p[i], p[i + 1]):
				_lapor("P4", q, "berpotongan dengan %s" % s.nama)
				break


func _antar(ruas: Array) -> void:
	for i in ruas.size():
		for j in range(i + 1, ruas.size()):
			var a: Dictionary = ruas[i]
			var b: Dictionary = ruas[j]
			if a.ruang != b.ruang:
				continue
			hitung.P4 += 1
			var sb: float = a.r + b.r
			var pa: Array = a.poli.map(_v)
			var pb: Array = b.poli.map(_v)
			var ketemu := false
			for x in pa.size() - 1:
				for y in pb.size() - 1:
					if pa[x].is_equal_approx(pa[x + 1]) or pb[y].is_equal_approx(pb[y + 1]):
						continue
					var c := Geometry3D.get_closest_points_between_segments(pa[x], pa[x + 1], pb[y], pb[y + 1])
					if c[0].distance_to(c[1]) < sb + 0.004 and not ketemu:
						# sambungan rancangan: salah satu ujung (tee/mesin/bebas) berada di dekat titik ini
						var sah := false
						for e in a.ujung + b.ujung:
							if e.jenis in ["tee", "mesin", "bebas"] and _v(e.p).distance_to(c[0]) < sb + 0.12:
								sah = true
						if not sah:
							ketemu = true
							_lapor("P4", a, "menyentuh %s di %s" % [b.nama, c[0]])
