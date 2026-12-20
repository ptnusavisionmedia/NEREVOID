extends RefCounted
## Lantai uji sintetis untuk sistem ancaman V2 (peta V2 asli dibangun pekerja lain).
## Tata letak (meter, +X timur, -Z utara): koridor AB di selatan (z -2..12, sektor aman) dan enam ruang di utara
## (z -14..-2): A03, A05a, B01, B03, B05, C03; tiap ruang punya satu pintu 2,5 m ke koridor.
## Penanda mengikuti KONTRAK §3: SP_<id>, ST_K2_*, ST_RUANG_<kode> (AABB), CP0.., I_*.

const RUANG := [
	["A03", 14.0], ["A05a", 14.0], ["B01", 16.0], ["B03", 28.0], ["B05", 14.0], ["C03", 32.0],
]
## jarak aman jalur navigasi dari benda solid (setengah lebar kapsul terbesar + sela)
const MARGIN := 0.8
const SEKTOR_SLOT := {"A03": "A03", "A05a": "A05a", "B01": "B01", "B03": "B03", "B05": "B05", "C03": "C03"}

var akar: Node3D
var pusat: Dictionary = {}       # kode -> cx
var lebar: Dictionary = {}
var nav_region: NavigationRegion3D
var penanda: Node3D


static func kotak(parent: Node3D, nama: String, pos: Vector3, ukuran: Vector3, permukaan := "", kaca := false) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = nama
	b.position = pos
	b.collision_layer = 1
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = ukuran
	cs.shape = sh
	b.add_child(cs)
	if permukaan != "":
		b.set_meta("permukaan", permukaan)
	if kaca:
		b.set_meta("kaca", true)
	parent.add_child(b)
	return b


func bangun(parent: Node) -> void:
	akar = Node3D.new()
	akar.name = "Stasiun"
	parent.add_child(akar)
	penanda = Node3D.new()
	penanda.name = "Marcadores"
	akar.add_child(penanda)
	var nv2 := Node3D.new()
	nv2.name = "NV2"
	penanda.add_child(nv2)
	penanda = nv2
	var x := -66.5
	for r in RUANG:
		pusat[r[0]] = x + float(r[1]) / 2.0
		lebar[r[0]] = float(r[1])
		x += float(r[1]) + 3.0
	var geo := NavigationMeshSourceGeometryData3D.new()
	geo.add_faces(PackedVector3Array([
		Vector3(-70, 0, -14), Vector3(70, 0, -14), Vector3(70, 0, 12),
		Vector3(-70, 0, -14), Vector3(70, 0, 12), Vector3(-70, 0, 12)]), Transform3D.IDENTITY)
	var lantai := Node3D.new()
	lantai.name = "Lantai"
	akar.add_child(lantai)
	# lantai ruang (pelat) dan koridor (pelat/karet/kisi/pelat)
	var cb: float = pusat["B01"]
	var wb: float = lebar["B01"]
	var xb0 := cb - wb / 2.0
	var xb1 := cb + wb / 2.0
	kotak(lantai, "L_ruang1", Vector3((-70.0 + xb0) / 2.0, -0.25, -8), Vector3(xb0 + 70.0, 0.5, 12), "pelat")
	kotak(lantai, "L_b01_karet", Vector3((xb0 + cb) / 2.0, -0.25, -8), Vector3(cb - xb0, 0.5, 12), "karet")
	kotak(lantai, "L_b01_kisi", Vector3((cb + xb1) / 2.0, -0.25, -8), Vector3(xb1 - cb, 0.5, 12), "kisi")
	kotak(lantai, "L_ruang2", Vector3((xb1 + 70.0) / 2.0, -0.25, -8), Vector3(70.0 - xb1, 0.5, 12), "pelat")
	kotak(lantai, "L_h1", Vector3(-47, -0.25, 5), Vector3(46, 0.5, 14), "pelat")
	kotak(lantai, "L_h2", Vector3(-16, -0.25, 5), Vector3(16, 0.5, 14), "karet")
	kotak(lantai, "L_h3", Vector3(0, -0.25, 5), Vector3(16, 0.5, 14), "kisi")
	kotak(lantai, "L_h4", Vector3(39, -0.25, 5), Vector3(62, 0.5, 14), "pelat")
	var dinding := Node3D.new()
	dinding.name = "Dinding"
	akar.add_child(dinding)
	_dinding(dinding, geo, "luar_s", Vector3(0, 1.5, 12.2), Vector3(140.8, 3, 0.4))
	_dinding(dinding, geo, "luar_u", Vector3(0, 1.5, -14.2), Vector3(140.8, 3, 0.4))
	_dinding(dinding, geo, "luar_b", Vector3(-70.2, 1.5, -1), Vector3(0.4, 3, 26.4))
	_dinding(dinding, geo, "luar_t", Vector3(70.2, 1.5, -1), Vector3(0.4, 3, 26.4))
	for r in RUANG:
		var k: String = r[0]
		var cx: float = pusat[k]
		var w: float = lebar[k]
		_dinding(dinding, geo, "s_" + k + "_b", Vector3(cx - w / 2.0 - 0.2, 1.5, -8), Vector3(0.4, 3, 12))
		_dinding(dinding, geo, "s_" + k + "_t", Vector3(cx + w / 2.0 + 0.2, 1.5, -8), Vector3(0.4, 3, 12))
		var kiri := (w / 2.0 - 1.6)
		_dinding(dinding, geo, "d_" + k + "_a", Vector3(cx - (1.6 + kiri / 2.0), 1.5, -2), Vector3(kiri, 3, 0.4))
		_dinding(dinding, geo, "d_" + k + "_c", Vector3(cx + (1.6 + kiri / 2.0), 1.5, -2), Vector3(kiri, 3, 0.4))
		ruang_marker(k, cx, w)
	# kolom dan peti di C03 (pelindung solid untuk terjangan dan lintasan servis)
	var c3: float = pusat["C03"]
	for px in [-8.0, -1.0, 6.0]:
		_dinding(dinding, geo, "kolom_%d" % int(px), Vector3(c3 + px, 1.5, -8.0), Vector3(1.2, 3, 1.2))
	_dinding(dinding, geo, "peti_c03", Vector3(c3 + 11.0, 0.75, -6.0), Vector3(2.4, 1.5, 1.4))
	# pelindung di B03 (alat)
	var b3: float = pusat["B03"]
	_dinding(dinding, geo, "alat_b03a", Vector3(b3 - 4.0, 1.0, -8.0), Vector3(2.0, 2, 1.0))
	_dinding(dinding, geo, "alat_b03b", Vector3(b3 + 5.0, 1.0, -5.0), Vector3(2.0, 2, 1.0))
	var nm := NavigationMesh.new()
	nm.agent_radius = 0.75
	nm.agent_height = 2.0
	nm.cell_size = 0.25
	nm.cell_height = 0.2
	nm.agent_max_climb = 0.2
	NavigationServer3D.bake_from_source_geometry_data(nm, geo)
	nav_region = NavigationRegion3D.new()
	nav_region.navigation_mesh = nm
	akar.add_child(nav_region)
	ruang_marker("AB", 0.0, 140.0, true)
	marker("CP0", Vector3(0, 0, 8), {"room": "AB"})
	marker("CP1", Vector3(-60, 0, 8), {"room": "AB"})
	marker("CP3", Vector3(30, 0, 8), {"room": "AB"})
	# pemukul K-2
	marker("ST_K2_A03R", Vector3(pusat["A03"] - 5.0, 0, -4.0), {"room": "A03"})
	marker("ST_K2_B01", Vector3(pusat["B01"] - 6.0, 0, -10.0), {"room": "B01"})
	marker("ST_K2_B03_TRANSDUSER", Vector3(pusat["B03"] + 10.0, 0, -4.0), {"room": "B03"})
	marker("ST_PINTU_LAB", Vector3(pusat["B03"], 0, -2.0), {"room": "B03", "radius": 1.6})
	marker("ST_K2_C03_UTARA", Vector3(c3 + 12.0, 0, -12.5), {"room": "C03"})
	marker("ST_K2_C03_SELATAN", Vector3(c3 + 12.0, 0, -3.0), {"room": "C03"})
	marker("ST_CERUK_AB", Vector3(-20, 0, 9), {"room": "AB"})
	# slot SP_*
	var per_ruang := {}
	var data := FileAccess.open("res://data/nv2/spawn_nv2.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(data.get_as_text())
	for s in d.slot:
		var sek: String = s.sektor
		per_ruang[sek] = int(per_ruang.get(sek, 0)) + 1
	var idx := {}
	for s in d.slot:
		var sek2: String = s.sektor
		var n := int(per_ruang[sek2])
		var j := int(idx.get(sek2, 0))
		idx[sek2] = j + 1
		var cx2: float = pusat[sek2]
		var w2: float = lebar[sek2]
		var px2 := cx2 - w2 / 2.0 + 2.0 + float(j) * (w2 - 4.0) / maxf(float(n - 1), 1.0)
		var pos := Vector3(px2, 0, -12.0)
		var patrol: Array = [pos, Vector3(px2, 0, -8.0), Vector3(px2 + 3.0, 0, -5.5)]
		if sek2 == "C03" and s.id == "C03-03":
			pos = Vector3(c3 + 14.0, 0, -8.0)
			patrol = [pos, Vector3(c3 + 3.0, 0, -8.0), Vector3(c3 + 12.0, 0, -4.5), Vector3(c3 + 12.0, 0, -11.5)]
		var esc := Vector3(px2, 0, -13.0)
		if sek2 == "C03" and s.id != "C03-03":
			esc = Vector3(c3 - 14.0, 0, -3.5 if s.id == "C03-01" else -12.5)
		marker("SP_" + str(s.id), pos, {"room": sek2, "patrol": patrol, "escape": esc})


func _dinding(parent: Node3D, geo: NavigationMeshSourceGeometryData3D, nama: String, pos: Vector3, ukuran: Vector3) -> void:
	kotak(parent, nama, pos, ukuran)
	var hx := ukuran.x / 2.0 + MARGIN
	var hz := ukuran.z / 2.0 + MARGIN
	geo.add_projected_obstruction(PackedVector3Array([
		Vector3(pos.x - hx, 0, pos.z - hz), Vector3(pos.x + hx, 0, pos.z - hz),
		Vector3(pos.x + hx, 0, pos.z + hz), Vector3(pos.x - hx, 0, pos.z + hz)]), 0.0, 3.0, true)


func marker(nama: String, pos: Vector3, meta: Dictionary = {}) -> Marker3D:
	var m := Marker3D.new()
	m.name = nama
	penanda.add_child(m)
	m.position = pos
	for k in meta:
		m.set_meta(k, meta[k])
	return m


func ruang_marker(kode: String, cx: float, w: float, koridor := false) -> void:
	var zmin := -2.0 if koridor else -14.0
	var zmax := 12.0 if koridor else -2.0
	marker("ST_RUANG_" + kode, Vector3(cx, 0, (zmin + zmax) / 2.0), {
		"min": Vector3(cx - w / 2.0, -1.0, zmin), "max": Vector3(cx + w / 2.0, 4.0, zmax)})
