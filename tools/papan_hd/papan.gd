extends RefCounted
## Papan, rambu, label, dan layar dinding hasil model Blender (tools/papan_hd). Dipakai generator V1 dan V2.
## Semua cetakan berada di satu atlas dan satu bahan, jadi Batch menggabungkannya menjadi sedikit mesh.
## Alur: generator mencatat papan yang dipakai (NV_PAPAN_CATAT=1) -> cetak.py membuat atlas -> generator dijalankan lagi.
## posisi_v1/v2.json (atur_posisi.gd): geseran tiap papan agar menempel di dinding, tidak terhalang, dan tidak bertumpuk.

const D := "res://assets/nadir/models/papan/"
const T := "res://assets/nadir/textures/papan/"
const BAHAN := D + "bahan_papan.tres"
## tulisan yang hanya ada di peta V3 punya atlas sendiri; atlas bersama V1/V2 tidak bergeser
const D3 := "res://assets/nadir_v2/papan_v3/"
const BAHAN3 := D3 + "bahan_papan_v3.tres"

static var _atlas := {}
static var _atlas3 := {}
static var _posisi := {}
static var _bentuk := {}          # nama -> [[verts, normals, uvs, idx, bahan], ...]
static var _mesh := {}
static var catat := {}
static var papan := {}            # kunci tempat -> keterangan (untuk atur_posisi.gd)


static func reset() -> void:
	catat.clear()
	papan.clear()
	_mesh.clear()
	_atlas = _json(D + "atlas.json")
	_atlas3 = _json(D3 + "atlas.json") if OS.get_environment("NV2_WORK").begins_with("v3") else {}
	_posisi = {"v1": _json(D + "posisi_v1.json"), "v2": _json(D + "posisi_v2.json"), "v3": _json(D + "posisi_v3.json")}


static func _json(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	return d if d is Dictionary else {}


## dipanggil di akhir generator
static func selesai(kit: GDScript) -> void:
	var v := _versi(kit)
	if OS.get_environment("NV_PAPAN_CATAT") != "":
		_tulis(OS.get_environment("NV_PAPAN_CATAT") + "/catat_%s.json" % v, catat)
	if OS.get_environment("NV_PAPAN_TEMPAT") != "":
		_tulis(OS.get_environment("NV_PAPAN_TEMPAT") + "/tempat_%s.json" % v, papan)
	print("[papan] %d jenis cetakan, %d papan" % [catat.size(), papan.size()])


static func _tulis(p: String, d: Dictionary) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(JSON.stringify(d, " "))
	f.close()


static func _versi(kit: GDScript) -> String:
	return "v2" if kit.resource_path.contains("nadir_v2") else "v1"


# ------------------------------------------------------------------ bentuk
static func _muat_bentuk() -> void:
	if not _bentuk.is_empty():
		return
	var r: Node = (load(D + "papan.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		var s := []
		for i in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(i)
			var xf := m.transform
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			for k in v.size():
				v[k] = xf * v[k]
				n[k] = (xf.basis * n[k]).normalized()
			s.append([v, n, a[Mesh.ARRAY_TEX_UV], a[Mesh.ARRAY_INDEX], m.mesh.surface_get_material(i).resource_name])
		_bentuk[String(m.name)] = s
	r.free()


## mesh dengan tepi tetap: titik di luar tengah digeser sesuai ukuran, jadi bingkai dan baut tidak melar.
## Permukaan "muka" memakai kotak cetakan `uv`; permukaan lain memakai contoh warna atlas bernama sama.
static func bangun(nama: String, w: float, h: float, uv: Array, belakang := 0.0) -> ArrayMesh:
	var k := "%s|%.3f|%.3f|%s|%.3f" % [nama, w, h, str(uv), belakang]
	if _mesh.has(k):
		return _mesh[k]
	_muat_bentuk()
	var tiga := uv.size() > 4
	var warna: Dictionary = _atlas3.warna if tiga else _atlas.warna
	var info: Dictionary = (_atlas.get("bentuk", {}) as Dictionary).get(nama, {"w": 1.0, "h": 1.0})
	var dx: float = (w - float(info.w)) / 2.0
	var dy: float = (h - float(info.h)) / 2.0
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var U := PackedVector2Array()
	var I := PackedInt32Array()
	for s: Array in _bentuk[nama]:
		var r: Array = uv if String(s[4]) == "muka" else warna.get(String(s[4]), [0, 0, 0, 0])
		if String(s[4]) != "muka" and not warna.has(String(s[4])):
			push_error("papan: contoh warna %s tidak ada di atlas" % s[4])
		var b := V.size()
		for i in (s[0] as PackedVector3Array).size():
			var p: Vector3 = s[0][i]
			p.x += signf(p.x) * dx if absf(p.x) > 0.02 else 0.0
			p.y += signf(p.y) * dy if absf(p.y) > 0.02 else 0.0
			if belakang > 0.0 and p.z < -0.5:          # kaki dudukan: ujung belakang (z -1) ditarik sampai dinding
				p.z = -belakang
			V.append(p)
			N.append(s[1][i])
			var q: Vector2 = s[2][i]
			U.append(Vector2(lerpf(r[0], r[2], clampf(q.x, 0, 1)), lerpf(r[1], r[3], clampf(q.y, 0, 1))))
		for j: int in s[3]:
			I.append(b + j)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V
	a[Mesh.ARRAY_NORMAL] = N
	a[Mesh.ARRAY_TEX_UV] = U
	a[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	if tiga:
		m.set_meta("atlas3", true)
	_mesh[k] = m
	return m


static func _pasang(kit: GDScript, g: Node, nm: String, mesh: Mesh, xf := Transform3D.IDENTITY) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = load(BAHAN3 if mesh.has_meta("atlas3") else BAHAN)
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if nm != "Tulisan" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("gabung", true)
	kit._own(mi, g)


## kotak cetakan di atlas; mencatat pemakaian agar cetak.py tahu apa yang harus dibuat
static func _cetakan(gaya: String, teks: String, w: float, h: float, col: Color) -> Array:
	var k := "%s|%.2f|%.2f|%s|%s" % [gaya, w, h, col.to_html(false), teks]
	catat[k] = {"gaya": gaya, "teks": teks, "w": w, "h": h, "col": col.to_html(false)}
	var c: Dictionary = _atlas.get("cetak", {})
	if c.has(k):
		return c[k]
	var c3: Dictionary = _atlas3.get("cetak", {})
	if c3.has(k):
		return (c3[k] as Array) + [3]
	if OS.get_environment("NV_PAPAN_CATAT") == "":
		push_error("papan: cetakan belum ada di atlas (jalankan tools/papan_hd/pasang_papan.sh): " + k)
	return [0, 0, 0, 0]


static func _tempat(kit: GDScript, g: Node3D, teks: String, w: float, h: float, jenis: String) -> Dictionary:
	var p := g.get_parent()
	var pp: Vector3 = (p as Node3D).position if p is Node3D else Vector3.ZERO      # induk bernama sama di ruang lain
	var k := "%s(%.1f,%.1f,%.1f)/%s@%.2f,%.2f,%.2f" % [p.name if p else &"", pp.x, pp.y, pp.z, teks.replace("\n", " "), g.position.x, g.position.y, g.position.z]
	var vp := _versi(kit)
	if vp == "v2" and OS.get_environment("NV2_WORK").begins_with("v3"):
		vp = "v3"               # peta V3 punya dinding dan papan sendiri: geserannya dihitung terpisah
	var d: Dictionary = (_posisi.get(vp, {}) as Dictionary).get(k, {})
	papan[k] = {"w": w, "h": h, "jenis": jenis, "teks": teks}
	g.set_meta("papan", k)
	g.set_meta("papan_ukuran", Vector2(w, h))
	if d.has("d"):
		var o := Vector3(d.d[0], d.d[1], d.d[2])
		g.position += g.transform.basis * o
		g.set_meta("papan_geser", o)
	return d


# ------------------------------------------------------------------ papan rambu
## pelat logam berlipat dengan baut; `teks` tetap sama seperti sebelumnya (meta "teks" untuk audit)
static func pelat(kit: GDScript, parent: Node, teks: String, pos: Vector3, yaw: float, w: float, h: float, col: Color, gaya := "") -> Node3D:
	var g: Node3D = kit.node3d(parent, "Sinyal_" + teks.substr(0, 8).replace(" ", "_").replace("\n", "_"), pos, Vector3(0, yaw, 0))
	g.set_meta("teks", teks)
	if gaya == "":
		gaya = "led" if h < 0.2 and _keadaan(parent) else "pelat"
	var d := _tempat(kit, g, teks, w, h, gaya)
	_pasang(kit, g, "Pelat", bangun("led" if gaya == "led" else "pelat", w, h, _cetakan(gaya, teks, w, h, col)))
	var celah: float = float(d.get("celah", 0.0))
	if celah > 0.02 and gaya != "led":
		_pasang(kit, g, "Dudukan", bangun("dudukan2" if w < 0.75 else "dudukan4", w, h, [0, 0, 0, 0], celah))
	var i := 0
	for b: Array in d.get("batang", []):                 # papan tanpa dinding: batang ke langit-langit atau kaki ke lantai
		var t: float = b[2] - b[1]
		var m := bangun("batang", 0.0, t, [0, 0, 0, 0])
		_pasang(kit, g, "Batang%d" % i, m, Transform3D(Basis(), Vector3(b[0], (b[1] + b[2]) / 2.0, -0.018)))
		i += 1
	return g


static func _keadaan(n: Node) -> bool:
	while n != null:
		if String(n.name).begins_with("S_"):
			return true
		n = n.get_parent()
	return false


## tulisan kecil yang dulu melayang: label ukir berbaut, lampu tulisan (keadaan mesin), atau panel lantai
static func label(kit: GDScript, parent: Node, teks: String, pos: Vector3, yaw: float, px: float, col: Color, size: int, gaya := "", lebar := 0.0) -> Node3D:
	var em := px * size
	if gaya == "":
		gaya = "led" if _keadaan(parent) else "tag"
	var n := 1
	var ln := teks.split("\n")
	for s in ln:
		n = maxi(n, s.strip_edges().length())
	var w := em * (n * 0.66 + 1.1)
	var h := em * (ln.size() * 1.22 + 0.6)
	if gaya == "lantai":
		w = em * (n * 0.72 + 0.9)
		h = em * 1.75
	elif gaya == "nomor":
		w = em * 0.95
		h = em * 1.05
	if lebar > 0.0:
		w = minf(w, lebar)
		h = minf(h, w * 0.26 * ln.size())
	w = snappedf(w, 0.01)
	h = snappedf(h, 0.01)
	if gaya == "lantai":
		pos.y += 0.004                                  # di atas garis cat, bukan sebidang
	var g: Node3D = kit.node3d(parent, "Label", pos, Vector3(0, yaw, 0))
	g.set_meta("teks", teks)
	g.set_meta("papan_ukuran", Vector2(w, h))
	_pasang(kit, g, "Tulisan", bangun({"led": "led", "lantai": "lantai"}.get(gaya, "tag"), w, h, _cetakan(gaya, teks, w, h, col)))
	return g


## gambar cetak/layar rata (denah, skema, monitor): bentuk = nama mesh Blender
static func gambar(kit: GDScript, parent: Node, nama: String, bentuk: String, pos: Vector3, rot: Vector3, w: float, h: float, nm := "") -> Node3D:
	var g: Node3D = kit.node3d(parent, nm if nm != "" else "Gambar_" + nama, pos, rot)
	g.set_meta("papan_ukuran", Vector2(w, h))
	_pasang(kit, g, "Muka", bangun(bentuk, w, h, _cetakan("gambar", nama, w, h, Color.WHITE)))
	return g


## tanda pipa melengkung mengikuti selongsong
static func pipa(kit: GDScript, parent: Node, teks: String, pos: Vector3, nr: Vector3, sumbu: Vector3, r: float) -> void:
	var z := nr.normalized()
	var x := sumbu.normalized()
	x = (x - z * x.dot(z)).normalized()
	if absf(x.y) < 0.5:
		if Vector3.UP.dot(z.cross(x)) < 0.0:
			x = -x
	elif x.y < 0.0:
		x = -x
	var b := Basis(x, z.cross(x), z)
	var g: Node3D = kit.node3d(parent, "TandaPipa", pos)
	g.basis = b
	g.set_meta("teks", teks)
	_muat_bentuk()
	var uv := _cetakan("pipa", teks, 0.44, 0.24, Color(1, 0.8, 0.1))
	var k := "pipa%.3f" % r
	if not _mesh.has(k):
		var m := bangun("pipa", 1.0, 1.0, uv)
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in v.size():                              # mesh satuan: x -0,5..0,5 panjang; y,z busur jari-jari 1
			v[i] = Vector3(v[i].x * 0.44, v[i].y * r, (v[i].z - 1.0) * r)
		a[Mesh.ARRAY_VERTEX] = v
		var m2 := ArrayMesh.new()
		m2.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_mesh[k] = m2
	_pasang(kit, g, "Tulisan", _mesh[k])
