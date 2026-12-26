extends Node
## Penghubung sesi <-> ancaman <-> dunia (pekerja WORLD).
## K-2 (C03/B03/B01/A03r): pengelola ancaman = pemilik tunggal waktu dan jatah; sesi membaca hasilnya (pemilik_ancaman).
## Status ancaman disimpan DI DALAM simpanan sesi (satu transaksi; tidak ada berkas pendamping).
## kematian -> pemulihan, fokus aplikasi hilang, jeda, penempatan pemain di titik aman, bendera fisik (terjangan), penanda tujuan.

signal pulih_selesai(info: Dictionary)

const KAKI := 1.05

var sesi: Node = null
var ancaman: Node = null
var pemain: Node3D = null
var runtime: Node = null
var ida: Node = null
var hud: Node = null
var akar: Node = null
var k3: Node = null                       # dunia kampanye V3 (null pada rute singkat)
var tunda_pulih: float = 1.6              # jeda animasi gugur sebelum memulihkan
var markers: Dictionary = {}              # nama -> Marker3D (CP*, SP_*, ST_*)
var pulih_ke: Vector3 = Vector3.ZERO      # titik pulih terakhir (kaki)
var log_hubung: Array = []
var _penyelam_lalu: bool = false
var _penghantam_lalu: bool = false
var _b03_menunggu: bool = false
var _pulih_menunggu: bool = false
var _slot_dari_ancaman: bool = false


func siapkan(sesi_: Node, ancaman_: Node, pemain_: Node3D, runtime_: Node, ida_: Node, hud_: Node, akar_: Node) -> void:
	sesi = sesi_
	ancaman = ancaman_
	pemain = pemain_
	runtime = runtime_
	ida = ida_
	hud = hud_
	akar = akar_
	process_mode = Node.PROCESS_MODE_ALWAYS
	_kumpulkan_marker()
	sesi.k2_otomatis_tiba = false
	sesi.auto_cp = true
	sesi.pemilik_ancaman = ancaman
	sesi.penyedia_penanda = Callable(self, "penanda_untuk")
	sesi.mati.connect(_pada_mati)
	sesi.dimuat.connect(_pada_dimuat)
	sesi.k2_c03_berubah.connect(_pada_k2_sesi)
	sesi.slot_berubah.connect(_pada_slot_sesi)
	if ida != null and ida.has_signal("interaksi_selesai"):
		ida.interaksi_selesai.connect(_pada_interaksi)
	if ancaman != null:
		if ancaman.has_signal("k2_berubah"):
			ancaman.k2_berubah.connect(_pada_k2_ancaman)
		if ancaman.has_signal("slot_berubah"):
			ancaman.slot_berubah.connect(_pada_slot_ancaman)


func _kumpulkan_marker() -> void:
	markers.clear()
	if akar == null:
		return
	var nv2: Node = akar.get_node_or_null("Marcadores/NV2")
	if nv2 != null:
		for c in nv2.get_children():
			if c is Marker3D:
				markers[String(c.name)] = c
	if not markers.has("CP0"):
		for m in akar.find_children("CP*", "Marker3D", true, false):
			markers[String(m.name)] = m


# ================================================================== jeda, fokus, sinkron fisik
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		hilang_fokus()


func hilang_fokus() -> void:
	## tidak pernah mengonfirmasi apa pun; membersihkan masukan tertunda dan membuka jeda
	if sesi != null:
		sesi.hilang_fokus()
	if ida != null:
		ida.reset()
	if pemain != null and pemain.get("gerak_uji") != null:
		pemain.set("gerak_uji", Vector2.ZERO)
	# jeda ditampilkan oleh NV2Hud sendiri (hilang fokus -> buka_jeda)
	log_hubung.append("hilang_fokus")


func _physics_process(_dt: float) -> void:
	if sesi == null:
		return
	sesi.dijeda = get_tree().paused
	if get_tree().paused:
		return
	if ancaman != null and is_instance_valid(ancaman):
		var p: Variant = ancaman.call("_penyelam_aktif") if ancaman.has_method("_penyelam_aktif") else null
		var py: bool = p != null and is_instance_valid(p) and p.has_method("sedang_terjang") and bool(p.sedang_terjang())
		var h: Variant = ancaman.call("penghantam_node") if ancaman.has_method("penghantam_node") else null
		var hn: bool = h != null and is_instance_valid(h) and h.has_method("sedang_terjang") and bool(h.sedang_terjang())
		sesi.penyelam_menerjang = py
		sesi.penghantam_menerjang = hn
		if (_penyelam_lalu and not py) or (_penghantam_lalu and not hn):
			sesi.terjangan_selesai()
		_penyelam_lalu = py
		_penghantam_lalu = hn


# ================================================================== K-2
func _hud_k2(fase: String, sisa: float = 0.0) -> void:
	var k: String = fase.to_lower()
	if sisa > 0.0 and k in ["terpikat", "pulih"]:
		k += ":%d" % ceili(sisa)
	sesi.mesin_berubah.emit("K2", k)


func _pada_k2_sesi(tahap: String, sisi: String, sisa: float) -> void:
	_hud_k2(tahap, sisa)
	if tahap == "MENUJU" and ancaman != null and ancaman.has_method("umpan_c03"):
		var r: Dictionary = ancaman.umpan_c03(sisi)
		log_hubung.append("umpan_c03:%s:%s" % [sisi, str(r.get("alasan", ""))])
		if not bool(r.get("ok", false)) or str(r.get("alasan", "")) == "tanpa_sasaran":
			sesi.k2_gagal()


func _pada_k2_ancaman(nama: String, fase: String, sisa: float) -> void:
	if nama == "B03":
		# umpan lab yang tadinya menunggu lintasan bebas baru berjalan: jatah dicatat sesi sekarang
		if fase == "MENUNGGU":
			_b03_menunggu = true
		elif fase == "MENUJU" and _b03_menunggu:
			_b03_menunggu = false
			sesi.jatah_b03_dipakai()
			log_hubung.append("jatah_b03_antrean")
	if nama == "C03":
		var tahap: String = str(sesi.k2_c03_status().get("tahap", ""))
		if fase == "TERPIKAT" and tahap == "MENUJU":
			sesi.k2_tiba()
			log_hubung.append("k2_tiba")
		elif fase == "SIAP" and tahap in ["MENUJU", "TERPIKAT"]:
			sesi.k2_gagal()
			log_hubung.append("k2_gagal")
	if fase in ["MENUJU", "MENUNGGU", "TERPIKAT", "PULIH", "SIAP"]:
		_hud_k2(fase, sisa)


func _pada_interaksi(titik: String, _aksi: String, hasil: Dictionary) -> void:
	# kabin NADIR-2: ruang lokal terpisah; perpindahan pendek lewat ambang (sesi menentukan sah/tidaknya)
	if bool(hasil.get("ok", false)):
		if titik == "C04_AMBANG" and bool(sesi.S.get("di_kabin", false)):
			pindah_ke("CP8")
		elif titik == "C04_KELUAR" and not bool(sesi.S.get("di_kabin", false)):
			pindah_ke("ST_C04_PALKA_DALAM")
	if ancaman == null or not bool(hasil.get("ok", false)) or not bool(hasil.get("diterapkan", false)):
		return
	if titik == "B01_SAKELAR" and ancaman.has_method("umpan_b01"):
		ancaman.umpan_b01(false)
	elif titik == "A03_UJI" and ancaman.has_method("umpan_a03r"):
		ancaman.umpan_a03r()


# ================================================================== slot
func _pada_slot_ancaman(id: String, status: String, _alasan: String) -> void:
	if _slot_dari_ancaman:
		return
	if sesi.status_slot(id) != status:
		_slot_dari_ancaman = true
		sesi.tandai_slot(id, status)
		_slot_dari_ancaman = false


func _pada_slot_sesi(id: String, status: String) -> void:
	if id == "C03-03" and status == "hadir":
		sesi.tarik_penjaga_c03()
		if ancaman != null and ancaman.has_method("tarik_penjaga_c03"):
			ancaman.tarik_penjaga_c03()


# ================================================================== kematian dan pemulihan
func _pada_mati() -> void:
	log_hubung.append("mati")
	if ida != null:
		ida.reset()
	if pemain != null and pemain.has_method("gugur"):
		pemain.gugur()
	_pulih_menunggu = true
	if tunda_pulih <= 0.0:
		pulih()
		return
	var tm: SceneTreeTimer = get_tree().create_timer(tunda_pulih, true, false, true)
	tm.timeout.connect(func() -> void:
		if _pulih_menunggu:
			pulih())


func pulih() -> Dictionary:
	## muat titik aman terakhir lewat pulih_setelah_mati (sekali per kematian), tempatkan pemain, kosongkan permintaan tertunda
	_pulih_menunggu = false
	if sesi == null or not bool(sesi.sedang_mati()):
		return {"ok": true, "ulang": true}
	var r: Dictionary = sesi.pulih_setelah_mati()
	if not bool(r.get("ok", false)):
		return r
	if hud != null and is_instance_valid(hud) and hud.has_method("tutup_semua"):
		hud.tutup_semua()
	log_hubung.append("pulih")
	if k3 != null:
		k3.bekal_bangkit()
	pulih_selesai.emit(r)
	return r


func _pada_dimuat(_info: Dictionary) -> void:
	## setelah muat (dari menu, pemulihan, atau muat sebelum berangkat): dunia dibangun ulang oleh runtime;
	## di sini pemain ditempatkan, antrean dikosongkan dan status ancaman dipulihkan
	if ida != null:
		ida.reset()
	_pulih_menunggu = false
	tempatkan_di_cp()
	if pemain != null and pemain.has_method("bangkit"):
		pemain.bangkit()
	if ancaman != null:
		var d: Dictionary = sesi.ancaman_tersimpan
		if not d.is_empty() and ancaman.has_method("impor_status"):
			ancaman.impor_status(d)
		if ancaman.has_method("pulih_setelah_muat"):
			ancaman.pulih_setelah_muat()
	_b03_menunggu = false


func marker(nama: String) -> Marker3D:
	return markers.get(nama, null)


func titik_cp(cp: String) -> Dictionary:
	var m: Marker3D = marker(cp)
	if m == null and cp == "CP5B":
		m = marker("CP5")
	if m == null:
		return {}
	return {"pos": m.global_position, "yaw": m.global_rotation.y}


## perpindahan pendek pemain ke penanda (kabin <-> ambang C04). Tidak mengubah status sesi.
func pindah_ke(nama: String) -> bool:
	var m: Marker3D = marker(nama)
	if m == null or pemain == null:
		log_hubung.append("pindah_gagal:" + nama)
		return false
	var pos: Vector3 = titik_bebas(m.global_position)
	if pemain.has_method("taruh_di_kaki"):
		pemain.taruh_di_kaki(pos, m.global_rotation.y)
	if ida != null:
		ida.reset()
	log_hubung.append("pindah:" + nama)
	return true


func titik_bebas(p: Vector3) -> Vector3:
	## kapsul tidak boleh menembus geometri dan tidak terkurung; geser dalam cincin bila perlu
	if pemain == null or not is_inside_tree():
		return p
	var ruang: PhysicsDirectSpaceState3D = (pemain as Node3D).get_world_3d().direct_space_state
	var kaps := CapsuleShape3D.new()
	kaps.radius = 0.45
	kaps.height = 1.9
	var kandidat: Array[Vector3] = [Vector3.ZERO]
	for r in [0.9, 1.6]:
		for i in 8:
			var a: float = TAU * float(i) / 8.0
			kandidat.append(Vector3(cos(a) * r, 0, sin(a) * r))
	for o in kandidat:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = kaps
		q.transform = Transform3D(Basis.IDENTITY, p + o + Vector3(0, KAKI + 0.02, 0))
		q.collision_mask = 1
		if ruang.intersect_shape(q, 1).is_empty():
			return p + o
	return p


func tempatkan_di_cp() -> void:
	if pemain == null or sesi == null:
		return
	var t: Dictionary = titik_cp(str(sesi.cp))
	if k3 != null and k3.titik_bangkit() != null:
		var a: Marker3D = k3.titik_bangkit()
		t = {"pos": a.global_position, "yaw": a.global_rotation.y}
	if t.is_empty():
		log_hubung.append("cp_tak_ada:" + str(sesi.cp))
		return
	var pos: Vector3 = titik_bebas(t["pos"])
	pulih_ke = pos
	if pemain.has_method("taruh_di_kaki"):
		pemain.taruh_di_kaki(pos, float(t["yaw"]))
	else:
		pemain.global_position = pos + Vector3(0, KAKI, 0)


# ================================================================== penanda tujuan untuk UI
## Titik dunia yang ditunjuk panah petunjuk (petunjuk tingkat 2+): jalur yang benar-benar terbuka menurut navmesh saat ini,
## bukan garis lurus menembus dinding. Sasaran = zona interaksi tujuan terdekat; bila jauh, titik di jalur sekitar 8 m di depan.
func penanda_untuk(tid: String) -> Vector3:
	var t: Vector3 = sasaran_mentah(tid)
	return t if t == Vector3.INF else _arah_jalur(t)


## Tempat berdiri untuk tujuan ini, atau panel lift bila tujuannya di sayap lain. INF bila tidak ada.
func sasaran_mentah(tid: String) -> Vector3:
	if ida == null or pemain == null or tid == "":
		return Vector3.INF
	if k3 != null and tid.begins_with("K"):
		return k3.sasaran(tid)
	if k3 != null and k3.lewat_lift("") != Vector3.INF:
		return k3.lewat_lift("")
	var titik: String = str(NV2Data.interaksi_by_id(tid).get("titik", ""))
	if k3 != null and K3Data.DASAR.has(tid) and str(K3Data.DASAR[tid][3]) != "":
		titik = str(K3Data.DASAR[tid][3])
	var kaki_p: Vector3 = (pemain as Node3D).global_position - Vector3(0, KAKI, 0)
	var terbaik: Vector3 = Vector3.INF
	var jarak: float = 1e9
	for k in ida.zona.keys():
		var z: Dictionary = ida.zona[k]
		if titik == "" or str(z["titik"]) != titik:
			continue
		var d: float = kaki_p.distance_to(z["stand"])
		if d < jarak:
			jarak = d
			terbaik = z["stand"]
	return terbaik


func _arah_jalur(terbaik: Vector3) -> Vector3:
	var kaki_p: Vector3 = (pemain as Node3D).global_position - Vector3(0, KAKI, 0)
	var peta_nav: RID = (pemain as Node3D).get_world_3d().navigation_map
	var jalur: PackedVector3Array = NavigationServer3D.map_get_path(peta_nav, kaki_p, terbaik, true)
	if jalur.size() < 2 or jalur[jalur.size() - 1].distance_to(terbaik) > 2.0:
		return terbaik + Vector3(0, 1.4, 0)
	var tempuh: float = 0.0
	for i in range(1, jalur.size()):
		tempuh += jalur[i].distance_to(jalur[i - 1])
		if tempuh >= 8.0:
			return jalur[i] + Vector3(0, 1.4, 0)
	return terbaik + Vector3(0, 1.4, 0)
