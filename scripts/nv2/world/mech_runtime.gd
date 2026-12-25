extends Node
## Runtime mekanisme dunia NV2 (pekerja WORLD).
## Membaca semua simpul `MECH_<ID>` pada peta (anak `S_<keadaan>`, `Sweep`, meta states/default/room), menampakkan satu
## `S_*` dan mematikan kolisi lainnya, menggerakkan bagian bergerak antar-pose (Tween), memeriksa `Sweep` kosong sebelum
## menutup/menggerakkan, mengatur air/uap, navigasi per kondisi (0-4) dan penyesuaian per mekanisme.
## Status SAH tetap milik sesi (NV2Session). Dunia hanya menampilkannya dan melaporkan hasil fisik (set_mesin, rel_tiba,
## rel_gagal, ambang_bebas, rel_terhalang) setelah benda benar-benar tiba.

signal terhalang(id: String)
signal tiba(id: String, keadaan: String)

const NAV_PATH := "res://data/nav_v2/nadir_v2_nav_%d.res"
var nav_path: String = NAV_PATH             # kampanye V3 memakai jaring petanya sendiri
var jejak_tambahan: Callable = Callable()   # dunia V3: jejak pintu terkunci yang memutus jalur
const NavBerat := preload("res://scripts/nv2/world/nav_berat.gd")
const MASK_TUBUH := 4 | 8 | 16        # makhluk, pemain, benda lepas
const T_KURAS := 12.0                 # = NV2Session.T_KURAS
const T_SURUT := 10.0                 # = NV2Session.T_SURUT

## Durasi gerak (detik, sebelum skala_waktu). REL_C03 sengaja < NV2Session.T_REL (3,0) agar fisik tiba lebih dulu.
const DURASI := {"REL_C03": 2.6, "AIR_C01": 2.5, "PALKA_C04": 1.6, "SEGEL_C02": 1.4, "SEKAT_LAB": 1.2}
const DURASI_BAWAAN := 0.8
const ANIMASI_ID := ["SEKAT_A03A", "SEKAT_KONTROL", "SEKAT_LAB", "PINTU_A04_TIMUR", "PINTU_LAB", "PINTU_B04", "PINTU_GUDANG",
	"PINTU_BC", "REL_C03", "SEGEL_C02", "PALKA_C04", "AIR_C01", "PINTU_C05", "KISI_A03R", "PINTU_SERVIS_C03"]
## Sekat yang tidak boleh menutup/berputar bila Sweep terisi (revisi sesi dibatalkan lewat set_mesin).
const SEKAT_DIJAGA := ["SEKAT_A03A", "SEKAT_KONTROL", "SEKAT_LAB"]
const ALIAS := {
	"terkunci": ["tertutup", "tersegel"], "tertutup": ["terkunci", "tersegel"], "dibuka": ["terbuka"], "terbuka": ["dibuka", "lepas"],
	"on": ["hidup"], "off": ["mati"], "kosong": ["belum"], "tersegel": ["tertutup"],
}
## penghalang interaksi: titik -> id mekanisme yang Sweep-nya harus kosong (aksi "buka" tak pernah dihalangi)
const TITIK_SWEEP := {"A03_SEKAT": "SEKAT_A03A", "A03_SEKAT_JAUH": "SEKAT_A03A", "A04_SEKAT": "SEKAT_KONTROL", "B03_SEKAT": "SEKAT_LAB", "C03_REL": "REL_C03",
	"C02_SEGEL": "SEGEL_C02"}

var sesi: Node = null
var akar: Node3D = null
var pemain: Node3D = null
var hud: Node = null
var mech: Dictionary = {}                 # id -> rekaman
var nav_region: NavigationRegion3D = null
var nav_override: NavigationMesh = null   # uji: navmesh pengganti untuk semua kondisi
var kondisi_nav: int = -1
var nav_dasar: NavigationMesh = null      # navmesh kondisi aktif sebelum dipotong penghalang
var nav_terpotong: int = 0               # jumlah poligon yang dibuang oleh penghalang tertutup
var nav_dilewati_besar: int = 0          # poligon besar yang sengaja tidak dipotong (peringatan)
var nav_kotor: bool = false
var nav_berat: Dictionary = {}              # peta navigasi kedua (agen berat/Penghantam), lihat nav_berat.gd
const NAV_LUAS_MAKS := 12.0              # m2: poligon lebih besar tidak dipotong utuh (bisa memutus lantai di sekitarnya)
var skala_waktu: float = 1.0              # uji: <1 mempercepat gerak dan jam pompa
var peringatan: Array[String] = []
var log_fisik: Array = []                 # {id, keadaan, t}: laporan fisik ke sesi (bukti uji)
var lip_aman: Vector3 = Vector3.INF
var uap_menit: float = 0.0
var _pt: float = 0.0                      # jam menguras
var _ps: float = 0.0                      # jam surut
var _sensor_garis_terkirim: bool = false
var _cek_c02: float = 0.0
var _lip_t: float = 0.0
var _rel_jalan: bool = false
var _terhubung: bool = false
var _tidak_ditandai: Dictionary = {}


# ================================================================== persiapan
func siapkan(sesi_: Node, akar_: Node3D, pemain_: Node3D = null, hud_: Node = null) -> void:
	sesi = sesi_
	akar = akar_
	pemain = pemain_
	hud = hud_
	if nav_region == null:
		nav_region = NavigationRegion3D.new()
		nav_region.name = "NavDunia"
		add_child(nav_region)
	_kumpulkan()
	if sesi != null:
		sesi.otomatis_mesin = false     # dunia memegang jam pompa dan melaporkan air setelah fisik tiba
		if not _terhubung:
			_terhubung = true
			sesi.mesin_berubah.connect(func(_i: String, _k: String) -> void: segarkan(true))
			sesi.barang_berubah.connect(func(_n: String, _l: String) -> void: segarkan(true))
			sesi.jurnal_bertambah.connect(func(_i: String) -> void: segarkan(true))
			sesi.kondisi_berubah.connect(func(k: int) -> void:
				terapkan_kondisi(k)
				segarkan(true))
			sesi.dimuat.connect(func(_i: Dictionary) -> void: bangun_ulang())
	bangun_ulang()


func _kumpulkan() -> void:
	mech.clear()
	if akar == null:
		return
	for n in akar.find_children("MECH_*", "Node3D", true, false):
		var nm: String = String(n.name)
		var id: String = nm.substr(5)
		if mech.has(id):
			peringatan.append("MECH ganda: " + id)
			continue
		var rec: Dictionary = {"id": id, "node": n, "states": [], "default": "", "room": str(n.get_meta("room", "")), "sweep": null,
			"bagian": {}, "pose": {}, "sibuk": null, "target": "", "aktif": "", "lokal": false, "tween": null, "navlink": [], "navblock": {}}
		var states: Array = []
		for c in n.get_children():
			var cn: String = String(c.name)
			if cn.begins_with("S_") and c is Node3D:
				var st: String = cn.substr(2)
				(rec["bagian"] as Dictionary)[st] = c
				(rec["pose"] as Dictionary)[st] = (c as Node3D).transform
				states.append(st)
				_simpan_kolisi(c)
			elif (cn == "Sweep" or cn.begins_with("Sweep_")) and c is Area3D:
				# satu atau beberapa volume sapuan (mis. SEGEL_C02: Sweep_barat dan Sweep_timur); semuanya harus kosong
				if rec["sweep"] == null:
					rec["sweep"] = c
				if not rec.has("sweeps"):
					rec["sweeps"] = []
				(rec["sweeps"] as Array).append(c)
			elif cn.begins_with("NavBlock_"):
				(rec["navblock"] as Dictionary)[cn.substr(9)] = c
			elif c is NavigationLink3D:
				(rec["navlink"] as Array).append(c)
		var meta_st: Variant = n.get_meta("states", null)
		if meta_st is Array or meta_st is PackedStringArray:
			var ms: Array = []
			for s in meta_st:
				ms.append(str(s))
			rec["states"] = ms
			for s in ms:
				if not (rec["bagian"] as Dictionary).has(s):
					peringatan.append("%s: keadaan '%s' tanpa S_%s" % [id, s, s])
		else:
			rec["states"] = states
		rec["default"] = str(n.get_meta("default", (rec["states"] as Array)[0] if (rec["states"] as Array).size() > 0 else ""))
		mech[id] = rec


func _simpan_kolisi(n: Node) -> void:
	var daftar: Array = []
	if n is CollisionObject3D:
		daftar.append(n)
	for c in n.find_children("*", "CollisionObject3D", true, false):
		daftar.append(c)
	for c in daftar:
		var co: CollisionObject3D = c
		if not co.has_meta("_lay0"):
			co.set_meta("_lay0", co.collision_layer)
			co.set_meta("_mask0", co.collision_mask)


func _kolisi(n: Node, aktif: bool) -> void:
	var daftar: Array = []
	if n is CollisionObject3D:
		daftar.append(n)
	for c in n.find_children("*", "CollisionObject3D", true, false):
		daftar.append(c)
	for c in daftar:
		var co: CollisionObject3D = c
		co.collision_layer = int(co.get_meta("_lay0", co.collision_layer)) if aktif else 0
		co.collision_mask = int(co.get_meta("_mask0", co.collision_mask)) if aktif else 0


# ================================================================== keadaan sesi -> keadaan peta
func keadaan_sesi(id: String) -> String:
	## keadaan SAH menurut sesi untuk mekanisme peta `id` ("" bila sesi tak punya pendapat)
	if sesi == null:
		return ""
	var dm: Dictionary = sesi.daftar_mesin()
	if dm.has(id):
		return str(dm[id])
	var S: Dictionary = sesi.S
	var b: Dictionary = S["barang"]
	match id:
		"DUDUKAN_MODUL": return "terisi" if str(b["modul"]) == "B01_rak" else "kosong"
		"DUDUKAN_RODA": return "terisi" if str(b["roda"]) == "B01_rak" else "kosong"
		"DUDUKAN_KARTU": return "terisi" if str(b["kartu"]) == "B03_klip" else "kosong"
		"DUDUKAN_KOPER": return "terisi" if str(b["koper"]) == "B04_dudukan" else "kosong"
		"DUDUKAN_AKTUATOR": return "terisi" if str(b["aktuator"]) == "B05_dudukan" else "kosong"
		"SOKET_B02": return "terpasang" if str(b["modul"]) == "B02_soket" else "kosong"
		"DUDUKAN_AKTUATOR_C03": return "terpasang" if str(b["aktuator"]) == "C03_soket" else "kosong"
		"RODA_POROS":
			var r: String = str(dm.get("RODA_C01", "kosong"))
			return r
		"SAKELAR_K2": return "hidup" if "J04" in (S["jurnal"] as Array) else "mati"
		"PANEL_B02":
			if bool(S["daya_dialirkan"]):
				return "teralir"
			return "siap" if str(b["modul"]) == "B02_soket" else "padam"
		"PEREKAM_MOTOR": return "tersalin" if "J06" in (S["jurnal"] as Array) else "belum"
		"PEREKAM_KACA": return "tersalin" if "J08" in (S["jurnal"] as Array) else "belum"
		"PEREKAM_TANGKI":
			if "J07" in (S["jurnal"] as Array):
				return "tersalin"
			return "terbuka" if bool(S["tangki_terbuka"]) else "tertutup"
		"LAMPU_KERJA_B03": return "hidup" if bool((S["daya"] as Dictionary).get("lampu", false)) else "mati"
		"PEMBACA_KARTU": return "dikenali" if bool(S["kartu_verif"]) else "menunggu"
		"JAM_B04": return str(S["jam"])
		"BRANKAS": return "terbuka" if bool(S["ekspor"]) else "tertutup"
		"KUNCI_KOPER": return "terlepas" if bool(S["ekspor"]) else "terkunci"
		"PELEPAS_ATAS": return "terbuka" if str(S["pelepas"]) == "atas" else "terkunci"
		"PELEPAS_BAWAH": return "lepas" if str(S["pelepas"]) == "bawah" else "tertahan"
		"INDIKATOR_C01":
			var t: String = str(S["tahap_pompa"])
			if t in ["tekanan_lepas", "kering"]:
				return "nol" if int(S["tekanan"]) == 0 else "lepas"
			if t in ["garis_putih"]:
				return "tertahan"
			return "awal"
		"PINTU_SERVIS_C03": return "terbuka"
		"BAK_C03": return "kosong"
		"PEMUKUL_K2_B01": return "diam"
		"KISI_A03R": return "tertutup"
	return ""


## Cocokkan keadaan sesi ke keadaan yang dimiliki mekanisme peta (alias bila perlu); "" bila tak cocok.
func _cocok(rec: Dictionary, s: String) -> String:
	var st: Array = rec["states"]
	if s in st:
		return s
	for a in ALIAS.get(s, []):
		if a in st:
			return a
	return ""


func diinginkan(rec: Dictionary) -> String:
	var s: String = keadaan_sesi(str(rec["id"]))
	if s == "":
		return str(rec["default"])
	var c: String = _cocok(rec, s)
	if c == "":
		var kunci: String = "%s=%s" % [rec["id"], s]
		if not _tidak_ditandai.has(kunci):
			_tidak_ditandai[kunci] = true
			peringatan.append("keadaan sesi tak punya padanan di peta: " + kunci)
		return str(rec["default"])
	return c


# ================================================================== tampil dan gerak
func tampil(rec: Dictionary, state: String) -> void:
	## seketika: tepat satu S_* tampak, kolisi lainnya mati
	var tw: Variant = rec["tween"]
	if tw is Tween and (tw as Tween).is_valid():
		(tw as Tween).kill()
	rec["tween"] = null
	rec["lokal"] = false
	var bag: Dictionary = rec["bagian"]
	for st in bag.keys():
		var n: Node3D = bag[st]
		var on: bool = (st == state)
		n.visible = on
		n.transform = (rec["pose"] as Dictionary)[st]
		_kolisi(n, on)
	rec["target"] = state
	rec["aktif"] = state
	_navigasi_mech(rec, state)
	if not (rec["navblock"] as Dictionary).is_empty():
		nav_kotor = true


func _navigasi_mech(rec: Dictionary, state: String) -> void:
	var kosong_buka: Array = ["terbuka", "dibuka", "bebas", "lepas", "maju", "melengkung"]
	for l in rec["navlink"]:
		var link: NavigationLink3D = l
		var aktif: Variant = link.get_meta("aktif", null)
		if aktif is Array or aktif is PackedStringArray:
			link.enabled = state in aktif
		else:
			link.enabled = state in kosong_buka
	NavBerat.sinkron(nav_berat)
	var nb: Dictionary = rec["navblock"]
	for st in nb.keys():
		var n: Node = nb[st]
		var on: bool = (st == state)
		if n is NavigationLink3D:
			(n as NavigationLink3D).enabled = on
		elif n is NavigationRegion3D:
			(n as NavigationRegion3D).enabled = on
		elif n is NavigationObstacle3D:
			(n as NavigationObstacle3D).avoidance_enabled = on
			(n as NavigationObstacle3D).radius = (n as NavigationObstacle3D).radius


func peta_berat_rid() -> RID:
	return nav_berat["map"] if not nav_berat.is_empty() else RID()


func _exit_tree() -> void:
	NavBerat.bebaskan(nav_berat)
	nav_berat = {}


func durasi_untuk(id: String) -> float:
	return float(DURASI.get(id, DURASI_BAWAAN)) * skala_waktu


func _bergerak(rec: Dictionary) -> bool:
	return str(rec["id"]) in ANIMASI_ID or rec["sweep"] != null


## Pindah ke `state`. Bagian bergerak dianimasikan (S_lama bergerak ke pose S_baru) lalu diganti. `selesai` dipanggil saat tiba.
func ke(rec: Dictionary, state: String, animasi: bool = true, selesai: Callable = Callable()) -> void:
	if state == str(rec["target"]) and not bool(rec["lokal"]):
		if selesai.is_valid():
			selesai.call()
		return
	var bag: Dictionary = rec["bagian"]
	if not bag.has(state):
		tampil(rec, state)
		return
	if not animasi or not _bergerak(rec) or not bag.has(str(rec["aktif"])) or not is_inside_tree():
		tampil(rec, state)
		tiba.emit(str(rec["id"]), state)
		if selesai.is_valid():
			selesai.call()
		return
	var tw: Variant = rec["tween"]
	if tw is Tween and (tw as Tween).is_valid():
		(tw as Tween).kill()
	var lama: String = str(rec["aktif"])
	for st in bag.keys():          # hanya bagian lama yang tampak selama bergerak
		if st != lama:
			(bag[st] as Node3D).visible = false
			_kolisi(bag[st], false)
	var nl: Node3D = bag[lama]
	nl.visible = true
	_kolisi(nl, true)
	rec["target"] = state
	rec["lokal"] = true
	var t: Tween = create_tween()
	rec["tween"] = t
	var dur: float = maxf(0.01, durasi_untuk(str(rec["id"])))
	t.tween_property(nl, "transform", (rec["pose"] as Dictionary)[state], dur)
	t.tween_callback(func() -> void:
		rec["tween"] = null
		tampil(rec, state)
		tiba.emit(str(rec["id"]), state)
		if selesai.is_valid():
			selesai.call())


## Samakan dunia dengan sesi. animasi=false: seketika (muat).
func segarkan(animasi: bool = true) -> void:
	if sesi == null:
		return
	for id in mech.keys():
		var rec: Dictionary = mech[id]
		if bool(rec["lokal"]) and rec["sibuk"] != null:
			continue            # gerak lokal (rel/air) sedang dilaporkan sendiri
		var ingin: String = diinginkan(rec)
		if ingin == str(rec["target"]) and not bool(rec["lokal"]):
			continue
		if ingin == str(rec["target"]) and bool(rec["lokal"]):
			continue
		# sekat yang akan berubah dengan Sweep terisi: batalkan revisi sesi, jangan memindahkan benda
		if id in SEKAT_DIJAGA and animasi and not sweep_kosong(id) and str(rec["aktif"]) != "":
			_batalkan_sekat(rec)
			continue
		ke(rec, ingin, animasi)
	_sinkron_bendera()


func _batalkan_sekat(rec: Dictionary) -> void:
	var id: String = str(rec["id"])
	var lama: String = str(rec["target"])
	terhalang.emit(id)
	if hud != null and is_instance_valid(hud) and hud.has_method("ambang_terhalang"):
		hud.ambang_terhalang()
	if sesi != null and sesi.has_method("set_mesin"):
		sesi.set_mesin(id, lama)
	log_fisik.append({"id": id, "keadaan": "terhalang", "t": Time.get_ticks_msec()})


func bangun_ulang() -> void:
	## muat: semua mekanisme, navigasi, jam pompa dibangun dari status sesi (tanpa animasi)
	for id in mech.keys():
		var rec: Dictionary = mech[id]
		rec["sibuk"] = null
		tampil(rec, diinginkan(rec))
	_rel_jalan = false
	var air: int = int(sesi.S["air"]) if sesi != null else 3
	_pt = 0.0 if air >= 3 else T_KURAS * 0.5 * skala_waktu
	_ps = 0.0
	_sensor_garis_terkirim = false
	_cek_c02 = 0.0
	terapkan_kondisi(int(sesi.kondisi) if sesi != null else 4)
	_sinkron_bendera()


# ================================================================== kondisi dan navigasi
func terapkan_kondisi(k: int) -> void:
	k = clampi(k, 0, 4)
	if akar != null and akar.get("kondisi") != null:
		akar.set("kondisi", k)
	if nav_override != null:
		nav_dasar = nav_override
	elif k != kondisi_nav or nav_dasar == null:
		var nm: Resource = load(nav_path % k) if ResourceLoader.exists(nav_path % k) else null
		if nm is NavigationMesh:
			nav_dasar = nm
		else:
			peringatan.append("navmesh kondisi %d tidak ada" % k)
	kondisi_nav = k
	# sel peta harus sama dengan sel bake jaring (INT-PETA P2): ketidakcocokan menimbulkan galat penggabungan tepi
	if nav_dasar != null and nav_region != null and nav_region.is_inside_tree():
		var peta_id: RID = nav_region.get_world_3d().navigation_map
		NavigationServer3D.map_set_cell_size(peta_id, nav_dasar.cell_size)
		NavigationServer3D.map_set_cell_height(peta_id, nav_dasar.cell_height)
	if nav_override == null and akar != null:
		if nav_berat.is_empty():
			nav_berat = NavBerat.buat(akar, k, nav_path)
		else:
			NavBerat.ganti_kondisi(nav_berat, k)
	susun_navigasi()


## Navmesh kondisi (baked dengan pintu terbuka) dikurangi penghalang `NavBlock_<keadaan>` yang aktif: poligon yang berpotongan
## dengan jejak penghalang (dan cukup kecil) dibuang, sehingga pintu/sekat tertutup memutus jalur AI. NavigationLink dan
## NavigationRegion pada MECH diatur terpisah (lihat _navigasi_mech).
func susun_navigasi() -> void:
	nav_kotor = false
	if nav_dasar == null or nav_region == null:
		return
	var jejak: Array = []
	for id in mech.keys():
		var rec: Dictionary = mech[id]
		var nb: Dictionary = rec["navblock"]
		var st: String = str(rec["target"])
		if bool(rec["lokal"]) and str(rec["id"]) == "REL_C03":
			pass
		for key in nb.keys():
			if key != st and not (str(key).begins_with(st + "_")):
				continue
			var ob: Node = nb[key]
			if ob is NavigationObstacle3D and (ob as NavigationObstacle3D).vertices.size() >= 3:
				var o: NavigationObstacle3D = ob
				var tf: Transform3D = o.global_transform
				var poli := PackedVector2Array()
				for v in o.vertices:
					var w: Vector3 = tf * v
					poli.append(Vector2(w.x, w.z))
				jejak.append({"poli": poli, "y0": tf.origin.y - 0.5, "y1": tf.origin.y + maxf(o.height, 1.0)})
	if jejak_tambahan.is_valid():
		jejak.append_array(jejak_tambahan.call())
	nav_terpotong = 0
	nav_dilewati_besar = 0
	if jejak.is_empty():
		nav_region.navigation_mesh = nav_dasar
		return
	var nm: NavigationMesh = nav_dasar.duplicate()
	var verts: PackedVector3Array = nav_dasar.get_vertices()
	nm.clear_polygons()
	nm.set_vertices(verts)
	for i in nav_dasar.get_polygon_count():
		var pi: PackedInt32Array = nav_dasar.get_polygon(i)
		var poly := PackedVector2Array()
		var ymin: float = 1e9
		var ymax: float = -1e9
		for idx in pi:
			poly.append(Vector2(verts[idx].x, verts[idx].z))
			ymin = minf(ymin, verts[idx].y)
			ymax = maxf(ymax, verts[idx].y)
		var buang: bool = false
		for j in jejak:
			if ymax < float(j["y0"]) or ymin > float(j["y1"]):
				continue
			if Geometry2D.intersect_polygons(poly, j["poli"]).is_empty():
				continue
			if _luas(poly) > NAV_LUAS_MAKS:
				nav_dilewati_besar += 1
				continue
			buang = true
			break
		if buang:
			nav_terpotong += 1
		else:
			nm.add_polygon(pi)
	nav_region.navigation_mesh = nm


static func _luas(p: PackedVector2Array) -> float:
	var a: float = 0.0
	for i in p.size():
		var q: Vector2 = p[(i + 1) % p.size()]
		a += p[i].x * q.y - q.x * p[i].y
	return absf(a) * 0.5


# ================================================================== Sweep
func punya_sweep(id: String) -> bool:
	return mech.has(id) and mech[id]["sweep"] != null


func sweep_kosong(id: String) -> bool:
	if not mech.has(id):
		return true
	var sw: Variant = mech[id]["sweep"]
	if not (sw is Area3D) or not is_inside_tree():
		return true
	var ruang: PhysicsDirectSpaceState3D = (sw as Area3D).get_world_3d().direct_space_state
	if ruang == null:
		return true
	var daftar: Array = mech[id].get("sweeps", [sw])
	for a in daftar:
		for cs in (a as Area3D).find_children("*", "CollisionShape3D", true, false):
			var c: CollisionShape3D = cs
			if c.shape == null or c.disabled:
				continue
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = c.shape
			q.transform = c.global_transform
			q.collision_mask = MASK_TUBUH
			q.collide_with_bodies = true
			q.collide_with_areas = false
			if not ruang.intersect_shape(q, 1).is_empty():
				return false
	return true


## Interaksi pada `titik`/`aksi` dihalangi benda di Sweep? (aksi buka tidak pernah dihalangi)
func terhalang_untuk(titik: String, aksi: String) -> bool:
	var id: String = str(TITIK_SWEEP.get(titik, ""))
	if id == "" or not punya_sweep(id):
		return false
	if aksi == "buka":
		return false
	return not sweep_kosong(id)


func _sinkron_bendera() -> void:
	if sesi == null:
		return
	if punya_sweep("SEGEL_C02"):
		sesi.ambang_bebas = sweep_kosong("SEGEL_C02")
	if punya_sweep("REL_C03"):
		sesi.rel_terhalang = not sweep_kosong("REL_C03")


# ================================================================== rel
func mulai_rel() -> bool:
	## dipanggil setelah sesi menerima "tarik rel" (rel mulai bergerak). Fisik tiba -> rel_tiba(); terhalang -> rel_gagal().
	if not mech.has("REL_C03") or _rel_jalan:
		return false
	var rec: Dictionary = mech["REL_C03"]
	if str(rec["target"]) != "awal" or not (rec["bagian"] as Dictionary).has("maju"):
		return false
	_rel_jalan = true
	rec["sibuk"] = "rel"
	ke(rec, "maju", true, _rel_tiba_fisik.bind(rec))
	return true


func _rel_tiba_fisik(rec: Dictionary) -> void:
	_rel_jalan = false
	rec["sibuk"] = null
	if sweep_kosong("REL_C03"):
		sesi.rel_terhalang = false
		log_fisik.append({"id": "REL_C03", "keadaan": "maju", "t": Time.get_ticks_msec()})
		sesi.rel_tiba()
	else:
		sesi.rel_terhalang = true
		terhalang.emit("REL_C03")
		log_fisik.append({"id": "REL_C03", "keadaan": "terhalang", "t": Time.get_ticks_msec()})
		# kembali ke pose awal; status sesi tetap "awal"
		tampil(rec, "maju")
		ke(rec, "awal", true)
		sesi.rel_gagal()
	segarkan(true)


# ================================================================== pompa, air, uap
func _air_ke(tujuan_air: String, selesai: Callable) -> void:
	if not mech.has("AIR_C01"):
		selesai.call()
		return
	var rec: Dictionary = mech["AIR_C01"]
	rec["sibuk"] = "air"
	ke(rec, tujuan_air, true, func() -> void:
		rec["sibuk"] = null
		log_fisik.append({"id": "AIR_C01", "keadaan": tujuan_air, "t": Time.get_ticks_msec()})
		selesai.call())


func _pompa_tick(dt: float) -> void:
	if sesi == null or bool(sesi.otomatis_mesin):
		return
	var S: Dictionary = sesi.S
	var t: String = str(S["tahap_pompa"])
	var air: int = int(S["air"])
	var rec: Dictionary = mech.get("AIR_C01", {})
	var sibuk: bool = not rec.is_empty() and rec["sibuk"] != null
	if t == "menguras":
		_pt += dt
		if air == 3 and not sibuk and _pt >= T_KURAS * 0.5 * skala_waktu:
			_air_ke("2", func() -> void: sesi.set_mesin("AIR_C01", "2"))
		if not _sensor_garis_terkirim and _pt >= T_KURAS * skala_waktu and not sibuk:
			_sensor_garis_terkirim = true
			sesi.minta_interaksi("C01_GARIS", "sensor", {"dunia": true})
	else:
		_pt = 0.0 if air >= 3 else _pt
		_sensor_garis_terkirim = false
	if t == "tekanan_lepas":
		if air == 1 and not sibuk:
			_ps += dt
			if _ps >= T_SURUT * skala_waktu:
				_air_ke("0", func() -> void:
					sesi.set_mesin("AIR_C01", "0")
					_ps = 0.0)
		elif air == 0:
			_cek_c02 += dt
			if _cek_c02 >= 0.25 and str(S["segel_c02"]) != "terbuka" and sweep_kosong("SEGEL_C02"):
				_cek_c02 = 0.0
				sesi.ambang_bebas = true
				sesi.minta_interaksi("C02_SEGEL", "sensor", {})
	else:
		_ps = 0.0


func uap_aktif() -> bool:
	return mech.has("UAP_C01") and str(mech["UAP_C01"]["target"]) in ["on", "hidup"]


## Siklus semburan (NV2 05): AKAN MENYEMBUR 1,5 dtk, uap pekat 2 dtk, bersih 5 dtk (Cerita 7 dtk); celah kedua bergeser setengah siklus.
const UAP_AKAN := 1.5
const UAP_SEMBUR := 2.0
var uap_waktu: float = 0.0
var uap_fase_lalu: Array = ["", ""]


func uap_bersih() -> float:
	var m: int = int(sesi.mode) if sesi != null else 1
	return 7.0 if m == 0 else 5.0


func uap_siklus() -> float:
	return UAP_AKAN + UAP_SEMBUR + uap_bersih()


## fase celah i (0/1): {fase: "bersih"|"akan"|"semburan", sisa: detik sampai fase berikutnya}
func uap_fase(i: int) -> Dictionary:
	if not uap_aktif():
		return {"fase": "mati", "sisa": 0.0}
	var sk: float = uap_siklus()
	var p: float = fposmod(uap_waktu + (sk * 0.5 if i == 1 else 0.0), sk)
	if p < UAP_AKAN:
		return {"fase": "akan", "sisa": UAP_AKAN - p}
	if p < UAP_AKAN + UAP_SEMBUR:
		return {"fase": "semburan", "sisa": UAP_AKAN + UAP_SEMBUR - p}
	return {"fase": "bersih", "sisa": sk - p}


## detik bersih yang tersisa untuk melewati celah i bila berangkat sekarang (0 bila sedang akan/semburan)
func uap_bersih_sisa(i: int) -> float:
	var f: Dictionary = uap_fase(i)
	return float(f["sisa"]) if str(f["fase"]) == "bersih" else 0.0


func _uap_sweeps() -> Array:
	if not mech.has("UAP_C01"):
		return []
	var rec: Dictionary = mech["UAP_C01"]
	if rec.has("sweeps"):
		return rec["sweeps"]
	var a: Array = []
	for nm in ["Volume", "Bahaya"]:
		var v: Node = (rec["node"] as Node).find_child(nm, true, false)
		if v is Area3D:
			a.append(v)
	return a


func di_volume_uap(kaki: Vector3) -> bool:
	## true bila kaki di dalam celah yang SEDANG menyembur (fase "semburan"); fase akan/bersih aman
	if not uap_aktif():
		return false
	var daftar: Array = _uap_sweeps()
	for idx in daftar.size():
		var vol: Area3D = daftar[idx]
		if idx < 2 and str(uap_fase(idx)["fase"]) != "semburan":
			continue
		for cs in vol.find_children("*", "CollisionShape3D", true, false):
			var c: CollisionShape3D = cs
			if c.shape == null:
				continue
			var lok: Vector3 = c.global_transform.affine_inverse() * (kaki + Vector3(0, 0.9, 0))
			if c.shape is BoxShape3D:
				var h: Vector3 = (c.shape as BoxShape3D).size * 0.5
				if absf(lok.x) <= h.x and absf(lok.y) <= h.y and absf(lok.z) <= h.z:
					return true
			elif c.shape is SphereShape3D:
				if lok.length() <= (c.shape as SphereShape3D).radius:
					return true
			elif c.shape is CylinderShape3D:
				var cy: CylinderShape3D = c.shape
				if Vector2(lok.x, lok.z).length() <= cy.radius and absf(lok.y) <= cy.height * 0.5:
					return true
	return false


func _uap_tick(dt: float) -> void:
	if pemain == null or not is_instance_valid(pemain) or not mech.has("UAP_C01"):
		return
	if uap_aktif():
		uap_waktu += dt
		# tampilan: S_on selama ada celah yang akan/menyembur
		var rec: Dictionary = mech["UAP_C01"]
		var aktif_visual: bool = false
		for i in 2:
			var f: Dictionary = uap_fase(i)
			if str(f["fase"]) in ["akan", "semburan"]:
				aktif_visual = true
			if str(f["fase"]) != str(uap_fase_lalu[i]):
				if str(f["fase"]) == "akan" and sesi != null:
					var kaki0: Vector3 = pemain.global_position - Vector3(0, 1.05, 0)
					var sw: Array = _uap_sweeps()
					if i < sw.size() and (sw[i] as Node3D).global_position.distance_to(kaki0) < 14.0:
						sesi.toast.emit("AKAN MENYEMBUR", "bahaya")
				uap_fase_lalu[i] = str(f["fase"])
		var tgt: String = "on" if aktif_visual else "off"
		if (rec["bagian"] as Dictionary).has(tgt) and str(rec["aktif"]) != tgt:
			tampil(rec, tgt)
			rec["target"] = "on"            # keadaan sesi tetap "on" selama tekanan tertahan
	else:
		uap_waktu = 0.0
		uap_fase_lalu = ["", ""]
	var kaki: Vector3 = pemain.global_position - Vector3(0, 1.05, 0)
	var dalam: bool = di_volume_uap(kaki)
	if dalam:
		uap_menit += dt
		if uap_menit >= 0.6:
			uap_menit = 0.0
			_uap_kena()
	else:
		uap_menit = 0.0
		_lip_t += dt
		if _lip_t >= 0.4 and (not pemain.has_method("is_on_floor") or pemain.is_on_floor()):
			_lip_t = 0.0
			lip_aman = kaki


func _uap_kena() -> void:
	## terkena uap: kembali ke bibir aman terakhir tanpa kehilangan kemajuan (sesi: C01_LEPAS/uap_kena)
	if sesi != null:
		var h: Dictionary = sesi.minta_interaksi("C01_LEPAS", "uap_kena", {"jangkauan": true})
		var teks: String = str(h.get("umpan", ""))
		if teks != "":
			sesi.toast.emit(teks, "bahaya")
	if lip_aman != Vector3.INF and pemain != null:
		pemain.global_position = lip_aman + Vector3(0, 1.05, 0)
		if pemain is CharacterBody3D:
			(pemain as CharacterBody3D).velocity = Vector3.ZERO
	log_fisik.append({"id": "UAP_C01", "keadaan": "kena", "t": Time.get_ticks_msec()})


func _physics_process(dt: float) -> void:
	if sesi == null:
		return
	_sinkron_bendera()
	_pompa_tick(dt)
	_uap_tick(dt)
	if nav_kotor:
		susun_navigasi()


# ================================================================== pemeriksaan
func ringkasan() -> Dictionary:
	var d: Dictionary = {}
	for id in mech.keys():
		d[id] = str(mech[id]["target"])
	return d


func tampak_tunggal(id: String) -> bool:
	## tepat satu S_* tampak dan hanya itu yang berkolisi (bila tidak sedang bergerak)
	if not mech.has(id):
		return false
	var rec: Dictionary = mech[id]
	if bool(rec["lokal"]):
		return true
	var n: int = 0
	for st in (rec["bagian"] as Dictionary).keys():
		var node: Node3D = rec["bagian"][st]
		if node.visible:
			n += 1
			if st != str(rec["target"]):
				return false
	return n == 1 or (rec["bagian"] as Dictionary).is_empty()


func kolisi_aktif(id: String, state: String) -> bool:
	if not mech.has(id) or not (mech[id]["bagian"] as Dictionary).has(state):
		return false
	var node: Node = mech[id]["bagian"][state]
	for c in node.find_children("*", "CollisionObject3D", true, false):
		if (c as CollisionObject3D).collision_layer != 0:
			return true
	return node is CollisionObject3D and (node as CollisionObject3D).collision_layer != 0
