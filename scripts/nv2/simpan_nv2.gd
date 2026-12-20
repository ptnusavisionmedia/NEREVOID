class_name NV2Simpan
extends RefCounted
## Lapisan berkas simpanan V2 (terpisah dari V1). Direktori: user://nv2/ atau env NV2_SAVE_DIR.
## Dua generasi bergantian (slotN_a.json / slotN_b.json). Tulis ke berkas sementara, baca ulang,
## validasi, baru terbitkan. Tidak pernah menimpa satu-satunya generasi valid. Tidak menghapus
## simpanan rusak secara otomatis.

const FORMAT := 1
const KONTEN := "2.2"
const PESAN_GAGAL := "Progres belum tersimpan. Coba lagi sebelum keluar."
const URUTAN_CP: Array[String] = ["CP0", "CP1", "CP2", "CP3", "CP4", "CP5", "CP5B", "CP6", "CP7", "CP8"]
const TAHAP_POMPA: Array[String] = ["poros_kosong", "roda_terpasang", "arah_bak", "menguras", "garis_putih", "tekanan_lepas", "kering"]
const LOKASI_BARANG := {
	"modul": ["B01_rak", "dibawa", "B02_soket"],
	"roda": ["B01_rak", "dibawa", "C01_poros"],
	"kartu": ["B03_klip", "dibawa"],
	"koper": ["B04_dudukan", "dibawa", "C04_rak"],
	"aktuator": ["B05_dudukan", "dibawa", "C03_soket"],
}
const STATUS_SLOT: Array[String] = ["belum", "menunggu", "hadir", "mundur", "mati", "selesai"]


static func dir() -> String:
	var e: String = OS.get_environment("NV2_SAVE_DIR")
	if e.strip_edges() != "":
		return e.strip_edges()
	return "user://nv2"


static func siapkan_dir() -> bool:
	var d: String = dir()
	if DirAccess.dir_exists_absolute(d):
		return true
	var err: int = DirAccess.make_dir_recursive_absolute(d)
	return err == OK and DirAccess.dir_exists_absolute(d)


static func path_gen(slot: int, g: String) -> String:
	return dir().path_join("slot%d_%s.json" % [slot, g])


static func path_tmp(slot: int) -> String:
	return dir().path_join("slot%d.tmp" % slot)


static func path_laporan(slot: int) -> String:
	return dir().path_join("slot%d_laporan.json" % slot)


## Uji kemampuan membuat, menulis, menutup, membaca ulang, mengganti dan menghapus berkas percobaan.
static func uji_penyimpanan() -> bool:
	if not siapkan_dir():
		return false
	var a: String = dir().path_join("_uji.tmp")
	var b: String = dir().path_join("_uji.bin")
	var f: FileAccess = FileAccess.open(a, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string("nv2-uji")
	f.close()
	if FileAccess.get_file_as_string(a) != "nv2-uji":
		return false
	if FileAccess.file_exists(b):
		DirAccess.remove_absolute(b)
	if DirAccess.rename_absolute(a, b) != OK:
		return false
	var ok: bool = FileAccess.get_file_as_string(b) == "nv2-uji"
	DirAccess.remove_absolute(b)
	return ok


# --- amplop berkas: {"format":1,"md5":..,"data":"<json string>"} ---

static func bungkus(payload: Dictionary) -> String:
	var data: String = JSON.stringify(payload, "", true, true)
	return JSON.stringify({"format": FORMAT, "md5": data.md5_text(), "data": data})


## Hasil: {ok, galat:Array[String], data:Dictionary}
static func buka_teks(teks: String) -> Dictionary:
	var h: Variant = JSON.parse_string(teks)
	if not (h is Dictionary):
		return {"ok": false, "galat": ["berkas bukan JSON objek"], "data": {}}
	var env: Dictionary = h
	if int(env.get("format", -1)) != FORMAT:
		return {"ok": false, "galat": ["versi format %s tidak didukung" % str(env.get("format", "?"))], "data": {}}
	var ds: Variant = env.get("data")
	if not (ds is String):
		return {"ok": false, "galat": ["bidang data hilang"], "data": {}}
	if (ds as String).md5_text() != str(env.get("md5", "")):
		return {"ok": false, "galat": ["checksum tidak cocok (berkas rusak)"], "data": {}}
	var p: Variant = JSON.parse_string(ds)
	if not (p is Dictionary):
		return {"ok": false, "galat": ["isi data bukan objek"], "data": {}}
	var galat: Array[String] = periksa(p)
	return {"ok": galat.is_empty(), "galat": galat, "data": p}


static func baca_berkas(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ada": false, "ok": false, "galat": ["tidak ada"], "data": {}}
	var t: String = FileAccess.get_file_as_string(path)
	var r: Dictionary = buka_teks(t)
	r["ada"] = true
	return r


## Daftar generasi slot, tiap entri {gen, path, ada, ok, galat, data}.
static func baca_generasi(slot: int) -> Array:
	var hasil: Array = []
	for g in ["a", "b"]:
		var r: Dictionary = baca_berkas(path_gen(slot, g))
		r["gen"] = g
		r["path"] = path_gen(slot, g)
		hasil.append(r)
	return hasil


static func _kunci(r: Dictionary) -> Array:
	var d: Dictionary = r.get("data", {})
	return [int(d.get("gen_no", -1)), int(d.get("revisi", -1))]


static func _lebih_baru(a: Dictionary, b: Dictionary) -> bool:
	var ka: Array = _kunci(a)
	var kb: Array = _kunci(b)
	if ka[0] != kb[0]:
		return ka[0] > kb[0]
	return ka[1] > kb[1]


## Pilih generasi valid terbaru. Hasil {ada_berkas, terbaik:Dictionary, rusak:int}
static func pilih_terbaik(slot: int) -> Dictionary:
	var gens: Array = baca_generasi(slot)
	var terbaik: Dictionary = {}
	var rusak: int = 0
	var ada: int = 0
	for r in gens:
		if r["ada"]:
			ada += 1
		if r["ada"] and not r["ok"]:
			rusak += 1
		if r["ok"] and (terbaik.is_empty() or _lebih_baru(r, terbaik)):
			terbaik = r
	return {"ada_berkas": ada > 0, "terbaik": terbaik, "rusak": rusak, "generasi": gens}


## Slot lain yang punya simpanan valid.
static func slot_valid(maks: int = 8, kecuali: int = -1) -> Array:
	var hasil: Array = []
	for s in maks:
		if s == kecuali:
			continue
		if not pilih_terbaik(s)["terbaik"].is_empty():
			hasil.append(s)
	return hasil


## Tulis payload ke slot. putus = "" | "tmp" | "validasi" | "ganti" (simulasi proses terputus untuk uji).
static func tulis(slot: int, payload: Dictionary, putus: String = "") -> Dictionary:
	if not siapkan_dir():
		return {"ok": false, "pesan": PESAN_GAGAL, "sebab": "direktori tidak bisa dibuat: " + dir()}
	var pilih: Dictionary = pilih_terbaik(slot)
	var gens: Array = pilih["generasi"]
	var terbaik: Dictionary = pilih["terbaik"]
	var rev: int = int(payload.get("revisi", 0))
	if not terbaik.is_empty() and str(terbaik["data"].get("trip_id", "")) == str(payload.get("trip_id", "")) and rev < int(terbaik["data"].get("revisi", 0)):
		return {"ok": false, "pesan": PESAN_GAGAL, "sebab": "revisi %d lebih tua dari simpanan %d" % [rev, int(terbaik["data"].get("revisi", 0))]}
	var p: Dictionary = payload.duplicate(true)
	p["gen_no"] = (int(terbaik["data"].get("gen_no", 0)) + 1) if not terbaik.is_empty() else 1
	var teks: String = bungkus(p)
	var tmp: String = path_tmp(slot)
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "pesan": PESAN_GAGAL, "sebab": "tak bisa membuka berkas sementara (kode %d)" % FileAccess.get_open_error()}
	if putus == "tmp":
		f.store_string(teks.substr(0, teks.length() / 2))
		f.close()
		return {"ok": false, "pesan": PESAN_GAGAL, "sebab": "putus saat menulis berkas sementara (simulasi)"}
	f.store_string(teks)
	f.flush()
	f.close()
	var cek: Dictionary = baca_berkas(tmp)
	if not cek["ok"]:
		return {"ok": false, "pesan": PESAN_GAGAL, "sebab": "validasi berkas sementara gagal: " + "; ".join(PackedStringArray(cek["galat"]))}
	if putus == "validasi":
		return {"ok": false, "pesan": PESAN_GAGAL, "sebab": "putus setelah validasi (simulasi)"}
	# pilih generasi target: tidak pernah satu-satunya yang valid
	var target: String = "a"
	var ra: Dictionary = gens[0]
	var rb: Dictionary = gens[1]
	if ra["ok"] and rb["ok"]:
		target = "b" if _lebih_baru(ra, rb) else "a"
	elif ra["ok"]:
		target = "b"
	elif rb["ok"]:
		target = "a"
	var tujuan: String = path_gen(slot, target)
	if FileAccess.file_exists(tujuan):
		if DirAccess.remove_absolute(tujuan) != OK:
			return {"ok": false, "pesan": PESAN_GAGAL, "sebab": "tak bisa mengganti generasi lama"}
	if DirAccess.rename_absolute(tmp, tujuan) != OK:
		return {"ok": false, "pesan": PESAN_GAGAL, "sebab": "tak bisa menerbitkan generasi baru"}
	if putus == "ganti":
		return {"ok": false, "pesan": PESAN_GAGAL, "sebab": "putus setelah pergantian generasi (simulasi)", "terbit": target}
	return {"ok": true, "pesan": "", "generasi": target, "gen_no": p["gen_no"]}


## Laporan akhir (terpisah dari CP8). Format amplop yang sama; divalidasi oleh periksa_laporan.
static func tulis_laporan(slot: int, lap: Dictionary, putus: String = "") -> Dictionary:
	if not siapkan_dir():
		return {"ok": false, "pesan": PESAN_GAGAL, "sebab": "direktori tidak bisa dibuat: " + dir()}
	var galat: Array[String] = periksa_laporan(lap)
	if not galat.is_empty():
		return {"ok": false, "pesan": PESAN_GAGAL, "sebab": "laporan tidak valid: " + "; ".join(PackedStringArray(galat))}
	var tmp: String = dir().path_join("slot%d_laporan.tmp" % slot)
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "pesan": PESAN_GAGAL, "sebab": "tak bisa membuka berkas laporan sementara"}
	f.store_string(bungkus(lap))
	f.flush()
	f.close()
	var cek: Dictionary = baca_berkas_laporan(tmp)
	if not cek["ok"]:
		return {"ok": false, "pesan": PESAN_GAGAL, "sebab": "validasi laporan sementara gagal"}
	if putus == "laporan":
		return {"ok": false, "pesan": PESAN_GAGAL, "sebab": "putus sebelum laporan terbit (simulasi)"}
	var tujuan: String = path_laporan(slot)
	if FileAccess.file_exists(tujuan):
		DirAccess.remove_absolute(tujuan)
	if DirAccess.rename_absolute(tmp, tujuan) != OK:
		return {"ok": false, "pesan": PESAN_GAGAL, "sebab": "tak bisa menerbitkan laporan"}
	return {"ok": true, "pesan": ""}


static func baca_berkas_laporan(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ada": false, "ok": false, "galat": ["tidak ada"], "data": {}}
	var h: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (h is Dictionary):
		return {"ada": true, "ok": false, "galat": ["bukan JSON objek"], "data": {}}
	var env: Dictionary = h
	var ds: Variant = env.get("data")
	if int(env.get("format", -1)) != FORMAT or not (ds is String) or (ds as String).md5_text() != str(env.get("md5", "")):
		return {"ada": true, "ok": false, "galat": ["amplop laporan rusak"], "data": {}}
	var p: Variant = JSON.parse_string(ds)
	if not (p is Dictionary):
		return {"ada": true, "ok": false, "galat": ["isi laporan bukan objek"], "data": {}}
	var g: Array[String] = periksa_laporan(p)
	return {"ada": true, "ok": g.is_empty(), "galat": g, "data": p}


static func arsipkan_laporan(slot: int, percobaan: int) -> void:
	var p: String = path_laporan(slot)
	if FileAccess.file_exists(p):
		var baru: String = dir().path_join("slot%d_laporan_p%d.json" % [slot, percobaan])
		if FileAccess.file_exists(baru):
			DirAccess.remove_absolute(baru)
		DirAccess.rename_absolute(p, baru)


static func periksa_laporan(l: Dictionary) -> Array[String]:
	var g: Array[String] = []
	if str(l.get("trip_id", "")).is_empty():
		g.append("laporan: trip_id kosong")
	var ak: String = str(l.get("akhir", ""))
	if not (ak in ["E01", "E02"]):
		g.append("laporan: akhir '%s' bukan E01/E02" % ak)
	if ak == "E01" and not bool(l.get("koper_terkunci", false)):
		g.append("laporan: E01 mensyaratkan koper terkunci")
	if ak == "E02" and bool(l.get("koper_terkunci", false)):
		g.append("laporan: E02 tidak boleh dengan koper terkunci")
	if ak == "E02" and not ("J17" in (l.get("jurnal", []) as Array)):
		g.append("laporan: E02 mensyaratkan J17 pernah dibuka")
	var ids: Dictionary = {}
	for j in l.get("jurnal", []):
		if ids.has(j):
			g.append("laporan: jurnal ganda " + str(j))
		ids[j] = true
	if bool(l.get("e03", false)):
		for p in ["P01", "P02", "P03"]:
			if not ids.has(p):
				g.append("laporan: E03 tanpa " + p)
	return g


# --- validasi isi simpanan (dipakai juga oleh uji untuk memeriksa invarian keadaan hidup) ---

static func _int_ok(v: Variant) -> bool:
	return (v is int) or ((v is float) and is_equal_approx(v, round(v)))


static func periksa(d: Dictionary) -> Array[String]:
	var g: Array[String] = []
	if not _int_ok(d.get("format")) or int(d.get("format")) != FORMAT:
		g.append("format isi tidak didukung")
	if str(d.get("konten", "")) != KONTEN:
		g.append("versi konten '%s' bukan %s" % [str(d.get("konten", "")), KONTEN])
	if str(d.get("trip_id", "")).strip_edges().is_empty():
		g.append("ID perjalanan kosong")
	if not _int_ok(d.get("revisi")) or int(d.get("revisi")) < 0:
		g.append("revisi tidak valid")
	for k in ["mode", "kondisi", "peluru", "perban"]:
		if not _int_ok(d.get(k)):
			g.append("tipe '%s' bukan bilangan bulat" % k)
	if not (d.get("hp") is float or d.get("hp") is int) or not (d.get("hp_max") is float or d.get("hp_max") is int):
		g.append("tipe hp/hp_max bukan angka")
	if not (d.get("S") is Dictionary):
		g.append("blok status S hilang")
		return g
	if d.has("ancaman") and not (d["ancaman"] is Dictionary):
		g.append("blok status ancaman bukan kamus")
	if not g.is_empty():
		return g
	var mode: int = int(d["mode"])
	var kond: int = int(d["kondisi"])
	var hp: float = float(d["hp"])
	var hpm: float = float(d["hp_max"])
	if mode < 0 or mode > 2:
		g.append("mode %d di luar 0..2" % mode)
	if kond < 0 or kond > 4:
		g.append("kondisi %d di luar 0..4" % kond)
	if hp < 0.0 or hp > hpm + 0.001 or hpm <= 0.0:
		g.append("HP %.1f/%.1f tidak masuk akal" % [hp, hpm])
	if int(d["peluru"]) < 0:
		g.append("peluru negatif")
	if int(d["perban"]) < 0 or int(d["perban"]) > 2:
		g.append("perban %d di luar 0..2" % int(d["perban"]))
	var cp: String = str(d.get("cp", ""))
	if not (cp in URUTAN_CP):
		g.append("titik aman '%s' tidak dikenal" % cp)
	var s: Dictionary = d["S"]
	_periksa_status(s, kond, cp, mode, g)
	return g


static func _periksa_status(s: Dictionary, kond: int, cp: String, mode: int, g: Array[String]) -> void:
	# barang: tepat lima, satu lokasi sah masing-masing
	var br: Variant = s.get("barang")
	if not (br is Dictionary) or (br as Dictionary).size() != 5:
		g.append("blok barang harus memuat tepat lima benda")
		return
	var b: Dictionary = br
	for nama in LOKASI_BARANG.keys():
		if not b.has(nama):
			g.append("barang '%s' hilang" % nama)
			return
		if not (str(b[nama]) in (LOKASI_BARANG[nama] as Array)):
			g.append("lokasi barang %s tidak sah: '%s'" % [nama, str(b[nama])])
			return
	# jurnal: ID unik dan dikenal
	var jr: Array = s.get("jurnal", []) if s.get("jurnal") is Array else []
	var set_j: Dictionary = {}
	for j in jr:
		if set_j.has(j):
			g.append("ID jurnal ganda: " + str(j))
		set_j[j] = true
		if not (str(j) in NV2Data._id_wajib_jurnal()):
			g.append("ID jurnal tidak dikenal: " + str(j))
	var dib: Array = s.get("dibaca", []) if s.get("dibaca") is Array else []
	var set_d: Dictionary = {}
	for j in dib:
		if set_d.has(j):
			g.append("ID dibaca ganda: " + str(j))
		set_d[j] = true
		if not set_j.has(j):
			g.append("entri dibaca tetapi belum ada di jurnal: " + str(j))
	# slot ancaman
	var sl: Dictionary = s.get("slot", {}) if s.get("slot") is Dictionary else {}
	var data_slot: Dictionary = NV2Data.muat()["idx"]["slot"]
	for id in sl.keys():
		if not data_slot.has(id):
			g.append("slot ancaman tidak dikenal: " + str(id))
			continue
		if not (str(sl[id]) in STATUS_SLOT):
			g.append("status slot %s tidak sah: %s" % [id, str(sl[id])])
		if NV2Data.peringkat_mulai(str(data_slot[id].get("mulai", ""))) > mode:
			g.append("slot %s tidak ada pada mode ini" % id)
	# inventaris sekali-ambil
	var amb: Array = s.get("diambil", []) if s.get("diambil") is Array else []
	var set_a: Dictionary = {}
	for a in amb:
		if set_a.has(a):
			g.append("benda habis pakai ganda: " + str(a))
		set_a[a] = true
	# bukti dan kartu
	var bk: Dictionary = s.get("bukti", {}) if s.get("bukti") is Dictionary else {}
	for k in ["J06", "J07", "J08"]:
		if bool(bk.get(k, false)) != set_j.has(k):
			g.append("bukti %s tidak selaras dengan jurnal" % k)
	var kartu: String = str(b["kartu"])
	if (kartu != "B03_klip") != bool(bk.get("J06", false)):
		g.append("kartu Ratih harus berpindah tepat bersama J06")
	if bool(s.get("kartu_verif", false)) and kartu == "B03_klip":
		g.append("kartu diverifikasi padahal masih di klip motor")
	var jam: String = str(s.get("jam", "cetak"))
	if not (jam in ["cetak", "stasiun"]):
		g.append("pilihan jam tidak sah: " + jam)
	if jam == "stasiun" and not bool(bk.get("J06", false)):
		g.append("jam stasiun dipilih tanpa pita motor")
	if bool(s.get("rekon", false)) and jam != "stasiun":
		g.append("rekonstruksi benar tersimpan padahal jam bukan stasiun")
	var ekspor: bool = bool(s.get("ekspor", false))
	if ekspor:
		if not (bool(bk.get("J06", false)) and bool(bk.get("J07", false)) and bool(bk.get("J08", false))):
			g.append("ekspor tanpa tiga jejak")
		if not bool(s.get("kartu_verif", false)):
			g.append("ekspor tanpa kartu terverifikasi")
		if jam != "stasiun" or not bool(s.get("rekon", false)):
			g.append("ekspor tanpa jam stasiun dan rekonstruksi benar")
		if not set_j.has("J09"):
			g.append("ekspor tanpa J09")
	if set_j.has("J09") != ekspor:
		g.append("J09 harus ada tepat bila ekspor selesai")
	if str(b["koper"]) != "B04_dudukan" and not ekspor:
		g.append("koper diambil sebelum ekspor")
	if kond >= 3 and str(b["koper"]) == "B04_dudukan":
		g.append("kondisi >= 3 tetapi koper belum diambil")
	if kond < 3 and str(b["koper"]) != "B04_dudukan":
		g.append("koper sudah diambil tetapi kondisi < 3")
	if (str(b["koper"]) != "B04_dudukan") != set_j.has("J10"):
		g.append("J10 harus ada tepat bila koper pernah diambil")
	if (str(b["aktuator"]) != "B05_dudukan") != set_j.has("J11"):
		g.append("J11 harus ada tepat bila aktuator pernah diambil")
	if str(b["aktuator"]) != "B05_dudukan" and str(b["koper"]) == "B04_dudukan":
		g.append("aktuator diambil sebelum koper")
	# daya, pintu lab dan mesin
	var dialir: bool = bool(s.get("daya_dialirkan", false))
	if dialir:
		if str(b["modul"]) != "B02_soket":
			g.append("daya dialirkan tanpa modul terpasang")
		if str(b["roda"]) == "B01_rak":
			g.append("daya dialirkan padahal roda masih di rak")
		var bt: String = str(s.get("daya_bantuan", ""))
		if not (bt in ["k2", "lampu"]):
			g.append("daya dialirkan tanpa tepat satu bantuan")
		if kond < 2:
			g.append("daya dialirkan tetapi kondisi < 2")
	else:
		if kond >= 2:
			g.append("kondisi >= 2 tanpa daya dialirkan")
		if str(s.get("daya_bantuan", "")) != "":
			g.append("bantuan daya terkunci tanpa daya dialirkan")
	if bool(s.get("galeri", false)) and not dialir:
		g.append("galeri B03 dimasuki tanpa daya")
	if bool(s.get("daya_terkunci", false)) != bool(s.get("galeri", false)):
		g.append("kunci pilihan daya harus mengikuti CP3 (galeri dimasuki)")
	if bool(s.get("jatah_b03", false)) and str(s.get("daya_bantuan", "")) != "k2":
		g.append("jatah pengalihan B03 terpakai tanpa pilihan K-2")
	var dr: Variant = s.get("daya")
	if dr is Dictionary:
		var petak: int = (2 if bool((dr as Dictionary).get("pintu", false)) else 0) + (1 if bool((dr as Dictionary).get("k2", false)) else 0) + (1 if bool((dr as Dictionary).get("lampu", false)) else 0)
		if petak > 3:
			g.append("rancangan daya memakai %d petak (maks 3)" % petak)
	# pompa C01
	var tahap: String = str(s.get("tahap_pompa", ""))
	var ti: int = TAHAP_POMPA.find(tahap)
	if ti < 0:
		g.append("tahap pompa tidak sah: " + tahap)
		return
	var air: int = int(s.get("air", -1))
	var tek: int = int(s.get("tekanan", -1))
	if (str(b["roda"]) == "C01_poros") != (ti >= 1):
		g.append("posisi roda tidak selaras dengan tahap pompa")
	if ti >= 1 and not bool(s.get("catwalk", false)):
		g.append("roda terpasang tanpa catwalk dicapai")
	if bool(s.get("catwalk", false)) and (not set_j.has("J12") or not set_j.has("J13")):
		g.append("catwalk dicapai tetapi J12/J13 belum lengkap")
	match tahap:
		"poros_kosong", "roda_terpasang", "arah_bak":
			if air != 3 or tek != 0:
				g.append("air/tekanan tidak selaras dengan tahap " + tahap)
		"menguras":
			if not (air in [3, 2]) or tek != 0:
				g.append("air/tekanan tidak selaras dengan tahap menguras")
		"garis_putih":
			if air != 1 or tek != 1:
				g.append("air/tekanan tidak selaras dengan tahap garis putih")
		"tekanan_lepas":
			if not (air in [1, 0]) or tek != 0:
				g.append("air/tekanan tidak selaras dengan tahap tekanan lepas")
		"kering":
			if air != 0 or tek != 0:
				g.append("air/tekanan tidak selaras dengan tahap kering")
	if (ti >= 2) != (str(s.get("arah", "lorong")) == "bak"):
		g.append("arah roda tidak selaras dengan tahap pompa")
	var segel: String = str(s.get("segel_c02", "tertutup"))
	if (segel == "terbuka") != (kond == 4):
		g.append("segel C02 dan kondisi 4 harus selaras")
	if kond == 4 and tahap != "kering":
		g.append("kondisi 4 tetapi pompa belum kering")
	if kond == 4 and not set_j.has("J14"):
		g.append("kondisi 4 tanpa J14")
	if set_j.has("J14") != (kond == 4):
		g.append("J14 harus ada tepat bila lorong C02 terbuka")
	# hanggar
	var rel: String = str(s.get("rel", "awal"))
	var palka: String = str(s.get("palka", "tertutup"))
	if not (rel in ["awal", "maju"]):
		g.append("posisi rel tidak sah: " + rel)
	if (rel == "maju") != (palka == "terbuka"):
		g.append("rel dan palka tidak selaras")
	if rel == "maju" and (str(b["aktuator"]) != "C03_soket" or kond != 4):
		g.append("rel maju tanpa aktuator terpasang / kondisi 4")
	if str(b["aktuator"]) == "C03_soket" and kond != 4:
		g.append("aktuator terpasang sebelum kondisi 4")
	var kait: String = str(s.get("kait", "macet"))
	if not (kait in ["macet", "bebas"]):
		g.append("status kait tidak sah: " + kait)
	if kait == "bebas" and kond != 4:
		g.append("kait bebas sebelum hanggar dicapai")
	var rak: String = str(s.get("rak", "terbuka"))
	if (rak == "terkunci") != (str(b["koper"]) == "C04_rak"):
		g.append("rak kabin dan lokasi koper tidak selaras")
	if rak == "terkunci" and kait != "bebas":
		g.append("koper terkunci padahal kait peti 2 macet")
	if bool(s.get("di_kabin", false)) and (rel != "maju" or not bool(s.get("kabin_pernah", false))):
		g.append("di kabin tanpa rel lepas / kabin pernah dimasuki")
	if bool(s.get("kabin_pernah", false)) != set_j.has("J16"):
		g.append("J16 harus ada tepat bila kabin pernah dimasuki")
	if bool(s.get("niat_kembali", false)) and kait != "macet":
		g.append("niat kembali ke peti 2 tersisa padahal kait bebas")
	# akhir dan pengikat
	var ak: String = str(s.get("akhir", ""))
	if ak != "":
		if ak == "E01" and str(b["koper"]) != "C04_rak":
			g.append("E01 tanpa koper terkunci")
		if ak == "E02" and (str(b["koper"]) == "C04_rak" or not set_j.has("J17")):
			g.append("E02 mensyaratkan koper tidak terkunci dan J17")
	# titik aman terhadap kemajuan
	var butuh := {
		"CP1": bool(s.get("ditandai", false)), "CP2": bool(s.get("ab", false)), "CP3": bool(s.get("galeri", false)),
		"CP4": bool(bk.get("J06", false)) and bool(bk.get("J07", false)) and bool(bk.get("J08", false)),
		"CP5": str(b["aktuator"]) != "B05_dudukan", "CP5B": ti >= 4, "CP6": kond == 4,
		"CP7": rel == "maju", "CP8": bool(s.get("kabin_pernah", false)),
	}
	if butuh.has(cp) and not bool(butuh[cp]):
		g.append("titik aman %s melampaui kemajuan yang tersimpan" % cp)
	# kemajuan awal
	if kond >= 1 and not bool(s.get("insiden", false)):
		g.append("kondisi >= 1 tanpa insiden A03")
	if bool(s.get("insiden", false)) != set_j.has("J02"):
		g.append("J02 harus ada tepat bila insiden A03 terjadi")
	if bool(s.get("ditandai", false)) != set_j.has("J03"):
		g.append("J03 harus ada tepat bila kendaraan ditandai")
	if str(b["modul"]) != "B01_rak" or str(b["roda"]) != "B01_rak":
		if not bool(s.get("ditandai", false)):
			g.append("barang B01 diambil sebelum kendaraan ditandai")
		if not set_j.has("J05"):
			g.append("barang B01 diambil tanpa J05")
	if str(b["modul"]) == "B02_soket" and not set_j.has("J04"):
		g.append("modul terpasang tanpa J04")
