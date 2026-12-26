class_name K3Kampanye
extends RefCounted
## Aturan kampanye penuh V3: tas, bekal, senjata, pintu, mesin sekali tekan, dokumen, tujuan.
## Logika murni tanpa dunia 3D. Seluruh status ada di sesi.S["k3"], jadi ikut transaksi simpanan sesi V2.

signal berubah(apa: String)
signal pesan(teks: String, jenis: String)
signal fakta_baru(nama: String)

const D := preload("res://scripts/nv3/data_k3.gd")
const KAP := 99                          # cukup untuk semua barang; pemain tidak pernah perlu membuang
## Bekal minimum yang diberikan peti ruang aman: barang -> jumlah (peluru senjata yang belum dimiliki dilewati)
const BEKAL := {"peluru_p9": 30, "peluru_sg4": 8, "peluru_ar7": 45, "tombak": 3, "perban": 2}

var sesi: Node = null
var s: Dictionary = {}


static func baru_status(mode: int) -> Dictionary:
	return {
		"v": 1, "tas": [{"id": "p9", "n": 1}, {"id": "peluru_p9", "n": 14 if mode == 0 else (10 if mode == 1 else 6)}, {"id": "perban", "n": 1}],
		"kap": KAP, "peti": [], "kunci": {}, "pakai": "p9", "mag": {"p9": 10, "sg4": 0, "ar7": 0, "tb1": 0},
		"diambil": [], "pintu": [], "fakta": [], "tingkat": [], "mati": [], "catatan": [], "dibaca": [], "pita": 0, "segel": [],
		"katup": [],
		"uap": [], "aman": "", "aman_cp": "", "pemburu": [], "waktu": 0.0, "jatuh": 0, "gugur": 0, "singgah": [],
	}


func pasang(sesi_: Node) -> void:
	sesi = sesi_
	if not (sesi.S.get("k3") is Dictionary):
		sesi.S["k3"] = baru_status(int(sesi.mode))
	hubungkan()


## Dipanggil setiap kali sesi mengganti kamus S (muat, pulih): ambil ulang rujukan dan rapikan tipe JSON.
func hubungkan() -> void:
	s = sesi.S["k3"]
	var awal: Dictionary = baru_status(int(sesi.mode))
	for k in awal:
		if not s.has(k):
			s[k] = awal[k]
	for daftar in [s["tas"], s["peti"]]:
		for x: Dictionary in daftar:
			x["n"] = int(x["n"])
	for w: String in awal["mag"]:                           # simpanan sebelum AR-7 ada
		if not (s["mag"] as Dictionary).has(w):
			s["mag"][w] = 0
	for k in ["mag", "kunci"]:
		for j in s[k]:
			s[k][j] = int(s[k][j])
	for k in ["v", "kap", "pita", "gugur", "jatuh"]:
		s[k] = int(s[k])
	_rapikan_lama()
	for d: String in (s["pintu"] as Array).duplicate():      # simpanan lama: jalan pintas yang terbuka terlalu dini
		if D.PINTU.has(d) and not palang_bebas(d):
			s["pintu"].erase(d)
	if "P_R06_1" in s["diambil"] and not punya("ar7"):      # simpanan lama: SG-4 dulu ada di tempat AR-7
		tambah("ar7", 1)
		tambah("peluru_ar7", 60)
		s["mag"]["ar7"] = int(D.SENJATA["ar7"]["mag"])
	_cermin()


## Simpanan sebelum rancangan NV3 05: bahan racikan menjadi barang jadi dan isi peti kembali ke tas.
func _rapikan_lama() -> void:
	s["kap"] = KAP
	for k in ["gelas", "sakelar", "tekanan"]:
		s.erase(k)
	var semua: Array = (s["tas"] as Array) + (s["peti"] as Array)
	if (s["peti"] as Array).is_empty() and not semua.any(func(x: Dictionary) -> bool: return D.UBAH_BAHAN.has(x["id"])):
		return
	s["tas"] = []
	s["peti"] = []
	for x: Dictionary in semua:
		var id: String = x["id"]
		var n: int = int(x["n"])
		if D.UBAH_BAHAN.has(id):
			n *= int(D.UBAH_BAHAN[id][1])
			id = D.UBAH_BAHAN[id][0]
		if D.BARANG.has(id):
			tambah(id, n)


func _simpan(apa: String) -> void:
	_cermin()
	sesi.revisi += 1
	sesi._segarkan_tujuan()
	sesi._simpan_internal(true)
	sesi._lepas_ev()
	berubah.emit(apa)


## Jumlah peluru V2 mencerminkan senjata yang dipegang; perban V2 selalu dipindah ke tas.
func _cermin() -> void:
	sesi.peluru = 0
	if int(sesi.perban) > 0:
		var n: int = int(sesi.perban)
		sesi.perban = 0
		tambah("perban", n)


# ---------------------------------------------------------------- fakta
func fakta(nama: String) -> bool:
	match nama:
		"": return true
		"insiden": return bool(sesi.S["insiden"])
		"daya_lift": return bool(sesi.S["daya_dialirkan"])
		"koper": return str(sesi.S["barang"]["koper"]) != "B04_dudukan"
		"modul": return str(sesi.S["barang"]["modul"]) != "B01_rak"
		"ditandai": return bool(sesi.S["ditandai"])
		"kering": return str(sesi.S["tahap_pompa"]) == "kering"
		"sekering", "segel_aman", "segel_ratih", "segel_teknik":
			return nama in (s["fakta"] as Array) or punya(nama)
	return nama in (s["fakta"] as Array)


## Dokumen Nereid yang sudah ditemukan, 0 sampai 6.
func dokumen() -> int:
	var n := 0
	for j in ["J06", "J07", "J08"]:
		n += int(bool(sesi.S["bukti"][j]))
	for d: String in ["segel_aman", "segel_ratih", "segel_teknik"]:
		n += int(d in (s["fakta"] as Array))
	return n


func _set_fakta(nama: String) -> void:
	if not (nama in (s["fakta"] as Array)):
		s["fakta"].append(nama)
		fakta_baru.emit(nama)


# ---------------------------------------------------------------- tas
func jumlah(id: String) -> int:
	if str(D.BARANG[id]["jenis"]) == "kunci":
		return int(s["kunci"].get(id, 0))
	var n := 0
	for x: Dictionary in s["tas"]:
		if x["id"] == id:
			n += int(x["n"])
	return n


func punya(id: String) -> bool:
	return jumlah(id) > 0


func muat_berapa(id: String) -> int:
	var maks: int = int(D.BARANG[id].get("tumpuk", 1))
	var ruang: int = (int(s["kap"]) - (s["tas"] as Array).size()) * maks
	for x: Dictionary in s["tas"]:
		if x["id"] == id:
			ruang += maks - int(x["n"])
	return ruang


## Memasukkan ke tas; balikan = sisa yang tidak muat.
func tambah(id: String, n: int) -> int:
	var maks: int = int(D.BARANG[id].get("tumpuk", 1))
	for x: Dictionary in s["tas"]:
		if x["id"] == id and int(x["n"]) < maks:
			var ambil: int = mini(n, maks - int(x["n"]))
			x["n"] = int(x["n"]) + ambil
			n -= ambil
			if n <= 0:
				return 0
	while n > 0 and (s["tas"] as Array).size() < int(s["kap"]):
		var ambil: int = mini(n, maks)
		s["tas"].append({"id": id, "n": ambil})
		n -= ambil
	return n


func kurangi(id: String, n: int) -> bool:
	if jumlah(id) < n:
		return false
	var tas: Array = s["tas"]
	for i in range(tas.size() - 1, -1, -1):
		if tas[i]["id"] != id:
			continue
		var ambil: int = mini(n, int(tas[i]["n"]))
		tas[i]["n"] = int(tas[i]["n"]) - ambil
		n -= ambil
		if int(tas[i]["n"]) <= 0:
			tas.remove_at(i)
		if n <= 0:
			return true
	return true


## Peti ruang aman: sekali tekan, bekal diisi sampai jumlah minimum. Balikan daftar yang ditambahkan.
func isi_bekal() -> Array:
	var baru: Array = []
	for id: String in BEKAL:
		var senjata: String = {"peluru_sg4": "sg4", "peluru_ar7": "ar7", "tombak": "tb1"}.get(id, "")
		var n: int = _banyak(id, int(BEKAL[id])) - jumlah(id)
		if n > 0 and (senjata == "" or punya(senjata)):
			tambah(id, n)
			baru.append([id, n])
	if not baru.is_empty():
		_simpan("tas")
	return baru


func pakai_obat(id: String = "") -> bool:
	var hp: float = float(sesi.hp)
	var maks: float = float(sesi.hp_max)
	if hp >= maks - 0.01:
		pesan.emit("Kau tidak terluka.", "info")
		return false
	if id == "":
		id = "perban" if punya("perban") else "p3k"
	if not punya(id) or D.BARANG[id]["jenis"] != "obat":
		pesan.emit("Tidak ada obat di tas.", "peringatan")
		return false
	kurangi(id, 1)
	sesi.hp = minf(maks, hp + maks * float(D.BARANG[id]["pulih"]))
	sesi.hp_berubah.emit(sesi.hp)
	_simpan("tas")
	return true


# ---------------------------------------------------------------- senjata
func punya_senjata(id: String) -> bool:
	return id == "pisau" or punya(id)


func mag_maks(id: String) -> int:
	return int(D.SENJATA[id]["mag"]) + (5 if id == "p9" and "magasin" in s["tingkat"] else 0)


func pegang(id: String) -> bool:
	if not punya_senjata(id) or s["pakai"] == id:
		return false
	s["pakai"] = id
	berubah.emit("senjata")
	return true


func tembak() -> bool:
	var id: String = s["pakai"]
	if int(D.SENJATA[id]["mag"]) == 0:
		return true
	if int(s["mag"][id]) <= 0:
		return false
	s["mag"][id] = int(s["mag"][id]) - 1
	berubah.emit("peluru")
	return true


func bisa_isi() -> bool:
	var id: String = s["pakai"]
	return int(D.SENJATA[id]["mag"]) > 0 and int(s["mag"][id]) < mag_maks(id) and punya(D.SENJATA[id]["peluru"])


func isi() -> int:
	if not bisa_isi():
		return 0
	var id: String = s["pakai"]
	var pel: String = D.SENJATA[id]["peluru"]
	var n: int = mini(mag_maks(id) - int(s["mag"][id]), jumlah(pel))
	if D.SENJATA[id].get("satuan", false):
		n = 1
	kurangi(pel, n)
	s["mag"][id] = int(s["mag"][id]) + n
	berubah.emit("peluru")
	return n


func jeda_isi() -> float:
	var t: float = float(D.SENJATA[s["pakai"]]["isi"])
	return t * 0.6 if s["pakai"] == "tb1" and "pegas" in s["tingkat"] else t


## Nilai tembak yang tersisa (kerusakan total), dipakai dunia untuk persediaan darurat arena bos.
func daya_tembak() -> float:
	var t := 0.0
	for id in ["p9", "sg4", "ar7", "tb1"]:
		if punya(id):
			t += float(int(s["mag"][id]) + jumlah(D.SENJATA[id]["peluru"])) * float(D.SENJATA[id]["dmg"]) * float(D.SENJATA[id]["butir"])
	return t


# ---------------------------------------------------------------- mengambil benda
func ada_di_dunia(penanda: String) -> bool:
	if not D.TARUH.has(penanda) or penanda in s["diambil"]:
		return false
	var t: Array = D.TARUH[penanda]
	return t.size() < 3 or fakta(t[2])


func _banyak(id: String, n: int) -> int:
	if D.BARANG.has(id) and D.BARANG[id]["jenis"] == "peluru":
		return maxi(1, roundi(n * [1.4, 1.0, 0.75][clampi(int(sesi.mode), 0, 2)]))
	return n


## Memberi satu benda ke pemain. Balikan sisa yang tidak muat.
func terima(id: String, n: int) -> int:
	if id.begins_with("c:"):
		var c: String = id.substr(2)
		if not (c in s["catatan"]):
			s["catatan"].append(c)
		return 0
	if id == "pita":
		s["pita"] = int(s["pita"]) + 1
		pesan.emit("Rekaman %d/%d · %s: %s" % ([s["pita"], D.PITA_TOTAL] + D.PITA[clampi(int(s["pita"]) - 1, 0, 11)]), "jurnal")
		return 0
	var b: Dictionary = D.BARANG[id]
	match str(b["jenis"]):
		"kunci":
			s["kunci"][id] = int(s["kunci"].get(id, 0)) + n
			_set_fakta(id)
			if b.get("dokumen", false):                    # barang lain cukup dengan kartu di HUD
				pesan.emit("Dokumen %d dari %d tersimpan." % [dokumen(), D.DOKUMEN_TOTAL], "jurnal")
			return 0
		"tingkat":
			if not (id in s["tingkat"]):
				s["tingkat"].append(id)
			pesan.emit("%s. %s" % [b["nama"], b["ket"]], "jurnal")
			return 0
	if b["jenis"] == "senjata" and punya(id):               # senjata kembar menjadi pelurunya
		tambah(D.SENJATA[id]["peluru"], mag_maks(id))
		return 0
	var sisa: int = tambah(id, n)
	if b["jenis"] == "senjata" and sisa == 0:
		s["mag"][id] = mag_maks(id)
		s["pakai"] = id
	return sisa


func ambil(penanda: String) -> Dictionary:
	if not ada_di_dunia(penanda):
		return {"ok": false, "alasan": "Tidak ada apa-apa di sini."}
	var t: Array = D.TARUH[penanda]
	var n: int = _banyak(t[0], int(t[1]))
	if D.BARANG.has(t[0]) and not (D.BARANG[t[0]]["jenis"] in ["kunci", "tingkat"]) and muat_berapa(t[0]) < n:
		return {"ok": false, "alasan": "Tas penuh. Kosongkan slot untuk %s." % D.BARANG[t[0]]["nama"]}
	s["diambil"].append(penanda)
	terima(t[0], n)
	if t[0] == "kunci_ratih":
		_set_fakta("bangkit_r07")
	_simpan("ambil")
	return {"ok": true, "id": t[0], "n": n}


func _beri_semua(isi_: Array) -> void:
	for x: Array in isi_:
		terima(x[0], _banyak(x[0], int(x[1])))


func buka_loker(l: String) -> Dictionary:
	if l in s["diambil"]:
		return {"ok": false, "alasan": "Loker sudah kosong."}
	if not punya("kunci_kecil"):
		return {"ok": false, "alasan": "Terkunci. Perlu kunci kecil."}
	s["kunci"]["kunci_kecil"] = int(s["kunci"]["kunci_kecil"]) - 1
	s["diambil"].append(l)
	_beri_semua(D.LOKER[l])
	_simpan("loker")
	return {"ok": true}


## Benda lepas (jatuhan musuh, persediaan arena).
## Mengembalikan jumlah yang benar-benar masuk; sisanya tetap di lantai.
func ambil_lepas(id: String, n: int) -> int:
	var muat: int = mini(n, muat_berapa(id))
	if muat < 1:
		return 0
	terima(id, muat)
	_simpan("ambil")
	return muat


func baca(c: String) -> void:
	if c in s["catatan"] and not (c in s["dibaca"]):
		s["dibaca"].append(c)


# ---------------------------------------------------------------- pintu
func pintu_terbuka(d: String) -> bool:
	var p: Dictionary = D.PINTU[d]
	match str(p["cara"]):
		"terbuka": return true
		"fakta": return fakta(p["fakta"])
	return d in s["pintu"]


## Jalan pintas ke ruang V2 baru bisa dibuka setelah ruang itu punya jalan keluar sendiri; tanpa ini ujungnya buntu.
func palang_bebas(d: String) -> bool:
	var mesin: String = D.PINTU[d].get("mesin", "")
	return mesin == "" or sesi.keadaan_mesin(mesin) == "terbuka"


## Mencoba membuka dari ruang tempat pemain berdiri.
## Palang biasa dibuka dari satu sisi; palang bermesin dari kedua sisi begitu mesinnya bebas.
func sisi_palang(d: String, dari: String) -> bool:
	return dari == D.PINTU[d]["sisi"] or D.PINTU[d].has("mesin")


func coba_pintu(d: String, dari: String) -> Dictionary:
	if pintu_terbuka(d):
		return {"ok": true, "baru": false}
	var p: Dictionary = D.PINTU[d]
	match str(p["cara"]):
		"fakta":
			return {"ok": false, "alasan": p["pesan"]}
		"palang":
			if not sisi_palang(d, dari):
				return {"ok": false, "alasan": "Terpalang dari sisi lain."}
			if not palang_bebas(d):
				return {"ok": false, "alasan": p["pesan"]}
			s["pintu"].append(d)
			pesan.emit("Jalan pintas terbuka.", "jurnal")
			_simpan("pintu")
			return {"ok": true, "baru": true}
	if not punya(p["kunci"]):
		return {"ok": false, "alasan": "%s Perlu %s: ada di %s." % ["Tertutup karang." if p.get("karang", false) else "Terkunci.", D.BARANG[p["kunci"]]["nama"], D.SUMBER_KUNCI.get(p["kunci"], "ruang lain")]}
	s["pintu"].append(d)
	s["kunci"].erase(p["kunci"])
	_simpan("pintu")
	return {"ok": true, "baru": true}


## Ruang yang bisa dicapai lewat pintu terbuka (untuk izin gerak musuh dan uji kebuntuan).
func terjangkau(dari: String, lift := false) -> Array:
	var hasil: Array = [dari]
	var antre: Array = [dari]
	while not antre.is_empty():
		var r: String = antre.pop_back()
		var tetangga: Array = []
		for d in D.PINTU:
			var p: Dictionary = D.PINTU[d]
			if (p["a"] == r or p["b"] == r) and pintu_terbuka(d):
				tetangga.append(p["b"] if p["a"] == r else p["a"])
		if lift and r in ["LFH", "LFR", "LFM"]:
			tetangga.append_array(["LFH", "LFR", "LFM"].filter(func(x: String) -> bool: return lantai_boleh(x)))
		for t in tetangga:
			if not (t in hasil):
				hasil.append(t)
				antre.append(t)
	return hasil


func lantai_boleh(l: String) -> bool:
	return fakta("daya_lift") and (l != "LFM" or "kunci_lift" in s["fakta"])


# ---------------------------------------------------------------- mesin: sekali tekan
func _nyalakan(nama: String, isi_: Array = []) -> Dictionary:
	if fakta(nama):
		return {"ok": true, "ulang": true}
	_set_fakta(nama)
	_beri_semua(isi_)
	_simpan("teka")
	return {"ok": true, "baru": true, "isi": isi_}


func nyalakan_klinik() -> Dictionary:
	return _nyalakan("daya_klinik")


func buka_brankas() -> Dictionary:
	if not fakta("brankas") and not sarang_beres("H"):
		return _terlilit("H")
	return _nyalakan("brankas", D.ISI_BRANKAS)


func racik_pelarut() -> Dictionary:
	return _nyalakan("pelarut_jadi", [["pelarut", 1]])


func buka_kotak_peneliti() -> Dictionary:
	return _nyalakan("ketukan", [["segel_ratih", 1], ["kunci_lift", 1]])


func setimbangkan() -> Dictionary:
	return _nyalakan("tekanan")


## Tiga katup, urutan bebas.
func putar_katup(k: String) -> Dictionary:
	var u: Array = s["katup"]
	var warna: String = D.WARNA_KATUP[k]
	if fakta("kolam_surut") or warna in u:
		return {"ok": true, "ulang": true, "n": u.size()}
	if not sarang_beres("R"):
		return _terlilit("R")
	u.append(warna)
	if u.size() >= 3:
		_set_fakta("kolam_surut")
		pesan.emit("Kolam surut. Ambil kunci di dasarnya.", "jurnal")
	else:
		pesan.emit("Katup terbuka %d/3." % u.size(), "info")
	_simpan("teka")
	return {"ok": true, "baru": true, "n": u.size()}


## Kosong bila turbin siap dinyalakan; selain itu penolakan yang menyebut apa yang kurang dan tempatnya.
func turbin_siap() -> Dictionary:
	for b: String in ["sabuk", "pelumas"]:
		if not (b + "_pasang" in s["fakta"]) and not punya(b):
			return {"ok": false, "alasan": "Turbin perlu %s: ada di %s." % [str(D.BARANG[b]["nama"]).to_lower(), "Gudang Kimia" if b == "sabuk" else "Kendali Tekanan"]}
	return _terlilit("M")


func turbin() -> Dictionary:
	if fakta("turbin"):
		return {"ok": true, "ulang": true}
	var kurang: Dictionary = turbin_siap()
	if not kurang.is_empty():
		return kurang
	for b: String in ["sabuk", "pelumas"]:
		s["kunci"].erase(b)
		if not (b + "_pasang" in s["fakta"]):
			s["fakta"].append(b + "_pasang")
	return _nyalakan("turbin", [["segel_teknik", 1]])


func pasang_sekering() -> Dictionary:
	if fakta("sekering_pasang"):
		return {"ok": true, "ulang": true}
	if not punya("sekering"):
		_set_fakta("konsol_diperiksa")
		_simpan("teka")
		return {"ok": false, "alasan": "Konsol perlu sekering: ada di brankas Klinik, Sayap Hunian."}
	s["kunci"].erase("sekering")
	_set_fakta("sekering_pasang")
	pesan.emit("Konsol hidup.", "jurnal")
	_simpan("teka")
	return {"ok": true}


func pasang_segel() -> Dictionary:
	if (s["segel"] as Array).size() >= 3:
		return {"ok": true, "ulang": true}
	var baru: Array = []
	for g: String in ["segel_aman", "segel_ratih", "segel_teknik"]:
		if punya(g):
			s["kunci"].erase(g)
			s["segel"].append(g)
			baru.append(D.BARANG[g]["nama"])
	if baru.is_empty():
		var kurang: Array = ["segel_aman", "segel_ratih", "segel_teknik"].filter(func(g: String) -> bool: return not (g in s["segel"]))
		return {"ok": false, "alasan": "Belum lengkap: %s." % ", ".join(kurang.map(func(g: String) -> String: return D.BARANG[g]["nama"]))}
	pesan.emit("Terpasang: %s." % ", ".join(baru), "jurnal")
	if (s["segel"] as Array).size() == 3:
		_set_fakta("segel_lengkap")
	_simpan("teka")
	return {"ok": true, "n": (s["segel"] as Array).size()}


func ambil_kunci_aki() -> Dictionary:
	if "kunci_aki" in s["fakta"]:
		return {"ok": false, "alasan": "Pengaitnya sudah kosong."}
	terima("kunci_aki", 1)
	_simpan("ambil")
	return {"ok": true}


func buka_uap(k: String) -> bool:
	if k in s["uap"]:
		return false
	s["uap"].append(k)
	berubah.emit("bos")
	return true


func bos_kalah() -> void:
	_set_fakta("induk_mati")
	_simpan("bos")


## Bos diulang dari awal bila pemain gugur atau memuat simpanan di tengah pertarungan.
func ulang_bos() -> void:
	if not fakta("induk_mati"):
		s["uap"] = []


func akumulator() -> Dictionary:
	if fakta("akumulator"):
		return {"ok": true, "ulang": true}
	if not fakta("induk_mati"):
		return {"ok": false, "alasan": "Tuasnya terlilit. Selama Induk hidup, akumulator tidak bisa dihidupkan."}
	_set_fakta("akumulator")
	pesan.emit("Akumulator hidup. Rel hanggar bertekanan.", "jurnal")
	_simpan("teka")
	return {"ok": true}


# ---------------------------------------------------------------- ruang aman, musuh
func simpan_di(ruang: String) -> void:
	s["aman"] = ruang
	s["aman_cp"] = str(sesi.cp)
	sesi.hp_berubah.emit(sesi.hp)
	_simpan("aman")
	pesan.emit("Keadaan tercatat di %s." % D.NAMA_RUANG[ruang], "jurnal")


func musuh_mati(p: String) -> void:
	if not (p in s["mati"]):
		s["mati"].append(p)


func musuh_perlu(p: String) -> bool:
	var m: Array = D.MUSUH[p] if D.MUSUH.has(p) else D.MUSUH_LAMA[p]
	return int(m[1]) <= int(sesi.mode) and not (p in s["mati"]) and fakta(m[2])


# ---------------------------------------------------------------- gerbang pada titik V2
func cegah(titik: String, _aksi: String) -> Dictionary:
	match titik:
		"A04_KONTROL":
			if not fakta("sekering_pasang"):
				if bool(sesi.S["insiden"]):
					_set_fakta("konsol_diperiksa")
				return sesi._tolak("Konsol mati. Perlu sekering: ada di brankas Klinik, Sayap Hunian.")
		"B04_KOPER":
			if bool(sesi.S["ekspor"]) and not fakta("segel_lengkap"):
				_set_fakta("koper_diperiksa")
				return sesi._tolak("Dokumen baru %d dari %d." % [dokumen(), D.DOKUMEN_TOTAL])
		"C03_REL":
			if str(sesi.S["barang"]["aktuator"]) == "C03_soket" and not fakta("akumulator"):
				_set_fakta("rel_diperiksa")
				return sesi._tolak("Rel tidak bertekanan. Nyalakan akumulator di Sarang, Dek Mesin.")
	return {}


# ---------------------------------------------------------------- tujuan
func tujuan(dasar: String) -> String:
	match dasar:
		"T03":
			if fakta("sekering_pasang") or not (fakta("konsol_diperiksa") or fakta("sekering") or "kunci_dapur" in s["fakta"]):
				return dasar
			if punya("sekering"):
				return "K04"
			if fakta("daya_klinik"):
				return "K03" if sarang_beres("H") else "K18"
			return "K02" if "kunci_dapur" in s["fakta"] else "K01"
		"T13", "T14", "T15":
			return "T16"                                  # kartu, jam, sebab, dan ekspor selesai dalam satu tekan
		"T29":
			return dasar if str(sesi.S["kait"]) == "bebas" else "T31"
		"T17":
			if fakta("segel_lengkap"):
				return dasar
			return _tujuan_segel()
		"T28":
			if fakta("akumulator"):
				return dasar
			return "K15" if "kunci_aki" in s["fakta"] else "K14"
	return dasar


func _tujuan_segel() -> String:
	var f: Array = s["fakta"]
	if not ("segel_aman" in f):
		if not ("pelarut_jadi" in f):
			return "K05"
		if not ("kolam_surut" in f):
			return "K06" if sarang_beres("R") else "K19"
		return "K07" if "kunci_senjata" in f else "K16"
	if not ("segel_ratih" in f):
		return "K09" if "kunci_ratih" in f else "K08"
	if not ("segel_teknik" in f):
		if not ("sabuk" in f):
			return "K11"
		if not ("pelumas" in f):
			return "K17" if "tekanan" in f else "K10"
		return "K12" if sarang_beres("M") else "K20"
	return "K13"


## Barang yang belum diambil di tiap ruang, untuk tanda di peta.
func sisa_barang() -> Dictionary:
	var a := {}
	for p: String in D.TARUH:
		if ada_di_dunia(p):
			var r: String = p.split("_")[1]
			a[r] = int(a.get(r, 0)) + 1
	return a


## Sarang sayap ini yang belum pecah (kosong bila belum tumbuh).
func sarang_sisa(w: String) -> Array:
	return D.SARANG.keys().filter(func(n: String) -> bool: return n[2] == w and not (n in s["mati"]) and fakta(D.SARANG_SYARAT[w]))


func sarang_beres(w: String) -> bool:
	return fakta(D.SARANG_SYARAT[w]) and sarang_sisa(w).is_empty()


func sarang_pecah(n: String) -> void:
	musuh_mati(n)
	var w: String = n[2]
	var sisa: int = sarang_sisa(w).size()
	pesan.emit("Sarang hancur. Sisa %d." % sisa if sisa > 0 else "Semua sarang di sini hancur.", "jurnal")
	if sisa == 0:
		_set_fakta("sarang_" + w)
	_simpan("teka")


## Membuat musuh di ruang-ruang ini muncul lagi.
func bangkitkan(ruang_: Array) -> void:
	s["mati"] = (s["mati"] as Array).filter(func(p: String) -> bool: return p.begins_with("N_") or not (p.split("_")[1] in ruang_))


func _terlilit(w: String) -> Dictionary:
	return {} if sarang_beres(w) else {"ok": false, "alasan": "Terlilit karang. Hancurkan %d sarang di sayap ini dulu." % sarang_sisa(w).size()}


func proses(tid: String) -> String:
	if tid in ["K18", "K19", "K20"]:
		var w: String = {"K18": "H", "K19": "R", "K20": "M"}[tid]
		var semua: int = D.SARANG.keys().filter(func(n: String) -> bool: return n[2] == w).size()
		return "Sarang %d/%d" % [semua - sarang_sisa(w).size(), semua]
	if tid == "K06":
		return "Katup %d/3" % (s["katup"] as Array).size()
	return "Dokumen %d/%d" % [dokumen(), D.DOKUMEN_TOTAL]


func bangun_tujuan(tid: String, tingkat: int) -> Dictionary:
	var t: Array = D.TUJUAN[tid]
	return {"id": tid, "bab": t[0], "ruang": t[1], "tujuan": t[2], "bantuan": (t[4] as Array).duplicate(), "kode_ruang": t[1],
		"patokan": t[4][1], "proses": proses(tid), "hasil": "", "alasan": t[4][0], "aksi": t[2], "titik": t[3], "bantuan_tingkat": tingkat, "nama_ruang": D.nama_ruang(t[1])}


## Tujuan rute dasar dengan kalimat pendek kampanye. Mengubah kamus tujuan dari sesi.
func tulis_ulang(d: Dictionary) -> Dictionary:
	if D.DASAR.has(d["id"]):
		var t: Array = D.DASAR[d["id"]]
		d["bab"] = t[0]
		d["tujuan"] = t[2]
		d["aksi"] = t[2]
		d["patokan"] = "%s, dek %s." % [D.nama_ruang(t[1]), str(t[1])[0]]
		d["bantuan"] = ["Tempatnya: %s." % D.nama_ruang(t[1]), "%s ada di %s. Lihat kotak kuning di peta." % [D.nama_ruang(t[1]), PetaGambar.wilayah(t[1])], "Ikuti cahaya di lantai. " + t[2]]
		d["alasan"] = t[2]
	d["proses"] = proses(d["id"])
	d["nama_ruang"] = D.nama_ruang(d["ruang"])
	return d
