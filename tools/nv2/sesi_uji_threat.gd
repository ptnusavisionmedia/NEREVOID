extends Node
## Sesi tiruan khusus uji ancaman (duck-typed menurut KONTRAK §5). Tidak bergantung pada session.gd milik CORE.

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
var cp: String = "CP0"
var revisi: int = 0
var tolak_ancaman: Array = []
var log_aksi: Array = []
var toasts: Array = []
var takarirs: Array = []
var mesin: Dictionary = {}
var mesin_log: Array = []
var kerusakan: Array = []


func _init() -> void:
	add_to_group("nv2_session")
	toast.connect(func(t: String, j: String) -> void: toasts.append({"teks": t, "jenis": j}))
	takarir.connect(func(t: String, s: Vector3, j: String) -> void: takarirs.append({"teks": t, "pos": s, "jenis": j}))


func terima_kerusakan(jumlah: float, sumber: String) -> void:
	kerusakan.append({"jumlah": jumlah, "sumber": sumber})
	hp = maxf(0.0, hp - jumlah)
	hp_berubah.emit(hp)
	if hp <= 0.0:
		mati.emit()


func ancaman_diizinkan(id_slot: String) -> bool:
	return not tolak_ancaman.has(id_slot)


func catat(aksi: String, rinci: Dictionary) -> void:
	log_aksi.append({"aksi": aksi, "rinci": rinci})


func set_mesin(id: String, keadaan: String) -> void:
	mesin[id] = keadaan
	mesin_log.append([id, keadaan])
	mesin_berubah.emit(id, keadaan)


func keadaan_mesin(id: String) -> String:
	return str(mesin.get(id, ""))


func ada_toast(teks: String) -> bool:
	for t in toasts:
		if t.teks == teks:
			return true
	return false
