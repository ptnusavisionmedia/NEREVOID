extends RefCounted
## Dunia dummy NV2 untuk uji WORLD (bukan bagian permainan): koridor memanjang x=-2..50, empat ruang dipisah pintu/sekat,
## penanda I_*/CP*/SP_*/ST_*, mekanisme MECH_* (S_*, Sweep, NavLink), navmesh sintetis. Dipakai oleh test_dunia.gd.
## Muat dengan load(), bukan preload (tool ini tidak terdaftar sebagai class_name).

const STATION := preload("res://scripts/nv2/station.gd")
const Z := 3.0           # setengah lebar koridor
const PINTU_X := {"PINTU_A04_TIMUR": 10.0, "SEKAT_A03A": 20.0, "SEGEL_C02": 30.0, "REL_C03": 40.0}


static func kotak(induk: Node, nama: String, ukuran: Vector3, pos: Vector3, warna: Color = Color(0.4, 0.45, 0.5), kolisi: bool = true) -> Node3D:
	var n: Node3D
	if kolisi:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = ukuran
		cs.shape = bs
		sb.add_child(cs)
		n = sb
	else:
		n = Node3D.new()
	n.name = nama
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = ukuran
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = warna
	mi.material_override = m
	n.add_child(mi)
	induk.add_child(n)
	n.position = pos
	return n


static func penanda(induk: Node, nama: String, pos: Vector3, meta: Dictionary = {}, yaw: float = 0.0) -> Marker3D:
	var m := Marker3D.new()
	m.name = nama
	induk.add_child(m)
	m.position = pos
	m.rotation.y = yaw
	for k in meta.keys():
		m.set_meta(k, meta[k])
	return m


static func sweep(induk: Node, ukuran: Vector3) -> Area3D:
	var a := Area3D.new()
	a.name = "Sweep"
	a.collision_layer = 0
	a.collision_mask = 4 | 8 | 16
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = ukuran
	cs.shape = bs
	a.add_child(cs)
	induk.add_child(a)
	return a


## Pintu geser vertikal pada gerbang lebar 2 m di x: S_<tutup> penuh (berkolisi), S_<buka> terangkat (tanpa kolisi).
static func pintu(induk: Node, id: String, x: float, tutup: String, buka: String, awal: String, nav: bool = true) -> Node3D:
	var mech := Node3D.new()
	mech.name = "MECH_" + id
	induk.add_child(mech)
	mech.position = Vector3(x, 0, 0)
	mech.set_meta("states", [tutup, buka])
	mech.set_meta("default", awal)
	mech.set_meta("room", "UJI")
	var st := Node3D.new()
	st.name = "S_" + tutup
	mech.add_child(st)
	kotak(st, "Daun", Vector3(0.3, 2.6, 2.0), Vector3(0, 1.3, 0), Color(0.5, 0.2, 0.2))
	var sb := Node3D.new()
	sb.name = "S_" + buka
	mech.add_child(sb)
	sb.position = Vector3(0, 2.7, 0)
	kotak(sb, "Daun", Vector3(0.3, 2.6, 2.0), Vector3(0, 1.3, 0), Color(0.2, 0.5, 0.2), false)
	sweep(mech, Vector3(1.4, 2.2, 2.4)).position = Vector3(0, 1.1, 0)
	if nav:
		var l := NavigationLink3D.new()
		l.name = "NavLink"
		l.start_position = Vector3(-0.9, 0, 0)
		l.end_position = Vector3(0.9, 0, 0)
		l.bidirectional = true
		l.set_meta("aktif", [buka])
		mech.add_child(l)
	return mech


static func bangun() -> Node3D:
	var akar := Node3D.new()
	akar.name = "StasiunNadir"
	akar.set_script(STATION)
	# lantai, dinding luar
	kotak(akar, "Lantai", Vector3(54, 0.5, 2 * Z), Vector3(25, -0.25, 0), Color(0.3, 0.3, 0.32))
	kotak(akar, "DindingU", Vector3(54, 3.2, 0.4), Vector3(25, 1.6, -Z - 0.2))
	kotak(akar, "DindingS", Vector3(54, 3.2, 0.4), Vector3(25, 1.6, Z + 0.2))
	kotak(akar, "UjungBarat", Vector3(0.4, 3.2, 2 * Z), Vector3(-2.2, 1.6, 0))
	kotak(akar, "UjungTimur", Vector3(0.4, 3.2, 2 * Z), Vector3(52.2, 1.6, 0))
	kotak(akar, "Atap", Vector3(54, 0.4, 2 * Z), Vector3(25, 3.4, 0))
	# sekat ruang: dinding dengan gerbang lebar 2 m (z -1..1)
	for x in [10.0, 20.0, 30.0]:
		kotak(akar, "SekatRuang_%d" % int(x), Vector3(0.3, 3.2, Z - 1.0), Vector3(x, 1.6, -(Z + 1.0) / 2.0))
		kotak(akar, "SekatRuangS_%d" % int(x), Vector3(0.3, 3.2, Z - 1.0), Vector3(x, 1.6, (Z + 1.0) / 2.0))
		kotak(akar, "AmbangAtas_%d" % int(x), Vector3(0.3, 0.6, 2.0), Vector3(x, 2.9, 0))
	# mekanisme
	var mk := Node3D.new()
	mk.name = "Mekanisme"
	akar.add_child(mk)
	pintu(mk, "PINTU_A04_TIMUR", 10.0, "terkunci", "terbuka", "terkunci")
	pintu(mk, "SEKAT_A03A", 20.0, "tertutup", "terbuka", "terbuka")
	pintu(mk, "SEGEL_C02", 30.0, "tertutup", "terbuka", "tertutup")
	# rel C03: palang yang bergerak dari z=-2.5 (awal) ke tengah (maju); sapuan = jalur palang
	var rel := Node3D.new()
	rel.name = "MECH_REL_C03"
	mk.add_child(rel)
	rel.position = Vector3(44, 0, 0)
	rel.set_meta("states", ["awal", "maju"])
	rel.set_meta("default", "awal")
	var ra := Node3D.new()
	ra.name = "S_awal"
	rel.add_child(ra)
	kotak(ra, "Palang", Vector3(0.4, 1.0, 2.0), Vector3(0, 0.5, -2.0), Color(0.8, 0.7, 0.1))
	var rm := Node3D.new()
	rm.name = "S_maju"
	rel.add_child(rm)
	rm.position = Vector3(0, 0, 2.0)
	kotak(rm, "Palang", Vector3(0.4, 1.0, 2.0), Vector3(0, 0.5, -2.0), Color(0.9, 0.8, 0.1))
	sweep(rel, Vector3(1.0, 1.2, 4.0)).position = Vector3(0, 0.6, 0)
	# air C01: empat tinggi (visual, tanpa kolisi)
	var air := Node3D.new()
	air.name = "MECH_AIR_C01"
	mk.add_child(air)
	air.position = Vector3(46, 0, 0)
	air.set_meta("states", ["0", "1", "2", "3"])
	air.set_meta("default", "3")
	for i in 4:
		var s := Node3D.new()
		s.name = "S_%d" % i
		air.add_child(s)
		s.position = Vector3(0, -1.0 + 0.7 * i, 0)
		kotak(s, "Air", Vector3(3.0, 0.2, 4.0), Vector3(0, 0, 0), Color(0.1, 0.3, 0.8, 0.6), false)
	# uap C01 dengan volume bahaya
	var uap := Node3D.new()
	uap.name = "MECH_UAP_C01"
	mk.add_child(uap)
	uap.position = Vector3(48, 0, 0)
	uap.set_meta("states", ["off", "on"])
	uap.set_meta("default", "off")
	var uo := Node3D.new()
	uo.name = "S_off"
	uap.add_child(uo)
	var un := Node3D.new()
	un.name = "S_on"
	uap.add_child(un)
	kotak(un, "Kabut", Vector3(1.6, 2.0, 5.0), Vector3(0, 1.0, 0), Color(0.9, 0.9, 0.9, 0.4), false)
	var vol := Area3D.new()
	vol.name = "Volume"
	var vcs := CollisionShape3D.new()
	var vbs := BoxShape3D.new()
	vbs.size = Vector3(1.6, 2.0, 5.0)
	vcs.shape = vbs
	vol.add_child(vcs)
	uap.add_child(vol)
	vol.position = Vector3(0, 1.0, 0)
	# dudukan modul B01 (barang berpindah)
	var dm := Node3D.new()
	dm.name = "MECH_DUDUKAN_MODUL"
	mk.add_child(dm)
	dm.position = Vector3(5, 0, 2.5)
	dm.set_meta("states", ["terisi", "kosong"])
	dm.set_meta("default", "terisi")
	var d1 := Node3D.new()
	d1.name = "S_terisi"
	dm.add_child(d1)
	kotak(d1, "Modul", Vector3(0.4, 0.4, 0.4), Vector3(0, 1.0, 0), Color(0.2, 0.8, 0.9))
	var d2 := Node3D.new()
	d2.name = "S_kosong"
	dm.add_child(d2)
	kotak(d2, "Rahang", Vector3(0.5, 0.1, 0.5), Vector3(0, 0.9, 0), Color(0.3, 0.3, 0.3), false)
	# sekat lab berputar (A/B), S_A/S_B pose berbeda
	var sl := Node3D.new()
	sl.name = "MECH_SEKAT_LAB"
	mk.add_child(sl)
	sl.position = Vector3(26, 0, 0)
	sl.set_meta("states", ["A", "B"])
	sl.set_meta("default", "A")
	var sa := Node3D.new()
	sa.name = "S_A"
	sl.add_child(sa)
	kotak(sa, "Daun", Vector3(2.0, 2.0, 0.2), Vector3(0, 1.0, -1.0), Color(0.6, 0.6, 0.2))
	var sbb := Node3D.new()
	sbb.name = "S_B"
	sl.add_child(sbb)
	sbb.position = Vector3(0, 0, 2.0)
	kotak(sbb, "Daun", Vector3(2.0, 2.0, 0.2), Vector3(0, 1.0, -1.0), Color(0.7, 0.7, 0.2))
	sweep(sl, Vector3(2.2, 2.0, 1.2)).position = Vector3(0, 1.0, 0)
	# penanda
	var marc := Node3D.new()
	marc.name = "Marcadores"
	akar.add_child(marc)
	var nv2 := Node3D.new()
	nv2.name = "NV2"
	marc.add_child(nv2)
	var cp_x := {"CP0": 1.0, "CP1": 8.0, "CP2": 12.0, "CP3": 14.0, "CP4": 16.0, "CP5": 18.0, "CP5B": 36.0, "CP6": 33.0, "CP7": 41.0, "CP8": 49.0}
	for k in cp_x.keys():
		penanda(nv2, k, Vector3(cp_x[k], 0, 0), {"room": "UJI"}, -PI / 2.0)
	penanda(nv2, "I_A02_POS", Vector3(3, 1.0, -2.6), {"stand": Vector3(3, 0, -1.4), "look": Vector3(3, 1.0, -2.6), "room": "A02", "radius": 1.6})
	penanda(nv2, "I_A03_PILAR", Vector3(7, 1.0, 0), {"stand": Vector3(7, 0, 0), "look": Vector3(7, 1.0, 0), "room": "A03", "radius": 2.0})
	penanda(nv2, "I_A03_SEKAT", Vector3(19.4, 1.0, 1.9), {"stand": Vector3(18.6, 0, 1.6), "look": Vector3(20, 1.0, 1.0), "room": "A03", "radius": 1.8})
	penanda(nv2, "I_B01_MODUL", Vector3(5, 1.0, 2.5), {"stand": Vector3(5, 0, 1.5), "look": Vector3(5, 1.0, 2.5), "room": "B01", "radius": 1.6})
	penanda(nv2, "I_B01_MODUL_ALT", Vector3(5, 1.0, 2.5), {"stand": Vector3(6.5, 0, 1.5), "look": Vector3(5, 1.0, 2.5), "room": "B01", "radius": 1.0})
	penanda(nv2, "I_B03_SEKAT", Vector3(26, 1.0, 2.0), {"stand": Vector3(26, 0, 2.2), "look": Vector3(26, 1.0, 1.0), "room": "B03", "radius": 1.8})
	penanda(nv2, "I_C02_SEGEL", Vector3(29.2, 1.0, 1.4), {"stand": Vector3(28.6, 0, 1.4), "look": Vector3(30, 1.0, 1.0), "room": "C01", "radius": 1.8})
	penanda(nv2, "I_C03_REL", Vector3(42.0, 1.0, 2.2), {"stand": Vector3(42.0, 0, 1.8), "look": Vector3(42.0, 1.0, 2.2), "room": "C03", "radius": 1.6})
	penanda(nv2, "I_C01_LEPAS", Vector3(47, 1.0, 2.5), {"stand": Vector3(47, 0, 2.2), "look": Vector3(47, 1.0, 2.5), "room": "C01", "radius": 1.6, "cara": "atas"})
	penanda(nv2, "I_C01_LEPAS_ALT", Vector3(47, 1.0, -2.5), {"stand": Vector3(47, 0, -2.2), "look": Vector3(47, 1.0, -2.5), "room": "C01", "radius": 1.6, "cara": "bawah"})
	penanda(nv2, "I_C04_KELUAR", Vector3(50, 1.0, 0), {"stand": Vector3(49.5, 0, 0), "look": Vector3(50, 1.0, 0), "room": "C04", "radius": 1.6})
	penanda(nv2, "I_TAK_DIKENAL", Vector3(2, 1, 2), {"room": "X"})
	# patroli/slot contoh dan titik K-2 untuk NV2Threat
	penanda(nv2, "SP_A03-01", Vector3(9, 0, -2), {"room": "A03", "patrol": [Vector3(9, 0, -2), Vector3(7, 0, 2)], "escape": Vector3(2, 0, 2)})
	penanda(nv2, "ST_K2_A03R", Vector3(8, 0, 2))
	penanda(nv2, "ST_K2_B01", Vector3(4, 0, 2))
	penanda(nv2, "ST_K2_C03_UTARA", Vector3(44, 0, -2))
	penanda(nv2, "ST_K2_C03_SELATAN", Vector3(44, 0, 2))
	return akar


## Navmesh sintetis: empat ruang terpisah (jalur antar ruang hanya lewat NavigationLink3D pintu yang aktif).
static func navmesh() -> NavigationMesh:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.2
	nm.cell_height = 0.15
	var v := PackedVector3Array()
	var batas: Array = [[-1.8, 9.4], [10.6, 19.4], [20.6, 29.4], [30.6, 51.8]]
	var zz: float = Z - 0.4
	for r in batas:
		var i: int = v.size()
		v.append(Vector3(r[0], 0, -zz))
		v.append(Vector3(r[1], 0, -zz))
		v.append(Vector3(r[1], 0, zz))
		v.append(Vector3(r[0], 0, zz))
		nm.vertices = v
		nm.add_polygon(PackedInt32Array([i, i + 1, i + 2, i + 3]))
	return nm
