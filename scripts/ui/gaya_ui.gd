extends RefCounted
## Gaya antarmuka bersama V1 dan V2: panel baja, jilid arsip, kertas, tombol logam, dan gelang sentuh.
## Tekstur dibuat oleh tools/ui_hd/tekstur_ui.py. Dipakai lewat preload, tanpa autoload.

const D := "res://assets/ui/"
const TINTA := Color(0.12, 0.115, 0.10)
const TINTA_PUDAR := Color(0.33, 0.30, 0.25)
const TINTA_BIRU := Color(0.09, 0.20, 0.42)
const TINTA_MERAH := Color(0.60, 0.11, 0.07)
const TINTA_COKELAT := Color(0.46, 0.23, 0.05)
const TINTA_HIJAU := Color(0.06, 0.30, 0.20)
const GADING := Color(0.93, 0.94, 0.90)
const KUNING := Color(0.98, 0.76, 0.32)

static var _simpan := {}


static func tek(nama: String) -> Texture2D:
	if not _simpan.has(nama):
		_simpan[nama] = load(D + nama + (".jpg" if nama == "latar" else ".png"))
	return _simpan[nama]


## tebal: 400 biasa, 600 judul kecil, 800 judul
static func fon(tebal := 450) -> Font:
	var k := "fon%d" % tebal
	if not _simpan.has(k):
		var f := FontVariation.new()
		f.base_font = load(D + "Inter.ttf")
		var ts := TextServerManager.get_primary_interface()
		f.variation_opentype = {ts.name_to_tag("wght"): tebal, ts.name_to_tag("opsz"): 28 if tebal >= 700 else 16}
		_simpan[k] = f
	return _simpan[k]


static func fon_ketik() -> Font:
	if not _simpan.has("ketik"):
		_simpan["ketik"] = load(D + "DejaVuSansMono.ttf")
	return _simpan["ketik"]


## kotak 9 petak: tepi = lebar bingkai tekstur, isi = jarak isi [kiri, atas, kanan, bawah]
static func kotak(nama: String, tepi: float, isi: Array, ubin := false) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tek(nama)
	s.set_texture_margin_all(tepi)
	s.content_margin_left = isi[0]
	s.content_margin_top = isi[1]
	s.content_margin_right = isi[2]
	s.content_margin_bottom = isi[3]
	if ubin:
		s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return s


static func panel(rapat := false) -> StyleBoxTexture:
	return kotak("panel", 26 if not rapat else 24, [32, 10, 32, 10] if rapat else [30, 20, 30, 20], true)


static func hud(x := 14.0, y := 9.0) -> StyleBoxTexture:
	return kotak("hud", 9, [x, y, x, y], true)


static func kertas(rapat := false) -> StyleBoxTexture:
	return kotak("kertas", 40, [16, 12, 14, 12] if rapat else [34, 24, 28, 24])


static func lembar(rapat := false) -> StyleBoxTexture:
	return kotak("lembar", 32, [14, 12, 14, 12] if rapat else [30, 24, 30, 24])


static func jilid(rapat := false) -> StyleBoxTexture:
	return kotak("jilid", 24, [17, 7, 17, 11] if rapat else [22, 16, 22, 20], true)


static func pita() -> StyleBoxTexture:
	var s := kotak("pita", 0, [22, 4, 22, 5])
	s.texture_margin_left = 60
	s.texture_margin_right = 60
	s.texture_margin_top = 8
	s.texture_margin_bottom = 8
	return s


static func _tombol(t: Theme, jenis: String, dasar: Dictionary, warna: Dictionary, isi: Array, tepi := 12.0) -> void:
	for k: String in dasar:
		t.set_stylebox(k, jenis, kotak(dasar[k], tepi, isi) if dasar[k] != "" else StyleBoxEmpty.new())
	for k: String in warna:
		t.set_color(k, jenis, warna[k])
	t.set_constant("outline_size", jenis, 0)


## mengisi tema: kontrol biasa = logam; variasi "Cetak" = tombol tercetak di kertas; "Bahaya" = tindakan yang tak bisa dibatalkan
static func isi_tema(t: Theme) -> Theme:
	t.default_font = fon()
	t.set_font("bold_font", "RichTextLabel", fon(700))
	var logam := {"normal": "tombol", "hover": "tombol_sorot", "pressed": "tombol_tekan", "hover_pressed": "tombol_tekan", "disabled": "tombol_mati"}
	var terang := {"font_color": GADING, "font_hover_color": Color.WHITE, "font_pressed_color": KUNING, "font_hover_pressed_color": KUNING,
		"font_focus_color": Color.WHITE, "font_disabled_color": Color(0.62, 0.66, 0.67)}
	for j in ["Button", "OptionButton"]:
		_tombol(t, j, logam, terang, [18, 7, 18, 8])
		t.set_font("font", j, fon(560))
		t.set_stylebox("focus", j, _fokus())
	t.set_icon("arrow", "OptionButton", _panah())
	t.set_constant("arrow_margin", "OptionButton", 16)
	_tombol(t, "CheckButton", {"normal": "cekung", "hover": "cekung", "pressed": "cekung", "hover_pressed": "cekung", "disabled": "cekung"}, terang, [16, 5, 12, 5])
	t.set_color("font_pressed_color", "CheckButton", GADING)
	t.set_color("font_hover_pressed_color", "CheckButton", Color.WHITE)
	t.set_stylebox("focus", "CheckButton", _fokus())
	for k in ["checked", "checked_disabled"]:
		t.set_icon(k, "CheckButton", tek("sakelar_hidup"))
	for k in ["unchecked", "unchecked_disabled"]:
		t.set_icon(k, "CheckButton", tek("sakelar_mati"))
	# tombol tercetak pada kertas
	t.set_type_variation("Cetak", "Button")
	_tombol(t, "Cetak", {"normal": "cetak", "hover": "cetak_sorot", "pressed": "cetak_tekan", "hover_pressed": "cetak_tekan", "disabled": "cetak_mati"},
		{"font_color": TINTA, "font_hover_color": TINTA, "font_pressed_color": TINTA, "font_hover_pressed_color": TINTA, "font_focus_color": TINTA,
		"font_disabled_color": Color(0.42, 0.40, 0.35)}, [16, 6, 16, 7])
	t.set_stylebox("focus", "Cetak", _fokus(TINTA_COKELAT))
	# lidah pembatas jilid
	for v in [["Tab", "tab", Color(0.17, 0.16, 0.13)], ["TabAktif", "tab_aktif", TINTA]]:
		t.set_type_variation(v[0], "Button")
		_tombol(t, v[0], {"normal": v[1], "hover": "tab_sorot" if v[0] == "Tab" else v[1], "pressed": v[1], "hover_pressed": v[1], "disabled": v[1]},
			{"font_color": v[2], "font_hover_color": TINTA, "font_pressed_color": TINTA, "font_hover_pressed_color": TINTA, "font_focus_color": v[2]}, [18, 8, 18, 6])
		t.set_font("font", v[0], fon(650))
		t.set_stylebox("focus", v[0], _fokus(TINTA_COKELAT, 5.0))
	t.set_type_variation("Bahaya", "Button")
	_tombol(t, "Bahaya", {"normal": "tombol_bahaya", "hover": "tombol_bahaya_sorot", "pressed": "tombol_tekan", "hover_pressed": "tombol_tekan", "disabled": "tombol_mati"}, terang, [18, 7, 18, 8])
	t.set_type_variation("Pilihan", "Button")
	var pilih := logam.duplicate()
	pilih["pressed"] = "tombol_pilih"
	pilih["hover_pressed"] = "tombol_pilih"
	_tombol(t, "Pilihan", pilih, terang, [18, 7, 18, 8])
	t.set_color("font_pressed_color", "Pilihan", Color.WHITE)
	t.set_color("font_hover_pressed_color", "Pilihan", Color.WHITE)
	# geser
	for v in [["slider", "alur"], ["grabber_area", "alur_isi"], ["grabber_area_highlight", "alur_isi"]]:
		var s := kotak(v[1], 6, [4, 7, 4, 7])
		s.set_expand_margin_all(0)
		t.set_stylebox(v[0], "HSlider", s)
	t.set_icon("grabber", "HSlider", tek("gagang"))
	t.set_icon("grabber_highlight", "HSlider", tek("gagang_sorot"))
	t.set_icon("grabber_disabled", "HSlider", tek("gagang"))
	t.set_constant("center_grabber", "HSlider", 0)
	# gulir
	for v in [["scroll", "gulir_alur"], ["scroll_focus", "gulir_alur"], ["grabber", "gulir"], ["grabber_highlight", "gulir"], ["grabber_pressed", "gulir"]]:
		t.set_stylebox(v[0], "VScrollBar", kotak(v[1], 6, [5, 4, 5, 4]))
	# menu pilihan
	t.set_stylebox("panel", "PopupMenu", kotak("cekung", 10, [8, 8, 8, 8]))
	t.set_stylebox("hover", "PopupMenu", kotak("tombol_pilih", 12, [8, 4, 8, 4]))
	t.set_color("font_color", "PopupMenu", GADING)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_font("font", "PopupMenu", fon(500))
	t.set_constant("v_separation", "PopupMenu", 14)
	t.set_stylebox("panel", "PanelContainer", panel())
	return t


static func tema_baru() -> Theme:
	return isi_tema(Theme.new())


static func _fokus(warna := KUNING, lebih := 2.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = warna
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.set_expand_margin_all(0.0 if lebih > 2.0 else 1.0)
	return s


static func _panah() -> Texture2D:
	if not _simpan.has("panah"):
		var im := Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)
		for y in 20:
			for x in 20:
				var a := clampf(8.0 - absf(x - 9.5) - (y - 6.0) + 0.5, 0.0, 1.0) * clampf(y - 5.5, 0.0, 1.0)
				im.set_pixel(x, y, Color(0.98, 0.80, 0.42, a))
		_simpan["panah"] = ImageTexture.create_from_image(im)
	return _simpan["panah"]


## warna teks terang untuk logam -> tinta untuk kertas
static func tinta(c: Color) -> Color:
	if c.r > 0.88 and c.g > 0.9 and c.b > 0.9:
		return TINTA
	if c.r > 0.9 and c.g > 0.6:
		return TINTA_COKELAT
	if c.r > 0.9:
		return TINTA_MERAH
	if c.b > 0.94:
		return TINTA_BIRU
	if c.g > 0.94:
		return TINTA_HIJAU
	return TINTA_PUDAR


## label berlatar pelat mengikuti panjang teksnya, paling lebar `maks`
static func pas(l: Label, maks: float) -> void:
	var sb := l.get_theme_stylebox("normal")
	var tepi := sb.get_minimum_size().x
	var f := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	var w := 0.0
	for b in l.text.split("\n"):
		w = maxf(w, f.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	l.custom_minimum_size.x = minf(ceilf(w) + tepi + 6.0, maks)


## latar gelap menu: potret ruang pompa + tirai
static func latar(induk: Control, gelap := 0.35) -> void:
	var t := TextureRect.new()
	t.texture = tek("latar")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	induk.add_child(t)
	var c := ColorRect.new()
	c.color = Color(0, 0.01, 0.015, gelap)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	induk.add_child(c)


## lubang jilid dan cincin logam di tepi kiri halaman
static func cincin(c: Control, asal: Vector2, tinggi: float) -> void:
	c.draw_set_transform(asal)
	var n := maxi(2, int(tinggi / 150.0))
	for i in n:
		var y := tinggi * (i + 0.5) / n
		for k in [-9.0, 9.0]:
			var p := Vector2(17, y + k)
			c.draw_circle(p, 5.0, Color(0.10, 0.12, 0.13))
			c.draw_arc(p, 5.0, 0.4, PI + 0.4, 14, Color(0.45, 0.42, 0.35, 0.8), 1.2, true)
			c.draw_line(p, Vector2(-9, p.y - 2), Color(0, 0, 0, 0.35), 7.0, true)
			c.draw_line(p + Vector2(0, -2), Vector2(-9, p.y - 3), Color(0.42, 0.44, 0.45), 5.0, true)
			c.draw_line(p + Vector2(0, -3), Vector2(-9, p.y - 4), Color(0.80, 0.82, 0.82), 1.6, true)


# ------------------------------------------------------------------ kontrol sentuh
static func gelang(ci: CanvasItem, c: Vector2, r: float, jenis: String, a: float) -> void:
	ci.draw_texture_rect(tek(jenis), Rect2(c - Vector2(r, r) * 1.05, Vector2(r, r) * 2.1), false, Color(1, 1, 1, a))


static func tulis(ci: CanvasItem, p: Vector2, t: String, fs: int, c: Color, tebal := 600) -> void:
	var f := fon(tebal)
	ci.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, c.a * 0.8))
	ci.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)


## papan kecil berisi ajakan di atas tombol sentuh
static func papan_teks(ci: CanvasItem, pusat: Vector2, jari: float, t: String, fs: int, batas: Rect2) -> void:
	var f := fon(560)
	var s := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var w := s.x + 24.0
	var r := Rect2(clampf(pusat.x - w / 2.0, batas.position.x + 4.0, batas.end.x - w - 4.0), pusat.y - jari - s.y - 18.0, w, s.y + 10.0)
	if r.position.y < 82.0:                                  # layar pendek: deret tombol atas ada di sana, geser ke kiri tombol
		r.position = Vector2(maxf(pusat.x - jari - w - 10.0, batas.position.x + 4.0), pusat.y - r.size.y / 2.0)
	ci.draw_style_box(hud(), r)
	ci.draw_string(f, r.position + Vector2(12, 5 + f.get_ascent(fs)), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.93, 0.74))


static func ikon(ci: CanvasItem, id: String, c: Vector2, r: float, col: Color) -> void:
	var u := r * 0.45
	var t := maxf(2.0, r * 0.065)
	match id:
		"tembak":
			ci.draw_arc(c, u * 1.1, 0, TAU, 32, col, t, true)
			ci.draw_circle(c, u * 0.18, col)
			for k in 4:
				var d := Vector2.from_angle(k * PI / 2.0)
				ci.draw_line(c + d * u * 0.62, c + d * u * 1.5, col, t, true)
		"interaksi":                                          # telapak tangan
			for k in 4:
				var x := (k - 1.5) * u * 0.42
				ci.draw_line(c + Vector2(x, u * 0.2), c + Vector2(x * 1.12, -u * [0.75, 1.1, 1.05, 0.7][k]), col, u * 0.32, true)
				ci.draw_circle(c + Vector2(x * 1.12, -u * [0.75, 1.1, 1.05, 0.7][k]), u * 0.16, col)
			ci.draw_circle(c + Vector2(0, u * 0.45), u * 0.68, col)
			ci.draw_line(c + Vector2(-u * 0.4, u * 0.6), c + Vector2(-u * 1.15, -u * 0.05), col, u * 0.32, true)
			ci.draw_circle(c + Vector2(-u * 1.15, -u * 0.05), u * 0.16, col)
		"k3_tas":
			ci.draw_rect(Rect2(c + Vector2(-u, -u * 0.35), Vector2(u * 2.0, u * 1.35)), col, false, t)
			ci.draw_arc(c + Vector2(0, -u * 0.35), u * 0.5, PI, TAU, 16, col, t, true)
			ci.draw_line(c + Vector2(-u, u * 0.2), c + Vector2(u, u * 0.2), col, t, true)
		"k3_ganti":
			for s in [-1.0, 1.0]:
				ci.draw_line(c + Vector2(-u * s, u * 0.4 * s), c + Vector2(u * s, u * 0.4 * s), col, t, true)
				ci.draw_line(c + Vector2(u * s, u * 0.4 * s), c + Vector2(u * 0.5 * s, u * (0.4 * s - 0.4)), col, t, true)
		"k3_bidik":
			ci.draw_arc(c, u * 0.9, 0, TAU, 28, col, t, true)
			ci.draw_circle(c, u * 0.22, col)
		"kunci_koper":
			ci.draw_rect(Rect2(c + Vector2(-u * 0.85, -u * 0.1), Vector2(u * 1.7, u * 1.2)), col)
			ci.draw_arc(c + Vector2(0, -u * 0.1), u * 0.55, PI, TAU, 18, col, t * 1.2, true)
		"isi_ulang":
			ci.draw_arc(c, u, -0.4, 4.6, 28, col, t, true)
			var uj := c + Vector2.from_angle(-0.4) * u
			ci.draw_colored_polygon(PackedVector2Array([uj + Vector2(u * 0.42, 0), uj + Vector2(-u * 0.42, 0), uj + Vector2(0, u * 0.55)]), col)
		"lompat", "jongkok":
			var s := 1.0 if id == "lompat" else -1.0
			for k in 2:
				var o := Vector2(0, (k * 0.55 - 0.25) * u * s)
				ci.draw_polyline(PackedVector2Array([c + o + Vector2(-u * 0.85, u * 0.4 * s), c + o + Vector2(0, -u * 0.4 * s), c + o + Vector2(u * 0.85, u * 0.4 * s)]), col, t * 1.2, true)
		"lempar":                                             # kaleng dan garis gerak
			ci.draw_rect(Rect2(c + Vector2(u * 0.05, -u * 0.85), Vector2(u * 0.8, u * 1.15)), col)
			for k in 3:
				ci.draw_line(c + Vector2(-u * 1.05, u * (0.75 - k * 0.38)), c + Vector2(-u * (0.15 + k * 0.05), u * (0.35 - k * 0.38)), col, t * 0.8, true)
		"perban":
			ci.draw_line(c + Vector2(-u * 0.9, 0), c + Vector2(u * 0.9, 0), col, u * 0.55)
			ci.draw_line(c + Vector2(0, -u * 0.9), c + Vector2(0, u * 0.9), col, u * 0.55)
		"pemancar":
			ci.draw_circle(c + Vector2(0, u * 0.6), u * 0.26, col)
			for k in 3:
				ci.draw_arc(c + Vector2(0, u * 0.6), u * (0.65 + k * 0.42), -2.3, -0.84, 14, col, t, true)
		"senter":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 1.1, -u * 0.26), c + Vector2(-u * 0.1, -u * 0.26), c + Vector2(u * 0.35, -u * 0.55), c + Vector2(u * 0.35, u * 0.55), c + Vector2(-u * 0.1, u * 0.26), c + Vector2(-u * 1.1, u * 0.26)]), col)
			for k in 3:
				var a := (k - 1) * 0.5
				ci.draw_line(c + Vector2(u * 0.62, u * 0.45 * (k - 1)), c + Vector2(u * 0.62, u * 0.45 * (k - 1)) + Vector2.from_angle(a) * u * 0.5, col, t * 0.8, true)
		"jeda":
			ci.draw_rect(Rect2(c + Vector2(-u * 0.65, -u * 0.8), Vector2(u * 0.42, u * 1.6)), col)
			ci.draw_rect(Rect2(c + Vector2(u * 0.23, -u * 0.8), Vector2(u * 0.42, u * 1.6)), col)
		"tujuan", "jurnal":                                   # halaman berbaris
			ci.draw_rect(Rect2(c + Vector2(-u * 0.75, -u * 0.95), Vector2(u * 1.5, u * 1.9)), col, false, t)
			for k in 3:
				ci.draw_line(c + Vector2(-u * 0.42, (k - 1) * u * 0.48), c + Vector2(u * 0.42, (k - 1) * u * 0.48), col, t * 0.8)
		"peta":                                               # peta lipat
			var q := PackedVector2Array()
			for k in 4:
				q.append(c + Vector2((k / 1.5 - 1.0) * u, -u * 0.7 + (u * 0.25 if k % 2 == 1 else 0.0)))
			for k in 4:
				q.append(c + Vector2((1.0 - k / 1.5) * u, u * 0.6 + (u * 0.25 if k % 2 == 0 else 0.0)))
			q.append(q[0])
			ci.draw_polyline(q, col, t, true)
			for k in [1, 2]:
				ci.draw_line(q[k], q[7 - k], col, t * 0.8, true)
		"bantuan":
			var f := fon(800)
			var fs := int(u * 2.4)
			var s := f.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			ci.draw_string(f, c + Vector2(-s.x / 2.0, fs * 0.36), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		"palka":
			ci.draw_arc(c, u * 1.1, 0, TAU, 28, col, t * 1.2, true)
			for k in 3:
				var d := Vector2.from_angle(k * PI / 3.0) * u * 1.1
				ci.draw_line(c - d, c + d, col, t, true)
			ci.draw_circle(c, u * 0.28, col)
