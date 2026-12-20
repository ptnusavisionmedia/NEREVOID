class_name NV2Denah
extends Control
## Denah sederhana tiga dek untuk peta pemain, digambar dari koordinat Nadir-A/B/C.svg (meter, +X timur, -Z utara).
## Hanya ruang yang sudah dilewati dan ruang tujuan yang tampil (tanpa membocorkan sisanya).
## Ruang berpagar (A00, A03s, B06, C05) hanya tampak setelah ruang tetangganya dilewati, dan tidak pernah ditandai sebagai jalur.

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


func _peta(p: Vector2, rect: Rect2, s: float) -> Vector2:
	return rect.position + Vector2((p.x - X0) * s, (p.y - Z0) * s)


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var s: float = minf(size.x / (X1 - X0), size.y / (Z1 - Z0))
	var rect := Rect2((size - Vector2(X1 - X0, Z1 - Z0) * s) * 0.5, Vector2(X1 - X0, Z1 - Z0) * s)
	draw_rect(rect, Color(0.04, 0.09, 0.13, 0.9))
	# garis kisi tiap 10 m
	var gx: float = ceilf(X0 / 10.0) * 10.0
	while gx <= X1:
		draw_line(_peta(Vector2(gx, Z0), rect, s), _peta(Vector2(gx, Z1), rect, s), Color(0.58, 0.76, 0.84, 0.10), 1.0)
		gx += 10.0
	var gz: float = ceilf(Z0 / 10.0) * 10.0
	while gz <= Z1:
		draw_line(_peta(Vector2(X0, gz), rect, s), _peta(Vector2(X1, gz), rect, s), Color(0.58, 0.76, 0.84, 0.10), 1.0)
		gz += 10.0
	var fs: int = clampi(int(round(13.0 * font_skala)), 10, 30)
	var jumlah := 0
	for r in DEKS[deck]:
		var rr: Array = r
		var kode: String = rr[0]
		var dibatasi: bool = bool(rr[6])
		if not _tampak(kode, dibatasi):
			continue
		var lewat: bool = visited.has(kode)
		var a: Vector2 = _peta(Vector2(float(rr[2]), float(rr[3])), rect, s)
		var rc := Rect2(a, Vector2(float(rr[4]), float(rr[5])) * s)
		var isi := Color(0.08, 0.19, 0.27, 0.95) if lewat else Color(0.08, 0.12, 0.16, 0.7)
		var garis := Color(0.57, 0.85, 0.98) if lewat else Color(0.45, 0.55, 0.6)
		if dibatasi:
			isi = Color(0.19, 0.16, 0.2, 0.95)
			garis = Color(1.0, 0.6, 0.46)
		draw_rect(rc, isi)
		draw_rect(rc, garis, false, 2.0)
		if dibatasi:
			var k := 0.0
			while k < rc.size.x + rc.size.y:
				var p1 := rc.position + Vector2(minf(k, rc.size.x), maxf(0.0, k - rc.size.x))
				var p2 := rc.position + Vector2(maxf(0.0, k - rc.size.y), minf(k, rc.size.y))
				draw_line(p1, p2, Color(1.0, 0.6, 0.46, 0.35), 1.0)
				k += 9.0
		if kode == target:
			var pulse: float = 0.5 + 0.5 * sin(_t * 4.0)
			draw_rect(rc.grow(3.0 + pulse * 2.0), Color(1.0, 0.8, 0.3, 0.55 + 0.4 * pulse), false, 3.0)
			# pola putus-putus agar tetap terbaca tanpa warna
			draw_rect(rc.grow(7.0), Color(1.0, 0.8, 0.3, 0.5), false, 1.0)
		var label: String = kode
		if not lewat and kode == target:
			label = kode + " ?"
		var ls: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var nama: String = rr[1]
		var besar: bool = rc.size.x > ls.x + 12.0 and rc.size.y > ls.y * 2.4
		var lp: Vector2
		if besar:
			lp = rc.position + Vector2(6.0, ls.y + 2.0)       # kode di pojok kiri atas agar tidak tertimpa penanda pemain
		elif rc.size.x >= ls.x + 4.0:
			lp = rc.position + rc.size * 0.5 + Vector2(-ls.x * 0.5, ls.y * 0.3)
		else:
			lp = rc.position + Vector2(rc.size.x + 3.0, ls.y * 0.8)
		draw_string(font, lp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.94, 0.98, 1.0))
		if lewat and nama != "" and besar and rc.size.y > ls.y * 3.6 and font.get_string_size(nama, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2).x < rc.size.x - 8.0:
			draw_string(font, lp + Vector2(0.0, ls.y + 1.0), nama, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2, Color(0.77, 0.85, 0.87))
		jumlah += 1
	# penanda utara
	draw_string(font, rect.position + Vector2(rect.size.x - 24.0, 18.0), "U ↑", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.57, 0.85, 0.98))
	# pemain
	if player_ada and DEK_NAMA.has(deck) and dek_dari_y(player_pos.y) == deck:
		var pp: Vector2 = _peta(Vector2(player_pos.x, player_pos.z), rect, s)
		var fwd := Vector2(-sin(player_yaw), -cos(player_yaw))
		draw_circle(pp, 6.0, Color(0.5, 1.0, 0.85))
		draw_line(pp, pp + fwd * 16.0, Color(0.5, 1.0, 0.85), 3.0)
		draw_circle(pp + fwd * 16.0, 3.0, Color(0.5, 1.0, 0.85))
		draw_string(font, pp + Vector2(9.0, -8.0), "Kamu", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.5, 1.0, 0.85))
	if jumlah == 0:
		draw_string(font, rect.position + Vector2(12.0, 28.0), "Belum ada ruang di dek ini.", HORIZONTAL_ALIGNMENT_LEFT, -1, fs + 2, Color(0.77, 0.85, 0.87))
