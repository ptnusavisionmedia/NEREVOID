class_name NV2FakeSession
extends Node
## Sesi tiruan untuk menguji antarmuka V2 terhadap KONTRAK §5 (tanpa dunia, tanpa pekerja CORE).
## Memakai data nyata dari res://data/nv2/*.json. Bukan bagian permainan.

signal tujuan_berubah(t: Dictionary)
signal jurnal_bertambah(id: String)
signal toast(teks: String, jenis: String)
signal takarir(teks: String, sumber: Vector3, jenis: String)
signal cp_tersimpan(cp: String)
signal kondisi_berubah(k: int)
signal barang_berubah(nama: String, lokasi: String)
signal mesin_berubah(id: String, keadaan: String)
signal hp_berubah(hp: float)
signal mati()
signal akhir(id: String)
signal simpan_gagal(pesan: String)

var mode: int = 1
var kondisi: int = 0
var hp: float = 100.0
var hp_max: float = 100.0
var peluru: int = 6
var perban: int = 1
var cp: String = "CP0"
var revisi: int = 0
var tujuan_id: String = "T01"

var ruang_dilewati: Array = ["A01", "A02"]
var log_aksi: Array = []
var simpan_akan_gagal: bool = false
var simpan_dipanggil: int = 0
var bantuan_tingkat: int = 0
var akhir_terjadi: String = ""

var _tujuan_db: Array = []
var _jurnal_db: Array = []
var _jurnal_ids: Array = []
var _dibaca: Dictionary = {}
var _mesin: Dictionary = {"AIR_C01": "3", "UAP_C01": "off", "REL_C03": "awal", "SEGEL_C02": "tertutup", "K2": "siap"}
var _barang: Dictionary = {"koper": "B04"}


func _init() -> void:
	add_to_group("nv2_session")
	_tujuan_db = _baca("res://data/nv2/tujuan_nv2.json", "tujuan")
	_jurnal_db = _baca("res://data/nv2/jurnal_nv2.json", "entri")
	_jurnal_ids = ["J01"]


static func _baca(path: String, kunci: String) -> Array:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return []
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		return (d as Dictionary).get(kunci, [])
	return []


func entri(id: String) -> Dictionary:
	for e in _jurnal_db:
		if String((e as Dictionary).get("id", "")) == id:
			return e
	return {}


func _cari_tujuan(id: String) -> Dictionary:
	for t in _tujuan_db:
		if String((t as Dictionary).get("id", "")) == id:
			return t
	return {}


# ---------------------------------------------------------------- kontrak
func baru(m: int, slot: int = 0) -> bool:
	log_aksi.append({"aksi": "baru", "mode": m, "slot": slot})
	mode = m
	kondisi = 0
	hp = hp_max
	_jurnal_ids = ["J01"]
	_dibaca.clear()
	akhir_terjadi = ""
	bantuan_tingkat = 0
	pilih_tujuan("T01")
	return true


func muat(slot: int = 0) -> Dictionary:
	log_aksi.append({"aksi": "muat", "slot": slot})
	akhir_terjadi = ""
	return {"ok": true, "pesan": ""}


func simpan(cp_baru: String = "") -> bool:
	simpan_dipanggil += 1
	if simpan_akan_gagal:
		simpan_gagal.emit("Progres belum tersimpan. Coba lagi sebelum keluar.")
		return false
	if cp_baru != "":
		cp = cp_baru
	revisi += 1
	cp_tersimpan.emit(cp)
	return true


func minta_interaksi(titik_id: String, aksi: String = "", _ctx: Dictionary = {}) -> Dictionary:
	log_aksi.append({"aksi": "interaksi", "titik": titik_id, "sub": aksi})
	if titik_id == "C04_LUNCUR" and aksi == "konfirmasi":
		return _akhir("E01")
	if titik_id == "C04_DARURAT" and (aksi == "konfirmasi" or aksi == "luncurkan_tanpa_pengikat"):
		return _akhir("E02")
	return {"ok": true, "alasan": "", "umpan": "", "pilihan": []}


func _akhir(id: String) -> Dictionary:
	if akhir_terjadi != "":
		return {"ok": false, "alasan": "akhir sudah terjadi", "umpan": "", "pilihan": []}
	akhir_terjadi = id
	akhir.emit(id)
	return {"ok": true, "alasan": "", "umpan": "", "pilihan": []}


func tujuan() -> Dictionary:
	var t: Dictionary = _cari_tujuan(tujuan_id).duplicate()
	t["kode_ruang"] = t.get("ruang", "")
	t["patokan"] = (t.get("bantuan", ["", "", ""]) as Array)[1] if t.has("bantuan") else ""
	t["proses"] = ""
	return t


func minta_bantuan() -> String:
	bantuan_tingkat = mini(bantuan_tingkat + 1, 3)
	var b: Array = _cari_tujuan(tujuan_id).get("bantuan", [])
	return String(b[bantuan_tingkat - 1]) if b.size() >= bantuan_tingkat else ""


func jurnal() -> Array:
	var r: Array = []
	for id in _jurnal_ids:
		var e: Dictionary = entri(String(id)).duplicate()
		e["dibaca"] = bool(_dibaca.get(id, false))
		r.append(e)
	return r


func jurnal_dibaca(id: String) -> void:
	_dibaca[id] = true


func sudah_punya(barang: String) -> bool:
	return _barang.has(barang)


func lokasi_barang(nama: String) -> String:
	return String(_barang.get(nama, ""))


func keadaan_mesin(id: String) -> String:
	return String(_mesin.get(id, ""))


func set_mesin(id: String, keadaan: String) -> void:
	_mesin[id] = keadaan
	mesin_berubah.emit(id, keadaan)


func terima_kerusakan(jumlah: float, sumber: String) -> void:
	hp = maxf(0.0, hp - jumlah)
	hp_berubah.emit(hp)
	if hp <= 0.0:
		mati.emit()


func ancaman_diizinkan(_id_slot: String) -> bool:
	return true


func catat(aksi: String, rinci: Dictionary) -> void:
	log_aksi.append({"aksi": aksi, "rinci": rinci})


# ---------------------------------------------------------------- pembantu uji
func pilih_tujuan(id: String) -> void:
	tujuan_id = id
	bantuan_tingkat = 0
	var t: Dictionary = tujuan()
	tujuan_berubah.emit(t)


func buka_jurnal(id: String) -> void:
	if not _jurnal_ids.has(id):
		_jurnal_ids.append(id)
		jurnal_bertambah.emit(id)


func tembak_semua_sinyal() -> void:
	pilih_tujuan("T20")
	buka_jurnal("J12")
	toast.emit("Kunci pas diambil", "info")
	takarir.emit("Dua ketukan di balik dinding", Vector3(-10, 0, 0), "bunyi")
	takarir.emit("Air tersibak di jalur tangki", Vector3(0, 0, -10), "bahaya")
	cp_tersimpan.emit("CP1")
	kondisi_berubah.emit(1)
	barang_berubah.emit("roda", "dibawa")
	mesin_berubah.emit("K2", "menuju")
	hp_berubah.emit(hp)
