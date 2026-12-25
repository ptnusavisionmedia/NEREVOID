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
	var daftar: Array = Rute.rute("B" if benih % 2 == 0 else "A")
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
	cek(NV2Simpan.periksa(s._ke_dict()).is_empty(), "simpanan akhir sah")
	cek(s.pelanggaran.is_empty(), "tanpa aksi ditolak yang mengubah status: " + str(s.pelanggaran))
	print("jarak=%d m  waktu permainan=%d mnt  tembakan=%d  musuh mati=%d  obat=%d  mati=%d  catatan=%d  pita=%d" % [int(bot.jalan_m), int(k.s["waktu"]) / 60,
		bot.tembakan, (k.s["mati"] as Array).size(), bot.jumlah_perban, bot.jumlah_mati, (k.s["catatan"] as Array).size(), int(k.s["pita"])])
	print("RINGKASAN tamat_k3 mode=%d benih=%d: LULUS=%d GAGAL=%d (%.0f dtk)" % [mode, benih, lulus, gagal, (Time.get_ticks_msec() - t0_nyata) / 1000.0])
	bot.bersih()
	quit(1 if gagal > 0 else 0)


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
	elif not await bot.pakai(n):
		await bot.detik(1.0)
		_macet += 1
		if _macet > 25:
			cek(false, "macet pada " + tid)
			bot.jumlah_mati = 99


var _macet := 0


func _nilai(n: String, p: Vector3, w: String) -> float:
	var z: Vector3 = bot.ida.zona["K3:" + n]["stand"]
	return z.distance_to(p) + (0.0 if K3Denah.sayap(bot._ruang_dari(n) if not bot.d3.lepas.has(n) else bot.d3.ruang) == w else 200.0)
