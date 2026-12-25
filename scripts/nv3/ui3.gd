class_name K3Ui
extends CanvasLayer
## Antarmuka kampanye V3: HUD senjata dan bos, tas dengan pratinjau 3D, peti, racikan, panel teka-teki, lift, pembaca catatan.
## Panel memakai kerangka, gaya, dan tumpukan NV2Hud supaya jeda, tombol tutup, dan ukuran teks tetap satu aturan.

const D := preload("res://scripts/nv3/data_k3.gd")
const Model := preload("res://scripts/nv3/model_k3.gd")
const Gaya := preload("res://scripts/ui/gaya_ui.gd")
const KUNCI := {"k3_tas": KEY_I, "k3_isi": KEY_R, "k3_ganti": KEY_X, "k3_senjata1": KEY_1, "k3_senjata2": KEY_2, "k3_senjata3": KEY_3, "k3_senjata4": KEY_4}
const WARNA_KUNCI := Color(0.98, 0.76, 0.32)

var dunia: Node
var hud: NV2Hud
var pemain: Node
var k: K3Kampanye
var _gambar: Control
var _gelap: ColorRect
var _kena := 0.0
var _luka := 0.0
var _isi: VBoxContainer                 # isi panel yang sedang terbuka
var _pesan: Label
var _pilih := -1
var _gabung := -1
var _pilih_kunci := ""
var _putar: Node3D
var _ikon := {}
var _kode := ""
var _pola := ""
var _sumber := -1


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


func tanda_kena() -> void:
	_kena = 0.16


func kilat_luka() -> void:
	_luka = 0.15 if bool(hud.opsi.get("kilat_kurang", false)) else 0.6


func _process(dt: float) -> void:
	if dunia != null and dunia.sesi.kampanye != null:
		k = dunia.sesi.kampanye
	_kena = maxf(0.0, _kena - dt)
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
			_gambar.draw_line(c + a * 7.0, c + a * 13.0, Color(1.0, 0.85, 0.5, _kena * 6.0), 2.0)
	if pemain.reloading > 0.0:
		var f: float = 1.0 - clampf(pemain.reloading / maxf(0.01, k.jeda_isi()), 0.0, 1.0)
		_gambar.draw_arc(c, 20.0, -PI / 2.0, -PI / 2.0 + TAU * f, 32, WARNA_KUNCI, 3.0, true)
	_lukis_senjata(v, id)
	if dunia.bos != null and is_instance_valid(dunia.bos) and not dunia.bos.mati and dunia.ruang == "M06":
		var l: float = minf(520.0, v.x * 0.5)
		var p := Vector2(c.x - l / 2.0, v.y - 74.0 if not hud._sentuh_aktif() else 178.0)
		Gaya.tulis(_gambar, p - Vector2(0, 8), "INDUK", 16, Gaya.GADING, 800)
		_gambar.draw_rect(Rect2(p, Vector2(l, 9)), Color(0.03, 0.05, 0.06, 0.85))
		_gambar.draw_rect(Rect2(p + Vector2(1.5, 1.5), Vector2((l - 3.0) * clampf(dunia.bos.hp / dunia.bos.hp_maks, 0.0, 1.0), 6)), Color(0.80, 0.22, 0.14) if dunia.bos.terbuka > 0.0 else Color(0.52, 0.55, 0.54))


func _lukis_senjata(v: Vector2, id: String) -> void:
	var geser := 0.0
	if hud._sentuh_aktif():                          # di kiri kelompok tombol, mengikuti skala dan area aman
		geser = v.x - hud.touch.safe_rect().end.x + 316.0 * float(hud.touch.skala)
	var p := Vector2(v.x - 24.0 - geser, v.y - 30.0)
	var nama: String = D.BARANG[id]["nama"]
	var f := Gaya.fon(600)
	var ln: float = f.get_string_size(nama, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	Gaya.tulis(_gambar, p - Vector2(ln, 0), nama, 15, Color(0.80, 0.85, 0.85))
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


## Hasil teka-teki: tutup panel bila berhasil, atau tampilkan alasannya.
func _hasil(h: Dictionary) -> void:
	if h["ok"]:
		dunia.sfx("klik", dunia.kaki_pemain())
		hud.tutup_atas()
	else:
		_status(str(h["alasan"]), true)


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
	_gabung = -1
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
	hud._lbl(kiri, "Slot %d dari %d" % [tas.size(), int(k.s["kap"])], 0.8, NV2Hud.AMBER)
	var kisi := GridContainer.new()
	kisi.columns = 4
	kisi.add_theme_constant_override("h_separation", 8)
	kisi.add_theme_constant_override("v_separation", 8)
	kiri.add_child(kisi)
	var fokus: Button = null
	for i in int(k.s["kap"]):
		var x: Dictionary = tas[i] if i < tas.size() else {}
		var b := _sel(kisi, x, i == _pilih and _pilih_kunci == "" or i == _gabung, _tekan_sel.bind(i))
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
					_gabung = -1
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
	if _gabung >= 0 and _gabung < (k.s["tas"] as Array).size():
		var a: String = k.s["tas"][_gabung]["id"]
		var b: String = k.s["tas"][i]["id"]
		_gabung = -1
		_pilih = i
		if k.racik(a, b):
			var r: Array = k.hasil_racik(a, b)
			_isi_tas("Jadi: %s ×%d" % [D.BARANG[r[2]]["nama"], int(r[3])])
		else:
			_isi_tas("Kedua benda itu tidak bisa digabung, atau tas penuh." if a != b or not k.hasil_racik(a, b).is_empty() else "Pilih benda lain untuk digabung.", true)
		return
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
	if _gabung >= 0:
		hud._lbl(induk, "Pilih benda kedua untuk digabung.", 0.95, NV2Hud.AMBER)
		hud._tombol(induk, "Batal gabung", func() -> void:
			_gabung = -1
			_isi_tas())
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
	if D.RACIK.any(func(r: Array) -> bool: return r[0] == id or r[1] == id):
		hud._tombol(aksi, "Gabung", func() -> void:
			_gabung = _pilih
			_isi_tas())
	if b["jenis"] != "senjata":
		hud._tombol(aksi, "Buang", func() -> void:
			hud._konfirmasi("Buang %s?" % b["nama"], "Benda yang dibuang tidak bisa diambil lagi.", "Buang", func() -> void:
				k.buang(_pilih)
				if is_instance_valid(_isi):
					_isi_tas("Dibuang.")))


# ================================================================== peti
func buka_peti() -> void:
	_pilih = -1
	_panel("k3_peti", "Peti barang", 1080.0, _isi_peti)


func _isi_peti(pesan := "", salah := false) -> void:
	_kosongkan()
	hud._lbl(_isi, "Isi peti sama di semua ruang aman. Tekan benda untuk memindahkannya.", 0.9, NV2Hud.ABU)
	var h := _baris(_isi, 28)
	for sisi in 2:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var daftar: Array = k.s["tas"] if sisi == 0 else k.s["peti"]
		hud._lbl(v, "Tas (%d dari %d)" % [daftar.size(), int(k.s["kap"])] if sisi == 0 else "Peti", 1.05, NV2Hud.AMBER)
		var g := GridContainer.new()
		g.columns = 4
		g.add_theme_constant_override("h_separation", 8)
		g.add_theme_constant_override("v_separation", 8)
		v.add_child(g)
		for i in maxi(int(k.s["kap"]), daftar.size()):
			_sel(g, daftar[i] if i < daftar.size() else {}, false, func() -> void:
				var nama: String = D.BARANG[daftar[i]["id"]]["nama"]
				var ok: bool = k.simpan_ke_peti(i) if sisi == 0 else k.ambil_dari_peti(i)
				_isi_peti(("%s masuk peti." if sisi == 0 else "%s masuk tas.") % nama if ok else "Tas penuh.", not ok))
	_status(pesan, salah)


# ================================================================== catatan
func baca(c: String) -> void:
	k.baca(c)
	_panel("k3_catatan", D.CATATAN[c][0], 720.0, func() -> void: hud._rtl(_isi, D.CATATAN[c][1], 1.05), "jepit")


# ================================================================== teka-teki
func buka_beban() -> void:
	_panel("k3_teka", "Panel beban dapur", 640.0, _isi_beban)


func _isi_beban() -> void:
	_kosongkan()
	hud._lbl(_isi, "Pemutus menutup hanya pada %d ampere." % D.BEBAN_TEPAT, 0.95, NV2Hud.ABU)
	for i in 5:
		var h := _baris(_isi)
		var l: Label = hud._lbl(h, "%s  ·  %d A" % [D.BEBAN[i][0], int(D.BEBAN[i][1])], 1.05)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hud._tombol(h, "Hidup" if k.s["sakelar"][i] else "Mati", func() -> void:
			k.tekan_sakelar(i)
			dunia.sfx("klik", dunia.kaki_pemain())
			_isi_beban(), 130.0)
	hud._lbl(_isi, "Beban sekarang: %d A" % k.beban_total(), 1.2, NV2Hud.AMBER)
	hud._tombol(_isi, "Kunci pemutus", func() -> void: _hasil(k.kunci_beban()))
	_status()


func buka_brankas() -> void:
	_kode = ""
	_panel("k3_teka", "Brankas klinik", 420.0, _isi_brankas)


func _isi_brankas(pesan := "") -> void:
	_kosongkan()
	var l: Label = hud._lbl(_isi, "  ".join((_kode + "____").substr(0, 4).split("")), 2.0, NV2Hud.AMBER)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var g := GridContainer.new()
	g.columns = 3
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_isi.add_child(g)
	for t: String in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "Hapus", "0", "Buka"]:
		hud._tombol(g, t, func() -> void:
			dunia.sfx("klik", dunia.kaki_pemain())
			if t == "Hapus":
				_kode = ""
			elif t == "Buka":
				var h: Dictionary = k.buka_brankas(_kode)
				if h["ok"]:
					_hasil(h)
				else:
					_kode = ""
					_isi_brankas(str(h["alasan"]))
				return
			elif _kode.length() < 4:
				_kode += t
			_isi_brankas(), 104.0)
	_status(pesan, true)


func buka_takaran() -> void:
	_sumber = -1
	_panel("k3_teka", "Takaran pelarut", 640.0, _isi_takaran)


func _isi_takaran(pesan := "") -> void:
	_kosongkan()
	hud._lbl(_isi, "Perlu tepat empat liter dalam satu gelas. " + ("Pilih gelas yang dituang." if _sumber < 0 else "Pilih gelas tujuan."), 0.95, NV2Hud.ABU)
	var h := _baris(_isi, 24)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 3:
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_END
		h.add_child(v)
		var gb := Control.new()
		gb.custom_minimum_size = Vector2(110, 210)
		gb.draw.connect(func() -> void:
			var t: float = 24.0 * float(D.GELAS[i])
			var r := Rect2(15, 205.0 - t, 80, t)
			var n: int = int(k.s["gelas"][i])
			gb.draw_rect(Rect2(r.position.x, r.end.y - 24.0 * n, r.size.x, 24.0 * n), Color(0.36, 0.72, 0.50, 0.75))
			gb.draw_polyline(PackedVector2Array([r.position, Vector2(r.position.x, r.end.y), r.end, Vector2(r.end.x, r.position.y)]), WARNA_KUNCI if _sumber == i else Color(0.85, 0.92, 0.93), 3.0))
		v.add_child(gb)
		hud._tombol(v, "%d dari %d L" % [int(k.s["gelas"][i]), int(D.GELAS[i])], func() -> void:
			if _sumber < 0:
				_sumber = i
				_isi_takaran()
				return
			var ok: bool = k.tuang(_sumber, i)
			var sama := _sumber == i
			_sumber = -1
			_isi_takaran("" if ok or sama else "Tidak ada yang bisa dituang."), 130.0)
	var b := _baris(_isi)
	hud._tombol(b, "Atur ulang", func() -> void:
		k.ulang_gelas()
		_sumber = -1
		_isi_takaran())
	hud._tombol(b, "Ambil takaran", func() -> void: _hasil(k.ambil_pelarut()))
	_status(pesan, true)


func buka_ketukan() -> void:
	_pola = ""
	_panel("k3_teka", "Kunci ketukan", 560.0, _isi_ketukan)


func _isi_ketukan(pesan := "") -> void:
	_kosongkan()
	hud._lbl(_isi, "Palu kecil di atas pelat. Lima ketukan.", 0.95, NV2Hud.ABU)
	var l: Label = hud._lbl(_isi, "   ".join(Array(_pola.split("")).filter(func(x: String) -> bool: return x != "").map(func(x: String) -> String: return "PANJANG" if x == "P" else "pendek")) if _pola != "" else "…", 1.2, NV2Hud.AMBER)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var h := _baris(_isi)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for x: Array in [["Panjang", "P"], ["Pendek", "p"]]:
		hud._tombol(h, x[0], func() -> void:
			_pola += x[1]
			dunia.sfx("dentum" if x[1] == "P" else "benda", dunia.kaki_pemain())
			if _pola.length() < 5:
				_isi_ketukan()
				return
			var r: Dictionary = k.ketuk(_pola)
			_pola = ""
			if r["ok"]:
				_hasil(r)
			else:
				_isi_ketukan(str(r["alasan"])), 150.0)
	hud._tombol(h, "Ulang", func() -> void:
		_pola = ""
		_isi_ketukan())
	_status(pesan, true)


func buka_tekanan() -> void:
	_panel("k3_teka", "Regulator tekanan", 760.0, _isi_tekanan)


func _isi_tekanan() -> void:
	_kosongkan()
	hud._lbl(_isi, "Tiap tuas menaikkan jarumnya dan jarum di sebelah kanannya; tuas 4 kembali ke jarum 1. Lewat garis lima, jarum jatuh ke nol. Semua harus di garis tiga.", 0.95, NV2Hud.ABU)
	var h := _baris(_isi, 18)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 4:
		var v := VBoxContainer.new()
		h.add_child(v)
		var g := Control.new()
		g.custom_minimum_size = Vector2(140, 130)
		g.draw.connect(func() -> void:
			var c := Vector2(70, 72)
			var n: int = int(k.s["tekanan"][i])
			g.draw_circle(c, 58, Color(0.90, 0.88, 0.80))
			g.draw_arc(c, 58, 0, TAU, 48, Color(0.12, 0.14, 0.15), 5.0, true)
			for j in 6:
				var a: float = deg_to_rad(150.0 + 48.0 * j)
				var u := Vector2.from_angle(a)
				g.draw_line(c + u * 42.0, c + u * 53.0, Color(0.10, 0.45, 0.22) if j == D.TEKANAN_HIJAU else Color(0.15, 0.15, 0.15), 6.0 if j == D.TEKANAN_HIJAU else 2.5)
			g.draw_line(c, c + Vector2.from_angle(deg_to_rad(150.0 + 48.0 * n)) * 46.0, Color(0.70, 0.12, 0.08), 4.0, true)
			g.draw_circle(c, 6, Color(0.12, 0.14, 0.15))
			g.draw_string(Gaya.fon(800), c + Vector2(-6, 38), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.12, 0.14, 0.15)))
		v.add_child(g)
		hud._tombol(v, "Tuas %d" % (i + 1), func() -> void:
			k.tarik_regulator(i)
			dunia.sfx("derit", dunia.kaki_pemain())
			if k.fakta("tekanan"):
				hud.tutup_atas()
			else:
				_isi_tekanan(), 140.0)
	hud._tombol(_isi, "Atur ulang", func() -> void:
		k.ulang_regulator()
		_isi_tekanan())


func buka_lift(dari: String) -> void:
	_panel("k3_lift", "Lift barang", 480.0, func() -> void:
		for l: Array in [["LFH", "Sayap Hunian"], ["LFR", "Sayap Karantina"], ["LFM", "Dek Mesin"]]:
			var boleh: bool = k.lantai_boleh(l[0])
			var b: Button = hud._tombol(_isi, str(l[1]) + ("  ·  di sini" if l[0] == dari else ("" if boleh else "  ·  terkunci")), func() -> void:
				hud.tutup_atas()
				dunia.naik_lift(l[0]))
			b.disabled = l[0] == dari or not boleh
		if not k.lantai_boleh("LFM"):
			hud._lbl(_isi, "Dek Mesin perlu kunci kepala peneliti.", 0.9, NV2Hud.ABU))


# ================================================================== ringkasan untuk buku dan laporan akhir
func entri_buku() -> Array:
	var a: Array = []
	for c: String in k.s["catatan"]:
		a.append({"id": c, "judul": D.CATATAN[c][0], "teks": D.CATATAN[c][1], "jenis": "stasiun", "sumber": "Arsip stasiun", "lokasi": lokasi_catatan(c), "ringkas": "", "dibaca": true})
	for i in mini(int(k.s["pita"]), D.PITA_TOTAL):
		a.append({"id": "PITA%02d" % (i + 1), "judul": D.PITA[i][0], "teks": "\"%s\"" % D.PITA[i][1], "jenis": "pita", "sumber": "Rekaman awak", "lokasi": "Stasiun Nadir", "ringkas": "", "dibaca": true})
	return a


static func lokasi_catatan(c: String) -> String:
	for p: String in D.TARUH:
		if D.TARUH[p][0] == "c:" + c:
			return p.split("_")[1]
	return "?"


func laporan() -> String:
	var t: int = int(k.s["waktu"])
	var a := "Waktu di stasiun: %d jam %02d menit\nMakhluk dijatuhkan: %d\nCatatan: %d dari %d\nPita awak: %d dari %d" % [t / 3600, (t / 60) % 60, (k.s["mati"] as Array).size(), (k.s["catatan"] as Array).size(), D.CATATAN.size(), int(k.s["pita"]), D.PITA_TOTAL]
	if int(k.s["pita"]) >= D.PITA_TOTAL:
		a += "\n\nDUA BELAS SUARA\n\nKau memutar kedua belas pita secara berurutan di kabin NADIR-2. Tidak ada satu pun yang meminta diselamatkan. Mereka hanya menyebut nama orang yang menunggu di atas.\n\nSaat pita terakhir habis, lambung kapal diketuk lima kali. Panjang, pendek, pendek, panjang, pendek.\n\nKau tidak membalas. Kau mencatat jamnya, lalu mematikan lampu."
	return a
