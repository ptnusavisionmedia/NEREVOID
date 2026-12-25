extends RefCounted
## Integrasi peta gabungan NV2 (INT-PETA). Dipanggil dari build_nadir.gd SESUDAH semua dek selesai (dress + manifes), SEBELUM
## LampFix/optimasi/simpan. Menambah hal yang bersifat lintas-dek:
##   * penanda ST_RUANG_<kode> (AABB tiap ruang), ST_TRIG_<pemicu>, ST_CERUK_*/ST_LINDUNG_* (tempat berlindung), ST_PINTU_LAB,
##     ST_K2_B03_TRANSDUSER                         -> data/nv2/titik_int.json
##   * kelompok `sekat` pada MECH pintu/sekat/segel/rel/palka, `Sweep` untuk SEGEL_C02
##   * NavigationLink3D per pintu/sekat/segel/rel (meta `aktif`) + pose bake navmesh (meta `bake`)
##   * kamera pemuat (grup nv2_kamera_muat) di C02
## Semua posisi DUNIA. Tidak mengubah geometri dek (hanya menambah simpul bernama nv2_* / ST_* / NavLink_*).

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Rm = preload("res://tools/nadir_v2/rooms.gd")
const Nm = preload("res://tools/nadir_v2/nv2_mech.gd")

static var NAMA_INT: Array = []         # penanda yang ditambahkan modul ini -> titik_int.json
static var LAPORAN: Array = []


static func _find(nama: String) -> Array:
	for m in Rm.MARKERS_NV2:
		if m[0] == nama:
			return m
	return []


static func _add(nama: String, pos: Vector3, meta: Dictionary) -> void:
	Rm.nv2_marker(nama, pos, meta)
	NAMA_INT.append(nama)


## posisi lantai (stand bila ada, kalau tidak pos) sebuah penanda yang sudah ada
static func _lantai(nama: String) -> Vector3:
	var m := _find(nama)
	if m.is_empty():
		push_error("nv2_int: penanda tidak ada " + nama)
		return Vector3.ZERO
	var meta: Dictionary = m[3]
	if meta.has("stand"):
		return meta["stand"]
	return m[1]


# ================================================================ penanda
static func markers() -> void:
	NAMA_INT.clear()
	LAPORAN.clear()
	# --- ST_RUANG_<kode>: AABB dunia tiap ruang (threat.md §4); pusat lantai sebagai posisi
	for rid in Rm.ROOMS:
		var R: Dictionary = Rm.ROOMS[rid]
		var mn := Vector3(R.x0, R.y, R.z0)
		var mx := Vector3(R.x1, R.y + R.h, R.z1)
		if String(rid) == "C04":
			mn.y = -42.0    # kabin lokal NADIR-2 (19,6 / -40 / 27,6) ikut C04 (aman); tidak ada ruang lain di bawah C04
		_add("ST_RUANG_" + String(rid), Vector3((R.x0 + R.x1) / 2.0, R.y, (R.z0 + R.z1) / 2.0), {"min": mn, "max": mx, "room": String(rid)})
	# --- ST_TRIG_<pemicu>: zona picu ruang (radius dalam meter, bidang XZ; |dy| < 3)
	var trig := [
		["POS_DILEWATI", _lantai("I_A02_POS"), 3.0, "A02"],
		["SIMPANG_DITINGGALKAN", Vector3(-4.5, 0, 10.4), 2.0, "A04"],
		["LORONG_DIMASUKI", _lantai("ST_A05A_MASUK"), 2.0, "A05a"],
		["CERUK_DILEWATI", Vector3(14.0, 0, 6.2), 2.2, "A05a"],
		["BENGKEL_TERLIHAT", _lantai("ST_B01_TINJAU"), 3.0, "B01"],
		["GALERI_AMAN", _lantai("I_B03_GALERI"), 3.0, "B03"],
		["LAB_DILALUI", Vector3(-12.0, -6.0, 14.0), 3.5, "B03"],
		["GUDANG_DIMASUKI", _lantai("I_B05_AMBANG"), 2.5, "B05"],
		["PINTU_BERAT", _find("ST_C03_PINTU_BERAT")[1], 3.0, "C03"],
	]
	for t in trig:
		_add("ST_TRIG_" + String(t[0]), t[1], {"radius": float(t[2]), "room": String(t[3])})
	# --- ST_PINTU_LAB (pintu B02-B03) dan ST_K2_B03_TRANSDUSER (sisi dalam lab, tingkat lantai)
	var L: Dictionary = {}
	for l in Rm.LINKS:
		if String(l.a) == "B02" and String(l.b) == "B03":
			L = l
	if L.is_empty():
		push_error("nv2_int: bukaan B02-B03 tidak ditemukan")
	else:
		_add("ST_PINTU_LAB", Vector3(float(L.gx), float(L.y0), float(L.c)), {"radius": 1.2, "room": "B02"})
	var td := _find("ST_B03_TRANSDUSER")
	_add("ST_K2_B03_TRANSDUSER", td[3]["stand"], {"room": "B03", "stand": td[3]["stand"], "ket": "titik pengalih K-2 di sisi dalam lab (tingkat lantai); jalur Penyelam ke sini tidak boleh melewati ST_PINTU_LAB"})
	# --- tempat berlindung: alias penanda "ceruk" yang sudah ada + beberapa titik baru (awalan dikenali threat.gd)
	var ada := {}
	for m in Rm.MARKERS_NV2.duplicate():
		var n: String = m[0]
		if n.begins_with("ST_") and "CERUK" in n and not n.begins_with("ST_CERUK") and not n.begins_with("ST_C03_LARANG"):
			var meta: Dictionary = (m[3] as Dictionary).duplicate()
			meta["alias_dari"] = n
			var nn := "ST_CERUK_" + n.substr(3)
			_add(nn, m[1], meta)
			ada[nn] = true
	_add("ST_LINDUNG_A03_KONTROL", Vector3(-4.5, 0, 12.8), {"room": "A03", "ket": "terdekat ke sekat kontrol A04 (ruang aman)"})
	_add("ST_LINDUNG_B01_BORDES", _find("ST_B01_JEJAK_MENUNGGU")[1], {"room": "B01", "ket": "dekat bordes AB (jalan keluar)"})
	_add("ST_LINDUNG_B05_AMBANG", _lantai("I_B05_AMBANG"), {"room": "B05", "ket": "ambang ke B04 (ruang kering)"})
	_add("ST_LINDUNG_A05_PANTAU", _lantai("ST_A05_CERUK"), {"room": "A05", "ket": "ceruk pantau A05"})


# ================================================================ manifes tambahan
static func tulis_manifes() -> void:
	var t := {}
	for n in NAMA_INT:
		var m := _find(n)
		var meta: Dictionary = m[3]
		var e := {"pos": _v(m[1])}
		for k in meta:
			var val: Variant = meta[k]
			e[k] = _v(val) if val is Vector3 else val
		t[n] = e
	var f := FileAccess.open(Kit.Paths.data_dir() + "titik_int.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"versi": "2.2", "dek": "INT", "titik": t}, "  "))
	f.close()
	var ids: Array = []
	for e in LAPORAN:
		ids.append(e)
	var f2 := FileAccess.open(Kit.Paths.data_dir() + "nav_int.json", FileAccess.WRITE)
	f2.store_string(JSON.stringify({"versi": "2.2", "tautan": ids}, "  "))
	f2.close()
	print("[nadir] INT: %d penanda tambahan, %d tautan navigasi" % [NAMA_INT.size(), LAPORAN.size()])


static func _v(v: Vector3) -> Array:
	return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]


# ================================================================ MECH: grup sekat, Sweep SEGEL
const SEKAT_ID := ["SEKAT_A03A", "SEKAT_KONTROL", "SEKAT_LAB", "PINTU_A04_TIMUR", "PINTU_LAB", "PINTU_B04", "PINTU_GUDANG", "PINTU_BC",
	"SEGEL_C02", "REL_C03", "PALKA_C04", "PINTU_C05", "PINTU_SERVIS_C03", "KISI_A03R", "BRANKAS"]


static func _akar(n: Node) -> Node:
	var p := n
	while p.get_parent() != null:
		p = p.get_parent()
	return p


static func _mechs(roots: Dictionary) -> Dictionary:
	var out := {}
	for d in roots:
		for m in (roots[d] as Node).find_children("MECH_*", "Node3D", true, false):
			out[String(m.name).substr(5)] = m
	return out


static func mech_post(roots: Dictionary) -> void:
	var ms := _mechs(roots)
	for id in SEKAT_ID:
		if not ms.has(id):
			continue
		var m: Node3D = ms[id]
		m.add_to_group("sekat", true)
		m.set_meta("pintu", true)
		for b in m.find_children("*", "StaticBody3D", true, false):
			b.add_to_group("sekat", true)
			b.set_meta("pintu", true)
	# SEGEL_C02: runtime mencari simpul bernama persis "Sweep": satu volume yang meliputi kedua daun (barat dan timur)
	if ms.has("SEGEL_C02") and (ms["SEGEL_C02"] as Node).get_node_or_null("Sweep") == null:
		var m2: Node3D = ms["SEGEL_C02"]
		var sb: Node3D = m2.get_node("Sweep_barat")
		var st_: Node3D = m2.get_node("Sweep_timur")
		var bs: Vector3 = ((sb.get_node("Bentuk") as CollisionShape3D).shape as BoxShape3D).size
		var ts: Vector3 = ((st_.get_node("Bentuk") as CollisionShape3D).shape as BoxShape3D).size
		var lo := Vector3(minf(sb.position.x - bs.x / 2.0, st_.position.x - ts.x / 2.0), minf(sb.position.y - bs.y / 2.0, st_.position.y - ts.y / 2.0), minf(sb.position.z - bs.z / 2.0, st_.position.z - ts.z / 2.0))
		var hi := Vector3(maxf(sb.position.x + bs.x / 2.0, st_.position.x + ts.x / 2.0), maxf(sb.position.y + bs.y / 2.0, st_.position.y + ts.y / 2.0), maxf(sb.position.z + bs.z / 2.0, st_.position.z + ts.z / 2.0))
		# Sweep gabungan hanya untuk deteksi "ada isi di salah satu daun": dua bentuk dalam satu Area3D
		var a := Area3D.new()
		a.name = "Sweep"
		a.collision_layer = 0
		a.collision_mask = 1
		a.monitorable = false
		m2.add_child(a, true)
		a.owner = _akar(m2)
		for src in [sb, st_]:
			var cs := CollisionShape3D.new()
			cs.name = "Bentuk_" + String(src.name).substr(6)
			var bx := BoxShape3D.new()
			bx.size = ((src.get_node("Bentuk") as CollisionShape3D).shape as BoxShape3D).size
			cs.shape = bx
			cs.position = (src as Node3D).position
			a.add_child(cs, true)
			cs.owner = _akar(m2)
		a.set_meta("keterangan", "gabungan Sweep_barat + Sweep_timur (daun C01-C02 dan C02-C03); kosong = segel boleh bergerak")
		LAPORAN.append({"sweep": "SEGEL_C02", "lo": _v(lo), "hi": _v(hi)})


# ================================================================ kamera pemuat
static func kamera(station: Node3D) -> void:
	var m := _find("I_C02_KAMERA")
	if m.is_empty():
		push_error("nv2_int: I_C02_KAMERA tidak ada")
		return
	var meta: Dictionary = m[3]
	var cam := Camera3D.new()
	cam.name = "KameraMuat_C02"
	cam.current = false
	cam.fov = 70.0
	var p: Vector3 = m[1]
	cam.position = p
	var look: Vector3 = meta["look"]
	if not p.is_equal_approx(look):
		cam.look_at_from_position(p, look, Vector3.UP)
	cam.set_meta("room", "C02")
	cam.set_meta("ket", "kamera pemuat J15 pada kaca C02 (grup nv2_kamera_muat; ikut dihitung 'terlihat' oleh ancaman)")
	station.add_child(cam, true)
	cam.owner = station
	cam.add_to_group("nv2_kamera_muat", true)


# ================================================================ navigasi: tautan pintu/sekat/segel/rel + pose bake
## [id MECH, daftar keadaan yang MEMBLOKIR (pose bake), daftar keadaan yang MENYAMBUNG (link aktif)]
const NAV := [
	["SEKAT_A03A", ["tertutup"], ["terbuka"]],
	["SEKAT_KONTROL", ["tertutup"], ["terbuka"]],
	["PINTU_A04_TIMUR", ["terkunci"], ["terbuka"]],
	["PINTU_LAB", ["tertutup"], ["terbuka"]],
	["PINTU_B04", ["tertutup"], ["terbuka"]],
	["PINTU_GUDANG", ["tertutup"], ["terbuka"]],
	["PINTU_BC", ["tertutup"], ["terbuka"]],
	["SEGEL_C02", ["tertutup"], ["terbuka"]],
	["PALKA_C04", ["tertutup"], ["terbuka"], [1], 1.9],  # C04 = sektor aman: Penghantam tidak ke sana; ujung 1,9 m: sisi C04 dekat tanjakan kabin punya pulau poligon kecil
	["PINTU_C05", ["tertutup"], ["melengkung", "terbuka"]],
	["PINTU_SERVIS_C03", ["terkunci"], ["terbuka"]],
	["REL_C03", ["maju"], ["awal"]],
]
const JARAK_UJUNG := 1.2          # ujung tautan dari muka daun (m): di dalam navmesh r 0,4 maupun r 0,8
const JARAK_TAUTAN := 2.2         # jarak antar tautan sepanjang daun panjang (m)
const MAKS_PANJANG_DAUN := 9.0


## world transform sebuah simpul di dalam pohon pembangunan (belum di scene tree): akumulasi transform induk
static func xf_dunia(n: Node) -> Transform3D:
	var x := Transform3D.IDENTITY
	var p := n
	while p != null:
		if p is Node3D:
			x = (p as Node3D).transform * x
		p = p.get_parent()
	return x


## kumpulan AABB dunia kolisi (kotak) di bawah satu simpul S_<keadaan>
static func _kotak_kolisi(s: Node) -> Array:
	var out: Array = []
	for cs in s.find_children("*", "CollisionShape3D", true, false):
		var sh: Shape3D = (cs as CollisionShape3D).shape
		if not (sh is BoxShape3D):
			continue
		var xf := xf_dunia(cs)
		var sz: Vector3 = (sh as BoxShape3D).size
		var lo := Vector3(INF, INF, INF)
		var hi := Vector3(-INF, -INF, -INF)
		for i in 8:
			var c := Vector3(sz.x * (0.5 if i & 1 else -0.5), sz.y * (0.5 if i & 2 else -0.5), sz.z * (0.5 if i & 4 else -0.5))
			var w := xf * c
			lo = lo.min(w)
			hi = hi.max(w)
		out.append(AABB(lo, hi - lo))
	return out


## kelompokkan kotak yang bersentuhan (celah < 0,3 m) menjadi satu daun
static func _daun(kotak: Array) -> Array:
	var grup: Array = []
	for b in kotak:
		var gabung: Array = []
		for g in grup:
			if (g as AABB).grow(0.3).intersects(b):
				gabung.append(g)
		var merged: AABB = b
		for g in gabung:
			merged = merged.merge(g)
			grup.erase(g)
		grup.append(merged)
	# buang pecahan kecil (tiang, engsel): tinggi < 1,0 m atau panjang horizontal < 0,6 m
	var out: Array = []
	for g in grup:
		var a: AABB = g
		if a.size.y < 1.0 or maxf(a.size.x, a.size.z) < 0.6 or maxf(a.size.x, a.size.z) > MAKS_PANJANG_DAUN:
			continue
		out.append(a)
	return out


static func _tautan(m: Node3D, id: String, idx: int, a_w: Vector3, b_w: Vector3, aktif: Array, default: String, daun := AABB(), layers_pakai := [1, 2]) -> void:
	# satu tautan per layer: tautan ber-layer gabungan hanya terikat ke poligon TERDEKAT (jaring biasa), sehingga
	# agen berat (jaring terpisah, layer 2) tidak dapat memakainya. Layer 1 = agen biasa (r 0,4); layer 2 = Penghantam.
	for ly in layers_pakai:
		_tautan_layer(m, id, "NavLink_%d%s" % [idx, "" if ly == 1 else "_berat"], a_w, b_w, aktif, default, daun, ly)


static func _tautan_layer(m: Node3D, id: String, nama: String, a_w: Vector3, b_w: Vector3, aktif: Array, default: String, daun: AABB, ly: int) -> void:
	var l := NavigationLink3D.new()
	l.name = nama
	l.bidirectional = true
	l.navigation_layers = ly
	l.enter_cost = 0.0
	l.travel_cost = 1.0
	var inv := xf_dunia(m).affine_inverse()
	l.start_position = inv * a_w
	l.end_position = inv * b_w
	l.enabled = default in aktif
	l.set_meta("aktif", PackedStringArray(aktif))
	l.set_meta("mech", id)
	l.set_meta("daun_pos", daun.position)      # AABB dunia daun pemblokir (dipakai uji_nav_pintu.gd)
	l.set_meta("daun_size", daun.size)
	m.add_child(l, true)
	l.owner = _akar(m)
	LAPORAN.append({"mech": id, "nama": l.name, "layer": ly, "a": _v(a_w), "b": _v(b_w), "aktif": aktif})


static func navigasi(roots: Dictionary) -> void:
	var ms := _mechs(roots)
	for e in NAV:
		var id: String = e[0]
		if not ms.has(id):
			push_error("nv2_int.navigasi: MECH tidak ada " + id)
			continue
		var m: Node3D = ms[id]
		var blok: Array = e[1]
		var aktif: Array = e[2]
		var layers_pakai: Array = e[3] if e.size() > 3 else [1, 2]
		var jarak_ujung: float = float(e[4]) if e.size() > 4 else JARAK_UJUNG
		var default := String(m.get_meta("default", ""))
		# pose bake: keadaan pemblokir saja yang aktif saat navmesh dibake
		m.set_meta("bake", PackedStringArray(blok))
		var kotak: Array = []
		for st in blok:
			var s: Node = m.get_node_or_null("S_" + String(st))
			if s != null:
				kotak += _kotak_kolisi(s)
		var daun := _daun(kotak)
		if daun.is_empty():
			push_error("nv2_int.navigasi: %s tanpa daun pemblokir (keadaan %s)" % [id, str(blok)])
			continue
		var idx := 0
		for a in daun:
			var bb: AABB = a
			var tipis_x: bool = bb.size.x < bb.size.z
			var n := Vector3(1, 0, 0) if tipis_x else Vector3(0, 0, 1)
			var panjang: float = bb.size.z if tipis_x else bb.size.x
			var c := bb.get_center()
			var half_t: float = (bb.size.x if tipis_x else bb.size.z) / 2.0
			var cnt := clampi(int(ceil(panjang / JARAK_TAUTAN)), 1, 5)
			var along := Vector3(0, 0, 1) if tipis_x else Vector3(1, 0, 0)
			for i in cnt:
				var off := (float(i) + 0.5) / cnt - 0.5
				var p := c + along * (panjang * off)
				p.y = bb.position.y + 0.02
				idx += 1
				_tautan(m, id, idx, p - n * (half_t + jarak_ujung), p + n * (half_t + jarak_ujung), aktif, default, bb, layers_pakai)
	# MECH lain yang bermeta bake lama (deck A/B: "terbuka") dihapus supaya pose bake hanya dari tabel NAV
	for id in ms:
		var found := false
		for e in NAV:
			if e[0] == id:
				found = true
		if not found and (ms[id] as Node).has_meta("bake"):
			(ms[id] as Node).remove_meta("bake")
