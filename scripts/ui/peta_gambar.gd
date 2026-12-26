class_name PetaGambar
extends RefCounted
## Pelukis peta stasiun: satu gambar untuk peta besar di Buku dan peta kecil di layar.
## Tiga lantai. Sayap kampanye digabung ke lantai yang sama tingginya: Hunian = lantai A, Karantina = lantai B, Dek Mesin = lantai C.

const Gaya = preload("res://scripts/ui/gaya_ui.gd")
const Pintu = preload("res://scripts/ui/pintu_denah.gd")
const D := preload("res://scripts/nv3/data_k3.gd")

const LANTAI := ["A", "B", "C"]
const SAYAP_LANTAI := {"A": "H", "B": "R", "C": "M"}
const LANTAI_SAYAP := {"H": "A", "R": "B", "M": "C"}
const NAMA_LANTAI := {"A": "Lantai atas · Dek A", "B": "Lantai tengah · Dek B", "C": "Lantai bawah · Dek C"}
const NAMA_SAYAP := {"A": "Lantai atas · Dek A dan Sayap Hunian", "B": "Lantai tengah · Dek B dan Sayap Karantina", "C": "Lantai bawah · Dek C dan Dek Mesin"}
const NAMA_LAIN := {"A00": "Ruang Transfer", "A03s": "Ceruk Simpang", "B06": "Sel Subjek", "B06T": "Sel Subjek"}
const AMAN := ["H02", "R05", "M03"]
const TANGGA := ["AB", "BC"]

const DASAR := Color(0.035, 0.075, 0.10)
const KISI := Color(0.35, 0.62, 0.75, 0.07)
const BELUM := Color(0.075, 0.125, 0.155)
const LEWAT := Color(0.15, 0.27, 0.33)
const DISINI := Color(0.24, 0.44, 0.52)
const GARIS := Color(0.50, 0.70, 0.77)
const GARIS_BELUM := Color(0.30, 0.43, 0.49)
const TUJUAN := Color(1.0, 0.74, 0.26)
const HIJAU := Color(0.40, 0.95, 0.62)
const MERAH := Color(1.0, 0.36, 0.28)
const BIRU := Color(0.42, 0.80, 1.0)
const TEKS := Color(0.90, 0.96, 0.97)
const TEKS_BELUM := Color(0.55, 0.66, 0.70)

static var _ruang := {}


static func lantai_dari(kode: String) -> String:
	return str(LANTAI_SAYAP.get(kode, kode))


## Lantai sebuah posisi kaki.
static func lantai_di(y: float) -> String:
	return "A" if y > -3.0 else ("B" if y > -8.5 else "C")


static func lantai_ruang(kode: String) -> Array:
	var a: Array = []
	for l: String in LANTAI:
		if daftar(l, true).any(func(r: Array) -> bool: return r[0] == kode):
			a.append(l)
	return a


## [kode, nama, Rect2, dibatasi] semua ruang di satu lantai.
static func daftar(lantai: String, sayap: bool) -> Array:
	var kunci := lantai + str(sayap)
	if not _ruang.has(kunci):
		var a: Array = []
		for r: Array in NV2Denah.DEKS[lantai] + (K3Denah.SAYAP[SAYAP_LANTAI[lantai]] if sayap else []):
			a.append([r[0], nama(r[0]), Rect2(r[2], r[3], r[4], r[5]), r.size() > 6 and bool(r[6])])
		_ruang[kunci] = a
	return _ruang[kunci]


static func nama(kode: String) -> String:
	return "Tangga" if kode in TANGGA else str(NAMA_LAIN.get(kode, D.nama_ruang(kode)))


static func wilayah(kode: String) -> String:
	var w := K3Denah.sayap(kode)
	if w != "":
		return K3Denah.NAMA[w]
	return "" if kode == "" else ("Tangga" if kode in TANGGA else "Dek " + kode[0])


static func batas(lantai: String, sayap: bool) -> Rect2:
	var b := Rect2()
	for r: Array in daftar(lantai, sayap):
		b = r[2] if not b.has_area() else b.merge(r[2])
	return b.grow(1.6)


## [a, b, x, z, sumbu, lebar, pintu kampanye, mesin dek lama]
static func pintu(lantai: String, sayap: bool) -> Array:
	var a: Array = []
	for p: Array in Pintu.V2[lantai]:
		a.append(p + ["", D.PINTU_LAMA.get("%s_%s" % [p[0], p[1]], "")])
	if sayap:
		for p: Array in K3Denah.pintu[SAYAP_LANTAI[lantai]]:
			a.append(p + [""])
	return a


## o: pusat (Vector2 meter), skala (px per meter), lewat {kode:true}, disini, target, waktu, teks (skala huruf), sayap (bool),
##    buka (Callable pintu -> bool), sisa {kode: jumlah barang}, jalur [Vector3], pemain {pos, yaw}, kecil (bool)
static func lukis(ci: CanvasItem, area: Rect2, lantai: String, o: Dictionary) -> void:
	var s: float = o["skala"]
	var pusat: Vector2 = o["pusat"]
	var kecil: bool = o.get("kecil", false)
	var P := func(p: Vector2) -> Vector2: return area.get_center() + (p - pusat) * s
	var fs: int = clampi(int(round((11.0 if kecil else 13.0) * float(o.get("teks", 1.0)))), 9, 26)
	ci.draw_rect(area, DASAR)
	var g := 5.0
	var k0: Vector2 = pusat - area.size * 0.5 / s
	var x := ceilf(k0.x / g) * g
	while x < k0.x + area.size.x / s:
		ci.draw_line(P.call(Vector2(x, k0.y)), P.call(Vector2(x, k0.y + area.size.y / s)), KISI, 1.0)
		x += g
	x = ceilf(k0.y / g) * g
	while x < k0.y + area.size.y / s:
		ci.draw_line(P.call(Vector2(k0.x, x)), P.call(Vector2(k0.x + area.size.x / s, x)), KISI, 1.0)
		x += g
	var lewat: Dictionary = o.get("lewat", {})
	var target: String = o.get("target", "")
	var denyut := 0.5 + 0.5 * sin(float(o.get("waktu", 0.0)) * 3.4)
	var ruang := daftar(lantai, bool(o.get("sayap", false)))
	var tb := clampf(s * 0.22, 1.5, 4.0)
	for r: Array in ruang:
		var rc := Rect2(P.call((r[2] as Rect2).position), (r[2] as Rect2).size * s)
		if not rc.intersects(area):
			continue
		var isi := DISINI if r[0] == o.get("disini", "") else (LEWAT if lewat.has(r[0]) else BELUM)
		if r[0] == target:
			isi = isi.lerp(TUJUAN, 0.20 + 0.16 * denyut)
		ci.draw_rect(rc, isi)
		if r[0] in TANGGA:
			var n := int(rc.size.y / maxf(5.0, s * 0.7))
			for i in range(1, n):
				var y := rc.position.y + rc.size.y * i / n
				ci.draw_line(Vector2(rc.position.x + 3, y), Vector2(rc.end.x - 3, y), Color(GARIS, 0.35), 1.0)
		if r[3]:
			var k := 0.0
			while k < rc.size.x + rc.size.y:
				ci.draw_line(rc.position + Vector2(minf(k, rc.size.x), maxf(0.0, k - rc.size.x)), rc.position + Vector2(maxf(0.0, k - rc.size.y), minf(k, rc.size.y)), Color(MERAH, 0.28), 1.0)
				k += 8.0
	for r: Array in ruang:
		var rc := Rect2(P.call((r[2] as Rect2).position), (r[2] as Rect2).size * s)
		if rc.intersects(area):
			ci.draw_rect(rc, TUJUAN if r[0] == target else (GARIS if lewat.has(r[0]) or r[0] == o.get("disini", "") else GARIS_BELUM), false, tb * (1.5 if r[0] == target else 1.0))
	var buka: Callable = o.get("buka", Callable())
	for p: Array in pintu(lantai, bool(o.get("sayap", false))):
		var c: Vector2 = P.call(Vector2(p[2], p[3]))
		if not area.grow(8.0).has_point(c):
			continue
		var l := maxf(4.0, float(p[5]) * s * 0.5)
		var t := maxf(2.5, s * 0.34)
		var u := Vector2(l, t) if p[4] == "x" else Vector2(t, l)
		var bisa: bool = not buka.is_valid() or bool(buka.call(p))
		ci.draw_rect(Rect2(c - u - Vector2.ONE, (u + Vector2.ONE) * 2.0), DASAR)
		ci.draw_rect(Rect2(c - u, u * 2.0), HIJAU if bisa else MERAH)
	var jalur: PackedVector2Array = o.get("jalur", PackedVector2Array())
	for i in range(1, jalur.size()):
		if jalur[i - 1] != Vector2.INF and jalur[i] != Vector2.INF:
			ci.draw_dashed_line(P.call(jalur[i - 1]), P.call(jalur[i]), Color(TUJUAN, 0.95), 2.5, 7.0)
	var sisa: Dictionary = o.get("sisa", {})
	for r: Array in ruang:
		var rc := Rect2(P.call((r[2] as Rect2).position), (r[2] as Rect2).size * s)
		if rc.intersects(area):
			_label(ci, area, rc, r, fs, lewat.has(r[0]) or r[0] == target, kecil, o)
			if int(sisa.get(r[0], 0)) > 0 and (lewat.has(r[0]) or r[0] == o.get("disini", "")):
				var pt := rc.end - Vector2(8, 8)
				ci.draw_colored_polygon(PackedVector2Array([pt + Vector2(0, -5), pt + Vector2(5, 0), pt + Vector2(0, 5), pt + Vector2(-5, 0)]), TUJUAN)
	var pm: Dictionary = o.get("pemain", {})
	if not pm.is_empty():
		pemain(ci, P.call(Vector2(pm["pos"].x, pm["pos"].z)), float(pm["yaw"]), 1.0 if not kecil else 0.85)


static func pemain(ci: CanvasItem, c: Vector2, yaw: float, besar: float) -> void:
	var m := Vector2(-sin(yaw), -cos(yaw)) * besar
	var n := Vector2(-m.y, m.x)
	ci.draw_colored_polygon(PackedVector2Array([c, c + m * 30.0 + n * 15.0, c + m * 30.0 - n * 15.0]), Color(BIRU, 0.16))
	ci.draw_circle(c, 10.0 * besar, Color(0.01, 0.04, 0.06, 0.9))
	ci.draw_arc(c, 10.0 * besar, 0, TAU, 28, BIRU, 1.8, true)
	ci.draw_colored_polygon(PackedVector2Array([c + m * 8.0, c - m * 5.5 + n * 5.5, c - m * 2.0, c - m * 5.5 - n * 5.5]), Color.WHITE)


## Nama ruang dipecah menjadi beberapa baris supaya muat; lorong sempit ditulis tegak.
static func _label(ci: CanvasItem, area: Rect2, rc: Rect2, r: Array, fs0: int, terang: bool, kecil: bool, o: Dictionary) -> void:
	var f := Gaya.fon(650)
	var warna := TUJUAN if r[0] == o.get("target", "") else (TEKS if terang else TEKS_BELUM)
	var ikon := "aman" if r[0] in AMAN else ("lift" if str(r[0]).begins_with("LF") else ("kapal" if r[0] == "C04" else ""))
	if ikon != "" and (kecil or rc.size.x < 46.0):
		_ikon(ci, ikon, rc.get_center(), clampf(rc.size.x * 0.28, 5.0, 9.0), warna)
		return
	var teks: String = r[1]
	var tegak := rc.size.x < 44.0 and rc.size.y > rc.size.x * 1.8
	var l := (rc.size.y if tegak else rc.size.x) - 8.0
	var t := (rc.size.x if tegak else rc.size.y) - 4.0 - (18.0 if ikon != "" else 0.0)
	for fs in range(fs0, 7, -1):
		var baris: Array = []
		var cukup := true
		for kata: String in teks.split(" "):
			var gab: String = kata if baris.is_empty() else baris[-1] + " " + kata
			if baris.is_empty() or f.get_string_size(gab, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > l:
				baris.append(kata)
			else:
				baris[-1] = gab
			cukup = cukup and f.get_string_size(baris[-1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= l
		var tb := fs * 1.18
		if not cukup or tb * baris.size() > t:
			continue
		var c := rc.get_center() + Vector2(0, 9.0 if ikon != "" and not tegak else 0.0)
		if kecil and not area.grow(-6.0).has_point(c):
			return
		if ikon != "":
			_ikon(ci, ikon, c - Vector2(0, tb * baris.size() * 0.5 + 9.0), 7.0, warna)
		ci.draw_set_transform(c, -PI / 2.0 if tegak else 0.0)
		for i in baris.size():
			var w: float = f.get_string_size(baris[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var p := Vector2(-w * 0.5, (i - baris.size() * 0.5) * tb + fs * 0.95)
			ci.draw_string_outline(f, p, baris[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(DASAR, 0.85))
			ci.draw_string(f, p, baris[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, warna)
		ci.draw_set_transform(Vector2.ZERO)
		return
	if ikon != "":
		_ikon(ci, ikon, rc.get_center(), 9.0, warna)


static func _ikon(ci: CanvasItem, jenis: String, c: Vector2, r: float, w: Color) -> void:
	match jenis:
		"aman":                                                # perisai hijau
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.85, -r * 0.6), c + Vector2(r * 0.75, r * 0.3), c + Vector2(0, r), c + Vector2(-r * 0.75, r * 0.3), c + Vector2(-r * 0.85, -r * 0.6)]), HIJAU)
		"lift":                                                # dua panah naik turun
			for a: float in [-1.0, 1.0]:
				var q := c + Vector2(a * r * 0.55, 0)
				ci.draw_colored_polygon(PackedVector2Array([q + Vector2(0, a * r), q + Vector2(r * 0.5, -a * r * 0.1), q + Vector2(-r * 0.5, -a * r * 0.1)]), w)
				ci.draw_line(q, q - Vector2(0, a * r), w, maxf(1.5, r * 0.25))
		"kapal":
			var b := PackedVector2Array()
			for i in 20:
				b.append(c + Vector2(cos(TAU * i / 20.0) * r * 1.5, sin(TAU * i / 20.0) * r * 0.62))
			ci.draw_colored_polygon(b, HIJAU)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.3, -r * 1.1), Vector2(r * 0.6, r * 0.7)), HIJAU)


## Keterangan lambang; mengembalikan lebar yang terpakai.
static func keterangan(ci: CanvasItem, p: Vector2, fs: int) -> void:
	var f := Gaya.fon(560)
	for x: Array in [["buka", "Terbuka"], ["kunci", "Terkunci"], ["barang", "Ada barang"], ["aman", "Ruang aman"], ["lift", "Lift"], ["target", "Tujuan"]]:
		var c := p + Vector2(7, 0)
		match str(x[0]):
			"buka": ci.draw_rect(Rect2(c - Vector2(7, 3), Vector2(14, 6)), HIJAU)
			"kunci": ci.draw_rect(Rect2(c - Vector2(7, 3), Vector2(14, 6)), MERAH)
			"barang": ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(6, 0), c + Vector2(0, 6), c + Vector2(-6, 0)]), TUJUAN)
			"target": ci.draw_rect(Rect2(c - Vector2(6, 6), Vector2(12, 12)), TUJUAN, false, 2.5)
			_: _ikon(ci, x[0], c, 7.0, TEKS)
		ci.draw_string(f, p + Vector2(19, fs * 0.36), x[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, TEKS)
		p.x += 19.0 + f.get_string_size(x[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 16.0
