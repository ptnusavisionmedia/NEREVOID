class_name NV2Denah
extends Control
## Denah sederhana tiga dek untuk peta pemain, digambar dari koordinat Nadir-A/B/C.svg (meter, +X timur, -Z utara).
## Hanya ruang yang sudah dilewati dan ruang tujuan yang tampil (tanpa membocorkan sisanya).
## Ruang berpagar (A00, A03s, B06, C05) hanya tampak setelah ruang tetangganya dilewati, dan tidak pernah ditandai sebagai jalur.

const Gaya = preload("res://scripts/ui/gaya_ui.gd")
const Cetak = preload("res://scripts/ui/denah_cetak.gd")
const Pintu = preload("res://scripts/ui/pintu_denah.gd")

# [kode, nama, x, z, lebar, dalam, dibatasi]
const DEKS := {
	"A": [["A00", "TRANSFER", -40.6, 8.0, 6.0, 8.0, true], ["A01", "DOK", -34.0, 6.0, 10.0, 12.0, false],
		["A02", "POS JAGA", -23.4, 8.0, 6.0, 8.0, false], ["A03a", "", -16.8, 13.5, 7.8, 3.0, false],
		["A03", "SIMPANG", -8.4, 12.0, 8.0, 10.0, false], ["A03s", "", 0.2, 16.0, 3.0, 3.0, true],
		["A03r", "LORONG DOK", -29.0, 18.6, 20.0, 3.0, false], ["A04", "KONTROL", -8.2, 1.4, 12.0, 10.0, false],
		["A05a", "KORIDOR TIMUR", 4.4, 4.0, 20.0, 3.0, false], ["A05", "", 12.0, 7.6, 4.0, 3.0, false],
		["A05b", "", 22.4, 7.6, 3.0, 9.0, false], ["AB", "TANGGA AB", 26.0, 10.0, 3.6, 8.4, false]],
	"B": [["AB", "TANGGA AB", 26.0, 10.0, 3.6, 8.4, false], ["B01", "BENGKEL", 9.4, 8.0, 16.0, 12.0, false],
		["B02", "DAYA", 0.8, 11.0, 8.0, 6.0, false], ["B03", "LABORATORIUM", -21.8, 6.0, 22.0, 16.0, false],
		["B04", "ARSIP", -21.8, -2.6, 8.0, 8.0, false], ["B05", "GUDANG", -32.4, -2.6, 10.0, 8.0, false],
		["B06", "SEL SUBJEK", -32.4, 15.0, 10.0, 8.0, true], ["BC", "TANGGA BC", -29.8, 6.0, 3.6, 8.4, false]],
	"C": [["BC", "TANGGA BC", -29.8, 6.0, 3.6, 8.4, false], ["C01", "RUANG POMPA", -25.6, 2.0, 22.0, 18.0, false],
		["C02", "DRAINASE", -3.0, 9.5, 16.0, 3.0, false], ["C03", "HANGGAR", 13.6, 2.0, 26.0, 20.0, false],
		["C04", "PELUNCURAN", 13.6, 22.6, 12.0, 10.0, false], ["C05", "AKSES", 32.0, -5.2, 6.0, 6.6, true]],
}
# ruang berpagar tampak bila salah satu tetangga ini sudah dilewati
const TETANGGA := {"A00": ["A01"], "A03s": ["A03"], "B06": ["B03"], "C05": ["C03"]}
const DEK_Y := {"A": 0.0, "B": -6.0, "C": -12.0}
const DEK_NAMA := {"A": "Dek A · Dok", "B": "Dek B · Bengkel dan lab", "C": "Dek C · Pompa dan hanggar"}

var deck: String = "A"
var visited: Dictionary = {}
var target: String = ""
var player_pos: Vector3 = Vector3.ZERO
var player_yaw: float = 0.0
var player_ada: bool = false
var font_skala: float = 1.0
var _t: float = 0.0

const X0 := -42.0
const X1 := 41.0
const Z0 := -7.0
const Z1 := 34.0


static func dek_dari_y(y: float) -> String:
	if y > -3.0:
		return "A"
	if y > -8.0:
		return "B"
	return "C"


static func ruang_di(deck_id: String, x: float, z: float) -> String:
	var kecil := ""
	for r in DEKS[deck_id]:
		var rr: Array = r
		if x >= float(rr[2]) and x <= float(rr[2]) + float(rr[4]) and z >= float(rr[3]) and z <= float(rr[3]) + float(rr[5]):
			if String(rr[0]) in ["AB", "BC"]:
				return String(rr[0])
			kecil = String(rr[0]) if kecil == "" else kecil
	return kecil


static func dek_ruang(kode: String) -> Array:
	var r: Array = []
	if K3Denah.sayap(kode) != "" and K3Denah.ada(K3Denah.sayap(kode), kode):
		return [K3Denah.sayap(kode)]
	for d in DEKS:
		for rr in DEKS[d]:
			if String((rr as Array)[0]) == kode:
				r.append(d)
	return r


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_t += delta
		queue_redraw()


func _tampak(kode: String, dibatasi: bool) -> bool:
	if visited.has(kode) or kode == target:
		return true
	if dibatasi:
		for n in TETANGGA.get(kode, []):
			if visited.has(n):
				return true
	return false


func _draw() -> void:
	if K3Denah.SAYAP.has(deck):
		_gambar_sayap()
		return
	var pemain := {}
	if player_ada and DEK_NAMA.has(deck) and dek_dari_y(player_pos.y) == deck:
		pemain = {"pos": player_pos, "yaw": player_yaw}
	var jumlah: int = Cetak.lukis(self, Rect2(Vector2.ZERO, size), DEKS[deck], Pintu.V2[deck], Rect2(X0, Z0, X1 - X0, Z1 - Z0), {
		"tampak": _tampak, "lewat": func(k: String) -> bool: return visited.has(k), "target": target, "waktu": _t,
		"skala": font_skala, "pemain": pemain})
	if jumlah == 0:
		draw_string(Gaya.fon(560), Vector2(size.x * 0.5 - 110.0, size.y * 0.5), "Belum ada ruang di dek ini.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Gaya.TINTA_PUDAR)


func _gambar_sayap() -> void:
	var pemain := {}
	if player_ada and K3Denah.sayap(K3Denah.ruang_di(player_pos - Vector3(0, 1.05, 0))) == deck:
		pemain = {"pos": player_pos, "yaw": player_yaw}
	var jumlah: int = Cetak.lukis(self, Rect2(Vector2.ZERO, size), K3Denah.SAYAP[deck], K3Denah.pintu[deck], K3Denah.BATAS[deck], {
		"tampak": _tampak, "lewat": func(k: String) -> bool: return visited.has(k), "target": target, "waktu": _t,
		"skala": font_skala, "pemain": pemain})
	if jumlah == 0:
		draw_string(Gaya.fon(560), Vector2(size.x * 0.5 - 110.0, size.y * 0.5), "Belum ada ruang di sayap ini.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Gaya.TINTA_PUDAR)
