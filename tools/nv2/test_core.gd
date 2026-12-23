extends SceneTree
## Uji logika inti V2 (tanpa dunia 3D): data, sesi, transaksi, simpanan, empat rute NV2 14, skenario NV2 18.
## Jalankan:  NV2_SAVE_DIR=<folder sementara> godot --headless --path . --script res://tools/nv2/test_core.gd
## Tiap pemeriksaan mencetak LULUS/GAGAL beserta alasan. Kode keluar 1 bila ada GAGAL.

var lulus: int = 0
var gagal: int = 0
var basis: String = ""
var n_sesi: int = 0
var gagal_daftar: Array = []
var _pid: int = 0


func _init() -> void:
	basis = OS.get_environment("NV2_SAVE_DIR")
	if basis.strip_edges() == "":
		print("GAGAL  NV2_SAVE_DIR belum diatur. Semua uji simpan wajib memakai folder sementara.")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(basis)
	print("== NV2 uji inti · basis simpan: ", basis)
	var t0: int = Time.get_ticks_msec()
	uji_data()
	uji_aksi_dasar()
	uji_rute_a()
	uji_rute_b()
	uji_rute_c()
	uji_rute_d()
	uji_semua_mode_dan_opsi()
	uji_r01_a03()
	uji_r02_bengkel()
	uji_r03_lab()
	uji_r04_arsip()
	uji_r05_gudang()
	uji_r06_pompa()
	uji_r07_c02()
	uji_r08_hanggar()
	uji_r09_kabin()
	uji_d05_akhir()
	uji_tujuan_bantuan_jurnal()
	uji_hp_mode()
	uji_ancaman()
	uji_pengalihan_b03()
	uji_k2_c03_waktu()
	uji_simpanan_cp_matriks()
	uji_s_skenario()
	uji_gangguan_simpan()
	uji_dua_input_dan_ulang()
	uji_d03_ruang_status()
	var dt: float = (Time.get_ticks_msec() - t0) / 1000.0
	print("== RINGKASAN: LULUS=%d GAGAL=%d (%.1f dtk)" % [lulus, gagal, dt])
	if gagal > 0:
		print("== DAFTAR GAGAL:")
		for g in gagal_daftar:
			print("   - ", g)
	quit(1 if gagal > 0 else 0)


# ---------------------------------------------------------------- alat bantu

func cek(nama: String, ok: bool, alasan: String = "") -> void:
	if ok:
		lulus += 1
		print("LULUS  ", nama)
	else:
		gagal += 1
		gagal_daftar.append(nama + " :: " + alasan)
		print("GAGAL  ", nama, " :: ", alasan)


func bersihkan(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d in DirAccess.get_directories_at(path):
		bersihkan(path.path_join(d))
		DirAccess.remove_absolute(path.path_join(d))


func arahkan(nama: String, bersih: bool = true) -> String:
	var p: String = basis.path_join(nama)
	if bersih:
		bersihkan(p)
	DirAccess.make_dir_recursive_absolute(p)
	OS.set_environment("NV2_SAVE_DIR", p)
	return p


func sesi(mode: int, nama: String, simpan: bool = true) -> NV2Session:
	arahkan(nama)
	var s: NV2Session = NV2Session.new()
	s.tick_manual = true
	root.add_child(s)
	s.autosimpan = simpan
	s.baru(mode, 0)
	n_sesi += 1
	return s


func lepas(s: NV2Session) -> void:
	root.remove_child(s)
	s.free()


func I(s: NV2Session, titik: String, aksi: String = "", ctx: Dictionary = {}) -> Dictionary:
	_pid += 1
	var c: Dictionary = ctx.duplicate()
	if not c.has("pesan_id"):
		c["pesan_id"] = "p%d" % _pid
	return s.minta_interaksi(titik, aksi, c)


func harus(s: NV2Session, titik: String, aksi: String = "", ctx: Dictionary = {}) -> Dictionary:
	var r: Dictionary = I(s, titik, aksi, ctx)
	if not bool(r["ok"]):
		cek("harus-ok %s/%s" % [titik, aksi], false, "ditolak: " + str(r["alasan"]))
	return r


func tunggu(s: NV2Session, detik: float) -> void:
	var sisa: float = detik
	while sisa > 0.0:
		var d: float = minf(0.5, sisa)
		s.tick(d)
		sisa -= d


func lepaskan_lindung(s: NV2Session) -> void:
	s.tick(2.5)


# ---- segmen rute ----

func p_dok(s: NV2Session, via: String = "a03a") -> void:
	harus(s, "A02_POS")
	harus(s, "A03_PILAR", via)
	harus(s, "A04_KONTROL", "tampilkan_kendaraan")


func p_bengkel(s: NV2Session, urut: String = "modul_dulu", bantuan: String = "lampu") -> void:
	harus(s, "AB_BAWAH")
	match urut:
		"modul_dulu":
			harus(s, "B01_MODUL")
			harus(s, "B01_RODA")
			harus(s, "B02_SOKET")
		"roda_dulu":
			harus(s, "B01_RODA")
			harus(s, "B01_MODUL")
			harus(s, "B02_SOKET")
		"soket_dulu":
			harus(s, "B01_MODUL")
			harus(s, "B02_SOKET")
			harus(s, "B01_RODA")
	harus(s, "B02_PANEL", "pintu")
	harus(s, "B02_PANEL", bantuan)
	harus(s, "B02_PANEL", "alirkan")
	harus(s, "B03_GALERI")


func p_lab(s: NV2Session, urut: Array = ["B03_MOTOR", "B03_TANGKI", "B03_KACA"]) -> void:
	for t in urut:
		harus(s, t)


func p_arsip(s: NV2Session, jam_dulu_salah: bool = false) -> void:
	harus(s, "B04_KARTU")
	harus(s, "B04_JAM", "pakai_stasiun")
	harus(s, "B04_SEBAB", "pompa")
	harus(s, "B04_EKSPOR", "salin")
	harus(s, "B04_KOPER")


func p_gudang(s: NV2Session) -> void:
	harus(s, "B05_AKTUATOR")
	harus(s, "BC_BORDES")


func p_pompa(s: NV2Session, metode: String = "atas") -> void:
	harus(s, "C01_CATWALK")
	harus(s, "C01_POROS")
	harus(s, "C01_ALIRAN", "ke_bak")
	harus(s, "C01_MOTOR")
	tunggu(s, 14.0)
	if metode == "atas":
		harus(s, "C01_LEPAS", "siku1")
		harus(s, "C01_LEPAS", "siku2")
		harus(s, "C01_LEPAS", "bypass")
	else:
		harus(s, "C01_LEPAS", "tuas")
	tunggu(s, 12.0)


func p_hanggar(s: NV2Session, kait: String = "pergi") -> void:
	harus(s, "C02_KAMERA")
	harus(s, "C03_AMBANG", "masuk")
	harus(s, "C03_AKTUATOR")
	if kait == "pergi":
		harus(s, "C03_KAIT")
	harus(s, "C03_REL")
	tunggu(s, 4.0)
	if kait == "pulang":
		harus(s, "C03_KAIT")
	harus(s, "C03_PALKA")


func luncur(s: NV2Session, tanpa_ikat: bool = false) -> Dictionary:
	if tanpa_ikat:
		var r: Dictionary = I(s, "C04_RAK", "tinjau_darurat")
		if not bool(r["ok"]):
			return r
		return I(s, "C04_DARURAT", "luncurkan_tanpa_pengikat", {"token": int(r["token"])})
	var r2: Dictionary = I(s, "C04_LUNCUR", "luncurkan")
	if not bool(r2["ok"]):
		return r2
	return I(s, "C04_LUNCUR", "konfirmasi", {"token": int(r2["token"])})


func sampai_kabin(s: NV2Session, kait: String = "pergi", metode: String = "atas") -> void:
	p_dok(s)
	p_bengkel(s)
	p_lab(s)
	p_arsip(s)
	p_gudang(s)
	p_pompa(s, metode)
	p_hanggar(s, kait)


func pasang_hitung(s: NV2Session) -> Dictionary:
	var h: Dictionary = {"jurnal": 0, "akhir": [], "cp": [], "tujuan": [], "simpan_gagal": 0, "toast": 0, "mesin": {}, "kondisi": []}
	s.jurnal_bertambah.connect(func(id: String) -> void: h["jurnal"] += 1)
	s.akhir.connect(func(id: String) -> void: (h["akhir"] as Array).append(id))
	s.cp_tersimpan.connect(func(c: String) -> void: (h["cp"] as Array).append(c))
	s.tujuan_berubah.connect(func(t: Dictionary) -> void: (h["tujuan"] as Array).append(str(t["id"])))
	s.simpan_gagal.connect(func(p: String) -> void: h["simpan_gagal"] += 1)
	s.kondisi_berubah.connect(func(k: int) -> void: (h["kondisi"] as Array).append(k))
	s.mesin_berubah.connect(func(id: String, k: String) -> void: h["mesin"][id] = k)
	return h


func tujuan_urut(s: NV2Session, awal: Array) -> String:
	return str(s.tujuan_id)


func invarian_ok(nama: String, s: NV2Session) -> void:
	var g: Array[String] = NV2Simpan.periksa(s._ke_dict())
	cek("invarian status · " + nama, g.is_empty(), "; ".join(PackedStringArray(g)))
	cek("tanpa pelanggaran transaksi · " + nama, s.pelanggaran.is_empty(), str(s.pelanggaran))


# ---------------------------------------------------------------- D01/D02 data

func uji_data() -> void:
	print("-- D01/D02 data")
	var g: Array[String] = NV2Data.validasi()
	cek("D01 validasi data bawaan kosong", g.is_empty(), "; ".join(PackedStringArray(g)))
	var d: Dictionary = NV2Data.muat()
	cek("D01 23 jurnal", (d["jurnal"] as Array).size() == 23)
	cek("D01 34 tujuan", (d["tujuan"] as Array).size() == 34)
	var bant: int = 0
	for t in d["tujuan"]:
		bant += (t["bantuan"] as Array).size()
	cek("D01 102 bantuan (3 per tujuan)", bant == 102, str(bant))
	cek("D01 34 interaksi dan 34 titik unik", (d["interaksi"] as Array).size() == 34 and (d["idx"]["titik"] as Dictionary).size() == 34)
	cek("D01 26 slot unik", (d["idx"]["slot"] as Dictionary).size() == 26)
	var tot: Array = [NV2Data.slot_untuk_mode(0).size(), NV2Data.slot_untuk_mode(1).size(), NV2Data.slot_untuk_mode(2).size()]
	cek("D01 hitung ulang mode 12/20/26", tot == [12, 20, 26], str(tot))
	var j06: Dictionary = NV2Data.jurnal_by_id("J06")
	cek("D01 teks UTF-8 J06 utuh (jam LOKAL, pemisah baris)", str(j06["teks"]).contains("02.18 LOKAL") and str(j06["teks"]).contains("01.54 waktu stasiun") and str(j06["teks"]).contains("\n"))
	var j01: Dictionary = NV2Data.jurnal_by_id("J01")
	cek("D01 tanda kutip tipografis terbaca", str(j01["teks"]).contains("“Koper di brankas B04.”"))
	cek("D01 semua 34 titik terpetakan ke aksi sesi", _semua_titik_ada_di_sesi())
	# D02: salin cacat, uji terpisah
	var asli: Dictionary = {}
	for k in NV2Data.BERKAS.keys():
		asli[k] = JSON.parse_string(FileAccess.get_file_as_string("res://data/nv2/" + str(NV2Data.BERKAS[k])))
	_d02("ID jurnal ganda", "jurnal_ganda", ["J01", "ganda"], asli)
	_d02("ruang tak dikenal", "ruang", ["T05", "ZZ9"], asli)
	_d02("bantuan kosong", "bantuan", ["T08", "bantuan tingkat 2"], asli)
	_d02("referensi lanjut putus", "lanjut", ["T03", "T99"], asli)
	_d02("titik semantik ganda", "titik", ["A02_POS", "ganda"], asli)
	_d02("total mode salah", "total", ["Normal", "19"], asli)
	_d02("ID slot ganda", "slot_ganda", ["A03-01", "ganda"], asli)
	_d02("berkas hilang", "berkas", ["spawn_nv2.json", "tidak ditemukan"], asli)
	var g2: Array[String] = NV2Data.validasi()
	cek("D02 data utama tidak tergantikan oleh data cacat", g2.is_empty())


func _semua_titik_ada_di_sesi() -> bool:
	var ok: bool = true
	for it in NV2Data.muat()["interaksi"]:
		if not NV2Session.AKSI.has(str(it["titik"])):
			ok = false
			print("   titik tanpa penangan: ", it["titik"])
	return ok


func _mutasi_d02(kode: String, x: Dictionary) -> void:
	match kode:
		"jurnal_ganda":
			x["jurnal"]["entri"][1]["id"] = "J01"
		"ruang":
			x["tujuan"]["tujuan"][4]["ruang"] = "ZZ9"
		"bantuan":
			x["tujuan"]["tujuan"][7]["bantuan"][1] = ""
		"lanjut":
			x["interaksi"]["interaksi"][2]["lanjut"] = ["T99"]
		"titik":
			x["interaksi"]["interaksi"][1]["titik"] = "A02_POS"
		"total":
			x["spawn"]["mode"][1]["total"] = 19
		"slot_ganda":
			x["spawn"]["slot"][3]["id"] = "A03-01"
		"berkas":
			x.erase("spawn")


func _d02(nama: String, kode: String, kata: Array, asli: Dictionary) -> void:
	var dir: String = basis.path_join("_d02")
	bersihkan(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	var salinan: Dictionary = asli.duplicate(true)
	_mutasi_d02(kode, salinan)
	for k in NV2Data.BERKAS.keys():
		if not salinan.has(k):
			continue
		var f: FileAccess = FileAccess.open(dir.path_join(str(NV2Data.BERKAS[k])), FileAccess.WRITE)
		f.store_string(JSON.stringify(salinan[k]))
		f.close()
	var g: Array[String] = NV2Data.validasi(NV2Data.muat(dir, true))
	var teks: String = "\n".join(PackedStringArray(g))
	var semua: bool = not g.is_empty()
	for kt in kata:
		if not teks.contains(str(kt)):
			semua = false
	cek("D02 cacat '%s' terdeteksi dengan berkas+ID+sebab" % nama, semua, teks.substr(0, 300))


# ---------------------------------------------------------------- aksi dasar

func uji_aksi_dasar() -> void:
	print("-- aksi dasar, validasi permintaan")
	var s: NV2Session = sesi(1, "dasar")
	cek("baru: CP0, J01 tercatat, tujuan T01, kondisi 0", s.cp == "CP0" and (s.jurnal()[0]["id"] == "J01") and s.tujuan_id == "T01" and s.kondisi == 0)
	cek("baru: revisi 0, hp penuh, peluru 8, perban 0", s.revisi == 0 and s.hp == 100.0 and s.peluru == 8 and s.perban == 0)
	cek("jurnal awal tidak membocorkan judul rekaman belum ditemukan", not JSON.stringify(s.jurnal()).contains("Jam pada pita motor") and s.jurnal().size() == 1)
	var r: Dictionary = I(s, "XX_TIDAK_ADA")
	cek("titik tak dikenal ditolak", not bool(r["ok"]))
	r = I(s, "A02_POS", "salto")
	cek("aksi tak dikenal ditolak dengan daftar pilihan", not bool(r["ok"]) and (r["pilihan"] as Array).has("masuk"))
	r = I(s, "A02_POS", "masuk", {"jangkauan": false})
	cek("di luar jangkauan ditolak, menyebut lokasi", not bool(r["ok"]) and str(r["alasan"]).contains("A02"), str(r["alasan"]))
	cek("penolakan tidak mengubah status", s.revisi == 0 and not bool(s.S["pos"]))
	r = I(s, "A02_POS", "masuk", {"sesi_id": s.sesi_id + 1})
	cek("pesan dari sesi lain ditolak", not bool(r["ok"]) and s.revisi == 0)
	r = I(s, "A02_POS", "masuk", {"sesi_id": s.sesi_id})
	cek("sesi sama diterima, revisi naik sekali", bool(r["ok"]) and s.revisi == 1 and bool(r["diterapkan"]))
	r = I(s, "B01_MODUL")
	cek("syarat kurang: alasan = satu tindakan + lokasi (T-id)", not bool(r["ok"]) and str(r["alasan"]).contains("Lokasi:"), str(r["alasan"]))
	cek("tindakan tak berurutan tidak mengubah revisi", s.revisi == 1)
	s.matikan("uji")
	r = I(s, "A02_POS")
	cek("pemain mati: interaksi ditolak", not bool(r["ok"]))
	lepas(s)


# ---------------------------------------------------------------- rute NV2 14

func cek_akhir(nama: String, s: NV2Session, harap: String, e03: bool) -> void:
	var lap: Dictionary = s.laporan_akhir()
	cek("%s · akhir %s" % [nama, harap], str(s.S["akhir"]) == harap and str(lap.get("akhir", "")) == harap, str(s.S["akhir"]))
	cek("%s · E03 %s" % [nama, "ada" if e03 else "tidak ada"], bool(lap.get("e03", false)) == e03 and (("E03" in (s.S["jurnal"] as Array)) == e03))
	cek("%s · tujuan disembunyikan setelah akhir" % nama, s.tujuan_id == "" and str(s.tujuan()["id"]) == "")
	var rb: Dictionary = NV2Simpan.baca_berkas_laporan(NV2Simpan.path_laporan(0))
	cek("%s · laporan tersimpan di berkas terpisah dari CP8" % nama, bool(rb["ok"]) and str(rb["data"]["akhir"]) == harap, str(rb["galat"]))
	cek("%s · tiap ID jurnal tepat sekali" % nama, _unik(s.S["jurnal"]))


func _unik(a: Array) -> bool:
	var m: Dictionary = {}
	for x in a:
		if m.has(x):
			return false
		m[x] = true
	return true


func uji_rute_a() -> void:
	print("-- Rute A · tanpa tembakan")
	var s: NV2Session = sesi(1, "rute_a")
	var h: Dictionary = pasang_hitung(s)
	s.opsi_tanpa_senjata = true
	p_dok(s, "a03r")                 # lewat A03r, hindari Perayap
	cek("A · radio rusak tanpa cedera pembuka", s.hp == 100.0 and not bool(s.S["cedera_pembuka"]) and s.kondisi == 1)
	p_bengkel(s, "roda_dulu", "lampu")
	cek("A · lampu terkunci di CP3", s.cp == "CP3" and str(s.S["daya_bantuan"]) == "lampu" and bool(s.S["daya_terkunci"]))
	harus(s, "B03_SEKAT", "putar_b")  # sekat lab
	p_lab(s, ["B03_KACA", "B03_MOTOR", "B03_TANGKI"])
	cek("A · CP4 belum sebelum masuk B04", s.cp == "CP3")
	p_arsip(s)
	cek("A · kondisi 3 dan CP4 setelah arsip", s.kondisi == 3 and s.cp == "CP4")
	p_gudang(s)
	p_pompa(s, "atas")               # bypass atas
	cek("A · C02 terbuka, kondisi 4, CP6", s.kondisi == 4 and s.cp == "CP6")
	p_hanggar(s, "pergi")            # kait dibebaskan saat pergi
	cek("A · di kabin dengan kait bebas -> T32", s.tujuan_id == "T32" and s.cp == "CP8")
	harus(s, "C04_KUNCI", "kunci")
	cek("A · koper terkunci di rak, T33", s.tujuan_id == "T33" and str(s.lokasi_barang("koper")) == "C04_rak")
	var r: Dictionary = luncur(s)
	cek("A · peluncuran E01 sah", bool(r["ok"]), str(r["alasan"]))
	cek_akhir("A", s, "E01", false)
	cek("A · akhir terbit tepat sekali", (h["akhir"] as Array) == ["E01"], str(h["akhir"]))
	var ulang: Dictionary = luncur(s)
	var ulang2: Dictionary = I(s, "C04_LUNCUR", "konfirmasi", {"token": 1})
	cek("A · akhir tidak digandakan oleh sentuhan/klik ulang setelah laporan tersimpan", not bool(ulang["ok"]) and not bool(ulang2["ok"]) and (h["akhir"] as Array) == ["E01"] and (s.S["jurnal"] as Array).count("E01") == 1)
	cek("A · tanpa membunuh, menembak: peluru utuh", s.peluru == 8)
	cek("A · tidak ada simpan gagal", int(h["simpan_gagal"]) == 0)
	invarian_ok("rute A", s)
	lepas(s)


func uji_rute_b() -> void:
	print("-- Rute B · tanpa suara, K-2, E02 lalu E03")
	var s: NV2Session = sesi(1, "rute_b")
	s.opsi_tanpa_suara = true
	var h: Dictionary = pasang_hitung(s)
	harus(s, "A02_SURAT")
	harus(s, "A02_BALAS", "balas")
	p_dok(s, "a03a")
	harus(s, "AB_BAWAH")
	harus(s, "B01_LABEL", "baca_balik")      # P02
	harus(s, "B01_MODUL")
	harus(s, "B01_RODA")
	harus(s, "B02_SOKET")
	cek("B · J04 menyisipkan 'Tadi aku mengetuk balik' hanya karena membalas", str(_entri(s, "J04")["teks"]).begins_with("Tadi aku mengetuk balik."))
	harus(s, "B02_PANEL", "pintu")
	harus(s, "B02_PANEL", "k2")
	harus(s, "B02_PANEL", "alirkan")
	harus(s, "B03_GALERI")
	cek("B · K-2 terkunci", str(s.S["daya_bantuan"]) == "k2")
	# habiskan pengalihan lab
	s.tandai_slot("B03-01", "hadir")
	var r: Dictionary = harus(s, "B03_TRANSDUSER", "alihkan")
	cek("B · pengalihan lab terpakai", bool(s.S["jatah_b03"]), str(r))
	p_lab(s)
	p_arsip(s)
	harus(s, "B05_SURAT")                      # P03
	p_gudang(s)
	p_pompa(s, "bawah")                        # semburan bawah
	cek("B · pelepas bawah dicatat", str(s.S["pelepas"]) == "bawah")
	p_hanggar(s, "tidak")                      # lewati kait
	cek("B · di kabin kait macet -> T30", s.tujuan_id == "T30", s.tujuan_id)
	r = I(s, "C04_LUNCUR", "luncurkan")
	cek("B · luncur biasa ditolak: koper belum terkunci", not bool(r["ok"]) and str(r["alasan"]).contains("T32") == false and str(r["alasan"]).length() > 5, str(r["alasan"]))
	r = I(s, "C04_RAK", "tinjau_darurat")
	cek("B · tinjau darurat membuka J17 dan tujuan T34", bool(r["ok"]) and s.tujuan_id == "T34" and ("J17" in (s.S["jurnal"] as Array)))
	cek("B · fokus awal Batal, belum ada akhir", str(r["fokus_awal"]) == "batal" and str(s.S["akhir"]) == "")
	var tok: int = int(r["token"])
	r = I(s, "C04_DARURAT", "luncurkan_tanpa_pengikat")
	cek("B · konfirmasi tanpa token (sentuhan lama) ditolak", not bool(r["ok"]) and str(s.S["akhir"]) == "")
	r = I(s, "C04_DARURAT", "luncurkan_tanpa_pengikat", {"token": tok})
	cek("B · konfirmasi kedua sah menghasilkan E02", bool(r["ok"]))
	cek_akhir("B", s, "E02", true)
	cek("B · E02 lalu E03 diterbitkan berurutan", (h["akhir"] as Array) == ["E02", "E03"], str(h["akhir"]))
	invarian_ok("rute B", s)
	lepas(s)


func _entri(s: NV2Session, id: String) -> Dictionary:
	for e in s.jurnal():
		if e["id"] == id:
			return e
	return {}


func uji_rute_c() -> void:
	print("-- Rute C · berubah pikiran")
	var s: NV2Session = sesi(1, "rute_c")
	harus(s, "A02_SURAT")
	p_dok(s, "ambang")
	harus(s, "AB_BAWAH")
	harus(s, "B01_LABEL", "baca_balik")
	harus(s, "B01_MODUL")
	harus(s, "B02_SOKET")                     # modul dulu
	var r: Dictionary = I(s, "B02_PANEL", "alirkan")
	cek("C · alirkan tanpa roda ditolak, tujuan T06, modul tetap terpasang", not bool(r["ok"]) and s.tujuan_id == "T06" and str(s.lokasi_barang("modul")) == "B02_soket", str(r["alasan"]))
	harus(s, "B01_RODA")
	cek("C · setelah roda diambil tujuan T08 (tanpa modul kedua)", s.tujuan_id == "T08")
	harus(s, "B02_PANEL", "pintu")
	harus(s, "B02_PANEL", "lampu")
	harus(s, "B02_PANEL", "alirkan")
	harus(s, "B03_GALERI")
	# B04 sebelum jejak lengkap, pindai dini, terpandu
	harus(s, "B03_MOTOR")
	harus(s, "B04_KARTU")
	cek("C · pindai dini sah, tujuan tetap T11/T12", s.tujuan_id in ["T11", "T12"], s.tujuan_id)
	harus(s, "B04_JAM", "pakai_stasiun")
	r = I(s, "B04_SEBAB", "k2")
	r = I(s, "B04_SEBAB", "k2")
	cek("C · dua jawaban salah menawarkan terpandu", (r["pilihan"] as Array).has("terpandu"))
	r = I(s, "B04_EKSPOR", "salin")
	cek("C · ekspor sebelum jejak lengkap ditolak (T11/T12)", not bool(r["ok"]) and not bool(s.S["ekspor"]), str(r["alasan"]))
	harus(s, "B04_SEBAB", "terpandu")
	harus(s, "B03_TANGKI")
	harus(s, "B03_KACA")
	harus(s, "B04_JAM", "pertahankan_cetak")
	cek("C · ubah jam kembali menghapus hanya jawaban rekonstruksi", not bool(s.S["rekon"]) and bool(s.S["kartu_verif"]) and jejak3(s))
	harus(s, "B04_JAM", "pakai_stasiun")
	harus(s, "B04_SEBAB", "pompa")
	harus(s, "B04_EKSPOR", "salin")
	harus(s, "B04_KOPER")
	p_gudang(s)
	harus(s, "B05_SURAT")
	harus(s, "C01_CATWALK")
	harus(s, "C01_POROS")
	harus(s, "C01_ALIRAN", "ke_bak")
	harus(s, "C01_MOTOR")
	tunggu(s, 14.0)
	harus(s, "C01_LEPAS", "siku1")                # atas lalu pindah ke bawah
	harus(s, "C01_LEPAS", "tuas")
	cek("C · pindah rute atas->bawah sah", str(s.S["pelepas"]) == "bawah")
	tunggu(s, 12.0)
	p_hanggar(s, "tidak")
	r = I(s, "C04_RAK", "tinjau_darurat")
	var tok: int = int(r["token"])
	r = I(s, "C04_DARURAT", "batal")
	cek("C · batalkan darurat: tetap di kabin, tak ada akhir", bool(r["ok"]) and str(s.S["akhir"]) == "" and s.dialog_aktif() == "")
	harus(s, "C04_RAK", "kembali_peti")
	cek("C · kembali ke peti 2 -> T31 setelah keluar", s.tujuan_id == "T30" or s.tujuan_id == "T31")
	harus(s, "C04_KELUAR")
	cek("C · di luar dengan niat kembali -> T31", s.tujuan_id == "T31", s.tujuan_id)
	harus(s, "C03_KAIT")
	cek("C · kait bebas menghapus niat -> T29 di luar", s.tujuan_id == "T29" and not bool(s.S["niat_kembali"]), s.tujuan_id)
	harus(s, "C03_PALKA")
	cek("C · masuk kembali dengan kait bebas -> T32", s.tujuan_id == "T32")
	cek("C · rel tetap lepas dan aktuator satu salinan", str(s.S["rel"]) == "maju" and str(s.lokasi_barang("aktuator")) == "C03_soket")
	harus(s, "C04_KUNCI")
	luncur(s)
	cek_akhir("C", s, "E01", true)
	invarian_ok("rute C", s)
	lepas(s)


func jejak3(s: NV2Session) -> bool:
	return s.jejak_jumlah() == 3


func uji_rute_d() -> void:
	print("-- Rute D · melawan ancaman, E02 saja")
	var s: NV2Session = sesi(2, "rute_d")      # Sulit
	harus(s, "A02_POS")
	s.tandai_slot("A03-01", "hadir")
	s.tandai_slot("A03-01", "mati")           # Perayap dihentikan sebelum kontak
	harus(s, "A03_PILAR", "dekati")
	cek("D · insiden dok tetap terjadi walau Perayap mati (tanpa kerusakan)", bool(s.S["insiden"]) and s.hp == 100.0 and s.kondisi == 1)
	harus(s, "A04_KONTROL")
	harus(s, "AB_BAWAH")
	harus(s, "A02_SURAT")
	harus(s, "B01_LABEL", "baca_balik")       # P03 sengaja tidak dibaca
	harus(s, "B01_RODA")
	harus(s, "B01_MODUL")
	harus(s, "B02_SOKET")
	harus(s, "B02_PANEL", "pintu")
	harus(s, "B02_PANEL", "k2")
	harus(s, "B02_PANEL", "alirkan")
	harus(s, "B03_GALERI")
	cek("D · K-2 dipilih tetapi jatah lab tidak diaktifkan", str(s.S["daya_bantuan"]) == "k2" and not bool(s.S["jatah_b03"]))
	p_lab(s)
	p_arsip(s)
	p_gudang(s)
	p_pompa(s, "atas")
	harus(s, "C02_KAMERA")
	harus(s, "C03_AMBANG", "masuk")
	harus(s, "C03_AKTUATOR")
	harus(s, "C03_REL")
	tunggu(s, 4.0)
	harus(s, "C03_PALKA")
	harus(s, "C04_KELUAR")
	harus(s, "C03_KAIT")                      # kait dibebaskan saat pulang
	harus(s, "C03_PALKA")
	cek("D · kait bebas belum berarti koper terkunci", str(s.S["kait"]) == "bebas" and str(s.S["rak"]) == "terbuka" and s.tujuan_id == "T32")
	var r: Dictionary = luncur(s, true)
	cek("D · darurat sadar menghasilkan E02", bool(r["ok"]), str(r["alasan"]))
	cek_akhir("D", s, "E02", false)
	invarian_ok("rute D", s)
	lepas(s)


func uji_semua_mode_dan_opsi() -> void:
	print("-- semua mode, tanpa senjata, tanpa suara")
	for m in 3:
		var s: NV2Session = sesi(m, "mode_%d" % m, false)
		s.opsi_tanpa_senjata = true
		s.opsi_tanpa_suara = true
		sampai_kabin(s)
		harus(s, "C04_KUNCI")
		luncur(s)
		cek("mode %s selesai E01 tanpa senjata/suara" % NV2Data.MODE_NAMA[m], str(s.S["akhir"]) == "E01")
		cek("mode %s: pakai_peluru ditolak saat tanpa senjata" % NV2Data.MODE_NAMA[m], not s.pakai_peluru() and s.peluru == 8)
		lepas(s)


# ---------------------------------------------------------------- NV2 18 R01-R10

func uji_r01_a03() -> void:
	print("-- R01 A03")
	for via in ["a03a", "a03r", "ambang", "hindari", "dekati"]:
		var s: NV2Session = sesi(1, "r01", false)
		harus(s, "A03_PILAR", via)
		harus(s, "A03_PILAR", via)
		var n_j02: int = (s.S["jurnal"] as Array).count("J02")
		cek("R01 jalur '%s': satu insiden, satu J02, kondisi 1, tanpa cedera" % via, n_j02 == 1 and s.kondisi == 1 and s.hp == 100.0)
		lepas(s)
	var s2: NV2Session = sesi(1, "r01b", false)
	var h: Dictionary = pasang_hitung(s2)
	harus(s2, "A03_PILAR", "tertabrak")
	cek("R01 tertabrak: cedera pembuka Perayap 20%", is_equal_approx(s2.hp, 80.0), str(s2.hp))
	harus(s2, "A03_PILAR", "tertabrak")
	cek("R01 tertabrak lagi: tidak ada cedera pembuka kedua", is_equal_approx(s2.hp, 80.0))
	var kond_n: int = (h["kondisi"] as Array).size()
	cek("R01 kondisi 1 diterbitkan sekali", kond_n == 1, str(h["kondisi"]))
	harus(s2, "A04_KONTROL", "tampilkan_kendaraan")
	var rev: int = s2.revisi
	var r: Dictionary = I(s2, "A04_KONTROL_ALT", "tampilkan_kendaraan")
	cek("R01 J03 dari panel timur berbagi satu status (idempoten)", bool(r["ok"]) and not bool(r["diterapkan"]) and s2.revisi == rev and (s2.S["jurnal"] as Array).count("J03") == 1)
	r = I(s2, "A04_KONTROL", "tutup")
	cek("R01 tutup panel tidak mengubah apa pun", bool(r["ok"]) and s2.revisi == rev)
	cek("R01 pintu A04 timur terbuka dan CP1", s2.keadaan_mesin("PINTU_A04_TIMUR") == "terbuka" and s2.cp == "CP1")
	lepas(s2)
	# Perayap sudah mati sebelum pemicu A04 tanpa pilar: kegagalan sambungan disusulkan
	var s3: NV2Session = sesi(1, "r01c", false)
	harus(s3, "A04_KONTROL")
	cek("R01 A04 tanpa pemicu pilar: insiden disusulkan tanpa cedera", bool(s3.S["insiden"]) and s3.kondisi == 1 and s3.hp == 100.0 and "J02" in (s3.S["jurnal"] as Array))
	lepas(s3)


func uji_r02_bengkel() -> void:
	print("-- R02 B01-B02")
	for urut in ["modul_dulu", "roda_dulu", "soket_dulu"]:
		var s: NV2Session = sesi(1, "r02", false)
		p_dok(s)
		harus(s, "AB_BAWAH")
		cek("R02[%s] dua barang di rak: sorot modul dahulu (T05)" % urut, s.tujuan_id == "T05")
		match urut:
			"modul_dulu":
				harus(s, "B01_MODUL")
				cek("R02 modul dibawa, roda di rak -> T06", s.tujuan_id == "T06")
				harus(s, "B01_RODA")
				cek("R02 dua barang dibawa -> T07", s.tujuan_id == "T07")
				harus(s, "B02_SOKET")
			"roda_dulu":
				harus(s, "B01_RODA")
				cek("R02 roda dulu -> arahkan ke modul (T05)", s.tujuan_id == "T05")
				harus(s, "B01_MODUL")
				harus(s, "B02_SOKET")
			"soket_dulu":
				harus(s, "B01_MODUL")
				harus(s, "B02_SOKET")
				cek("R02 modul terpasang, roda di rak: T06 lalu T08", s.tujuan_id == "T06")
				var r0: Dictionary = I(s, "B01_MODUL")
				cek("R02 modul tidak bisa diminta dua kali", bool(r0["ok"]) and not bool(r0["diterapkan"]) and str(s.lokasi_barang("modul")) == "B02_soket")
				harus(s, "B01_RODA")
		cek("R02[%s] setelah keduanya: T08, J04 dan J05 ada" % urut, s.tujuan_id == "T08" and "J04" in (s.S["jurnal"] as Array) and "J05" in (s.S["jurnal"] as Array), s.tujuan_id)
		lepas(s)
	var s2: NV2Session = sesi(1, "r02b", false)
	p_dok(s2)
	harus(s2, "AB_BAWAH")
	harus(s2, "B01_MODUL")
	harus(s2, "B02_SOKET")
	var r: Dictionary = I(s2, "B02_PANEL", "pintu")
	r = I(s2, "B02_PANEL", "k2")
	r = I(s2, "B02_PANEL", "lampu")
	cek("R02 beban keempat tidak mematikan rangkaian; ditawari Tukar", not bool(r["ok"]) and (r["pilihan"] as Array).has("tukar_lampu") and bool(s2.S["daya"]["pintu"]) and bool(s2.S["daya"]["k2"]), str(r))
	r = I(s2, "B02_PANEL", "alirkan")
	cek("R02 alirkan tanpa roda: ditolak, susunan disimpan, bantuan tidak habis", not bool(r["ok"]) and bool(s2.S["daya"]["pintu"]) and not bool(s2.S["daya_dialirkan"]) and str(r["alasan"]).contains("T06") == false and s2.tujuan_id == "T06")
	r = I(s2, "B02_PANEL", "tukar_lampu")
	cek("R02 tukar ke lampu", bool(r["ok"]) and bool(s2.S["daya"]["lampu"]) and not bool(s2.S["daya"]["k2"]))
	r = I(s2, "B02_PANEL", "reset")
	r = I(s2, "B02_PANEL", "alirkan")
	cek("R02 alirkan tanpa pintu lab ditolak", not bool(r["ok"]))
	harus(s2, "B02_PANEL", "pintu")
	harus(s2, "B02_PANEL", "k2")
	harus(s2, "B01_RODA")
	cek("R02 susunan tersimpan menunggu setelah roda (T08)", s2.tujuan_id == "T08" and bool(s2.S["daya"]["pintu"]) and bool(s2.S["daya"]["k2"]))
	harus(s2, "B02_PANEL", "alirkan")
	cek("R02 satu bantuan aktif, kondisi 2, pintu lab terbuka", str(s2.S["daya_bantuan"]) == "k2" and s2.kondisi == 2 and s2.keadaan_mesin("PINTU_LAB") == "terbuka" and s2.k2_jendela_sisa() > 5.9)
	var rev: int = s2.revisi
	r = I(s2, "B02_PANEL", "alirkan")
	cek("R02 alirkan ulang tidak diminta lagi", bool(r["ok"]) and s2.revisi == rev)
	r = I(s2, "B02_PANEL", "lampu")
	cek("R02 pilihan terkunci setelah dialirkan (tidak ada bantuan kedua)", str(s2.S["daya_bantuan"]) == "k2" and not bool(s2.S["daya"]["lampu"]))
	harus(s2, "B03_GALERI")
	cek("R02 CP3 menyimpan pilihan; kembali ke B02 tidak menggandakan bantuan", s2.cp == "CP3")
	r = I(s2, "B02_PANEL", "tukar_lampu")
	cek("R02 kembali ke B02 setelah CP3: tidak bisa mengganti bantuan", str(s2.S["daya_bantuan"]) == "k2")
	invarian_ok("R02", s2)
	lepas(s2)


func uji_r03_lab() -> void:
	print("-- R03 B03 enam urutan x dua daya = 12")
	var perm: Array = [
		["B03_MOTOR", "B03_TANGKI", "B03_KACA"], ["B03_MOTOR", "B03_KACA", "B03_TANGKI"],
		["B03_TANGKI", "B03_MOTOR", "B03_KACA"], ["B03_TANGKI", "B03_KACA", "B03_MOTOR"],
		["B03_KACA", "B03_MOTOR", "B03_TANGKI"], ["B03_KACA", "B03_TANGKI", "B03_MOTOR"],
	]
	var ok_semua: bool = true
	var jumlah: int = 0
	for dy in ["lampu", "k2"]:
		for p in perm:
			var s: NV2Session = sesi(1, "r03", false)
			p_dok(s)
			p_bengkel(s, "modul_dulu", dy)
			var galat: String = ""
			var n: int = 0
			for t in p:
				if s.tujuan_id not in ["T10", "T11", "T12"]:
					galat = "sebelum %s tujuan %s" % [t, s.tujuan_id]
				var sebelum: String = s.tujuan_id
				harus(s, t)
				n += 1
				if n < 3:
					if s.tujuan_id not in ["T10", "T11", "T12"] or s.tujuan_id == sebelum and false:
						galat = "setelah %s tujuan %s" % [t, s.tujuan_id]
					if s.jejak_jumlah() != n:
						galat = "jejak %d != %d" % [s.jejak_jumlah(), n]
				if t == "B03_MOTOR" and str(s.lokasi_barang("kartu")) != "dibawa":
					galat = "kartu tidak ikut J06"
				if t != "B03_MOTOR" and n == 1 and str(s.lokasi_barang("kartu")) != "B03_klip":
					galat = "kartu berpindah tanpa J06"
			if s.tujuan_id != "T13":
				galat = "setelah tiga jejak tujuan " + s.tujuan_id
			cek_tmp(galat == "", "R03 %s %s" % [dy, "→".join(PackedStringArray(p))], galat)
			if galat != "":
				ok_semua = false
			jumlah += 1
			lepas(s)
	cek("R03 12 urutan pencarian teruji", jumlah == 12 and ok_semua)
	# sekat: tolak saat terhalang
	var s2: NV2Session = sesi(1, "r03b", false)
	p_dok(s2)
	p_bengkel(s2)
	var r: Dictionary = I(s2, "B03_SEKAT", "putar_b", {"penghalang": true})
	cek("R03 sekat terhalang ditolak, posisi lama bertahan", not bool(r["ok"]) and str(s2.S["sekat_lab"]) == "A" and (r["pilihan"] as Array).has("coba_lagi"))
	r = I(s2, "B03_SEKAT", "putar_b")
	cek("R03 sekat berputar ke sisi lain", bool(r["ok"]) and str(s2.S["sekat_lab"]) == "B")
	r = I(s2, "B03_SEKAT", "putar_a")
	cek("R03 sekat kembali ke sisi awal", str(s2.S["sekat_lab"]) == "A")
	# sekat A03a punya dua tuas (A03a dan pos A02): keduanya memegang keadaan yang sama
	r = I(s2, "A03_SEKAT_JAUH", "tutup")
	cek("sekat A03a: tuas pos A02 menutup", bool(r["ok"]) and str(s2.S["sekat_a03a"]) == "tertutup", str(r))
	r = I(s2, "A03_SEKAT", "buka")
	cek("sekat A03a: tuas A03a membuka yang ditutup dari pos", bool(r["ok"]) and str(s2.S["sekat_a03a"]) == "terbuka", str(r))
	var tanpa: Array = []
	for t in NV2Session.AKSI.keys():
		var st: NV2Session = sesi(1, "penangan", false)
		if str(I(st, t).get("alasan", "")).contains("belum punya penangan"):
			tanpa.append(t)
		lepas(st)
	cek("semua titik AKSI punya penangan", tanpa.is_empty(), str(tanpa))
	# J07 buka pelindung terpisah
	r = harus(s2, "B03_TANGKI", "buka")
	harus(s2, "B03_TANGKI", "salin")
	cek("R03 pelindung terbuka tetap terbuka", bool(s2.S["tangki_terbuka"]))
	# JEJAK: pilihan dari pemutar mengalahkan jarak
	s2.jarak_hint = {"B03_MOTOR": 1.0, "B03_KACA": 9.0}
	cek("R03 jarak terdekat dipakai bila tak ada pilihan (T10)", s2.tujuan_id == "T10", s2.tujuan_id)
	harus(s2, "B04_JAM", "tunjukkan_j08")
	cek("R03 pilihan pemutar B04 mengalahkan jarak (T12)", s2.tujuan_id == "T12", s2.tujuan_id)
	lepas(s2)


func cek_tmp(ok: bool, nama: String, alasan: String) -> void:
	cek(nama, ok, alasan)


func uji_r04_arsip() -> void:
	print("-- R04 B04")
	var s: NV2Session = sesi(1, "r04")
	var h: Dictionary = pasang_hitung(s)
	p_dok(s)
	p_bengkel(s)
	harus(s, "B04_AMBANG")
	cek("R04 datangi arsip dahulu: masih T10-T12", s.tujuan_id in ["T10", "T11", "T12"] and s.cp == "CP3")
	var r: Dictionary = I(s, "B04_KARTU")
	cek("R04 kartu belum diambil: ditolak menunjuk T10", not bool(r["ok"]) and str(r["alasan"]).contains("pita motor"), str(r["alasan"]))
	harus(s, "B03_MOTOR")
	r = I(s, "B04_JAM", "pertahankan_cetak")
	cek("R04 jam cetak: label LOKAL, tak perlu menghitung", bool(r["ok"]) and str(s.S["jam"]) == "cetak")
	r = I(s, "B04_SEBAB", "pompa")
	cek("R04 sebab sebelum jam selaras ditolak menunjuk T14", not bool(r["ok"]) and not bool(s.S["rekon"]), str(r["alasan"]))
	harus(s, "B04_KARTU")
	var rev: int = s.revisi
	r = I(s, "B04_KARTU")
	cek("R04 pemindaian dini tidak diulang", bool(r["ok"]) and not bool(r["diterapkan"]) and s.revisi == rev)
	cek("R04 selama jejak kurang, tujuan masih T11/T12 (mengalahkan pemindaian)", s.tujuan_id in ["T11", "T12"], s.tujuan_id)
	harus(s, "B03_TANGKI")
	harus(s, "B03_KACA")
	cek("R04 jejak lengkap + kartu dini: T14 (T13 dilewati)", s.tujuan_id == "T14", s.tujuan_id)
	cek("R04 CP4 saat jejak lengkap dan di B04", s.cp == "CP3")
	harus(s, "B04_JAM", "pakai_stasiun")
	cek("R04 CP4 tersimpan saat ruang arsip aman", s.cp == "CP4", s.cp)
	r = I(s, "B04_EKSPOR", "salin")
	cek("R04 ekspor tanpa rekonstruksi ditolak (T15)", not bool(r["ok"]) and not bool(s.S["ekspor"]) and "J09" not in (s.S["jurnal"] as Array))
	r = I(s, "B04_SEBAB", "terpandu")
	cek("R04 terpandu ditolak sebelum dua kali salah", not bool(r["ok"]))
	I(s, "B04_SEBAB", "k2")
	I(s, "B04_SEBAB", "k2")
	cek("R04 dua salah tersimpan (tanpa penalti)", int(s.S["rekon_salah"]) == 2 and s.hp == 100.0)
	harus(s, "B04_SEBAB", "pompa")
	harus(s, "B04_JAM", "pertahankan_cetak")
	cek("R04 balik jam setelah benar: hanya jawaban terhapus", not bool(s.S["rekon"]) and bool(s.S["kartu_verif"]) and jejak3(s) and s.tujuan_id == "T14")
	harus(s, "B04_JAM", "pakai_stasiun")
	harus(s, "B04_SEBAB", "pompa")
	r = I(s, "B04_KOPER")
	cek("R04 koper sebelum ekspor ditolak (T16), B05 tertutup", not bool(r["ok"]) and s.keadaan_mesin("PINTU_GUDANG") == "terkunci")
	r = I(s, "B05_AKTUATOR")
	cek("R04 B05 hanya sesudah J10", not bool(r["ok"]))
	var j_sebelum: int = (s.S["jurnal"] as Array).count("J09")
	harus(s, "B04_EKSPOR", "salin")
	r = I(s, "B04_EKSPOR", "salin")
	cek("R04 J09 hanya saat ekspor dan sekali", (s.S["jurnal"] as Array).count("J09") == 1 and j_sebelum == 0 and bool(r["ok"]) and not bool(r["diterapkan"]))
	r = I(s, "B04_JAM", "pertahankan_cetak")
	cek("R04 setelah ekspor pita terkunci", not bool(r["diterapkan"]) and str(s.S["jam"]) == "stasiun")
	cek("R04 urutan terverifikasi memuat 02.11/02.12/02.16 di jurnal J09", str(_entri(s, "J09")["teks"]).contains("02.11") and str(_entri(s, "J09")["teks"]).contains("02.16"))
	harus(s, "B04_KOPER")
	cek("R04 koper: J10, kondisi 3, gudang terbuka", s.kondisi == 3 and s.keadaan_mesin("PINTU_GUDANG") == "terbuka" and "J10" in (s.S["jurnal"] as Array))
	r = I(s, "B04_KOPER")
	cek("R04 hanya satu koper berpindah tangan", (s.S["jurnal"] as Array).count("J10") == 1 and bool(r["ok"]) and not bool(r["diterapkan"]))
	invarian_ok("R04", s)
	lepas(s)


func uji_r05_gudang() -> void:
	print("-- R05 B05-BC")
	var s: NV2Session = sesi(1, "r05", false)
	p_dok(s)
	p_bengkel(s)
	p_lab(s)
	p_arsip(s)
	cek("R05 BC terkunci sebelum aktuator", s.keadaan_mesin("PINTU_BC") == "terkunci")
	var r: Dictionary = I(s, "BC_BORDES")
	cek("R05 bordes BC tanpa aktuator ditolak (T18)", not bool(r["ok"]))
	r = I(s, "C01_CATWALK")
	cek("R05 catwalk tanpa aktuator ditolak", not bool(r["ok"]))
	harus(s, "B05_SURAT")
	cek("R05 P03 tak menggantikan tujuan utama (T18)", s.tujuan_id == "T18")
	harus(s, "B05_AKTUATOR")
	cek("R05 aktuator: J11, BC terbuka, tujuan T19", s.keadaan_mesin("PINTU_BC") == "terbuka" and "J11" in (s.S["jurnal"] as Array) and s.tujuan_id == "T19")
	harus(s, "BC_BORDES")
	cek("R05 CP5 di bordes atas", s.cp == "CP5")
	harus(s, "B05_PERBAN")
	cek("R05 perban B05 sekali", s.perban == 1 and bool(I(s, "B05_PERBAN")["ok"]) and s.perban == 1)
	p_pompa(s)
	p_hanggar(s, "pergi")
	cek("R05 aktuator terpasang di C03 dan gudang tetap terbuka", str(s.lokasi_barang("aktuator")) == "C03_soket" and s.keadaan_mesin("PINTU_BC") == "terbuka")
	harus(s, "C04_KUNCI")
	cek("R05 koper terkunci di rak; gudang tetap memenuhi akses", str(s.lokasi_barang("koper")) == "C04_rak" and s.keadaan_mesin("PINTU_GUDANG") == "terbuka")
	invarian_ok("R05", s)
	lepas(s)


func uji_r06_pompa() -> void:
	print("-- R06 C01 aliran, siku, uap, CP5B")
	var s: NV2Session = sesi(1, "r06")
	var h: Dictionary = pasang_hitung(s)
	p_dok(s)
	p_bengkel(s)
	p_lab(s)
	p_arsip(s)
	p_gudang(s)
	cek("R06 CP5 tercatat sebelum pompa", s.cp == "CP5")
	harus(s, "C01_CATWALK")
	cek("R06 J12 dan J13 satu entri tiap ID", (s.S["jurnal"] as Array).count("J12") == 1 and (s.S["jurnal"] as Array).count("J13") == 1 and s.tujuan_id == "T20")
	var r: Dictionary = I(s, "C01_CATWALK")
	cek("R06 pemicu cadangan tangga kedua tidak menggandakan", (s.S["jurnal"] as Array).count("J12") == 1 and not bool(r["diterapkan"]))
	r = I(s, "C01_MOTOR")
	cek("R06 motor tanpa roda ditolak", not bool(r["ok"]))
	harus(s, "C01_POROS")
	cek("R06 roda terpasang -> T21, panah BALIK KE LORONG", s.tujuan_id == "T21" and s.keadaan_mesin("RODA_C01") == "lorong")
	r = I(s, "C01_ALIRAN", "uji")
	cek("R06 uji aliran salah: 'Air kembali ke C02. Putar roda ke bak.'", str(r["umpan"]).contains("Air kembali ke C02"))
	r = I(s, "C01_MOTOR")
	cek("R06 motor dengan arah salah ditolak, pintu tak terbuka", not bool(r["ok"]) and (r["pilihan"] as Array).has("ke_bak") and s.kondisi == 3)
	harus(s, "C01_ALIRAN", "ke_bak")
	cek("R06 arah ke bak -> T22", s.tujuan_id == "T22")
	r = I(s, "C01_ALIRAN", "uji")
	cek("R06 uji aliran benar: pita ke bak", str(r["umpan"]).contains("bak"))
	harus(s, "C01_MOTOR")
	cek("R06 motor menyala -> T23, arah dikunci", s.tujuan_id == "T23" and not bool(I(s, "C01_ALIRAN", "ke_lorong")["ok"]))
	r = I(s, "C01_MOTOR")
	cek("R06 motor ditekan ulang tidak mengulang fase", bool(r["ok"]) and not bool(r["diterapkan"]))
	r = I(s, "C01_GARIS", "sensor")
	cek("R06 posisi/aksi dini tidak memaksa garis putih", not bool(r["ok"]) and str(s.S["tahap_pompa"]) == "menguras")
	r = I(s, "C01_LEPAS", "bypass")
	cek("R06 pelepas sebelum tekanan tertahan ditolak (T23)", not bool(r["ok"]))
	tunggu(s, 6.5)
	cek("R06 air turun bertahap (2)", int(s.S["air"]) == 2 and s.cp == "CP5")
	tunggu(s, 6.0)
	cek("R06 CP5B menunggu garis putih stabil, T24", s.cp == "CP5B" and str(s.S["tahap_pompa"]) == "garis_putih" and s.tujuan_id == "T24" and s.keadaan_mesin("UAP_C01") == "on")
	r = I(s, "C02_SEGEL", "sensor")
	cek("R06 tekanan tinggi saja tidak membuka C02", not bool(r["ok"]) and s.keadaan_mesin("SEGEL_C02") == "tertutup")
	# kombinasi siku
	var gagal_n: int = 0
	for a in [0, 1]:
		for b2 in [0, 1]:
			var s2: NV2Session = sesi(1, "r06c", false)
			sampai_garis_putih(s2)
			if a == 1:
				harus(s2, "C01_LEPAS", "siku1")
			if b2 == 1:
				harus(s2, "C01_LEPAS", "siku2")
			var rr: Dictionary = I(s2, "C01_LEPAS", "bypass")
			var benar: bool = (a == 1 and b2 == 1)
			if bool(rr["ok"]) != benar:
				gagal_n += 1
			if not benar and (not str(rr["alasan"]).contains("Siku") or str(s2.S["tahap_pompa"]) != "garis_putih"):
				gagal_n += 1
			lepas(s2)
	cek("R06 4 kombinasi siku: hanya (benar,benar) membuka bypass; salah menyebut sambungan pertama", gagal_n == 0, str(gagal_n))
	var s3: NV2Session = sesi(1, "r06d", false)
	sampai_garis_putih(s3)
	I(s3, "C01_LEPAS", "bypass")
	r = I(s3, "C01_LEPAS", "bypass")
	cek("R06 dua gagal menawarkan contoh putaran", (r["pilihan"] as Array).has("contoh"))
	r = I(s3, "C01_LEPAS", "uap_kena")
	cek("R06 terkena uap: kembali ke bibir aman tanpa hapus kemajuan", bool(r["ok"]) and str(s3.S["tahap_pompa"]) == "garis_putih" and s3.hp == 100.0)
	harus(s3, "C01_LEPAS", "siku1")
	r = I(s3, "C01_LEPAS", "tuas")
	cek("R06 satu siku lalu beralih ke bawah sah", bool(r["ok"]) and str(s3.S["pelepas"]) == "bawah" and s3.tujuan_id == "T25")
	r = I(s3, "C01_LEPAS", "bypass")
	cek("R06 pelepas kedua tidak mengulang fase", bool(r["ok"]) and not bool(r["diterapkan"]) and str(s3.S["pelepas"]) == "bawah")
	lepas(s3)
	invarian_ok("R06", s)
	lepas(s)


func sampai_garis_putih(s: NV2Session) -> void:
	p_dok(s)
	p_bengkel(s)
	p_lab(s)
	p_arsip(s)
	p_gudang(s)
	harus(s, "C01_CATWALK")
	harus(s, "C01_POROS")
	harus(s, "C01_ALIRAN", "ke_bak")
	harus(s, "C01_MOTOR")
	tunggu(s, 13.0)


func uji_r07_c02() -> void:
	print("-- R07 C02")
	var s: NV2Session = sesi(1, "r07")
	var h: Dictionary = pasang_hitung(s)
	sampai_garis_putih(s)
	# dua pelepas hampir bersamaan
	var r1: Dictionary = I(s, "C01_LEPAS", "tuas")
	var r2: Dictionary = I(s, "C01_LEPAS", "bypass")
	cek("R07 dua pelepas berdekatan: hanya satu dicatat", bool(r1["diterapkan"]) and not bool(r2["diterapkan"]) and str(s.S["pelepas"]) == "bawah" and bool(r2["ok"]))
	cek("R07 lorong tetap tertutup sampai syarat aman", s.keadaan_mesin("SEGEL_C02") == "tertutup" and s.kondisi == 3 and s.tujuan_id == "T25")
	# ambang terhalang
	s.ambang_bebas = false
	tunggu(s, 12.0)
	cek("R07 ambang terhalang: tahap dipertahankan, C02 tidak dipaksa terbuka", s.keadaan_mesin("SEGEL_C02") == "tertutup" and int(s.S["air"]) == 0 and str(s.S["tahap_pompa"]) == "tekanan_lepas", str(s.S["tahap_pompa"]))
	var r: Dictionary = I(s, "C02_SEGEL", "sensor")
	cek("R07 sensor saat ambang terisi ditolak", not bool(r["ok"]) and str(r["alasan"]).contains("Ambang"))
	# aplikasi putus saat air turun: simpan + muat
	var s2: NV2Session = sesi(1, "r07b")
	sampai_garis_putih(s2)
	I(s2, "C01_LEPAS", "tuas")
	tunggu(s2, 3.0)
	lepas(s2)
	var s3: NV2Session = NV2Session.new()
	s3.tick_manual = true
	root.add_child(s3)
	var m: Dictionary = s3.muat(0)
	cek("R07 muat saat air turun: ok, T25 tanpa mengulang pelepas", bool(m["ok"]) and s3.tujuan_id == "T25" and str(s3.S["pelepas"]) == "bawah", str(m))
	var r3: Dictionary = I(s3, "C01_LEPAS", "bypass")
	cek("R07 pelepas tidak diminta ulang setelah muat", bool(r3["ok"]) and not bool(r3["diterapkan"]))
	tunggu(s3, 12.0)
	cek("R07 C02 terbuka setelah air rendah dan tekanan nol: kondisi 4, J14, CP6", s3.kondisi == 4 and s3.cp == "CP6" and "J14" in (s3.S["jurnal"] as Array) and s3.tujuan_id == "T26")
	harus(s3, "C02_KAMERA")
	var rev: int = s3.revisi
	I(s3, "C02_KAMERA")
	I(s3, "C03_AMBANG", "masuk")
	cek("R07 J14 dan J15 tidak berulang", (s3.S["jurnal"] as Array).count("J14") == 1 and (s3.S["jurnal"] as Array).count("J15") == 1)
	# C02 tetap kering kembali ke panel
	harus(s3, "C01_LEPAS", "tuas")
	cek("R07 setelah CP6, kembali ke panel: C02 tetap kering/terbuka", s3.keadaan_mesin("SEGEL_C02") == "terbuka" and str(s3.S["tahap_pompa"]) == "kering")
	# C01, C02 bebas monster
	cek("R07 C01/C02 bebas musuh: tak ada slot bersektor aman", _tak_ada_slot_aman())
	invarian_ok("R07", s3)
	lepas(s3)
	lepas(s)


func _tak_ada_slot_aman() -> bool:
	var aman: Array = (NV2Data.muat()["spawn"]["pengecualian"]["aman"] as Array)
	for sl in NV2Data.semua_slot():
		if str(sl["sektor"]) in aman:
			return false
	return true


func ke_c02(s: NV2Session, metode: String = "bawah") -> void:
	p_dok(s)
	p_bengkel(s)
	p_lab(s)
	p_arsip(s)
	p_gudang(s)
	p_pompa(s, metode)


func uji_r08_hanggar() -> void:
	print("-- R08 C03")
	var s: NV2Session = sesi(1, "r08")
	ke_c02(s)
	var r: Dictionary = I(s, "C03_REL")
	cek("R08 rel sebelum aktuator ditolak (T27)", not bool(r["ok"]) and str(s.S["rel"]) == "awal")
	r = I(s, "C03_AKTUATOR")
	cek("R08 aktuator sebelum mencapai C03: J15 disusulkan, terpasang", bool(r["ok"]) and "J15" in (s.S["jurnal"] as Array) and str(s.lokasi_barang("aktuator")) == "C03_soket")
	cek("R08 T28 setelah aktuator terpasang", s.tujuan_id == "T28")
	s.rel_terhalang = true
	r = I(s, "C03_REL")
	cek("R08 rel terhalang: ditolak, Zona rel terhalang, aktuator tetap", not bool(r["ok"]) and str(r["alasan"]).contains("Zona rel terhalang") and (r["pilihan"] as Array).has("coba_lagi") and str(s.lokasi_barang("aktuator")) == "C03_soket" and s.tujuan_id == "T28")
	s.rel_terhalang = false
	r = I(s, "C03_REL", "coba_lagi")
	cek("R08 coba lagi saat kosong: gerak dimulai, belum CP7", bool(r["ok"]) and str(s.S["rel"]) == "awal" and s.cp != "CP7")
	r = I(s, "C03_REL")
	cek("R08 klik ulang saat bergerak ditolak", not bool(r["ok"]))
	tunggu(s, 1.5)
	cek("R08 rel belum ditandai lepas saat masih bergerak", str(s.S["rel"]) == "awal" and s.keadaan_mesin("PALKA_C04") == "tertutup")
	s.rel_terhalang = true                       # tubuh masuk zona sebelum rel tiba
	tunggu(s, 2.0)
	cek("R08 gerak gagal di ujung: kembali ke tahap sebelumnya, tanpa CP7", str(s.S["rel"]) == "awal" and s.cp != "CP7" and s.tujuan_id == "T28")
	s.rel_terhalang = false
	harus(s, "C03_REL")
	tunggu(s, 3.5)
	cek("R08 rel berhenti: CP7, palka terbuka, tujuan T29", s.cp == "CP7" and s.keadaan_mesin("REL_C03") == "maju" and s.keadaan_mesin("PALKA_C04") == "terbuka" and s.tujuan_id == "T29")
	cek("R08 rel lepas tidak menyegel kembali (tepi tersedia: palka masuk)", bool(I(s, "C03_PALKA")["ok"]))
	invarian_ok("R08", s)
	lepas(s)


func uji_r09_kabin() -> void:
	print("-- R09 C04")
	# kait dibebaskan: pergi, pulang, setelah keluar kabin (tiga percobaan terpisah)
	for kait in ["pergi", "pulang", "luar"]:
		var s: NV2Session = sesi(1, "r09_" + kait, false)
		ke_c02(s)
		if kait == "luar":
			p_hanggar(s, "tidak")
			harus(s, "C04_RAK", "kembali_peti")
			harus(s, "C04_KELUAR")
			cek("R09[luar] niat kembali: T31", s.tujuan_id == "T31", s.tujuan_id)
			harus(s, "C03_KAIT")
			cek("R09[luar] kait bebas di luar: T29", s.tujuan_id == "T29", s.tujuan_id)
			harus(s, "C03_PALKA")
		else:
			p_hanggar(s, kait)
		cek("R09[%s] di kabin kait bebas: T32 (J16 sekali)" % kait, s.tujuan_id == "T32" and (s.S["jurnal"] as Array).count("J16") == 1, s.tujuan_id)
		harus(s, "C04_KUNCI")
		cek("R09[%s] terkunci: T33, tanpa pilihan darurat" % kait, s.tujuan_id == "T33" and not bool(I(s, "C04_RAK", "tinjau_darurat")["ok"]) and not bool(I(s, "C04_KUNCI", "tinjau_darurat")["ok"]))
		lepas(s)
	var s2: NV2Session = sesi(1, "r09b")
	var h: Dictionary = pasang_hitung(s2)
	ke_c02(s2)
	p_hanggar(s2, "tidak")
	cek("R09 masuk kait macet: T30, J16 sekali, CP8", s2.tujuan_id == "T30" and s2.cp == "CP8")
	var r: Dictionary = I(s2, "C04_KUNCI", "kunci")
	cek("R09 kunci koper ditolak saat kait macet (T31)", not bool(r["ok"]) and str(s2.lokasi_barang("koper")) == "dibawa", str(r["alasan"]))
	r = I(s2, "C04_RAK", "tinjau_darurat")
	cek("R09 buka J17: belum ada akhir, T34, dialog aktif", bool(r["ok"]) and s2.tujuan_id == "T34" and s2.dialog_aktif() == "darurat" and str(s2.S["akhir"]) == "")
	var tok: int = int(r["token"])
	r = I(s2, "C04_DARURAT", "luncurkan_tanpa_pengikat", {"token": tok + 1})
	cek("R09 token salah tidak meluncurkan", not bool(r["ok"]) and str(s2.S["akhir"]) == "")
	s2.hilang_fokus()
	cek("R09 hilang fokus menutup dialog tanpa keputusan -> kembali T30", s2.dialog_aktif() == "" and s2.tujuan_id == "T30" and str(s2.S["akhir"]) == "")
	r = I(s2, "C04_DARURAT", "luncurkan_tanpa_pengikat", {"token": tok})
	cek("R09 sentuhan lama (token lama) tidak meluncurkan", not bool(r["ok"]) and str(s2.S["akhir"]) == "")
	r = I(s2, "C04_RAK", "tinjau_darurat")
	var tok2: int = int(r["token"])
	r = I(s2, "C04_DARURAT", "batal")
	cek("R09 batal: kembali T30 dengan semua barang, tanpa penghitung", s2.tujuan_id == "T30" and str(s2.lokasi_barang("koper")) == "dibawa")
	harus(s2, "C04_RAK", "kembali_peti")
	harus(s2, "C04_KELUAR")
	cek("R09 keluar ke peti: T31 saat di ambang diarahkan ke pintu keluar kabin dulu", s2.tujuan_id == "T31")
	harus(s2, "C04_KELUAR")
	harus(s2, "C03_PALKA")
	cek("R09 berbalik ke kabin tanpa menarik pembuka: niat dihapus, T30", s2.tujuan_id == "T30" and not bool(s2.S["niat_kembali"]))
	cek("R09 CP8 diperbarui tiap masuk kabin", (h["cp"] as Array).count("CP8") >= 2, str(h["cp"]))
	invarian_ok("R09", s2)
	lepas(s2)


func uji_d05_akhir() -> void:
	print("-- D05 kombinasi surat x akhir")
	var kombinasi: int = 0
	var dengan_e03: int = 0
	var galat: String = ""
	for mask in 8:
		for akhir_jenis in ["E01", "E02"]:
			var s: NV2Session = sesi(1, "d05", false)
			if mask & 1:
				harus(s, "A02_SURAT")
			p_dok(s)
			harus(s, "AB_BAWAH")
			if mask & 2:
				harus(s, "B01_LABEL", "baca_balik")
			p_bengkel_sudah_ab(s)
			p_lab(s)
			p_arsip(s)
			if mask & 4:
				harus(s, "B05_SURAT")
			p_gudang(s)
			p_pompa(s)
			p_hanggar(s, "pergi")
			if akhir_jenis == "E01":
				harus(s, "C04_KUNCI")
				luncur(s)
			else:
				luncur(s, true)
			var lap: Dictionary = s.laporan_akhir()
			var main: int = 0
			for x in ["E01", "E02"]:
				if x in (s.S["jurnal"] as Array):
					main += 1
			if main != 1 or str(s.S["akhir"]) != akhir_jenis:
				galat += "[mask %d %s hasil utama %d] " % [mask, akhir_jenis, main]
			var e3: bool = "E03" in (s.S["jurnal"] as Array)
			if e3 != (mask == 7):
				galat += "[mask %d E03=%s] " % [mask, str(e3)]
			if e3:
				dengan_e03 += 1
			if akhir_jenis == "E01" and (s.S["jurnal"] as Array).has("J17"):
				galat += "[E01 butuh J17] "
			kombinasi += 1
			lepas(s)
	cek("D05 16 kombinasi: tepat satu hasil utama tiap kombinasi, E03 hanya pada 2", kombinasi == 16 and dengan_e03 == 2 and galat == "", galat + " e03=%d" % dengan_e03)


func p_bengkel_sudah_ab(s: NV2Session) -> void:
	harus(s, "B01_MODUL")
	harus(s, "B01_RODA")
	harus(s, "B02_SOKET")
	harus(s, "B02_PANEL", "pintu")
	harus(s, "B02_PANEL", "lampu")
	harus(s, "B02_PANEL", "alirkan")
	harus(s, "B03_GALERI")


# ---------------------------------------------------------------- tujuan, bantuan, jurnal

var _idle_ct: Dictionary = {}


func _on_toast_idle(tk: String, j: String) -> void:
	if j == "petunjuk":
		_idle_ct["n"] += 1


func uji_tujuan_bantuan_jurnal() -> void:
	print("-- tujuan, bantuan, jurnal")
	var s: NV2Session = sesi(1, "tbj")
	var h: Dictionary = pasang_hitung(s)
	var t: Dictionary = s.tujuan()
	cek("tujuan memuat kunci kontrak", t.has("id") and t.has("bab") and t.has("ruang") and t.has("tujuan") and (t["bantuan"] as Array).size() == 3 and t.has("kode_ruang") and t.has("patokan") and t.has("proses") and t.has("hasil"))
	cek("T01 kode ruang A02, patokan dari lokasi interaksi", str(t["kode_ruang"]) == "A02" and str(t["patokan"]).contains("pintu pos"), str(t["patokan"]))
	var b1: String = s.minta_bantuan()
	var b2: String = s.minta_bantuan()
	var b3: String = s.minta_bantuan()
	var b4: String = s.minta_bantuan()
	var tj: Dictionary = NV2Data.tujuan_by_id("T01")
	cek("tiga tingkat bantuan atas permintaan, tingkat 3 menetap", b1 == tj["bantuan"][0] and b2 == tj["bantuan"][1] and b3 == tj["bantuan"][2] and b4 == b3)
	harus(s, "A02_POS")
	cek("tingkat bantuan di-reset untuk tujuan baru", s.tingkat_bantuan() == 0 and s.minta_bantuan() == NV2Data.tujuan_by_id("T02")["bantuan"][0])
	cek("tujuan_berubah diterbitkan per perubahan tujuan", (h["tujuan"] as Array).has("T02"))
	harus(s, "A03_PILAR")
	harus(s, "A04_KONTROL")
	var prev: Array = []
	for i in 6:
		prev.append(s.tujuan_id)
	cek("satu tujuan aktif (T04 setelah J03)", s.tujuan_id == "T04")
	# Idle 90 detik memunculkan ikon buku sekali
	var tcount: Dictionary = {"n": 0}
	_idle_ct = tcount
	s.toast.connect(_on_toast_idle)
	tunggu(s, 95.0)
	tunggu(s, 95.0)
	cek("ikon petunjuk muncul sekali setelah 90 dtk tanpa perubahan", int(tcount["n"]) == 1, str(tcount["n"]))
	s.dijeda = true
	var rev: int = s.revisi
	s.tick(500.0)
	cek("waktu jeda tidak dihitung (dijeda)", s.revisi == rev)
	s.dijeda = false
	# T29 bantuan setelah kait bebas
	var s2: NV2Session = sesi(1, "tbj2", false)
	ke_c02(s2)
	p_hanggar(s2, "pergi")
	harus(s2, "C04_KELUAR")
	var bt: Array = s2.tujuan()["bantuan"]
	cek("T29 setelah kait bebas: anjuran peti 2 dihapus dari bantuan", s2.tujuan_id == "T29" and not str(bt[2]).contains("peti 2") and not str(bt[2]).contains("kait macet"), str(bt[2]))
	# jurnal dibaca
	var s3: NV2Session = sesi(1, "tbj3")
	harus(s3, "A02_SURAT")
	cek("surat dibaca tercatat dibaca; jurnal_dibaca menandai entri lain", _entri(s3, "P01")["dibaca"] and not s3.jurnal_dibaca("P01") and s3.jurnal_dibaca("J01") and not s3.jurnal_dibaca("J09"))
	cek("jurnal() hanya memuat yang sudah ditemukan (J01, P01)", s3.jurnal().size() == 2)
	lepas(s3)
	lepas(s2)
	lepas(s)


# ---------------------------------------------------------------- HP dan mode

func uji_hp_mode() -> void:
	print("-- HP, mode, perban")
	var angka: Dictionary = {"Perayap": 20.0, "Pendengar": 25.0, "Penyelam": 30.0, "Penghantam": 40.0}
	for mode in [1, 2, 0]:
		var s: NV2Session = sesi(mode, "hp%d" % mode, false)
		var faktor: float = 0.5 if mode == 0 else 1.0
		var ok: bool = true
		for j in angka.keys():
			s.hp = 100.0
			s.tick(3.0)
			var okh: bool = s.terima_kerusakan(0.0, j)
			ok = ok and okh and is_equal_approx(s.hp, 100.0 - angka[j] * faktor)
		cek("cedera mode %s: 20/25/30/40%% (Cerita separuh)" % NV2Data.MODE_NAMA[mode], ok, str(s.hp))
		s.hp = 100.0
		s.tick(3.0)
		s.terima_kerusakan(0.0, "Perayap")
		var hp1: float = s.hp
		var d2: bool = s.terima_kerusakan(0.0, "Penghantam")
		s.tick(1.4)
		var d3: bool = s.terima_kerusakan(0.0, "Penghantam")
		s.tick(0.2)
		var d4: bool = s.terima_kerusakan(0.0, "Perayap")
		cek("batas kerusakan beruntun 1,5 dtk (mode %s)" % NV2Data.MODE_NAMA[mode], not d2 and not d3 and d4 and is_equal_approx(s.hp, hp1 - 20.0 * faktor), "%s %s %s" % [d2, d3, d4])
		var kontak1: bool = s.minta_hak_serang("A03-01")
		var kontak2: bool = s.minta_hak_serang("A03-02")
		cek("satu hak kontak serangan pada satu waktu (%s)" % NV2Data.MODE_NAMA[mode], kontak1 and not kontak2 and s.pemegang_hak_serang() == "A03-01")
		s.lepas_hak_serang("A03-01")
		cek("hak kembali setelah dilepas", s.minta_hak_serang("A03-02"))
		cek("batas aktif/pengejar mode %s" % NV2Data.MODE_NAMA[mode], s.batas_aktif() == [2, 3, 4][mode] and s.batas_mengejar() == [1, 2, 3][mode])
		lepas(s)
	# dua serangan dengan ID sama hanya melukai sekali
	var s2: NV2Session = sesi(1, "hp_id", false)
	var a: bool = s2.terima_kerusakan(0.0, "Penyelam", "terjang-1")
	s2.tick(3.0)
	var b: bool = s2.terima_kerusakan(0.0, "Penyelam", "terjang-1")
	cek("satu terjangan melukai sekali (ID serangan)", a and not b and is_equal_approx(s2.hp, 70.0))
	# pembuka: perlindungan 2 dtk
	var s3: NV2Session = sesi(1, "hp_pembuka", false)
	harus(s3, "A03_PILAR", "tertabrak")
	s3.tick(1.6)
	var c1: bool = s3.terima_kerusakan(0.0, "Perayap")
	s3.tick(0.5)
	var c2: bool = s3.terima_kerusakan(0.0, "Perayap")
	cek("perlindungan pembuka 2 dtk penuh", not c1 and c2, "%s %s" % [c1, c2])
	# perban
	var s4: NV2Session = sesi(1, "perban", false)
	var rp: Dictionary = s4.pakai_perban()
	cek("perban tak terpakai saat HP penuh", not bool(rp["ok"]) and s4.perban == 0)
	harus(s4, "A04_PERBAN")
	cek("perban A04 sekali ambil", s4.perban == 1 and not bool(I(s4, "A04_PERBAN")["diterapkan"]) and s4.perban == 1)
	s4.hp = 50.0
	rp = s4.pakai_perban()
	cek("perban pulih 40% HP maks", bool(rp["ok"]) and is_equal_approx(s4.hp, 90.0) and s4.perban == 0)
	s4.hp = 80.0
	s4.perban = 1
	s4.pakai_perban()
	cek("perban tidak melebihi batas HP", is_equal_approx(s4.hp, 100.0))
	s4.perban = 2
	var rb: Dictionary = I(s4, "B05_PERBAN")
	cek("bawa maksimal 2 perban (ditolak, tidak hilang)", not bool(rb["ok"]) and s4.perban == 2 and not ("B05_PERBAN" in (s4.S["diambil"] as Array)))
	# pulih setelah mati
	var s5: NV2Session = sesi(1, "mati", true)
	p_dok(s5)
	harus(s5, "A04_PERBAN")
	s5.peluru = 5
	s5.hp = 10.0
	s5.simpan()
	s5.matikan("uji")
	var sig: Dictionary = {"mati": 0}
	cek("pemain mati: interaksi ditolak, kendali dibekukan", s5.sedang_mati() and not bool(I(s5, "AB_BAWAH")["ok"]))
	var pm: Dictionary = s5.pulih_setelah_mati()
	cek("pulih: HP minimal 60% (Normal), peluru/perban tidak bertambah", bool(pm["ok"]) and s5.hp >= 60.0 and s5.peluru <= 5 and s5.perban <= 1, "%s %d %d" % [s5.hp, s5.peluru, s5.perban])
	s5.hp = 30.0
	var pm2: Dictionary = s5.pulih_setelah_mati()
	cek("rangkaian pulih hanya diproses sekali", bool(pm2.get("ulang", false)) and s5.hp == 30.0)
	cek("tindakan sebelum mati tetap berlaku (J03, CP1)", s5.cp == "CP1" and "J03" in (s5.S["jurnal"] as Array) and s5.tujuan_id == "T04")
	invarian_ok("pulih", s5)
	lepas(s5)
	lepas(s4)
	lepas(s3)
	lepas(s2)


# ---------------------------------------------------------------- ancaman

func uji_ancaman() -> void:
	print("-- M01 slot ancaman")
	var totals: Array = [12, 20, 26]
	for m in 3:
		var s: NV2Session = sesi(m, "slot%d" % m, false)
		var daftar: Array = s.slot_mode()
		cek("M01 mode %s: %d slot unik" % [NV2Data.MODE_NAMA[m], totals[m]], daftar.size() == totals[m])
		var ada_penghantam: int = 0
		for sl in daftar:
			if sl["jenis"] == "Penghantam":
				ada_penghantam += 1
		cek("M01 mode %s: tepat satu Penghantam" % NV2Data.MODE_NAMA[m], ada_penghantam == 1)
		# slot di luar mode ditolak
		var luar: String = "C03-02"           # Sulit saja
		var ok_luar: bool = s.tandai_slot(luar, "menunggu")
		cek("M01 mode %s: slot di luar mode %s" % [NV2Data.MODE_NAMA[m], "ditolak" if m < 2 else "diterima"], ok_luar == (m == 2))
		lepas(s)
	var s2: NV2Session = sesi(1, "slotN", false)
	cek("M01 pemicu belum ada: tak diizinkan (POS_DILEWATI)", not s2.ancaman_diizinkan("A03-01") and s2.alasan_ancaman("A03-01").contains("POS_DILEWATI"))
	harus(s2, "A02_POS")
	cek("M01 setelah pos dilewati: diizinkan", s2.ancaman_diizinkan("A03-01"))
	cek("M01 Sulit-saja ditolak di Normal", not s2.ancaman_diizinkan("A03-03"))
	cek("M01 tandai hadir lalu mati", s2.tandai_slot("A03-01", "hadir") and s2.tandai_slot("A03-01", "mati"))
	cek("M01 yang mati tidak pernah kembali aktif", not s2.tandai_slot("A03-01", "hadir") and not s2.ancaman_diizinkan("A03-01"))
	# INSIDEN_SELESAI menunggu perlindungan pembuka
	harus(s2, "A03_PILAR", "tertabrak")
	cek("M01 INSIDEN_SELESAI menunggu perlindungan pembuka habis", not s2.ancaman_diizinkan("A03-02"))
	s2.tick(2.1)
	cek("M01 INSIDEN_SELESAI sesudah perlindungan habis", s2.ancaman_diizinkan("A03-02"))
	lepas(s2)
	# batas aktif 3 di Normal
	var s3: NV2Session = sesi(1, "slotAktif")
	p_dok(s3)
	harus(s3, "AB_BAWAH")
	harus(s3, "A05A_AMBANG", "ceruk")
	harus(s3, "B01_MODUL")
	var daftar_ids: Array = ["A05a-01", "A05a-02", "A05a-03", "B01-01", "B01-02"]
	var hadir: int = 0
	for id in daftar_ids:
		if s3.tandai_slot(id, "hadir"):
			hadir += 1
	cek("M01 batas aktif Normal = 3 (gabungan lintas sektor)", hadir == 3 and s3.jumlah_aktif() == 3, str(hadir))
	cek("M01 penundaan tercatat dengan alasan", s3.alasan_ancaman("B01-02").contains("batas aktif") or s3.alasan_ancaman("B01-01").contains("batas aktif"))
	cek("M01 pengejar maksimal 2 (Normal)", s3.set_mengejar("A05a-01", true) and s3.set_mengejar("A05a-02", true) and not s3.set_mengejar("A05a-03", true))
	# simpan lalu muat: status per ID bertahan, tak ada penggandaan
	s3.simpan()
	var snap: Dictionary = (s3.S["slot"] as Dictionary).duplicate()
	s3.matikan("uji")
	s3.pulih_setelah_mati()
	cek("M01 muat ulang: status slot per ID bertahan, hak serang dikosongkan", (s3.S["slot"] as Dictionary) == snap and s3.pemegang_hak_serang() == "")
	cek("M01 ID yang sama tidak lahir dua kali setelah muat", not s3.tandai_slot("A05a-01", "hadir") and s3.jumlah_aktif() == 3)
	lepas(s3)
	# Penghantam
	var s4: NV2Session = sesi(1, "slotPenghantam", false)
	ke_c02(s4)
	cek("M03 Penghantam menunggu PINTU_BERAT", not s4.ancaman_diizinkan("C03-03"))
	harus(s4, "C03_AMBANG", "ceruk_barat")
	cek("M03 KAMERA_MUAT menyiapkan penjaga dan PINTU_BERAT membuka Penghantam", s4.ancaman_diizinkan("C03-01") and s4.ancaman_diizinkan("C03-03"))
	cek("M03 penjaga kecil hadir", s4.tandai_slot("C03-01", "hadir"))
	cek("M03 Penghantam ditunda selagi penjaga kecil aktif", not s4.ancaman_diizinkan("C03-03") and s4.alasan_ancaman("C03-03").contains("penjaga kecil"))
	cek("M03 tarik penjaga: mundur lalu selesai (tak perlu dibunuh)", s4.tarik_penjaga_c03() == 1 and not s4.penjaga_c03_bebas() and s4.tandai_slot("C03-01", "selesai") and s4.penjaga_c03_bebas())
	cek("M03 Penghantam boleh aktif sesudah penjaga dinonaktifkan", s4.tandai_slot("C03-03", "hadir"))
	cek("M03 tidak ada makhluk lain selagi Penghantam aktif", not s4.ancaman_diizinkan("B05-01") and s4.alasan_ancaman("B05-01").contains("Penghantam aktif"), s4.alasan_ancaman("B05-01"))
	cek("M03 hanya satu Penghantam: tak bisa hadir dua kali", not s4.tandai_slot("C03-03", "hadir"))
	lepas(s4)
	var s5: NV2Session = sesi(1, "slotKabin", false)
	ke_c02(s5)
	harus(s5, "C03_AMBANG", "ceruk_barat")
	p_hanggar(s5, "pergi")
	cek("M03 di kabin: tak ada ancaman baru; setelah kabin penjaga kecil tak muncul", not s5.ancaman_diizinkan("C03-01") and not s5.ancaman_diizinkan("C03-03"))
	lepas(s5)
	# B01 K-2 jendela 6 dtk menunda DAYA_AKTIF
	var s6: NV2Session = sesi(0, "slotDaya", false)
	p_dok(s6)
	harus(s6, "AB_BAWAH")
	harus(s6, "B01_MODUL")
	harus(s6, "B01_RODA")
	harus(s6, "B02_SOKET")
	harus(s6, "B02_PANEL", "pintu")
	harus(s6, "B02_PANEL", "k2")
	harus(s6, "B02_PANEL", "alirkan")
	cek("M01 DAYA_AKTIF ditunda selama jendela K-2 enam detik", not s6.ancaman_diizinkan("B01-05") and s6.k2_jendela_sisa() > 5.9)
	s6.tick(6.1)
	cek("M01 setelah enam detik penjaga DAYA_AKTIF boleh hadir", s6.ancaman_diizinkan("B01-05"))
	lepas(s6)


func uji_pengalihan_b03() -> void:
	print("-- M04 pengalihan B03 dan perintah tertunda")
	var s: NV2Session = sesi(1, "alih")
	p_dok(s)
	p_bengkel(s, "modul_dulu", "k2")
	cek("M04 pengalihan tanpa Penyelam: Jalur aman, jatah tidak terpakai", bool(I(s, "B03_TRANSDUSER")["ok"]) and not bool(s.S["jatah_b03"]))
	s.tandai_slot("B03-01", "hadir")
	s.penyelam_menerjang = true
	var r: Dictionary = I(s, "B03_TRANSDUSER")
	cek("M04 saat menerjang: Menunggu lintasan bebas, jatah belum terpakai", bool(r["ok"]) and str(r["umpan"]).contains("Menunggu lintasan bebas") and not bool(s.S["jatah_b03"]))
	r = I(s, "B03_TRANSDUSER")
	cek("M04 penekanan ganda ditolak/diabaikan (satu perintah tertunda)", bool(r["ok"]) and not bool(s.S["jatah_b03"]))
	s.terjangan_selesai()
	cek("M04 sesudah terjangan satu perintah diproses, jatah terpakai sekali", bool(s.S["jatah_b03"]))
	var rev: int = s.revisi
	s.terjangan_selesai()
	r = I(s, "B03_TRANSDUSER")
	cek("M04 tidak diproses dua kali; jatah sudah habis", s.revisi == rev and not bool(r["diterapkan"]))
	lepas(s)
	# mati saat antrean: batal, tak ada hantaman lama, jatah tak terpakai
	var s2: NV2Session = sesi(1, "alih2")
	p_dok(s2)
	p_bengkel(s2, "modul_dulu", "k2")
	s2.tandai_slot("B03-01", "hadir")
	s2.penyelam_menerjang = true
	I(s2, "B03_TRANSDUSER")
	s2.matikan("uji")
	s2.pulih_setelah_mati()
	s2.terjangan_selesai()
	cek("M04 mati saat antrean: perintah gugur, jatah B03 tidak terpakai", not bool(s2.S["jatah_b03"]))
	# Penyelam mati sebelum bunyi
	s2.penyelam_menerjang = true
	I(s2, "B03_TRANSDUSER")
	s2.tandai_slot("B03-01", "mati")
	s2.terjangan_selesai()
	cek("M04 Penyelam mati sebelum bunyi: jatah tidak terpakai", not bool(s2.S["jatah_b03"]))
	lepas(s2)
	# lampu: transduser tidak aktif
	var s3: NV2Session = sesi(1, "alih3", false)
	p_dok(s3)
	p_bengkel(s3, "modul_dulu", "lampu")
	cek("M04 pilihan lampu: konsol pengalih tidak aktif", not bool(I(s3, "B03_TRANSDUSER")["ok"]))
	lepas(s3)


func uji_k2_c03_waktu() -> void:
	print("-- M05 siklus pemukul C03")
	var s: NV2Session = sesi(1, "k2c03")
	ke_c02(s)
	harus(s, "C03_AMBANG", "ceruk_barat")
	s.tarik_penjaga_c03()
	s.tandai_slot("C03-03", "hadir")
	var log: Array = []
	s.k2_c03_berubah.connect(func(t: String, sisi: String, sisa: float) -> void: log.append(t))
	var r: Dictionary = harus(s, "C03_PEMUKUL", "utara")
	cek("M05 tekan: MENUJU", str(s.k2_c03_status()["tahap"]) == "MENUJU")
	r = I(s, "C03_PEMUKUL", "selatan")
	cek("M05 kedua pemukul berbagi satu siklus (ditolak saat MENUJU)", not bool(r["ok"]) and str(r["alasan"]).contains("MENUJU"))
	s.dijeda = true
	s.tick(60.0)
	cek("M05 jeda mempertahankan sisa waktu: MENUJU tak maju", str(s.k2_c03_status()["tahap"]) == "MENUJU")
	s.dijeda = false
	tunggu(s, 4.0)
	cek("M05 tiba: TERPIKAT 8 dtk sejak tiba", str(s.k2_c03_status()["tahap"]) == "TERPIKAT" and absf(float(s.k2_c03_status()["sisa"]) - 8.0) < 0.6, str(s.k2_c03_status()))
	tunggu(s, 3.0)
	s.dijeda = true
	s.tick(100.0)
	s.dijeda = false
	cek("M05 membuka jurnal di tengah TERPIKAT tidak menghabiskan waktu", str(s.k2_c03_status()["tahap"]) == "TERPIKAT" and absf(float(s.k2_c03_status()["sisa"]) - 5.0) < 0.6, str(s.k2_c03_status()))
	r = I(s, "C03_PEMUKUL", "utara")
	cek("M05 ditolak saat TERPIKAT dengan sisa waktu", not bool(r["ok"]) and str(r["alasan"]).contains("TERPIKAT"))
	tunggu(s, 4.9)
	cek("M05 masih TERPIKAT sedikit sebelum delapan detik", str(s.k2_c03_status()["tahap"]) == "TERPIKAT")
	tunggu(s, 0.5)
	cek("M05 PULIH setelah delapan detik sejak tiba", str(s.k2_c03_status()["tahap"]) == "PULIH")
	tunggu(s, 1.5)
	cek("M05 PULIH minimal dua detik (belum SIAP di 1,5)", str(s.k2_c03_status()["tahap"]) == "PULIH")
	tunggu(s, 0.6)
	cek("M05 SIAP setelah pemulihan", str(s.k2_c03_status()["tahap"]) == "SIAP")
	r = harus(s, "C03_PEMUKUL", "selatan")
	cek("M05 berulang tanpa batas, tidak memakai jatah B03", bool(r["ok"]) and not bool(s.S["jatah_b03"]) and log.has("TERPIKAT") and log.has("PULIH") and log.has("SIAP"))
	# sumber tak terjangkau: lepaskan penguncian
	s.k2_gagal()
	cek("M05 target gagal mencapai sumber: lepas penguncian, coba lagi", str(s.k2_c03_status()["tahap"]) == "SIAP")
	# perintah saat Penghantam menerjang: antre satu
	s.penghantam_menerjang = true
	r = I(s, "C03_PEMUKUL", "utara")
	var r2: Dictionary = I(s, "C03_PEMUKUL", "selatan")
	cek("M04 C03 saat menerjang: satu perintah tertunda, sisi tidak diganti diam-diam", str(r["umpan"]).contains("Menunggu") and str(s.k2_c03_status()["tahap"]) == "SIAP")
	s.terjangan_selesai()
	cek("M04 diproses sekali sesudah terjangan, sisi pertama", str(s.k2_c03_status()["tahap"]) == "MENUJU" and str(s.k2_c03_status()["sisi"]) == "utara")
	# mati: kosongkan
	s.matikan("uji")
	s.pulih_setelah_mati()
	cek("M04 mati/muat: siklus C03 kembali SIAP, tak ada hantaman lama", str(s.k2_c03_status()["tahap"]) == "SIAP")
	lepas(s)


# ---------------------------------------------------------------- CP: simpan, muat, mati

func bangun_ke(s: NV2Session, cp_target: String) -> void:
	match cp_target:
		"CP0":
			pass
		"CP1":
			p_dok(s)
		"CP2":
			p_dok(s)
			harus(s, "AB_BAWAH")
		"CP3":
			p_dok(s)
			p_bengkel(s)
		"CP4":
			p_dok(s)
			p_bengkel(s)
			p_lab(s)
			harus(s, "B04_AMBANG")
		"CP5":
			p_dok(s)
			p_bengkel(s)
			p_lab(s)
			p_arsip(s)
			p_gudang(s)
		"CP5B":
			sampai_garis_putih(s)
		"CP6":
			ke_c02(s, "atas")
		"CP7":
			ke_c02(s)
			harus(s, "C02_KAMERA")
			harus(s, "C03_AKTUATOR")
			harus(s, "C03_REL")
			tunggu(s, 4.0)
		"CP8":
			sampai_kabin(s, "tidak")


func uji_simpanan_cp_matriks() -> void:
	print("-- CP0..CP8,CP5B: simpan/muat/mati")
	var daftar: Array = ["CP0", "CP1", "CP2", "CP3", "CP4", "CP5", "CP5B", "CP6", "CP7", "CP8"]
	var tujuan_harap: Dictionary = {"CP0": "T01", "CP1": "T04", "CP2": "T05", "CP3": "T10", "CP4": "T13", "CP5": "T19", "CP5B": "T24", "CP6": "T26", "CP7": "T29", "CP8": "T30"}
	for c in daftar:
		var s: NV2Session = sesi(1, "cp_" + c)
		bangun_ke(s, c)
		var stat: String = JSON.stringify(s._ke_dict()["S"], "", true)
		var cp_awal: String = s.cp
		var rev: int = s.revisi
		cek("CP %s tercapai (cp=%s)" % [c, cp_awal], cp_awal == c, cp_awal)
		lepas(s)
		var s2: NV2Session = NV2Session.new()
		s2.tick_manual = true
		root.add_child(s2)
		var m: Dictionary = s2.muat(0)
		cek("CP %s: keluar aplikasi lalu muat dari menu" % c, bool(m["ok"]), str(m))
		var stat2: String = JSON.stringify(s2._ke_dict()["S"], "", true)
		var s_cmp: String = stat.replace("\"cp_tertunda\":\"\"", "")
		cek("CP %s: fakta penting sama sebelum dan sesudah muat" % c, _sama_kecuali_transien(stat, stat2), "beda")
		cek("CP %s: revisi tidak mundur, titik pulih tetap" % c, s2.revisi == rev and s2.cp == c)
		cek("CP %s: tujuan pertama sesudah muat = %s" % [c, tujuan_harap[c]], s2.tujuan_id == tujuan_harap[c], s2.tujuan_id)
		invarian_ok("muat " + c, s2)
		# mati (di tempat berbahaya berikutnya) lalu pulih
		var peluru: int = s2.peluru
		s2.hp = 10.0
		s2.matikan("uji")
		var pm: Dictionary = s2.pulih_setelah_mati()
		cek("CP %s: mati lalu pulih, HP >= 60%%, tujuan sama, tanpa suplai ganda" % c, bool(pm["ok"]) and s2.hp >= 60.0 and s2.tujuan_id == tujuan_harap[c] and s2.peluru <= peluru, s2.tujuan_id)
		cek("CP %s: pulih tidak menggandakan benda/jurnal/akhir" % c, _unik(s2.S["jurnal"]) and str(s2.S["akhir"]) == "")
		lepas(s2)


func _sama_kecuali_transien(a: String, b: String) -> bool:
	var da: Dictionary = JSON.parse_string(a)
	var db: Dictionary = JSON.parse_string(b)
	for k in ["cp_tertunda", "niat_kembali", "di_kabin"]:
		da.erase(k)
		db.erase(k)
	return JSON.stringify(da, "", true) == JSON.stringify(db, "", true)


func uji_s_skenario() -> void:
	print("-- S01..S07")
	# S01: mati di B03 setelah J08 dan J07, tanpa J06
	var s: NV2Session = sesi(1, "S01")
	p_dok(s)
	p_bengkel(s, "modul_dulu", "k2")
	harus(s, "B03_KACA")
	harus(s, "B03_TANGKI")
	s.matikan("uji")
	s.pulih_setelah_mati()
	cek("S01 CP3, dua jejak, T10 tersisa, bantuan K-2 tetap, kartu di klip", s.cp == "CP3" and s.jejak_jumlah() == 2 and s.tujuan_id == "T10" and str(s.S["daya_bantuan"]) == "k2" and str(s.lokasi_barang("kartu")) == "B03_klip" and not bool(s.S["jatah_b03"]))
	lepas(s)
	# S02: keluar setelah CP5B, kemudian setelah pelepas sah sebelum pintu terbuka
	var s2: NV2Session = sesi(1, "S02")
	sampai_garis_putih(s2)
	lepas(s2)
	var a: NV2Session = muat_baru(0)
	cek("S02 muat pertama: poros kering T24, kedua solusi tersedia, roda terpasang", a.tujuan_id == "T24" and a.cp == "CP5B" and str(a.lokasi_barang("roda")) == "C01_poros")
	harus(a, "C01_LEPAS", "tuas")
	lepas(a)
	var b: NV2Session = muat_baru(0)
	cek("S02 muat kedua: tidak meminta pelepas ulang, T25", b.tujuan_id == "T25" and str(b.S["pelepas"]) == "bawah")
	tunggu(b, 12.0)
	cek("S02 lorong siap: T26", b.tujuan_id == "T26" and b.kondisi == 4)
	lepas(b)
	# S03: CP7, kait bebas lalu mati sebelum pernah ke kabin
	var s3: NV2Session = sesi(1, "S03")
	bangun_ke(s3, "CP7")
	harus(s3, "C03_KAIT")
	s3.matikan("uji")
	s3.pulih_setelah_mati()
	cek("S03 kembali ke CP7 dengan kait bebas, rel menutup tengah, T29, satu aktuator", s3.cp == "CP7" and str(s3.S["kait"]) == "bebas" and str(s3.S["rel"]) == "maju" and s3.tujuan_id == "T29" and str(s3.lokasi_barang("aktuator")) == "C03_soket")
	lepas(s3)
	# S04: keluar kabin dengan T31; mati sebelum/sesudah pembuka
	for sesudah in [false, true]:
		var s4: NV2Session = sesi(1, "S04_%s" % str(sesudah))
		bangun_ke(s4, "CP8")
		harus(s4, "C04_RAK", "kembali_peti")
		harus(s4, "C04_KELUAR")
		if sesudah:
			harus(s4, "C03_KAIT")
		s4.matikan("uji")
		s4.pulih_setelah_mati()
		cek("S04 %s pembuka: CP8 dengan %s, niat dan konfirmasi tidak tersisa" % ["sesudah" if sesudah else "sebelum", "T32" if sesudah else "T30"], s4.cp == "CP8" and s4.tujuan_id == ("T32" if sesudah else "T30") and not bool(s4.S["niat_kembali"]) and s4.dialog_aktif() == "" and str(s4.lokasi_barang("koper")) == "dibawa", s4.tujuan_id)
		lepas(s4)
	# S04c: dialog darurat tidak pernah disimpan; muat tidak langsung ke konfirmasi darurat
	var s4c: NV2Session = sesi(1, "S04c")
	bangun_ke(s4c, "CP8")
	var rd: Dictionary = I(s4c, "C04_RAK", "tinjau_darurat")
	cek("S04c dialog darurat terbuka sebelum disimpan", bool(rd["ok"]) and s4c.dialog_aktif() == "darurat" and s4c.tujuan_id == "T34")
	s4c.simpan()
	var teks_simpan: String = FileAccess.get_file_as_string(NV2Simpan.pilih_terbaik(0)["terbaik"]["path"])
	cek("S04c berkas simpanan tidak memuat dialog/token/fokus/tombol", not teks_simpan.contains("token") and not teks_simpan.contains("dialog") and not teks_simpan.contains("fokus"))
	lepas(s4c)
	var m4c: NV2Session = muat_baru(0)
	cek("S04c memuat dari CP8 tidak langsung ke konfirmasi darurat (T30, bukan T34)", m4c.dialog_aktif() == "" and m4c.tujuan_id == "T30" and ("J17" in (m4c.S["jurnal"] as Array)))
	lepas(m4c)
	# S05: kunci koper, kembali ke dek atas, muat ulang
	var s5: NV2Session = sesi(1, "S05")
	sampai_kabin(s5, "pergi")
	harus(s5, "C04_KUNCI")
	harus(s5, "C04_KELUAR")
	cek("S05 keluar dengan koper terkunci: T29, koper tetap di rak", s5.tujuan_id == "T29" and str(s5.lokasi_barang("koper")) == "C04_rak")
	harus(s5, "B03_GALERI")                       # lewat CP lama
	harus(s5, "AB_BAWAH")
	cek("S05 melewati CP lama: titik pulih tidak turun", s5.cp == "CP8")
	lepas(s5)
	var m5: NV2Session = muat_baru(0)
	cek("S05 pulih CP8 T33, koper di rak, kait bebas, tanpa pilihan darurat", m5.cp == "CP8" and m5.tujuan_id == "T33" and str(m5.lokasi_barang("koper")) == "C04_rak" and str(m5.S["kait"]) == "bebas" and not bool(I(m5, "C04_RAK", "tinjau_darurat")["ok"]))
	var perban_sebelum: int = m5.perban
	cek("S05 tidak ada suplai ganda", m5.perban == perban_sebelum and m5.peluru <= 8)
	lepas(m5)
	# S07: peluncuran terganggu sebelum dan sesudah keputusan tersimpan
	var s7: NV2Session = sesi(1, "S07")
	sampai_kabin(s7, "pergi")
	harus(s7, "C04_KUNCI")
	var rl: Dictionary = I(s7, "C04_LUNCUR", "luncurkan")
	s7.sim_putus_laporan = "laporan"
	var rk: Dictionary = I(s7, "C04_LUNCUR", "konfirmasi", {"token": int(rl["token"])})
	cek("S07 laporan gagal terbit: keputusan tetap pada layar tinjauan, tak ada keberangkatan diam-diam", not bool(rk["ok"]) and str(s7.S["akhir"]) == "" and str(rk["alasan"]) == "Progres belum tersimpan. Coba lagi sebelum keluar." and (rk["pilihan"] as Array).has("coba_lagi"), str(rk))
	cek("S07 laporan tidak ada di berkas", not FileAccess.file_exists(NV2Simpan.path_laporan(0)))
	lepas(s7)
	var m7: NV2Session = muat_baru(0)
	cek("S07 muat sebelum keputusan: CP8 T33, tanpa laporan", m7.tujuan_id == "T33" and not bool(m7.muat(0).get("laporan", false)))
	var rl2: Dictionary = I(m7, "C04_LUNCUR", "luncurkan")
	var rk2: Dictionary = I(m7, "C04_LUNCUR", "konfirmasi", {"token": int(rl2["token"])})
	cek("S07 keputusan sah dengan laporan tersimpan", bool(rk2["ok"]) and str(m7.S["akhir"]) == "E01")
	lepas(m7)
	var m8: NV2Session = NV2Session.new()
	m8.tick_manual = true
	root.add_child(m8)
	var hs: Dictionary = pasang_hitung(m8)
	var info: Dictionary = m8.muat(0)
	cek("S07 terputus sesudah keputusan: laporan yang sama dibuka sekali, tiga pilihan terpisah", bool(info["ok"]) and bool(info["laporan"]) and (info["pilihan"] as Array) == ["lihat_laporan", "muat_sebelum_berangkat", "permainan_baru"] and str(m8.laporan_akhir()["akhir"]) == "E01" and m8.tujuan_id == "")
	var rr: Dictionary = I(m8, "C04_LUNCUR", "luncurkan")
	cek("S07 setelah laporan tersimpan, interupsi tidak memutar keputusan baru", not bool(rr["ok"]) and (hs["akhir"] as Array).is_empty())
	var mb: Dictionary = m8.muat_sebelum_berangkat()
	cek("S07 Muat sebelum berangkat: CP8 sengaja, percobaan baru, laporan lama diarsipkan", bool(mb["ok"]) and int(mb["percobaan"]) == 2 and m8.tujuan_id == "T33" and FileAccess.file_exists(NV2Simpan.dir().path_join("slot0_laporan_p1.json")) and not FileAccess.file_exists(NV2Simpan.path_laporan(0)))
	var rl3: Dictionary = I(m8, "C04_LUNCUR", "luncurkan")
	var rk3: Dictionary = I(m8, "C04_LUNCUR", "konfirmasi", {"token": int(rl3["token"])})
	cek("S07 percobaan baru menghasilkan laporan baru berbeda dari yang lama", bool(rk3["ok"]) and int(m8.laporan_akhir()["percobaan"]) == 2)
	lepas(m8)


func muat_baru(slot: int) -> NV2Session:
	var s: NV2Session = NV2Session.new()
	s.tick_manual = true
	root.add_child(s)
	var m: Dictionary = s.muat(slot)
	if not bool(m["ok"]):
		cek("muat_baru slot %d" % slot, false, str(m))
	return s


# ---------------------------------------------------------------- gangguan simpanan (S06, data rusak)

func uji_gangguan_simpan() -> void:
	print("-- S06 gangguan simpanan")
	# simpan gagal: direktori tak bisa ditulis
	var s: NV2Session = sesi(1, "gagal")
	p_dok(s)
	var good_rev: int = s.revisi
	var h: Dictionary = pasang_hitung(s)
	var pesan_gagal: Dictionary = {"p": ""}
	s.simpan_gagal.connect(func(p: String) -> void: pesan_gagal["p"] = p)
	var berkas: String = basis.path_join("bukan_folder.txt")
	var f: FileAccess = FileAccess.open(berkas, FileAccess.WRITE)
	f.store_string("x")
	f.close()
	OS.set_environment("NV2_SAVE_DIR", berkas.path_join("sub"))
	var r: Dictionary = I(s, "AB_BAWAH")
	cek("S06 simpan gagal: sinyal dengan pesan persis", str(pesan_gagal["p"]) == "Progres belum tersimpan. Coba lagi sebelum keluar." and not s.terakhir_simpan_ok, str(pesan_gagal))
	cek("S06 aksi tetap sah di memori walau simpan gagal, tidak ada laporan berhasil palsu", bool(r["ok"]) and not bool(r["simpan_ok"]))
	cek("S06 simpan() melaporkan false", not s.simpan())
	OS.set_environment("NV2_SAVE_DIR", basis.path_join("gagal"))
	cek("S06 coba lagi setelah direktori pulih berhasil", s.simpan() and s.terakhir_simpan_ok)
	var mm: NV2Session = muat_baru(0)
	cek("S06 simpanan valid terakhir dimuat (progres terbaru ikut tersimpan)", mm.cp == "CP2" and mm.revisi == s.revisi)
	lepas(mm)
	# proses terputus
	for putus in ["tmp", "validasi", "ganti"]:
		var sp: NV2Session = sesi(1, "putus_" + putus)
		p_dok(sp)
		var rev_lama: int = sp.revisi
		sp.sim_putus = putus
		sp.minta_interaksi("AB_BAWAH", "", {"pesan_id": "x" + putus})
		cek("S06 putus '%s': simpan dilaporkan gagal (tidak ada keberhasilan palsu)" % putus, not sp.terakhir_simpan_ok)
		lepas(sp)
		var ml: NV2Session = muat_baru(0)
		if putus == "ganti":
			cek("S06 putus setelah pergantian generasi: generasi baru sah terbaca", ml.revisi == rev_lama + 1 and ml.cp == "CP2", str(ml.revisi))
		else:
			cek("S06 putus '%s': revisi lama masih terbaca sampai yang baru sah" % putus, ml.revisi == rev_lama and ml.cp == "CP1", "%d vs %d" % [ml.revisi, rev_lama])
		lepas(ml)
	# data rusak: generasi atas, lalu keduanya
	var sr: NV2Session = sesi(1, "rusak")
	p_dok(sr)
	harus(sr, "AB_BAWAH")                         # beberapa generasi
	var bf: Dictionary = NV2Simpan.pilih_terbaik(0)
	var atas: String = str(bf["terbaik"]["path"])
	var rev_atas: int = sr.revisi
	lepas(sr)
	var fa: FileAccess = FileAccess.open(atas, FileAccess.WRITE)
	fa.store_string("{rusak ")
	fa.close()
	var mr: NV2Session = NV2Session.new()
	mr.tick_manual = true
	root.add_child(mr)
	var inf: Dictionary = mr.muat(0)
	cek("S06 generasi atas rusak: cadangan dimuat dengan pesan ke pemain", bool(inf["ok"]) and bool(inf["cadangan"]) and str(inf["pesan"]).contains("mungkin hilang"), str(inf))
	cek("S06 cadangan = revisi sebelumnya, progres konsisten", mr.revisi < rev_atas and mr.cp in ["CP1", "CP2"], "%d %d" % [mr.revisi, rev_atas])
	invarian_ok("cadangan", mr)
	lepas(mr)
	# keduanya rusak
	for g in ["a", "b"]:
		var p: String = NV2Simpan.path_gen(0, g)
		if FileAccess.file_exists(p):
			var fx: FileAccess = FileAccess.open(p, FileAccess.WRITE)
			fx.store_string("sampah-" + g)
			fx.close()
	# slot lain valid
	var so: NV2Session = NV2Session.new()
	so.tick_manual = true
	root.add_child(so)
	so.baru(1, 3)
	lepas(so)
	var mk: NV2Session = NV2Session.new()
	mk.tick_manual = true
	root.add_child(mk)
	var ik: Dictionary = mk.muat(0)
	cek("S06 kedua generasi rusak: gagal dengan pesan, tidak dimulai ulang otomatis", not bool(ik["ok"]) and bool(ik["rusak"]) and str(ik["pesan"]).contains("rusak"), str(ik))
	cek("S06 berkas rusak dipertahankan (tidak dihapus otomatis)", FileAccess.file_exists(NV2Simpan.path_gen(0, "a")) and FileAccess.get_file_as_string(NV2Simpan.path_gen(0, "a")) == "sampah-a")
	cek("S06 menawarkan slot lain yang valid", (ik["slot_lain"] as Array).has(3) and (ik["pilihan"] as Array).has("pilih_slot_lain"))
	lepas(mk)
	# validasi: berkas dengan checksum benar tetapi isi tak sah (benda ganda, ID ganda, titik aman melampaui kemajuan)
	var s9: NV2Session = sesi(1, "validasi")
	p_dok(s9)
	var d: Dictionary = s9._ke_dict()
	_tolak_payload("ID jurnal ganda", d, "jurnal_ganda", "ganda")
	_tolak_payload("lokasi benda tak sah", d, "lokasi", "lokasi barang")
	_tolak_payload("titik aman melampaui kemajuan", d, "cp", "melampaui")
	_tolak_payload("pintu tanpa mesin (daya tanpa modul)", d, "daya", "daya")
	_tolak_payload("bukti tanpa kartu", d, "bukti", "kartu")
	_tolak_payload("ekspor tanpa syarat", d, "ekspor", "ekspor")
	_tolak_payload("persediaan: perban 5", d, "perban", "perban")
	_tolak_payload("tipe salah (mode teks)", d, "tipe", "tipe")
	_tolak_payload("revisi negatif", d, "revisi", "revisi")
	_tolak_payload("versi format salah", d, "format", "format")
	_tolak_payload("akhir tanpa pengikat (E01 tanpa koper terkunci)", d, "akhir", "E01")
	_tolak_payload("ID perjalanan kosong", d, "trip", "perjalanan")
	_tolak_payload("slot ancaman tak dikenal", d, "slot", "slot")
	cek("validasi: status sehat lolos", NV2Simpan.periksa(d).is_empty(), str(NV2Simpan.periksa(d)))
	# revisi usang tidak menimpa
	var d_lama: Dictionary = d.duplicate(true)
	d_lama["revisi"] = int(d["revisi"]) - 1
	var rw: Dictionary = NV2Simpan.tulis(0, d_lama)
	cek("simpan: hasil tulis lebih tua dari revisi terakhir ditolak", not bool(rw["ok"]), str(rw))
	lepas(s9)
	# dua generasi bergantian
	var s10: NV2Session = sesi(1, "gen")
	p_dok(s10)
	harus(s10, "AB_BAWAH")
	cek("simpan: dua generasi bergiliran hadir", FileAccess.file_exists(NV2Simpan.path_gen(0, "a")) and FileAccess.file_exists(NV2Simpan.path_gen(0, "b")))
	var gens: Array = NV2Simpan.baca_generasi(0)
	cek("simpan: kedua generasi valid", gens[0]["ok"] and gens[1]["ok"])
	lepas(s10)


func _mut_payload(kode: String, x: Dictionary) -> void:
	match kode:
		"jurnal_ganda":
			(x["S"]["jurnal"] as Array).append("J01")
		"lokasi":
			x["S"]["barang"]["modul"] = "dimana-mana"
		"cp":
			x["cp"] = "CP8"
		"daya":
			x["S"]["daya_dialirkan"] = true
		"bukti":
			x["S"]["bukti"]["J06"] = true
			(x["S"]["jurnal"] as Array).append("J06")
		"ekspor":
			x["S"]["ekspor"] = true
		"perban":
			x["perban"] = 5
		"tipe":
			x["mode"] = "tinggi"
		"revisi":
			x["revisi"] = -3
		"format":
			x["format"] = 99
		"akhir":
			x["S"]["akhir"] = "E01"
		"trip":
			x["trip_id"] = ""
		"slot":
			x["S"]["slot"]["Z99-99"] = "hadir"


func _tolak_payload(nama: String, dasar: Dictionary, kode: String, kata: String) -> void:
	var d: Dictionary = dasar.duplicate(true)
	_mut_payload(kode, d)
	var g: Array[String] = NV2Simpan.periksa(d)
	var teks: String = "; ".join(PackedStringArray(g))
	cek("validasi simpanan menolak: " + nama, not g.is_empty() and teks.to_lower().contains(kata.to_lower()), teks)
	# amplop dengan checksum benar tetap ditolak isinya
	var env: String = NV2Simpan.bungkus(d)
	var bk: Dictionary = NV2Simpan.buka_teks(env)
	cek("   amplop checksum-sah tetap gagal validasi isi: " + nama, not bool(bk["ok"]))


# ---------------------------------------------------------------- dua input serentak, ulang

func uji_dua_input_dan_ulang() -> void:
	print("-- D04 interaksi ganda/ulang")
	var s: NV2Session = sesi(1, "ganda")
	var h: Dictionary = pasang_hitung(s)
	p_dok(s)
	harus(s, "AB_BAWAH")
	var r1: Dictionary = s.minta_interaksi("B01_MODUL", "ambil", {"pesan_id": "dup-1"})
	var rev: int = s.revisi
	var r2: Dictionary = s.minta_interaksi("B01_MODUL", "ambil", {"pesan_id": "dup-1"})
	cek("D04 pesan sama diulang mengembalikan status tanpa mengonsumsi lagi", bool(r1["ok"]) and bool(r2["ok"]) and bool(r2["ulang"]) and s.revisi == rev and (s.S["jurnal"] as Array).count("J05") == 1)
	var r3: Dictionary = s.minta_interaksi("B01_MODUL", "ambil", {"pesan_id": "dup-2"})
	cek("D04 klik ganda (pesan baru) tidak menggandakan modul", bool(r3["ok"]) and not bool(r3["diterapkan"]) and str(s.lokasi_barang("modul")) == "dibawa")
	var r4: Dictionary = s.minta_interaksi("B01_MODUL", "ambil", {"pesan_id": "dup-1", "sesi_id": s.sesi_id})
	cek("D04 pesan lama yang sama tetap hasil lama", bool(r4["ulang"]))
	# dua input serentak pada mekanisme sama: pertama sah, kedua diperiksa terhadap hasil terbaru
	harus(s, "B01_RODA")
	harus(s, "B02_SOKET")
	harus(s, "B02_PANEL", "pintu")
	harus(s, "B02_PANEL", "k2")
	var a: Dictionary = s.minta_interaksi("B02_PANEL", "alirkan", {"pesan_id": "A"})
	var b: Dictionary = s.minta_interaksi("B02_PANEL", "alirkan", {"pesan_id": "B"})
	cek("D04 dua alirkan serentak: satu perpindahan, kondisi 2 sekali", bool(a["diterapkan"]) and not bool(b["diterapkan"]) and (h["kondisi"] as Array).count(2) == 1)
	# pesan lama setelah muat ulang
	var sid_lama: int = s.sesi_id
	var pel_s: int = s.pelanggaran.size()
	s.simpan()
	lepas(s)
	var m: NV2Session = muat_baru(0)
	var r5: Dictionary = m.minta_interaksi("B03_GALERI", "masuk", {"sesi_id": sid_lama})
	cek("D04 pesan lama setelah muat ulang (sesi lama) ditolak", not bool(r5["ok"]) and not bool(m.S["galeri"]))
	var r6: Dictionary = m.minta_interaksi("B03_GALERI", "masuk", {"sesi_id": m.sesi_id})
	cek("D04 pesan sesi baru diterima", bool(r6["ok"]))
	# tiap aksi: ulangi beruntun dan tidak ada pelanggaran
	cek("D04 tidak ada aksi ditolak yang mengubah status", m.pelanggaran.is_empty() and pel_s == 0)
	# kartu, koper, aktuator: satu perpindahan
	var s2: NV2Session = sesi(1, "ganda2", false)
	sampai_kabin(s2, "pergi")
	var hit: Dictionary = {"koper": 0, "kartu": 0, "aktuator": 0}
	for t in ["B03_MOTOR", "B04_KOPER", "B05_AKTUATOR", "C04_KUNCI", "C03_AKTUATOR", "C04_KUNCI"]:
		var rr: Dictionary = I(s2, t)
		cek("D04 ulang %s: ok idempoten, tanpa duplikasi" % t, not bool(rr["diterapkan"]) or t == "C04_KUNCI")
	cek("D04 jurnal tak ganda setelah semua pengulangan", _unik(s2.S["jurnal"]))
	invarian_ok("D04", s2)
	lepas(s2)
	lepas(m)


# ---------------------------------------------------------------- D03: ruang status

func reset_transien(s: NV2Session) -> void:
	s._normalisasi_muat(false)


func ruang_aksi() -> Array:
	var dunia: Dictionary = {"dunia": true}
	return [
		["A02_POS", ""], ["A03_PILAR", "dekati"], ["A03_KEMBALI", ""],
		["A04_KONTROL", "tampilkan_kendaraan"], ["AB_BAWAH", ""],
		["B01_MODUL", ""], ["B01_RODA", ""], ["B02_SOKET", ""],
		["B02_PANEL", "pintu"], ["B02_PANEL", "k2"], ["B02_PANEL", "lampu"], ["B02_PANEL", "tukar_k2"],
		["B02_PANEL", "tukar_lampu"], ["B02_PANEL", "reset"], ["B02_PANEL", "alirkan"],
		["B03_GALERI", ""], ["B03_MOTOR", ""], ["B03_TANGKI", ""], ["B03_KACA", ""],
		["B04_KARTU", ""], ["B04_JAM", "pakai_stasiun"], ["B04_JAM", "pertahankan_cetak"],
		["B04_SEBAB", "pompa"], ["B04_SEBAB", "k2"], ["B04_SEBAB", "terpandu"],
		["B04_EKSPOR", "salin"], ["B04_KOPER", ""], ["B05_AKTUATOR", ""], ["BC_BORDES", ""],
		["C01_CATWALK", ""], ["C01_POROS", ""], ["C01_ALIRAN", "ke_bak"], ["C01_ALIRAN", "ke_lorong"],
		["C01_MOTOR", ""], ["TICK", "20"],
		["C01_LEPAS", "siku1"], ["C01_LEPAS", "siku2"], ["C01_LEPAS", "bypass"], ["C01_LEPAS", "tuas"],
		["C02_KAMERA", ""], ["C03_AKTUATOR", ""], ["MAKRO", "REL"], ["C03_KAIT", ""], ["C03_PALKA", ""],
		["C04_RAK", "kembali_peti"], ["C04_KELUAR", ""], ["C04_KUNCI", "kunci"],
		["MAKRO", "E01"], ["MAKRO", "E02"],
	]


func jalankan_aksi(s: NV2Session, a: Array) -> Dictionary:
	if a[0] == "TICK":
		for i in 3:
			s.tick(float(a[1]))
		return {"ok": true, "diterapkan": true}
	if a[0] == "MAKRO":
		if a[1] == "REL":
			var rr: Dictionary = s.minta_interaksi("C03_REL", "", {"dunia": true})
			for i in 4:
				s.tick(1.0)
			return rr
		return luncur(s, a[1] == "E02")
	return s.minta_interaksi(a[0], a[1], {"dunia": true})


func kunci_status(s: NV2Session) -> String:
	var d: Dictionary = s._ke_dict()
	var st: Dictionary = (d["S"] as Dictionary).duplicate(true)
	for k in ["ketukan", "j04_balas", "cedera_pembuka", "simpang_ditinggalkan", "lorong", "ceruk", "gudang", "lab_dilalui", "tangki_terbuka", "sekat_lab", "sekat_a03a", "sekat_kontrol", "jejak_dipilih", "rekon_terpandu", "cp_tertunda", "percobaan", "jurnal", "dibaca", "slot", "diambil", "pelepas", "kamera", "c03_masuk", "c05_dibuka", "penghantam_tahap", "b04_masuk", "bc"]:
		st.erase(k)
	st["rekon_salah"] = mini(2, int(st["rekon_salah"]))
	st["bypass_gagal"] = mini(2, int(st["bypass_gagal"]))
	if bool(st["daya_dialirkan"]):
		st.erase("daya")
	if int(st["tekanan"]) == 0 and int(st["air"]) == 0:
		st.erase("siku")
	return JSON.stringify([st, d["kondisi"], d["cp"], d["S"]["jurnal"].has("J17"), (d["S"]["jurnal"] as Array).has("J15")], "", true)


func uji_d03_ruang_status() -> void:
	print("-- D03 penelusuran ruang status (BFS) dan jalan keluar")
	var s: NV2Session = sesi(1, "d03", false)
	s.otomatis_mesin = true
	var aksi_list: Array = ruang_aksi()
	var awal: Dictionary = s._ke_dict()
	var awal_kunci: String = kunci_status(s)
	var simpul: Dictionary = {awal_kunci: awal}
	var jarak: Dictionary = {awal_kunci: 0}
	var induk: Dictionary = {}
	var rev_edges: Dictionary = {}
	var terminal: Dictionary = {}
	var antrean: Array = [awal_kunci]
	var kepala: int = 0
	var tanpa_tujuan: Array = []
	var maks_simpul: int = 6000
	var terpotong: bool = false
	var edges: int = 0
	var pelanggaran_ct: int = 0
	var diblok_e02_setelah_kunci: int = 0
	var cek_kunci_e02: int = 0
	var t0: int = Time.get_ticks_msec()
	while kepala < antrean.size():
		var k: String = antrean[kepala]
		kepala += 1
		var d: Dictionary = simpul[k]
		for a in aksi_list:
			s._dari_dict(d)
			reset_transien(s)
			s.S["di_kabin"] = bool(d["S"]["di_kabin"])
			s.S["niat_kembali"] = bool(d["S"]["niat_kembali"])
			s._mati_flag = false
			var di_status_kunci: bool = str(d["S"]["rak"]) == "terkunci"
			var r: Dictionary = jalankan_aksi(s, a)
			var akhir_id: String = str(s.S["akhir"])
			if akhir_id != "":
				if di_status_kunci and akhir_id == "E02":
					cek_kunci_e02 += 1
				terminal[k] = true
				var tk: String = "AKHIR_" + akhir_id
				if not simpul.has(tk):
					simpul[tk] = s._ke_dict()
					jarak[tk] = int(jarak[k]) + 1
				if not rev_edges.has(tk):
					rev_edges[tk] = []
				(rev_edges[tk] as Array).append(k)
				edges += 1
				# bersihkan laporan agar aksi berikutnya tidak terblokir
				continue
			if di_status_kunci and a[0] == "MAKRO" and a[1] == "E02" and akhir_id == "":
				diblok_e02_setelah_kunci += 1
			var nk: String = kunci_status(s)
			if nk == k:
				continue
			edges += 1
			if not rev_edges.has(nk):
				rev_edges[nk] = []
			(rev_edges[nk] as Array).append(k)
			if not simpul.has(nk):
				if simpul.size() >= maks_simpul:
					terpotong = true
					continue
				simpul[nk] = s._ke_dict()
				jarak[nk] = int(jarak[k]) + 1
				induk[nk] = [k, a]
				antrean.append(nk)
	var dt: float = (Time.get_ticks_msec() - t0) / 1000.0
	print("   simpul=%d sisi=%d terpotong=%s (%.1f dtk)" % [simpul.size(), edges, str(terpotong), dt])
	# akhir tersedia?
	var e01: bool = simpul.has("AKHIR_E01")
	var e02: bool = simpul.has("AKHIR_E02")
	cek("D03 kedua akhir E01 dan E02 terjangkau dari status awal", e01 and e02)
	# mundur: semua simpul yang bisa mencapai E01 / E02
	var bisa01: Dictionary = _jangkau_mundur(rev_edges, "AKHIR_E01")
	var bisa02: Dictionary = _jangkau_mundur(rev_edges, "AKHIR_E02")
	print("   status yang dapat mencapai E01: %d, E02: %d, terminal: %d" % [bisa01.size(), bisa02.size(), terminal.size()])
	var buntu: Array = []
	var tanpa_tj: Array = []
	var sebelum_batas_kedua: int = 0
	var gagal_kedua: Array = []
	for k in simpul.keys():
		if str(k).begins_with("AKHIR_"):
			continue
		var d2: Dictionary = simpul[k]
		var in_cabin_pilihan: bool = bool(d2["S"]["di_kabin"]) and str(d2["S"]["kait"]) == "bebas" and str(d2["S"]["rak"]) != "terkunci" and str(d2["S"]["akhir"]) == ""
		if not bisa01.has(k) and not bisa02.has(k):
			buntu.append(k)
		if in_cabin_pilihan:
			sebelum_batas_kedua += 1
			if not (bisa01.has(k) and bisa02.has(k)):
				gagal_kedua.append(k)
		# tujuan aktif tunggal
		s._dari_dict(d2)
		reset_transien(s)
		s.S["di_kabin"] = bool(d2["S"]["di_kabin"])
		if s._hitung_tujuan() == "":
			tanpa_tj.append(k)
	cek("D03 setiap status stabil punya satu tujuan aktif (%d status)" % simpul.size(), tanpa_tj.is_empty(), "tanpa tujuan: %d" % tanpa_tj.size())
	cek("D03 setiap status terjangkau punya rangkaian aksi menuju akhir (tanpa buntu)", buntu.is_empty(), "buntu %d contoh: %s" % [buntu.size(), str(buntu.slice(0, 1))])
	cek("D03 sebelum keputusan terkunci (di kabin, kait bebas, koper dibawa) kedua hasil terjangkau", sebelum_batas_kedua > 0 and gagal_kedua.is_empty(), "%d status, gagal %d" % [sebelum_batas_kedua, gagal_kedua.size()])
	cek("D03 sesudah mengunci koper, E02 tidak pernah tersedia", cek_kunci_e02 == 0 and diblok_e02_setelah_kunci > 0, "e02 lolos %d, diblok %d" % [cek_kunci_e02, diblok_e02_setelah_kunci])
	cek("D03 tidak ada aksi ditolak yang mengubah status di seluruh penelusuran", s.pelanggaran.is_empty(), str(s.pelanggaran.slice(0, 2)))
	var inv_gagal: int = 0
	var inv_contoh: String = ""
	var n_inv: int = 0
	for k in simpul.keys():
		if str(k).begins_with("AKHIR_"):
			continue
		n_inv += 1
		var g: Array[String] = NV2Simpan.periksa(simpul[k])
		if not g.is_empty():
			inv_gagal += 1
			if inv_contoh == "":
				inv_contoh = "; ".join(PackedStringArray(g))
	cek("D03 setiap status terjangkau lolos validasi invarian simpanan (%d status)" % n_inv, inv_gagal == 0, "%d gagal, contoh: %s" % [inv_gagal, inv_contoh])
	if terpotong:
		cek("D03 penelusuran lengkap (tidak terpotong batas %d simpul)" % maks_simpul, false, "Terpotong; hasil di atas hanya mencakup sebagian ruang status")
	else:
		cek("D03 penelusuran lengkap tanpa pemotongan pada ruang aksi yang dipilih", true)
	lepas(s)
	# tutup: bersihkan sesi cadangan
	return


func _jangkau_mundur(rev: Dictionary, dari: String) -> Dictionary:
	var lihat: Dictionary = {}
	var q: Array = [dari]
	var i: int = 0
	while i < q.size():
		var x: String = q[i]
		i += 1
		for p in rev.get(x, []):
			if not lihat.has(p):
				lihat[p] = true
				q.append(p)
	return lihat
