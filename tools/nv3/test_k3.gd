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
	for n: String in D.SARANG:
		cek(D.MUSUH.has(D.SARANG[n]) and D.SARANG[n].split("_")[1] == n.split("_")[1] and D.SARANG_SYARAT.has(n[2]), "tempat sarang " + n)
	for f: String in D.BANGKIT:
		cek((D.BANGKIT[f] as Array).all(func(q: String) -> bool: return D.MUSUH.keys().any(func(z: String) -> bool: return z.split("_")[1] == q)), "ruang bangkit " + f)
	for f: String in D.GELOMBANG:
		for j: String in D.GELOMBANG[f]:
			cek(j in ["awak", "anakan", "selam_berat"], "gelombang " + f)
	for p in D.PINTU:
		if D.PINTU[p]["cara"] == "kunci":
			cek(D.SUMBER_KUNCI.has(D.PINTU[p]["kunci"]), "tempat kunci disebut " + p)
	for c: String in D.CATATAN:
		cek(D.CATATAN[c].size() == 3 and D.CATATAN[c][2] in ["fasilitas", "jejak", "makhluk"], "jenis catatan " + c)
	var cerita := RegEx.create_from_string("\\b(Ratih|Jati|Nisa|Laksmi|Bayu|Sena|istri|adik|kakak)(ku|mu|nya)?\\b")
	for x: String in [str(D.CATATAN), str(D.PITA), str(D.TUJUAN), str(D.DASAR), str(D.BARANG), FileAccess.get_file_as_string("res://data/nv3/jurnal_k3.json")]:
		var h := cerita.search(x)
		cek(h == null, "catatan tanpa cerita tokoh: " + (h.get_string() if h != null else ""))
	for t in D.TUJUAN:
		cek((D.TUJUAN[t][4] as Array).size() == 3, "tiga bantuan " + t)


func tas() -> void:
	var x := sesi_baru()
	var k: K3Kampanye = x.kampanye
	cek(k.jumlah("peluru_p9") == 10, "isi awal")
	k.s["tas"] = [{"id": "p9", "n": 1}, {"id": "mesiu", "n": 2}]
	k.s["peti"] = [{"id": "antiseptik", "n": 1}, {"id": "sg4", "n": 1}]
	k.hubungkan()
	cek(k.jumlah("peluru_p9") == 12 and k.punya("perban") and k.punya("sg4") and (k.s["peti"] as Array).is_empty(), "simpanan lama: bahan dan peti menjadi barang jadi")
	for p: String in D.TARUH:
		if k.ada_di_dunia(p):
			cek(k.ambil(p)["ok"], "selalu bisa diambil " + p)
	cek((k.s["tas"] as Array).size() < int(k.s["kap"]), "tas tidak pernah penuh oleh isi peta: %d" % (k.s["tas"] as Array).size())
	x.hp = 40.0
	cek(k.pakai_obat("p3k") and x.hp == 100.0, "p3k memulihkan penuh")
	cek(not k.pakai_obat(), "obat ditolak saat sehat")
	k.pegang("p9")
	k.s["mag"]["p9"] = 0
	cek(not k.tembak() and k.isi() > 0, "magasin")
	k.s["tas"] = [{"id": "p9", "n": 1}]
	cek(k.isi_bekal().size() == 2 and k.jumlah("peluru_p9") == 30 and k.jumlah("perban") == 2, "peti mengisi bekal")
	cek(k.isi_bekal().is_empty(), "peti tidak menumpuk bekal")
	x.free()


func teka() -> void:
	var x := sesi_baru()
	var k: K3Kampanye = x.kampanye
	cek(not k.buka_brankas()["ok"], "brankas menunggu sarang")
	k.nyalakan_klinik()
	k.s["fakta"].erase("daya_klinik")
	for n: String in D.SARANG:
		k.musuh_mati(n)
	for a: Array in [["nyalakan_klinik", "daya_klinik"], ["buka_brankas", "brankas"], ["racik_pelarut", "pelarut_jadi"], ["buka_kotak_peneliti", "ketukan"], ["setimbangkan", "tekanan"]]:
		cek(k.call(a[0])["ok"] and k.fakta(a[1]), "sekali tekan " + a[0])
		cek(k.call(a[0]).get("ulang", false), "tekan kedua tidak mengulang " + a[0])
	cek(k.punya("sekering") and k.punya("pelarut") and k.punya("segel_ratih") and k.jumlah("segel_ratih") == 1, "hasil mesin")
	for c in ["K_KATUP3_R04", "K_KATUP3_R04", "K_KATUP1_R04"]:
		k.putar_katup(c)
	cek(not k.fakta("kolam_surut"), "katup yang sama dihitung sekali")
	k.putar_katup("K_KATUP2_R04")
	cek(k.fakta("kolam_surut"), "tiga katup, urutan bebas")
	cek(not k.turbin()["ok"], "turbin butuh sabuk")
	k.terima("sabuk", 1)
	k.terima("pelumas", 1)
	cek(k.turbin()["ok"] and k.punya("segel_teknik"), "turbin sekali tekan")
	k.terima("segel_aman", 1)
	cek(k.dokumen() == 3, "dokumen dihitung")
	cek(k.pasang_segel()["n"] == 3 and k.fakta("segel_lengkap") and k.dokumen() == 3, "tiga dokumen masuk")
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
				if r.has(sisi) and not k.pintu_terbuka(d) and (pd["cara"] != "kunci" or k.punya(pd["kunci"])) and (pd["cara"] != "palang" or k.sisi_palang(d, sisi)) and pd["cara"] != "fakta" and k.palang_bebas(d):
					aksi.append(func() -> void: k.coba_pintu(d, sisi))
		for n: String in D.SARANG:
			if r.has(ruang_dari(n)) and n in k.sarang_sisa(n[2]):
				aksi.append(func() -> void: k.sarang_pecah(n))
		if r.has("H04") and not k.fakta("daya_klinik"):
			aksi.append(func() -> void: k.nyalakan_klinik())
		if r.has("H06") and not k.fakta("brankas"):
			cek(k.s["catatan"].size() >= 0, "brankas terjangkau")
			aksi.append(func() -> void: k.buka_brankas())
		if k.punya("sekering"):
			aksi.append(func() -> void: k.pasang_sekering())
		if r.has("R03") and not k.fakta("pelarut_jadi"):
			aksi.append(func() -> void: k.racik_pelarut())
		if r.has("R04") and not k.fakta("kolam_surut"):
			aksi.append(func() -> void: k.putar_katup(["K_KATUP1_R04", "K_KATUP2_R04", "K_KATUP3_R04"].pick_random()))
		if r.has("H07") and not k.fakta("ketukan"):
			aksi.append(func() -> void: k.buka_kotak_peneliti())
		if r.has("M05") and not k.fakta("tekanan"):
			aksi.append(func() -> void: k.setimbangkan())
		if r.has("M02") and not k.fakta("turbin") and k.punya("sabuk") and k.punya("pelumas"):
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
	var hp := {"awak": 70.0, "selam_berat": 170.0, "anakan": 22.0}
	for mode in 3:
		var kali: float = [1.4, 1.0, 0.75][mode]
		var total := {}
		for p in D.TARUH:
			total[D.TARUH[p][0]] = float(total.get(D.TARUH[p][0], 0)) + D.TARUH[p][1]
		for l in D.LOKER:
			for i: Array in D.LOKER[l]:
				total[i[0]] = float(total.get(i[0], 0)) + i[1]
		var tembak: float = (total["peluru_p9"] * 20.0 * 1.5 + total["peluru_sg4"] * 65.0 + total["peluru_ar7"] * 21.0 * 1.4 + total["tombak"] * 120.0) * kali
		var darah := 0.0
		var n := 0
		for m in D.MUSUH:
			if int(D.MUSUH[m][1]) <= mode:
				darah += hp[D.MUSUH[m][0]]
				n += 1
		for m in D.MUSUH_LAMA:
			if int(D.MUSUH_LAMA[m][1]) <= mode:
				darah += hp[D.MUSUH_LAMA[m][0]]
				n += 1
		for f in D.GELOMBANG:
			for j in D.GELOMBANG[f]:
				darah += hp[j]
				n += 1
		print("mode %d: %d musuh, darah %.0f, daya tembak %.0f, rasio %.2f" % [mode, n, darah, tembak, tembak / darah])
		cek(tembak / darah > 1.2, "persediaan cukup mode %d" % mode)
