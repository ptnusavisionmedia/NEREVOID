extends "res://tools/nv2/playtest_v2.gd"
## Bot menamatkan kampanye V3 dari permainan baru sampai akhir pada peta V3 asli.
##   NV2_SAVE_DIR=<folder> godot --headless --path . --script res://tools/nv3/tamat_k3.gd -- mode=1 [benih=1]
const BotK := preload("res://tools/nv3/bot_k3.gd")


func _jalan() -> void:
	var mode := 1
	var benih := 1
	var dari := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("mode="):
			mode = int(a.substr(5))
		elif a.begins_with("benih="):
			benih = int(a.substr(6))
		elif a.begins_with("dari="):                 # lanjutkan simpanan NV2_SAVE_DIR; langkah rute sesudah titik ini
			dari = a.substr(5)
	await process_frame
	seed(benih)
	bot = BotK.new()
	root.add_child(bot)
	var esk: String = OS.get_environment("NV2_ESKALA")
	bot.set_skala(float(esk) if esk != "" else 3.0)
	await bot.bangun(mode, {"lanjut": dari != ""})
	bot.pasang_pencatat()
	var s: NV2Session = bot.sesi
	var tuju := {}
	var daftar: Array = _rute(benih % 2 == 0)
	var i := 0
	if dari != "":
		for x in daftar.size():
			if str(daftar[x][0]) == dari:
				i = x + 1
		bot.catat("lanjut dari langkah %d, tujuan %s" % [i, s.tujuan_id])
	var ulang := 0
	var iterasi := 0
	while str(s.S["akhir"]) == "" and i < daftar.size() and iterasi < 900:
		iterasi += 1
		if bot.mati_flag:
			await _tunggu_pulih()
		if bot.jumlah_mati > 40:
			break
		if not str(daftar[i][0]) in ["@konfirmasi_akhir", "@batal_dialog"]:      # panel keputusan milik langkah berikutnya
			await bot.tutup()
		tuju[s.tujuan_id] = true
		if s.tujuan_id.begins_with("K"):
			await _kampanye()
			continue
		await bot.ke_sayap("")
		if bot.mati_flag:
			continue
		await _pungut_ruang_lama()
		if bot.mati_flag:
			continue
		if await jalankan_langkah([daftar[i]], "K3", 2):
			i += 1
			ulang = 0
		elif not s.tujuan_id.begins_with("K"):
			ulang += 1
			if ulang > 6:
				cek(false, "langkah V2 %d %s" % [i, str(daftar[i])])
				break
	var k: K3Kampanye = s.kampanye
	cek(str(s.S["akhir"]) != "", "kampanye tamat: akhir=%s tujuan=%s" % [s.S["akhir"], s.tujuan_id])
	for t: String in ["K01", "K02", "K03", "K04", "K14", "K15"]:
		cek(tuju.has(t) or k.fakta("akumulator"), "tujuan " + t)
	cek(k.fakta("segel_lengkap") and k.fakta("induk_mati") and k.fakta("akumulator"), "tiga segel, Induk, akumulator")
	if dari == "":
		cek(int(k.s["pita"]) == bot.D.PITA_TOTAL, "12 pita terkumpul (%d)" % int(k.s["pita"]))
		cek(bot.d3.ui.laporan().contains("Rekaman: 12 dari 12"), "rekaman lengkap di laporan akhir")
		var sisa: Array = bot.D.TARUH.keys().filter(func(x: String) -> bool: return bot.ida.zona.has("K3:" + x) and not x in k.s["diambil"])
		print("belum diambil: " + str(sisa))
	cek(NV2Simpan.periksa(s._ke_dict()).is_empty(), "simpanan akhir sah")
	cek(bot.buntu.is_empty() and bot.dibidik > 0, "semua %d tujuan mudah difokus setinggi mata: %s" % [bot.dibidik, str(bot.buntu)])
	cek(s.pelanggaran.is_empty(), "tanpa aksi ditolak yang mengubah status: " + str(s.pelanggaran))
	print("jarak=%d m  waktu permainan=%d mnt  tembakan=%d  musuh mati=%d  obat=%d  mati=%d  catatan=%d  pita=%d" % [int(bot.jalan_m), int(k.s["waktu"]) / 60,
		bot.tembakan, (k.s["mati"] as Array).size(), bot.jumlah_perban, bot.jumlah_mati, (k.s["catatan"] as Array).size(), int(k.s["pita"])])
	print("RINGKASAN tamat_k3 mode=%d benih=%d: LULUS=%d GAGAL=%d (%.0f dtk)" % [mode, benih, lulus, gagal, (Time.get_ticks_msec() - t0_nyata) / 1000.0])
	bot.bersih()
	quit(1 if gagal > 0 else 0)


var _coba := {}


## Barang kampanye di ruang V2 (A, B, C) yang sedang terjangkau dan dekat (jalan kaki < 25 m); dicoba paling banyak tiga kali.
func _pungut_ruang_lama() -> void:
	if daftar_modal() != "":
		return
	for n: String in bot.D.TARUH:
		if bot.mati_flag:
			return
		if K3Denah.sayap(n.split("_")[1]) != "" or not bot.ida.zona.has("K3:" + n) or int(_coba.get(n, 0)) >= 3:
			continue
		var st: Vector3 = bot.ida.zona["K3:" + n]["stand"]
		if st.distance_to(bot.kaki()) > 25.0:
			continue
		var jalur: PackedVector3Array = NavigationServer3D.map_get_path(bot.peta_nav(), bot.kaki(), st, true)
		if jalur.is_empty() or jalur[-1].distance_to(st) > 1.2:
			continue
		var l := 0.0
		for i in jalur.size() - 1:
			l += jalur[i].distance_to(jalur[i + 1])
		if l > 25.0:
			continue
		_coba[n] = int(_coba.get(n, 0)) + 1
		await bot.pakai(n)


func daftar_modal() -> String:
	return bot.hud.panel_atas() if bot.hud.is_modal() else ""


## Satu pekerjaan kampanye: jelajahi yang terdekat dulu, lalu tujuan aktif.
func _kampanye() -> void:
	var s: NV2Session = bot.sesi
	var tid: String = s.tujuan_id
	await bot.ke_peti()
	var a: Array = bot.pekerjaan()
	if not a.is_empty():
		var p: Vector3 = bot.kaki()
		var w: String = K3Denah.sayap(bot.d3.ruang)
		a.sort_custom(func(x: String, y: String) -> bool: return _nilai(x, p, w) < _nilai(y, p, w))
		if not await bot.kerjakan(a[0]) and not bot.mati_flag:
			bot._gagal.append(a[0])
			bot.catat("  LEWATI %s" % a[0])
		return
	bot._gagal.clear()
	var n: String = bot.D.TUJUAN[tid][3]
	if tid == "K15":
		if await bot.bos():
			await bot.pakai("K_AKUMULATOR_M06")
	elif tid in ["K18", "K19", "K20"]:
		var sisa: int = s.kampanye.s["mati"].size()
		await bot.hancurkan(tid)
		if s.kampanye.s["mati"].size() == sisa:
			_macet += 1
			if _macet > 25:
				cek(false, "macet pada " + tid)
				bot.jumlah_mati = 99
	elif not await bot.pakai(n):
		await bot.detik(1.0)
		_macet += 1
		if _macet > 25:
			cek(false, "macet pada " + tid)
			bot.jumlah_mati = 99


var _macet := 0


func _nilai(n: String, p: Vector3, w: String) -> float:
	var z: Vector3 = bot.d3.pintu[n]["asal"] if n.begins_with("D_") else bot.ida.zona["K3:" + n]["stand"]
	return z.distance_to(p) + (0.0 if K3Denah.sayap(bot._ruang_dari(n)) == w else 200.0)


## Urutan pemain biasa: tiap titik sekali tekan.
func _rute(tuas: bool) -> Array:
	var a: Array = []
	for t: String in ["A02_SURAT", "A02_POS", "A03_PILAR", "A04_KONTROL", "A05A_AMBANG", "AB_BAWAH", "B01_LABEL", "B01_MODUL", "B01_RODA", "B02_SOKET",
			"B03_GALERI", "B03_MOTOR", "B03_TANGKI", "B03_KACA", "B04_AMBANG", "B04_EKSPOR", "B04_KOPER", "B05_AMBANG", "B05_SURAT",
			"B05_AKTUATOR", "BC_BORDES", "C01_CATWALK", "C01_POROS", "C01_MOTOR"]:
		a.append([t, ""])
	a.append(["@tunggu", 14.0])
	a.append(["@uap_tuas"] if tuas else ["C01_LEPAS", ""])
	a += [["@tunggu_kondisi", 4], ["C02_KAMERA", ""], ["C03_AMBANG", ""], ["C03_AKTUATOR", ""], ["C03_REL", ""], ["@tunggu", 4.0],
		["@pastikan_rel"], ["C03_KAIT", ""], ["C03_PALKA", ""]]
	return a + Rute.kabin_masuk() + [["C04_KUNCI", ""], ["C04_LUNCUR", ""]]
