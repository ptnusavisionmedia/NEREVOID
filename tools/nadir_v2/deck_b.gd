extends RefCounted
## Dek B (Y = -6) untuk NEREVOID V2.2: bengkel B01 (+ karet B01s), distribusi B02, lab B03, arsip B04, gudang B05,
## sel berat B06 (hanya dilihat dari kaca) dan sambungan ke BC. Sumber koordinat: NV2 M02.
## Mekanisme berstatus dibuat sebagai MECH_<ID>/S_<keadaan> (KONTRAK §4); penanda I_/CP/SP_/ST_ lewat Rm.nv2_marker.
## Manifes ditulis ke data/nv2/mech_b.json dan data/nv2/titik_b.json.

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Rm = preload("res://tools/nadir_v2/rooms.gd")
const Dress = preload("res://tools/nadir_v2/dress.gd")
const Props = preload("res://tools/nadir_v2/props.gd")

const ST := {"wall": "wall_b", "floor": "floor_b", "stripe": "stripe_b"}
const Y := -6.0

static var MECH: Array = []        # manifes mekanisme
static var TITIK: Dictionary = {}  # manifes titik
static var SUPPORT: Array = []     # titik tumpu yang diperiksa audit_b: {id, pos, tol}
static var LK := {}                # bukaan penting (hasil Rm.link)


static func V(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


static func _stt(words: Array) -> Dictionary:
	var d: Dictionary = ST.duplicate()
	d["stencil"] = words
	return d


# ---------------------------------------------------------------- definisi ruang dan bukaan
static func define() -> void:
	MECH.clear()
	TITIK.clear()
	SUPPORT.clear()
	LK.clear()
	Rm.room("B01", "BENGKEL", 9.4, 8, 16, 12, Y, 4.4, _stt(["BENGKEL B01", "PERAWATAN BERKALA", "AWAS: KABEL BERTEGANGAN", "JANGAN DISENTUH"]))
	Rm.room("B02", "DISTRIBUSI DAYA", 0.8, 11, 8, 6, Y, 3.4, _stt(["PANEL DAYA", "AWAS: KABEL BERTEGANGAN", "JANGAN DISENTUH", "PERAWATAN BERKALA"]))
	Rm.room("B03", "LABORATORIUM", -21.8, 6, 22, 16, Y, 5.0, _stt(["LAB OBSERVASI", "BAHAN KIMIA", "JANGAN DISENTUH", "PERAWATAN BERKALA"]))
	Rm.room("B04", "ARSIP", -21.8, -2.6, 8, 8, Y, 3.4, _stt(["ARSIP KERING", "JANGAN DISENTUH", "PERAWATAN BERKALA"]))
	Rm.room("B05", "GUDANG AKTUATOR", -32.4, -2.6, 10, 8, Y, 3.8, _stt(["GUDANG SUKU CADANG", "PERAWATAN BERKALA", "JANGAN DISENTUH"]))
	Rm.room("B06", "SEL SUBJEK BERAT", -32.4, 15, 10, 8, Y, 4.4, _stt(["PENAHANAN", "JANGAN DISENTUH"]))
	# terowongan alat di balik dinding barat B06 (hanya makhluk; tunggul buntu, jalur lengkap ke C05 tidak dimodelkan)
	var tt: Dictionary = Rm.room("B06T", "TEROWONGAN ALAT", -37.0, 17, 4, 4, Y, 3.0, _stt(["TEROWONGAN ALAT"]))
	tt.code = "B06"
	# dua bukaan B01 -> B02 (kisi Z 12.3, karet Z 15.7), masing-masing lebar 2.0
	LK.kisi = Rm.link("B01", "B02", 12.3, 2.0, 2.6, NAN, "arch")
	LK.karet = Rm.link("B01", "B02", 15.7, 2.0, 2.6, NAN, "arch")
	LK.lab = Rm.link("B02", "B03", 14.0, 2.0, 2.6, NAN, "arch")
	LK.b04 = Rm.link("B03", "B04", -17.8, 2.0, 2.6, NAN, "arch")
	LK.gudang = Rm.link("B04", "B05", 2.8, 2.0, 2.6, NAN, "arch")
	# kaca B06: SATU bingkai di barat B03, Z 16..20 (lebar 4.0), tanpa lantai penghubung
	LK.kaca = Rm.link("B03", "B06", 18.0, 4.0, 2.3, Y + 0.9, "window")
	LK.tunnel = Rm.link("B06", "B06T", 19.0, 3.0, 2.6, NAN, "arch")
	Rm.window("B03", "N", -4.0, 3.2, 1.1, 1.6)
	Rm.window("B06", "S", -27.4, 2.4, 1.2, 1.2)


static func dress() -> void:
	_b01()
	_b02()
	_b03()
	_b04()
	_b05()
	_b06()
	_pintu()
	_penanda()
	_tulis_manifes()


# ---------------------------------------------------------------- helper mekanisme
static func _mech(room: String, id: String, jenis: String, states: Array, def: String, pos: Vector3, yaw: float, ket: String, parent: Node3D = null) -> Node3D:
	var R: Dictionary = Rm.ROOMS[room]
	var par: Node3D = parent if parent != null else (R.node as Node3D)
	var m := Kit.node3d(par, "MECH_" + id, pos, Vector3(0, yaw, 0))
	m.set_meta("states", states)
	m.set_meta("default", def)
	m.set_meta("room", room)
	var deck_name := String((R.deck as Node).name)
	MECH.append({"id": id, "jenis": jenis, "room": room, "states": states, "default": def,
		"node": "%s/%s/MECH_%s" % [deck_name, String((R.node as Node).name), id], "keterangan": ket})
	return m


## buka satu keadaan: node S_<nama> (+ StaticBody3D "Col" bila solid). Panggil _akhir(s) setelah selesai.
static func _state(m: Node3D, nm: String, solid := true) -> Node3D:
	var s := Kit.node3d(m, "S_" + nm)
	if solid:
		Kit.begin_body(s, "Col")
	return s


static func _akhir(s: Node3D, solid := true) -> void:
	var col: Node = null
	if solid:
		col = s.get_node("Col")
		Kit.end_body()
		if col.get_child_count() == 0:
			s.remove_child(col)
			col.free()
			col = null
	var m := s.get_parent()
	var aktif: bool = ("S_" + String(m.get_meta("default"))) == String(s.name)
	if not aktif:
		s.visible = false
		if col != null:
			(col as CollisionObject3D).collision_layer = 0


static func _sweep(m: Node3D, c: Vector3, size: Vector3, rot := Vector3.ZERO) -> void:
	var a := Area3D.new()
	a.name = "Sweep"
	a.collision_layer = 0
	a.collision_mask = 7
	a.transform = Transform3D(Kit.bs(rot), c)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	m.add_child(a, true)
	a.owner = Kit.OWN
	a.add_child(cs, true)
	cs.owner = Kit.OWN


static func _sweep_poly(m: Node3D, pts: PackedVector3Array) -> void:
	var a := Area3D.new()
	a.name = "Sweep"
	a.collision_layer = 0
	a.collision_mask = 7
	var cs := CollisionShape3D.new()
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	cs.shape = sh
	m.add_child(a, true)
	a.owner = Kit.OWN
	a.add_child(cs, true)
	cs.owner = Kit.OWN


static func _sup(id: String, pos: Vector3, tol := 0.03, solid := true) -> void:
	SUPPORT.append({"id": id, "pos": pos, "tol": tol, "solid": solid})


## permukaan lantai (kisi/karet) dengan kolisi sendiri dan ID material pijakan
static func _surf(room: String, key: String, x0: float, z0: float, x1: float, z1: float, sid: String) -> void:
	var R: Dictionary = Rm.ROOMS[room]
	var n: Node3D = R.node
	Rm.floor_patch(room, x0, z0, x1, z1, key, 0.016)
	var body := Kit.begin_body(n, "Pijak_" + sid)
	body.set_meta("permukaan", {"grate": "kisi", "rubber": "karet"}.get(key, "pelat"))   # nv2_: kosakata threat.md §4 (karet|kisi|pelat)
	Kit.add_box_shape(n, V((x0 + x1) / 2.0, float(R.y) + 0.016 - 0.05, (z0 + z1) / 2.0), V(x1 - x0, 0.1, z1 - z0))
	Kit.end_body()


static func _hang_sign(n: Node3D, room: String, text: String, pos: Vector3, yaw: float, w: float, col: Color) -> void:
	var R: Dictionary = Rm.ROOMS[room]
	var top: float = float(R.y) + float(R.h)
	Kit.sign_plate(n, text, pos, yaw, w, 0.3, col, "black", 0.0035)
	var dx := Vector3(cos(deg_to_rad(yaw)), 0, -sin(deg_to_rad(yaw)))
	for s in [-1, 1]:
		var p: Vector3 = pos + dx * (w * 0.4) * s
		Kit.cyl(n, "Gantung", V(p.x, (pos.y + 0.15 + top) / 2.0, p.z), 0.012, top - pos.y - 0.15, Kit.mat("metal"), false, Vector3.ZERO, 6)


# ---------------------------------------------------------------- helper penanda
static func _I(nm: String, room: String, pos: Vector3, stand: Vector3, look: Vector3, radius := 1.6) -> void:
	Rm.nv2_marker(nm, pos, {"stand": stand, "look": look, "room": room, "radius": radius})
	TITIK[nm] = {"pos": pos, "stand": stand, "look": look, "room": room, "radius": radius}


static func _CP(nm: String, room: String, pos: Vector3, yaw: float) -> void:
	Rm.nv2_marker(nm, pos, {"room": room, "yaw": yaw})
	var f := V(-sin(deg_to_rad(yaw)), 0, -cos(deg_to_rad(yaw)))
	TITIK[nm] = {"pos": pos, "stand": pos, "look": pos + f * 3.0 + V(0, 1.5, 0), "room": room, "yaw": yaw}


static func _ST(nm: String, room: String, pos: Vector3, extra := {}) -> void:
	var meta: Dictionary = {"room": room}
	for k in extra:
		meta[k] = extra[k]
	Rm.nv2_marker(nm, pos, meta)
	var t: Dictionary = {"pos": pos, "stand": meta.get("stand", pos), "look": meta.get("look", pos), "room": room}
	TITIK[nm] = t


static func _SP(id: String, room: String, pos: Vector3, patrol: Array, esc: Vector3, ket: String) -> void:
	var pp: Array = []
	for p in patrol:
		pp.append(p)
	Rm.nv2_marker("SP_" + id, pos, {"room": room, "patrol": pp, "escape": esc, "ket": ket})
	TITIK["SP_" + id] = {"pos": pos, "stand": pos, "look": pos, "room": room, "patrol": pp, "escape": esc}


# ---------------------------------------------------------------- barang misi / dudukan
static func _power_module(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var g := Kit.node3d(parent, "ModulDaya", pos, Vector3(0, yaw, 0))
	Kit.box(g, "Corpo", V(0, 0.18, 0), V(0.5, 0.36, 0.7), Kit.mat("yellow"), true)
	Kit.box(g, "Alca", V(0, 0.38, 0), V(0.3, 0.05, 0.05), Kit.mat("black"))
	Kit.box(g, "Muka", V(0, 0.18, 0.36), V(0.4, 0.26, 0.02), Kit.mat("black"))
	Kit.box(g, "LED", V(0.12, 0.26, 0.375), V(0.05, 0.05, 0.01), Kit.mat("led_g"))
	Kit.box(g, "LED2", V(-0.12, 0.26, 0.375), V(0.05, 0.05, 0.01), Kit.mat("led_a"))
	Kit.box(g, "Soket", V(0, 0.1, 0.375), V(0.16, 0.08, 0.01), Kit.mat("metal"))
	Kit.box(g, "Etiket", V(0, 0.3, 0.37), V(0.18, 0.05, 0.006), Kit.mat("paper"))


## dudukan tetap (alas padat + tampo + papan), muka menghadap +Z lokal
static func _stand_base(parent: Node3D, pos: Vector3, yaw: float, label: String) -> Node3D:
	var g := Kit.node3d(parent, "Dudukan_" + label.substr(0, 6).replace(" ", "_"), pos, Vector3(0, yaw, 0))
	Kit.begin_body(g, "Col")
	Kit.box(g, "Dudukan", V(0, 0.45, 0), V(0.9, 0.9, 0.7), Kit.mat("metal_dark"), true)
	Kit.end_body()
	Kit.box(g, "Tampo", V(0, 0.92, 0), V(1.0, 0.06, 0.8), Kit.mat("yellow"))
	Kit.box(g, "FaixaHazard", V(0, 0.3, 0.355), V(0.9, 0.3, 0.012), Kit.mat("hazard"))
	Kit.cyl(g, "TiangPapan", V(0, 1.2, -0.3), 0.02, 0.5, Kit.mat("metal"), false, Vector3.ZERO, 8)
	Kit.sign_plate(g, label, V(0, 1.5, -0.3), 0, 1.1, 0.3, Color(1.0, 0.8, 0.3), "black", 0.0028)
	_sup("dudukan_" + label.substr(0, 6), pos)
	return g


## rahang kosong: dua rahang kuning dan pegas yang akan turun
static func _rahang_kosong(s: Node3D, wide: float) -> void:
	for sx in [-1, 1]:
		Kit.box(s, "Rahang", V(sx * wide, 1.03, 0), V(0.1, 0.16, 0.5), Kit.mat("yellow"))
	Kit.cyl(s, "PegasInti", V(0, 1.0, 0), 0.05, 0.1, Kit.mat("metal"), false, Vector3.ZERO, 8)
	for i in 3:
		Kit.torus(s, "Pegas", V(0, 0.97 + i * 0.035, 0), 0.07, 0.01, Kit.mat("metal_light"))


# ---------------------------------------------------------------- B01 bengkel
static func _motor(n: Node3D) -> void:
	var cx := 16.0
	var cz := 14.0
	var by := Y + 1.9
	Kit.box(n, "DudukanMesin", V(cx, Y + 0.5, cz), V(2.4, 1.0, 1.8), Kit.mat("metal_dark"), true)
	Kit.box(n, "DudukanFlens", V(cx, Y + 0.03, cz), V(2.6, 0.06, 2.0), Kit.mat("yellow"))
	Kit.cyl(n, "MotorCorpo", V(cx, by, cz), 0.9, 2.4, Kit.mat("wall_c"), true, V(0, 0, 90), 28)
	for i in 8:
		Kit.cyl(n, "MotorSirip", V(cx - 1.0 + i * 0.285, by, cz), 0.95, 0.05, Kit.mat("metal_dark"), false, V(0, 0, 90), 28)
	Kit.cyl(n, "MotorTutupA", V(cx - 1.3, by, cz), 0.72, 0.2, Kit.mat("metal_dark"), false, V(0, 0, 90), 24)
	Kit.cyl(n, "MotorTutupB", V(cx + 1.3, by, cz), 0.72, 0.2, Kit.mat("metal_dark"), false, V(0, 0, 90), 24)
	Kit.cyl(n, "MotorPoros", V(cx + 1.65, by, cz), 0.14, 0.5, Kit.mat("metal"), false, V(0, 0, 90), 12)
	Kit.cyl(n, "MotorKopling", V(cx + 1.95, by, cz), 0.3, 0.1, Kit.mat("yellow"), false, V(0, 0, 90), 16)
	Kit.box(n, "MotorKotak", V(cx - 0.4, by + 0.75, cz + 0.6), V(0.7, 0.4, 0.5), Kit.mat("black"))
	Kit.box(n, "MotorEtiket", V(cx, by, cz + 0.93), V(0.4, 0.2, 0.01), Kit.mat("yellow"))
	# rel plafon (menempel plafon) + dua braket utama yang bertemu badan motor
	Kit.box(n, "RelPlafon", V(cx, Y + 4.29, cz), V(7.0, 0.22, 0.22), Kit.mat("metal"))
	Kit.box(n, "RelTroli", V(cx, Y + 4.1, cz), V(0.6, 0.12, 0.5), Kit.mat("yellow"))
	for sx in [-1.0, 1.0]:
		Kit.box(n, "BrakUtama", V(cx + sx * 1.0, Y + 3.49, cz), V(0.16, 1.38, 0.3), Kit.mat("yellow"))
		Kit.box(n, "BrakAtas", V(cx + sx * 1.0, Y + 4.17, cz), V(0.4, 0.04, 0.4), Kit.mat("metal_dark"))
		Kit.box(n, "BrakBawah", V(cx + sx * 1.0, Y + 2.8, cz), V(0.43, 0.04, 0.43), Kit.mat("metal_dark"))
	# dua kaki pengaman di luar lintasan (diagonal), turun ke lantai
	var legs := [V(cx - 1.0, 0, cz - 1.35), V(cx + 1.0, 0, cz + 1.35)]
	for lp in legs:
		var lq: Vector3 = lp
		var sz := signf(lq.z - cz)
		Kit.box(n, "KakiLengan", V(lq.x, Y + 1.7, cz + sz * 0.7), V(0.1, 0.08, 1.4), Kit.mat("metal_dark"))
		Kit.box(n, "KakiPengaman", V(lq.x, Y + 0.85, lq.z), V(0.12, 1.7, 0.12), Kit.mat("yellow"), true)
		Kit.box(n, "KakiTapak", V(lq.x, Y + 0.02, lq.z), V(0.3, 0.04, 0.3), Kit.mat("metal_dark"))
		_sup("motor_kaki", V(lq.x, Y, lq.z))
	_sup("motor_dudukan", V(cx, Y, cz))


static func _rak_b01(n: Node3D) -> void:
	# rak selatan: tepi muka Z 18.5, belakang <= 19.6; dua dudukan menghadap utara
	var m := Kit.mat("metal_dark")
	for ux in [17.5, 19.45, 21.4]:
		Kit.box(n, "RakTiangDepan", V(ux, Y + 1.25, 18.55), V(0.08, 2.5, 0.08), m, true)
		Kit.box(n, "RakTiangBelakang", V(ux, Y + 1.25, 19.55), V(0.08, 2.5, 0.08), m)
		Kit.box(n, "RakTapak", V(ux, Y + 0.02, 19.05), V(0.14, 0.04, 1.2), Kit.mat("metal"))
	Kit.box(n, "RakPapanBelakang", V(19.45, Y + 1.25, 19.6), V(4.5, 2.5, 0.05), Kit.mat("metal_light"), true)
	Kit.box(n, "RakBalokDepan", V(19.45, Y + 2.46, 18.55), V(4.0, 0.08, 0.08), m)
	Kit.box(n, "RakBalokSamping", V(17.5, Y + 2.46, 19.05), V(0.08, 0.08, 1.0), m)
	Kit.box(n, "RakBalokSamping", V(19.45, Y + 2.46, 19.05), V(0.08, 0.08, 1.0), m)
	Kit.box(n, "RakBalokSamping", V(21.4, Y + 2.46, 19.05), V(0.08, 0.08, 1.0), m)
	Kit.box(n, "RakRak", V(19.45, Y + 2.0, 19.3), V(4.4, 0.04, 0.6), Kit.mat("metal_light"))
	Kit.box(n, "RakKotak", V(18.2, Y + 2.2, 19.3), V(0.6, 0.35, 0.4), Kit.mat("rust"))
	Kit.box(n, "RakKotak", V(20.9, Y + 2.2, 19.3), V(0.5, 0.35, 0.4), Kit.mat("yellow"))
	# papan label J05 di antara dudukan, menghadap utara
	Kit.sign_plate(n, "J05  LABEL RAK\n▣ MODUL → B02     ◯ RODA → C01", V(19.45, Y + 1.5, 18.47), 0, 0.9, 0.5, Color(1.0, 0.85, 0.4), "black", 0.003)
	# lembar P02 pada sisi rak, dapat diputar dari depan (engsel pada tiang timur)
	var hg := Kit.node3d(n, "LembarP02", V(21.4, Y + 1.4, 18.5), V(0, 25, 0))
	Kit.box(hg, "Lembar", V(0.22, 0, -0.01), V(0.4, 0.55, 0.012), Kit.mat("paper"))
	Kit.cyl(hg, "Engsel", V(0, 0, 0), 0.012, 0.6, Kit.mat("metal"), false, Vector3.ZERO, 6)


static func _k2(n: Node3D) -> void:
	# sakelar J04 (22.3, 9.6) pada panel menghadap selatan; dipakai dari (22.3, 10.9) menghadap utara
	Kit.box(n, "SakelarPedestal", V(22.3, Y + 0.6, 9.5), V(0.55, 1.2, 0.3), Kit.mat("wall_dark"), true)
	Kit.box(n, "SakelarPanel", V(22.3, Y + 1.25, 9.67), V(0.5, 0.45, 0.04), Kit.mat("black"))
	Kit.sign_plate(n, "UJI K-2\n• DINDING BARAT ◂", V(22.3, Y + 1.7, 9.67), 0, 0.62, 0.3, Color(1.0, 0.8, 0.4), "black", 0.0028)
	_sup("sakelar_k2", V(22.3, Y, 9.5))
	var sw := _mech("B01", "SAKELAR_K2", "sakelar", ["mati", "hidup"], "mati", V(22.3, Y + 1.25, 9.7), 0.0, "Sakelar J04 uji K-2; hidup = dua denyut lampu dan kabel putih berdaya")
	var s1 := _state(sw, "mati", false)
	Kit.box(s1, "Tuas", V(0, -0.06, 0.05), V(0.04, 0.12, 0.04), Kit.mat("metal"), false, V(25, 0, 0))
	Kit.box(s1, "LED", V(-0.15, 0.1, 0.0), V(0.05, 0.05, 0.015), Kit.mat("black"))
	Kit.box(s1, "LED", V(0.15, 0.1, 0.0), V(0.05, 0.05, 0.015), Kit.mat("black"))
	_akhir(s1, false)
	var s2 := _state(sw, "hidup", false)
	Kit.box(s2, "Tuas", V(0, 0.06, 0.05), V(0.04, 0.12, 0.04), Kit.mat("metal"), false, V(-25, 0, 0))
	Kit.box(s2, "LED", V(-0.15, 0.1, 0.0), V(0.05, 0.05, 0.015), Kit.mat("led_a"))
	Kit.box(s2, "LED", V(0.15, 0.1, 0.0), V(0.05, 0.05, 0.015), Kit.mat("led_a"))
	_akhir(s2, false)
	# kabel putih: sakelar -> rel utara -> pelat pemukul barat
	var wm := Kit.mat("paper")
	Kit.pipe(n, "KabelPutih", V(22.3, Y + 1.45, 9.5), V(22.3, Y + 3.3, 9.5), 0.02, wm)
	Kit.pipe(n, "KabelPutih", V(22.3, Y + 3.3, 9.5), V(10.2, Y + 3.3, 9.5), 0.02, wm)
	Kit.pipe(n, "KabelPutih", V(10.2, Y + 3.3, 9.5), V(10.2, Y + 2.15, 9.8), 0.02, wm)
	for kx in [20.0, 17.0, 14.0, 11.5]:
		Kit.box(n, "KabelPengikat", V(kx, Y + 3.34, 9.5), V(0.06, 0.1, 0.06), Kit.mat("metal_dark"))
	# pelat barat + braket + lengan pemukul (9.6, 10)
	Kit.box(n, "PelatK2", V(9.5, Y + 1.5, 10.0), V(0.1, 1.2, 1.6), Kit.mat("metal_light"), true)
	for bz in [9.4, 10.6]:
		Kit.box(n, "PelatBraket", V(9.5, Y + 0.85, bz), V(0.1, 0.1, 0.16), Kit.mat("yellow"))
		Kit.box(n, "PelatBraketB", V(9.5, Y + 2.15, bz), V(0.1, 0.1, 0.16), Kit.mat("yellow"))
	Kit.box(n, "PemukulDudukan", V(10.35, Y + 1.5, 10.0), V(0.12, 0.3, 0.3), Kit.mat("yellow"), true)
	Kit.box(n, "PemukulBraket", V(10.35, Y + 1.5, 10.0), V(0.08, 1.3, 0.1), Kit.mat("metal_dark"))
	Kit.box(n, "PemukulBraketAtas", V(10.35, Y + 2.1, 10.0), V(1.0, 0.08, 0.1), Kit.mat("metal_dark"))
	Kit.box(n, "PelatBibir", V(9.62, Y + 2.2, 10.0), V(0.16, 0.05, 1.2), Kit.mat("metal_dark"))
	Kit.cyl(n, "Mur", V(9.68, Y + 2.25, 10.2), 0.03, 0.03, Kit.mat("metal"), false, Vector3.ZERO, 6)
	var pm := _mech("B01", "PEMUKUL_K2_B01", "pemukul", ["diam", "ketuk"], "diam", V(10.35, Y + 1.5, 10.0), 0.0, "Pemukul K-2 dinding barat B01; kepala menyentuh pelat pada keadaan ketuk")
	var a1 := _state(pm, "diam", false)
	Kit.box(a1, "Lengan", V(-0.22, 0, 0), V(0.5, 0.08, 0.08), Kit.mat("metal"))
	Kit.box(a1, "Kepala", V(-0.5, 0, 0), V(0.16, 0.24, 0.24), Kit.mat("yellow"))
	_akhir(a1, false)
	var a2 := _state(pm, "ketuk", false)
	Kit.box(a2, "Lengan", V(-0.37, 0, 0), V(0.62, 0.08, 0.08), Kit.mat("metal"))
	Kit.box(a2, "Kepala", V(-0.72, 0, 0), V(0.16, 0.24, 0.24), Kit.mat("yellow"))
	Kit.box(a2, "Denyut", V(-0.2, 0.14, 0), V(0.05, 0.05, 0.05), Kit.mat("led_a"))
	_akhir(a2, false)
	Kit.sign_plate(n, "K-2 ▸ BARAT", V(9.57, Y + 3.0, 10.0), 90, 1.2, 0.26, Color(1.0, 0.8, 0.4), "black", 0.003)


static func _b01() -> void:
	var n := Rm.enter("B01")
	Rm.put("B01", "workbench", V(14.0, Y, 8.42), 0)
	Rm.put("B01", "workbench", V(20.8, Y, 8.42), 0)
	_motor(n)
	# dua permukaan di sekitar satu motor: kisi (jalur langsung) dan karet B01s
	_surf("B01", "grate", 12.0, 10.3, 25.4, 12.0, "B01_KISI_A")
	_surf("B01", "grate", 9.4, 11.3, 12.0, 13.3, "B01_KISI_B")
	_surf("B01", "rubber", 11.0, 16.4, 21.6, 18.2, "B01_KARET_A")
	_surf("B01", "rubber", 9.4, 14.7, 11.0, 16.7, "B01_KARET_B")
	Rm.floor_patch("B01", 13.4, 12.0, 18.6, 16.0, "hazard", 0.014)
	# rak selatan: dudukan modul (20.5) dan roda (18.4), pintu timur sama-sama terlihat
	_rak_b01(n)
	var gm := _stand_base(n, V(20.5, Y, 18.85), 180, "▣ MODUL DAYA")
	var mm := _mech("B01", "DUDUKAN_MODUL", "dudukan", ["terisi", "kosong"], "terisi", V(20.5, Y, 18.85), 180, "Dudukan modul daya (T05); kosong menampakkan rahang dan pegas", n)
	var s := _state(mm, "terisi")
	_power_module(s, V(0, 0.95, 0), 0)
	_akhir(s)
	s = _state(mm, "kosong")
	_rahang_kosong(s, 0.3)
	_akhir(s)
	var gr := _stand_base(n, V(18.4, Y, 18.85), 180, "◯ RODA KATUP")
	var mr := _mech("B01", "DUDUKAN_RODA", "dudukan", ["terisi", "kosong"], "terisi", V(18.4, Y, 18.85), 180, "Dudukan roda katup P-03 (T06)", n)
	s = _state(mr, "terisi")
	Kit.inst(s, Props.path("valve_wheel"), V(0, 1.25, 0), Vector3.ZERO)
	for sx in [-1, 1]:
		Kit.box(s, "Pelana", V(sx * 0.22, 1.0, 0), V(0.1, 0.1, 0.12), Kit.mat("metal_dark"))
	Kit.add_box_shape(s, V(0, 1.25, 0), V(0.62, 0.62, 0.3))
	_akhir(s)
	s = _state(mr, "kosong")
	_rahang_kosong(s, 0.25)
	_akhir(s)
	gm.set_meta("dudukan", "modul")
	gr.set_meta("dudukan", "roda")
	# lain-lain
	Rm.put("B01", "shelf_unit", V(12.2, Y, 19.68), 180)
	Rm.put("B01", "shelf_unit", V(15.4, Y, 19.68), 180)
	Rm.put("B01", "crate_m", V(24.4, Y, 19.0), 100)
	Rm.put("B01", "crate_s", V(24.7, Y, 17.4), 80)
	Rm.put("B01", "barrel", V(10.1, Y, 19.4))
	Rm.put("B01", "barrel", V(10.1, Y, 18.7))
	Rm.put("B01", "cabinet_power", V(25.12, Y, 9.2), -90)
	Rm.put("B01", "fire_ext", V(25.3, Y + 0.7, 14.8), -90)
	Rm.put("B01", "chair", V(14.2, Y, 9.5), 190)
	_k2(n)
	# lampu: kuning natrium; kerja di bangku
	for x in [12.4, 17.4, 22.4]:
		Rm.lamp("B01", x, 10.8, 0, "warm")
		Rm.lamp("B01", x, 17.8, 0, "warm")
	Rm.cage("B01", V(14.0, Y + 2.6, 8.05), 0)
	Rm.cage("B01", V(20.8, Y + 2.6, 8.05), 0)
	Rm.duct(n, V(9.6, Y + 4.0, 9.0), V(25.2, Y + 4.0, 9.0), 0.7, 0.5)
	Dress.pipes_ceiling(n, "B01", true)
	for i in 4:
		Kit.decal(n, V(13.5 + i * 2.7, Y, 13.0 + i * 0.5), Vector3.UP, Vector2(1.6, 1.2), "stain", 20.0 * i, Color(0.04, 0.04, 0.04, 0.9))
	Dress.puddle(n, V(21.0, Y, 14.0), 1.6)
	Kit.sign_plate(n, "B01  BENGKEL", V(17.4, Y + 3.5, 8.04), 0, 2.2, 0.4, Color(1.0, 0.8, 0.4), "black", 0.005)
	Kit.sign_plate(n, "PANEL DAYA  ◂", V(9.46, Y + 3.0, 14.0), 90, 1.6, 0.3, Color(1.0, 0.8, 0.4), "black", 0.0035)
	Kit.sign_plate(n, "TANGGA AB  ▸  A", V(25.34, Y + 3.0, 14.0), -90, 1.8, 0.3, Color(0.7, 0.9, 1.0), "black", 0.0035)
	Kit.sign_plate(n, "JALUR KISI  ◂  B02", V(25.34, Y + 2.9, 10.0), -90, 1.4, 0.26, Color(1.0, 0.8, 0.4), "black", 0.003)
	Kit.sign_plate(n, "JALUR KARET  ◂  B01s", V(24.9, Y + 2.2, 19.94), 180, 1.7, 0.26, Color(1.0, 0.8, 0.4), "black", 0.003)
	Rm.mark("Marker_ModulDaya", V(20.5, Y + 0.98, 18.85), 180)
	Rm.mark("Marker_RodaKatup", V(18.4, Y + 1.25, 18.85), 180)
	Rm.mark("Marker_Monster_Pendengar", V(12.4, Y, 14.0), -90)


# ---------------------------------------------------------------- B02 distribusi daya
static func _b02() -> void:
	var n := Rm.enter("B02")
	_surf("B02", "grate", 3.6, 11.55, 8.8, 13.3, "B02_KISI")
	_surf("B02", "rubber", 3.6, 14.7, 8.8, 16.7, "B02_KARET")
	# rak pemisah X 3.6..7.7, Z 13.5..14.5, celah pandang 0.9 m di tengah (tidak dapat diraih)
	Rm.put("B02", "rack_equip", V(4.0, Y, 14.0), 0)
	Rm.put("B02", "rack_equip", V(7.3, Y, 14.0), 0)
	Kit.box(n, "PemisahBawah", V(5.65, Y + 0.475, 14.0), V(2.6, 0.95, 0.8), Kit.mat("metal_dark"), true)
	Kit.box(n, "PemisahAtas", V(5.65, Y + 2.375, 14.0), V(2.6, 1.05, 0.8), Kit.mat("metal_dark"), true)
	var cel := Kit.begin_body(n, "ColCelah")
	cel.set_meta("tembus_pandang", true)
	Kit.add_box_shape(n, V(5.65, Y + 1.4, 14.0), V(2.6, 0.9, 0.12))
	Kit.end_body()
	for i in 12:
		Kit.cyl(n, "PemisahJeruji", V(4.48 + i * 0.22, Y + 1.4, 14.0), 0.014, 0.9, Kit.mat("metal"), false, Vector3.ZERO, 6)
	Kit.box(n, "PemisahRelA", V(5.65, Y + 0.95, 14.0), V(2.6, 0.04, 0.12), Kit.mat("metal"))
	Kit.box(n, "PemisahRelB", V(5.65, Y + 1.85, 14.0), V(2.6, 0.04, 0.12), Kit.mat("metal"))
	_sup("pemisah_b02", V(5.65, Y, 14.0))
	# kabinet daya + soket modul (2.2, 11.2)
	Rm.put("B02", "cabinet_power", V(2.2, Y, 11.28), 0)
	Rm.put("B02", "cabinet_power", V(3.3, Y, 11.28), 0)
	Kit.box(n, "SoketPlat", V(2.2, Y + 1.15, 11.58), V(0.56, 0.46, 0.04), Kit.mat("black"))
	Kit.box(n, "SoketRumah", V(2.2, Y + 1.15, 11.6), V(0.42, 0.32, 0.03), Kit.mat("metal"))
	var so := _mech("B02", "SOKET_B02", "soket", ["kosong", "terpasang"], "kosong", V(2.2, Y + 1.15, 11.62), 0.0, "Soket modul daya (T07)")
	var s := _state(so, "kosong")
	for sx in [-1, 0, 1]:
		Kit.cyl(s, "Pin", V(sx * 0.1, 0, 0.03), 0.014, 0.06, Kit.mat("metal"), false, V(90, 0, 0), 6)
	Kit.box(s, "SoketTanda", V(0, 0.2, 0.02), V(0.3, 0.05, 0.01), Kit.mat("yellow"))
	Kit.add_box_shape(s, V(0, 0, 0.04), V(0.5, 0.4, 0.08))
	_akhir(s)
	s = _state(so, "terpasang")
	Kit.box(s, "ModulBadan", V(0, 0, 0.1), V(0.46, 0.32, 0.16), Kit.mat("yellow"), true)
	Kit.box(s, "ModulMuka", V(0, 0, 0.185), V(0.38, 0.24, 0.01), Kit.mat("black"))
	Kit.box(s, "ModulLED", V(0.1, 0.05, 0.195), V(0.05, 0.05, 0.01), Kit.mat("led_g"))
	Kit.box(s, "ModulLED", V(-0.1, 0.05, 0.195), V(0.05, 0.05, 0.01), Kit.mat("led_a"))
	Kit.box(s, "ModulAlca", V(0, 0.18, 0.12), V(0.26, 0.03, 0.04), Kit.mat("black"))
	_akhir(s)
	# panel beban di atas soket: tiga petak
	Kit.box(n, "PanelBebanRangka", V(2.2, Y + 2.45, 11.03), V(1.0, 0.62, 0.06), Kit.mat("metal_dark"))
	var pb := _mech("B02", "PANEL_B02", "panel", ["padam", "siap", "teralir"], "padam", V(2.2, Y + 2.45, 11.07), 0.0, "Papan beban tiga petak (T08); teralir menyalakan garis ke LAB")
	var pk := {"padam": "black", "siap": "screen_a", "teralir": "led_g"}
	for kk in ["padam", "siap", "teralir"]:
		s = _state(pb, kk, false)
		for i in 3:
			Kit.box(s, "Petak", V(-0.3 + i * 0.3, 0.02, 0.012), V(0.24, 0.3, 0.012), Kit.mat(pk[kk]))
		if kk == "teralir":
			Kit.box(s, "GarisLab", V(-0.75, -0.2, 0.0), V(0.9, 0.025, 0.012), Kit.mat("lamp_cyan"))
			Kit.box(s, "GarisLab", V(-1.2, -0.1, 0.1), V(0.03, 1.4, 0.012), Kit.mat("lamp_cyan"))
		_akhir(s, false)
	Kit.sign_plate(n, "PANEL BEBAN  •  PINTU LAB 2  K-2 1  LAMPU 1", V(2.2, Y + 2.95, 11.03), 0, 1.3, 0.22, Color(1.0, 0.8, 0.4), "black", 0.0028)
	# kabel daya: kabinet -> pintu lab; cabang ke hanggar
	var cy := Y + 2.95
	for i in 3:
		var o := i * 0.08
		Kit.pipe(n, "KabelDaya", V(3.3, Y + 2.0, 11.5 + o), V(3.3, cy + o, 11.5 + o), 0.035, Kit.mat("black"))
		Kit.pipe(n, "KabelDaya", V(3.3, cy + o, 11.5 + o), V(0.95, cy + o, 11.5 + o), 0.035, Kit.mat("black"))
		Kit.pipe(n, "KabelDaya", V(0.95, cy + o, 11.5 + o), V(0.95, cy + o, 14.0 - 0.1 + o), 0.035, Kit.mat("black"))
	Kit.pipe(n, "KabelCabang", V(3.3, cy + 0.3, 11.35), V(8.4, cy + 0.3, 11.35), 0.04, Kit.mat("black"))
	Kit.pipe(n, "KabelCabang", V(8.4, cy + 0.3, 11.35), V(8.4, Y + 0.2, 11.35), 0.04, Kit.mat("black"))
	Kit.sign_plate(n, "HANGGAR  C", V(5.8, cy + 0.55, 11.04), 0, 1.0, 0.22, Color(0.6, 1.0, 0.9), "black", 0.003)
	Rm.lamp("B02", 2.4, 12.4, 0, "warm")
	Rm.lamp("B02", 6.4, 12.4, 0, "warm")
	Rm.lamp("B02", 4.4, 15.9, 0, "warm")
	Rm.lamp("B02", 1.0, 14.0, 90, "red")
	Dress.pipes_ceiling(n, "B02", true)
	Kit.sign_plate(n, "JALUR LANGSUNG\nLANTAI KISI", V(8.55, Y + 2.2, 11.04), 0, 1.4, 0.4, Color(1.0, 0.8, 0.4), "black", 0.003)
	Kit.sign_plate(n, "JALUR KARET\nTERISOLASI", V(8.55, Y + 2.2, 16.96), 180, 1.4, 0.4, Color(1.0, 0.8, 0.4), "black", 0.003)
	Kit.sign_plate(n, "LAB  ◂", V(0.86, Y + 3.0, 12.4), 90, 0.9, 0.26, Color(0.6, 1.0, 0.9), "black", 0.003)
	Rm.mark("Marker_PanelDaya", V(2.2, Y, 12.5), 180)


# ---------------------------------------------------------------- B03 laboratorium
## tangki besar terlepas dari fondasi, bertumpu pada tepi lantai dan ganjal; badan miring ke arah galeri (timur)
static func _tank_broken(n: Node3D, pos: Vector3, rad: float) -> void:
	var g := Kit.node3d(n, "TangkiPecah", pos)
	Kit.begin_body(g, "Col")
	Kit.cyl(g, "Base", V(0, 0.15, 0), rad + 0.25, 0.3, Kit.mat("metal_dark"), true, Vector3.ZERO, 24)
	Kit.end_body()
	for i in 8:
		var a := i * TAU / 8.0
		var ang := V(sin(a * 3.0) * 20.0, 0, cos(a * 2.0) * 30.0)
		Kit.cyl(g, "ParafusoTarik", V(cos(a) * (rad + 0.14), 0.45, sin(a) * (rad + 0.14)), 0.04, 0.35, Kit.mat("metal"), false, ang, 6)
	var R := rad + 0.15
	var tilt := -17.0
	var offy := 0.292 * R + 0.02
	var offx := 2.15 - 0.956 * R
	var t := Kit.node3d(g, "Badan", V(offx, offy, 0.0), V(0, 0, tilt))
	Kit.begin_body(t, "Col")
	Kit.cyl(t, "Tampa", V(0, 3.45, 0), rad + 0.15, 0.2, Kit.mat("metal_dark"), true, Vector3.ZERO, 24)
	Kit.cyl(t, "Isi", V(0, 1.7, 0), rad * 0.55, 3.2, Kit.mat("metal_dark"), true, Vector3.ZERO, 16)
	Kit.end_body()
	Kit.cyl(t, "Dasar", V(0, 0.05, 0), rad + 0.15, 0.2, Kit.mat("metal_dark"), false, Vector3.ZERO, 24)
	var np := 20
	for i in np:
		var a2 := i * TAU / float(np)
		if i >= 5 and i <= 8:
			continue  # lubang pecahan menghadap galeri
		var hh := 3.1 if i % 4 != 0 else 1.6 + 0.3 * float(i % 5)
		Kit.box(t, "Panel", V(cos(a2) * rad, 0.15 + hh / 2.0, sin(a2) * rad), V(0.05, hh, rad * TAU / float(np) * 1.02), Kit.mat("glass_dirty"), false, V(0, -a2 * 180.0 / PI, 0))
	for t2 in 3:
		Kit.torus(t, "Aro", V(0, 0.6 + t2 * 1.3, 0), rad + 0.03, 0.03, Kit.mat("metal"))
	for i in 3:
		var a3 := i * TAU / 3.0 + 0.7
		Kit.pipe(t, "CanoRompido", V(cos(a3) * 0.9, 3.55, sin(a3) * 0.9), V(cos(a3) * 1.1 + 0.4, 4.4, sin(a3) * 1.1 - 0.2), 0.07, Kit.mat("metal_dark"))
	# ganjal di bawah sisi tinggi badan (menjelaskan kemiringan): dari tepi fondasi sampai dasar badan
	var gx := offx - 0.956 * R * 0.55
	var gy_top := offy + 0.292 * R * 0.55 - 0.0
	Kit.box(g, "Ganjal", V(gx, (0.3 + gy_top) / 2.0, 0), V(0.5, gy_top - 0.3, 0.6), Kit.mat("rust"))
	Kit.omni(g, V(0.5, 2.0, 0.3), Color(1.0, 0.1, 0.05), 1.4, 5.5)
	_sup("tangki_pecah_base", pos)
	_sup("tangki_pecah_tepi", V(pos.x + offx + 0.956 * R, pos.y, pos.z), 0.06, false)


static func _perekam_tangki(n: Node3D) -> void:
	# pelat tertekuk pada pangkal tangki besar (-11, 9.5), dibaut ke lantai dengan siku
	var pl := Kit.node3d(n, "PelatTangki", V(-11.0, Y + 0.547, 9.72), V(-10, 0, 0))
	Kit.box(pl, "Pelat", V(0, 0, 0), V(1.2, 1.1, 0.06), Kit.mat("metal_light"), true)
	Kit.box(pl, "PelatTekuk", V(0.45, 0.45, 0.04), V(0.35, 0.3, 0.05), Kit.mat("metal_light"), false, V(0, 0, 35))
	for sx in [-0.45, 0.45]:
		Kit.box(n, "PelatSiku", V(-11.0 + sx, Y + 0.05, 9.82), V(0.12, 0.1, 0.3), Kit.mat("yellow"))
	_sup("pelat_tangki", V(-11.0, Y, 9.80), 0.04)
	var pr := _mech("B03", "PEREKAM_TANGKI", "perekam", ["tertutup", "terbuka", "tersalin"], "tertutup", V(-11.0, Y + 0.75, 9.86), 0.0, "Perekam J07 pada pangkal tangki; penutup terbuka tetap terbuka (T11)")
	var s := _state(pr, "tertutup")
	Kit.box(s, "Kotak", V(0, 0, 0), V(0.5, 0.36, 0.2), Kit.mat("case"), true)
	Kit.box(s, "Penutup", V(0, 0.0, 0.11), V(0.46, 0.32, 0.03), Kit.mat("metal_dark"))
	Kit.box(s, "LED", V(0.18, 0.12, 0.13), V(0.04, 0.04, 0.01), Kit.mat("led_r"))
	_akhir(s)
	s = _state(pr, "terbuka")
	Kit.box(s, "Kotak", V(0, 0, 0), V(0.5, 0.36, 0.2), Kit.mat("case"), true)
	Kit.box(s, "Penutup", V(0.3, -0.2, 0.22), V(0.46, 0.32, 0.03), Kit.mat("metal_dark"), false, V(0, 70, 20))
	Kit.box(s, "Layar", V(0, 0, 0.11), V(0.38, 0.24, 0.01), Kit.mat("screen_a"))
	Kit.box(s, "LED", V(0.18, 0.12, 0.13), V(0.04, 0.04, 0.01), Kit.mat("led_a"))
	_akhir(s)
	s = _state(pr, "tersalin")
	Kit.box(s, "Kotak", V(0, 0, 0), V(0.5, 0.36, 0.2), Kit.mat("case"), true)
	Kit.box(s, "Penutup", V(0.3, -0.2, 0.22), V(0.46, 0.32, 0.03), Kit.mat("metal_dark"), false, V(0, 70, 20))
	Kit.box(s, "Layar", V(0, 0, 0.11), V(0.38, 0.24, 0.01), Kit.mat("screen_g"))
	Kit.box(s, "LED", V(0.18, 0.12, 0.13), V(0.04, 0.04, 0.01), Kit.mat("led_g"))
	Kit.sign_plate(s, "TERSALIN", V(0, 0.3, 0.1), 0, 0.5, 0.14, Color(0.5, 1.0, 0.6), "black", 0.002)
	_akhir(s)


static func _perekam_motor(n: Node3D) -> void:
	# terminal pita motor di galeri (-2.5, 10.5), menghadap selatan; klip kartu di dekat pembaca
	Rm.put("B03", "terminal_rec", V(-2.5, Y, 10.5), 0)
	var dk := _mech("B03", "DUDUKAN_KARTU", "dudukan", ["terisi", "kosong"], "terisi", V(-2.28, Y + 1.14, 10.72), 0.0, "Klip kartu Ratih pada pita motor (J06); kosong setelah disalin", null)
	var s := _state(dk, "terisi", false)
	Kit.box(s, "Klip", V(0, -0.01, 0), V(0.14, 0.02, 0.09), Kit.mat("metal_dark"))
	Kit.box(s, "Kartu", V(0, 0.012, 0), V(0.09, 0.006, 0.058), Kit.mat("yellow"))
	Kit.box(s, "Pita", V(0.0, 0.016, 0.0), V(0.09, 0.002, 0.012), Kit.mat("led_g"))
	Kit.box(s, "Foto", V(-0.026, 0.016, -0.008), V(0.022, 0.002, 0.026), Kit.mat("paper"))
	_akhir(s, false)
	s = _state(dk, "kosong", false)
	Kit.box(s, "Klip", V(0, -0.01, 0), V(0.14, 0.02, 0.09), Kit.mat("metal_dark"))
	Kit.box(s, "Stiker", V(-0.02, 0.003, 0.0), V(0.05, 0.002, 0.03), Kit.mat("led_a"))
	_akhir(s, false)
	var pm := _mech("B03", "PEREKAM_MOTOR", "perekam", ["belum", "tersalin"], "belum", V(-2.5, Y + 1.12, 10.76), 0.0, "Lampu status terminal pita motor (J06)")
	s = _state(pm, "belum", false)
	Kit.box(s, "LED", V(-0.1, 0, 0), V(0.04, 0.02, 0.01), Kit.mat("led_a"))
	_akhir(s, false)
	s = _state(pm, "tersalin", false)
	Kit.box(s, "LED", V(-0.1, 0, 0), V(0.04, 0.02, 0.01), Kit.mat("led_g"))
	_akhir(s, false)


static func _perekam_kaca(n: Node3D) -> void:
	# kotak J08 pada sisi pemain kaca barat; braket terhubung ke tiang bingkai (bukan melayang di kaca)
	Kit.cyl(n, "KotakKaki", V(-21.6, Y + 0.6, 18.0), 0.05, 1.2, Kit.mat("metal_dark"), true, Vector3.ZERO, 8)
	Kit.box(n, "KotakTapak", V(-21.6, Y + 0.02, 18.0), V(0.4, 0.04, 0.4), Kit.mat("metal_dark"))
	Kit.box(n, "KotakBraket", V(-21.72, Y + 1.15, 19.0), V(0.1, 0.06, 2.1), Kit.mat("metal_dark"))
	Kit.box(n, "KotakBraketTiang", V(-21.72, Y + 1.15, 20.12), V(0.12, 0.12, 0.1), Kit.mat("yellow"))
	_sup("kotak_kaca", V(-21.6, Y, 18.0), 0.05)
	var pk := _mech("B03", "PEREKAM_KACA", "perekam", ["belum", "tersalin"], "belum", V(-21.6, Y + 1.38, 18.0), 0.0, "Kotak hitam J08 menghadap kaca barat B06 (T12)")
	var s := _state(pk, "belum")
	Kit.box(s, "Kotak", V(0, 0, 0), V(0.34, 0.3, 0.46), Kit.mat("metal_dark"), true)
	Kit.box(s, "Muka", V(0.171, 0.0, 0.0), V(0.01, 0.2, 0.34), Kit.mat("black"))
	Kit.box(s, "Pita", V(0.0, 0.153, 0.0), V(0.35, 0.012, 0.47), Kit.mat("yellow"))
	Kit.box(s, "LED", V(0.18, 0.06, 0.12), V(0.01, 0.04, 0.04), Kit.mat("led_a"))
	Kit.box(s, "Etiket", V(0.18, -0.02, -0.08), V(0.01, 0.07, 0.16), Kit.mat("paper"))
	_akhir(s)
	s = _state(pk, "tersalin")
	Kit.box(s, "Kotak", V(0, 0, 0), V(0.34, 0.3, 0.46), Kit.mat("metal_dark"), true)
	Kit.box(s, "Muka", V(0.171, 0.0, 0.0), V(0.01, 0.2, 0.34), Kit.mat("black"))
	Kit.box(s, "Pita", V(0.0, 0.153, 0.0), V(0.35, 0.012, 0.47), Kit.mat("yellow"))
	Kit.box(s, "LED", V(0.18, 0.06, 0.12), V(0.01, 0.04, 0.04), Kit.mat("led_g"))
	Kit.box(s, "Etiket", V(0.18, -0.02, -0.08), V(0.01, 0.07, 0.16), Kit.mat("paper"))
	_akhir(s)


static func _sekat(n: Node3D) -> void:
	# pulau alat X -15.5..-13, Z 11.7..13.7; engsel di sudut tenggara (-13, 13.7); daun 2.6 m
	Kit.box(n, "PulauInti", V(-14.25, Y + 0.55, 12.7), V(2.5, 1.1, 2.0), Kit.mat("wall_dark"), true)
	Kit.box(n, "PulauTampo", V(-14.25, Y + 1.12, 12.7), V(2.6, 0.04, 2.1), Kit.mat("metal_light"))
	Kit.box(n, "PulauAlat", V(-14.7, Y + 1.4, 12.5), V(0.7, 0.5, 0.5), Kit.mat("metal_dark"))
	Kit.box(n, "PulauLayar", V(-14.7, Y + 1.5, 12.77), V(0.55, 0.3, 0.02), Kit.mat("screen_b"))
	Kit.box(n, "PulauAlat", V(-13.7, Y + 1.3, 13.0), V(0.4, 0.3, 0.4), Kit.mat("yellow"))
	Kit.box(n, "PulauCatok", V(-15.1, Y + 1.25, 13.2), V(0.18, 0.16, 0.14), Kit.mat("metal"))
	Kit.box(n, "PulauPelindungBarat", V(-15.56, Y + 1.7, 12.7), V(0.08, 1.2, 2.0), Kit.mat("metal_light"), true)
	Kit.box(n, "PulauPelindungBingkai", V(-15.56, Y + 2.32, 12.7), V(0.12, 0.06, 2.06), Kit.mat("yellow"))
	_sup("pulau_alat", V(-14.25, Y, 12.7))
	# tuas utara (-14.6, 11.6) dan selatan (-14.6, 13.8), di luar seperempat lingkaran putar
	Kit.box(n, "TuasUtaraRumah", V(-14.6, Y + 1.0, 11.62), V(0.34, 0.3, 0.1), Kit.mat("black"))
	Kit.box(n, "TuasUtaraTangkai", V(-14.6, Y + 1.12, 11.52), V(0.05, 0.3, 0.05), Kit.mat("metal"), false, V(-35, 0, 0))
	Kit.sph(n, "TuasUtaraKnop", V(-14.6, Y + 1.27, 11.43), 0.05, Kit.mat("led_r"))
	Kit.box(n, "TuasSelatanRumah", V(-14.6, Y + 1.0, 13.78), V(0.34, 0.3, 0.1), Kit.mat("black"))
	Kit.box(n, "TuasSelatanTangkai", V(-14.6, Y + 1.12, 13.88), V(0.05, 0.3, 0.05), Kit.mat("metal"), false, V(35, 0, 0))
	Kit.sph(n, "TuasSelatanKnop", V(-14.6, Y + 1.27, 13.97), 0.05, Kit.mat("led_r"))
	Kit.sign_plate(n, "SEKAT  ◂ TUAS ▸", V(-14.6, Y + 1.9, 11.58), 0, 0.9, 0.2, Color(1.0, 0.8, 0.4), "black", 0.0026)
	Kit.sign_plate(n, "SEKAT  ◂ TUAS ▸", V(-14.6, Y + 1.9, 13.82), 180, 0.9, 0.2, Color(1.0, 0.8, 0.4), "black", 0.0026)
	# engsel: tiang + bantalan
	Kit.cyl(n, "EngselTiang", V(-13.0, Y + 1.2, 13.7), 0.09, 2.4, Kit.mat("metal"), true, Vector3.ZERO, 12)
	Kit.cyl(n, "EngselAlas", V(-13.0, Y + 0.04, 13.7), 0.2, 0.08, Kit.mat("metal_dark"), false, Vector3.ZERO, 12)
	Kit.cyl(n, "EngselAtas", V(-13.0, Y + 2.4, 13.7), 0.14, 0.08, Kit.mat("metal_dark"), false, Vector3.ZERO, 12)
	# garis sapuan di lantai (busur seperempat lingkaran dari timur ke selatan)
	var prev := V(-13.0 + 2.6, Y, 13.7)
	for i in range(1, 9):
		var a := deg_to_rad(90.0 * i / 8.0)
		var p := V(-13.0 + 2.6 * cos(a), Y, 13.7 + 2.6 * sin(a))
		Rm.floor_strip(n, prev, p, 0.07, "yellow")
		prev = p
	var sk := _mech("B03", "SEKAT_LAB", "sekat", ["A", "B"], "A", V(-13.0, Y, 13.7), 0.0, "Sekat putar pulau alat; A = daun ke timur (Lindungi tangki), B = daun ke selatan (Lindungi kaca sel)")
	var s := _state(sk, "A")
	Kit.box(s, "Daun", V(1.3, 1.1, 0), V(2.6, 2.0, 0.16), Kit.mat("metal_light"), true)
	Kit.box(s, "DaunBingkai", V(1.3, 0.12, 0), V(2.6, 0.06, 0.2), Kit.mat("yellow"))
	Kit.box(s, "DaunBingkai", V(1.3, 2.1, 0), V(2.6, 0.06, 0.2), Kit.mat("yellow"))
	Kit.box(s, "DaunUjung", V(2.58, 1.1, 0), V(0.06, 2.0, 0.2), Kit.mat("metal_dark"))
	Kit.box(s, "DaunHazard", V(1.3, 0.3, 0.085), V(2.5, 0.3, 0.012), Kit.mat("hazard"))
	Kit.box(s, "DaunHazard", V(1.3, 0.3, -0.085), V(2.5, 0.3, 0.012), Kit.mat("hazard"))
	Kit.sign_plate(s, "LINDUNGI TANGKI  ▸", V(1.3, 1.2, 0.1), 0, 1.5, 0.3, Color(0.6, 1.0, 0.9), "black", 0.0032)
	Kit.sign_plate(s, "LINDUNGI TANGKI  ▸", V(1.3, 1.2, -0.1), 180, 1.5, 0.3, Color(0.6, 1.0, 0.9), "black", 0.0032)
	_akhir(s)
	s = _state(sk, "B")
	Kit.box(s, "Daun", V(0, 1.1, 1.3), V(0.16, 2.0, 2.6), Kit.mat("metal_light"), true)
	Kit.box(s, "DaunBingkai", V(0, 0.12, 1.3), V(0.2, 0.06, 2.6), Kit.mat("yellow"))
	Kit.box(s, "DaunBingkai", V(0, 2.1, 1.3), V(0.2, 0.06, 2.6), Kit.mat("yellow"))
	Kit.box(s, "DaunUjung", V(0, 1.1, 2.58), V(0.2, 2.0, 0.06), Kit.mat("metal_dark"))
	Kit.box(s, "DaunHazard", V(0.085, 0.3, 1.3), V(0.012, 0.3, 2.5), Kit.mat("hazard"))
	Kit.box(s, "DaunHazard", V(-0.085, 0.3, 1.3), V(0.012, 0.3, 2.5), Kit.mat("hazard"))
	Kit.sign_plate(s, "LINDUNGI KACA SEL  ▾", V(0.1, 1.2, 1.3), 90, 1.5, 0.3, Color(0.6, 1.0, 0.9), "black", 0.0032)
	Kit.sign_plate(s, "LINDUNGI KACA SEL  ▾", V(-0.1, 1.2, 1.3), -90, 1.5, 0.3, Color(0.6, 1.0, 0.9), "black", 0.0032)
	_akhir(s)
	# volume sapuan: seperempat lingkaran r 2.7 (tebal ujung daun termasuk), tinggi 0..2.5
	var pts := PackedVector3Array()
	for h in [0.0, 2.5]:
		pts.append(V(0, h, 0))
		for i in 13:
			var a2 := deg_to_rad(90.0 * i / 12.0)
			pts.append(V(2.7 * cos(a2), h, 2.7 * sin(a2)))
	_sweep_poly(sk, pts)


static func _lampu_kerja(n: Node3D) -> void:
	var lk := _mech("B03", "LAMPU_KERJA_B03", "lampu", ["mati", "hidup"], "mati", V(0, 0, 0), 0.0, "Lampu kerja pilihan daya: menyorot kaca observasi, tangki pecah dan jalur tepi")
	var s := _state(lk, "mati", false)
	_akhir(s, false)
	s = _state(lk, "hidup", false)
	Kit.spot(s, V(-1.8, Y + 4.8, 8.0), V(-5.8, Y + 1.5, 12.0), Color(1.0, 0.95, 0.8), 2.0, 7.0, 34.0)
	Kit.spot(s, V(-9.0, Y + 4.8, 9.0), V(-11.0, Y + 1.0, 8.5), Color(1.0, 0.95, 0.8), 2.0, 7.0, 34.0)
	Kit.spot(s, V(-9.0, Y + 4.8, 16.5), V(-14.0, Y + 0.2, 17.0), Color(1.0, 0.95, 0.8), 2.0, 8.0, 36.0)
	_akhir(s, false)


static func _b03() -> void:
	var n := Rm.enter("B03")
	# partisi kaca galeri X -5.8, celah tetap Z 12..16
	var px := -5.8
	var segs := [[6.0, 12.0], [16.0, 22.0]]
	for sg in segs:
		var z0: float = sg[0]
		var z1: float = sg[1]
		Kit.box(n, "PartisiBawah", V(px, Y + 0.5, (z0 + z1) / 2.0), V(0.2, 1.0, z1 - z0), Kit.mat("wall_dark"), true)
		var z := z0
		while z < z1 - 0.01:
			var w := minf(2.0, z1 - z)
			var edge: bool = absf(z + w - 12.0) < 0.01 or absf(z - 16.0) < 0.01
			var gh := 1.4 if edge else 2.6
			Kit.box(n, "Kaca", V(px, Y + 1.0 + gh / 2.0, z + w / 2.0), V(0.06, gh, w - 0.06), Kit.mat("glass_dirty"), true)
			if edge:
				# sisa kaca bergerigi di tepi celah
				var dirz := -1.0 if absf(z + w - 12.0) < 0.01 else 1.0
				for k in 3:
					var zz := (z + w - 0.35 - k * 0.5) if dirz < 0 else (z + 0.35 + k * 0.5)
					Kit.box(n, "KacaGerigi", V(px, Y + 2.4 + 0.142, zz), V(0.05, 0.28, 0.12), Kit.mat("glass_dirty"), false, V(0, 0, 0))
			if z > z0 + 0.01:
				Kit.box(n, "Tiang", V(px, Y + 2.4, z), V(0.14, 4.8, 0.14), Kit.mat("metal_dark"))
			z += w
	Kit.box(n, "TiangUjungA", V(px, Y + 2.4, 12.0), V(0.14, 4.8, 0.14), Kit.mat("metal_dark"))
	Kit.box(n, "TiangUjungB", V(px, Y + 2.4, 16.0), V(0.14, 4.8, 0.14), Kit.mat("metal_dark"))
	Kit.box(n, "BalokAtas", V(px, Y + 3.8, 14.0), V(0.2, 0.2, 16.0), Kit.mat("metal_dark"))
	# deflektor kaca (CP3 terlindung): X -4.4, Z 13..15, bingkai baja dan dua strip buram
	Kit.box(n, "DeflektorKaca", V(-4.4, Y + 1.85, 14.0), V(0.06, 3.1, 1.84), Kit.mat("glass_dirty"), true)
	for dz in [13.0, 15.0]:
		Kit.box(n, "DeflektorTiang", V(-4.4, Y + 1.8, dz), V(0.1, 3.6, 0.08), Kit.mat("metal_dark"), true)
	Kit.box(n, "DeflektorAtas", V(-4.4, Y + 3.62, 14.0), V(0.1, 0.08, 2.0), Kit.mat("metal_dark"))
	Kit.box(n, "DeflektorBawah", V(-4.4, Y + 0.18, 14.0), V(0.12, 0.36, 2.0), Kit.mat("metal_dark"), true)
	for dz in [13.6, 14.4]:
		Kit.box(n, "DeflektorStrip", V(-4.4, Y + 1.85, dz), V(0.075, 2.9, 0.12), Kit.mat("hazard"))
	_sup("deflektor", V(-4.4, Y, 14.0), 0.05)
	# kaca berserakan ke sisi galeri (tanpa kolisi)
	Rm.put("B03", "nv2_shards", V(-3.6, Y, 13.4), 10)
	Rm.put("B03", "nv2_shards", V(-4.9, Y, 16.4), 70)
	Rm.put("B03", "nv2_shards", V(-2.2, Y, 11.6), 140)
	Rm.put("B03", "nv2_shards", V(-6.8, Y, 13.0), 30)
	Rm.put("B03", "nv2_shards", V(-7.8, Y, 16.8), 100)
	# galeri: terminal pita motor, konsol menghadap kaca
	_perekam_motor(n)
	Rm.put("B03", "console_seg", V(-2.6, Y, 8.0), -90)
	Rm.put("B03", "console_seg", V(-2.6, Y, 19.6), -90)
	Rm.put("B03", "chair", V(-1.55, Y, 8.0), -90)
	Rm.put("B03", "rack_equip", V(-4.4, Y, 20.8), 150)  # rak tergeser arus
	Rm.put("B03", "cabinet_power", V(-0.28, Y, 20.0), -90)
	# tangki: pecah (pusat perhatian), satu utuh (pembanding), dua kecil di tepi
	_tank_broken(n, V(-11.0, Y, 7.8), 1.5)
	_perekam_tangki(n)
	Rm.put("B03", "tank_m", V(-17.0, Y, 19.9), 0)
	Rm.put("B03", "tank_s", V(-20.7, Y, 11.0), 0)
	Rm.put("B03", "tank_s", V(-7.2, Y, 7.4), 0)
	# pulau alat + sekat
	_sekat(n)
	# rak sampel, kabinet luar, pipa pemutus pandangan
	Rm.put("B03", "rack_equip", V(-19.3, Y, 7.0), 0)
	Rm.put("B03", "cabinet_power", V(-10.0, Y, 21.45), 180)
	Kit.cyl(n, "PipaBesar", V(-9.0, Y + 2.5, 19.9), 0.5, 5.0, Kit.mat("wall_c"), true, Vector3.ZERO, 20)
	for y in [0.6, 2.4, 4.2]:
		Kit.cyl(n, "FlangePipa", V(-9.0, Y + y, 19.9), 0.62, 0.14, Kit.mat("metal_dark"), false, Vector3.ZERO, 20)
	Kit.box(n, "PanelPecah", V(-4.8, Y + 1.3, 6.35), V(1.8, 2.6, 0.12), Kit.mat("metal_light"), true, V(-8, 8, 0))
	Kit.box(n, "PanelPecahB", V(-6.2, Y + 0.07, 6.9), V(0.9, 0.04, 1.2), Kit.mat("metal_dark"), false, V(0, 20, 0))
	# penahan benturan Penyelam: pelat lengkung di ujung galeri (x ~ -7.3), sumbu lintasan Z 14.8
	var pm := Kit.mat("metal_dark")
	Kit.box(n, "PenahanTengah", V(-6.5, Y + 1.2, 14.8), V(0.3, 2.4, 0.7), pm, true)
	Kit.box(n, "PenahanSayapU", V(-6.7, Y + 1.2, 14.2), V(0.3, 2.4, 0.6), pm, true, V(0, -25, 0))
	Kit.box(n, "PenahanSayapS", V(-6.7, Y + 1.2, 15.4), V(0.3, 2.4, 0.6), pm, true, V(0, 25, 0))
	Kit.box(n, "PenahanFaixa", V(-6.67, Y + 0.3, 14.8), V(0.02, 0.3, 1.3), Kit.mat("hazard"))
	Kit.box(n, "PenahanAlas", V(-6.6, Y + 0.03, 14.8), V(0.8, 0.06, 1.8), Kit.mat("metal_dark"))
	_sup("penahan", V(-6.5, Y, 14.8), 0.05)
	Rm.floor_strip(n, V(-21.0, Y + 0.012, 14.8), V(-7.2, Y + 0.012, 14.8), 0.06, "yellow")
	# transduser pengalih K-2 di muka penahan sisi eksperimen (di luar ceruk aman)
	Kit.cyl(n, "TransduserTiang", V(-8.8, Y + 0.6, 16.4), 0.06, 1.2, Kit.mat("metal_dark"), true, Vector3.ZERO, 8)
	Kit.cyl(n, "TransduserKepala", V(-8.8, Y + 1.3, 16.4), 0.14, 0.2, Kit.mat("black"), false, Vector3.ZERO, 12)
	Kit.box(n, "TransduserAlas", V(-8.8, Y + 0.02, 16.4), V(0.4, 0.04, 0.4), Kit.mat("metal_dark"))
	_sup("transduser", V(-8.8, Y, 16.4), 0.05)
	_perekam_kaca(n)
	_lampu_kerja(n)
	# jejak benturan dan genangan
	for i in 7:
		var t := i / 6.0
		var p := V(lerpf(-11.0, -1.0, t), Y, lerpf(17.4, 16.2, t))
		Kit.decal(n, p, Vector3.UP, Vector2(2.4, 1.1), "stain", -14.0, Color(0.15, 0.55, 0.45, 0.85))
	Dress.puddle(n, V(-14.5, Y + 0.004, 18.4), 3.4)
	Dress.puddle(n, V(-9.5, Y + 0.004, 17.6), 2.2)
	Rm.floor_patch("B03", -16.0, 16.6, -9.6, 21.8, "floor_wet", 0.01)
	Rm.put("B03", "debris_pile", V(-12.0, Y, 21.0), 70)
	Rm.put("B03", "debris_pile", V(-3.0, Y, 7.2), 10)
	Rm.put("B03", "med_box", V(-0.3, Y + 1.5, 11.4), -90)
	# P-03: patah di sisi tangki besar, terputus
	var ym := Kit.mat("pipe_p03")
	Kit.pipe(n, "P03Patah", V(-7.2, Y + 4.1, 7.4), V(-7.2, Y + 4.8, 7.4), 0.12, ym)
	Kit.pipe(n, "P03Patah", V(-7.2, Y + 4.1, 7.4), V(-8.3, Y + 3.7, 7.0), 0.12, ym, false)
	Kit.decal(n, V(-7.2, Y + 4.0, 6.02), Vector3(0, 0, 1), Vector2(1.0, 2.4), "streak", 0.0, Color(0.15, 0.5, 0.4, 0.9))
	Rm.p03(n, [V(-12.6, Y + 3.0, 6.45), V(-15.5, Y + 3.0, 6.45), V(-15.5, Y + 3.0, 6.0)])
	Kit.torus(n, "P03Ujung", V(-12.6, Y + 3.0, 6.45), 0.14, 0.03, Kit.mat("metal_dark"), V(0, 0, 90))
	Kit.sph(n, "BocorP03", V(-12.65, Y + 2.7, 6.45), 0.12, Kit.mat("liquid"))
	Dress.sleeve(n, V(-15.5, Y + 3.0, 6.0), 0.12, true)
	# lampu: sian lab, merah darurat di titik jebol
	Rm.lamps_line("B03", Vector2(-18.0, 8.0), Vector2(-9.0, 8.0), 3, 0, "cyan")
	Rm.lamps_line("B03", Vector2(-18.0, 20.0), Vector2(-9.0, 20.0), 3, 0, "cyan")
	Rm.lamp("B03", -14.0, 14.0, 90, "cyan")
	Rm.lamp("B03", -2.5, 8.0, 0, "cyan")
	Rm.lamp("B03", -2.5, 20.0, 0, "cyan")
	Rm.cage("B03", V(-5.7, Y + 3.6, 11.8), 90, true)
	Rm.cage("B03", V(-5.7, Y + 3.6, 16.2), 90, true)
	Kit.omni(n, V(-12.0, Y + 4.4, 14.0), Color(0.5, 1.0, 0.85), 1.1, 11.0, true)
	Dress.pipes_ceiling(n, "B03", true)
	Rm.duct(n, V(-21.0, Y + 4.55, 14.0), V(-6.4, Y + 4.55, 14.0), 0.9, 0.5)
	Kit.sign_plate(n, "B03  LABORATORIUM OBSERVASI", V(-2.7, Y + 4.0, 6.04), 0, 2.6, 0.4, Color(0.6, 1.0, 0.9), "black", 0.0045)
	Kit.sign_plate(n, "ARSIP ▲", V(-17.8, Y + 3.4, 6.04), 0, 1.0, 0.3, Color(1.0, 0.8, 0.4), "black", 0.0035)
	Kit.sign_plate(n, "KACA B06  ◂  BARAT", V(-21.74, Y + 3.62, 18.0), 90, 2.4, 0.3, Color(1.0, 0.4, 0.3), "black", 0.003)
	# papan jejak galeri + penanda tinggi untuk tiap perekam
	Kit.sign_plate(n, "JEJAK 0/3\n▣ PITA MOTOR   ◍ TANGKI   ▭ KACA B06 ◂ BARAT", V(0.12, Y + 2.2, 17.8), -90, 1.9, 0.5, Color(0.6, 1.0, 0.9), "black", 0.003)
	_hang_sign(n, "B03", "▣ PITA", V(-2.5, Y + 3.3, 10.5), 0, 0.9, Color(0.6, 1.0, 0.9))
	_hang_sign(n, "B03", "◍ TANGKI", V(-11.0, Y + 3.6, 10.6), 0, 1.1, Color(0.6, 1.0, 0.9))
	Rm.mark("Marker_TerminalRekaman", V(-2.5, Y, 11.8), 180)
	Rm.mark("Marker_Kartu", V(-2.28, Y + 1.14, 10.72), 180)
	Rm.mark("Marker_Monster_Cepat", V(-20.4, Y, 14.8), -90)


# ---------------------------------------------------------------- B04 arsip
static func _b04() -> void:
	var n := Rm.enter("B04")
	var zc := -2.15
	var dm := Kit.mat("metal_dark")
	# rangka brankas X -19.4..-15.6: blok panel tetap (barat) + ruang brankas (timur)
	Kit.box(n, "BrankasBawah", V(-17.5, Y + 0.05, zc), V(3.8, 0.1, 0.9), dm, true)
	Kit.box(n, "BrankasAtas", V(-17.5, Y + 2.15, zc), V(3.8, 0.1, 0.9), dm, true)
	Kit.box(n, "BrankasSisiBarat", V(-19.35, Y + 1.1, zc), V(0.1, 2.0, 0.9), dm, true)
	Kit.box(n, "BrankasSisiTimur", V(-15.65, Y + 1.1, zc), V(0.1, 2.0, 0.9), dm, true)
	Kit.box(n, "BrankasSekat", V(-17.15, Y + 1.1, zc), V(0.1, 2.0, 0.9), dm, true)
	Kit.box(n, "BrankasFundo", V(-17.5, Y + 1.1, -2.55), V(3.7, 2.0, 0.1), Kit.mat("metal_light"), true)
	Kit.box(n, "BrankasMolduraAtas", V(-17.5, Y + 2.14, -1.7), V(3.8, 0.12, 0.08), Kit.mat("metal"))
	Kit.box(n, "BrankasMolduraBawah", V(-17.5, Y + 0.06, -1.7), V(3.8, 0.12, 0.08), Kit.mat("metal"))
	Kit.box(n, "BrankasPlatPanel", V(-18.3, Y + 1.1, -1.74), V(2.1, 2.0, 0.06), Kit.mat("wall_dark"), true)
	Kit.box(n, "BrankasLampu", V(-16.4, Y + 2.05, -2.2), V(1.3, 0.04, 0.12), Kit.mat("lamp_warm"))
	Kit.omni(n, V(-16.4, Y + 1.9, -1.9), Color(1.0, 0.85, 0.6), 0.9, 3.2)
	_sup("brankas", V(-17.5, Y, zc))
	# pembaca kartu (-18.9, -2.2) dan pemutar (-17.7, -2.2) pada panel tetap
	Kit.box(n, "PembacaBadan", V(-18.9, Y + 1.4, -1.66), V(0.22, 0.3, 0.06), Kit.mat("black"))
	Kit.box(n, "PembacaCelah", V(-18.9, Y + 1.35, -1.62), V(0.12, 0.02, 0.02), Kit.mat("metal"))
	Kit.box(n, "PemutarBadan", V(-17.7, Y + 1.4, -1.66), V(0.74, 0.54, 0.06), Kit.mat("black"))
	Kit.box(n, "PemutarLayar", V(-17.7, Y + 1.46, -1.625), V(0.62, 0.34, 0.01), Kit.mat("screen_b"))
	Kit.box(n, "PemutarPita", V(-17.7, Y + 1.17, -1.625), V(0.5, 0.05, 0.01), Kit.mat("metal_light"))
	Kit.box(n, "PemutarTombol", V(-17.46, Y + 1.17, -1.62), V(0.08, 0.04, 0.02), Kit.mat("led_a"))
	Kit.sign_plate(n, "PEMUTAR ARSIP\nPITA LOKAL • STASIUN", V(-17.7, Y + 1.95, -1.66), 0, 0.74, 0.28, Color(0.95, 0.9, 0.75), "black", 0.0026)
	_sup("panel_arsip", V(-18.3, Y, -1.74))
	var pc := _mech("B04", "PEMBACA_KARTU", "pembaca", ["menunggu", "dikenali"], "menunggu", V(-18.9, Y + 1.4, -1.62), 0.0, "Pembaca kartu Ratih (T13)")
	var s := _state(pc, "menunggu", false)
	Kit.box(s, "LED", V(0, 0.1, 0), V(0.05, 0.05, 0.015), Kit.mat("led_a"))
	_akhir(s, false)
	s = _state(pc, "dikenali", false)
	Kit.box(s, "LED", V(0, 0.1, 0), V(0.05, 0.05, 0.015), Kit.mat("led_g"))
	Kit.sign_plate(s, "RATIH DIKENALI", V(0, -0.3, 0.0), 0, 0.5, 0.14, Color(0.5, 1.0, 0.6), "black", 0.0022)
	_akhir(s, false)
	var jm := _mech("B04", "JAM_B04", "pemutar", ["cetak", "stasiun"], "cetak", V(-17.7, Y + 1.46, -1.62), 0.0, "Pemutar jam: cetak (LOKAL) atau jam stasiun; cap asli tetap terlihat (T14)")
	s = _state(jm, "cetak", false)
	Kit.box(s, "PitaLokal", V(0.0, 0.08, 0.0), V(0.5, 0.04, 0.008), Kit.mat("led_a"))
	_akhir(s, false)
	s = _state(jm, "stasiun", false)
	Kit.box(s, "PitaLokal", V(0.0, 0.12, 0.0), V(0.5, 0.04, 0.008), Kit.mat("led_g"))
	Kit.box(s, "CapAsli", V(0.0, 0.04, 0.0), V(0.4, 0.015, 0.008), Kit.mat("paper"))
	_akhir(s, false)
	# pintu brankas geser, masuk ke rumah rel di timur
	Kit.box(n, "RelAtas", V(-15.9, Y + 2.08, -1.6), V(3.6, 0.06, 0.1), Kit.mat("metal"))
	Kit.box(n, "RelBawah", V(-15.9, Y + 0.08, -1.6), V(3.6, 0.06, 0.1), Kit.mat("metal"))
	Kit.box(n, "RumahRelAtas", V(-14.85, Y + 2.14, -1.6), V(1.7, 0.12, 0.3), dm)
	Kit.box(n, "RumahRelBawah", V(-14.85, Y + 0.02, -1.6), V(1.7, 0.04, 0.3), dm)
	Kit.box(n, "RumahRelBelakang", V(-14.85, Y + 1.08, -1.72), V(1.7, 2.0, 0.04), dm)
	var bk := _mech("B04", "BRANKAS", "pintu", ["tertutup", "terbuka"], "tertutup", V(0, 0, 0), 0.0, "Pintu brankas geser (rel masuk rumah); terbuka setelah ekspor J09")
	s = _state(bk, "tertutup")
	Kit.box(s, "Folha", V(-16.4, Y + 1.1, -1.62), V(1.5, 1.9, 0.12), dm, true)
	Kit.torus(s, "Roda", V(-16.4, Y + 1.1, -1.54), 0.22, 0.025, Kit.mat("metal"), V(90, 0, 0))
	Kit.box(s, "Lampu", V(-15.85, Y + 1.6, -1.55), V(0.06, 0.06, 0.01), Kit.mat("led_r"))
	_akhir(s)
	s = _state(bk, "terbuka")
	Kit.box(s, "Folha", V(-14.8, Y + 1.1, -1.5), V(1.5, 1.9, 0.12), dm, true)
	Kit.torus(s, "Roda", V(-14.8, Y + 1.1, -1.42), 0.22, 0.025, Kit.mat("metal"), V(90, 0, 0))
	Kit.box(s, "Lampu", V(-14.25, Y + 1.6, -1.43), V(0.06, 0.06, 0.01), Kit.mat("led_g"))
	_akhir(s)
	_sweep(bk, V(-15.4, Y + 1.1, -1.55), V(3.2, 1.9, 0.35))
	# dudukan koper (-16.5, -2.2) + pengunci
	Kit.box(n, "KoperRak", V(-16.5, Y + 1.0, -2.2), V(1.3, 0.04, 0.6), Kit.mat("metal"), true)
	_sup("koper_rak", V(-16.5, Y + 1.02, -2.2), 0.04, false)
	var dk := _mech("B04", "DUDUKAN_KOPER", "dudukan", ["terisi", "kosong"], "terisi", V(-16.5, Y + 1.02, -2.2), 0.0, "Dudukan koper penyalin (T17); satu koper saja")
	s = _state(dk, "terisi")
	Kit.inst(s, Props.path("case_hard"), V(0, 0, 0), V(0, 12, 0))
	_akhir(s)
	s = _state(dk, "kosong")
	Kit.box(s, "TapakKosong", V(0, 0.005, 0), V(0.7, 0.01, 0.5), Kit.mat("hazard"))
	Kit.add_box_shape(s, V(0, 0.1, 0), V(0.4, 0.2, 0.3))
	_akhir(s)
	var kk := _mech("B04", "KUNCI_KOPER", "kunci", ["terkunci", "terlepas"], "terkunci", V(-16.5, Y + 1.02, -2.2), 0.0, "Pengikat dudukan koper; terlepas setelah ekspor J09")
	s = _state(kk, "terkunci", false)
	for sx in [-1, 1]:
		Kit.box(s, "Kait", V(sx * 0.28, 0.22, 0.12), V(0.06, 0.06, 0.2), Kit.mat("metal"), false, V(0, sx * -35, 0))
		Kit.box(s, "KaitLED", V(sx * 0.28, 0.3, 0.12), V(0.04, 0.02, 0.04), Kit.mat("led_r"))
	_akhir(s, false)
	s = _state(kk, "terlepas", false)
	for sx in [-1, 1]:
		Kit.box(s, "Kait", V(sx * 0.42, 0.04, 0.12), V(0.06, 0.06, 0.2), Kit.mat("metal"), false, V(0, sx * 50, 0))
		Kit.box(s, "KaitLED", V(sx * 0.42, 0.1, 0.12), V(0.04, 0.02, 0.04), Kit.mat("led_g"))
	_akhir(s, false)
	# rak, meja dokumen (digeser agar jalur ke gudang bebas), pelembap
	Rm.put("B04", "shelf_unit", V(-14.15, Y, 1.4), -90)
	Rm.put("B04", "shelf_unit", V(-14.15, Y, 3.6), -90)
	Kit.box(n, "Meja", V(-19.3, Y + 0.76, 4.65), V(1.8, 0.06, 0.8), Kit.mat("wood"), true)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			Kit.box(n, "KakiMeja", V(-19.3 + sx * 0.8, Y + 0.38, 4.65 + sz * 0.34), V(0.06, 0.76, 0.06), Kit.mat("metal_dark"), true)
	for i in 4:
		Kit.box(n, "Dokumen", V(-19.9 + i * 0.35, Y + 0.8 + i * 0.012, 4.55 + (i % 2) * 0.12), V(0.3, 0.02, 0.22), Kit.mat("paper"), false, V(0, i * 17 - 20, 0))
	Rm.put("B04", "chair", V(-19.3, Y, 3.7), 0)
	_surf("B04", "rubber", -20.8, 1.2, -17.9, 3.4, "B04_KARET")
	Kit.box(n, "Pelembap", V(-21.3, Y + 0.45, 5.0), V(0.5, 0.9, 0.4), Kit.mat("metal_light"), true)
	Kit.box(n, "PelembapLED", V(-21.05, Y + 0.7, 5.0), V(0.01, 0.05, 0.05), Kit.mat("led_g"))
	_sup("pelembap", V(-21.3, Y, 5.0))
	Rm.lamp("B04", -18.0, 0.5, 0, "warm")
	Rm.lamp("B04", -18.0, 3.4, 0, "warm")
	Rm.cage("B04", V(-17.8, Y + 2.9, -2.55), 0)
	Dress.pipes_ceiling(n, "B04", false)
	# jalur P-03 melintasi arsip (di plafon)
	Rm.p03(n, [V(-15.5, Y + 3.0, 5.4), V(-15.5, Y + 3.0, -1.0), V(-21.8, Y + 3.0, -1.0)])
	Dress.sleeve(n, V(-15.5, Y + 3.0, 5.4), 0.12, true)
	Dress.sleeve(n, V(-21.8, Y + 3.0, -1.0), 0.12, false)
	Kit.sign_plate(n, "B04  ARSIP  -  AREA KERING", V(-17.8, Y + 3.1, 5.34), 180, 2.0, 0.36, Color(0.95, 0.9, 0.75), "black", 0.004)
	Kit.sign_plate(n, "GUDANG ◂", V(-21.74, Y + 3.1, 2.8), 90, 1.0, 0.3, Color(1.0, 0.8, 0.4), "black", 0.0035)
	Rm.mark("Marker_Brankas", V(-16.5, Y + 1.1, -0.9), 180)
	Rm.mark("Marker_PembacaKartu", V(-18.9, Y + 1.4, -0.9), 180)
	Rm.mark("Marker_Koper", V(-16.5, Y + 1.12, -2.2), 180)


# ---------------------------------------------------------------- B05 gudang aktuator
static func _b05() -> void:
	var n := Rm.enter("B05")
	# dua baris rak utara membentuk dua lorong (utara Z -2.0..-0.3, selatan 0.3..)
	Rm.put("B05", "shelf_unit", V(-29.0, Y, -2.3), 0)
	Rm.put("B05", "shelf_unit", V(-26.6, Y, -2.3), 0)
	Rm.put("B05", "shelf_unit", V(-29.4, Y, 0.0), 0)
	Rm.put("B05", "shelf_unit", V(-27.2, Y, 0.0), 0)
	Rm.put("B05", "shelf_unit", V(-32.1, Y, 0.0), 90)
	Rm.put("B05", "crate_l", V(-30.9, Y, 3.6), 10)
	Rm.put("B05", "crate_m", V(-31.2, Y, 1.9), 90)
	Rm.put("B05", "barrel", V(-23.0, Y, -2.0))
	Rm.put("B05", "barrel", V(-23.6, Y, -2.0))
	Rm.put("B05", "debris_pile", V(-31.5, Y, 4.9), 0)
	# ceruk motor servis (sudut barat laut)
	Kit.box(n, "MotorServisBadan", V(-31.6, Y + 0.5, -1.9), V(1.2, 1.0, 0.8), Kit.mat("yellow"), true)
	Kit.cyl(n, "MotorServisSilinder", V(-31.6, Y + 1.15, -1.9), 0.3, 0.3, Kit.mat("metal_dark"), false, Vector3.ZERO, 12)
	_sup("motor_servis", V(-31.6, Y, -1.9))
	# peti suku cadang dekat pintu timur; P03 di sisi barat peti, di luar zona aktuator
	Rm.put("B05", "crate_m", V(-24.0, Y, 4.5), 0)
	Kit.sign_plate(n, "P03\nLEMBAR GARIS PUTIH", V(-24.82, Y + 0.9, 4.5), -90, 0.9, 0.4, Color(1.0, 0.95, 0.9), "black", 0.003)
	Rm.put("B05", "med_box", V(-22.4, Y + 1.3, 0.2), -90)
	# dudukan aktuator (bentuk dan warna cocok dengan soket C03)
	var g := _stand_base(n, V(-26.2, Y, 3.7), 180, "AKTUATOR CADANGAN  AKT-02")
	g.set_meta("dudukan", "aktuator")
	var da := _mech("B05", "DUDUKAN_AKTUATOR", "dudukan", ["terisi", "kosong"], "terisi", V(-26.2, Y, 3.7), 180, "Dudukan aktuator rahang kuning bergaris dua (T18)", n)
	var s := _state(da, "terisi")
	var a := Kit.node3d(s, "AktuatorCadangan", V(0, 0.95, 0))
	Kit.cyl(a, "Corpo", V(0, 0.26, 0), 0.24, 0.5, Kit.mat("yellow"), true, Vector3.ZERO, 6)
	Kit.cyl(a, "Faixa", V(0, 0.15, 0), 0.255, 0.07, Kit.mat("black"), false, Vector3.ZERO, 6)
	Kit.cyl(a, "FaixaB", V(0, 0.38, 0), 0.255, 0.07, Kit.mat("black"), false, Vector3.ZERO, 6)
	Kit.cyl(a, "Poros", V(0, 0.62, 0), 0.07, 0.24, Kit.mat("metal"), false, Vector3.ZERO, 10)
	for i in 3:
		Kit.box(a, "Orelha", V(0, 0.26, 0), V(0.6, 0.05, 0.08), Kit.mat("metal_dark"), false, V(0, i * 60, 0))
	_akhir(s)
	s = _state(da, "kosong")
	Kit.cyl(s, "SeatKosong", V(0, 0.956, 0), 0.26, 0.012, Kit.mat("black"), false, Vector3.ZERO, 6)
	for i in 3:
		Kit.box(s, "SeatOrelha", V(0, 0.968 + i * 0.0015, 0), V(0.62, 0.012, 0.09), Kit.mat("yellow"), false, V(0, i * 60, 0))
	Kit.add_box_shape(s, V(0, 1.05, 0), V(0.5, 0.2, 0.5))
	_akhir(s)
	Rm.lamp("B05", -29.0, 1.0, 0, "warm")
	Rm.lamp("B05", -25.5, 1.0, 0, "warm")
	Rm.cage("B05", V(-31.9, Y + 2.7, 3.4), 90)
	Dress.pipes_ceiling(n, "B05", false)
	Rm.p03(n, [V(-22.4, Y + 3.0, -1.0), V(-28.5, Y + 3.0, -1.0), V(-28.5, Y + 3.0, 5.4)])
	Dress.sleeve(n, V(-22.4, Y + 3.0, -1.0), 0.12, false)
	Dress.sleeve(n, V(-28.5, Y + 3.0, 5.4), 0.12, true)
	Kit.sign_plate(n, "B05  GUDANG AKTUATOR", V(-27.4, Y + 3.0, -2.54), 0, 2.2, 0.36, Color(1.0, 0.8, 0.4), "black", 0.004)
	Kit.sign_plate(n, "TANGGA BC  ▼  C", V(-28.0, Y + 3.0, 5.34), 180, 1.7, 0.3, Color(0.6, 1.0, 0.9), "black", 0.0035)
	Rm.mark("Marker_Aktuator", V(-26.2, Y + 1.0, 3.7), 0)


# ---------------------------------------------------------------- B06 sel subjek berat (hanya dilihat)
static func _b06() -> void:
	var n := Rm.enter("B06")
	# jeruji sel pada bidang X -24.0 (menghadap kaca barat B03), Z 15..23; tiga jeruji di tengah patah
	var bars := 9
	for i in bars:
		var z := 15.45 + i * 0.83
		var bent := i in [3, 4, 5]
		if bent:
			var sgn: float = [-1.0, 1.0, -1.0][i - 3]
			Kit.cyl(n, "JerujiAtas", V(-24.0, Y + 3.65, z), 0.04, 1.5, Kit.mat("metal_dark"), false, Vector3.ZERO, 8)
			Kit.cyl(n, "JerujiAtasPatah", V(-24.0 + 0.1, Y + 2.78, z + sgn * 0.04), 0.04, 0.55, Kit.mat("metal_dark"), false, V(0, 0, 14), 8)
			Kit.cyl(n, "JerujiBawah", V(-24.0, Y + 0.5, z), 0.04, 1.0, Kit.mat("metal_dark"), false, Vector3.ZERO, 8)
			Kit.cyl(n, "JerujiBawahTekuk", V(-24.0 + 0.32, Y + 1.2, z), 0.04, 0.8, Kit.mat("metal_dark"), false, V(0, 0, -52), 8)
		else:
			Kit.cyl(n, "Jeruji", V(-24.0, Y + 2.2, z), 0.04, 4.4, Kit.mat("metal_dark"), false, Vector3.ZERO, 8)
	Kit.box(n, "PalangAtas", V(-24.0, Y + 4.36, 19.0), V(0.1, 0.08, 8.0), Kit.mat("metal_dark"))
	Kit.box(n, "PalangBawah", V(-24.0, Y + 0.04, 19.0), V(0.1, 0.08, 8.0), Kit.mat("metal_dark"))
	# ranjang terguling bersandar pada dinding barat
	Kit.box(n, "Ranjang", V(-31.9, Y + 0.96, 21.4), V(2.0, 0.12, 1.0), Kit.mat("metal_light"), false, V(0, 0, 110))
	# lubang menuju terowongan di dinding barat (bukaan nyata ke B06T)
	for i in 6:
		Kit.decal(n, V(-32.38, Y + 1.7 + (i % 3) * 0.35, 15.4 + i * 0.25), Vector3.RIGHT, Vector2(0.15, 1.3), "streak", i * 8.0, Color(0.5, 0.45, 0.4, 0.9))
	Kit.decal(n, V(-27.0, Y, 19.0), Vector3.UP, Vector2(5.0, 4.0), "stain", 0.0, Color(0.3, 0.12, 0.1, 0.8))
	Kit.pipe(n, "Cabo", V(-31.8, Y + 4.2, 15.6), V(-30.5, Y + 2.2, 15.8), 0.04, Kit.mat("black"))
	Rm.put("B06", "debris_pile", V(-26.0, Y, 17.5), 40)
	Rm.put("B06", "nv2_shards", V(-24.0, Y, 19.0), 80)
	Rm.lamp("B06", -27.2, 19.0, 0, "red")
	Rm.lamp("B06", -27.2, 22.0, 0, "red")
	Rm.cage("B06", V(-27.4, Y + 3.0, 15.05), 0, true)
	Rm.cage("B06", V(-22.45, Y + 3.7, 21.4), -90, true)
	Dress.pipes_ceiling(n, "B06", false)
	Kit.sign_plate(n, "B06  SUBJEK BERAT\nPENAHANAN DIJEBOL", V(-27.4, Y + 3.3, 22.96), 180, 2.2, 0.5, Color(1.0, 0.35, 0.25), "black", 0.0035)
	# retak radial kaca B06: benturan dari dalam sel (decal 4 mm di muka kaca sisi B03)
	var nt := Rm.enter("B03")
	Kit.decal(nt, V(-22.06, Y + 2.0, 18.1), Vector3.RIGHT, Vector2(2.4, 1.8), "crack", 10.0, Color(1, 1, 1, 0.85))
	# terowongan alat: tunggul buntu di balik dinding barat B06
	var tn := Rm.enter("B06T")
	Kit.box(tn, "TerowonganBuntu", V(-36.95, Y + 1.4, 19.0), V(0.1, 2.8, 3.6), Kit.mat("black"))
	Kit.decal(tn, V(-36.894, Y + 1.0, 19.0), Vector3.RIGHT, Vector2(3.0, 2.0), "stain", 0.0, Color(0.2, 0.1, 0.08, 0.9))
	Rm.lamp("B06T", -35.0, 19.0, 0, "red")


# ---------------------------------------------------------------- pintu (MECH_PINTU_*)
static func _pintu_mech(id: String, L: Dictionary, ket: String) -> void:
	var A: Dictionary = Rm.ROOMS[L.a]
	var B: Dictionary = Rm.ROOMS[L.b]
	var P: Vector3
	var yaw := 0.0
	if L.plane == "z":
		P = V(float(L.c), float(L.y0), float(L.gz))
	else:
		P = V(float(L.gx), float(L.y0), float(L.c))
		yaw = -90.0
	Rm.enter(L.a)
	var m := _mech(L.a, id, "pintu", ["tertutup", "terbuka"], "tertutup", P, yaw, ket)
	m.set_meta("room_b", L.b)
	var w: float = L.w
	var h: float = L.h
	var bar := 0.14
	var gp := Rm.GAP
	var dm := Kit.mat("metal_dark")
	Kit.box(m, "Alojamento", V(0, h + bar + 0.12, 0), V(w + 0.5, 0.24, gp + 0.26), dm)   # nv2_: 16 cm lebih tebal (muka tidak sebidang dengan selongsong pipa/papan)
	Kit.box(m, "Trilho", V(0, h + bar + 0.27, 0), V(w + 1.2, 0.06, 0.12), Kit.mat("metal"))
	Kit.box(m, "Motor", V(w / 2.0 + 0.45, h + bar + 0.12, 0), V(0.3, 0.26, 0.3), Kit.mat("yellow"))
	for sg in [-1, 1]:
		Kit.box(m, "StatusPlaca", V(w / 2.0 + 0.4, h - 0.05, sg * (gp / 2.0 + 0.045)), V(0.14, 0.26, 0.04), Kit.mat("black"))
	var plus: Dictionary
	var minus: Dictionary
	if L.plane == "z":
		plus = A if A.z0 > B.z0 else B
		minus = B if plus == A else A
	else:
		plus = A if A.x1 < B.x0 else B
		minus = B if plus == A else A
	Kit.sign_plate(m, Rm._title(minus.id), V(0, h + 0.5, gp / 2.0 + 0.05), 0, 1.1, 0.34, Color(0.92, 0.95, 1.0), "black", 0.0032)
	Kit.sign_plate(m, Rm._title(plus.id), V(0, h + 0.5, -gp / 2.0 - 0.05), 180, 1.1, 0.34, Color(0.92, 0.95, 1.0), "black", 0.0032)
	var s := _state(m, "tertutup")
	Rm._leaf(s, w, h, "door", true, true)
	for sg in [-1, 1]:
		var z: float = sg * (gp / 2.0 + 0.045)
		Kit.box(s, "StatusLED", V(w / 2.0 + 0.4, h + 0.02, z + sg * 0.025), V(0.07, 0.07, 0.015), Kit.mat("led_r"))
		Kit.box(s, "StatusLED2", V(w / 2.0 + 0.4, h - 0.12, z + sg * 0.025), V(0.07, 0.07, 0.015), Kit.mat("led_a"))
	_akhir(s)
	s = _state(m, "terbuka", false)
	for sg in [-1, 1]:
		var z2: float = sg * (gp / 2.0 + 0.045)
		Kit.box(s, "StatusLED", V(w / 2.0 + 0.4, h + 0.02, z2 + sg * 0.025), V(0.07, 0.07, 0.015), Kit.mat("led_g"))
	_akhir(s, false)
	_sweep(m, V(0, h / 2.0, 0), V(w, h, 0.5))
	# bake navmesh dalam keadaan terbuka (pintu dikontrol runtime); NavBlock_tertutup = penghalang runtime (tanpa memotong bake)
	m.set_meta("bake", "terbuka")
	var ob := NavigationObstacle3D.new()
	ob.name = "NavBlock_tertutup"
	ob.vertices = PackedVector3Array([V(-w / 2.0, 0, -0.3), V(w / 2.0, 0, -0.3), V(w / 2.0, 0, 0.3), V(-w / 2.0, 0, 0.3)])
	ob.height = h
	ob.affect_navigation_mesh = false
	ob.avoidance_enabled = true
	ob.set_meta("keadaan", "tertutup")
	m.add_child(ob, true)
	ob.owner = Kit.OWN


static func _pintu() -> void:
	_pintu_mech("PINTU_LAB", LK.lab, "Pintu B02-B03: tertutup pada kondisi 0-1, terbuka dari kondisi 2; responsif dari kedua sisi")
	_pintu_mech("PINTU_B04", LK.b04, "Pintu B03-B04 (arsip): daya lab cukup")
	_pintu_mech("PINTU_GUDANG", LK.gudang, "Pintu B04-B05 (gudang): terbuka setelah koper diambil (kondisi 3), tetap terbuka")
	for L in Rm.LINKS:
		if L.a == "B05" and L.b == "BC":
			LK.bc = L
	if LK.has("bc"):
		_pintu_mech("PINTU_BC", LK.bc, "Pintu servis B05-BC: terbuka setelah aktuator diambil; kembali tetap sah")


# ---------------------------------------------------------------- penanda
static func _penanda() -> void:
	# I_ untuk T05-T18
	_I("I_B01_MODUL", "B01", V(20.5, Y + 1.1, 18.85), V(20.5, Y, 17.2), V(20.5, Y + 1.1, 18.5))
	_I("I_B01_RODA", "B01", V(18.4, Y + 1.25, 18.85), V(18.4, Y, 17.2), V(18.4, Y + 1.25, 18.5))
	_I("I_B02_SOKET", "B02", V(2.2, Y + 1.15, 11.62), V(2.2, Y, 12.5), V(2.2, Y + 1.15, 11.6))
	_I("I_B02_PANEL", "B02", V(2.2, Y + 2.45, 11.07), V(2.2, Y, 12.5), V(2.2, Y + 2.45, 11.07))
	_I("I_B03_GALERI", "B03", V(-1.8, Y + 1.0, 14.0), V(-1.8, Y, 14.0), V(-4.0, Y + 1.5, 14.0), 2.5)
	_I("I_B03_MOTOR", "B03", V(-2.5, Y + 1.2, 10.5), V(-2.5, Y, 11.8), V(-2.5, Y + 1.2, 10.6))
	_I("I_B03_TANGKI", "B03", V(-11.0, Y + 0.75, 9.86), V(-11.0, Y, 10.8), V(-11.0, Y + 0.75, 9.86))
	_I("I_B03_KACA", "B03", V(-21.6, Y + 1.38, 18.0), V(-20.3, Y, 18.0), V(-21.6, Y + 1.38, 18.0))
	_I("I_B04_KARTU", "B04", V(-18.9, Y + 1.4, -1.66), V(-18.9, Y, -0.9), V(-18.9, Y + 1.4, -1.66))
	_I("I_B04_JAM", "B04", V(-17.7, Y + 1.4, -1.66), V(-17.7, Y, -0.9), V(-17.7, Y + 1.4, -1.66))
	_I("I_B04_SEBAB", "B04", V(-17.7, Y + 1.55, -1.66), V(-17.7, Y, -0.9), V(-17.7, Y + 1.5, -1.66))
	_I("I_B04_EKSPOR", "B04", V(-17.7, Y + 1.25, -1.66), V(-17.7, Y, -0.9), V(-17.7, Y + 1.25, -1.66))
	_I("I_B04_KOPER", "B04", V(-16.5, Y + 1.16, -2.2), V(-16.5, Y, -0.9), V(-16.5, Y + 1.16, -2.2))
	_I("I_B05_AKTUATOR", "B05", V(-26.2, Y + 1.2, 3.7), V(-26.2, Y, 2.4), V(-26.2, Y + 1.2, 3.7), 1.3)
	_I("I_B05_AKTUATOR_ALT", "B05", V(-26.2, Y + 1.2, 3.7), V(-27.6, Y, 3.7), V(-26.2, Y + 1.2, 3.7), 1.3)
	# titik tambahan yang dipakai NV2Session.AKSI (di luar 34 titik semantik): label rak, sakelar K-2, pulau/sekat, transduser, ambang, surat, perban
	_I("I_B01_LABEL", "B01", V(19.45, Y + 1.5, 18.47), V(19.45, Y, 17.2), V(19.45, Y + 1.5, 18.47))
	_I("I_B01_SAKELAR", "B01", V(22.3, Y + 1.25, 9.7), V(22.3, Y, 10.9), V(22.3, Y + 1.25, 9.7))
	_I("I_B03_PULAU", "B03", V(-14.25, Y + 1.1, 12.7), V(-11.0, Y, 10.8), V(-14.25, Y + 1.1, 12.7), 3.0)
	_I("I_B03_SEKAT", "B03", V(-14.6, Y + 1.1, 11.6), V(-14.6, Y, 10.85), V(-14.6, Y + 1.1, 11.6))
	_I("I_B03_SEKAT_ALT", "B03", V(-14.6, Y + 1.1, 13.8), V(-14.6, Y, 14.5), V(-14.6, Y + 1.1, 13.8))
	_I("I_B03_TRANSDUSER", "B03", V(-8.8, Y + 1.3, 16.4), V(-8.8, Y, 17.45), V(-8.8, Y + 1.3, 16.4))
	_I("I_B04_AMBANG", "B04", V(-17.8, Y + 1.0, 5.0), V(-17.8, Y, 4.6), V(-17.8, Y + 1.2, 3.0), 2.0)
	_I("I_B05_AMBANG", "B05", V(-22.1, Y + 1.0, 2.8), V(-23.0, Y, 2.8), V(-26.0, Y + 1.2, 3.0), 2.0)
	_I("I_B05_SURAT", "B05", V(-24.82, Y + 0.9, 4.5), V(-25.5, Y, 4.7), V(-24.82, Y + 0.9, 4.5))
	_I("I_B05_PERBAN", "B05", V(-22.4, Y + 1.3, 0.2), V(-23.4, Y, 0.2), V(-22.4, Y + 1.3, 0.2))
	# titik pulih (CP): yaw 90 = barat, 0 = utara, 180 = selatan
	_CP("CP3", "B03", V(-2.5, Y, 14.0), 90)
	_CP("CP4", "B04", V(-17.8, Y, 2.8), 0)
	_CP("CP5", "BC", V(-28.0, Y, 7.2), 180)
	# titik berdiri dan penting
	_ST("ST_K2_B01", "B01", V(9.6, Y + 1.5, 10.0), {"stand": V(10.6, Y, 10.0), "ket": "sumber ketukan dinding barat B01"})
	_ST("ST_B01_SAKELAR_K2", "B01", V(22.3, Y + 1.25, 9.7), {"stand": V(22.3, Y, 10.9), "look": V(22.3, Y + 1.25, 9.7), "ket": "J04 sakelar uji K-2"})
	_ST("ST_B01_TINJAU", "B01", V(24.0, Y, 11.4), {"stand": V(24.0, Y, 11.4), "look": V(15.0, Y + 1.2, 18.5), "ket": "tempat meninjau dudukan modul dan roda"})
	_ST("ST_B01_P02", "B01", V(21.4, Y + 1.4, 18.5), {"stand": V(21.4, Y, 17.2), "ket": "lembar P02 pada rak"})
	_ST("ST_B01_J05", "B01", V(19.45, Y + 1.5, 18.47), {"stand": V(19.45, Y, 17.2), "ket": "label rak J05"})
	_ST("ST_B01_JEJAK_MENUNGGU", "B01", V(25.0, Y, 11.0), {"ket": "ceruk aman lambat dekat bordes AB"})
	_ST("ST_B02_AREA_GABUNG", "B02", V(2.2, Y, 12.5), {"ket": "area gabung X 0.8..3.6 (bukan tempat jaga makhluk)"})
	_ST("ST_B03_CERUK_AMAN", "B03", V(-2.5, Y, 14.0), {"ket": "ceruk galeri terlindung deflektor"})
	_ST("ST_B03_TRANSDUSER", "B03", V(-8.8, Y + 1.3, 16.4), {"stand": V(-8.8, Y, 16.4), "ket": "transduser pengalih K-2 sisi lab, di luar ceruk aman"})
	_ST("ST_B03_SASARAN_PENAHAN", "B03", V(-7.9, Y, 14.8), {"ket": "sasaran navigasi di muka penahan"})
	_ST("ST_B03_PENAHAN", "B03", V(-6.5, Y, 14.8), {"ket": "pelat penahan benturan Penyelam"})
	_ST("ST_B03_LINTASAN_BARAT", "B03", V(-21.0, Y, 14.8), {"ket": "ujung barat garis demonstrasi (>= 14 m sampai muka penahan)"})
	_ST("ST_B03_LINTASAN_TIMUR", "B03", V(-6.0, Y, 14.8), {"ket": "ujung timur garis demonstrasi"})
	_ST("ST_B03_TUAS_UTARA", "B03", V(-14.6, Y + 1.1, 11.6), {"stand": V(-14.6, Y, 10.85), "look": V(-14.6, Y + 1.1, 11.6)})
	_ST("ST_B03_TUAS_SELATAN", "B03", V(-14.6, Y + 1.1, 13.8), {"stand": V(-14.6, Y, 14.5), "look": V(-14.6, Y + 1.1, 13.8)})
	_ST("ST_B03_ENGSEL_SEKAT", "B03", V(-13.0, Y, 13.7), {"ket": "engsel sekat putar"})
	_ST("ST_B03_INVESTIGASI_KACA", "B03", V(-20.3, Y, 18.0), {"stand": V(-20.3, Y, 18.0), "look": V(-22.1, Y + 1.8, 18.0), "ket": "titik investigasi kaca B06"})
	_ST("ST_B03_INVESTIGASI_TANGKI", "B03", V(-11.0, Y, 10.8), {"ket": "titik investigasi tangki"})
	_ST("ST_B04_CERUK_AMAN", "B04", V(-17.8, Y, 2.8), {"ket": "ruang kering CP4"})
	_ST("ST_B05_PERBAN", "B05", V(-22.9, Y, 0.2), {"ket": "perban di dinding timur utara pintu"})
	_ST("ST_B05_P03", "B05", V(-24.82, Y + 0.9, 4.5), {"stand": V(-25.5, Y, 4.7), "ket": "lembar P03 di sisi barat peti"})
	_ST("ST_B06_TEROWONGAN", "B06T", V(-34.0, Y, 19.0), {"ket": "awal terowongan alat; tunggul buntu, jalur ke C05 tidak dimodelkan"})
	_ST("ST_B06_PANDANGAN", "B03", V(-20.3, Y + 1.6, 18.0), {"look": V(-28.0, Y + 1.5, 19.0), "ket": "arah pandang ke subjek di balik kaca"})
	# SP_: 16 slot sektor B (B01 x6, B03 x7, B05 x3); BC dan B04 bebas kemunculan
	_SP("B01-01", "B01", V(12.4, Y, 14.0), [V(12.4, Y, 14.0), V(12.2, Y, 11.0), V(10.6, Y, 10.4)], V(9.9, Y, 12.3), "sisi barat motor")
	_SP("B01-02", "B01", V(13.8, Y, 19.2), [V(13.8, Y, 19.2), V(13.4, Y, 17.6), V(12.5, Y, 16.9)], V(10.2, Y, 15.7), "sela rak barat")
	_SP("B01-03", "B01", V(11.3, Y, 9.0), [V(11.3, Y, 9.0), V(12.0, Y, 10.6), V(13.2, Y, 12.0)], V(9.9, Y, 12.3), "relung perkakas utara")
	_SP("B01-04", "B02", V(6.2, Y, 11.9), [V(6.2, Y, 11.9), V(8.0, Y, 12.3), V(9.6, Y, 12.6)], V(2.2, Y, 12.5), "balik kisi distribusi")
	_SP("B01-05", "B01", V(17.4, Y, 8.95), [V(17.4, Y, 8.95), V(19.2, Y, 9.6)], V(17.4, Y, 10.8), "relung rel angkat")
	_SP("B01-06", "B02", V(7.9, Y, 16.4), [V(7.9, Y, 16.4), V(8.6, Y, 13.0), V(10.4, Y, 11.0)], V(9.9, Y, 15.7), "kisi luar rak")
	_SP("B03-01", "B03", V(-20.4, Y, 14.8), [V(-20.4, Y, 14.8), V(-7.6, Y, 14.8)], V(-19.8, Y, 17.2), "lintasan tangki (Penyelam)")
	_SP("B03-02", "B03", V(-15.2, Y, 20.9), [V(-15.2, Y, 20.9), V(-12.5, Y, 18.0), V(-10.0, Y, 16.6)], V(-12.0, Y, 21.0), "belakang tangki utuh")
	_SP("B03-03", "B03", V(-20.6, Y, 7.4), [V(-20.6, Y, 7.4), V(-20.6, Y, 9.6)], V(-21.2, Y, 8.5), "balik rak sampel")
	_SP("B03-04", "B03", V(-21.2, Y, 13.0), [V(-21.2, Y, 13.0), V(-18.8, Y, 16.8)], V(-21.2, Y, 10.5), "saluran tepi barat")
	_SP("B03-05", "B03", V(-8.4, Y, 12.6), [V(-8.4, Y, 12.6), V(-10.5, Y, 12.6), V(-13.5, Y, 10.8)], V(-7.2, Y, 12.2), "ceruk alat timur (balik pipa)")
	_SP("B03-06", "B03", V(-10.0, Y, 20.5), [V(-10.0, Y, 20.5), V(-11.5, Y, 17.2), V(-13.0, Y, 16.0)], V(-8.2, Y, 21.0), "balik kabinet luar")
	_SP("B03-07", "B03", V(-8.2, Y, 17.6), [V(-8.2, Y, 17.6), V(-8.2, Y, 14.8)], V(-9.5, Y, 18.8), "penahan cadangan")
	_SP("B05-01", "B05", V(-27.8, Y, -1.2), [V(-27.8, Y, -1.2), V(-30.6, Y, 0.9), V(-31.0, Y, 2.6)], V(-23.0, Y, -1.0), "balik rak utara")
	_SP("B05-02", "B05", V(-30.5, Y, -1.4), [V(-30.5, Y, -1.4), V(-28.0, Y, -1.2)], V(-23.0, Y, -1.0), "ceruk motor servis")
	_SP("B05-03", "B05", V(-22.8, Y, 4.7), [V(-22.8, Y, 4.7), V(-24.6, Y, 2.3)], V(-23.0, Y, 3.2), "balik peti suku cadang")


# ---------------------------------------------------------------- manifes
static func _js(v: Variant) -> Variant:
	if v is Vector3:
		var q: Vector3 = v
		return [snappedf(q.x, 0.001), snappedf(q.y, 0.001), snappedf(q.z, 0.001)]
	if v is Array:
		var out: Array = []
		for e in v:
			out.append(_js(e))
		return out
	if v is Dictionary:
		var d: Dictionary = {}
		for k in v:
			d[k] = _js(v[k])
		return d
	return v


static func _tulis_manifes() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/nv2"))
	var f := FileAccess.open("res://data/nv2/mech_b.json", FileAccess.WRITE)
	var mk: Array = _js(MECH)
	for e in mk:
		e["node"] = String(e["node"]).get_file()   # nv2_ (INT-PETA): nama simpul saja (seragam dengan dek A/C)
	f.store_string(JSON.stringify({"versi": "2.2", "dek": "B", "mekanisme": mk}, "  ", false))
	f.close()
	var bk: Array = []
	for L in Rm.LINKS:
		var d: Dictionary = L
		if String(d.a).begins_with("B") or String(d.b).begins_with("B") or d.a == "BC" or d.b == "BC":
			bk.append({"a": d.a, "b": d.b, "c": d.c, "w": d.w, "h": d.h, "y0": d.y0, "kind": d.kind, "plane": d.get("plane", ""),
				"gx": d.get("gx", 0.0), "gz": d.get("gz", 0.0)})
	var sten: Dictionary = {}
	for rid in Rm.ROOMS:
		var rr: Dictionary = Rm.ROOMS[rid]
		if String(rid).begins_with("B"):
			sten[String(rid)] = rr.st.get("stencil", [])
	var out: Dictionary = {"titik": _js(TITIK), "_support": _js(SUPPORT), "_bukaan": _js(bk), "_stensil": sten}
	f = FileAccess.open("res://data/nv2/titik_b.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "  ", false))
	f.close()
