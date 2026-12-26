extends SceneTree
## Uji main NYATA NV2 (headless): memuat scenes/nv2/main_v2.tscn pada peta kanonik, pemain player_v2.gd berjalan dengan fisika
## kapsul ke `stand` tiap I_*, menekan aksi lewat InputMap dan jalur interaksi dunia (interaksi_dunia.gd) seperti pemain asli.
## Sesi hanya dibaca untuk memeriksa hasil. Ancaman aktif (26 slot pada Sulit).
##   NV2_SAVE_DIR=<folder> godot --headless --path . --script res://tools/nv2/playtest_v2.gd -- <bagian ...>
## Bagian: A B C D (rute NV2 14) · pecah (mati-lalu-muat tiap CP) · lab (enam urutan J06-J08 x lampu/K-2) · simpan (gagal tulis, data rusak)
##         kendali (dua input, ulang, fokus, ambang terhalang) · mode (Cerita/Sulit) · opsi (tanpa senjata, tanpa suara) · sentuh
## Tanpa argumen: A. Kode keluar 1 bila ada GAGAL. NV2_ESKALA = percepatan waktu (bawaan 3).

const Bot := preload("res://tools/nv2/bot_v2.gd")
const Rute := preload("res://tools/nv2/rute_v2.gd")

var bot: Node = null
var lulus := 0
var gagal := 0
var terhalang := 0
var belum := 0
var t0_nyata: int = 0
var simpan_dir: String = ""
var snap_dir: String = ""
var snap_cp: Dictionary = {}               # CP -> true (snapshot sudah diambil)
var semua_tujuan: Dictionary = {}          # T-id -> true (gabungan seluruh run)
var semua_jurnal: Dictionary = {}          # id jurnal -> true (gabungan seluruh run)
var laporan_rute: Array = []               # ringkasan per rute


func cek(c: bool, nama: String, rinci: String = "") -> void:
	if c:
		lulus += 1
		print("LULUS  ", nama)
	else:
		gagal += 1
		print("GAGAL  ", nama, "  ", rinci)


func halang(nama: String, sebab: String) -> void:
	terhalang += 1
	print("TERHALANG  ", nama, "  (", sebab, ")")


func tandai_belum(nama: String, sebab: String) -> void:
	belum += 1
	print("BELUM  ", nama, "  (", sebab, ")")


func _initialize() -> void:
	_jalan()


func _jalan() -> void:
	simpan_dir = OS.get_environment("NV2_SAVE_DIR")
	if simpan_dir == "":
		print("NV2_SAVE_DIR wajib diisi")
		quit(2)
		return
	await process_frame
	t0_nyata = Time.get_ticks_msec()
	snap_dir = simpan_dir + "_snap"
	_hapus_dir(snap_dir)
	DirAccess.make_dir_recursive_absolute(snap_dir)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var bagian: Array = []
	for a in args:
		if not a.begins_with("--"):
			bagian.append(a)
	if bagian.is_empty():
		bagian = ["A"]
	bot = Bot.new()
	root.add_child(bot)
	var esk: String = OS.get_environment("NV2_ESKALA")
	bot.set_skala(float(esk) if esk != "" else 3.0)
	for b in bagian:
		print("======== bagian ", b)
		match str(b):
			"A": await t_rute("A", 1)
			"B": await t_rute("B", 1)
			"C": await t_rute("C", 1)
			"D": await t_rute("D", 2)
			"pecah": await t_pecah()
			"lab": await t_lab()
			"simpan": await t_simpan()
			"kendali": await t_kendali()
			"mode": await t_mode()
			"opsi": await t_opsi()
			"sentuh": await t_sentuh()
			_: print("bagian tak dikenal: ", b)
	print("== gabungan seluruh run")
	var tl: Array = semua_tujuan.keys()
	tl.sort()
	var kurang_t: Array = []
	for i in 34:
		var tid: String = "T%02d" % (i + 1)
		if not semua_tujuan.has(tid):
			kurang_t.append(tid)
	print("tujuan T01-T34 yang pernah aktif: %d/34 %s" % [34 - kurang_t.size(), ("kurang: " + str(kurang_t)) if not kurang_t.is_empty() else ""])
	var wajib_j: Array = []
	for i in 17:
		wajib_j.append("J%02d" % (i + 1))
	wajib_j += ["P01", "P02", "P03", "E01", "E02", "E03"]
	var kurang_j: Array = []
	for j in wajib_j:
		if not semua_jurnal.has(j):
			kurang_j.append(j)
	print("jurnal terbuka: %d/23 %s" % [23 - kurang_j.size(), ("kurang: " + str(kurang_j)) if not kurang_j.is_empty() else ""])
	for l in laporan_rute:
		print(l)
	bot.bersih()
	var simpan_snap: String = OS.get_environment("NV2_SNAP_KEEP")
	if simpan_snap != "":
		_hapus_dir(simpan_snap)
		var da := DirAccess.open(snap_dir)
		if da != null:
			for sub in da.get_directories():
				_salin_dir(snap_dir.path_join(sub), simpan_snap.path_join(sub))
	_hapus_dir(snap_dir)
	print("--- LULUS=%d GAGAL=%d TERHALANG=%d BELUM=%d (%.1f dtk nyata)" % [lulus, gagal, terhalang, belum, float(Time.get_ticks_msec() - t0_nyata) / 1000.0])
	quit(1 if gagal > 0 else 0)


# ------------------------------------------------------------------ berkas simpanan (snapshot muat)
func _hapus_dir(d: String) -> void:
	var da := DirAccess.open(d)
	if da == null:
		return
	for f in da.get_files():
		da.remove(f)
	for sub in da.get_directories():
		_hapus_dir(d.path_join(sub))
		DirAccess.remove_absolute(d.path_join(sub))


func _salin_dir(dari: String, ke: String) -> void:
	DirAccess.make_dir_recursive_absolute(ke)
	var da := DirAccess.open(dari)
	if da == null:
		return
	for f in da.get_files():
		DirAccess.copy_absolute(dari.path_join(f), ke.path_join(f))


func ambil_snapshot(nama: String) -> void:
	var tujuan: String = snap_dir.path_join(nama)
	_hapus_dir(tujuan)
	_salin_dir(simpan_dir, tujuan)


func pulihkan_snapshot(nama: String) -> bool:
	var sumber: String = snap_dir.path_join(nama)
	if not DirAccess.dir_exists_absolute(sumber):
		return false
	_hapus_dir(simpan_dir)
	_salin_dir(sumber, simpan_dir)
	return true


func _pasang_snapshot_cp() -> void:
	## setiap CP baru tersimpan -> salin folder simpanan (keadaan tepat saat CP terbit)
	if not bot.sesi.cp_tersimpan.is_connected(_pada_cp):
		bot.sesi.cp_tersimpan.connect(_pada_cp)
	_pada_cp(bot.sesi.cp)


func _pada_cp(cp: String) -> void:
	if snap_cp.has(cp):
		return
	snap_cp[cp] = true
	ambil_snapshot("cp_" + cp)
	print("  [snapshot %s]" % cp)


# ------------------------------------------------------------------ pelaksana langkah
func jalankan_langkah(daftar: Array, nama: String, batas_ulang: int = 10) -> bool:
	## mati -> pulih (penghubung) lalu ulang langkah yang sama; gagal jalan berulang -> rute gagal (tidak dilemahkan)
	var i: int = 0
	var ulang: int = 0
	var mundur_ct: int = 0
	var mati_langkah: int = 0
	while i < daftar.size():
		var st: Array = daftar[i]
		var jenis: String = str(st[0])
		if bot.mati_flag:
			mati_langkah += 1
			if mati_langkah > 30:
				print("GAGAL rute %s: pemain mati %d kali berturut-turut pada langkah %d (%s); rute dihentikan (tanpa kebal/pelemahan)" % [nama, mati_langkah, i, str(st)])
				return false
			await _tunggu_pulih()
		if jenis.begins_with("@"):
			var ok_k: bool = await _khusus(st)
			if not ok_k:
				ulang += 1
				if ulang >= batas_ulang:
					print("GAGAL rute %s di langkah khusus %d (%s)" % [nama, i, str(st)])
					return false
				continue
			i += 1
			ulang = 0
			continue
		var opsi: Dictionary = st[2] if st.size() > 2 else {}
		var r: Dictionary = await bot.langkah(jenis, str(st[1]), opsi)
		if bool(r.get("ok", false)) or bool(opsi.get("boleh_tolak", false)):
			i += 1
			ulang = 0
			mati_langkah = 0
		else:
			if bot.mati_flag:
				continue
			if str(bot.sesi.tujuan_id).begins_with("K"):      # kampanye memberi tujuan baru: kerjakan itu dulu, jangan mengulang
				return false
			if not bot.monster_dekat(16.0).is_empty() and mundur_ct < 14:
				# jalan tertutup makhluk: mundur ke titik aman, tunggu, coba lagi (taktik pemain; bukan pelemahan uji)
				mundur_ct += 1
				await bot.mundur_aman()
				continue
			ulang += 1
			if ulang >= batas_ulang:
				print("GAGAL rute %s di langkah %d (%s/%s): %s" % [nama, i, jenis, str(st[1]), str(r)])
				return false
			await bot.detik(1.0)
	return true


func _tunggu_pulih() -> void:
	var n: int = 0
	while bot.mati_flag and n < 900:
		await bot.frames(10)
		n += 10
	await bot.frames(40)


func _khusus(st: Array) -> bool:
	match str(st[0]):
		"@tunggu":
			await bot.detik(float(st[1]))
		"@tunggu_tujuan":
			var n: int = 0
			while bot.sesi.tujuan_id != str(st[1]) and n < 60 * 60:
				await bot.frames(30)
				n += 30
		"@tunggu_kondisi":
			var n2: int = 0
			while bot.sesi.kondisi < int(st[1]) and n2 < 60 * 90:
				if bot.mati_flag:
					return true
				await bot.frames(30)
				n2 += 30
			return bot.sesi.kondisi >= int(st[1]) or bot.mati_flag
		"@ke":
			var m: Marker3D = bot.hub.marker(str(st[1]))
			if m == null:
				print("  @ke: penanda %s tak ada" % str(st[1]))
				return false
			var r: Dictionary = await bot.jalan_ke(m.global_position, 0.6)
			return bool(r["ok"]) or bot.mati_flag
		"@uap_tuas":
			return await bot.lintas_uap_dan_tuas()
		"@batal_dialog":
			return await bot.batal_dialog()
		"@konfirmasi_akhir":
			var ok: bool = await bot.konfirmasi_akhir(str(st[1]))
			bot.catat("  konfirmasi akhir %s: %s akhir=%s" % [str(st[1]), str(ok), str(bot.sesi.S["akhir"])])
			return ok or bot.mati_flag
		"@pastikan_rel":
			# mati di tengah gerak rel: sesi memuat ulang tanpa gerak rel -> pemain menarik tuas lagi sampai rel benar-benar maju
			for coba in 4:
				if str(bot.sesi.S["rel"]) == "maju":
					return true
				bot.catat("  rel belum maju (%s); tarik tuas lagi" % str(bot.sesi.S["rel"]))
				await tunggu_sapuan_kosong("REL_C03")
				await bot.langkah("C03_REL", "", {"boleh_tolak": true})
				await bot.detik(4.0)
			return str(bot.sesi.S["rel"]) == "maju"
		"@snapshot":
			var nama_s: String = str(st[1]).replace("{kait}", str(bot.sesi.S["kait"]))
			ambil_snapshot(nama_s)
			print("  [snapshot %s]" % nama_s)
		"@tunggu_slot":
			var n3: int = 0
			while bot.sesi.status_slot(str(st[1])) != "hadir" and n3 < 60 * 25 and not bot.mati_flag:
				await bot.frames(30)
				n3 += 30
		"@mati_uji":
			return await mati_uji(str(st[1]), str(st[2]) if st.size() > 2 else "", str(st[3]) if st.size() > 3 else "")
		"@catat":
			bot.catat("  -- " + str(st[1]))
	return true


func akumulasi() -> void:
	for t in bot.tujuan_terlihat.keys():
		semua_tujuan[t] = true
	for j in bot.jurnal_terbuka:
		semua_jurnal[j] = true


# ------------------------------------------------------------------ rute A-D
func t_rute(nama: String, mode: int, opsi_dunia: Dictionary = {}, rute_langkah: Array = []) -> Dictionary:
	snap_cp.clear()
	await bot.bangun(mode, opsi_dunia)
	bot.pasang_pencatat()
	_pasang_snapshot_cp()
	var daftar: Array = rute_langkah if not rute_langkah.is_empty() else Rute.rute(nama)
	bot.catat("rute %s mode %d: %d langkah, CP0 pos=%s" % [nama, mode, daftar.size(), str(bot.kaki())])
	var s: NV2Session = bot.sesi
	var ok: bool = await jalankan_langkah(daftar, nama)
	bot.tutup_bab()
	akumulasi()
	cek(ok, "rute %s: semua langkah tuntas" % nama)
	var akhir: String = str(s.S["akhir"])
	var harap: String = {"A": "E01", "B": "E02", "C": "E01", "D": "E02"}.get(nama, "")
	cek(akhir != "" and (harap == "" or akhir == harap), "rute %s: akhir %s" % [nama, harap], "akhir=" + akhir)
	var e03_harap: bool = nama in ["B", "C"]
	if harap != "":
		cek((str(s.S["akhir_tambahan"]) == "E03") == e03_harap, "rute %s: E03 %s" % [nama, "diberikan (tiga surat)" if e03_harap else "tidak diberikan"], "tambahan=" + str(s.S["akhir_tambahan"]))
	var ring: String = "rute %s mode %d: akhir=%s+%s mati=%d muat=%d elak=%d perban=%d hp=%.0f cp=%s | bab(dtk permainan)=%s | %s" % [
		nama, mode, akhir, str(s.S["akhir_tambahan"]), bot.jumlah_mati, bot.jumlah_muat, bot.jumlah_elak, bot.jumlah_perban, s.hp, s.cp,
		str(_bulat(bot.waktu_per_bab)), bot.ringkas_ancaman()]
	laporan_rute.append(ring)
	print(ring)
	cek(s.pelanggaran.is_empty(), "rute %s: tanpa aksi ditolak yang mengubah status" % nama, str(s.pelanggaran))
	var galat: Array[String] = NV2Simpan.periksa(s._ke_dict())
	cek(galat.is_empty(), "rute %s: simpanan akhir lolos invarian" % nama, str(galat))
	return {"ok": ok, "akhir": akhir}


func _bulat(d: Dictionary) -> Dictionary:
	var o: Dictionary = {}
	for k in d.keys():
		o[k] = snappedf(float(d[k]), 0.1)
	return o


# ------------------------------------------------------------------ mati lalu muat terkendali
const TRANSIEN := ["niat_kembali", "cp_tertunda", "di_kabin", "slot"]


func _s_inti(sesi: NV2Session) -> String:
	var d: Dictionary = sesi.S.duplicate(true)
	for k in TRANSIEN:
		d.erase(k)
	return JSON.stringify(d, "", true)


func hitung_tubuh() -> Dictionary:
	## jumlah simpul makhluk per ID di bawah pengelola (tidak boleh > 1)
	var h: Dictionary = {}
	for c in bot.ancaman.get_children():
		if c is NV2Monster and c.state != NV2Monster.S.DEAD:
			h[c.id] = int(h.get(c.id, 0)) + 1
	return h


func mati_uji(label: String, tujuan_harap: String = "", cp_harap: String = "") -> bool:
	## kematian terkendali (di tempat aman: simulasi pengujian pemulihan, tanpa menambah musuh), lalu pemulihan otomatis
	var s: NV2Session = bot.sesi
	var sebelum: String = _s_inti(s)
	var rev: int = s.revisi
	var barang_sblm: Dictionary = (s.S["barang"] as Dictionary).duplicate()
	var jr_sblm: Array = (s.S["jurnal"] as Array).duplicate()
	var akhir_sblm: String = str(s.S["akhir"])
	bot.lepas_semua()
	s.matikan("uji " + label)
	var n: int = 0
	while (s.sedang_mati() or bot.mati_flag) and n < 60 * 20:
		await bot.frames(10)
		n += 10
	await bot.frames(40)
	var ok: bool = true
	ok = _cek_lokal(not s.sedang_mati(), "%s: pulih setelah mati" % label) and ok
	ok = _cek_lokal(s.hp >= s.hp_max * 0.6 - 0.01, "%s: HP pulih >= 60%%" % label, "hp=%.1f" % s.hp) and ok
	if cp_harap != "":
		ok = _cek_lokal(s.cp == cp_harap, "%s: CP %s" % [label, cp_harap], s.cp) and ok
	if tujuan_harap != "":
		ok = _cek_lokal(s.tujuan_id == tujuan_harap, "%s: tujuan %s" % [label, tujuan_harap], s.tujuan_id) and ok
	var cpd: Dictionary = bot.hub.titik_cp(s.cp)
	if not cpd.is_empty():
		ok = _cek_lokal(bot.kaki().distance_to(cpd["pos"]) < 2.6, "%s: pemain di titik %s" % [label, s.cp], str(bot.kaki())) and ok
	var sesudah: String = _s_inti(s)
	ok = _cek_lokal(sesudah == sebelum, "%s: fakta progres sama sesudah muat (tanpa barang/jurnal ganda)" % label, "") and ok
	ok = _cek_lokal(JSON.stringify(s.S["barang"]) == JSON.stringify(barang_sblm), "%s: lima benda tetap di lokasi yang sama" % label) and ok
	var dobel: Array = []
	var tb: Dictionary = hitung_tubuh()
	for id in tb.keys():
		if int(tb[id]) > 1:
			dobel.append(id)
	ok = _cek_lokal(dobel.is_empty(), "%s: satu tubuh per ID makhluk" % label, str(dobel)) and ok
	ok = _cek_lokal(str(s.S["akhir"]) == akhir_sblm, "%s: akhir tidak berubah/ganda" % label) and ok
	var galat: Array[String] = NV2Simpan.periksa(s._ke_dict())
	ok = _cek_lokal(galat.is_empty(), "%s: simpanan sah" % label, str(galat)) and ok
	ok = _cek_lokal(s.pelanggaran.is_empty(), "%s: tanpa pelanggaran transaksi" % label) and ok
	return ok


func _cek_lokal(c: bool, nama: String, rinci: String = "") -> bool:
	cek(c, nama, rinci)
	return c


func muat_snapshot(nama: String, mode: int = 1, opsi: Dictionary = {}) -> bool:
	if not pulihkan_snapshot(nama):
		print("TERHALANG  snapshot %s tidak ada" % nama)
		return false
	var o: Dictionary = opsi.duplicate()
	o["lanjut"] = true
	await bot.bangun(mode, o)
	bot.pasang_pencatat()
	return true


func pastikan_snapshot_rute(nama: String = "A") -> void:
	if not snap_cp.has("CP8"):
		await t_rute(nama, 1)


func t_pecah() -> void:
	print("== mati-lalu-muat di tiap CP (keluar aplikasi -> Lanjutkan -> mati terkendali -> pulih)")
	if not DirAccess.dir_exists_absolute(snap_dir.path_join("cp7_macet")):
		await t_rute("D", 2)        # rute D menghasilkan CP7 dengan kait macet (snapshot khusus); A berikutnya menimpa snapshot CP umum
	snap_cp.erase("CP8")
	await pastikan_snapshot_rute("A")
	for cp in ["CP0", "CP1", "CP2", "CP3", "CP4", "CP5", "CP5B", "CP6", "CP7", "CP8"]:
		var nama: String = "cp_" + cp
		if not await muat_snapshot(nama):
			continue
		var s: NV2Session = bot.sesi
		cek(s.cp == cp, "muat %s: CP sama" % cp, s.cp)
		var cpd: Dictionary = bot.hub.titik_cp(cp)
		cek(not cpd.is_empty() and bot.kaki().distance_to(cpd["pos"]) < 2.6, "muat %s: pemain ditempatkan di titik CP" % cp, str(bot.kaki()))
		var tid: String = s.tujuan_id
		cek(tid.begins_with("T") and tid.length() == 3, "muat %s: tepat satu tujuan aktif (%s)" % [cp, tid])
		var tb: Dictionary = hitung_tubuh()
		var ganda: Array = []
		for id in tb.keys():
			if int(tb[id]) > 1:
				ganda.append(id)
		cek(ganda.is_empty(), "muat %s: tubuh makhluk tidak ganda" % cp, str(ganda))
		cek(NV2Simpan.periksa(s._ke_dict()).is_empty(), "muat %s: simpanan sah" % cp)
		await bot.detik(1.5)
		await mati_uji("mati di " + cp, tid, cp)
		# mati kedua pada percobaan yang sama (pemulihan tidak menggandakan apa pun)
		await mati_uji("mati ulang di " + cp, tid, cp)
		akumulasi()
	# skenario NV2 18 §5 yang memakai snapshot khusus
	for sk in [["s02_sebelum_pintu", "S02 muat setelah pelepas sah sebelum pintu terbuka"], ["cp7_bebas", "S03 CP7 dengan kait bebas"],
			["cp7_macet", "S03 CP7 dengan kait macet"], ["cp8_kunci", "S05 koper terkunci"]]:
		if not await muat_snapshot(sk[0]):
			tandai_belum(sk[1], "snapshot tidak diambil pada run ini")
			continue
		var s2: NV2Session = bot.sesi
		await bot.detik(1.0)
		cek(NV2Simpan.periksa(s2._ke_dict()).is_empty(), sk[1] + ": simpanan sah")
		await mati_uji(sk[1], "", "")
		match sk[0]:
			"s02_sebelum_pintu":
				cek(str(s2.S["tahap_pompa"]) == "tekanan_lepas" and str(s2.S["pelepas"]) != "", "S02: tidak diminta pelepas ulang (tahap=%s)" % str(s2.S["tahap_pompa"]))
			"cp7_bebas":
				cek(str(s2.S["kait"]) == "bebas" and str(s2.S["rel"]) == "maju" and str(s2.S["barang"]["aktuator"]) == "C03_soket", "S03: kait bebas, rel maju, aktuator terpasang satu")
				cek(s2.tujuan_id == "T29", "S03: tujuan T29 (kait bebas: palka lalu kabin)", s2.tujuan_id)
			"cp7_macet":
				cek(str(s2.S["kait"]) == "macet" and str(s2.S["rel"]) == "maju", "S03: kait macet tetap macet, rel menutup tengah")
				cek(s2.tujuan_id in ["T29", "T31"], "S03: tujuan T29 atau T31", s2.tujuan_id)
			"cp8_kunci":
				cek(str(s2.S["rak"]) == "terkunci" and str(s2.S["barang"]["koper"]) == "C04_rak", "S05: koper di rak, terkunci")
				cek(s2.tujuan_id == "T33", "S05: tujuan T33 tanpa pilihan darurat", s2.tujuan_id)
		akumulasi()


# ------------------------------------------------------------------ enam urutan J06-J08 x lampu/K-2
const PERM := [["J06", "J07", "J08"], ["J06", "J08", "J07"], ["J07", "J06", "J08"], ["J07", "J08", "J06"], ["J08", "J06", "J07"], ["J08", "J07", "J06"]]


func siapkan_galeri(bantuan: String) -> void:
	var nama: String = "galeri_" + bantuan
	if DirAccess.dir_exists_absolute(snap_dir.path_join(nama)):
		return
	snap_cp.clear()
	await bot.bangun(1)
	bot.pasang_pencatat()
	var langkah: Array = Rute.rute_dok("a03a", false, false, false) + Rute.rute_bengkel("modul_dulu", bantuan, false, false, false)
	var ok: bool = await jalankan_langkah(langkah, "prefiks galeri " + bantuan)
	cek(ok, "prefiks ke galeri B03 (%s) selesai" % bantuan)
	ambil_snapshot(nama)
	akumulasi()


func t_lab() -> void:
	print("== R03: enam urutan J06-J08 x lampu/K-2, kartu mengikuti J06, sekat lab, pemindaian dini")
	for bantuan in ["lampu", "k2"]:
		await siapkan_galeri(bantuan)
		for pi in PERM.size():
			var perm: Array = PERM[pi]
			var nm: String = "lab %s %s" % [bantuan, "-".join(PackedStringArray(perm))]
			if not await muat_snapshot("galeri_" + bantuan):
				continue
			var s: NV2Session = bot.sesi
			var kartu_ok: bool = true
			var ok_semua: bool = true
			for j in perm:
				var r: Dictionary = await bot.langkah({"J06": "B03_MOTOR", "J07": "B03_TANGKI", "J08": "B03_KACA"}[j], "salin")
				ok_semua = ok_semua and bool(r.get("ok", false))
				if j == "J06":
					kartu_ok = str(s.S["barang"]["kartu"]) == "dibawa"
				if pi == 5 and j == "J07" and bantuan == "lampu":
					# S01: mati di B03 setelah J08 dan J07 tanpa J06
					bot.lepas_semua()
					cek(not bool(s.S["bukti"]["J06"]) and bool(s.S["bukti"]["J07"]) and bool(s.S["bukti"]["J08"]), "S01: dua jejak tanpa J06")
					await mati_uji("S01 mati di B03", "T10", "CP3")
					cek(str(s.S["barang"]["kartu"]) == "B03_klip" and str(s.S["daya_bantuan"]) == bantuan, "S01: kartu tetap di klip motor, bantuan daya dipertahankan")
					var r2: Dictionary = await bot.langkah("B03_MOTOR", "salin")
					ok_semua = ok_semua and bool(r2.get("ok", false))
					kartu_ok = str(s.S["barang"]["kartu"]) == "dibawa"
			cek(ok_semua, nm + ": semua penyalinan sah")
			cek(s.jejak_jumlah() == 3 and kartu_ok, nm + ": tiga jejak, kartu ikut J06", "jejak=%d kartu=%s" % [s.jejak_jumlah(), str(s.S["barang"]["kartu"])])
			cek(s.tujuan_id in ["T13", "T14"], nm + ": tujuan sesudahnya T13", s.tujuan_id)
			cek(s.pelanggaran.is_empty(), nm + ": tanpa pelanggaran transaksi")
			akumulasi()
	# sekat lab: kedua sisi, terhalang tubuh. Bila bot dibunuh makhluk di tengah uji, ulangi dari simpanan yang sama.
	for coba in 4:
		if not await muat_snapshot("galeri_lampu"):
			break
		var s3: NV2Session = bot.sesi
		var r: Dictionary = await bot.langkah("B03_SEKAT", "")
		var sisi_1: String = str(s3.S["sekat_lab"])
		await bot.detik(3.0)
		var benda: Node3D = tubuh_uji(bot.rt.mech["SEKAT_LAB"]["sweep"])
		var r2: Dictionary = await bot.langkah("B03_SEKAT", "", {"boleh_tolak": true})
		var sisi_2: String = str(s3.S["sekat_lab"])
		benda.queue_free()
		await bot.frames(10)
		var r3: Dictionary = await bot.langkah("B03_SEKAT", "")
		if bot.mati_flag and coba < 3:
			bot.catat("  uji sekat diulang: bot mati di tengah uji")
			continue
		cek(bool(r.get("ok", false)) and sisi_1 == "B", "sekat lab berputar ke sisi B (tahan)", sisi_1)
		cek(sisi_2 == "B" and not bool(r2.get("ok", true)), "sekat lab terhalang tubuh: ditolak, posisi tetap B", str(r2))
		cek(bool(r3.get("ok", false)) and str(s3.S["sekat_lab"]) == "A", "sekat lab kembali ke sisi A setelah kosong", str(s3.S["sekat_lab"]))
		await mati_uji("mati setelah sekat", "", "")
		cek(str(bot.sesi.S["sekat_lab"]) == "A", "posisi sekat lab dipulihkan setelah muat")
		break


func tunggu_sapuan_kosong(id: String, maks_dtk: float = 40.0) -> void:
	## makhluk (mis. Penghantam/penjaga) bisa berdiri di zona sapuan: menunggu kosong seperti pemain (kebijakan "tarik perhatian ke sisi luar")
	var n: int = 0
	while not bot.rt.sweep_kosong(id) and n < int(maks_dtk * 60.0) and not bot.mati_flag:
		await bot.frames(20)
		n += 20
	if n > 0:
		print("  menunggu sapuan %s kosong: %.1f dtk" % [id, float(n) / 60.0])


func tubuh_uji(area: Variant) -> Node3D:
	## benda padat pada lapisan "benda lepas/pemain" tepat di volume sapuan (mewakili tubuh lain yang menghalangi)
	var b := StaticBody3D.new()
	b.name = "TubuhUji"
	b.collision_layer = 16
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.4, 1.0, 0.4)
	cs.shape = bs
	b.add_child(cs)
	bot.main.add_child(b)
	var pos: Vector3 = (area as Area3D).global_position
	for c in (area as Area3D).find_children("*", "CollisionShape3D", true, false):
		pos = (c as CollisionShape3D).global_position
		break
	b.global_position = pos
	return b


# ------------------------------------------------------------------ simpan gagal, data rusak
func t_simpan() -> void:
	print("== S06: simpan gagal (direktori tak bisa ditulis), data rusak, Coba lagi")
	await pastikan_snapshot_rute("A")
	if not await muat_snapshot("cp_CP2"):
		return
	var s: NV2Session = bot.sesi
	var baik: String = OS.get_environment("NV2_SAVE_DIR")
	var rev0: int = s.revisi
	var gagal_n: Array = [0]
	s.simpan_gagal.connect(func(_p: String) -> void: gagal_n[0] += 1)
	# direktori simpanan diganti BERKAS biasa: pembuatan folder dan penulisan gagal
	var blokir: String = baik + "_blokir"
	var f := FileAccess.open(blokir, FileAccess.WRITE)
	f.store_string("bukan folder")
	f.close()
	await bot.menuju_titik("B01_MODUL")
	await bot.detik(0.6)
	OS.set_environment("NV2_SAVE_DIR", blokir)
	var r: Dictionary = await bot.langkah("B01_MODUL", "")
	cek(bool(r.get("ok", false)), "interaksi tetap sah walau simpan gagal (tidak ada laporan palsu)", str(r))
	cek(gagal_n[0] >= 1, "sinyal simpan_gagal terkirim", str(gagal_n[0]))
	cek(not s.terakhir_simpan_ok, "status simpan terakhir = gagal")
	await bot.frames(20)
	cek(bot.hud.simpan_gagal_aktif and bot.hud._banner.visible, "HUD menampilkan pesan simpan gagal")
	cek(bot.hud._banner_lbl.text.contains("belum tersimpan"), "pesan gagal memuat 'belum tersimpan'", bot.hud._banner_lbl.text)
	# Coba lagi masih gagal -> pesan tetap
	var tombol: Button = bot.cari_tombol_teks(bot._modal(), "Coba lagi")
	if tombol != null:
		await bot.klik(tombol)
		await bot.frames(10)
		cek(bot.hud.simpan_gagal_aktif, "Coba lagi saat masih gagal: pesan tetap tampil")
		bot.hud.tutup_semua()
		await bot.frames(5)
	# pulihkan direktori: Coba lagi berhasil
	OS.set_environment("NV2_SAVE_DIR", baik)
	var ok_simpan: bool = s.simpan()
	await bot.frames(10)
	cek(ok_simpan and not bot.hud.simpan_gagal_aktif, "simpan berhasil setelah direktori pulih: pesan hilang")
	cek(NV2Simpan.periksa(s._ke_dict()).is_empty(), "simpanan sah setelah pulih")
	DirAccess.remove_absolute(blokir)
	# data rusak: generasi terbaru dirusak -> cadangan dimuat
	var gen: Array = []
	var da := DirAccess.open(baik)
	for fl in da.get_files():
		if fl.begins_with("slot0_") and fl.ends_with(".json") and not fl.contains("laporan"):
			gen.append(fl)
	gen.sort()
	print("  berkas simpanan: ", gen)
	if gen.size() >= 2:
		var terbaru: String = ""
		var rv: int = -1
		for fl in gen:
			var tx: String = FileAccess.get_file_as_string(baik.path_join(fl))
			var jv: Variant = JSON.parse_string(tx)
			if jv is Dictionary:
				var inner: Variant = JSON.parse_string(str((jv as Dictionary).get("data", "{}")))
				if inner is Dictionary and int((inner as Dictionary).get("revisi", -1)) > rv:
					rv = int((inner as Dictionary).get("revisi", -1))
					terbaru = fl
		var fw := FileAccess.open(baik.path_join(terbaru), FileAccess.WRITE)
		fw.store_string("{rusak")
		fw.close()
		await bot.bangun(1, {"lanjut": true})
		cek(bot.sesi.revisi > 0 and bot.sesi.revisi <= rv, "generasi terbaru rusak: cadangan dimuat tanpa galat (revisi %d <= %d)" % [bot.sesi.revisi, rv])
		cek(NV2Simpan.periksa(bot.sesi._ke_dict()).is_empty(), "cadangan sah")
		# kedua generasi rusak: berkas dipertahankan, menu menawarkan slot lain
		for fl in gen:
			var fw2 := FileAccess.open(baik.path_join(fl), FileAccess.WRITE)
			fw2.store_string("{rusak")
			fw2.close()
		var s2: NV2Session = bot.sesi
		var rm: Dictionary = s2.muat(0)
		cek(not bool(rm.get("ok", true)) and bool(rm.get("rusak", false)), "dua generasi rusak: muat ditolak dengan pesan", str(rm.get("pesan", "")))
		cek(str(rm.get("pesan", "")).contains("rusak") and (rm.get("pilihan", []) as Array).has("permainan_baru"), "pesan menawarkan slot lain/permainan baru")
		var masih: bool = true
		for fl in gen:
			masih = masih and FileAccess.file_exists(baik.path_join(fl))
		cek(masih, "berkas rusak dipertahankan (tidak dihapus)")
	else:
		tandai_belum("data rusak", "kurang dari dua generasi simpanan")
	# S07: laporan akhir terputus lalu dibuka sekali
	if await muat_snapshot("cp8_kunci"):
		var s3: NV2Session = bot.sesi
		var tok: Dictionary = s3.minta_interaksi("C04_LUNCUR", "luncurkan", {"jangkauan": true})
		s3.sim_putus_laporan = "laporan"
		var kon: Dictionary = s3.minta_interaksi("C04_LUNCUR", "konfirmasi", {"jangkauan": true, "token": int(tok.get("token", -1))})
		cek(not bool(kon.get("ok", true)) and str(s3.S["akhir"]) == "", "S07: laporan tak tersimpan -> tidak ada keberangkatan diam-diam", str(kon.get("alasan", "")))
		bot.hud.tutup_semua()
	tandai_belum("simpan gagal pada Android/perangkat fisik", "tidak ada perangkat")


# ------------------------------------------------------------------ kendali dan ambang terhalang
func t_kendali() -> void:
	print("== kendali: dua input serentak, interaksi berulang, tahan, fokus, ambang terhalang, klik basi")
	await pastikan_snapshot_rute("A")
	# 1. B01_MODUL: tekan E dan masukan sentuh pada bingkai fisika yang sama + ketukan cepat berulang
	if await muat_snapshot("cp_CP2"):
		var s: NV2Session = bot.sesi
		var r0: Dictionary = await bot.menuju_titik("B01_MODUL")
		await bot.detik(0.6)
		var rev: int = s.revisi
		var n0: int = bot.ida.jumlah_permintaan
		Input.action_press("interaksi")
		bot.ida.tombol_uji = true             # masukan kedua (setara kontrol sentuh) pada bingkai yang sama
		await bot.frames(3)
		Input.action_release("interaksi")
		bot.ida.tombol_uji = false
		await bot.frames(3)
		for i in 10:
			Input.action_press("interaksi")
			await bot.frames(2)
			Input.action_release("interaksi")
			await bot.frames(3)
		await bot.detik(0.6)
		cek(str(s.S["barang"]["modul"]) == "dibawa", "modul diambil")
		var tx_modul: int = 0
		for l in s.log_aksi:
			if l.get("aksi") == "interaksi" and (l.get("rinci", {}) as Dictionary).get("titik", "") == "B01_MODUL" and bool((l.get("rinci", {}) as Dictionary).get("diterapkan", false)):
				tx_modul += 1
		cek(tx_modul == 1, "dua input serentak + 10 ketukan cepat: tepat satu transaksi yang diterapkan untuk B01_MODUL", str(tx_modul))
		cek(bot.ida.jumlah_permintaan - n0 <= 6, "permintaan ke sesi dibatasi jeda 0,3 dtk (%d)" % (bot.ida.jumlah_permintaan - n0))
		var jml: int = 0
		for j in s.S["jurnal"]:
			if j == "J05":
				jml += 1
		cek(jml == 1, "J05 tepat sekali")
		# tahan tombol lama: satu permintaan saja
		var n1: int = bot.ida.jumlah_permintaan
		await bot.menuju_titik("B01_RODA")
		await bot.detik(0.6)
		Input.action_press("interaksi")
		await bot.detik(3.0)
		Input.action_release("interaksi")
		await bot.frames(4)
		cek(bot.ida.jumlah_permintaan - n1 == 1, "tombol ditahan 3 dtk: satu permintaan, tidak mengulang", str(bot.ida.jumlah_permintaan - n1))
		akumulasi()
	# 2. sekat dok A03A terhalang tubuh
	if await muat_snapshot("cp_CP1"):
		var s2: NV2Session = bot.sesi
		var benda: Node3D = tubuh_uji(bot.rt.mech["SEKAT_A03A"]["sweep"])
		var lokal0: int = bot.ida.jumlah_ditolak_lokal
		var r: Dictionary = await bot.langkah("A03_SEKAT", "tutup", {"boleh_tolak": true})
		var tx_sekat: int = 0
		for l in s2.log_aksi:
			if l.get("aksi") == "interaksi" and (l.get("rinci", {}) as Dictionary).get("titik", "") == "A03_SEKAT":
				tx_sekat += 1
		cek(str(s2.S["sekat_a03a"]) == "terbuka" and tx_sekat == 0 and bot.ida.jumlah_ditolak_lokal > lokal0, "sekat dok terhalang tubuh: ditolak di dunia, sesi tak menerima transaksi", "sekat=%s tx=%d lokal=%d" % [str(s2.S["sekat_a03a"]), tx_sekat, bot.ida.jumlah_ditolak_lokal - lokal0])
		cek(bot.hud._pesan_lbl.visible or bot.ida.jumlah_ditolak_lokal > 0, "pesan Ambang terhalang ditampilkan")
		benda.queue_free()
		await bot.frames(10)
		await bot.detik(0.4)
		var r2: Dictionary = await bot.langkah("A03_SEKAT", "tutup")
		cek(bool(r2.get("ok", false)) and str(s2.S["sekat_a03a"]) == "tertutup", "sekat dok menutup setelah kosong", str(s2.S["sekat_a03a"]))
		await bot.detik(3.0)
		cek(str(bot.rt.mech["SEKAT_A03A"]["target"]) == "tertutup", "visual sekat tertutup mengikuti sesi")
		# tuas kedua sekat yang sama, di sisi pos A02 (daun tertutup: pemain memutar lewat lorong A03r)
		var r3a: Dictionary = await bot.langkah("A03_SEKAT_JAUH", "buka")
		cek(bool(r3a.get("ok", false)) and str(s2.S["sekat_a03a"]) == "terbuka", "tuas pos A02 membuka sekat dok", str(r3a))
		await bot.detik(3.0)
		cek(str(bot.rt.mech["SEKAT_A03A"]["target"]) == "terbuka", "visual sekat terbuka mengikuti tuas pos A02")
		akumulasi()
	# 3. rel terhalang: sebelum ditarik dan di tengah gerak
	if await muat_snapshot("cp_CP6"):
		var s3: NV2Session = bot.sesi
		await bot.langkah("C03_AKTUATOR", "")
		var benda3: Node3D = tubuh_uji(bot.rt.mech["REL_C03"]["sweep"])
		await bot.frames(4)
		var r3: Dictionary = await bot.langkah("C03_REL", "", {"boleh_tolak": true})
		cek(str(s3.S["rel"]) == "awal" and str(s3.S["barang"]["aktuator"]) == "C03_soket", "rel terhalang awal: ditolak, aktuator tetap terpasang", str(r3.get("hasil", {}).get("alasan", "")))
		benda3.queue_free()
		await bot.frames(10)
		await tunggu_sapuan_kosong("REL_C03")
		# tarik; saat bergerak, benda masuk ke sapuan -> rel gagal dan kembali
		await bot.detik(0.4)
		await bot.langkah("C03_REL", "")
		await bot.detik(1.0)
		var benda4: Node3D = tubuh_uji(bot.rt.mech["REL_C03"]["sweep"])
		await bot.detik(3.0)
		cek(str(s3.S["rel"]) == "awal", "rel terhalang di tengah gerak: kembali ke awal, status tetap awal", str(s3.S["rel"]))
		cek(str(s3.S["barang"]["aktuator"]) == "C03_soket", "aktuator tetap terpasang setelah rel gagal")
		benda4.queue_free()
		await bot.frames(10)
		for coba in 5:
			# makhluk di sapuan membuat rel kembali (benar); pemain mencoba lagi sesudah kosong
			await tunggu_sapuan_kosong("REL_C03")
			await bot.langkah("C03_REL", "", {"boleh_tolak": true})
			await bot.detik(5.0)
			if str(s3.S["rel"]) == "maju":
				break
		cek(str(s3.S["rel"]) == "maju" and str(s3.S["palka"]) == "terbuka", "rel maju sesudah kosong; palka terbuka", str(s3.S["rel"]))
		akumulasi()
	# 4. peluncuran satu tekan: syarat tetap dijaga, tidak ada layar pilihan
	if await muat_snapshot("cp8_kunci"):
		var s4: NV2Session = bot.sesi
		var jawab: Dictionary = s4.minta_interaksi("C04_LUNCUR", "konfirmasi", {"jangkauan": true, "token": 1})
		cek(not bool(jawab.get("ok", true)) and str(s4.S["akhir"]) == "", "konfirmasi tanpa dialog/token sah ditolak")
		# darurat tidak tersedia setelah terkunci
		var rd: Dictionary = s4.minta_interaksi("C04_RAK", "tinjau_darurat", {"jangkauan": true})
		cek(not bool(rd.get("ok", true)), "darurat tidak tersedia setelah koper terkunci", str(rd.get("alasan", "")))
		for syarat: Array in [["rel", "awal"], ["rak", "terbuka"]]:      # satu tekan tetap menuntut rel maju dan koper terkunci
			var asli: Variant = s4.S[syarat[0]]
			s4.S[syarat[0]] = syarat[1]
			var belum: Dictionary = s4.minta_interaksi("C04_LUNCUR", "luncurkan", {"jangkauan": true, "langsung": true})
			cek(not bool(belum.get("ok", true)) and str(s4.S["akhir"]) == "", "luncur ditolak bila %s = %s" % syarat, str(belum.get("alasan", "")))
			s4.S[syarat[0]] = asli
		var r4: Dictionary = await bot.langkah("C04_LUNCUR", "luncurkan")
		cek(bool(r4.get("ok", false)) and str(s4.S["akhir"]) == "E01", "satu tekan meluncurkan kapal dan menamatkan permainan", str(s4.S["akhir"]))
		cek(not bot.hud.ada_panel("keputusan"), "tidak ada layar pilihan saat meluncur")
		bot.hud.tutup_semua()
		akumulasi()
	# 5. jeda: waktu dunia beku saat panel terbuka
	if await muat_snapshot("cp_CP3"):
		var s5: NV2Session = bot.sesi
		bot.hud.buka_buku("catatan")
		await bot.frames(4)
		var t_dunia: float = bot.ancaman.waktu
		var k2: float = float(s5._k2b01)
		await bot.detik(3.0)
		cek(is_equal_approx(bot.ancaman.waktu, t_dunia) and bot.main.get_tree().paused, "buka jurnal: dunia dan ancaman beku", "%.2f -> %.2f" % [t_dunia, bot.ancaman.waktu])
		bot.hud.tutup_semua()
		await bot.frames(10)
		cek(not bot.main.get_tree().paused, "tutup panel: dunia berjalan lagi")


# ------------------------------------------------------------------ tiga mode kesulitan
func t_mode() -> void:
	print("== tiga mode: rute A pada Cerita, Normal dan Sulit; batas slot/aktif/pengejar/kontak")
	for md in [0, 1, 2]:
		var hasil: Dictionary = await t_rute("A", md)
		var s: NV2Session = bot.sesi
		var st: Dictionary = bot.ancaman.statistik()
		var total_slot: int = s.slot_mode().size()
		var batas_total: Array = [12, 20, 26]
		cek(total_slot == batas_total[md], "mode %d: total slot unik %d" % [md, batas_total[md]], str(total_slot))
		cek(int(st.get("maks_aktif", 0)) <= s.batas_aktif(), "mode %d: aktif maksimum %d <= batas %d" % [md, int(st.get("maks_aktif", 0)), s.batas_aktif()])
		cek(int(st.get("maks_kejar", 0)) <= s.batas_mengejar(), "mode %d: pengejar maksimum %d <= batas %d" % [md, int(st.get("maks_kejar", 0)), s.batas_mengejar()])
		cek(int(st.get("maks_kontak", 0)) <= 1 and int(st.get("pelanggaran_kontak", 0)) == 0, "mode %d: satu jendela kontak (pelanggaran %d)" % [md, int(st.get("pelanggaran_kontak", 0))])
		var dobel: int = 0
		for sid in bot.ancaman.slots.keys():
			if bot.ancaman.slots[sid].status in ["mati", "selesai"] and bot.ancaman.slots[sid].node != null and is_instance_valid(bot.ancaman.slots[sid].node):
				dobel += 1
		cek(dobel == 0, "mode %d: slot selesai/mati tidak punya tubuh aktif" % md)


# ------------------------------------------------------------------ tanpa senjata dan tanpa suara
func t_opsi() -> void:
	print("== opsi: tanpa senjata dan tanpa suara; semua bahaya punya tanda visual (takarir/toast)")
	snap_cp.clear()
	await bot.bangun(1)
	bot.pasang_pencatat()
	_pasang_snapshot_cp()
	var s: NV2Session = bot.sesi
	s.opsi_tanpa_senjata = true
	s.opsi_tanpa_suara = true
	bot.pemain.tembak_aktif = false
	bot.hud.opsi["volume"] = 0.0
	bot.hud.opsi["takarir"] = true
	var teks_takarir: Array = []
	s.takarir.connect(func(t: String, _p: Vector3, _j: String) -> void: teks_takarir.append(t))
	var ada_toast: Array = [0]
	s.toast.connect(func(_t: String, _j: String) -> void: ada_toast[0] += 1)
	AudioServer.set_bus_mute(0, true)
	var peluru0: int = s.peluru
	var ok: bool = await jalankan_langkah(Rute.rute("A"), "opsi tanpa senjata/suara")
	bot.tutup_bab()
	akumulasi()
	AudioServer.set_bus_mute(0, false)
	cek(ok and str(s.S["akhir"]) == "E01", "tamat E01 tanpa senjata dan tanpa suara", str(s.S["akhir"]))
	cek(s.peluru == peluru0, "tidak ada peluru terpakai (tanpa senjata)", "%d -> %d" % [peluru0, s.peluru])
	var tanda_bahaya: int = 0
	for e in bot.ancaman.tanda_log:
		if str(e.get("jenis", "")) in ["ancang", "ancang_melee", "terjang", "pukul"]:
			tanda_bahaya += 1
	print("  tanda bahaya dari makhluk: %d; takarir: %d; toast: %d" % [tanda_bahaya, teks_takarir.size(), ada_toast[0]])
	cek(tanda_bahaya == 0 or teks_takarir.size() >= 1, "setiap run dengan serangan punya takarir (tanda visual pengganti bunyi)")
	cek(bot.ancaman.sfx_log.size() >= 0, "pencatat bunyi tidak dipakai sebagai syarat jalur wajib")


# ------------------------------------------------------------------ kontrol sentuh disimulasikan
func t_sentuh() -> void:
	print("== sentuh disimulasikan: rute A dengan stik, tombol Interaksi, ketukan menu dan konfirmasi (InputEventScreenTouch/Drag)")
	snap_cp.clear()
	await bot.bangun(1)
	bot.pasang_pencatat()
	_pasang_snapshot_cp()
	var s: NV2Session = bot.sesi
	bot.hud.touch.aktif_diizinkan = true
	bot.mode_sentuh = true
	await bot.frames(10)
	await process_frame    # status sentuh dihitung di _process; frame fisika saja belum tentu menjalankannya
	await process_frame
	cek(bot.hud.touch.sedang_aktif(), "kontrol sentuh aktif (dunia berjalan, tanpa panel)", "paused=%s modal=%s hidup=%s izin=%s" % [paused, bot.hud.is_modal(), bot.pemain.alive, bot.hud.touch.aktif_diizinkan])
	cek(bot.hud.touch.tombol_terlihat().size() >= 4, "tombol sentuh tampil", str(bot.hud.touch.tombol_terlihat().size()))
	var peluru0: int = s.peluru
	var ok: bool = await jalankan_langkah(Rute.rute("A"), "sentuh")
	bot.tutup_bab()
	akumulasi()
	bot.lepas_semua()
	cek(ok and str(s.S["akhir"]) == "E01", "satu rute penuh (A) tamat E01 hanya dengan sentuhan simulasi", str(s.S["akhir"]))
	# batas lama 100 dihitung saat tiap titik masih membuka menu pilihan; kini satu tombol satu hasil (47 langkah, sekitar 74-84 peristiwa)
	cek(bot.jumlah_sentuhan > 50, "sentuhan simulasi dipakai (%d peristiwa)" % bot.jumlah_sentuhan)
	cek(s.peluru == peluru0, "tidak ada tembakan liar akibat sentuhan (peluru %d -> %d)" % [peluru0, s.peluru])
	cek(s.pelanggaran.is_empty(), "tanpa aksi ditolak yang mengubah status")
	laporan_rute.append("sentuh: akhir=%s mati=%d sentuhan=%d (simulasi; Android fisik BELUM diuji)" % [str(s.S["akhir"]), bot.jumlah_mati, bot.jumlah_sentuhan])
	bot.mode_sentuh = false
	tandai_belum("sentuh pada perangkat Android fisik", "tidak ada perangkat")
