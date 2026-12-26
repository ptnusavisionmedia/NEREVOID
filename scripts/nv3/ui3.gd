class_name K3Ui
extends CanvasLayer
## Antarmuka kampanye V3: HUD senjata dan bos, tas dengan pratinjau 3D, pembaca catatan.
## Panel memakai kerangka, gaya, dan tumpukan NV2Hud supaya jeda, tombol tutup, dan ukuran teks tetap satu aturan.

const D := preload("res://scripts/nv3/data_k3.gd")
const Model := preload("res://scripts/nv3/model_k3.gd")
const Gaya := preload("res://scripts/ui/gaya_ui.gd")
const KUNCI := {"k3_tas": KEY_I, "k3_isi": KEY_R, "k3_ganti": KEY_X, "k3_senjata1": KEY_1, "k3_senjata2": KEY_2, "k3_senjata3": KEY_3, "k3_senjata4": KEY_4, "k3_senjata5": KEY_5}
const WARNA_KUNCI := Color(0.98, 0.76, 0.32)

var dunia: Node
var hud: NV2Hud
var pemain: Node
var k: K3Kampanye
var _gambar: Control
var _gelap: ColorRect
var _kena := 0.0
var _kena_warna := Color(1.0, 0.85, 0.5)
var _bab := -1
var _bab_t := 99.0
var _kartu: Array = []                  # umpan barang masuk: [id, jumlah, umur]
var _luka := 0.0
var _isi: VBoxContainer                 # isi panel yang sedang terbuka
var _pesan: Label
var _pilih := -1
var _pilih_kunci := ""
var _putar: Node3D
var _ikon := {}


static func daftarkan_aksi() -> void:
	for a: String in KUNCI:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
			var e := InputEventKey.new()
			e.physical_keycode = KUNCI[a]
			InputMap.action_add_event(a, e)
	if not InputMap.has_action("k3_bidik"):
		InputMap.add_action("k3_bidik")
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("k3_bidik", m)


func siapkan(utama: Node, dunia_: Node) -> void:
	name = "K3Ui"
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	dunia = dunia_
	hud = utama.hud
	pemain = utama.pemain
	k = utama.sesi.kampanye
	_gambar = Control.new()
	_gambar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gambar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gambar.draw.connect(_lukis)
	add_child(_gambar)
	_gelap = ColorRect.new()
	_gelap.color = Color(0, 0, 0, 0)
	_gelap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gelap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_gelap)


func gelapkan(masuk: float, tahan: float) -> void:
	var tw := create_tween()
	tw.tween_property(_gelap, "color:a", 1.0, masuk)
	tw.tween_interval(tahan)
	tw.tween_property(_gelap, "color:a", 0.0, 0.6)


## jenis: 0 kena, 1 kena kepala atau titik lemah, 2 jatuh
func tanda_kena(jenis := 0) -> void:
	_kena = [0.16, 0.22, 0.34][jenis]
	_kena_warna = [Color(1.0, 0.85, 0.5), Color(1.0, 0.55, 0.15), Color(1.0, 0.22, 0.15)][jenis]


func umpan(id: String, n: int) -> void:
	for x: Array in _kartu:
		if x[0] == id and float(x[2]) < 1.2:               # jatuhan beruntun digabung
			x[1] = int(x[1]) + n
			x[2] = 0.15
			return
	_kartu.append([id, n, 0.0])
	if _kartu.size() > 4:
		_kartu.pop_front()


func kilat_luka() -> void:
	_luka = 0.15 if bool(hud.opsi.get("kilat_kurang", false)) else 0.6


func _process(dt: float) -> void:
	if dunia != null and dunia.sesi.kampanye != null:
		k = dunia.sesi.kampanye
	_kena = maxf(0.0, _kena - dt)
	if not hud.is_modal():
		_bab_t += dt
	var bab: int = int(hud._tujuan_cur.get("bab", 0))
	if bab > 0 and bab != _bab and hud._akhir_id == "":
		_bab = bab
		_bab_t = 0.0
		if has_node("/root/Sfx"):
			get_node("/root/Sfx").play_ui("bab_baru", -8.0)
	for x: Array in _kartu.duplicate():
		x[2] = float(x[2]) + dt
		if float(x[2]) > 2.6:
			_kartu.erase(x)
	_luka = maxf(0.0, _luka - dt * 1.4)
	_gambar.visible = not hud.is_modal()
	_gambar.queue_redraw()
	if _putar != null and is_instance_valid(_putar):
		_putar.rotation.y += dt * 0.8


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("k3_tas"):
		if hud.panel_atas() == "k3_tas":
			hud.tutup_atas()
		elif not hud.is_modal() and pemain.alive and not pemain.kunci_gerak:
			buka_tas()
		get_viewport().set_input_as_handled()


# ================================================================== HUD
func _lukis() -> void:
	var v: Vector2 = _gambar.size
	var c: Vector2 = v * 0.5
	if _luka > 0.0:
		for i in 4:
			_gambar.draw_rect(Rect2(Vector2.ONE * i * 14.0, v - Vector2.ONE * i * 28.0), Color(0.75, 0.05, 0.03, _luka * (0.5 - i * 0.11)), false, 15.0)
	if k == null or not pemain.alive:
		return
	var id: String = k.s["pakai"]
	if id != "pisau":
		var jarak: float = 5.0 + pemain.sebaran() * 7.0
		var w := Color(0.95, 0.97, 0.95, 0.85 if pemain.membidik else 0.5)
		for a: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
			_gambar.draw_line(c + a * jarak, c + a * (jarak + 7.0), w, 1.6)
	_gambar.draw_circle(c, 1.4, Color(0.95, 0.97, 0.95, 0.7))
	if _kena > 0.0:
		for a: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_gambar.draw_line(c + a * 7.0, c + a * (13.0 + _kena * 20.0), Color(_kena_warna, minf(1.0, _kena * 6.0)), 2.5)
	if pemain.reloading > 0.0:
		var f: float = 1.0 - clampf(pemain.reloading / maxf(0.01, k.jeda_isi()), 0.0, 1.0)
		_gambar.draw_arc(c, 20.0, -PI / 2.0, -PI / 2.0 + TAU * f, 32, WARNA_KUNCI, 3.0, true)
	_lukis_senjata(v, id)
	_lukis_kartu(v)
	_lukis_bab(v)
	_lukis_tahan(v)
	if dunia.bos != null and is_instance_valid(dunia.bos) and not dunia.bos.mati and dunia.ruang == "M06":
		var l: float = minf(520.0, v.x * 0.5)
		var p := Vector2(c.x - l / 2.0, v.y - 74.0 if not hud._sentuh_aktif() else 178.0)
		Gaya.tulis(_gambar, p - Vector2(0, 8), "INDUK", 16, Gaya.GADING, 800)
		_gambar.draw_rect(Rect2(p, Vector2(l, 9)), Color(0.03, 0.05, 0.06, 0.85))
		_gambar.draw_rect(Rect2(p + Vector2(1.5, 1.5), Vector2((l - 3.0) * clampf(dunia.bos.hp / dunia.bos.hp_maks, 0.0, 1.0), 6)), Color(0.80, 0.22, 0.14) if dunia.bos.terbuka > 0.0 else Color(0.52, 0.55, 0.54))


## Hitungan bertahan: nama mesin, detik tersisa, dan bilah kemajuan di atas tengah layar.
func _lukis_tahan(v: Vector2) -> void:
	var t: Dictionary = dunia.tahan
	if t.is_empty():
		return
	var f: float = clampf(float(t["t"]) / float(t["lama"]), 0.0, 1.0)
	var teks := "BERTAHAN  ·  %s  ·  %d dtk" % [str(t["teks"]), ceili(float(t["lama"]) - float(t["t"]))]
	var l := 340.0
	var p := Vector2((v.x - l) * 0.5, 158.0)
	_gambar.draw_rect(Rect2(p - Vector2(12, 24), Vector2(l + 24, 48)), Color(0.03, 0.05, 0.06, 0.78))
	var x: float = Gaya.fon(700).get_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	Gaya.tulis(_gambar, Vector2((v.x - x) * 0.5, p.y - 3.0), teks, 17, Gaya.GADING, 700)
	_gambar.draw_rect(Rect2(p + Vector2(0, 8), Vector2(l, 8)), Color(1, 1, 1, 0.14))
	_gambar.draw_rect(Rect2(p + Vector2(0, 8), Vector2(l * f, 8)), Color(1.0, 0.55, 0.15))


func _lukis_bab(v: Vector2) -> void:
	if _bab < 1 or _bab_t > 4.0:
		return
	var a: float = clampf(_bab_t / 0.6, 0.0, 1.0) * clampf((4.0 - _bab_t) / 0.9, 0.0, 1.0)
	for x: Array in [["BAGIAN %d DARI %d" % [_bab, D.BAB.size() - 1], 16, 700, 0.0, WARNA_KUNCI], [str(D.BAB[_bab]).to_upper(), 38, 800, 42.0, Gaya.GADING]]:
		var l: float = Gaya.fon(x[2]).get_string_size(x[0], HORIZONTAL_ALIGNMENT_LEFT, -1, x[1]).x
		Gaya.tulis(_gambar, Vector2((v.x - l) * 0.5, v.y * 0.27 + x[3]), x[0], x[1], Color(x[4], a), x[2])


## Barang yang baru masuk: gambar, jumlah, dan nama, meluncur dari kanan di tengah layar.
func _lukis_kartu(v: Vector2) -> void:
	for i in _kartu.size():
		var x: Array = _kartu[i]
		var t: float = float(x[2])
		var a: float = clampf(t / 0.15, 0.0, 1.0) * clampf((2.6 - t) / 0.4, 0.0, 1.0)
		var teks := "+%d  %s" % [int(x[1]), D.BARANG[x[0]]["nama"]]
		var l: float = Gaya.fon(700).get_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 66.0
		var p := Vector2(v.x - 24.0 - l + (1.0 - a) * 40.0, v.y * 0.44 + (_kartu.size() - 1 - i) * 52.0)
		_gambar.draw_rect(Rect2(p, Vector2(l, 46)), Color(0.03, 0.06, 0.07, 0.72 * a))
		_gambar.draw_rect(Rect2(p, Vector2(3, 46)), Color(WARNA_KUNCI, a))
		_gambar.draw_texture_rect(ikon(x[0]), Rect2(p + Vector2(8, 3), Vector2(40, 40)), false, Color(1, 1, 1, a))
		Gaya.tulis(_gambar, p + Vector2(54, 30), teks, 18, Color(Gaya.GADING, a), 700)


func _lukis_senjata(v: Vector2, id: String) -> void:
	var geser := 0.0
	if hud._sentuh_aktif():                          # di kiri kelompok tombol, mengikuti skala dan area aman
		geser = v.x - hud.touch.safe_rect().end.x + 316.0 * float(hud.touch.skala)
	var p := Vector2(v.x - 24.0 - geser, v.y - 30.0)
	var nama: String = D.BARANG[id]["nama"]
	var f := Gaya.fon(600)
	var ln: float = f.get_string_size(nama, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	Gaya.tulis(_gambar, p - Vector2(ln, 0), nama, 15, Color(0.80, 0.85, 0.85))
	if not hud._sentuh_aktif():
		_lukis_slot(p - Vector2(0, 122 if id != "pisau" else 76), id)
	if id == "pisau":
		return
	var mag: int = int(k.s["mag"][id])
	var sisa: int = k.jumlah(D.SENJATA[id]["peluru"])
	var ts := " / %d" % sisa
	var ls: float = Gaya.fon(600).get_string_size(ts, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var tm := str(mag)
	var lm: float = Gaya.fon(800).get_string_size(tm, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	Gaya.tulis(_gambar, p - Vector2(ls, 22), ts, 20, Color(0.80, 0.85, 0.85))
	Gaya.tulis(_gambar, p - Vector2(ls + lm, 22), tm, 34, Color(1.0, 0.45, 0.38) if mag * 4 <= k.mag_maks(id) else Gaya.GADING, 800)


## Deret senjata yang dimiliki: nomor tombol, gambar, dan bingkai kuning pada yang dipegang.
func _lukis_slot(p: Vector2, pakai: String) -> void:
	var ada: Array = []
	for i in D.URUT_SENJATA.size():
		if k.punya(D.URUT_SENJATA[i]):
			ada.append(i)
	for n in ada.size():
		var i: int = ada[ada.size() - 1 - n]
		var id: String = D.URUT_SENJATA[i]
		var r := Rect2(p - Vector2(54.0 * (n + 1) - 6.0, 0), Vector2(48, 48))
		_gambar.draw_rect(r, Color(0.03, 0.06, 0.07, 0.78 if id == pakai else 0.5))
		_gambar.draw_texture_rect(ikon(id), r.grow(-4.0), false, Color(2.4, 2.4, 2.4, 1.0) if id == pakai else Color(1.7, 1.7, 1.7, 0.75))
		_gambar.draw_rect(r, WARNA_KUNCI if id == pakai else Color(0.6, 0.72, 0.76, 0.45), false, 2.0 if id == pakai else 1.0)
		Gaya.tulis(_gambar, r.position + Vector2(4, 14), str(i + 1), 12, WARNA_KUNCI if id == pakai else Color(0.8, 0.85, 0.85), 700)


# ================================================================== alat panel
func _panel(nama: String, judul: String, lebar: float, isi: Callable, jenis := "baja") -> void:
	if hud.ada_panel(nama):
		return
	var s: Dictionary = hud._cangkang(judul, "Tutup", jenis, lebar)
	_isi = s.body
	hud._dorong(nama, s.root)
	isi.call()
	_fokus_awal.call_deferred()


func _fokus_awal() -> void:
	if _isi != null and is_instance_valid(_isi):
		for b: Button in _isi.find_children("*", "Button", true, false):
			if not b.disabled:
				hud._fokus(b)
				return


func _kosongkan() -> void:
	for c in _isi.get_children():
		_isi.remove_child(c)
		c.queue_free()
	_pesan = null
	_putar = null


func _status(teks := "", salah := false) -> void:
	if _pesan == null or not is_instance_valid(_pesan):
		_pesan = hud._lbl(_isi, " ", 0.95, NV2Hud.ABU)
	_pesan.text = teks if teks != "" else " "
	_pesan.add_theme_color_override("font_color", NV2Hud.MERAH if salah else NV2Hud.HIJAU)


func _baris(induk: Node, jarak := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", jarak)
	induk.add_child(h)
	return h


# ------------------------------------------------------------------ gambar benda
func _panggung(id: String, ukuran: Vector2i, terus: bool) -> SubViewport:
	var sv := SubViewport.new()
	sv.size = ukuran
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_2X
	sv.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if terus else SubViewport.UPDATE_ONCE
	var poros := Node3D.new()
	sv.add_child(poros)
	var isi := Node3D.new()
	poros.add_child(isi)
	Model.pasang(isi, dunia.model_isi(id))
	var kotak := AABB()
	var mulai := true
	for mi: MeshInstance3D in isi.find_children("*", "MeshInstance3D", true, false):
		var tf := mi.transform
		var n: Node = mi.get_parent()
		while n != isi:
			tf = (n as Node3D).transform * tf
			n = n.get_parent()
		var b: AABB = tf * mi.mesh.get_aabb()
		kotak = b if mulai else kotak.merge(b)
		mulai = false
	isi.position = -kotak.get_center()
	poros.rotation = Vector3(0, deg_to_rad(55.0), 0)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(0.05, kotak.size.length() * 0.92)
	cam.transform = Transform3D(Basis(Vector3.RIGHT, -0.42), Vector3(0, sin(0.42), cos(0.42)) * 4.0)
	cam.near = 0.05
	cam.far = 12.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.70, 0.74)
	env.ambient_light_energy = 0.9
	cam.environment = env
	sv.add_child(cam)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.9, 0.7, 0)
	l.light_energy = 1.6
	sv.add_child(l)
	sv.set_meta("poros", poros)
	return sv


func ikon(id: String) -> Texture2D:
	if not _ikon.has(id):
		var sv := _panggung(id, Vector2i(128, 128), false)
		add_child(sv)
		_ikon[id] = sv
	return (_ikon[id] as SubViewport).get_texture()


func _pratinjau(induk: Node, id: String) -> void:
	var w := SubViewportContainer.new()
	w.custom_minimum_size = Vector2(300, 190)
	w.stretch = true
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	induk.add_child(w)
	var sv := _panggung(id, Vector2i(300, 190), true)
	w.add_child(sv)
	_putar = sv.get_meta("poros")


func _sel(induk: Node, x: Dictionary, terpilih: bool, tekan: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(104, 104)
	b.toggle_mode = true
	b.button_pressed = terpilih
	b.theme_type_variation = &"Pilihan"
	induk.add_child(b)
	if x.is_empty():
		b.disabled = true
		b.focus_mode = Control.FOCUS_NONE
		return b
	var t := TextureRect.new()
	t.texture = ikon(x["id"])
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(t)
	b.tooltip_text = D.BARANG[x["id"]]["nama"]
	b.accessibility_name = "%s, %d" % [D.BARANG[x["id"]]["nama"], int(x["n"])]
	if int(x["n"]) > 1 or D.BARANG[x["id"]]["jenis"] in ["peluru", "bahan"]:
		var l := Label.new()
		l.text = str(int(x["n"]))
		l.add_theme_font_override("font", Gaya.fon(800))
		l.add_theme_font_size_override("font_size", 18)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("outline_size", 6)
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 8)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
	b.pressed.connect(tekan)
	return b


# ================================================================== tas
func buka_tas() -> void:
	_pilih = 0
	_pilih_kunci = ""
	_panel("k3_tas", "Tas", 980.0, _isi_tas)


func _isi_tas(pesan := "", salah := false) -> void:
	_kosongkan()
	var tas: Array = k.s["tas"]
	if _pilih >= tas.size():
		_pilih = tas.size() - 1
	var h := _baris(_isi, 22)
	var kiri := VBoxContainer.new()
	kiri.add_theme_constant_override("separation", 8)
	h.add_child(kiri)
	hud._lbl(kiri, "Dokumen %d dari %d" % [k.dokumen(), D.DOKUMEN_TOTAL], 0.8, NV2Hud.AMBER)
	var kisi := GridContainer.new()
	kisi.columns = 4
	kisi.add_theme_constant_override("h_separation", 8)
	kisi.add_theme_constant_override("v_separation", 8)
	kiri.add_child(kisi)
	var fokus: Button = null
	for i in maxi(8, tas.size()):
		var x: Dictionary = tas[i] if i < tas.size() else {}
		var b := _sel(kisi, x, i == _pilih and _pilih_kunci == "", _tekan_sel.bind(i))
		if i == _pilih:
			fokus = b
	var kunci: Array = k.s["kunci"].keys()
	if not kunci.is_empty():
		hud._lbl(kiri, "Benda penting", 0.8, NV2Hud.AMBER)
		var kk := GridContainer.new()
		kk.columns = 4
		kk.add_theme_constant_override("h_separation", 8)
		kk.add_theme_constant_override("v_separation", 8)
		kiri.add_child(kk)
		for id: String in kunci:
			if int(k.s["kunci"][id]) > 0:
				_sel(kk, {"id": id, "n": int(k.s["kunci"][id])}, id == _pilih_kunci, func() -> void:
					_pilih_kunci = id
					_isi_tas())
	var kanan := VBoxContainer.new()
	kanan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kanan.add_theme_constant_override("separation", 8)
	h.add_child(kanan)
	_rinci(kanan)
	_status(pesan, salah)
	if fokus != null:
		hud._fokus.call_deferred(fokus)


func _tekan_sel(i: int) -> void:
	_pilih_kunci = ""
	_pilih = i
	_isi_tas()


func _rinci(induk: VBoxContainer) -> void:
	var tas: Array = k.s["tas"]
	var id := _pilih_kunci
	if id == "" and _pilih >= 0 and _pilih < tas.size():
		id = tas[_pilih]["id"]
	if id == "":
		hud._lbl(induk, "Tas kosong.", 1.0, NV2Hud.ABU)
		return
	var b: Dictionary = D.BARANG[id]
	_pratinjau(induk, id)
	hud._lbl(induk, b["nama"], 1.25)
	hud._lbl(induk, b["ket"], 0.95, NV2Hud.ABU)
	if _pilih_kunci != "":
		return
	var aksi := _baris(induk)
	match str(b["jenis"]):
		"senjata":
			var pakai: Button = hud._tombol(aksi, "Dipegang" if k.s["pakai"] == id else "Pegang", func() -> void:
				k.pegang(id)
				_isi_tas("%s dipegang." % b["nama"]))
			pakai.disabled = k.s["pakai"] == id
		"obat":
			hud._tombol(aksi, "Pakai", func() -> void:
				if k.pakai_obat(id):
					_isi_tas("Luka dirawat. HP %d." % roundi(dunia.sesi.hp))
				else:
					_isi_tas("Kau tidak terluka.", true))


# ================================================================== catatan
func baca(c: String) -> void:
	k.baca(c)
	_panel("k3_catatan", D.CATATAN[c][0], 720.0, func() -> void: hud._rtl(_isi, D.CATATAN[c][1], 1.05), "jepit")


# ================================================================== ringkasan untuk buku dan laporan akhir
func entri_buku() -> Array:
	var a: Array = []
	for c: String in k.s["catatan"]:
		a.append({"id": c, "judul": D.CATATAN[c][0], "teks": D.CATATAN[c][1], "jenis": D.CATATAN[c][2], "sumber": "Berkas stasiun", "lokasi": lokasi_catatan(c), "ringkas": "", "dibaca": true})
	for i in mini(int(k.s["pita"]), D.PITA_TOTAL):
		a.append({"id": "PITA%02d" % (i + 1), "judul": D.PITA[i][0], "teks": D.PITA[i][1], "jenis": "pita", "sumber": "Rekaman stasiun", "lokasi": "Stasiun Nadir", "ringkas": "", "dibaca": true})
	return a


static func lokasi_catatan(c: String) -> String:
	for p: String in D.TARUH:
		if D.TARUH[p][0] == "c:" + c:
			return p.split("_")[1]
	return "?"


func laporan() -> String:
	var t: int = int(k.s["waktu"])
	var a := "Waktu di stasiun: %d jam %02d menit\nMakhluk dijatuhkan: %d\nCatatan: %d dari %d\nRekaman: %d dari %d" % [t / 3600, (t / 60) % 60, int(k.s["jatuh"]), (k.s["catatan"] as Array).size(), D.CATATAN.size(), int(k.s["pita"]), D.PITA_TOTAL]
	return a
