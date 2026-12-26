extends RefCounted
## Pembantu dek H, R, dan M (peta V3): ruang dan bukaan dari tabel, penanda NV3, benda yang merapat ke dinding, layanan plafon,
## sekat, tirai, barikade. Semua koordinat dunia. Lihat docs/nv3/KONTRAK.md §2.
## Tabel ruang/bukaan sengaja tidak ditulis sebagai panggilan langsung: tools/papan_hd/ruang.py membaca panggilan itu untuk denah V1/V2.

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Rm = preload("res://tools/nadir_v2/rooms.gd")
const Props = preload("res://tools/nadir_v2/props.gd")
const Dress = preload("res://tools/nadir_v2/dress.gd")

const YAW := {"N": 0.0, "S": 180.0, "W": 90.0, "E": -90.0}
const NRM := {"N": Vector3(0, 0, 1), "S": Vector3(0, 0, -1), "W": Vector3(1, 0, 0), "E": Vector3(-1, 0, 0)}
## setengah kedalaman modul (dari asal ke punggung) dan tinggi bidang atasnya
const DALAM := {"meja_polos": 0.34, "nakas": 0.22, "ranjang_susun": 0.46, "bangku": 0.17, "dapur_kompor": 0.39, "dapur_bak": 0.36, "kulkas": 0.38,
	"lemari_obat": 0.22, "meja_lab": 0.38, "lemari_asam": 0.41, "laci_jenazah": 0.47, "laci_jenazah_buka": 0.47, "rak_senjata": 0.21, "papan_ukur": 0.18,
	"locker_row": 0.27, "shelf_unit": 0.32, "cabinet_power": 0.27, "crate_s": 0.51, "crate_m": 0.62, "crate_l": 0.82, "console_seg": 0.42,
	"rack_equip": 0.46, "workbench": 0.41, "diving_suit": 0.38, "terminal_rec": 0.28, "barrel": 0.32}
const ATAS := {"meja_polos": 0.7625, "nakas": 0.6, "bangku": 0.455, "meja_makan": 0.761, "crate_s": 1.0, "crate_m": 1.2, "meja_otopsi": 0.881, "meja_lab": 0.91,
	"rak_dinding": 0.0, "dapur_bak": 0.912}

static var N_P := {}
static var N_S := {}
static var PINTU: Array = []


static func mulai() -> void:
	N_P.clear()
	N_S.clear()
	PINTU.clear()


static func _gaya(dasar: Dictionary, kata: Array, tambah := {}) -> Dictionary:
	var d := dasar.duplicate()
	d["stencil"] = kata
	d.merge(tambah, true)
	return d


## tab: [kode, nama, x0, z0, w, d, y, h, kata stensil, tambahan gaya]
static func ruang(tab: Array, dasar: Dictionary) -> void:
	for r: Array in tab:
		Rm.room(r[0], r[1], r[2], r[3], r[4], r[5], r[6], r[7], _gaya(dasar, r[8], r[9] if r.size() > 9 else {}))


## tab: [a, b, pusat, lebar, tinggi, ruang tempat berdiri]
static func pintu(tab: Array) -> void:
	for p: Array in tab:
		var L: Dictionary = Rm.link(p[0], p[1], p[2], p[3], p[4], NAN, "arch")
		PINTU.append([p[0], p[1], L, p[5] if p.size() > 5 else p[0], p[6] if p.size() > 6 else 1.15])


static func jendela(a: String, b: String, c: float, w: float, sill: float, h: float) -> void:
	Rm.link(a, b, c, w, h, float(Rm.ROOMS[a].y) + sill, "window")


## rumah motor di atas bukaan dan penanda D_ (papan nama ruang dipasang saat main: scripts/nv3/papan3.gd)
static func pasang_pintu(huruf: String) -> void:
	for e: Array in PINTU:
		var A: Dictionary = Rm.ROOMS[e[0]]
		var B: Dictionary = Rm.ROOMS[e[1]]
		var dek := String(e[0])
		if (dek.substr(2, 1) if dek.begins_with("LF") else dek.substr(0, 1)) != huruf and not (huruf == "H" and dek == "A02"):
			continue
		var L: Dictionary = e[2]
		var di: String = e[0] if e[0] != "A02" else e[1]
		var n := Rm.enter(di)
		var z: bool = L.plane == "z"
		var P := Vector3(L.c, L.y0, L.gz) if z else Vector3(L.gx, L.y0, L.c)
		var g := Kit.node3d(n, "Ambang_%s_%s" % [e[0], e[1]], P, Vector3(0, 0.0 if z else -90.0, 0))
		var w: float = L.w
		var h: float = L.h
		var th := minf(0.3, minf(float(A.h), float(B.h)) - h - 0.17)
		Kit.box(g, "Alojamento", Vector3(0, h + 0.146 + th / 2.0, 0), Vector3(w + 0.46, th, Rm.GAP + 0.1), Kit.mat("metal_dark"))
		Kit.box(g, "PelatMotor", Vector3(w / 2.0 + 0.08, h + 0.146 + th / 2.0, 0), Vector3(0.22, th - 0.05, Rm.GAP + 0.13), Kit.mat("hazard"))
		# +Z lokal = selatan (bidang z) atau barat (bidang x)
		var plus: Dictionary
		if z:
			plus = A if A.z0 > B.z0 else B
		else:
			plus = A if A.x1 < B.x0 else B
		var sisi: Dictionary = Rm.ROOMS[e[3]]
		var arah := (1.0 if sisi == plus else -1.0)
		var berdiri := P + (Vector3(0, 0, arah * float(e[4])) if z else Vector3(-arah * float(e[4]), 0, 0))
		tanda("D_%s_%s" % [e[0], e[1]], String(e[3]), P, berdiri, "lantai", {"lebar": w, "tinggi": h, "sumbu": "x" if z else "z", "a": e[0], "b": e[1]})


static func _kode(R: Dictionary) -> String:
	return "LIFT" if String(R.id).begins_with("LF") else String(R.id)


# ---------------------------------------------------------------- penanda
static func tanda(nama: String, id: String, pos: Vector3, berdiri: Vector3, pasang: String, tambah := {}) -> void:
	var d := berdiri - pos
	var yaw := rad_to_deg(atan2(-d.x, -d.z)) if Vector2(d.x, d.z).length() > 0.01 else 0.0
	if tambah.has("yaw"):
		yaw = tambah["yaw"]
	var m := {"room": id, "yaw": yaw, "stand": berdiri, "pasang": pasang}
	m.merge(tambah, true)
	Rm.nv3_marker(nama, pos, m)


static func _no(d: Dictionary, id: String) -> int:
	d[id] = int(d.get(id, 0)) + 1
	return d[id]


static func P(id: String, pos: Vector3, berdiri: Vector3, pasang := "meja") -> void:
	tanda("P_%s_%d" % [id, _no(N_P, id)], id, pos, berdiri, pasang)


## titik musuh; yaw = arah pandang (-Z)
static func S(id: String, x: float, z: float, yaw := 0.0) -> void:
	var p := Vector3(x, Rm.ROOMS[id].y, z)
	tanda("S_%s_%d" % [id, _no(N_S, id)], id, p, p, "lantai", {"yaw": yaw})


static func T(nama: String, id: String, x: float, z: float, yaw: float) -> void:
	var p := Vector3(x, Rm.ROOMS[id].y, z)
	tanda(nama, id, p, p, "lantai", {"yaw": yaw})


## P di atas perabot: lx, lz lokal perabot; jd = jarak berdiri dari asal perabot (0 = tepi + 0,55)
static func P_di(id: String, node: Node3D, modul: String, lx: float, lz: float, jd := 0.0, sisi := 1.0) -> void:
	var x := node.transform
	var j: float = jd if jd > 0.0 else float(DALAM.get(modul, 0.5)) + 0.55
	var a := x * Vector3(lx, 0, sisi * j)
	P(id, x * Vector3(lx, ATAS[modul], lz), Vector3(a.x, Rm.ROOMS[id].y, a.z), "meja")


## titik terakhir memuat senjata panjang: rebah di alas; mundur = geser gagang supaya senjata di tengah perabot, tebal = setengah tebal
static func rebah(mundur: float, tebal: float) -> void:
	var m: Array = Rm.MARKERS_NV3[-1]
	m[1] = m[1] + Basis(Vector3.UP, deg_to_rad(m[2])) * Vector3(mundur, 0, 0) + Vector3(0, tebal + 0.002, 0)
	m[3]["rebah"] = true
	m[3]["tebal"] = tebal          # titik ada di tengah tebal; audit tumpuan mengukur dari sisi bawahnya


static func K_di(nama: String, id: String, node: Node3D, modul: String, lx: float, lz: float) -> void:
	var x := node.transform
	var a := x * Vector3(lx, 0, float(DALAM[modul]) + 0.55)
	tanda(nama, id, x * Vector3(lx, ATAS[modul], lz), Vector3(a.x, Rm.ROOMS[id].y, a.z), "meja")


# ---------------------------------------------------------------- dinding
static func muka(id: String, sisi: String, u: float, y: float, jarak := 0.0) -> Vector3:
	var R: Dictionary = Rm.ROOMS[id]
	var p: Vector3 = {"N": Vector3(u, 0, R.z0), "S": Vector3(u, 0, R.z1), "W": Vector3(R.x0, 0, u), "E": Vector3(R.x1, 0, u)}[sisi]
	return p + Vector3(0, float(R.y) + y, 0) + (NRM[sisi] as Vector3) * jarak


## peringatan bila benda dinding selebar w di u bertabrakan dengan rusuk atau bukaan
static func _bebas(id: String, sisi: String, u: float, w: float, y0: float, y1: float, nm: String) -> void:
	var R: Dictionary = Rm.ROOMS[id]
	var lo: float = R.x0 if sisi in ["N", "S"] else R.z0
	var hi: float = R.x1 if sisi in ["N", "S"] else R.z1
	if u - w / 2.0 < lo - 0.01 or u + w / 2.0 > hi + 0.01:
		push_error("nv3: %s %s di %s keluar dinding" % [id, nm, sisi])
	for op in R.open[sisi]:
		if absf(u - float(op.c)) < (w + float(op.w)) / 2.0 + 0.13 and float(op.y0) - float(R.y) < y1 and float(op.y0) + float(op.h) - float(R.y) > y0:
			push_error("nv3: %s %s di %s menutup bukaan" % [id, nm, sisi])
	if hi - lo > 6.0 and float(R.h) >= 3.0 and not R.st.get("noribs", false):
		var p := lo + 2.0
		while p < hi - 1.0:
			var ada := true
			for op in R.open[sisi]:
				if p > float(op.c) - float(op.w) / 2.0 - 0.6 and p < float(op.c) + float(op.w) / 2.0 + 0.6:
					ada = false
			if ada and absf(u - p) < w / 2.0 + 0.15:
				push_error("nv3: %s %s di %s kena rusuk %.1f" % [id, nm, sisi, p])
			p += 4.0


## perabot lantai yang punggungnya merapat ke dinding (6 cm: lis dinding setebal 5 cm)
static func rapat(id: String, modul: String, sisi: String, u: float, celah := 0.06, y := 0.0) -> Node3D:
	return Rm.put(id, modul, muka(id, sisi, u, y, float(DALAM[modul]) + celah), YAW[sisi])


## modul dinding (z 0 = muka dinding)
static func gantung(id: String, modul: String, sisi: String, u: float, y: float, w := 0.5) -> Node3D:
	_bebas(id, sisi, u, w, y - 0.3, y + 0.3, modul)
	return Rm.put(id, modul, muka(id, sisi, u, y, 0.0), YAW[sisi])


static func rak(id: String, sisi: String, u: float, y := 1.12) -> Node3D:
	_bebas(id, sisi, u, 1.24, y - 0.2, y + 0.6, "rak")
	return Rm.put(id, "rak_dinding", muka(id, sisi, u, y, 0.036), YAW[sisi])


## P di papan rak dinding: tingkat 0 atau 1
static func P_rak(id: String, node: Node3D, lx: float, tingkat := 0) -> void:
	var a := node.transform * Vector3(lx, 0, 0.29 + 0.5)
	P(id, node.transform * Vector3(lx, 0.42 * tingkat, 0.15), Vector3(a.x, Rm.ROOMS[id].y, a.z), "meja")


## pelat dudukan 5 cm di dinding (menutup lis warna); titik di mukanya
static func pelat(id: String, sisi: String, u: float, y: float, w: float, h: float, bahan := "metal_dark") -> Vector3:
	_bebas(id, sisi, u, w, y - h / 2.0, y + h / 2.0, "pelat")
	var n: Node3D = Rm.enter(id)
	var g := Kit.node3d(n, "PelatDinding", muka(id, sisi, u, y), Vector3(0, YAW[sisi], 0))
	Kit.box(g, "Pelat", Vector3(0, 0, 0.015), Vector3(w, h, 0.09), Kit.mat(bahan), true)
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			Kit.cyl(g, "Baut", Vector3(sx * (w / 2.0 - 0.035), sy * (h / 2.0 - 0.035), 0.062), 0.012, 0.012, Kit.mat("metal"), false, Vector3(90, 0, 0), 6)
	return muka(id, sisi, u, y, 0.06)


## stasiun/barang dinding di atas pelat
static func K_dinding(nama: String, id: String, sisi: String, u: float, y: float, w: float, h: float, jarak := 0.95) -> void:
	var p := pelat(id, sisi, u, y, w, h)
	var b := p + (NRM[sisi] as Vector3) * jarak
	tanda(nama, id, p, Vector3(b.x, Rm.ROOMS[id].y, b.z), "dinding")


static func P_dinding(id: String, sisi: String, u: float, y := 1.4) -> void:
	K_dinding("P_%s_%d" % [id, _no(N_P, id)], id, sisi, u, y, 0.5, 0.42, 0.85)


static func papan(id: String, sisi: String, u: float, y: float, teks: String, w := 1.4, h := 0.3, col := Color(0.92, 0.95, 1.0), gaya := "") -> void:
	_bebas(id, sisi, u, w, y - h / 2.0, y + h / 2.0, "papan " + teks)
	Kit.sign_plate(Rm.enter(id), teks, muka(id, sisi, u, y, 0.0175), YAW[sisi], w, h, col, "black", 0.0035, gaya)


# ---------------------------------------------------------------- cahaya
static func lampu(id: String, daftar: Array) -> void:
	for l: Array in daftar:
		if l[3] == "mati":
			_mati(id, l[0], l[1], l[2])
		else:
			Rm.lamp(id, l[0], l[1], l[2], l[3])


## lampu padam: rangka sama, kaca gelap, tanpa cahaya
static func _mati(id: String, x: float, z: float, yaw: float) -> void:
	var R: Dictionary = Rm.ROOMS[id]
	var g: Node3D = Kit.inst(R.node, Props.path("lamp_strip"), Vector3(x, float(R.y) + float(R.h), z), Vector3(0, yaw, 0))
	for c in g.get_children():
		if c is Light3D:
			g.remove_child(c)
			c.free()
		elif c is MeshInstance3D and (c as MeshInstance3D).material_override == Kit.mat("lamp_w"):
			(c as MeshInstance3D).material_override = Kit.mat("case")


## lampu dinding: y relatif lantai
static func kurung(id: String, sisi: String, u: float, y: float, merah := false) -> void:
	_bebas(id, sisi, u, 0.24, y - 0.15, y + 0.15, "lampu dinding")
	Rm.cage(id, muka(id, sisi, u, y, 0.05), YAW[sisi], merah)


static func hemat(huruf: String) -> void:
	for id in Rm.ROOMS:
		if not (String(id).begins_with(huruf) or String(id) == "LF" + huruf):
			continue
		for l in (Rm.ROOMS[id].node as Node).find_children("*", "OmniLight3D", true, false):
			var ol := l as OmniLight3D
			var pn := String(ol.get_parent().name)
			if pn.begins_with("lamp_cage"):
				ol.omni_range = minf(ol.omni_range, 3.0)
			elif pn.begins_with("lamp_strip"):
				ol.omni_range = minf(ol.omni_range, 4.2)


# ---------------------------------------------------------------- plafon
## dua pipa bergantungan dan satu rak kabel sejajar sisi panjang. a/b = jarak pipa/rak dari sisi N (ruang melebar) atau W (memanjang)
static func plafon(id: String, a := 0.55, b := -0.5, pipa := "metal", r := 0.07) -> void:
	var R: Dictionary = Rm.ROOMS[id]
	var n: Node3D = Rm.enter(id)
	var lx: bool = R.x1 - R.x0 >= R.z1 - R.z0
	var top: float = float(R.y) + float(R.h)
	var lo: float = (R.x0 if lx else R.z0)
	var hi: float = (R.x1 if lx else R.z1)
	var f := func(u: float, v: float, y: float) -> Vector3:
		var dasar: float = R.z0 if lx else R.x0
		var ujung: float = R.z1 if lx else R.x1
		var vv: float = dasar + v if v >= 0.0 else ujung + v
		return Vector3(u, y, vv) if lx else Vector3(vv, y, u)
	var jalur := [[a, r, pipa], [a + r + 0.13, r * 0.62, "rust"]]
	for j: Array in jalur:
		var y: float = top - 0.09 - float(j[1])
		var u0 := lo - 0.05                              # ruas 5,2 m bertemu di klem: satu mesh sepanjang koridor terkena > 8 lampu
		while u0 < hi:
			var u1 := lo + 3.9 if u0 < lo else u0 + 5.2
			if u1 > hi - 1.3:
				u1 = hi + 0.05
			Kit.pipe(n, "PipaPlafon", f.call(u0, j[0], y), f.call(u1, j[0], y), j[1], Kit.mat(j[2]))
			u0 = u1
	var u := lo + 1.3
	while u < hi - 0.5:
		var c: Vector3 = f.call(u, a + 0.1, top - 0.03)
		Kit.box(n, "GantunganPipa", c + Vector3(0, 0.0, 0), Vector3(0.05, 0.1, 0.42) if lx else Vector3(0.42, 0.1, 0.05), Kit.mat("metal_dark"))
		for j: Array in jalur:
			var y2: float = top - 0.09 - float(j[1])
			Kit.cyl(n, "KlemPipa", f.call(u, j[0], y2), float(j[1]) + 0.016, 0.07, Kit.mat("metal_dark"), false, Vector3(0, 0, 90) if lx else Vector3(90, 0, 0), 16)
		u += 2.6
	for k in int((hi - lo) / 5.0):                        # sambungan berflensa
		Kit.flange(n, f.call(lo + 2.4 + k * 5.0, a, top - 0.09 - r), Vector3.RIGHT if lx else Vector3.BACK, r)
	if b == 0.0:
		return
	var yt := top - 0.24
	Rm.cable_tray(n, f.call(lo + 0.04, b, yt), f.call(hi - 0.04, b, yt), 0.3)
	u = lo + 0.9
	while u < hi - 0.3:
		for s in [-1, 1]:
			Kit.cyl(n, "BatangRak", f.call(u, b, top - 0.11) + (Vector3(0, 0, s * 0.165) if lx else Vector3(s * 0.165, 0, 0)), 0.01, 0.34, Kit.mat("metal"), false, Vector3.ZERO, 6)
		u += 2.4


# ---------------------------------------------------------------- benda bangunan
## sekat tipis (10 cm) dari a ke b sejajar sumbu; kaca > 0 = tinggi bagian padat bawah, sisanya kaca kotor
static func sekat(id: String, a: Vector2, b: Vector2, h: float, bahan := "metal_light", kaca := 0.0) -> void:
	var R: Dictionary = Rm.ROOMS[id]
	var n: Node3D = Rm.enter(id)
	var lx := absf(b.x - a.x) > absf(b.y - a.y)
	var ln := a.distance_to(b)
	var c := (a + b) / 2.0
	var g := Kit.node3d(n, "Sekat", Vector3(c.x, R.y, c.y), Vector3(0, 0.0 if lx else 90.0, 0))
	Kit.begin_body(g, "Col")
	var padat := kaca if kaca > 0.0 else h
	Kit.box(g, "Panel", Vector3(0, padat / 2.0, 0), Vector3(ln, padat, 0.08), Kit.mat(bahan), true)
	Kit.box(g, "KakiSekat", Vector3(0, 0.07, 0), Vector3(ln - 0.02, 0.14, 0.12), Kit.mat("metal_dark"))
	if kaca > 0.0:
		Kit.box(g, "Kaca", Vector3(0, (kaca + h) / 2.0, 0), Vector3(ln - 0.08, h - kaca, 0.02), Kit.mat("glass_dirty"), true)
		Kit.box(g, "RelKaca", Vector3(0, kaca + 0.015, 0), Vector3(ln - 0.03, 0.05, 0.105), Kit.mat("metal_dark"))
	Kit.box(g, "TutupSekat", Vector3(0, h + (0.02 if lx else 0.026), 0), Vector3(ln + 0.02, 0.05, 0.13), Kit.mat("metal_dark"))
	var m := maxi(1, int(ln / 1.3))
	for i in m + 1:
		Kit.box(g, "TiangSekat", Vector3(-ln / 2.0 + 0.04 + (ln - 0.08) * i / m, h / 2.0, 0), Vector3(0.07, h - 0.012, 0.114), Kit.mat("metal_dark"))
	Kit.end_body()


## tirai plastik berbilah dari rel, tanpa kolisi; `renggang` = rentang (0..1) yang tersibak
static func tirai(id: String, a: Vector2, b: Vector2, h := 2.5, sibak := Vector2(2, 2), sampai_plafon := true) -> void:
	var R: Dictionary = Rm.ROOMS[id]
	var n: Node3D = Rm.enter(id)
	var lx := absf(b.x - a.x) > absf(b.y - a.y)
	var ln := a.distance_to(b)
	var c := (a + b) / 2.0
	var g := Kit.node3d(n, "Tirai", Vector3(c.x, R.y, c.y), Vector3(0, 0.0 if lx else 90.0, 0))
	Kit.box(g, "RelTirai", Vector3(0, h + 0.03, 0), Vector3(ln, 0.06, 0.05), Kit.mat("metal"))
	if sampai_plafon:
		var m := maxi(1, int(ln / 1.6))
		for i in m + 1:
			Kit.cyl(g, "BatangTirai", Vector3(-ln / 2.0 + 0.1 + (ln - 0.2) * i / m, (h + 0.05 + float(R.h)) / 2.0, 0), 0.011, float(R.h) - h - 0.03, Kit.mat("metal"), false, Vector3.ZERO, 6)
	var rg := RandomNumberGenerator.new()
	rg.seed = hash([id, a, b])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var jml := int(ln / 0.17)
	for i in jml:
		var t := (i + 0.5) / jml
		var x := -ln / 2.0 + ln * t
		var w := 0.115
		if t > sibak.x and t < sibak.y:                 # bilah tersibak: menumpuk ke tepi
			x = -ln / 2.0 + ln * (sibak.x if t < (sibak.x + sibak.y) / 2.0 else sibak.y) + rg.randf_range(-0.09, 0.09)
			w = 0.05
		if rg.randf() < 0.05:
			continue
		var z0 := 0.012 if i % 2 == 0 else -0.012
		var kec := rg.randf_range(-0.05, 0.05)
		var bawah := rg.randf_range(0.03, 0.12)
		for k in 6:
			var y1 := h - (h - bawah) * k / 6.0
			var y2 := h - (h - bawah) * (k + 1) / 6.0
			var d1 := kec * sin(k / 6.0 * 1.6) + 0.012 * sin(k * 1.7 + i)
			var d2 := kec * sin((k + 1) / 6.0 * 1.6) + 0.012 * sin((k + 1) * 1.7 + i)
			var q := [Vector3(x - w, y1, z0 + d1 - 0.012), Vector3(x + w, y1, z0 + d1 + 0.012), Vector3(x + w, y2, z0 + d2 + 0.012), Vector3(x - w, y2, z0 + d2 - 0.012)]
			for v: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3(0, 0, 1))
				st.add_vertex(q[v])
	var mi := MeshInstance3D.new()
	mi.name = "Bilah"
	mi.mesh = st.commit()
	mi.material_override = Kit.mat("tirai")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Kit._own(mi, g)


## tiang persegi lantai sampai plafon
static func tiang(id: String, x: float, z: float, s := 0.5, bahan := "wall_dark") -> void:
	var R: Dictionary = Rm.ROOMS[id]
	var n: Node3D = Rm.enter(id)
	Kit.box(n, "Tiang", Vector3(x, float(R.y) + float(R.h) / 2.0, z), Vector3(s, R.h, s), Kit.mat(bahan), true)
	for y: float in [0.1, float(R.h) - 0.08]:
		Kit.box(n, "KerahTiang", Vector3(x, float(R.y) + y, z), Vector3(s + 0.1, 0.18, s + 0.1), Kit.mat("metal_dark"))
	Kit.box(n, "PitaTiang", Vector3(x, float(R.y) + 1.12, z), Vector3(s + 0.03, 0.1, s + 0.03), Kit.mat(String(R.st.get("stripe", "stripe_a"))))


## meja kantin rebah pada sisinya, papan menghadap +Z lokal (yaw)
static func meja_rebah(id: String, x: float, z: float, yaw: float, l := 1.8) -> void:
	var R: Dictionary = Rm.ROOMS[id]
	var g := Kit.node3d(Rm.enter(id), "MejaRebah", Vector3(x, R.y, z), Vector3(0, yaw, 0))
	Kit.begin_body(g, "Col")
	Kit.add_box_shape(g, Vector3(0, 0.4, 0), Vector3(l, 0.8, 0.78))
	Kit.end_body()
	Kit.box(g, "Papan", Vector3(0, 0.403, 0.37), Vector3(l, 0.8, 0.032), Kit.mat("metal"))
	Kit.box(g, "Rangka", Vector3(0, 0.403, 0.335), Vector3(l - 0.18, 0.62, 0.05), Kit.mat("metal_dark"))
	for sx in [-l / 2.0 + 0.22, l / 2.0 - 0.22]:
		Kit.box(g, "Kaki", Vector3(sx, 0.403, 0.0), Vector3(0.07, 0.07, 0.68), Kit.mat("metal_light"))
		Kit.box(g, "Tapak", Vector3(sx, 0.403, -0.345), Vector3(0.08, 0.68, 0.045), Kit.mat("metal_light"))
	Kit.cyl(g, "Palang", Vector3(0, 0.403, -0.17), 0.022, l - 0.5, Kit.mat("metal_light"), false, Vector3(0, 0, 90), 10)


## papan kayu pengganjal bersandar pada benda setinggi t di z lokal 0; kaki maju ke +Z
static func papan_kayu(id: String, x: float, z: float, yaw: float, t := 1.0, n_papan := 3) -> void:
	var R: Dictionary = Rm.ROOMS[id]
	var g := Kit.node3d(Rm.enter(id), "PapanGanjal", Vector3(x, R.y, z), Vector3(0, yaw, 0))
	for i in n_papan:
		var a := 24.0 + i * 3.0
		var l := (t + 0.25) / cos(deg_to_rad(a))
		Kit.box(g, "Papan", Vector3(-0.35 + i * 0.32, l * cos(deg_to_rad(a)) / 2.0, 0.03 + l * sin(deg_to_rad(a)) / 2.0), Vector3(0.16, l, 0.032), Kit.mat("wood"), false, Vector3(-a, 0, (i - 1) * 4.0))


## panel mesh datar/melengkung dari segi empat; dipakai lantai cekung dan lereng. q = Array[4 titik searah jarum jam dari atas]
static func jala(parent: Node3D, nm: String, segi: Array, bahan: String, padat := true) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var muka_col := PackedVector3Array()
	for q: Array in segi:
		var nr: Vector3 = ((q[2] as Vector3) - (q[0] as Vector3)).cross((q[1] as Vector3) - (q[0] as Vector3)).normalized()
		for v: int in ([0, 1, 2, 0, 2, 3] if q.size() == 4 else [0, 1, 2]):
			st.set_normal(nr)
			st.set_uv(Vector2((q[v] as Vector3).x, (q[v] as Vector3).z))
			st.add_vertex(q[v])
			muka_col.append(q[v])
	st.index()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = st.commit()
	mi.material_override = Kit.mat(bahan)
	mi.set_meta("gabung", true)
	Kit._own(mi, parent)
	if padat:
		var cs := CollisionShape3D.new()
		var sh := ConcavePolygonShape3D.new()
		sh.set_faces(muka_col)
		cs.shape = sh
		Kit.COL.add_child(cs, true)
		cs.owner = Kit.OWN
	return mi


## kisi pembuangan rata di lantai (dangkal, tanpa kolisi)
static func got(id: String, x0: float, z0: float, x1: float, z1: float) -> void:
	var n: Node3D = Rm.enter(id)
	var y: float = Rm.ROOMS[id].y
	Kit.box(n, "BingkaiGot", Vector3((x0 + x1) / 2.0, y + 0.004, (z0 + z1) / 2.0), Vector3(x1 - x0 + 0.1, 0.012, z1 - z0 + 0.1), Kit.mat("metal_dark"))
	Kit.box(n, "KisiGot", Vector3((x0 + x1) / 2.0, y + 0.009, (z0 + z1) / 2.0), Vector3(x1 - x0, 0.016, z1 - z0), Kit.mat("grate"))


## kabel jatuh, plafon lepas dan panel terkelupas; `hindari` = rentang dinding W/N yang dipakai benda lain
static func cerita(id: String, hindari: Array) -> void:
	var R: Dictionary = Rm.ROOMS[id]
	R["nv2_keep"] = hindari
	Dress.corridor_story(id, R.x1 - R.x0 >= R.z1 - R.z0, hash("v3_" + id))


## sel lift: rangka, pegangan, pintu lipat terbuka, papan muatan, panel tujuan
static func lift(id: String, dek: String) -> void:
	var R: Dictionary = Rm.ROOMS[id]
	var n: Node3D = Rm.enter(id)
	var y: float = R.y
	Rm.floor_patch(id, R.x0 + 0.25, R.z0 + 0.25, R.x1 - 0.25, R.z1 - 0.25, "grate", 0.014)
	Rm.floor_patch(id, R.x0 + 0.02, R.z0 + 0.02, R.x0 + 0.22, R.z1 - 0.02, "hazard", 0.01)
	for s: String in ["N", "S"]:
		var a := muka(id, s, R.x0 + 0.5, 0.95, 0.12)
		var b := muka(id, s, R.x1 - 0.3, 0.95, 0.12)
		Kit.pipe(n, "Pegangan", a, b, 0.022, Kit.mat("yellow"))
		for t in [0.06, 0.5, 0.94]:
			var c := a.lerp(b, t)
			Kit.pipe(n, "KakiPegangan", c, c - (NRM[s] as Vector3) * 0.14, 0.014, Kit.mat("metal"))
	for i in 4:                                          # rusuk rangka vertikal sel lift
		var x := lerpf(R.x0 + 0.35, R.x1 - 0.2, i / 3.0)
		for s: String in ["N", "S"]:
			Kit.box(n, "RangkaLift", muka(id, s, x, 1.95, 0.015), Vector3(0.09, 1.55, 0.09), Kit.mat("metal_dark"))
	K_dinding("K_LIFT_" + id, id, "E", R.z0 + 1.8, 1.35, 0.62, 0.8)
	papan(id, "E", R.z0 + 1.8, 2.35, "LIFT BARANG  •  2.000 KG", 1.7, 0.24, Color(1.0, 0.78, 0.3))
	papan(id, "E", R.z0 + 1.8, 2.05, dek, 1.2, 0.24, Color(0.7, 0.9, 1.0))
	Rm.lamp(id, (R.x0 + R.x1) / 2.0, (R.z0 + R.z1) / 2.0, 90, "warm")
	T("T_" + id, id, R.x0 + 1.9, R.z0 + 1.8, 90.0)


## pipa berwarna dari pelat katup di dinding naik ke plafon
static func pipa_naik(id: String, sisi: String, u: float, y0: float, bahan: String, r := 0.05) -> void:
	var R: Dictionary = Rm.ROOMS[id]
	var n: Node3D = Rm.enter(id)
	var a := muka(id, sisi, u, y0, 0.13)
	var b := muka(id, sisi, u, float(R.h) + 0.05, 0.13)
	Kit.pipe(n, "PipaKatup", a, b, r, Kit.mat(bahan))
	Kit.flange(n, a + Vector3(0, 0.05, 0), Vector3.UP, r)
	for t in [0.3, 0.8]:
		var c := a.lerp(b, t)
		Kit.box(n, "KlemKatup", c - (NRM[sisi] as Vector3) * 0.06, Vector3(0.16, 0.06, 0.16), Kit.mat("metal_dark"))


## modul bebas (jaringan sarang, drum, dan lain-lain) pada koordinat dunia; y relatif lantai
static func taruh(id: String, modul: String, x: float, z: float, yaw := 0.0, y := 0.0) -> Node3D:
	return Rm.put(id, modul, Vector3(x, float(Rm.ROOMS[id].y) + y, z), yaw)


static func sarang(id: String, sisi: String, u: float) -> void:
	Rm.put(id, "sarang_dinding", muka(id, sisi, u, 0.02, 0.0), YAW[sisi])


static func kantong(id: String, x: float, z: float) -> void:
	Rm.put(id, "sarang_kantong", Vector3(x, float(Rm.ROOMS[id].y) + float(Rm.ROOMS[id].h), z), fposmod(x * 77.0, 360.0))


## P bebas: titik dan arah berdiri (lantai) dalam koordinat dunia
static func P_xy(id: String, x: float, y: float, z: float, sx: float, sz: float, pasang := "meja") -> void:
	var f: float = Rm.ROOMS[id].y
	P(id, Vector3(x, f + y, z), Vector3(sx, f, sz), pasang)
