class_name NV2Hud
extends CanvasLayer
## Antarmuka NEREVOID V2.2 (NV2 07, 08, 11, 12, 17 §5–6).
## HUD satu tujuan, bantuan tiga tingkat atas permintaan, takarir, toast, peringatan bahaya visual, indikator K-2 dan mesin lokal,
## buku (Tujuan / Peta / Catatan), jeda, pengaturan, keputusan akhir dua langkah, laporan akhir, simpan gagal, kematian.
## Semua teks dari sesi (duck-typing terhadap KONTRAK §5). Dunia dibekukan penuh selama panel terbuka (get_tree().paused).

signal panel_berubah(terbuka: bool)

const Gaya = preload("res://scripts/ui/gaya_ui.gd")

const ABU := Color(0.77, 0.85, 0.87)
const PUTIH := Color(0.94, 0.98, 1.0)
const BIRU := Color(0.57, 0.85, 0.98)
const AMBER := Color(1.0, 0.8, 0.3)
const MERAH := Color(1.0, 0.45, 0.38)
const HIJAU := Color(0.5, 1.0, 0.85)
const DASAR := 18

const AKSI_UI := ["nv2_jeda", "nv2_peta", "nv2_jurnal", "nv2_buku", "nv2_bantuan"]
const KUNCI_AWAL := {
	"maju": KEY_W, "mundur": KEY_S, "kiri": KEY_A, "kanan": KEY_D, "lari": KEY_SHIFT, "jongkok": KEY_CTRL, "lompat": KEY_SPACE,
	"interaksi": KEY_E, "isi_ulang": KEY_R, "perban": KEY_H, "lempar": KEY_G, "pemancar": KEY_Q, "senter": KEY_F,
	"tujuan": KEY_TAB, "peta": KEY_M, "jeda": KEY_ESCAPE,
	"nv2_jeda": KEY_ESCAPE, "nv2_peta": KEY_M, "nv2_jurnal": KEY_J, "nv2_buku": KEY_TAB, "nv2_bantuan": KEY_B,
}
# nv2_x meneruskan pemetaan pemain untuk aksi V1 padanannya (bila ada)
const PADANAN_V1 := {"nv2_jeda": "jeda", "nv2_peta": "peta", "nv2_buku": "tujuan"}
const ALIAS_V1 := {"nv2_jeda": "jeda", "nv2_peta": "peta", "nv2_buku": "tujuan"}
const KONTROL_BISA_UBAH := [
	["interaksi", "Interaksi"], ["lempar", "Lempar kaleng"], ["senter", "Senter"], ["perban", "Perban"],
	["nv2_peta", "Peta"], ["nv2_jurnal", "Catatan"], ["nv2_bantuan", "Petunjuk"], ["nv2_buku", "Buku tujuan"],
]
const MODE_NAMA := ["Cerita", "Normal", "Sulit"]
const ENAM_NAMA := "Ratih, Jati, Mirna, Luki, Hana, Seno"

var session: Node
var player: Node
var touch: Node
var k3: Node = null                   # antarmuka kampanye V3 (null pada rute singkat)
var k3_jejak: Node = null             # cahaya penunjuk jalan kampanye
var arah_t: float = 0.0               # detik penunjuk jalan masih menyala (diminta lewat Petunjuk)
var ruang_kini: String = ""

var opsi: Dictionary = {
	"takarir": true, "kilat_kurang": false, "teks": 1.0, "volume": 1.0, "sens": 1.0,
	"touch_skala": 1.0, "touch_sens": 1.0, "getar": true, "paksa_sentuh": false, "tanda": true, "jejak_selalu": false,
}
var slot_aktif: int = 0
var bantuan_tingkat: int = 0
var visited: Dictionary = {}
var opsi_tersimpan_ok: bool = true
var simpan_gagal_aktif: bool = false

var _hud: Control
var _modal_root: Control
var _theme: Theme
var _reg: Array = []                  # [Control, mult] untuk skala teks
var _stack: Array = []                # {nama, node}
var _kami_jeda: bool = false
var _mouse_sebelum: int = Input.MOUSE_MODE_VISIBLE

var _obj_box: PanelContainer
var _kode_lbl: Label
var _tujuan_lbl: Label
var _proses_lbl: Label
var _bantuan_lbl: Label
var _hint_lbl: Label
var _prompt_lbl: Label
var _takarir_box: VBoxContainer
var _toast_box: VBoxContainer
var _status_lbl: Label
var _hp_bar: Panel
var _hp_fill: TextureRect
var _k2_lbl: Label
var _mesin_lbl: Label
var _pesan_lbl: Label
var _banner: PanelContainer
var _banner_lbl: Label
var _left_col: VBoxContainer
var _right_col: VBoxContainer
var _kiri_bawah: VBoxContainer          # kesehatan dan perban
var _mini: PetaKecil
var _sisa := {}                         # ruang -> barang yang belum diambil
var _jalur_peta := PackedVector3Array()
var _bottom_col: VBoxContainer
var _overlay: Control
var _tepi: Array[TextureRect] = []
var _pelat: Array[Label] = []         # label berlatar pelat yang lebarnya mengikuti teks

var _tujuan_cur: Dictionary = {}
var _antri_takarir: Array = []
var _antri_toast: Array = []
var _takarir_aktif: Array = []        # [Label/Panel, sisa]
var _toast_aktif: Array = []
var _toast_maks: int = 3
var _takarir_maks: int = 3
var _pesan_t: float = 0.0
var _bahaya_t: float = 0.0
var _tepi_t: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _k2_state: String = ""
var _k2_t: float = 0.0
var _mesin_t: float = 0.0
var _tanpa_perubahan: float = 0.0
var _ikon_buku_t: float = 0.0
var _ikon_buku_sudah: bool = false
var _gagal_hitung: Dictionary = {}
var _lacak_t: float = 0.0
var _jurnal_db: Dictionary = {}
var _jurnal_k3: Dictionary = {}       # teks kampanye: fasilitas, jejak, makhluk
var _jurnal_terakhir: String = ""
var _buku_tab: String = "tujuan"
var _buku_body: VBoxContainer
var _buku_tabbtn: Dictionary = {}
var _deck_peta: String = "A"
var _denah: NV2Denah
var _ringkasan_buka: bool = false
var _remap_aksi: String = ""
var _remap_lbl: Label
var _keputusan_jenis: String = ""
var _keputusan_langkah: int = 0
var _keputusan_selesai: bool = false
var _keputusan_token: int = 0       # token konfirmasi yang dikeluarkan sesi saat dialog dibuka (wajib dikirim kembali)
var _akhir_id: String = ""
var _akhir_lihat: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_theme = Gaya.tema_baru()
	_muat_jurnal_db()
	_bangun_hud()
	get_viewport().size_changed.connect(_layout)
	_layout()


# =============================================================== pemasangan
func pasang(s: Node, p: Node) -> void:
	session = s
	player = p
	_daftarkan_aksi()
	_muat_opsi()
	_terapkan_opsi()
	_sambungkan_sesi()
	if touch == null:
		touch = NV2Touch.new()
		add_child(touch)
	(touch as NV2Touch).pasang(p, self, s)
	_terapkan_sentuh()
	if session != null and session.has_method("tujuan"):
		_pada_tujuan(session.call("tujuan"))
	_refresh_status()
	_layout()


func _sambungkan_sesi() -> void:
	if session == null:
		return
	var peta_sinyal: Dictionary = {
		"tujuan_berubah": _pada_tujuan, "toast": _pada_toast, "takarir": _pada_takarir, "mesin_berubah": _pada_mesin,
		"hp_berubah": _pada_hp, "mati": _pada_mati, "akhir": _pada_akhir, "simpan_gagal": _pada_simpan_gagal,
		"cp_tersimpan": _pada_cp, "barang_berubah": _pada_barang, "jurnal_bertambah": _pada_jurnal,
		"kondisi_berubah": _pada_kondisi, "dialog_berubah": _pada_dialog, "simpan_pulih": _simpan_pulih,
	}
	for n in peta_sinyal:
		if session.has_signal(n) and not session.is_connected(n, peta_sinyal[n]):
			session.connect(n, peta_sinyal[n])


func _daftarkan_aksi() -> void:
	for a in KUNCI_AWAL:
		if InputMap.has_action(a):
			continue
		InputMap.add_action(a)
		var sumber: String = String(PADANAN_V1.get(a, ""))
		if sumber != "" and InputMap.has_action(sumber):
			for ev in InputMap.action_get_events(sumber):
				InputMap.action_add_event(a, ev)
		else:
			var e := InputEventKey.new()
			e.physical_keycode = KUNCI_AWAL[a]
			InputMap.action_add_event(a, e)
	for a2 in ["tembak"]:
		if not InputMap.has_action(a2):
			InputMap.add_action(a2)
			var mb := InputEventMouseButton.new()
			mb.button_index = MOUSE_BUTTON_LEFT
			InputMap.action_add_event(a2, mb)


# =============================================================== utilitas UI
func _fsz(mult: float) -> int:
	return int(round(float(DASAR) * float(opsi.teks) * mult))


func _lbl(parent: Node, teks: String, mult: float = 1.0, warna: Color = PUTIH, bungkus: bool = true) -> Label:
	var l := Label.new()
	l.text = teks
	l.add_theme_font_size_override("font_size", _fsz(mult))
	l.add_theme_color_override("font_color", Gaya.tinta(warna) if _di_kertas(parent) else warna)
	if mult > 1.05 or mult < 0.85:                         # judul dan keterangan kecil lebih tebal agar terbaca
		l.add_theme_font_override("font", Gaya.fon(700 if mult > 1.05 else 600))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bungkus:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 40
	parent.add_child(l)
	_reg.append([l, mult])
	return l


## induk berada di atas kertas (teks memakai tinta gelap, tombol tercetak)
func _di_kertas(n: Node) -> bool:
	while n != null and n != _modal_root:
		if n.has_meta("kertas"):
			return bool(n.get_meta("kertas"))
		n = n.get_parent()
	return false


## label HUD di atas pelat baja kecil yang pas dengan teksnya
func _beri_pelat(l: Label, gaya: StyleBox, rata: int) -> Label:
	l.add_theme_stylebox_override("normal", gaya)
	l.size_flags_horizontal = rata
	_pelat.append(l)
	_ukur_pelat(l)
	return l


func _ukur_pelat(l: Label) -> void:
	var kolom: Node = l.get_parent()
	while kolom != null and not kolom.has_meta("maks"):
		kolom = kolom.get_parent()
	var maks: float = float(kolom.get_meta("maks")) if kolom != null else 0.0
	var kunci := "%s|%d|%d" % [l.text, int(maks), l.get_theme_font_size("font_size")]
	if maks > 60.0 and String(l.get_meta("ukuran", "")) != kunci:
		l.set_meta("ukuran", kunci)
		Gaya.pas(l, maks)


func _ukur_semua_pelat() -> void:
	for i in range(_pelat.size() - 1, -1, -1):
		if not is_instance_valid(_pelat[i]) or _pelat[i].is_queued_for_deletion():
			_pelat.remove_at(i)
		elif _pelat[i].visible:
			_ukur_pelat(_pelat[i])


func _rtl(parent: Node, teks: String, mult: float = 1.0, warna: Color = PUTIH) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = false
	r.text = teks
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.add_theme_font_size_override("normal_font_size", _fsz(mult))
	r.add_theme_color_override("default_color", Gaya.tinta(warna) if _di_kertas(parent) else warna)
	if _di_kertas(parent):                                 # isi dokumen diketik mesin
		r.add_theme_font_override("normal_font", Gaya.fon_ketik())
		r.add_theme_constant_override("line_separation", 5)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	_reg.append([r, mult])
	return r


func _tombol(parent: Node, teks: String, cb: Callable, lebar: float = 0.0) -> Button:
	var b := Button.new()
	b.text = teks
	b.custom_minimum_size = Vector2(lebar, 48)
	b.add_theme_font_size_override("font_size", _fsz(1.0))
	if _di_kertas(parent):
		b.theme_type_variation = &"Cetak"
	if cb.is_valid():
		b.pressed.connect(cb)
	parent.add_child(b)
	_reg.append([b, 1.0])
	return b


## Tombol keputusan: hanya sah bila tekan DAN lepas terjadi sesudah panel muncul (klik lama tidak menyetujui).
func _fokus(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree() and c.is_visible_in_tree():
		c.grab_focus()


func _tombol_aman(parent: Node, teks: String, cb: Callable, tunda_ms: int = 450) -> Button:
	var b := _tombol(parent, teks, Callable())
	b.theme_type_variation = &"Bahaya"
	for c in b.pressed.get_connections():
		b.pressed.disconnect(c.callable)
	var t0: int = Time.get_ticks_msec()
	var armed: Array = [false]
	b.button_down.connect(func() -> void: armed[0] = (Time.get_ticks_msec() - t0) >= tunda_ms)
	b.pressed.connect(func() -> void:
		if bool(armed[0]):
			armed[0] = false
			cb.call())
	return b


func _terapkan_skala_teks() -> void:
	var baru: Array = []
	for e in _reg:
		if not is_instance_valid(e[0]):
			continue
		baru.append(e)
		var c := e[0] as Control
		if c is RichTextLabel:
			c.add_theme_font_size_override("normal_font_size", _fsz(float(e[1])))
		else:
			c.add_theme_font_size_override("font_size", _fsz(float(e[1])))
	_reg = baru
	_theme.default_font_size = _fsz(1.0)
	_layout()


func _gaya_panel(p: PanelContainer, tembus: float = 0.96) -> void:
	p.add_theme_stylebox_override("panel", Gaya.hud() if tembus < 0.9 else Gaya.hud(18.0, 12.0))


func _nama_tombol(aksi: String) -> String:
	if not InputMap.has_action(aksi):
		return "?"
	for ev in InputMap.action_get_events(aksi):
		if ev is InputEventKey:
			var k: int = (ev as InputEventKey).physical_keycode
			if k == 0:
				k = (ev as InputEventKey).keycode
			return OS.get_keycode_string(k)
		if ev is InputEventMouseButton:
			return "Klik kiri" if (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT else "Klik"
	return "?"


func _sentuh_aktif() -> bool:
	return touch != null and bool((touch as NV2Touch).aktif_diizinkan)


func _layar() -> Vector2:
	return get_viewport().get_visible_rect().size


# =============================================================== HUD tetap
func _bangun_hud() -> void:
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.theme = _theme
	add_child(_hud)

	# tepi bahaya (kiri, kanan, atas, bawah)
	for i in 4:
		var c := TextureRect.new()                         # pijar merah memudar ke arah tengah layar
		var gt := GradientTexture2D.new()
		gt.gradient = Gradient.new()
		gt.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		gt.width = 32
		gt.height = 32
		gt.fill_from = [Vector2(0, 0), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1)][i]
		gt.fill_to = [Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(0, 0)][i]
		c.texture = gt
		c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		c.self_modulate = Color(1, 0.3, 0.2, 0)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hud.add_child(c)
		_tepi.append(c)

	_left_col = VBoxContainer.new()
	_left_col.add_theme_constant_override("separation", 6)
	_left_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_left_col)
	_obj_box = PanelContainer.new()
	_obj_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gaya_panel(_obj_box, 0.72)
	_left_col.add_child(_obj_box)
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 2)
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var baris_tujuan := HBoxContainer.new()
	baris_tujuan.add_theme_constant_override("separation", 10)
	baris_tujuan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_obj_box.add_child(baris_tujuan)
	var garis := ColorRect.new()                       # garis kuning penanda tugas aktif
	garis.color = Gaya.KUNING
	garis.custom_minimum_size.x = 4
	garis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	baris_tujuan.add_child(garis)
	ov.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	baris_tujuan.add_child(ov)
	_kode_lbl = _lbl(ov, "", 0.8, AMBER)
	_tujuan_lbl = _lbl(ov, "", 1.1, PUTIH)
	_tujuan_lbl.set_meta("tujuan", true)
	_proses_lbl = _lbl(ov, "", 0.85, HIJAU)
	_bantuan_lbl = _lbl(ov, "", 0.9, BIRU)
	_hint_lbl = _lbl(ov, "", 0.75, ABU)
	_k2_lbl = _beri_pelat(_lbl(_left_col, "", 0.85, AMBER), Gaya.hud(12, 5), Control.SIZE_SHRINK_BEGIN)
	_mesin_lbl = _beri_pelat(_lbl(_left_col, "", 0.8, BIRU), Gaya.hud(12, 5), Control.SIZE_SHRINK_BEGIN)

	_right_col = VBoxContainer.new()
	_right_col.add_theme_constant_override("separation", 6)
	_right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_right_col)
	_mini = PetaKecil.new()
	_mini.data = data_peta
	_hud.add_child(_mini)
	_kiri_bawah = VBoxContainer.new()
	_kiri_bawah.add_theme_constant_override("separation", 5)
	_kiri_bawah.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_kiri_bawah)
	_status_lbl = _beri_pelat(_lbl(_kiri_bawah, "", 0.85, PUTIH), Gaya.hud(12, 5), Control.SIZE_SHRINK_END)
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hp_bar = Panel.new()
	_hp_bar.add_theme_stylebox_override("panel", Gaya.kotak("batang", 5, [0, 0, 0, 0]))
	_hp_bar.custom_minimum_size = Vector2(160, 16)
	_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_bar.size_flags_horizontal = Control.SIZE_SHRINK_END
	_kiri_bawah.add_child(_hp_bar)
	_hp_fill = TextureRect.new()
	_hp_fill.texture = Gaya.tek("batang_isi")
	_hp_fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hp_fill.position = Vector2(3, 3)
	_hp_fill.self_modulate = Color(0.4, 0.9, 0.6)
	_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_bar.add_child(_hp_fill)
	_toast_box = VBoxContainer.new()
	_toast_box.add_theme_constant_override("separation", 4)
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_col.add_child(_toast_box)

	_bottom_col = VBoxContainer.new()
	_bottom_col.add_theme_constant_override("separation", 4)
	_bottom_col.alignment = BoxContainer.ALIGNMENT_END
	_bottom_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_bottom_col)
	_pesan_lbl = _beri_pelat(_lbl(_bottom_col, "", 1.1, AMBER), Gaya.pita(), Control.SIZE_SHRINK_CENTER)
	_pesan_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_takarir_box = VBoxContainer.new()
	_takarir_box.add_theme_constant_override("separation", 3)
	_takarir_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_col.add_child(_takarir_box)
	_prompt_lbl = _beri_pelat(_lbl(_bottom_col, "", 1.05, Color(1, 0.92, 0.7)), Gaya.hud(18, 7), Control.SIZE_SHRINK_CENTER)
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_gambar_overlay)
	_hud.add_child(_overlay)

	# banner simpan gagal (dapat diklik saat kursor bebas)
	_banner = PanelContainer.new()
	_banner.add_theme_stylebox_override("panel", Gaya.panel(true))
	_banner.visible = false
	_hud.add_child(_banner)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 10)
	_banner.add_child(bh)
	_banner_lbl = _lbl(bh, "Progres belum tersimpan. Coba lagi sebelum keluar.", 0.9, MERAH)
	_banner_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tombol(bh, "Coba lagi", _coba_simpan).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_banner_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	_modal_root = Control.new()
	_modal_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_root.theme = _theme
	add_child(_modal_root)
	_theme.default_font_size = _fsz(1.0)
	_ikon_buku_t = 0.0


func _layout() -> void:
	if _left_col == null:
		return
	var v: Vector2 = _layar()
	var m: float = 12.0 if v.y > 500.0 else 6.0
	var sentuh: bool = _sentuh_aktif()
	_left_col.position = Vector2(m, m)
	_left_col.size = Vector2(minf(v.x * 0.46, 440.0 * lerpf(1.0, 1.3, clampf(float(opsi.teks) - 1.0, 0.0, 0.5) * 2.0)), 10)
	_left_col.set_meta("maks", _left_col.size.x)
	_susun_kolom(sentuh)
	var atas_kanan: float = m
	var sesak: bool = v.y < 500.0 and float(opsi.teks) > 1.1 and not sentuh      # layar pendek dengan teks besar
	var lebar_k: float = clampf(v.x * (0.36 if sesak else 0.28), 200.0, 360.0)
	var up: Vector2 = Vector2(224, 220) if v.y > 500.0 else Vector2(150, 140)
	_mini.teks = float(opsi.teks)
	_mini.visible = not sesak
	if sentuh:                                         # di antara deret tombol atas dan kelompok tombol kanan bawah
		var sk: float = float(opsi.touch_skala)
		_mini.position = Vector2((touch as NV2Touch).safe_rect().end.x - up.x - 10.0, (touch as NV2Touch).safe_rect().position.y + 74.0 * sk)
		_mini.visible = _mini.position.y + up.y < v.y - 280.0 * sk
	else:
		_mini.position = Vector2(v.x - m - up.x, m)
		if _mini.visible:
			atas_kanan = m + up.y + 8.0
	_mini.size = up
	_right_col.position = Vector2(v.x - m - lebar_k, atas_kanan)
	_right_col.size = Vector2(lebar_k, 10)
	_right_col.set_meta("maks", lebar_k)
	var bw: float = v.x * 0.5
	var bx: float = (v.x - bw) * 0.5
	if sentuh:
		bw = v.x * 0.32
		bx = v.x * 0.27
	elif sesak:                                        # takarir di kanan kolom tujuan, tidak menimpanya
		bx = m + _left_col.size.x + 6.0
		bw = v.x - bx - m
	_bottom_col.custom_minimum_size = Vector2(bw, 0)
	_bottom_col.set_meta("maks", bw)
	_kiri_bawah.set_meta("maks", maxf(170.0, v.x * 0.24))
	_bottom_col.size = Vector2(bw, 10)
	_bottom_col.position = Vector2(bx, v.y - m - _bottom_col.size.y)
	_banner.position = Vector2(m, v.y * 0.5 - 40.0)
	_banner.size = Vector2(minf(v.x - 2.0 * m, 640.0), 10)
	_banner.position.x = (v.x - _banner.size.x) * 0.5
	_banner.position.y = (m + 70.0) if v.y > 500.0 else (m + 52.0)
	var tebal: float = 34.0
	_tepi[0].position = Vector2(0, 0)
	_tepi[0].size = Vector2(tebal, v.y)
	_tepi[1].position = Vector2(v.x - tebal, 0)
	_tepi[1].size = Vector2(tebal, v.y)
	_tepi[2].position = Vector2(0, 0)
	_tepi[2].size = Vector2(v.x, tebal)
	_tepi[3].position = Vector2(0, v.y - tebal)
	_tepi[3].size = Vector2(v.x, tebal)
	for e in _stack:
		_atur_margin(e.node)


## Di mode sentuh, kolom kanan atas dipakai tombol; status dan toast pindah ke kolom kiri agar tidak menimpa tombol.
func _susun_kolom(sentuh: bool) -> void:
	for x: Array in [[_status_lbl, _left_col if sentuh else _kiri_bawah], [_hp_bar, _left_col if sentuh else _kiri_bawah], [_toast_box, _left_col if sentuh else _right_col]]:
		if x[0].get_parent() != x[1]:
			x[0].get_parent().remove_child(x[0])
			x[1].add_child(x[0])
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_hp_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_status_lbl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for t in _toast_box.get_children():
		(t as Control).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if sentuh else Control.SIZE_SHRINK_END
	var sesak: bool = _layar().y < 500.0 and float(opsi.teks) > 1.1      # layar pendek dengan teks besar
	_toast_maks = 1 if sentuh or sesak else 3
	_takarir_maks = 1 if sesak else (2 if (sentuh and _layar().y < 500.0) else 3)
	while _toast_aktif.size() > _toast_maks:
		var tua: Array = _toast_aktif.pop_front()
		(tua[0] as Node).queue_free()
	while _takarir_aktif.size() > _takarir_maks:
		var tua2: Array = _takarir_aktif.pop_front()
		(tua2[0] as Node).queue_free()


func _atur_margin(root: Control) -> void:
	var mc: Node = root.get_node_or_null("margin")
	if mc == null:
		return
	var v: Vector2 = _layar()
	var m: int = 16 if v.y > 500.0 else 4
	var maks: Vector2 = root.get_meta("maks", Vector2(1080, 680))
	maks.x *= lerpf(1.0, 1.25, clampf(float(opsi.teks) - 1.0, 0.0, 0.5) * 2.0)
	var sisi: int = maxi(m, int((v.x - maks.x) / 2.0))
	for s in ["margin_left", "margin_right"]:
		(mc as MarginContainer).add_theme_constant_override(s, sisi)
	# panel menu setinggi isinya; buku dan laporan memakai tinggi penuh
	var tegak: int = maxi(m, int((v.y - maks.y) / 2.0))
	if root.has_meta("isi"):
		var isi: Control = root.get_meta("isi")
		var pc: Control = (mc as MarginContainer).get_child(0)
		tegak = maxi(m, int((v.y - pc.get_combined_minimum_size().y - isi.get_combined_minimum_size().y - 2.0) / 2.0))
	for s2 in ["margin_top", "margin_bottom"]:
		(mc as MarginContainer).add_theme_constant_override(s2, tegak)


# =============================================================== sinyal sesi
func _pada_tujuan(t: Dictionary) -> void:
	if t.get("id", "") != _tujuan_cur.get("id", ""):
		arah_t = 0.0
	_tujuan_cur = t
	var lvl: Variant = session.get("bantuan_tingkat") if session != null else null
	bantuan_tingkat = clampi(int(lvl), 0, 3) if lvl != null else 0
	_tanpa_perubahan = 0.0
	_ikon_buku_t = 0.0
	_ikon_buku_sudah = false
	_gagal_hitung.clear()
	_ringkasan_buka = false
	_render_tujuan()
	if _stack.size() > 0 and String(_stack.back().nama) == "buku":
		_isi_buku()


func _render_tujuan() -> void:
	var t: Dictionary = _tujuan_cur
	var kosong: bool = t.is_empty() or _akhir_id != ""
	_obj_box.visible = not kosong
	if kosong:
		return
	var kode: String = String(t.get("kode_ruang", t.get("ruang", "")))
	if t.has("nama_ruang"):                              # nama ruang dan wilayahnya, supaya mudah dicari di peta
		kode = "%s  ·  %s" % [String(t["nama_ruang"]), PetaGambar.wilayah(kode)]
	_kode_lbl.text = kode
	_kode_lbl.visible = kode != ""
	_tujuan_lbl.text = String(t.get("tujuan", ""))
	var pr: String = String(t.get("proses", ""))
	_proses_lbl.text = pr
	_proses_lbl.visible = pr != ""
	var teks_b: String = _teks_bantuan(bantuan_tingkat)
	_bantuan_lbl.text = teks_b
	_bantuan_lbl.visible = teks_b != ""
	_render_hint_diam()


func _teks_bantuan(tingkat: int) -> String:
	if tingkat <= 0:
		return ""
	var b: Array = _tujuan_cur.get("bantuan", [])
	var judul: Array = ["Ingat alasan", "Cari patokan", "Lihat caranya"]
	var isi: String = ""
	if b.size() >= tingkat:
		isi = String(b[tingkat - 1])
	elif tingkat == 2:
		isi = String(_tujuan_cur.get("patokan", ""))
	if isi == "":
		return ""
	return "Petunjuk %d · %s: %s" % [tingkat, judul[tingkat - 1], isi]


## Tingkat bantuan hanya naik atas permintaan pemain (tombol Petunjuk / Bantu / tombol di buku).
func minta_bantuan() -> void:
	if session == null or _tujuan_cur.is_empty():
		return
	if k3 != null and bantuan_tingkat >= 1:              # tingkat 2: arah; tingkat 3 dan seterusnya: jalan di lantai
		arah_t = 20.0
	if bantuan_tingkat >= 3 and k3 != null:
		_pesan("Jalan ditunjukkan selama 20 detik.", 2.5)
		return
	if bantuan_tingkat >= 3:
		_pesan("Semua petunjuk untuk tujuan ini sudah dibuka.", 2.5)
		return
	var r: Variant = session.call("minta_bantuan")
	var lvl: int = bantuan_tingkat + 1
	if r is String and String(r).is_valid_int():
		lvl = clampi(int(String(r)), 1, 3)
	elif r is int:
		lvl = clampi(int(r), 1, 3)
	bantuan_tingkat = maxi(bantuan_tingkat, lvl)
	_tanpa_perubahan = 0.0
	_ikon_buku_t = 0.0
	_render_tujuan()
	if _teks_bantuan(bantuan_tingkat) == "" and r is String and not String(r).is_valid_int():
		_bantuan_lbl.text = "Petunjuk %d: %s" % [bantuan_tingkat, String(r)]
		_bantuan_lbl.visible = true
	if _stack.size() > 0 and String(_stack.back().nama) == "buku":
		_isi_buku()


func _pada_toast(teks: String, jenis: String) -> void:
	if get_tree().paused or (_bahaya_t > 0.0 and jenis != "bahaya" and jenis != "peringatan"):
		_antri_toast.append([teks, jenis])
		return
	_tampil_toast(teks, jenis)


func _tampil_toast(teks: String, jenis: String) -> void:
	var l := _lbl(_toast_box, teks, 0.85, AMBER if jenis in ["bahaya", "peringatan"] else PUTIH)
	_beri_pelat(l, Gaya.hud(12, 5), Control.SIZE_SHRINK_BEGIN if _sentuh_aktif() else Control.SIZE_SHRINK_END)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_toast_aktif.append([l, 4.0])
	while _toast_aktif.size() > _toast_maks:
		var tua: Array = _toast_aktif.pop_front()
		(tua[0] as Node).queue_free()


func _pada_takarir(teks: String, sumber: Vector3, jenis: String) -> void:
	if not bool(opsi.takarir) and jenis != "bahaya":
		return
	if get_tree().paused:
		_antri_takarir.append([teks, sumber, jenis])
		return
	_tampil_takarir(teks, sumber, jenis)


func arah_takarir(sumber: Vector3) -> String:
	if sumber == Vector3.ZERO:
		return ""
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return ""
	var rel: Vector3 = cam.global_transform.affine_inverse() * sumber
	var sudut: float = rad_to_deg(atan2(rel.x, -rel.z))   # 0 = depan, + = kanan
	if absf(sudut) <= 40.0 and rel.z < 0.0:
		return ""
	if absf(sudut) > 135.0:
		return "(belakang) "
	return ">> " if sudut > 0.0 else "<< "


func _sisi_dari(sumber: Vector3) -> int:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or sumber == Vector3.ZERO:
		return -1
	var rel: Vector3 = cam.global_transform.affine_inverse() * sumber
	var sudut: float = rad_to_deg(atan2(rel.x, -rel.z))
	if absf(sudut) <= 40.0 and rel.z < 0.0:
		return 2
	if absf(sudut) > 135.0:
		return 3
	return 1 if sudut > 0.0 else 0


func _tampil_takarir(teks: String, sumber: Vector3, jenis: String) -> void:
	var l := _lbl(_takarir_box, arah_takarir(sumber) + teks, 1.0, MERAH if jenis == "bahaya" else PUTIH)
	_beri_pelat(l, Gaya.pita(), Control.SIZE_SHRINK_CENTER)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_takarir_aktif.append([l, 5.0])
	while _takarir_aktif.size() > _takarir_maks:
		var tua: Array = _takarir_aktif.pop_front()
		(tua[0] as Node).queue_free()
	if jenis == "bahaya":
		_bahaya_t = 4.0
		var senyap: bool = float(opsi.volume) <= 0.001 or AudioServer.is_bus_mute(0)
		if senyap or not bool(opsi.takarir):
			var sisi: int = _sisi_dari(sumber)
			if sisi < 0:
				for i in 4:
					_tepi_t[i] = 1.6
			else:
				_tepi_t[sisi] = 1.6


func _pada_mesin(id: String, keadaan: String) -> void:
	var kunci: String = id.to_upper().replace("-", "")
	if kunci.contains("K2"):
		_k2_state = keadaan.to_lower()
		_k2_t = 4.0
	_mesin_t = 6.0
	_refresh_mesin()


func _pada_hp(_hp: float) -> void:
	_refresh_status()


func _pada_cp(_cp: String) -> void:
	if simpan_gagal_aktif:
		_simpan_pulih()
	_refresh_status()


func _pada_barang(_n: String, _l: String) -> void:
	_refresh_status()


func _pada_kondisi(_k: int) -> void:
	_refresh_status()


func _pada_jurnal(id: String) -> void:
	_jurnal_terakhir = id if _jurnal_terakhir == "" else _jurnal_terakhir
	_pada_toast("Catatan baru di Buku", "info")
	if _stack.size() > 0 and String(_stack.back().nama) == "buku":
		_isi_buku()


func _pada_mati() -> void:
	tutup_semua()
	var s := _cangkang("ANDA GUGUR", "")
	var body: VBoxContainer = s.body
	_lbl(body, "Kamu pulih di titik aman terakhir. Tindakan yang sudah tuntas tidak diulang.", 1.0, ABU)
	var foot: Container = s.foot
	var b1 := _tombol(foot, "Muat titik pulih", func() -> void: _muat_slot(slot_aktif))
	_tombol(foot, "Permainan baru", _dialog_permainan_baru)
	_dorong("mati", s.root)
	_fokus.call_deferred(b1)


func _pada_simpan_gagal(pesan: String) -> void:
	simpan_gagal_aktif = true
	_banner_lbl.text = pesan if pesan != "" else "Progres belum tersimpan. Coba lagi sebelum keluar."
	_banner.visible = true
	if _stack.is_empty() or String(_stack.back().nama) != "simpan_gagal":
		var s := _cangkang("Progres belum tersimpan", "")
		_lbl(s.body, _banner_lbl.text, 1.0, MERAH)
		var b := _tombol(s.foot, "Coba lagi", _coba_simpan)
		_tombol(s.foot, "Tutup", func() -> void: tutup_atas())
		_dorong("simpan_gagal", s.root)
		_fokus.call_deferred(b)


func _coba_simpan() -> void:
	if session == null:
		return
	var ok: Variant = session.call("simpan")
	if bool(ok):
		_simpan_pulih()


func _simpan_pulih() -> void:
	simpan_gagal_aktif = false
	_banner.visible = false
	if _stack.size() > 0 and String(_stack.back().nama) == "simpan_gagal":
		tutup_atas()
	_pada_toast("Progres tersimpan.", "info")


# =============================================================== status, pesan, penanda
func _refresh_status() -> void:
	if session == null:
		return
	var hp: float = float(session.get("hp"))
	var hpm: float = maxf(1.0, float(session.get("hp_max")))
	var peluru: int = int(session.get("peluru"))
	var perban: int = int(session.get("perban"))
	var bagian: Array[String] = []
	if k3 != null:                                       # senjata dan peluru digambar K3Ui di kanan bawah
		peluru = 0
	if peluru > 0:
		bagian.append("Peluru %d" % peluru)
	if perban > 0:
		bagian.append("Perban %d" % perban)
	var luka: bool = hp < hpm - 0.5 or k3 != null
	var teks: String = ""
	if luka:
		teks = ("Kesehatan %d" % int(round(hp))) if k3 != null else "HP %d/%d" % [int(round(hp)), int(round(hpm))]
	if k3 != null and perban > 0 and not _sentuh_aktif():
		bagian = ["[%s] Perban %d" % [_nama_tombol("perban"), perban]]
	if not bagian.is_empty():
		teks += ("  ·  " if teks != "" else "") + "  ·  ".join(bagian)
	_status_lbl.text = teks
	_status_lbl.visible = teks != ""
	_hp_bar.visible = luka
	var f: float = clampf(hp / hpm, 0.0, 1.0)
	_hp_fill.size = Vector2((_hp_bar.custom_minimum_size.x - 6.0) * f, _hp_bar.custom_minimum_size.y - 6.0)
	_hp_fill.self_modulate = Color(0.4, 0.9, 0.6) if f > 0.4 else MERAH


func _refresh_mesin() -> void:
	var bagian: Array[String] = []
	if session != null:
		var tek: String = String(session.call("keadaan_mesin", "TEKANAN_C01")) if session.has_method("keadaan_mesin") else ""
		var air: String = String(session.call("keadaan_mesin", "AIR_C01")) if session.has_method("keadaan_mesin") else ""
		var uap: String = String(session.call("keadaan_mesin", "UAP_C01")) if session.has_method("keadaan_mesin") else ""
		var rel: String = String(session.call("keadaan_mesin", "REL_C03")) if session.has_method("keadaan_mesin") else ""
		var ruang: String = String(_tujuan_cur.get("ruang", ""))
		if ruang in ["C01", "C02"] or _mesin_t > 0.0:
			if tek != "":
				bagian.append("Tekanan: " + ("NOL" if tek.to_lower() in ["nol", "0", "seimbang"] else tek.to_upper()))
			elif uap != "":
				bagian.append("Uap: " + ("AKTIF" if uap.to_lower() == "on" else "MATI"))
			if air != "":
				bagian.append("Air: %s/3" % air)
		if ruang in ["C03", "C04"] or (_mesin_t > 0.0 and rel != ""):
			if rel != "":
				bagian.append("Rel: " + rel.to_upper())
	_mesin_lbl.text = "  ·  ".join(bagian)
	_mesin_lbl.visible = not bagian.is_empty()


func _refresh_k2() -> void:
	var s: String = _k2_state
	var teks: String = ""
	var detik: String = ""
	if s.contains(":"):
		var p: PackedStringArray = s.split(":")
		s = p[0]
		detik = " · %d d" % int(ceil(float(p[1])))
	match s:
		"menuju":
			teks = "K-2: MENUJU"
		"terpikat":
			teks = "K-2: TERPIKAT" + detik
		"pulih":
			teks = "K-2: PULIH" + detik
		"siap":
			teks = "K-2: SIAP" if _k2_t > 0.0 else ""
		"menunggu":
			teks = "K-2: Menunggu lintasan bebas"
		"aman":
			teks = "Jalur aman" if _k2_t > 0.0 else ""
	_k2_lbl.text = teks
	_k2_lbl.visible = teks != ""


func _pesan(teks: String, detik: float = 2.5) -> void:
	_pesan_lbl.text = teks
	_pesan_t = detik


func ambang_terhalang() -> void:
	_pesan("Ambang terhalang", 2.5)


func peluru_memantul() -> void:
	_pesan("Peluru memantul • Cari perlindungan", 3.0)
	_bahaya_t = 4.0


## Dunia/mekanik memanggil ini bila pemain gagal pada mekanik yang sama; dua kali memunculkan ikon buku sekali.
func lapor_gagal(kunci: String) -> void:
	_gagal_hitung[kunci] = int(_gagal_hitung.get(kunci, 0)) + 1
	if int(_gagal_hitung[kunci]) >= 2:
		_munculkan_ikon_buku()


func _munculkan_ikon_buku() -> void:
	if _ikon_buku_sudah:
		return
	_ikon_buku_sudah = true
	_ikon_buku_t = 6.0


## Penunjuk jalan kampanye menyala: sebentar sesudah diminta, atau terus bila dipilih di Pengaturan.
func arah_aktif() -> bool:
	return arah_t > 0.0 or bool(opsi.get("jejak_selalu", false))


func jalan_aktif() -> bool:
	return bool(opsi.get("jejak_selalu", false)) or (arah_t > 0.0 and bantuan_tingkat >= 3)


func penanda_dunia() -> Variant:
	if bantuan_tingkat < 2 and not (k3 != null and bool(opsi.get("jejak_selalu", false))):
		return null
	if k3 != null and not arah_aktif():
		return null
	var p: Variant = _tujuan_cur.get("penanda", null)
	if p == null and session != null and session.has_method("penanda_tujuan"):
		p = session.call("penanda_tujuan")
	if p is Vector3:
		return p
	return null


func _gambar_overlay() -> void:
	var font: Font = Gaya.fon(700)
	var v: Vector2 = _layar()
	var pn: Variant = penanda_dunia()
	if pn != null and not is_modal():
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam != null:
			var p3: Vector3 = pn
			var pusat: Vector2 = v * 0.5
			var sp: Vector2 = cam.unproject_position(p3)
			var belakang: bool = cam.is_position_behind(p3)
			var tepi: float = 44.0
			var area := Rect2(Vector2(tepi, tepi), v - Vector2(tepi, tepi) * 2.0)
			var di_dalam: bool = (not belakang) and area.has_point(sp)
			var arah: Vector2 = (sp - pusat)
			if belakang:
				arah = -arah
			if arah.length() < 1.0:
				arah = Vector2(0, -1)
			arah = arah.normalized()
			var tampil: Vector2 = sp
			if not di_dalam:
				var kx: float = (area.size.x * 0.5) / maxf(absf(arah.x), 0.001)
				var ky: float = (area.size.y * 0.5) / maxf(absf(arah.y), 0.001)
				tampil = pusat + arah * minf(kx, ky)
			var kode: String = String(_tujuan_cur.get("kode_ruang", _tujuan_cur.get("ruang", "")))
			if k3 != null:
				kode = "%d m" % maxi(1, roundi(cam.global_position.distance_to(p3)))
			var warna := Color(1.0, 0.8, 0.3, 0.95)
			if di_dalam:
				var r: float = 11.0
				var poly := PackedVector2Array([tampil + Vector2(0, -r), tampil + Vector2(r, 0), tampil + Vector2(0, r), tampil + Vector2(-r, 0)])
				_overlay.draw_colored_polygon(poly, Color(warna.r, warna.g, warna.b, 0.35))
				_overlay.draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), warna, 3.0)
			else:
				var n := Vector2(-arah.y, arah.x)
				var poly2 := PackedVector2Array([tampil + arah * 14.0, tampil - arah * 8.0 + n * 10.0, tampil - arah * 8.0 - n * 10.0])
				_overlay.draw_colored_polygon(poly2, warna)
			if kode != "":
				var fs: int = _fsz(0.8)
				var sz: Vector2 = font.get_string_size(kode, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
				var tp: Vector2 = tampil + Vector2(-sz.x * 0.5, -18.0 if di_dalam else 30.0)
				tp.x = clampf(tp.x, 4.0, v.x - sz.x - 4.0)
				tp.y = clampf(tp.y, sz.y, v.y - 4.0)
				_overlay.draw_string(font, tp + Vector2(1, 1), kode, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.9))
				_overlay.draw_string(font, tp, kode, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, warna)


# =============================================================== proses per bingkai
func _process(delta: float) -> void:
	var jeda: bool = get_tree().paused
	if not jeda:
		_tanpa_perubahan += delta
		if _tanpa_perubahan >= 90.0 and not _ikon_buku_sudah and not _tujuan_cur.is_empty():
			_munculkan_ikon_buku()
		_ikon_buku_t = maxf(0.0, _ikon_buku_t - delta)
		_pesan_t = maxf(0.0, _pesan_t - delta)
		_bahaya_t = maxf(0.0, _bahaya_t - delta)
		_mesin_t = maxf(0.0, _mesin_t - delta)
		arah_t = maxf(0.0, arah_t - delta)
		_k2_t = maxf(0.0, _k2_t - delta)
		_ketik_daftar(_takarir_aktif, delta)
		_ketik_daftar(_toast_aktif, delta)
		for i in 4:
			_tepi_t[i] = maxf(0.0, _tepi_t[i] - delta)
		if _antri_takarir.size() > 0:
			var a: Array = _antri_takarir.pop_front()
			_tampil_takarir(a[0], a[1], a[2])
		if _antri_toast.size() > 0 and _bahaya_t <= 0.0:
			var t: Array = _antri_toast.pop_front()
			_tampil_toast(t[0], t[1])
		_lacak_t -= delta
		if _lacak_t <= 0.0:
			_lacak_t = 0.3
			_lacak_ruang()
	_pesan_lbl.text = _pesan_lbl.text if _pesan_t > 0.0 else ""
	_pesan_lbl.visible = _pesan_t > 0.0
	# tepi bahaya: berkedip lembut, atau tetap bila kilatan dikurangi
	for i in 4:
		var a2: float = 0.0
		if _tepi_t[i] > 0.0:
			a2 = 0.55 if bool(opsi.kilat_kurang) else 0.25 + 0.3 * absf(sin(_tepi_t[i] * 7.0))
		_tepi[i].self_modulate = Color(1, 0.3, 0.2, a2)
	_refresh_k2()
	_refresh_mesin_ringan()
	_prompt_lbl.text = _prompt_teks()
	_prompt_lbl.visible = _prompt_lbl.text != "" and not is_modal() and not _sentuh_aktif()
	_hint_ikon()
	_ukur_semua_pelat()
	if _banner.visible:                                    # tinggi mengikuti teks sesudah lebarnya diketahui
		_banner.size.y = _banner.get_combined_minimum_size().y
	_naikkan_bawah()
	_overlay.queue_redraw()


## kolom bawah tumbuh ke atas dari tepi bawah layar (tidak pernah keluar layar)
func _naikkan_bawah() -> void:
	var v: Vector2 = _layar()
	var m: float = 12.0 if v.y > 500.0 else 6.0
	var tinggi: float = _bottom_col.get_combined_minimum_size().y
	_bottom_col.size = Vector2(_bottom_col.size.x, tinggi)
	_bottom_col.position.y = v.y - m - tinggi
	_kiri_bawah.size = Vector2(v.x * 0.24, _kiri_bawah.get_combined_minimum_size().y)
	_kiri_bawah.position = Vector2(m, v.y - m - _kiri_bawah.size.y)


func _refresh_mesin_ringan() -> void:
	if int(Engine.get_process_frames()) % 15 == 0:
		_refresh_mesin()


func _ketik_daftar(daftar: Array, delta: float) -> void:
	var i: int = daftar.size() - 1
	while i >= 0:
		var e: Array = daftar[i]
		e[1] = float(e[1]) - delta
		if float(e[1]) <= 0.0:
			if is_instance_valid(e[0]):
				(e[0] as Node).queue_free()
			daftar.remove_at(i)
		i -= 1


func _hint_ikon() -> void:
	if _ikon_buku_t > 0.0 and not _tujuan_cur.is_empty():
		var kedip: bool = bool(opsi.kilat_kurang) or int(_ikon_buku_t * 3.0) % 2 == 0
		var nama: String = "Bantu" if _sentuh_aktif() else _nama_tombol("nv2_bantuan")
		_hint_lbl.text = "%s Petunjuk tersedia (%s)" % ["[Buku]" if kedip else "      ", nama]
	elif not _tujuan_cur.is_empty():
		_render_hint_diam()


func _render_hint_diam() -> void:
	if _sentuh_aktif():
		_hint_lbl.text = "Petunjuk %d/3 · ketuk Bantu" % bantuan_tingkat
	else:
		var p: String = "Tunjukkan jalan" if k3 != null and bantuan_tingkat >= 3 else "Petunjuk %d/3" % bantuan_tingkat
		_hint_lbl.text = "[%s] %s   [%s] Peta   [%s] Buku" % [_nama_tombol("nv2_bantuan"), p, _nama_tombol("nv2_peta"), _nama_tombol("nv2_buku")]


func _prompt_teks() -> String:
	if player == null:
		return ""
	var teks: String = ""
	var f: Variant = player.get("focus")
	if f != null and f is Object and (f as Object).get("prompt") != null:
		teks = String((f as Object).get("prompt"))
	elif player.get("interact_prompt") != null:
		teks = String(player.get("interact_prompt"))
	if teks == "":
		return ""
	var alasan: Variant = player.get("focus_reason")
	if alasan != null and String(alasan) != "":
		return String(alasan)
	if _sentuh_aktif():
		return teks
	return "[%s] %s" % [_nama_tombol("interaksi"), teks]


func _lacak_ruang() -> void:
	if session != null:
		var d: Variant = session.get("ruang_dilewati")
		if d is Array:
			for k in d:
				visited[String(k)] = true
	if k3 != null and k3.dunia.ruang != "":
		visited[k3.dunia.ruang] = true
		ruang_kini = k3.dunia.ruang
	elif player is Node3D:
		var pos: Vector3 = (player as Node3D).global_position
		var dek: String = NV2Denah.dek_dari_y(pos.y)
		var kode: String = NV2Denah.ruang_di(dek, pos.x, pos.z)
		if kode != "":
			visited[kode] = true
			ruang_kini = kode
	_sisa = k3.k.sisa_barang() if k3 != null and k3.k != null else {}


func tujuan_teks() -> String:
	return _tujuan_lbl.text if _obj_box.visible else ""


# =============================================================== tumpukan panel
func is_modal() -> bool:
	return not _stack.is_empty()


func ada_panel(nama: String = "") -> bool:
	if nama == "":
		return not _stack.is_empty()
	for e in _stack:
		if String(e.nama) == nama:
			return true
	return false


func panel_atas() -> String:
	return String(_stack.back().nama) if not _stack.is_empty() else ""


func _dorong(nama: String, node: Control) -> void:
	if not _stack.is_empty():
		(_stack.back().node as Control).visible = false
	_modal_root.add_child(node)
	_atur_margin(node)
	_stack.append({"nama": nama, "node": node})
	_sinkron_modal()


func tutup_atas() -> void:
	if _stack.is_empty():
		return
	var e: Dictionary = _stack.pop_back()
	var n: Control = e.node
	n.visible = false
	if n.get_parent() != null:
		n.get_parent().remove_child(n)
	n.queue_free()
	_batalkan_permintaan(String(e.nama))
	if not _stack.is_empty():
		(_stack.back().node as Control).visible = true
	_sinkron_modal()


func tutup_semua() -> void:
	while not _stack.is_empty():
		tutup_atas()


## Menutup panel membatalkan permintaan yang tertunda (konfirmasi, pemetaan ulang, langkah keputusan).
func _batalkan_permintaan(nama: String) -> void:
	_remap_aksi = ""
	_remap_lbl = null
	if nama == "keputusan":
		if not _keputusan_selesai and session != null and session.has_method("minta_interaksi") and _keputusan_jenis != "":
			var titik: String = "C04_LUNCUR" if _keputusan_jenis == "E01" else "C04_DARURAT"
			session.call("minta_interaksi", titik, "batal")
		_keputusan_langkah = 0
		_keputusan_jenis = ""


func _sinkron_modal() -> void:
	var buka: bool = not _stack.is_empty()
	_modal_root.mouse_filter = Control.MOUSE_FILTER_STOP if buka else Control.MOUSE_FILTER_IGNORE
	if buka:
		if not _kami_jeda:
			_kami_jeda = true
			_mouse_sebelum = Input.mouse_mode
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if touch != null:
			(touch as NV2Touch).release_all()
	else:
		if _kami_jeda:
			_kami_jeda = false
			get_tree().paused = false
			if _mouse_sebelum == Input.MOUSE_MODE_CAPTURED and not _sentuh_aktif():
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			# tombol pemicu yang masih tertahan tidak boleh langsung bereaksi di dunia
			for a in AKSI_UI:
				Input.action_release(a)
	panel_berubah.emit(buka)


## Rangka panel: {root, body (di dalam scroll), head, foot}
## jenis: "baja" = pelat menu, "jilid" = buku berlidah pembatas dengan halaman kertas, "jepit" = laporan di papan jepit
func _cangkang(judul: String, tutup: String = "Tutup", jenis: String = "baja", lebar: float = 720.0) -> Dictionary:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0.01, 0.015, 0.74)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	var mc := MarginContainer.new()
	mc.name = "margin"
	mc.set_anchors_preset(Control.PRESET_FULL_RECT)
	mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mc)
	var kecil: bool = _layar().y < 500.0
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Gaya.panel(kecil) if jenis == "baja" else (Gaya.jilid(kecil) if jenis == "jilid" else Gaya.kotak("papan_jepit", 24, [10, 8, 10, 8] if kecil else [24, 34, 24, 18], true)))
	mc.add_child(pc)
	root.set_meta("maks", Vector2(lebar, 660.0))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0 if jenis == "jilid" else (6 if kecil else 12))
	pc.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4 if jenis == "jilid" else 6)
	var wadah: Container = vb
	var halaman: PanelContainer = null
	if jenis != "baja":                                    # halaman kertas: tinta gelap, tombol tercetak
		halaman = PanelContainer.new()
		halaman.add_theme_stylebox_override("panel", Gaya.kertas(kecil) if jenis == "jilid" else Gaya.lembar(kecil))
		if jenis == "jepit" and not kecil:
			(halaman.get_theme_stylebox("panel") as StyleBoxTexture).content_margin_top = 46     # di bawah penjepit
		halaman.size_flags_vertical = Control.SIZE_EXPAND_FILL
		halaman.set_meta("kertas", true)
		if jenis == "jilid":
			vb.add_child(head)
		vb.add_child(halaman)
		wadah = VBoxContainer.new()
		wadah.add_theme_constant_override("separation", 6)
		halaman.add_child(wadah)
	if jenis != "jilid":
		wadah.add_child(head)
	if judul != "":
		var t := _lbl(head, judul, 1.3, PUTIH if jenis != "jilid" else Color(0.86, 0.80, 0.62), false)
		t.add_theme_font_override("font", Gaya.fon(800))
		if jenis == "jilid":
			var renggang := Control.new()
			renggang.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			renggang.mouse_filter = Control.MOUSE_FILTER_IGNORE
			head.add_child(renggang)
		else:
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t.clip_text = true
			var garis := ColorRect.new()                   # garis bawah judul
			garis.color = Color(Gaya.TINTA, 0.7) if halaman != null else Color(0.98, 0.74, 0.30, 0.8)
			garis.custom_minimum_size.y = 2
			garis.mouse_filter = Control.MOUSE_FILTER_IGNORE
			wadah.add_child(garis)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	wadah.add_child(sc)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	if halaman != null or not kecil:                      # isi tidak menempel ke batang gulir
		var jarak := MarginContainer.new()
		jarak.add_theme_constant_override("margin_right", 10)
		jarak.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(jarak)
		jarak.add_child(body)
	else:
		sc.add_child(body)
	var foot := HFlowContainer.new()
	foot.add_theme_constant_override("h_separation", 8)
	foot.add_theme_constant_override("v_separation", 6)
	foot.alignment = FlowContainer.ALIGNMENT_END
	vb.add_child(foot)
	if tutup != "":
		var tb := _tombol(head, tutup, func() -> void: tutup_atas())
		tb.name = "tutup"
		if jenis == "jilid":
			tb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if jenis == "jilid" and not kecil:
		(halaman.get_theme_stylebox("panel") as StyleBoxTexture).content_margin_left = 46
		var cincin := Control.new()                        # cincin jilid di tepi kiri halaman
		cincin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cincin.draw.connect(func() -> void: Gaya.cincin(cincin, -cincin.position, halaman.size.y))
		halaman.add_child(cincin)
	elif jenis == "jepit" and not kecil:
		var jepit := TextureRect.new()                     # penjepit logam di tengah atas papan
		jepit.texture = Gaya.tek("penjepit")
		jepit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(jepit)
		var letak := func() -> void: jepit.position = pc.global_position - root.global_position + Vector2((pc.size.x - 360.0) / 2.0, -26.0)
		pc.resized.connect(letak)
		root.ready.connect(func() -> void: letak.call_deferred(), CONNECT_ONE_SHOT)
	elif jenis == "baja":
		root.set_meta("isi", body)
		body.minimum_size_changed.connect(func() -> void:
			if is_instance_valid(root) and root.is_inside_tree():
				_atur_margin.call_deferred(root))
	return {"root": root, "body": body, "head": head, "foot": foot, "scroll": sc}


# =============================================================== masukan
func _aksi_ui(event: InputEvent) -> String:
	for a in AKSI_UI:
		if InputMap.has_action(a) and event.is_action_pressed(a, false):
			return a
	for a2 in ALIAS_V1:
		var v1: String = ALIAS_V1[a2]
		if InputMap.has_action(v1) and event.is_action_pressed(v1, false):
			return a2
	return ""


func _input(event: InputEvent) -> void:
	if _remap_aksi != "":
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
			get_viewport().set_input_as_handled()
			_selesai_remap(event as InputEventKey)
		return
	var a: String = _aksi_ui(event)
	if a == "":
		return
	get_viewport().set_input_as_handled()
	_tangani_aksi(a)


func _tangani_aksi(a: String) -> void:
	var atas: String = panel_atas()
	var buku_boleh: bool = atas == "" or atas in ["buku", "jeda"]
	match a:
		"nv2_jeda":
			if atas in ["akhir", "mati"]:
				return
			if atas != "":
				tutup_atas()
			else:
				buka_jeda()
		"nv2_peta":
			if not buku_boleh:
				return
			if atas == "buku" and _buku_tab == "peta":
				tutup_atas()
			else:
				buka_buku("peta")
		"nv2_jurnal":
			if not buku_boleh:
				return
			if atas == "buku" and _buku_tab == "catatan":
				tutup_atas()
			else:
				buka_buku("catatan")
		"nv2_buku":
			if atas == "":          # Tab dipakai untuk pindah fokus di dalam panel
				buka_buku("tujuan")
		"nv2_bantuan":
			if atas == "" or atas == "buku":
				minta_bantuan()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if touch != null:
			(touch as NV2Touch).release_all()
		_remap_aksi = ""
		if panel_atas() == "keputusan":
			tutup_atas()      # kehilangan fokus membatalkan, tidak pernah menyetujui
		elif _stack.is_empty() and session != null:
			buka_jeda()       # tampilkan Lanjutkan saat kembali


# =============================================================== buku
func buka_buku(tab: String = "tujuan") -> void:
	if ada_panel("buku"):
		if panel_atas() != "buku":
			return
		_buku_tab = tab
		_isi_buku()
		return
	_buku_tab = tab
	var s := _cangkang("Buku", "Tutup", "jilid", 1120.0)
	var head: HBoxContainer = s.head
	var daftar: Array = [["tujuan", "Tujuan"], ["peta", "Peta"], ["catatan", "Catatan"]]
	_buku_tabbtn.clear()
	var idx: int = 1
	for d in daftar:
		var kunci: String = d[0]
		var b := _tombol(head, d[1], func() -> void:
			_buku_tab = kunci
			_isi_buku())
		b.toggle_mode = false
		b.size_flags_vertical = Control.SIZE_SHRINK_END
		b.theme_type_variation = &"Tab"
		head.move_child(b, idx)
		idx += 1
		_buku_tabbtn[kunci] = b
	_buku_body = s.body
	_dorong("buku", s.root)
	_isi_buku()
	_fokus.call_deferred(_buku_tabbtn[tab])


func _isi_buku() -> void:
	if _buku_body == null or not is_instance_valid(_buku_body):
		return
	for c in _buku_body.get_children():
		_buku_body.remove_child(c)
		c.queue_free()
	for k in _buku_tabbtn:
		var b: Button = _buku_tabbtn[k]
		b.text = ("● " if k == _buku_tab else "") + String({"tujuan": "Tujuan", "peta": "Peta", "catatan": "Catatan"}[k])
		b.theme_type_variation = &"TabAktif" if k == _buku_tab else &"Tab"
	match _buku_tab:
		"tujuan":
			_isi_tujuan(_buku_body)
		"peta":
			_isi_peta(_buku_body)
		_:
			_isi_catatan(_buku_body)


func _isi_tujuan(body: VBoxContainer) -> void:
	var t: Dictionary = _tujuan_cur
	if t.is_empty() or _akhir_id != "":
		_lbl(body, "Tidak ada tujuan aktif.", 1.0, ABU)
		return
	var kode: String = String(t.get("kode_ruang", t.get("ruang", "")))
	_lbl(body, "Apa yang harus kulakukan?", 0.8, ABU)
	if t.has("nama_ruang"):
		_lbl(body, "%s  ·  %s" % [String(t["nama_ruang"]), PetaGambar.wilayah(kode)], 0.95, AMBER)
		kode = ""
	_lbl(body, ("%s  %s" % [kode, String(t.get("tujuan", ""))]).strip_edges(), 1.2, PUTIH)
	if String(t.get("proses", "")) != "":
		_lbl(body, String(t.proses), 0.9, HIJAU)
	for i in range(1, bantuan_tingkat + 1):
		_lbl(body, _teks_bantuan(i), 0.95, BIRU)
	var habis: String = "Tunjukkan jalan" if k3 != null else "Semua petunjuk terbuka"
	var bt := _tombol(body, "Petunjuk berikutnya (%d/3)" % bantuan_tingkat if bantuan_tingkat < 3 else habis, func() -> void: minta_bantuan())
	bt.disabled = bantuan_tingkat >= 3 and k3 == null
	_tombol(body, "Apa yang sudah kutahu?", func() -> void:
		_ringkasan_buka = not _ringkasan_buka
		_isi_buku())
	if _ringkasan_buka:
		var n: int = 0
		var utama: Array = []
		for e in _daftar_jurnal():
			if String(e.get("jenis", "")) == "utama":
				utama.append(e)
		var i: int = utama.size() - 1
		while i >= 0 and n < 3:
			var e2: Dictionary = utama[i]
			_lbl(body, "%s · %s" % [String(e2.get("judul", "")), String(e2.get("ringkas", ""))], 0.9, ABU)
			n += 1
			i -= 1
		if n == 0:
			_lbl(body, "Belum ada catatan.", 0.9, ABU)
	_lbl(body, _status_kabin(String(t.get("ruang", ""))), 0.85, AMBER)


func _status_kabin(ruang: String) -> String:
	if session == null or not session.has_method("keadaan_mesin") or ruang not in ["C03", "C04"]:
		return ""
	var kait: String = String(session.call("keadaan_mesin", "KAIT_PETI2"))
	var rak: String = String(session.call("keadaan_mesin", "RAK_KABIN"))
	var bagian: Array[String] = []
	if kait != "":
		bagian.append("Kait bebas" if kait.to_lower() == "bebas" else "Kait macet")
	if rak.to_lower() == "terkunci":
		bagian.append("Koper terkunci")
	return "Kapal: " + " · ".join(bagian) if not bagian.is_empty() else ""


func _isi_peta(body: VBoxContainer) -> void:
	_deck_peta = PetaGambar.lantai_dari(_deck_peta)
	var ruang: String = String(_tujuan_cur.get("ruang", "")) if _akhir_id == "" else ""
	var disini: String = data_peta().get("lantai", "")
	var tuju: Array = PetaGambar.lantai_ruang(ruang)
	var sempit: bool = _layar().x < 900.0
	var baris := HBoxContainer.new()
	baris.add_theme_constant_override("separation", 6)
	body.add_child(baris)
	for d: String in PetaGambar.LANTAI:
		var ket: Array[String] = []
		if d == disini:
			ket.append("kamu")
		if d in tuju:
			ket.append("tujuan")
		var judul: String = {"A": "Atas", "B": "Tengah", "C": "Bawah"}[d] if sempit else "Lantai " + String({"A": "atas", "B": "tengah", "C": "bawah"}[d])
		var b := _tombol(baris, ("● " if d == _deck_peta else "") + judul + ("  (%s)" % ", ".join(ket) if not ket.is_empty() and not sempit else ""), func() -> void:
			_deck_peta = d
			_isi_buku())
		b.custom_minimum_size.x = 96
	var renggang := Control.new()
	renggang.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	baris.add_child(renggang)
	for x: Array in [["−", 1.0 / 1.4], ["+", 1.4]]:
		var bz := _tombol(baris, x[0], func() -> void: _denah.perbesar(x[1]))
		bz.custom_minimum_size.x = 48
		bz.tooltip_text = "Perkecil" if x[1] < 1.0 else "Perbesar"
		bz.accessibility_name = bz.tooltip_text
	if k3 != null and bantuan_tingkat >= 2 and k3_jejak != null:
		_jalur_peta = k3_jejak.jalur()
	else:
		_jalur_peta = PackedVector3Array()
	_denah = NV2Denah.new()
	_denah.deck = _deck_peta
	_denah.data = data_peta
	_denah.font_skala = float(opsi.teks)
	_denah.custom_minimum_size = Vector2(0, clampf(_layar().y * 0.61, 150.0, 640.0))
	_denah.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_denah)
	var kata: String = String((PetaGambar.NAMA_SAYAP if k3 != null else PetaGambar.NAMA_LANTAI)[_deck_peta])
	if ruang != "":
		kata = "Tujuan: %s, %s.   %s" % [PetaGambar.nama(ruang), PetaGambar.wilayah(ruang), String(_tujuan_cur.get("tujuan", ""))]
	_lbl(body, kata, 0.9, AMBER)


## Isian kedua peta: tempat pemain, ruang yang sudah didatangi, tujuan, keadaan pintu, dan barang yang tertinggal.
func data_peta() -> Dictionary:
	var o := {"sayap": k3 != null, "lewat": visited, "disini": ruang_kini, "target": String(_tujuan_cur.get("ruang", "")) if _akhir_id == "" else "",
		"sisa": _sisa, "buka": _pintu_buka, "jalur3": _jalur_peta if is_modal() else PackedVector3Array()}
	if player is Node3D:
		var p: Vector3 = (player as Node3D).global_position
		o["pemain"] = {"pos": p, "yaw": (player as Node3D).global_rotation.y}
		o["lantai"] = PetaGambar.lantai_di(p.y - 1.05)
	return o


func _pintu_buka(p: Array) -> bool:
	if String(p[6]) != "":
		return k3 == null or k3.k == null or k3.k.pintu_terbuka(p[6])
	return String(p[7]) == "" or session == null or not session.has_method("keadaan_mesin") or String(session.call("keadaan_mesin", p[7])) == "terbuka"


func _awal_deck_peta() -> void:
	_deck_peta = data_peta().get("lantai", "A")


func _muat_jurnal_db() -> void:
	_baca_jurnal("res://data/nv2/jurnal_nv2.json", _jurnal_db)
	_baca_jurnal("res://data/nv3/jurnal_k3.json", _jurnal_k3)


func _baca_jurnal(jalur: String, ke: Dictionary) -> void:
	ke.clear()
	var f := FileAccess.open(jalur, FileAccess.READ)
	if f == null:
		return
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		for e in (d as Dictionary).get("entri", []):
			ke[String((e as Dictionary).get("id", ""))] = e


func _gabung_entri(x: Variant) -> Dictionary:
	if x is Dictionary:
		var id: String = String((x as Dictionary).get("id", ""))
		var dasar: Dictionary = (_jurnal_db.get(id, {}) as Dictionary).duplicate()
		dasar.merge(x as Dictionary, true)
		return _teks_kampanye(id, dasar)
	return _teks_kampanye(String(x), (_jurnal_db.get(String(x), {"id": String(x)}) as Dictionary).duplicate())


func _teks_kampanye(id: String, e: Dictionary) -> Dictionary:
	if k3 != null and _jurnal_k3.has(id):
		e.merge(_jurnal_k3[id] as Dictionary, true)
	return e


## Hanya entri yang sudah terbuka menurut sesi. Judul yang belum ditemukan tidak pernah dibaca dari basis data.
func _daftar_jurnal() -> Array:
	var r: Array = []
	if session == null or not session.has_method("jurnal"):
		return r
	for x in session.call("jurnal"):
		r.append(_gabung_entri(x))
	if k3 != null:
		r.append_array(k3.entri_buku())
	return r


func _isi_catatan(body: VBoxContainer) -> void:
	var daftar: Array = _daftar_jurnal()
	var v: Vector2 = _layar()
	var sempit: bool = v.x < 760.0
	if daftar.is_empty():
		_lbl(body, "Belum ada catatan. Temuan akan muncul di sini.", 1.0, ABU)
		return
	var pilih: String = _jurnal_terakhir
	var detail_mode: bool = sempit and pilih != "" and bool(body.get_meta("detail", false))
	var kolom: BoxContainer = HBoxContainer.new() if not sempit else VBoxContainer.new()
	kolom.add_theme_constant_override("separation", 10)
	kolom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(kolom)
	var kiri := VBoxContainer.new()
	kiri.add_theme_constant_override("separation", 4)
	kiri.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kiri.size_flags_stretch_ratio = 0.8
	var kanan := VBoxContainer.new()
	kanan.add_theme_constant_override("separation", 6)
	kanan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kanan.size_flags_stretch_ratio = 1.2
	var lembar := PanelContainer.new()                     # catatan yang dibaca: lembar lepas di atas halaman
	lembar.add_theme_stylebox_override("panel", Gaya.lembar(v.y < 500.0))
	lembar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lembar.size_flags_stretch_ratio = 1.5
	lembar.add_child(kanan)
	kolom.add_child(kiri)
	kiri.visible = not (sempit and detail_mode)
	if not sempit or detail_mode:
		kolom.add_child(lembar)
	else:
		lembar.queue_free()
	if pilih != "":
		_tombol(kiri, "Bacaan terakhir", func() -> void:
			body.set_meta("detail", true)
			_isi_buku())
	var grup: Array = [["utama", "Bukti utama"], ["pribadi", "Lembar pribadi"], ["fasilitas", "Fasilitas"], ["makhluk", "Makhluk"], ["jejak", "Jejak kegiatan"], ["pita", "Rekaman stasiun"], ["epilog", "Akhir"]]
	for g in grup:
		var ada: bool = false
		for e in daftar:
			if String(e.get("jenis", "")) != String(g[0]):
				continue
			if not ada:
				ada = true
				_lbl(kiri, String(g[1]), 0.8, AMBER)
			var id: String = String(e.get("id", ""))
			var tanda: String = ""
			if String(g[0]) == "pribadi":
				tanda = "  (dibaca)" if bool(e.get("dibaca", false)) else "  (belum dibaca)"
			var b := _tombol(kiri, "%s · %s%s" % [id, String(e.get("judul", "")), tanda], func() -> void:
				_pilih_entri(id)
				body.set_meta("detail", true)
				_isi_buku())
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.clip_text = true
	if not sempit or detail_mode:
		if sempit:
			_tombol(kanan, "← Daftar catatan", func() -> void:
				body.set_meta("detail", false)
				_isi_buku())
		var e2: Dictionary = _gabung_entri(pilih) if pilih != "" else {}
		for e3 in daftar:
			if String(e3.get("id", "")) == pilih:
				e2 = e3
		if e2.is_empty() or not _ada_di(daftar, pilih):
			_lbl(kanan, "Pilih satu catatan.", 0.95, ABU)
		else:
			_lbl(kanan, String(e2.get("judul", "")), 1.2, PUTIH)
			var garis := ColorRect.new()
			garis.color = Color(Gaya.TINTA, 0.6)
			garis.custom_minimum_size.y = 1.5
			garis.mouse_filter = Control.MOUSE_FILTER_IGNORE
			kanan.add_child(garis)
			var sumber: String = String(e2.get("sumber", ""))
			var tag: String = "REKAMAN · " if sumber.to_lower().contains("rekaman") else ""
			_lbl(kanan, "%s%s  ·  ditemukan di %s" % [tag, sumber, String(e2.get("lokasi", ""))], 0.8, AMBER)
			_lbl(kanan, String(e2.get("ringkas", "")), 0.9, HIJAU)
			_rtl(kanan, String(e2.get("teks", "")), 0.95, PUTIH)


func _ada_di(daftar: Array, id: String) -> bool:
	for e in daftar:
		if String(e.get("id", "")) == id:
			return true
	return false


func _pilih_entri(id: String) -> void:
	_jurnal_terakhir = id
	if id.begins_with("P0") and session != null and session.has_method("jurnal_dibaca"):
		session.call("jurnal_dibaca", id)


# =============================================================== jeda dan pengaturan
func buka_jeda() -> void:
	if ada_panel("jeda"):
		return
	var s := _cangkang("Jeda", "", "baja", 480.0)
	var body: VBoxContainer = s.body
	if simpan_gagal_aktif:
		_lbl(body, "Progres belum tersimpan. Coba lagi sebelum keluar.", 0.95, MERAH)
		_tombol(body, "Coba lagi", _coba_simpan)
	var lanjut := _tombol(body, "Lanjutkan", func() -> void: tutup_atas())
	_tombol(body, "Tujuan dan petunjuk", func() -> void: buka_buku("tujuan"))
	_tombol(body, "Peta", func() -> void: buka_buku("peta"))
	_tombol(body, "Catatan", func() -> void: buka_buku("catatan"))
	_tombol(body, "Pengaturan", func() -> void: buka_pengaturan())
	_tombol(body, "Muat terakhir tersimpan", func() -> void:
		_konfirmasi("Muat terakhir tersimpan?", "Kemajuan sesudah simpanan terakhir akan hilang.", "Muat", func() -> void: _muat_slot(slot_aktif)))
	_tombol(body, "Keluar", func() -> void:
		_konfirmasi("Keluar dari permainan?", "Tindakan yang tuntas sudah tersimpan. Posisi sejak titik aman terakhir tidak.", "Keluar", func() -> void: get_tree().quit()))
	_dorong("jeda", s.root)
	_fokus.call_deferred(lanjut)
	_awal_deck_peta()


func _konfirmasi(judul: String, teks: String, label_ok: String, cb: Callable) -> void:
	var s := _cangkang(judul, "", "baja", 640.0)
	_lbl(s.body, teks, 1.0, PUTIH)
	var batal := _tombol(s.foot, "Batal", func() -> void: tutup_atas())
	_tombol_aman(s.foot, label_ok, func() -> void:
		tutup_atas()
		cb.call())
	_dorong("konfirmasi", s.root)
	_fokus.call_deferred(batal)


func _muat_slot(slot: int) -> void:
	if session == null or not session.has_method("muat"):
		return
	var r: Variant = session.call("muat", slot)
	var ok: bool = (r is Dictionary and bool((r as Dictionary).get("ok", false))) or (r is bool and bool(r))
	if ok:
		_akhir_id = ""
		tutup_semua()
		if session.has_method("tujuan"):
			_pada_tujuan(session.call("tujuan"))
	else:
		var pesan: String = String((r as Dictionary).get("pesan", "Gagal memuat.")) if r is Dictionary else "Gagal memuat."
		_pesan(pesan, 4.0)
		_pada_toast(pesan, "peringatan")


func buka_pengaturan() -> void:
	if ada_panel("pengaturan"):
		return
	var s := _cangkang("Pengaturan", "Kembali", "baja", 820.0)
	var body: VBoxContainer = s.body
	_lbl(body, "Permainan", 0.9, AMBER)
	var ob := OptionButton.new()
	for i in MODE_NAMA.size():
		ob.add_item("Kesulitan: %s" % MODE_NAMA[i])
	if session != null:
		ob.select(clampi(int(session.get("mode")), 0, 2))
	ob.custom_minimum_size.y = 48
	ob.add_theme_font_size_override("font_size", _fsz(1.0))
	ob.item_selected.connect(func(i: int) -> void:
		if session != null:
			session.set("mode", i)
		_pada_toast("Kesulitan: %s (berlaku untuk bahaya berikutnya)" % MODE_NAMA[i], "info"))
	body.add_child(ob)
	_reg.append([ob, 1.0])
	_centang(body, "Takarir untuk bunyi", bool(opsi.takarir), func(v: bool) -> void:
		opsi.takarir = v
		_terapkan_dan_simpan())
	_centang(body, "Tanda pada benda yang bisa dipakai", bool(opsi.tanda), func(v: bool) -> void:
		opsi.tanda = v
		_terapkan_dan_simpan())
	_centang(body, "Selalu tunjukkan jalan ke tujuan (kampanye)", bool(opsi.get("jejak_selalu", false)), func(v: bool) -> void:
		opsi.jejak_selalu = v
		_terapkan_dan_simpan())
	_centang(body, "Kurangi kilatan dan guncangan", bool(opsi.kilat_kurang), func(v: bool) -> void:
		opsi.kilat_kurang = v
		_terapkan_dan_simpan())
	var ot := OptionButton.new()
	for p in ["Ukuran teks 100%", "Ukuran teks 125%", "Ukuran teks 150%"]:
		ot.add_item(p)
	ot.select(0 if float(opsi.teks) < 1.1 else (1 if float(opsi.teks) < 1.4 else 2))
	ot.custom_minimum_size.y = 48
	ot.add_theme_font_size_override("font_size", _fsz(1.0))
	ot.item_selected.connect(func(i: int) -> void:
		opsi.teks = [1.0, 1.25, 1.5][i]
		_terapkan_dan_simpan())
	body.add_child(ot)
	_reg.append([ot, 1.0])
	_geser(body, "Volume", 0.0, 1.0, float(opsi.volume), func(v: float) -> void:
		opsi.volume = v
		_terapkan_dan_simpan())
	_geser(body, "Sensitivitas pandang", 0.5, 2.0, float(opsi.sens), func(v: float) -> void:
		opsi.sens = v
		_terapkan_dan_simpan())
	_lbl(body, "Sentuh", 0.9, AMBER)
	_centang(body, "Paksa kontrol sentuh", bool(opsi.paksa_sentuh), func(v: bool) -> void:
		opsi.paksa_sentuh = v
		_terapkan_dan_simpan())
	_geser(body, "Ukuran tombol", 0.8, 1.4, float(opsi.touch_skala), func(v: float) -> void:
		opsi.touch_skala = v
		_terapkan_dan_simpan())
	_geser(body, "Sensitivitas geser", 0.5, 2.0, float(opsi.touch_sens), func(v: float) -> void:
		opsi.touch_sens = v
		_terapkan_dan_simpan())
	_centang(body, "Getar", bool(opsi.getar), func(v: bool) -> void:
		opsi.getar = v
		_terapkan_dan_simpan())
	_lbl(body, "Kontrol (pilih Ubah, lalu tekan tombol baru)", 0.9, AMBER)
	for k in KONTROL_BISA_UBAH:
		var aksi: String = k[0]
		var baris := HBoxContainer.new()
		baris.add_theme_constant_override("separation", 8)
		body.add_child(baris)
		var nm := _lbl(baris, String(k[1]), 0.95, PUTIH, false)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tb := _lbl(baris, _nama_tombol(aksi), 0.95, HIJAU, false)
		tb.custom_minimum_size.x = 90
		var ub := _tombol(baris, "Ubah", func() -> void:
			_remap_aksi = aksi
			_remap_lbl = tb
			tb.text = "Tekan tombol…")
		ub.custom_minimum_size.x = 96
	_dorong("pengaturan", s.root)


func _centang(parent: Node, teks: String, nilai: bool, cb: Callable) -> void:
	var c := CheckButton.new()
	c.text = teks
	c.button_pressed = nilai
	c.custom_minimum_size.y = 48
	c.add_theme_font_size_override("font_size", _fsz(1.0))
	c.toggled.connect(cb)
	parent.add_child(c)
	_reg.append([c, 1.0])


func _geser(parent: Node, teks: String, lo: float, hi: float, nilai: float, cb: Callable) -> void:
	var l := _lbl(parent, teks, 0.95, PUTIH)
	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = (hi - lo) / 40.0
	sl.value = nilai
	sl.custom_minimum_size.y = 36
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.value_changed.connect(cb)
	parent.add_child(sl)
	l.text = teks


func _selesai_remap(ev: InputEventKey) -> void:
	var aksi: String = _remap_aksi
	var lbl: Label = _remap_lbl
	_remap_aksi = ""
	_remap_lbl = null
	var kode: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
	if kode == KEY_ESCAPE:
		if lbl != null and is_instance_valid(lbl):
			lbl.text = _nama_tombol(aksi)
		return
	# periksa benturan dengan aksi lain di daftar dan aksi gerak
	var semua: Array = []
	for k in KONTROL_BISA_UBAH:
		semua.append(k[0])
	for g in ["maju", "mundur", "kiri", "kanan", "lari", "jongkok", "lompat", "nv2_jeda"]:
		semua.append(g)
	for lain in semua:
		if lain == aksi or not InputMap.has_action(lain):
			continue
		for e in InputMap.action_get_events(lain):
			if e is InputEventKey and ((e as InputEventKey).physical_keycode == kode or (e as InputEventKey).keycode == kode):
				if lbl != null and is_instance_valid(lbl):
					lbl.text = _nama_tombol(aksi)
				_pada_toast("Tombol %s sudah dipakai untuk %s" % [OS.get_keycode_string(kode), lain], "peringatan")
				return
	_ganti_tombol(aksi, kode)
	if lbl != null and is_instance_valid(lbl):
		lbl.text = _nama_tombol(aksi)
	_simpan_opsi()


func _ganti_tombol(aksi: String, kode: int) -> void:
	if not InputMap.has_action(aksi):
		InputMap.add_action(aksi)
	for e in InputMap.action_get_events(aksi):
		if e is InputEventKey:
			InputMap.action_erase_event(aksi, e)
	var ne := InputEventKey.new()
	ne.physical_keycode = kode as Key
	InputMap.action_add_event(aksi, ne)
	# nv2_x dan padanan V1 tetap sama agar nama tombol di layar konsisten
	var v1: String = String(ALIAS_V1.get(aksi, ""))
	if v1 != "" and InputMap.has_action(v1):
		for e2 in InputMap.action_get_events(v1):
			if e2 is InputEventKey:
				InputMap.action_erase_event(v1, e2)
		var n2 := InputEventKey.new()
		n2.physical_keycode = kode as Key
		InputMap.action_add_event(v1, n2)


func _terapkan_dan_simpan() -> void:
	_terapkan_opsi()
	_simpan_opsi()


func _terapkan_opsi() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(opsi.volume), 0.0001)))
	AudioServer.set_bus_mute(0, float(opsi.volume) <= 0.001)
	_terapkan_skala_teks()
	if player != null:
		var ms: Variant = player.get("mouse_sensitivity")
		if ms != null:
			if not player.has_meta("sens_dasar"):
				player.set_meta("sens_dasar", float(ms))
			player.set("mouse_sensitivity", float(player.get_meta("sens_dasar")) * float(opsi.sens))
	_terapkan_sentuh()
	if _tujuan_cur.size() > 0:
		_render_tujuan()


func _terapkan_sentuh() -> void:
	if touch == null:
		return
	var t: NV2Touch = touch as NV2Touch
	t.aktif_diizinkan = bool(opsi.paksa_sentuh) or OS.has_feature("android") or OS.has_feature("ios") or ("--touch" in OS.get_cmdline_user_args())
	t.skala = float(opsi.touch_skala)
	t.sens = float(opsi.touch_sens)
	t.getar = bool(opsi.getar)
	_layout()


func _jalur_opsi() -> String:
	var dir: String = OS.get_environment("NV2_SAVE_DIR")
	if dir == "":
		dir = "user://nv2"
	return dir.path_join("pengaturan_ui.cfg")


func _muat_opsi() -> void:
	var cf := ConfigFile.new()
	if cf.load(_jalur_opsi()) != OK:
		return
	for k in opsi.keys():
		if cf.has_section_key("ui", String(k)):
			opsi[k] = cf.get_value("ui", String(k))
	if cf.has_section("tombol"):
		for a in cf.get_section_keys("tombol"):
			_ganti_tombol(a, int(cf.get_value("tombol", a)))


func _simpan_opsi() -> void:
	var cf := ConfigFile.new()
	for k in opsi:
		cf.set_value("ui", String(k), opsi[k])
	for k2 in KONTROL_BISA_UBAH:
		var a: String = k2[0]
		for e in InputMap.action_get_events(a):
			if e is InputEventKey:
				cf.set_value("tombol", a, (e as InputEventKey).physical_keycode)
	var jalur: String = _jalur_opsi()
	DirAccess.make_dir_recursive_absolute(jalur.get_base_dir())
	opsi_tersimpan_ok = cf.save(jalur) == OK
	if not opsi_tersimpan_ok:
		_pada_toast("Pengaturan belum tersimpan.", "peringatan")


# =============================================================== keputusan akhir (CP8)
## jenis: "E01" (koper terkunci) atau "E02" (tanpa pengikat). Fokus awal selalu Batal. Menutup layar tidak meluncurkan kapal.
func buka_keputusan(jenis: String) -> void:
	if _keputusan_selesai or ada_panel("keputusan"):
		return
	_keputusan_jenis = jenis
	_keputusan_langkah = 1
	_bangun_keputusan()


func _bangun_keputusan() -> void:
	var lama: bool = ada_panel("keputusan")
	if lama:
		var e: Dictionary = _stack.pop_back()
		(e.node as Node).get_parent().remove_child(e.node)
		(e.node as Node).queue_free()
	var darurat: bool = _keputusan_jenis == "E02"
	var judul: String = "Tinjau risiko peluncuran" if darurat and _keputusan_langkah == 1 else ("Luncurkan tanpa pengikat?" if darurat else "Tutup palka dan luncurkan")
	var s := _cangkang(judul, "")
	var body: VBoxContainer = s.body
	if darurat and _keputusan_langkah == 1:
		var j17: Dictionary = _gabung_entri("J17")
		_lbl(body, "Koper belum terkunci.", 1.1, MERAH)
		_rtl(body, String(j17.get("teks", "Koper belum terkunci. Hentakan peluncuran akan merusak data sensor di dalamnya.")), 1.0, PUTIH)
		_lbl(body, "Yang hilang: data sensor lengkap. Yang tetap: daftar awak dan transkrip di catatan.", 0.95, AMBER)
		_lbl(body, "Batal mengembalikanmu ke kabin dengan semua barang.", 0.9, ABU)
	elif darurat:
		_lbl(body, "Arsip lengkap akan rusak. Peluncuran menutup akses ke stasiun dan tidak bisa dibatalkan.", 1.0, MERAH)
		_lbl(body, "Pilih Batal untuk kembali ke kabin.", 0.9, ABU)
	else:
		_lbl(body, "Dua kait koper tertutup. Peluncuran menutup akses ke stasiun.", 1.0, PUTIH)
		_lbl(body, "Periksa catatan lebih dulu bila ragu. Pilih Batal untuk meninjau.", 0.9, ABU)
	var batal := _tombol(s.foot, "Batal", func() -> void: tutup_atas())
	batal.name = "batal"
	if darurat and _keputusan_langkah == 1:
		var lanjut := _tombol_aman(s.foot, "Tinjau selesai — lanjut", func() -> void:
			if session != null and session.has_method("jurnal_dibaca"):
				session.call("jurnal_dibaca", "J17")
			if session != null and session.has_method("minta_interaksi"):
				session.call("minta_interaksi", "C04_DARURAT", "tinjau")
			_keputusan_langkah = 2
			_bangun_keputusan())
		lanjut.name = "lanjut"
	else:
		var ok := _tombol_aman(s.foot, "Luncurkan tanpa pengikat" if darurat else "Tutup palka dan luncurkan", func() -> void: _konfirmasi_akhir())
		ok.name = "ok"
	_dorong("keputusan", s.root)
	_fokus.call_deferred(batal)


func _konfirmasi_akhir() -> void:
	if _keputusan_selesai:
		return
	_keputusan_selesai = true
	var titik: String = "C04_LUNCUR" if _keputusan_jenis == "E01" else "C04_DARURAT"
	var aksi: String = "konfirmasi" if _keputusan_jenis == "E01" else "luncurkan_tanpa_pengikat"
	var jenis: String = _keputusan_jenis
	tutup_atas()
	if session != null and session.has_method("minta_interaksi"):
		var h: Variant = session.call("minta_interaksi", titik, aksi, {"token": _keputusan_token})
		if h is Dictionary and not bool((h as Dictionary).get("ok", true)):
			# ditolak (token usang, syarat berubah): buka kembali dalam keadaan netral, bukan akhir palsu
			_keputusan_selesai = false
			_pada_toast(String((h as Dictionary).get("alasan", "Keputusan belum sah.")), "peringatan")
			return
	_keputusan_jenis = jenis


## Sesi membuka/menutup dialog keputusan (CP8). Token disimpan dan dikirim kembali saat konfirmasi.
func _pada_dialog(jenis: String, token: int) -> void:
	_keputusan_token = token
	match jenis:
		"luncur":
			if not _keputusan_selesai and not ada_panel("keputusan"):
				buka_keputusan("E01")
		"darurat":
			if not _keputusan_selesai and not ada_panel("keputusan"):
				buka_keputusan("E02")
		"":
			if ada_panel("keputusan") and not _keputusan_selesai:
				tutup_atas()


func _pada_akhir(id: String) -> void:
	if _akhir_id == id:
		return          # satu akhir sekali
	_akhir_id = id
	_keputusan_selesai = true
	_akhir_lihat = false
	tutup_semua()
	_render_tujuan()
	_bangun_akhir()


func _p_lengkap() -> bool:
	var ada: Dictionary = {}
	for e in _daftar_jurnal():
		if String(e.get("id", "")).begins_with("P") and bool(e.get("dibaca", false)):
			ada[String(e.id)] = true
	return ada.has("P01") and ada.has("P02") and ada.has("P03")


func _bangun_akhir() -> void:
	if ada_panel("akhir"):
		var e: Dictionary = _stack.pop_back()
		(e.node as Node).get_parent().remove_child(e.node)
		(e.node as Node).queue_free()
	var en: Dictionary = _gabung_entri(_akhir_id)
	var s := _cangkang(String(en.get("judul", "Akhir")), "", "jepit", 860.0)
	var body: VBoxContainer = s.body
	_lbl(body, String(en.get("ringkas", "")), 1.1, HIJAU)
	if _akhir_lihat:
		_lbl(body, "Laporan", 0.8, AMBER)
		_rtl(body, String(en.get("teks", "")), 0.95, PUTIH)
		if _akhir_id in ["E01", "E02"]:
			if k3 != null:
				_rtl(body, k3.laporan(), 0.95, PUTIH)
			else:
				_lbl(body, "Keenam awak: " + ENAM_NAMA, 0.95, ABU)
			if k3 == null and _p_lengkap():
				_tombol(body, "Lanjutkan — Untuk Nisa", func() -> void:
					_akhir_id = "E03"
					_bangun_akhir())
	var lihat := _tombol(s.foot, "Lihat laporan" if not _akhir_lihat else "Sembunyikan laporan", func() -> void:
		_akhir_lihat = not _akhir_lihat
		_bangun_akhir())
	_tombol(s.foot, "Muat sebelum berangkat", func() -> void:
		_konfirmasi("Muat sebelum berangkat?", "Kamu kembali ke kabin (titik simpan CP8) dan memulai percobaan baru. Laporan ini tetap tersimpan.", "Muat", func() -> void: _muat_slot(slot_aktif)))
	_tombol(s.foot, "Permainan baru", _dialog_permainan_baru)
	_dorong("akhir", s.root)
	_fokus.call_deferred(lihat)


func _dialog_permainan_baru() -> void:
	var s := _cangkang("Permainan baru", "")
	var body: VBoxContainer = s.body
	_lbl(body, "Pilih mode dan slot. Slot yang sudah berisi akan diganti hanya setelah kamu menyetujuinya.", 0.95, ABU)
	var om := OptionButton.new()
	for m in MODE_NAMA:
		om.add_item("Mode: " + String(m))
	om.select(1)
	om.custom_minimum_size.y = 48
	om.add_theme_font_size_override("font_size", _fsz(1.0))
	body.add_child(om)
	_reg.append([om, 1.0])
	var osl := OptionButton.new()
	for i in 3:
		osl.add_item("Slot %d" % (i + 1))
	osl.select(clampi(slot_aktif, 0, 2))
	osl.custom_minimum_size.y = 48
	osl.add_theme_font_size_override("font_size", _fsz(1.0))
	body.add_child(osl)
	_reg.append([osl, 1.0])
	var batal := _tombol(s.foot, "Batal", func() -> void: tutup_atas())
	_tombol(s.foot, "Mulai", func() -> void:
		var mode: int = om.selected
		var slot: int = osl.selected
		_konfirmasi("Ganti slot %d?" % (slot + 1), "Bila slot ini sudah berisi permainan, isinya diganti. Tindakan ini tidak bisa dibatalkan.", "Mulai baru", func() -> void: _mulai_baru(mode, slot)))
	_dorong("baru", s.root)
	_fokus.call_deferred(batal)


func _mulai_baru(mode: int, slot: int) -> void:
	if session == null or not session.has_method("baru"):
		return
	var arg: Array = [mode, slot, true] if k3 != null else [mode, slot]
	if bool(session.callv("baru", arg)):
		slot_aktif = slot
		_akhir_id = ""
		_keputusan_selesai = false
		_keputusan_jenis = ""
		tutup_semua()
		if session.has_method("tujuan"):
			_pada_tujuan(session.call("tujuan"))
	else:
		_pada_toast("Permainan baru gagal dimulai.", "peringatan")
