class_name K3Kampanye
extends RefCounted
## Aturan kampanye penuh V3: tas, peti, senjata, racikan, pintu, teka-teki, gerbang cerita, tujuan.
## Logika murni tanpa dunia 3D. Seluruh status ada di sesi.S["k3"], jadi ikut transaksi simpanan sesi V2.

signal berubah(apa: String)
signal pesan(teks: String, jenis: String)
signal fakta_baru(nama: String)

const D := preload("res://scripts/nv3/data_k3.gd")
const KAP_AWAL := 8
const KAP_MAKS := 12

var sesi: Node = null
var s: Dictionary = {}


static func baru_status(mode: int) -> Dictionary:
	return {
		"v": 1, "tas": [{"id": "p9", "n": 1}, {"id": "peluru_p9", "n": 14 if mode == 0 else (10 if mode == 1 else 6)}, {"id": "perban", "n": 1}],
		"kap": KAP_AWAL, "peti": [], "kunci": {}, "pakai": "p9", "mag": {"p9": 10, "sg4": 0, "tb1": 0},
		"diambil": [], "pintu": [], "fakta": [], "tingkat": [], "mati": [], "catatan": [], "dibaca": [], "pita": 0, "segel": [],
		"katup": [], "gelas": [8, 0, 0], "sakelar": [false, false, false, false, false], "tekanan": D.TEKANAN_AWAL.duplicate(),
		"uap": [], "aman": "", "aman_cp": "", "pemburu": [], "waktu": 0.0, "gugur": 0, "singgah": [],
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
	for k in ["gelas", "tekanan"]:
		s[k] = (s[k] as Array).map(func(v: Variant) -> int: return int(v))
	for k in ["mag", "kunci"]:
		for j in s[k]:
			s[k][j] = int(s[k][j])
	for k in ["v", "kap", "pita", "gugur"]:
		s[k] = int(s[k])
	for d: String in (s["pintu"] as Array).duplicate():      # simpanan lama: jalan pintas yang terbuka terlalu dini
		if D.PINTU.has(d) and not palang_bebas(d):
			s["pintu"].erase(d)
	_cermin()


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
		var sisa: int = tambah("perban", n)
		if sisa > 0:
			_ke_peti("perban", sisa)
			pesan.emit("Tas penuh. Perban dikirim ke peti.", "info")


# ---------------------------------------------------------------- fakta
func fakta(nama: String) -> bool:
	match nama:
		"": return true
		"insiden": return bool(sesi.S["insiden"])
		"daya_lift": return bool(sesi.S["daya_dialirkan"])
		"koper": return str(sesi.S["barang"]["koper"]) != "B04_dudukan"
		"sekering", "segel_aman", "segel_ratih", "segel_teknik":
			return nama in (s["fakta"] as Array) or punya(nama)
	return nama in (s["fakta"] as Array)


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


func _ke_peti(id: String, n: int) -> void:
	for x: Dictionary in s["peti"]:
		if x["id"] == id:
			x["n"] = int(x["n"]) + n
			return
	s["peti"].append({"id": id, "n": n})


func simpan_ke_peti(i: int) -> bool:
	if i < 0 or i >= (s["tas"] as Array).size():
		return false
	var x: Dictionary = s["tas"][i]
	s["tas"].remove_at(i)
	_ke_peti(x["id"], int(x["n"]))
	if s["pakai"] == x["id"]:
		s["pakai"] = "pisau"
	_simpan("tas")
	return true


func ambil_dari_peti(i: int) -> bool:
	if i < 0 or i >= (s["peti"] as Array).size():
		return false
	var x: Dictionary = s["peti"][i]
	var n: int = mini(int(x["n"]), int(D.BARANG[x["id"]].get("tumpuk", 1)))
	var sisa: int = tambah(x["id"], n)
	if sisa == n:
		pesan.emit("Tas penuh.", "peringatan")
		return false
	x["n"] = int(x["n"]) - (n - sisa)
	if int(x["n"]) <= 0:
		s["peti"].remove_at(i)
	_simpan("tas")
	return true


## Buang satu slot. Senjata tidak bisa dibuang supaya pemain tidak kehilangan alat penting.
func buang(i: int) -> bool:
	if i < 0 or i >= (s["tas"] as Array).size() or D.BARANG[s["tas"][i]["id"]]["jenis"] == "senjata":
		return false
	s["tas"].remove_at(i)
	_simpan("tas")
	return true


func hasil_racik(a: String, b: String) -> Array:
	for r: Array in D.RACIK:
		if (r[0] == a and r[1] == b) or (r[0] == b and r[1] == a):
			return r
	return []


func racik(a: String, b: String) -> bool:
	var r: Array = hasil_racik(a, b)
	if r.is_empty() or jumlah(a) < (2 if a == b else 1) or jumlah(b) < 1:
		return false
	var lama: Array = (s["tas"] as Array).duplicate(true)
	kurangi(a, 1)
	kurangi(b, 1)
	if tambah(r[2], int(r[3])) > 0:
		s["tas"] = lama
		pesan.emit("Tas penuh. Kosongkan satu slot dulu.", "peringatan")
		return false
	pesan.emit("%s ×%d" % [D.BARANG[r[2]]["nama"], int(r[3])], "info")
	_simpan("tas")
	return true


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
	for id in ["p9", "sg4", "tb1"]:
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
		pesan.emit("Pita awak %d/%d · %s: \"%s\"" % ([s["pita"], D.PITA_TOTAL] + D.PITA[clampi(int(s["pita"]) - 1, 0, 11)]), "jurnal")
		return 0
	var b: Dictionary = D.BARANG[id]
	match str(b["jenis"]):
		"kunci":
			s["kunci"][id] = int(s["kunci"].get(id, 0)) + n
			_set_fakta(id)
			pesan.emit("Didapat: %s" % b["nama"], "jurnal")
			return 0
		"tingkat":
			if id == "kantong":
				s["kap"] = mini(KAP_MAKS, int(s["kap"]) + 2)
			else:
				s["tingkat"].append(id)
			pesan.emit("%s. %s" % [b["nama"], b["ket"]], "jurnal")
			return 0
	var sisa: int = tambah(id, n)
	if sisa < n:
		pesan.emit("%s ×%d" % [b["nama"], n - sisa] if n > 1 else str(b["nama"]), "info")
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
		var sisa: int = terima(x[0], _banyak(x[0], int(x[1])))
		if sisa > 0:
			_ke_peti(x[0], sisa)
			pesan.emit("Tas penuh. %s dikirim ke peti." % D.BARANG[x[0]]["nama"], "info")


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
func coba_pintu(d: String, dari: String) -> Dictionary:
	if pintu_terbuka(d):
		return {"ok": true, "baru": false}
	var p: Dictionary = D.PINTU[d]
	match str(p["cara"]):
		"fakta":
			return {"ok": false, "alasan": p["pesan"]}
		"palang":
			if dari != p["sisi"]:
				return {"ok": false, "alasan": "Terpalang dari sisi lain."}
			if not palang_bebas(d):
				return {"ok": false, "alasan": p["pesan"]}
			s["pintu"].append(d)
			pesan.emit("Jalan pintas terbuka.", "jurnal")
			_simpan("pintu")
			return {"ok": true, "baru": true}
	if not punya(p["kunci"]):
		var nm: String = D.BARANG[p["kunci"]]["nama"]
		return {"ok": false, "alasan": ("Karang menutup pintu ini. Perlu %s." if p.get("karang", false) else "Terkunci. Perlu %s.") % nm}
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


# ---------------------------------------------------------------- teka-teki
func beban_total() -> int:
	var t := 0
	for i in 5:
		if s["sakelar"][i]:
			t += int(D.BEBAN[i][1])
	return t


func tekan_sakelar(i: int) -> void:
	if fakta("daya_klinik") or i < 0 or i > 4:
		return
	s["sakelar"][i] = not bool(s["sakelar"][i])
	berubah.emit("teka")


func kunci_beban() -> Dictionary:
	if fakta("daya_klinik"):
		return {"ok": true, "ulang": true}
	var t: int = beban_total()
	if t != D.BEBAN_TEPAT:
		return {"ok": false, "alasan": "Beban %d A. %s" % [t, "Pemutus jatuh." if t > D.BEBAN_TEPAT else "Pemutus tidak terkunci."]}
	_set_fakta("daya_klinik")
	_simpan("teka")
	return {"ok": true}


func buka_brankas(kode: String) -> Dictionary:
	if fakta("brankas"):
		return {"ok": true, "ulang": true}
	if kode != D.KODE_BRANKAS:
		return {"ok": false, "alasan": "Kode salah."}
	_set_fakta("brankas")
	_beri_semua(D.ISI_BRANKAS)
	_simpan("teka")
	return {"ok": true}


func tuang(dari: int, ke: int) -> bool:
	if fakta("pelarut_jadi") or dari == ke or dari < 0 or ke < 0 or dari > 2 or ke > 2:
		return false
	var g: Array = s["gelas"]
	var n: int = mini(int(g[dari]), int(D.GELAS[ke]) - int(g[ke]))
	if n <= 0:
		return false
	g[dari] = int(g[dari]) - n
	g[ke] = int(g[ke]) + n
	berubah.emit("teka")
	return true


func ulang_gelas() -> void:
	if not fakta("pelarut_jadi"):
		s["gelas"] = [8, 0, 0]
		berubah.emit("teka")


func ambil_pelarut() -> Dictionary:
	if fakta("pelarut_jadi"):
		return {"ok": true, "ulang": true}
	if not (D.GELAS_TEPAT in (s["gelas"] as Array)):
		return {"ok": false, "alasan": "Tidak ada gelas yang berisi tepat empat liter."}
	_set_fakta("pelarut_jadi")
	terima("pelarut", 1)
	_simpan("teka")
	return {"ok": true}


func putar_katup(k: String) -> Dictionary:
	if fakta("kolam_surut"):
		return {"ok": true, "ulang": true}
	var warna: String = D.WARNA_KATUP[k]
	var u: Array = s["katup"]
	if warna != D.URUT_KATUP[u.size()]:
		s["katup"] = [warna] if warna == D.URUT_KATUP[0] else []
		_simpan("teka")
		return {"ok": false, "alasan": "Tekanan kembali ke awal. Urutannya keliru."}
	u.append(warna)
	if u.size() == 3:
		_set_fakta("kolam_surut")
		pesan.emit("Kolam surut. Ada yang berkilat di dasarnya.", "jurnal")
	_simpan("teka")
	return {"ok": true, "n": u.size()}


func ketuk(pola: String) -> Dictionary:
	if fakta("ketukan"):
		return {"ok": true, "ulang": true}
	if pola != D.POLA_KETUKAN:
		return {"ok": false, "alasan": "Tidak ada jawaban dari dinding."}
	_set_fakta("ketukan")
	_beri_semua([["segel_ratih", 1], ["kunci_lift", 1]])
	_simpan("teka")
	return {"ok": true}


func tarik_regulator(i: int) -> void:
	if fakta("tekanan") or i < 0 or i > 3:
		return
	var t: Array = s["tekanan"]
	for j in [i, (i + 1) % 4]:
		t[j] = (int(t[j]) + 1) % 6
	if t.all(func(v: int) -> bool: return v == D.TEKANAN_HIJAU):
		_set_fakta("tekanan")
		pesan.emit("Semua jarum hijau. Lemari pelumas terbuka.", "jurnal")
		_simpan("teka")
	else:
		berubah.emit("teka")


func ulang_regulator() -> void:
	if not fakta("tekanan"):
		s["tekanan"] = D.TEKANAN_AWAL.duplicate()
		berubah.emit("teka")


func turbin() -> Dictionary:
	if fakta("turbin"):
		return {"ok": true, "ulang": true}
	for b: String in ["sabuk", "pelumas"]:
		if not (b + "_pasang" in s["fakta"]):
			if not punya(b):
				return {"ok": false, "alasan": "Turbin perlu %s." % str(D.BARANG[b]["nama"]).to_lower()}
			s["kunci"].erase(b)
			s["fakta"].append(b + "_pasang")
			pesan.emit("%s terpasang." % D.BARANG[b]["nama"], "info")
			_simpan("teka")
			return {"ok": true, "sebagian": true}
	_set_fakta("turbin")
	_beri_semua([["segel_teknik", 1]])
	_simpan("teka")
	return {"ok": true}


func pasang_sekering() -> Dictionary:
	if fakta("sekering_pasang"):
		return {"ok": true, "ulang": true}
	if not punya("sekering"):
		_set_fakta("konsol_diperiksa")
		_simpan("teka")
		return {"ok": false, "alasan": "Soket sekering hangus. Cari sekering cadangan di Sayap Hunian, lewat pintu utara pos jaga A02."}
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
		return {"ok": false, "alasan": "Soket kosong: %s." % ", ".join(kurang.map(func(g: String) -> String: return D.BARANG[g]["nama"]))}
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
	var m: Array = D.MUSUH[p]
	return int(m[1]) <= int(sesi.mode) and not (p in s["mati"]) and fakta(m[2])


# ---------------------------------------------------------------- gerbang pada titik V2
func cegah(titik: String, _aksi: String) -> Dictionary:
	match titik:
		"A04_KONTROL":
			if not fakta("sekering_pasang"):
				if bool(sesi.S["insiden"]):
					_set_fakta("konsol_diperiksa")
				return sesi._tolak("Konsol mati. Sekeringnya hangus. Cari cadangannya di Sayap Hunian, pintu utara pos jaga A02.")
		"B04_KOPER":
			if bool(sesi.S["ekspor"]) and not fakta("segel_lengkap"):
				_set_fakta("koper_diperiksa")
				return sesi._tolak("Koper terkunci tiga segel pejabat: Keamanan, Peneliti, dan Teknik.")
		"C03_REL":
			if str(sesi.S["barang"]["aktuator"]) == "C03_soket" and not fakta("akumulator"):
				_set_fakta("rel_diperiksa")
				return sesi._tolak("Rel tidak bertekanan. Akumulator di Dek Mesin mati.")
	return {}


# ---------------------------------------------------------------- tujuan
func tujuan(dasar: String) -> String:
	match dasar:
		"T03":
			if fakta("sekering_pasang") or not (fakta("konsol_diperiksa") or fakta("sekering") or fakta("kunci_dapur")):
				return dasar
			if punya("sekering"):
				return "K04"
			if fakta("daya_klinik"):
				return "K03"
			return "K02" if "kunci_dapur" in s["fakta"] else "K01"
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
		return "K07" if "kunci_senjata" in f else ("K07" if "kolam_surut" in f else "K06")
	if not ("segel_ratih" in f):
		return "K09" if "kunci_ratih" in f else "K08"
	if not ("segel_teknik" in f):
		if not ("sabuk" in f):
			return "K11"
		if not ("pelumas" in f):
			return "K10"
		return "K12"
	return "K13"


func proses(tid: String) -> String:
	var c := func(v: bool) -> String: return "✓" if v else "○"
	var f: Array = s["fakta"]
	if tid in ["K01", "K02", "K03", "K04"]:
		return "Kunci dapur %s · Daya klinik %s · Sekering %s" % [c.call("kunci_dapur" in f), c.call("daya_klinik" in f), c.call("sekering" in f)]
	if tid in ["K14", "K15"]:
		return "Kunci %s · Akumulator ○" % c.call("kunci_aki" in f)
	return "Keamanan %s · Peneliti %s · Teknik %s" % [c.call("segel_aman" in f), c.call("segel_ratih" in f), c.call("segel_teknik" in f)]


func bangun_tujuan(tid: String, tingkat: int) -> Dictionary:
	var t: Array = D.TUJUAN[tid]
	return {"id": tid, "bab": t[0], "ruang": t[1], "tujuan": t[2], "bantuan": (t[4] as Array).duplicate(), "kode_ruang": t[1],
		"patokan": t[4][1], "proses": proses(tid), "hasil": "", "alasan": t[4][0], "aksi": t[2], "titik": t[3], "bantuan_tingkat": tingkat}
