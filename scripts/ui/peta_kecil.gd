class_name PetaKecil
extends Control
## Peta kecil di pojok kanan atas: nama ruang tempat pemain berdiri, ruang di sekitarnya, dan arah ruang tujuan.

const Gaya = preload("res://scripts/ui/gaya_ui.gd")
const KEPALA := 44.0
const SKALA := 6.6

var data: Callable
var teks := 1.0
var _tik := 0.0
var _t := 0.0
var _ruang := ""
var _baru := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _process(dt: float) -> void:
	_t += dt
	_baru = maxf(0.0, _baru - dt)
	_tik -= dt
	if _tik <= 0.0 and is_visible_in_tree():
		_tik = 0.05
		queue_redraw()


func _draw() -> void:
	if not data.is_valid():
		return
	var o: Dictionary = data.call()
	if not o.has("pemain"):
		return
	var area := Rect2(0, KEPALA, size.x, size.y - KEPALA)
	var lantai: String = o["lantai"]
	var pos: Vector3 = o["pemain"]["pos"]
	var disini: String = o["disini"]
	if disini != _ruang and disini != "":
		_ruang = disini
		_baru = 1.6
	o["skala"] = SKALA
	o["pusat"] = Vector2(pos.x, pos.z)
	o["waktu"] = _t
	o["kecil"] = true
	o["teks"] = 1.0
	o["jalur"] = NV2Denah.jalur_lantai(o.get("jalur3", PackedVector3Array()), lantai)
	PetaGambar.lukis(self, area, lantai, o)
	_tujuan(area, lantai, o)
	draw_rect(Rect2(0, 0, size.x, KEPALA), PetaGambar.DASAR.darkened(0.3))
	if _baru > 0.0:                                       # kilap sebentar saat masuk ruang lain
		draw_rect(Rect2(0, 0, size.x, KEPALA), Color(PetaGambar.BIRU, 0.28 * minf(1.0, _baru)))
	var nama := PetaGambar.nama(_ruang).to_upper()
	var f := Gaya.fon(800)
	var fs := int(17 * minf(teks, 1.25))
	while fs > 9 and f.get_string_size(nama, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 20.0:
		fs -= 1
	draw_string(f, Vector2(10, 21), nama, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, PetaGambar.TEKS)
	draw_string(Gaya.fon(560), Vector2(10, 37), PetaGambar.wilayah(_ruang), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, PetaGambar.GARIS)
	draw_rect(Rect2(Vector2.ZERO, size), Color(PetaGambar.GARIS, 0.55), false, 2.0)
	draw_line(Vector2(0, KEPALA), Vector2(size.x, KEPALA), Color(PetaGambar.GARIS, 0.55), 1.0)


## Panah di tepi bila ruang tujuan di luar bingkai; tulisan lantai bila tujuannya di lantai lain.
func _tujuan(area: Rect2, lantai: String, o: Dictionary) -> void:
	var target: String = o.get("target", "")
	if target == "":
		return
	var di := PetaGambar.lantai_ruang(target)
	if di.is_empty():
		return
	if not lantai in di:
		var naik: bool = str(di[0]) < lantai
		var teks_ := "Tujuan di " + str(PetaGambar.NAMA_LANTAI[di[0]]).split(" · ")[0].to_lower()
		var f := Gaya.fon(650)
		draw_rect(Rect2(0, area.end.y - 24, area.size.x, 24), Color(0.02, 0.05, 0.07, 0.86))
		var c := Vector2(14, area.end.y - 12)
		var a := -1.0 if naik else 1.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, 6 * a), c + Vector2(6, -5 * a), c + Vector2(-6, -5 * a)]), PetaGambar.TUJUAN)
		draw_string(f, Vector2(26, area.end.y - 7), teks_, HORIZONTAL_ALIGNMENT_LEFT, area.size.x - 30, 13, PetaGambar.TUJUAN)
		return
	for r: Array in PetaGambar.daftar(lantai, true):
		if r[0] == target:
			var rc: Rect2 = r[2]
			var v := (rc.get_center() - (o["pusat"] as Vector2)) * SKALA
			var tepi := area.size * 0.5 - Vector2(13, 13)
			var dekat := Rect2((rc.position - (o["pusat"] as Vector2)) * SKALA, rc.size * SKALA)
			if dekat.intersects(Rect2(-tepi, tepi * 2.0)):
				return
			var k := minf(tepi.x / maxf(0.01, absf(v.x)), tepi.y / maxf(0.01, absf(v.y)))
			var p := area.get_center() + v * k
			var m := v.normalized()
			var n := Vector2(-m.y, m.x)
			draw_colored_polygon(PackedVector2Array([p + m * 9.0, p - m * 6.0 + n * 7.5, p - m * 6.0 - n * 7.5]), PetaGambar.TUJUAN)
			return
