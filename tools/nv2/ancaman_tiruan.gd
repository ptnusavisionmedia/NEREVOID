extends Node
## Ancaman tiruan untuk uji penghubung WORLD (bukan bagian permainan).

signal k2_berubah(nama: String, fase: String, sisa: float)
signal slot_berubah(id: String, status: String, alasan: String)

var diminta: Array = []
var hasil_c03: Dictionary = {"ok": true, "terpicu": true, "alasan": "menuju"}


func umpan_c03(sisi: String) -> Dictionary:
	diminta.append(sisi)
	return hasil_c03


func umpan_b03() -> Dictionary:
	return {"ok": true}


func tarik_penjaga_c03() -> void:
	pass


func ekspor_status() -> Dictionary:
	return {"versi": 1}
