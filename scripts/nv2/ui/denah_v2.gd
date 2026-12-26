class_name NV2Denah
extends Control
## Peta besar di Buku: bisa diperbesar (roda tetikus) dan digeser. Juga pemilik ukuran ruang dek lama (meter, +X timur, -Z utara).
## Semua ruang bernama dan selalu tampak; ruang yang belum didatangi redup.

const Gaya = preload("res://scripts/ui/gaya_ui.gd")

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
const DEK_Y := {"A": 0.0, "B": -6.0, "C": -12.0}
const DEK_NAMA := {"A": "Dek A · Dok", "B": "Dek B · Bengkel dan lab", "C": "Dek C · Pompa dan hanggar"}

const TINGGI_KET := 26.0

signal ubah

var deck: String = "A"                  # lantai yang tampil: A, B, C
var data: Callable                      # -> kamus isian PetaGambar.lukis (lewat, target, pemain, pintu, sisa, jalur)
var font_skala: float = 1.0
var zum: float = 0.0                    # 0 = seluruh lantai
var pusat := Vector2.INF
var _t: float = 0.0
var _seret := false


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
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_t += delta
		queue_redraw()


func area() -> Rect2:
	return Rect2(Vector2.ZERO, size - Vector2(0, TINGGI_KET))


func _penuh(b: Rect2) -> float:
	return minf(area().size.x / b.size.x, area().size.y / b.size.y)


func perbesar(k: float, di := Vector2.INF) -> void:
	var b := PetaGambar.batas(deck, _sayap())
	var s0 := skala()
	var c0 := pusat if pusat != Vector2.INF else b.get_center()
	var titik := (di if di != Vector2.INF else area().get_center()) - area().get_center()
	zum = clampf(s0 * k, _penuh(b), _penuh(b) * 4.0)
	pusat = _dalam(c0 + titik / s0 - titik / zum, b)


func skala() -> float:
	return maxf(zum, _penuh(PetaGambar.batas(deck, _sayap())))


func _dalam(p: Vector2, b: Rect2) -> Vector2:
	var sela := (b.size - area().size / skala()) * 0.5
	sela = Vector2(maxf(0.0, sela.x), maxf(0.0, sela.y))
	return p.clamp(b.get_center() - sela, b.get_center() + sela)


func _sayap() -> bool:
	return data.is_valid() and bool(data.call().get("sayap", false))


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if e.pressed:
				perbesar(1.2 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.2, e.position)
			accept_event()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			_seret = e.pressed
			accept_event()
	elif e is InputEventMouseMotion and _seret or e is InputEventScreenDrag:
		var b := PetaGambar.batas(deck, _sayap())
		pusat = _dalam((pusat if pusat != Vector2.INF else b.get_center()) - e.relative / skala(), b)
		accept_event()


func _draw() -> void:
	var o: Dictionary = data.call() if data.is_valid() else {}
	var b := PetaGambar.batas(deck, bool(o.get("sayap", false)))
	var c := pusat if pusat != Vector2.INF else b.get_center()
	o["skala"] = skala()
	o["pusat"] = _dalam(c, b)
	o["waktu"] = _t
	o["teks"] = font_skala
	if str(o.get("lantai", "")) != deck:
		o.erase("pemain")
	o["jalur"] = jalur_lantai(o.get("jalur3", PackedVector3Array()), deck)
	PetaGambar.lukis(self, area(), deck, o)
	draw_rect(area(), Color(PetaGambar.GARIS, 0.6), false, 2.0)
	var y := size.y - TINGGI_KET
	draw_rect(Rect2(0, y, size.x, TINGGI_KET), PetaGambar.DASAR.darkened(0.25))
	PetaGambar.keterangan(self, Vector2(12, y + TINGGI_KET * 0.5), 13 if size.x > 640.0 else 10)


## Bagian jalur yang berada di satu lantai; Vector2.INF memutus garis.
static func jalur_lantai(j: PackedVector3Array, lantai: String) -> PackedVector2Array:
	var a := PackedVector2Array()
	for p: Vector3 in j:
		a.append(Vector2(p.x, p.z) if PetaGambar.lantai_di(p.y) == lantai else Vector2.INF)
	return a
