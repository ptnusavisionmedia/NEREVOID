extends SceneTree
## Menempatkan semua papan secara wajar: menempel di permukaan rata, terbaca dari lantai (tidak tertutup tiang, pipa,
## atau saluran), dan tidak bertumpuk dengan papan lain. Menggeser sesedikit mungkin dari tempat rancangan.
##   godot --headless --path . --script res://tools/papan_hd/atur_posisi.gd -- v1|v2|v3 [periksa] [pandangan.json]
## Tanpa "periksa" menulis assets/nadir/models/papan/posisi_v*.json (generator memakainya); dengan "periksa" hanya
## menguji hasil akhir dan keluar dengan kode 1 bila ada papan yang tidak wajar.

const D := "res://assets/nadir/models/papan/"
const TEBAL := 0.0105            # bidang belakang pelat di z -0,009
const MATA := 1.65
const DIAM := 1 << 9             # benda tetap
const GERAK := 1 << 10           # daun pintu/mesin pada keadaan sekarang
const LAIN := 1 << 11            # daun pintu/mesin pada keadaan lain

var _ruang: PhysicsDirectSpaceState3D
var _rect := []                  # papan terpasang: {xf, w, h}


func _initialize() -> void:
	_jalan()


func _jalan() -> void:
	var a := OS.get_cmdline_user_args()
	var v := a[0]
	var periksa := a.has("periksa")
	var st := (load("res://scenes/levels/%s/stasiun_nadir.tscn" % {"v1": "nadir", "v2": "nadir_v2", "v3": "nadir_v2/v3"}[v]) as PackedScene).instantiate() as Node3D
	st.set_script(null)
	for n in st.find_children("*", "CollisionObject3D", true, false):
		(n as CollisionObject3D).collision_layer = 0
	root.add_child(st)
	await process_frame
	var bahan := load(D + "bahan_papan.tres")
	for mi: MeshInstance3D in st.find_children("*", "MeshInstance3D", true, false):
		var gerak := _mesin(mi)                              # daun pintu dan mesin berkeadaan: menutupi, tetapi bukan tempat memasang
		if (not mi.is_visible_in_tree() and not gerak) or mi.mesh == null or mi.material_override == bahan:
			continue
		var m := mi.get_active_material(0) if mi.mesh.get_surface_count() > 0 else null
		if m is BaseMaterial3D and (m as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var f := mi.mesh.get_faces()
		if f.is_empty():
			continue
		var s := ConcavePolygonShape3D.new()
		var g := mi.global_transform
		for i in f.size():
			f[i] = g * f[i]
		s.backface_collision = true
		s.set_faces(f)
		var b := StaticBody3D.new()
		b.collision_layer = DIAM if not gerak else (GERAK if mi.is_visible_in_tree() else LAIN)
		var c := CollisionShape3D.new()
		c.shape = s
		b.add_child(c)
		root.add_child(b)
	for i in 3:
		await physics_frame
	_ruang = root.world_3d.direct_space_state
	var semua := []
	for n: Node3D in st.find_children("*", "Node3D", true, false):
		if not n.has_meta("papan_ukuran") or not n.is_visible_in_tree():
			continue
		var u: Vector2 = n.get_meta("papan_ukuran")
		if n.has_meta("papan") and not _mesin(n):
			var geser: Vector3 = n.get_meta("papan_geser", Vector3.ZERO)
			var xf := n.global_transform
			if not periksa:
				xf.origin -= xf.basis * geser
			semua.append({"k": String(n.get_meta("papan")), "teks": String(n.get_meta("teks")), "xf": xf, "w": u.x, "h": u.y})
		else:
			_rect.append({"xf": n.global_transform, "w": u.x, "h": u.y, "teks": String(n.get_meta("teks", n.name))})
	var ruang := RegEx.create_from_string("^[ABC][0-9BC]\\w*\\n")
	for e: Dictionary in semua:
		e["pintu"] = ruang.search(e.teks) != null
	semua.sort_custom(func(p: Dictionary, q: Dictionary) -> bool:
		if p.pintu != q.pintu:
			return p.pintu
		return p.k < q.k if is_equal_approx(p.w * p.h, q.w * q.h) else p.w * p.h > q.w * q.h)
	var hasil := {}
	var simpanan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(D + "posisi_%s.json" % v)) if periksa else {}
	var pandang := []
	var buruk := 0
	var gantung := 0
	for e: Dictionary in semua:
		var n := _nilai(e, 0.0, 0.0)
		var pilih := n
		var dx := 0.0
		var dy := 0.0
		var bebasgantung: bool = n.dinding == 0
		if bebasgantung and not periksa:                    # tanpa dinding di belakang: cari dinding rata paling dekat dulu
			var dekat := INF
			for ix in range(-20, 21):
				for iy in range(-6, 7):
					var b := (absf(ix) + absf(iy) * 1.4) * 0.1
					if b < minf(dekat, 2.0):
						var q := _nilai(e, ix * 0.1, iy * 0.1)
						if q.dinding > 0 and q.cacat < 0.9:
							dekat = b
							bebasgantung = false
		if bebasgantung:
			gantung += 1
			if not periksa:
				hasil[e.k] = _gantung(e)
				var p: Array = hasil[e.k].d
				e["xf"] = (e.xf as Transform3D).translated_local(Vector3(p[0], p[1], p[2]))
			var bebas: float = _terlihat(e, e.xf.origin, 0.0)
			var tumpu := _penyangga(e, 0.0, 0.0)
			var lepas: bool = periksa and not (_tertumpu(e) or _berbatang(e, simpanan))
			if bebas < 0.7 or lepas:
				buruk += 1
			print("%s %.2f  %s  %s  batang %s" % ["BURUK gantung" if bebas < 0.7 or lepas else "GANTUNG", bebas, e.teks.c_escape(), e.xf.origin.snappedf(0.01), str(tumpu)])
			_rect.append(e)
		else:
			if not periksa:
				var calon := []
				for ix in range(-24, 25):
					for iy in range(-7, 7):
						var x := ix * 0.1
						var y := iy * 0.1
						calon.append([absf(x) * (1.6 if e.pintu else 1.0) + absf(y) * 1.4 + (0.05 if ix != 0 or iy != 0 else 0.0), x, y])
				calon.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
				var terbaik := INF
				for c: Array in calon:
					if c[0] >= terbaik:
						break
					var q := _nilai(e, c[1], c[2])
					var b: float = c[0] + q.cacat
					if b < terbaik:
						terbaik = b
						pilih = q
						dx = c[1]
						dy = c[2]
				hasil[e.k] = {"d": [snappedf(dx, 0.001), snappedf(dy, 0.001), snappedf(pilih.z, 0.0001)], "celah": snappedf(pilih.celah, 0.001)}
			var t: Transform3D = e.xf
			t.origin += t.basis * Vector3(dx, dy, pilih.z if not periksa else 0.0)
			e["xf"] = t
			_rect.append(e)
			var salah: PackedStringArray = []
			if pilih.cacat >= 100.0:
				salah.append("bertumpuk/tanpa dinding")
			if int(pilih.get("sapu", 0)) > 0:
				salah.append("tersapu daun pintu")
			if pilih.lihat < 0.8:
				salah.append("terhalang %.0f%%" % (100.0 - pilih.lihat * 100.0))
			if periksa and absf(pilih.z) > 0.004:
				salah.append("jarak dinding %.3f" % pilih.z)
			if pilih.celah > 0.0 and pilih.celah > 0.36:
				salah.append("celah %.2f" % pilih.celah)
			if not salah.is_empty():
				buruk += 1
				print("BURUK %s | %s | %s | geser %.1f %.1f" % [e.teks.c_escape(), ", ".join(salah), t.origin.snappedf(0.01), dx, dy])
		var o: Vector3 = e.xf.origin
		var mata := _mata(e.xf, o, 0.5)
		pandang.append({"name": "%03d_%s" % [pandang.size(), e.teks.validate_node_name().replace(" ", "").replace("\n", "").substr(0, 12)],
			"pos": [mata.x, mata.y, mata.z], "look": [o.x, o.y, o.z], "amb": 1.4, "nofog": 1, "fov": 62, "kond": 4})
	print("[posisi %s] papan %d | gantung/berdiri %d | buruk %d" % [v, semua.size(), gantung, buruk])
	if not periksa:
		var f := FileAccess.open(D + "posisi_%s.json" % v, FileAccess.WRITE)
		f.store_string(JSON.stringify(hasil, " ", true))
		f.close()
	for s in a:
		if s.ends_with(".json"):
			var f := FileAccess.open(s, FileAccess.WRITE)
			f.store_string(JSON.stringify(pandang))
			f.close()
	quit(1 if periksa and buruk > 0 else 0)


## papan pada mesin atau keadaan mengikuti bendanya, bukan dinding
func _mesin(n: Node) -> bool:
	while n != null:
		var s := String(n.name)
		if s.begins_with("S_") or s.begins_with("MECH_") or s.begins_with("PanelAtas"):
			return true
		n = n.get_parent()
	return false


func _sinar(a: Vector3, b: Vector3, lapis := DIAM | GERAK) -> Dictionary:
	return _ruang.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, lapis))


## tempat mata pemain yang membaca papan: di lantai depan papan, sejauh ruangnya memungkinkan
func _mata(xf: Transform3D, o: Vector3, samping: float) -> Vector3:
	var maju := xf.basis.z
	maju.y = 0.0
	maju = maju.normalized()
	var x := xf.basis.x * samping
	var lantai := -INF                                  # beberapa sinar berdekatan: lantai kisi berlubang tidak boleh terlewat
	for d: Vector2 in [Vector2.ZERO, Vector2(0.043, 0.031), Vector2(-0.057, 0.019), Vector2(0.023, -0.071), Vector2(-0.031, -0.047), Vector2(0.11, 0.09)]:
		var q := o + maju * 1.0 + Vector3(d.x, 0, d.y)
		var bawah := _sinar(q, q - Vector3(0, 9, 0))
		if bawah:
			lantai = maxf(lantai, bawah.position.y)
	var y: float = (lantai if lantai > -INF else o.y - 2.0) + MATA
	y = clampf(y, o.y - 3.5, o.y + 1.2)
	var dari := Vector3(o.x, y, o.z) + maju * 0.45
	var h := _sinar(dari, dari + maju * 2.6 + x)
	var j: float = 2.6 if h.is_empty() else maxf(dari.distance_to(h.position) - 0.3, 0.7)
	return dari + (maju * 2.6 + x).normalized() * j


func _terlihat(e: Dictionary, o: Vector3, samping: float) -> float:
	var m := _mata(e.xf, o, samping)
	var b: Basis = e.xf.basis
	var ok := 0
	for i in 5:
		for j in 3:
			var t := o + b * Vector3((i / 4.0 - 0.5) * (e.w - 0.04), (j / 2.0 - 0.5) * (e.h - 0.04), 0.03)
			if _sinar(m, t).is_empty():
				ok += 1
	return ok / 15.0


## batang penyangga papan tanpa dinding: [[x, y bawah, y atas], ...] di ruang papan; kosong = sudah tertumpu
func _penyangga(e: Dictionary, dx: float, dy: float) -> Array:
	if _tertumpu(e):
		return []
	var xf: Transform3D = (e.xf as Transform3D).translated_local(Vector3(dx, dy, 0))
	var x: float = e.w / 2.0 - 0.09
	var naik := []
	var turun := []
	for s: float in [-x, x]:
		var a := xf * Vector3(s, 0, -0.018)
		var h := _sinar(a, a + Vector3(0, 9, 0))
		if h:
			naik.append([snappedf(s, 0.001), -0.03, snappedf(h.position.y - a.y + 0.01, 0.001)])
		h = _sinar(a, a - Vector3(0, 2.4, 0))
		if h:
			turun.append([snappedf(s, 0.001), snappedf(h.position.y - a.y - 0.01, 0.001), 0.03])
	if turun.size() == 2 and absf(turun[0][1]) < 1.3 and absf(turun[0][1] - turun[1][1]) < 0.02:
		return turun
	for s: float in [0.6, 0.35]:                             # meja mesin lebih sempit dari papannya: kaki dirapatkan
		var kaki := []
		for q: float in [-x * s, x * s]:
			var a := xf * Vector3(q, 0, -0.018)
			var h := _sinar(a, a - Vector3(0, 1.0, 0))
			if h:
				kaki.append([snappedf(q, 0.001), snappedf(h.position.y - a.y - 0.01, 0.001), 0.03])
		if kaki.size() == 2 and absf(kaki[0][1] - kaki[1][1]) < 0.02:
			return kaki
	return naik if naik.size() == 2 else turun


## batang terpasang benar-benar mencapai langit-langit, lantai, atau meja mesin
func _berbatang(e: Dictionary, simpanan: Dictionary) -> bool:
	var b: Array = (simpanan.get(e.k, {}) as Dictionary).get("batang", [])
	for r: Array in b:
		var ujung: float = r[1] if absf(r[1]) > absf(r[2]) else r[2]
		var u: Vector3 = (e.xf as Transform3D) * Vector3(r[0], ujung, -0.018)
		if _sinar(u - Vector3(0, 0.06 * signf(ujung), 0), u + Vector3(0, 0.06 * signf(ujung), 0)).is_empty():
			return false
	return not b.is_empty()


## benda lain sudah menyentuh papan (tiang, gantungan, atau rangka buatan sendiri)
func _tertumpu(e: Dictionary) -> bool:
	var xf: Transform3D = e.xf
	for i in 9:
		var x: float = (i / 8.0 - 0.5) * (e.w - 0.06)
		for s: float in [-1.0, 1.0]:
			var a := xf * Vector3(x, s * (e.h / 2.0 - 0.03), -0.012)
			if _sinar(a, a + xf.basis.y * s * 0.07) or _sinar(xf * Vector3(x, s * e.h * 0.3, 0.02), xf * Vector3(x, s * e.h * 0.3, -0.07)):
				return true
	return false


## papan bebas digeser sedikit bila tertutup benda di depannya
func _gantung(e: Dictionary) -> Dictionary:
	var terbaik := INF
	var pilih := Vector2.ZERO
	for iy in range(-4, 9):
		for ix in range(-6, 7):
			var b := (absf(ix) + absf(iy)) * 0.1
			if b >= terbaik or (b > 0.0 and _tertumpu(e)):
				continue
			var q: Transform3D = (e.xf as Transform3D).translated_local(Vector3(ix * 0.1, iy * 0.1, 0))
			for r: Dictionary in _rect:
				var l: Vector3 = q.affine_inverse() * (r.xf as Transform3D).origin
				if absf(l.z) < 0.35 and absf(l.x) < (r.w + e.w) / 2.0 + 0.05 and absf(l.y) < (r.h + e.h) / 2.0 + 0.05:
					b += 5.0
			b += (1.0 - _terlihat(e, q.origin, 0.0)) * 4.0 + (1.0 - _terlihat(e, q.origin, 0.6)) * 2.0
			if b < terbaik:
				terbaik = b
				pilih = Vector2(ix, iy) * 0.1
	return {"d": [snappedf(pilih.x, 0.001), snappedf(pilih.y, 0.001), 0.0], "batang": _penyangga(e, pilih.x, pilih.y)}


func _nilai(e: Dictionary, dx: float, dy: float) -> Dictionary:
	var xf: Transform3D = e.xf
	var o := xf * Vector3(dx, dy, 0)
	var r := {"cacat": 0.0, "lihat": 0.0, "dinding": 0, "z": 0.0, "celah": 0.0}
	var nx := maxi(3, int(ceil(e.w / 0.16)) + 1)
	var ny := maxi(3, int(ceil(e.h / 0.14)) + 1)
	var tertutup := 0
	var zmax := -INF
	var zmin := INF
	var sudut := INF
	for i in nx:
		for j in ny:
			var t := o + xf.basis * Vector3((float(i) / (nx - 1) - 0.5) * (e.w - 0.02), (float(j) / (ny - 1) - 0.5) * (e.h - 0.02), 0)
			var h := _sinar(t + xf.basis.z * 0.28, t - xf.basis.z * 0.5, DIAM)
			if h.is_empty():
				r.cacat = 100.0
				continue
			var z: float = xf.basis.z.dot(h.position - t)
			if _sinar(h.position + xf.basis.z * 0.004, h.position + xf.basis.z * 0.32, GERAK | LAIN):
				tertutup += 1                               # tersapu daun pintu di salah satu keadaannya
			r.dinding += 1
			zmax = maxf(zmax, z)
			zmin = minf(zmin, z)
			if (i == 0 or i == nx - 1) and (j == 0 or j == ny - 1):
				sudut = minf(sudut, z)
	if r.dinding < nx * ny * 0.5:
		r.dinding = 0
	if r.cacat >= 100.0:
		return r
	r.cacat = 6.0 * minf(1.0, tertutup * 3.0 / (nx * ny))
	r["sapu"] = tertutup
	r.z = zmax + TEBAL
	var ruas := zmax - zmin
	if ruas > 0.024:                                       # tidak rata: berdiri di atas selongsong jarak
		r.celah = zmax + TEBAL - sudut + 0.01
		r.cacat += 0.5 + ruas * 8.0
	for q: Dictionary in _rect:
		var l: Vector3 = xf.affine_inverse() * (q.xf as Transform3D).origin - Vector3(dx, dy, 0)
		if (q.xf as Transform3D).basis.z.dot(xf.basis.z) > 0.7 and absf(l.z) < 0.35 \
				and absf(l.x) < (q.w + e.w) / 2.0 + 0.05 and absf(l.y) < (q.h + e.h) / 2.0 + 0.04:
			r.cacat = 200.0
			return r
	var p := xf * Vector3(dx, dy, r.z)
	r.lihat = _terlihat(e, p, 0.0) * 0.5 + _terlihat(e, p, 0.9) * 0.25 + _terlihat(e, p, -0.9) * 0.25
	r.cacat += (1.0 - r.lihat) * 8.0
	return r
