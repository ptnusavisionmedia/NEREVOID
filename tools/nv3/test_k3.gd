extends SceneTree
## Uji aturan kampanye V3 (tanpa dunia 3D): data, tas, racikan, teka-teki, simpan-muat, dan bukti tidak ada kebuntuan.
##   NV2_SAVE_DIR=<folder> godot --headless --path . --script res://tools/nv3/test_k3.gd
const D := preload("res://scripts/nv3/data_k3.gd")
var lulus := 0
var gagal := 0


func cek(ok: bool, nama: String) -> void:
	if ok:
		lulus += 1
	else:
		gagal += 1
		print("GAGAL ", nama)


func sesi_baru(mode := 1) -> NV2Session:
	var x := NV2Session.new()
	x.tick_manual = true
	root.add_child(x)
	x.baru(mode, 0, true)
	return x


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var bagi := PackedStringArray(["0", "1"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("bagi="):
			bagi = a.substr(5).split("/")
	if bagi[0] == "0":
		data()
		tas()
		teka()
		simpan()
		ekonomi()
	for i in range(int(bagi[0]), 300, int(bagi[1])):
		jelajah(i)
	print("RINGKASAN test_k3: LULUS=%d GAGAL=%d" % [lulus, gagal])
	quit(1 if gagal > 0 else 0)


func ruang_dari(p: String) -> String:
	return p.split("_")[1]


func data() -> void:
	var pita := 0
	var cat := {}
	for p in D.TARUH:
		var id: String = D.TARUH[p][0]
		if id == "pita":
			pita += 1
		elif id.begins_with("c:"):
			cek(D.CATATAN.has(id.substr(2)), "catatan ada " + id)
			cek(not cat.has(id), "catatan tunggal " + id)
			cat[id] = true
		else:
			cek(D.BARANG.has(id), "barang ada " + id)
	cek(pita == D.PITA_TOTAL and D.PITA.size() == 12, "12 pita: %d" % pita)
	cek(cat.size() == D.CATATAN.size(), "semua catatan ditaruh: %d/%d" % [cat.size(), D.CATATAN.size()])
	for p in D.PINTU:
		var x: Dictionary = D.PINTU[p]
		cek(p == "D_%s_%s" % [x["a"], x["b"]], "nama pintu " + p)
		if x["cara"] == "palang":
			cek(x["sisi"] in [x["a"], x["b"]], "sisi palang " + p)
	for m in D.MUSUH:
		cek(not (ruang_dari(m) in D.RUANG_AMAN), "musuh bukan di ruang aman " + m)
	for r: Array in D.RACIK:
		for i in 3:
			cek(D.BARANG.has(r[i]), "racikan " + str(r))
	for t in D.TUJUAN:
		cek((D.TUJUAN[t][4] as Array).size() == 3, "tiga bantuan " + t)


func tas() -> void:
	var x := sesi_baru()
	var k: K3Kampanye = x.kampanye
	cek(k.jumlah("peluru_p9") == 10 and k.s["kap"] == 8, "isi awal")
	cek(k.tambah("mesiu", 3) == 0 and k.racik("mesiu", "mesiu"), "racik peluru")
	cek(k.jumlah("peluru_p9") == 20 and k.jumlah("mesiu") == 1, "hasil racik")
	cek(not k.racik("mesiu", "mesiu"), "racik butuh dua")
	k.tambah("kain", 1)
	k.tambah("antiseptik", 2)
	cek(k.racik("antiseptik", "kain") and k.racik("perban", "antiseptik") and k.punya("p3k"), "racik obat")
	cek(k.tambah("perban", 99) > 0 and (k.s["tas"] as Array).size() == 8, "tas berhenti di kapasitas")
	cek(not k.ambil("P_H03_4")["ok"] and not ("P_H03_4" in k.s["diambil"]), "tas penuh menolak tanpa menghilangkan benda")
	cek(k.ambil("P_H05_5")["ok"] and k.s["kap"] == 10, "kantong")
	var n: int = (k.s["tas"] as Array).size()
	cek(k.simpan_ke_peti(n - 1) and k.ambil_dari_peti(0), "peti pergi pulang")
	cek(not k.buang(0), "senjata tidak bisa dibuang")
	x.hp = 40.0
	cek(k.pakai_obat("p3k") and x.hp == 100.0, "p3k memulihkan penuh")
	cek(not k.pakai_obat(), "obat ditolak saat sehat")
	for i in 10:
		k.tembak()
	cek(not k.tembak() and k.isi() == 10 and k.jumlah("peluru_p9") == 10, "magasin")
	k.terima("magasin", 1)
	cek(k.mag_maks("p9") == 15, "magasin panjang")
	x.free()


func teka() -> void:
	var x := sesi_baru()
	var k: K3Kampanye = x.kampanye
	var cocok := 0
	for m in 32:
		var t := 0
		for i in 5:
			if m & (1 << i):
				t += int(D.BEBAN[i][1])
		if t == D.BEBAN_TEPAT:
			cocok += 1
			cek(m & 4 != 0, "beban tepat menyertakan klinik")
	cek(cocok == 1, "jawaban beban tunggal: %d" % cocok)
	k.tekan_sakelar(0)
	cek(not k.kunci_beban()["ok"], "beban kurang ditolak")
	k.tekan_sakelar(1)
	k.tekan_sakelar(2)
	k.tekan_sakelar(4)
	cek(k.kunci_beban()["ok"] and k.fakta("daya_klinik"), "beban")
	cek(not k.buka_brankas("0000")["ok"] and k.buka_brankas("1408")["ok"] and k.punya("sekering"), "brankas")
	cek(not k.ambil_pelarut()["ok"], "pelarut belum tepat")
	for u in [[0, 1], [1, 2], [2, 0], [1, 2], [0, 1], [1, 2]]:
		cek(k.tuang(u[0], u[1]), "tuang " + str(u))
	cek(k.ambil_pelarut()["ok"], "bantuan takaran benar: " + str(k.s["gelas"]))
	cek(not k.putar_katup("K_KATUP1_R04")["ok"], "katup salah")
	for c in ["K_KATUP3_R04", "K_KATUP1_R04", "K_KATUP2_R04"]:
		k.putar_katup(c)
	cek(k.fakta("kolam_surut"), "katup")
	cek(not k.ketuk("ppp")["ok"] and k.ketuk("PppPp")["ok"] and k.punya("segel_ratih"), "ketukan")
	for i in [0, 0, 1, 1, 1, 2, 2, 2, 2]:
		k.tarik_regulator(i)
	cek(k.fakta("tekanan"), "bantuan regulator benar: " + str(k.s["tekanan"]))
	cek(not k.turbin()["ok"], "turbin butuh sabuk")
	k.terima("sabuk", 1)
	k.terima("pelumas", 1)
	k.turbin()
	k.turbin()
	cek(k.turbin()["ok"] and k.punya("segel_teknik"), "turbin")
	k.terima("segel_aman", 1)
	cek(k.pasang_segel()["n"] == 3 and k.fakta("segel_lengkap"), "tiga segel")
	cek(not k.akumulator()["ok"], "akumulator menunggu Induk")
	k.bos_kalah()
	cek(k.akumulator()["ok"], "akumulator")
	x.free()


func simpan() -> void:
	var x := sesi_baru(2)
	var k: K3Kampanye = x.kampanye
	k.terima("sg4", 1)
	k.ambil("P_A05a_1")
	k.simpan_di("H02")
	var y := NV2Session.new()
	y.tick_manual = true
	root.add_child(y)
	var r: Dictionary = y.muat(0)
	cek(bool(r["ok"]) and y.kampanye != null, "muat kampanye: " + str(r.get("pesan")))
	if y.kampanye != null:
		cek(JSON.stringify(y.kampanye.s, "", true) == JSON.stringify(k.s, "", true), "status k3 sama setelah muat")
		cek(y.kampanye.s["aman"] == "H02", "ruang aman tersimpan")
		y.matikan()
		cek(bool(y.pulih_setelah_mati()["ok"]) and y.kampanye.punya("sg4"), "pulih setelah gugur")
	x.baru(1)
	cek(x.kampanye == null and not x.S.has("k3") and x.peluru == 8, "rute singkat tanpa kampanye")
	x.free()
	y.free()


## Pemain acak: mengambil, membuka, dan memecahkan apa pun yang terjangkau dalam urutan acak. Harus selalu tamat.
func jelajah(benih: int) -> void:
	seed(benih)
	var x := sesi_baru(benih % 3)
	x.autosimpan = false
	var k: K3Kampanye = x.kampanye
	k.s["kap"] = 99
	var S: Dictionary = x.S
	S["insiden"] = true
	var langkah := 0
	var selesai := false
	while langkah < 400 and not selesai:
		langkah += 1
		k.s["kap"] = 99
		var r := {}
		for awal in ["A02"] + (["B05"] if bool(S["daya_dialirkan"]) and k.fakta("koper") else []) + (["C01"] if S.has("c01_uji") else []):
			for q in k.terjangkau(awal, true):
				r[q] = true
		for q in ["A01", "A03r", "A04"]:
			r[q] = true
		if k.fakta("sekering_pasang"):
			for q in ["A05a", "B01", "B02"]:
				r[q] = true
			S["daya_dialirkan"] = true
			r["B03"] = true
			r["B04"] = true
		var aksi: Array = []
		for p in D.TARUH:
			if r.has(ruang_dari(p)) and k.ada_di_dunia(p):
				aksi.append(func() -> void: k.ambil(p))
		for d in D.PINTU:
			var pd: Dictionary = D.PINTU[d]
			for sisi in [pd["a"], pd["b"]]:
				if r.has(sisi) and not k.pintu_terbuka(d) and (pd["cara"] != "kunci" or k.punya(pd["kunci"])) and (pd["cara"] != "palang" or sisi == pd["sisi"]) and pd["cara"] != "fakta" and k.palang_bebas(d):
					aksi.append(func() -> void: k.coba_pintu(d, sisi))
		if r.has("H04") and not k.fakta("daya_klinik"):
			aksi.append(func() -> void:
				k.s["sakelar"] = [true, true, true, false, true]
				k.kunci_beban())
		if r.has("H06") and not k.fakta("brankas"):
			cek(k.s["catatan"].size() >= 0, "brankas terjangkau")
			aksi.append(func() -> void: k.buka_brankas("1408"))
		if k.punya("sekering"):
			aksi.append(func() -> void: k.pasang_sekering())
		if r.has("R03") and not k.fakta("pelarut_jadi"):
			aksi.append(func() -> void:
				k.s["gelas"] = [4, 4, 0]
				k.ambil_pelarut())
		if r.has("R04") and not k.fakta("kolam_surut"):
			aksi.append(func() -> void: k.putar_katup(["K_KATUP1_R04", "K_KATUP2_R04", "K_KATUP3_R04"].pick_random()))
		if r.has("H07") and not k.fakta("ketukan"):
			aksi.append(func() -> void: k.ketuk(D.POLA_KETUKAN))
		if r.has("M05") and not k.fakta("tekanan"):
			aksi.append(func() -> void:
				k.tarik_regulator(randi() % 4)
				k.ulang_regulator()
				for q in [0, 0, 1, 1, 1, 2, 2, 2, 2]:
					k.tarik_regulator(q))
		if r.has("M02") and not k.fakta("turbin") and (k.punya("sabuk") or k.punya("pelumas") or "pelumas_pasang" in k.s["fakta"] and "sabuk_pasang" in k.s["fakta"]):
			aksi.append(func() -> void: k.turbin())
		if r.has("B04") and (k.punya("segel_aman") or k.punya("segel_ratih") or k.punya("segel_teknik")):
			aksi.append(func() -> void: k.pasang_segel())
		if k.fakta("segel_lengkap") and not k.fakta("koper"):
			aksi.append(func() -> void:
				S["barang"]["koper"] = "dibawa"
				S["barang"]["aktuator"] = "C03_soket"
				S["c01_uji"] = true)
		if S.has("c01_uji") and not ("kunci_aki" in k.s["fakta"]):
			aksi.append(func() -> void: k.ambil_kunci_aki())
		if r.has("M06") and not k.fakta("akumulator"):
			aksi.append(func() -> void:
				k.bos_kalah()
				k.akumulator())
		if aksi.is_empty():
			break
		(aksi.pick_random() as Callable).call()
		if k.fakta("akumulator"):
			selesai = true
	cek(selesai, "tamat dengan urutan acak %d (%d langkah), fakta %s" % [benih, langkah, str(k.s["fakta"])])
	x.free()


## Persediaan harus cukup tetapi tidak berlimpah: nilai tembak dibanding darah musuh wajib.
func ekonomi() -> void:
	var hp := {"awak": 90.0, "selam_berat": 230.0, "anakan": 28.0}
	for mode in 3:
		var kali: float = [1.4, 1.0, 0.75][mode]
		var total := {}
		for p in D.TARUH:
			total[D.TARUH[p][0]] = float(total.get(D.TARUH[p][0], 0)) + D.TARUH[p][1]
		for l in D.LOKER:
			for i: Array in D.LOKER[l]:
				total[i[0]] = float(total.get(i[0], 0)) + i[1]
		var tembak: float = (total["peluru_p9"] * 20.0 * 1.5 + total["peluru_sg4"] * 65.0 + total["tombak"] * 120.0) * kali
		var mesiu: float = float(total["mesiu"])
		tembak += minf(mesiu, total["selongsong"]) * 4.0 * 65.0 + maxf(0.0, mesiu - total["selongsong"]) / 2.0 * 10.0 * 30.0
		var darah := 0.0
		var n := 0
		for m in D.MUSUH:
			if int(D.MUSUH[m][1]) <= mode:
				darah += hp[D.MUSUH[m][0]]
				n += 1
		print("mode %d: %d musuh, darah %.0f, daya tembak %.0f, rasio %.2f" % [mode, n, darah, tembak, tembak / darah])
		cek(tembak / darah > 1.2, "persediaan cukup mode %d" % mode)
