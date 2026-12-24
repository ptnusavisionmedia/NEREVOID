class_name Hud
extends CanvasLayer
## Antarmuka NEREVOID: prompt interaksi, tujuan, subtitle, amunisi, vinyet kerusakan, catatan,
## peta kertas, menu jeda/opsi, layar judul, kematian, kabin kapal selam, dan layar akhir.

signal start_requested(continue_game: bool)

const Gaya = preload("res://scripts/ui/gaya_ui.gd")
const Cetak = preload("res://scripts/ui/denah_cetak.gd")
const Pintu = preload("res://scripts/ui/pintu_denah.gd")
## warna penanda catatan (dulu untuk latar gelap) diganti tinta untuk kertas
const TINTA_BB := {"#ff5533": "#9a1c12", "#ffaa33": "#75400d", "#55ff88": "#0f4d33", "#aaaaaa": "#544c40"}

const VIG_SHADER := """
shader_type canvas_item;
uniform float hurt : hint_range(0.0, 1.0) = 0.0;
uniform float low : hint_range(0.0, 1.0) = 0.0;
uniform float t = 0.0;
void fragment() {
	vec2 uv = UV - 0.5;
	float d = length(uv * vec2(1.0, 0.85));
	float edge = smoothstep(0.25, 0.75, d);
	float pulse = 0.65 + 0.35 * sin(t * 5.0);
	float a = edge * (hurt * 0.9 + low * 0.55 * pulse) + edge * 0.35;
	vec3 col = mix(vec3(0.0), vec3(0.45, 0.0, 0.0), clamp(hurt + low * pulse, 0.0, 1.0));
	COLOR = vec4(col, clamp(a, 0.0, 1.0));
}
"""

const DECKS := {
	"A": [["A00", "TRANSFER", -40.6, 8.0, 6.0, 8.0], ["A01", "DOK", -34.0, 6.0, 10.0, 12.0], ["A02", "POS JAGA", -23.4, 8.0, 6.0, 8.0],
		["A03a", "", -16.8, 13.5, 7.8, 3.0], ["A03", "SIMPANG", -8.4, 12.0, 8.0, 10.0], ["A03s", "", 0.2, 16.0, 3.0, 3.0],
		["A03r", "LORONG DOK", -29.0, 18.6, 20.0, 3.0], ["A04", "KONTROL", -8.2, 1.4, 12.0, 10.0], ["A05a", "KORIDOR TIMUR", 4.4, 4.0, 20.0, 3.0],
		["A05b", "", 22.4, 7.6, 3.0, 9.0], ["AB", "TANGGA", 26.0, 10.0, 3.6, 8.4]],
	"B": [["B01", "BENGKEL", 9.4, 8.0, 16.0, 12.0], ["B02", "DAYA", 0.8, 11.0, 8.0, 6.0], ["B03", "LABORATORIUM", -21.8, 6.0, 22.0, 16.0],
		["B04", "ARSIP", -21.8, -2.6, 8.0, 8.0], ["B05", "GUDANG", -32.4, -2.6, 10.0, 8.0], ["B06", "SEL SUBJEK", -32.4, 15.0, 10.0, 8.0],
		["AB", "TANGGA", 26.0, 10.0, 3.6, 8.4], ["BC", "TANGGA", -29.8, 6.0, 3.6, 8.4]],
	"C": [["C01", "RUANG POMPA", -25.6, 2.0, 22.0, 18.0], ["C02", "DRAINASE", -3.0, 9.5, 16.0, 3.0], ["C03", "HANGGAR", 13.6, 2.0, 15.4, 20.0],
		["C04", "PELUNCURAN", 29.6, 6.0, 10.0, 12.0], ["C05", "AKSES", 18.0, -5.2, 6.0, 6.6], ["BC", "TANGGA", -29.8, 6.0, 3.6, 8.4]],
}

var _root: Control
var _prompt: Label
var _prompt_bar: TextureRect
var _prompt_bar_bg: Panel
var _objective: Label
var _alas: Control
var _obj_title: Label
var _subtitle: RichTextLabel
var _ammo: Label
var _chips: Label
var _items: Label
var _toast: Label
var _vig: ColorRect
var _vig_mat: ShaderMaterial
var _fade: ColorRect
var _cross: Control
var _note: PanelContainer
var _note_title: Label
var _note_body: RichTextLabel
var _pause: Control
var _title: Control
var _death: Control
var _map: Control
var _map_canvas: Control
var _cabin: Control
var _end: Control
var _noise_ring: Control
var _sub_queue: Array = []
var _sub_t := 0.0
var _toast_t := 0.0
var _obj_t := 0.0
var _hurt := 0.0
var _clock := 0.0
var _pause_main: Control
var _pause_opts: Control
var _port: Control
var _help: Label
var _opt_touch_box: Control
var _cabin_text: Label
var _cabin_bar: TextureRect
var _cabin_bar_bg: Panel
var note_open := false
var map_open := false
var cabin_active := false

var player: Player


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_build()
	Game.objective_changed.connect(_on_objective)
	Game.subtitle.connect(_on_subtitle)
	Game.toast.connect(_on_toast)
	Game.stats_changed.connect(_refresh_stats)
	Game.player_died.connect(_on_died)
	_refresh_stats()
	_on_objective(Game.objective)
	_obj_t = 0.0
	Game.settings_changed.connect(_apply_touch_layout)
	_apply_touch_layout()


func bind_player(p: Player) -> void:
	player = p
	p.damaged.connect(func() -> void: _hurt = 1.0)


# ------------------------------------------------------------------ pembangunan UI
func _lbl(parent: Control, text: String, size: int, col := Color.WHITE, halign := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 3)
	if size >= 26:
		l.add_theme_font_override("font", Gaya.fon(800))
	l.horizontal_alignment = halign
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _batang() -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Gaya.kotak("batang", 5, [0, 0, 0, 0]))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _isi_batang(warna: Color) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Gaya.tek("batang_isi")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.self_modulate = warna
	t.position = Vector2(3, 3)
	t.size = Vector2(0, 8)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _garis(parent: Control, warna := Color(0.98, 0.74, 0.30, 0.8)) -> void:
	var g := ColorRect.new()
	g.color = warna
	g.custom_minimum_size.y = 2
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(g)


## pelat menu bersekrup di tengah layar; mengembalikan wadah isinya
func _pelat_menu(parent: Control, lebar: float, jarak := 10) -> VBoxContainer:
	var p := PanelContainer.new()
	_center(p)
	p.custom_minimum_size.x = lebar
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", jarak)
	p.add_child(v)
	return v


## pelat kecil di belakang teks HUD, seukuran teks yang tampil dan ikut memudar bersamanya
func _gambar_alas() -> void:
	for l: Label in [_objective, _items, _toast, _prompt, _ammo, _chips]:
		var a: float = l.modulate.a
		if not l.is_visible_in_tree() or l.text == "" or a <= 0.01:
			continue
		var f := l.get_theme_font("font")
		var fs := l.get_theme_font_size("font_size")
		var s := f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var r := Rect2(l.global_position, Vector2(s.x, s.y))
		if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
			r.position.x += l.size.x - s.x
		elif l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
			r.position.x += (l.size.x - s.x) / 2.0
		if l == _objective:
			var t := _obj_title.global_position
			r = r.merge(Rect2(t, Vector2(60, 16)))
		var sb := Gaya.hud() if not has_meta("alas") else get_meta("alas") as StyleBoxTexture
		set_meta("alas", sb)
		sb.modulate_color = Color(1, 1, 1, a)
		_alas.draw_style_box(sb, r.grow_individual(12, 8, 12, 5))


func _full(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _btn(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 44)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _build() -> void:
	_root = Control.new()
	_full(_root)
	_root.theme = Gaya.tema_baru()
	add_child(_root)

	_vig = ColorRect.new()
	_full(_vig)
	var sh := Shader.new()
	sh.code = VIG_SHADER
	_vig_mat = ShaderMaterial.new()
	_vig_mat.shader = sh
	_vig.material = _vig_mat
	_root.add_child(_vig)

	_cross = Control.new()
	_full(_cross)
	_cross.draw.connect(func() -> void:
		var c := _cross.size / 2.0
		_cross.draw_circle(c, 2.0, Color(1, 1, 1, 0.55))
		_cross.draw_arc(c, 5.0, 0, TAU, 20, Color(0, 0, 0, 0.35), 1.0))
	_root.add_child(_cross)

	_alas = Control.new()                                  # pelat baja di belakang teks HUD
	_full(_alas)
	_alas.draw.connect(_gambar_alas)
	_root.add_child(_alas)

	_noise_ring = Control.new()
	_full(_noise_ring)
	_noise_ring.draw.connect(func() -> void:
		if not Game.opt_noise_indicator or player == null:
			return
		var r := clampf(player.noise_level, 0.0, 40.0) * 3.0
		var pos := Vector2(70, _noise_ring.size.y - 90)
		Gaya.gelang(_noise_ring, pos, 32.0, "gelang", 0.85)     # alat ukur bunyi: skala dan jarum
		for k in 11:
			var d := Vector2.from_angle(PI * 0.8 + PI * 1.4 * k / 10.0)
			_noise_ring.draw_line(pos + d * 20.0, pos + d * 25.0, Color(1.0, 0.45, 0.25) if k > 7 else Color(0.85, 0.88, 0.86), 1.5, true)
		var j := Vector2.from_angle(PI * 0.8 + PI * 1.4 * clampf(r / 120.0, 0.0, 1.0))
		_noise_ring.draw_line(pos - j * 4.0, pos + j * 21.0, Color(1.0, 0.62, 0.22), 2.5, true)
		_noise_ring.draw_circle(pos, 3.5, Color(0.75, 0.78, 0.78))
		Gaya.tulis(_noise_ring, pos + Vector2(-20, 50), "BUNYI", 12, Color(0.9, 0.92, 0.9, 0.85)))
	_root.add_child(_noise_ring)

	_prompt = _lbl(_root, "", 22, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER)
	_box(_prompt, Control.PRESET_CENTER, Vector2(-350, 40), Vector2(700, 30))
	_prompt_bar_bg = _batang()
	_box(_prompt_bar_bg, Control.PRESET_CENTER, Vector2(-113, 80), Vector2(226, 14))
	_prompt_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_prompt_bar_bg)
	_prompt_bar = _isi_batang(Color(1.0, 0.75, 0.25))
	_prompt_bar_bg.add_child(_prompt_bar)

	_obj_title = _lbl(_root, "TUJUAN", 13, Color(1.0, 0.75, 0.3))
	_obj_title.position = Vector2(28, 24)
	_objective = _lbl(_root, "", 20, Color(0.95, 0.95, 0.9))
	_objective.position = Vector2(28, 42)

	_subtitle = RichTextLabel.new()
	_subtitle.bbcode_enabled = true
	_subtitle.fit_content = true
	_subtitle.scroll_active = false
	_subtitle.add_theme_font_size_override("normal_font_size", 22)
	_subtitle.add_theme_font_size_override("bold_font_size", 22)
	_subtitle.add_theme_color_override("default_color", Color(1, 1, 1))
	_subtitle.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_subtitle.add_theme_constant_override("outline_size", 5)
	_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_root.add_child(_subtitle)

	_ammo = _lbl(_root, "", 30, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_RIGHT)
	_ammo.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_ammo.size = Vector2(300, 40)
	_ammo.position = Vector2(-330, -76)
	_chips = _lbl(_root, "", 16, Color(0.85, 0.9, 0.85), HORIZONTAL_ALIGNMENT_RIGHT)
	_chips.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_chips.size = Vector2(420, 28)
	_chips.position = Vector2(-450, -38)
	_items = _lbl(_root, "", 15, Color(1.0, 0.85, 0.4), HORIZONTAL_ALIGNMENT_RIGHT)
	_items.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_items.size = Vector2(320, 120)
	_items.position = Vector2(-350, 24)

	_toast = _lbl(_root, "", 20, Color(1, 0.95, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	_box(_toast, Control.PRESET_CENTER_TOP, Vector2(-400, 90), Vector2(800, 30))
	_toast.modulate.a = 0.0

	# catatan / bacaan: lembar ketikan di papan jepit
	_note = PanelContainer.new()
	_note.add_theme_stylebox_override("panel", Gaya.kotak("papan_jepit", 24, [24, 36, 24, 18], true))
	_center(_note)
	_note.custom_minimum_size = Vector2(760, 540)
	_note.visible = false
	var papan := VBoxContainer.new()
	papan.add_theme_constant_override("separation", 12)
	_note.add_child(papan)
	var lembar := PanelContainer.new()
	var sl := Gaya.lembar()
	sl.content_margin_top = 44
	lembar.add_theme_stylebox_override("panel", sl)
	lembar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	papan.add_child(lembar)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 10)
	lembar.add_child(nv)
	_note_title = Label.new()
	_note_title.add_theme_font_size_override("font_size", 24)
	_note_title.add_theme_font_override("font", Gaya.fon(800))
	_note_title.add_theme_color_override("font_color", Gaya.TINTA)
	_note_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nv.add_child(_note_title)
	_garis(nv, Color(Gaya.TINTA, 0.7))
	_note_body = RichTextLabel.new()
	_note_body.bbcode_enabled = true
	_note_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_note_body.custom_minimum_size = Vector2(640, 260)
	_note_body.add_theme_font_size_override("normal_font_size", 18)
	_note_body.add_theme_font_size_override("italics_font_size", 18)
	_note_body.add_theme_font_override("normal_font", Gaya.fon_ketik())
	var miring := FontVariation.new()
	miring.base_font = Gaya.fon_ketik()
	miring.variation_transform = Transform2D(Vector2(1, 0.2), Vector2(0, 1), Vector2.ZERO)
	_note_body.add_theme_font_override("italics_font", miring)
	_note_body.add_theme_color_override("default_color", Gaya.TINTA)
	_note_body.add_theme_constant_override("line_separation", 5)
	nv.add_child(_note_body)
	var kaki := HBoxContainer.new()
	kaki.add_theme_constant_override("separation", 16)
	papan.add_child(kaki)
	var hint := Label.new()
	hint.text = "[E] atau [Esc] untuk menutup"
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.93, 0.88, 0.78))
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kaki.add_child(hint)
	_btn(kaki, "Tutup", close_note).custom_minimum_size.x = 150
	_root.add_child(_note)
	var jepit := TextureRect.new()
	jepit.texture = Gaya.tek("penjepit")
	jepit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.add_child(jepit)
	jepit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	jepit.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_note.sort_children.connect(func() -> void: jepit.position.y = -24.0)

	# peta kertas
	_map = PanelContainer.new()
	_map.add_theme_stylebox_override("panel", Gaya.kertas())
	_center(_map)
	_map.custom_minimum_size = Vector2(1060, 600)
	_map.visible = false
	_map_canvas = Control.new()
	_map_canvas.custom_minimum_size = Vector2(980, 540)
	_map_canvas.draw.connect(_draw_map)
	_map.add_child(_map_canvas)
	var mclose := Button.new()
	mclose.text = "Tutup"
	mclose.theme_type_variation = &"Cetak"
	mclose.add_theme_font_size_override("font_size", 18)
	mclose.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mclose.offset_left = -120
	mclose.offset_right = 0
	mclose.offset_bottom = 44
	mclose.pressed.connect(func() -> void: toggle_map(false))
	_map_canvas.add_child(mclose)
	_root.add_child(_map)

	_build_cabin()
	_build_pause()
	_build_death()
	_build_end()

	_fade = ColorRect.new()
	_full(_fade)
	_fade.color = Color(0, 0, 0, 0)
	add_child(_fade)

	_build_title()


func _build_cabin() -> void:
	_cabin = Control.new()
	_full(_cabin)
	_cabin.visible = false
	var bg := ColorRect.new()
	bg.color = Color(0.015, 0.03, 0.04, 1.0)
	_full(bg)
	_cabin.add_child(bg)
	var port := Control.new()
	_port = port
	_full(port)
	port.draw.connect(func() -> void:
		var c := port.size / 2.0 + Vector2(0, -150)
		var r := minf(port.size.x, port.size.y) * 0.235
		for i in 6:
			var rr := r - i * 6.0
			port.draw_circle(c, rr, Color(0.02, 0.18 + 0.03 * i, 0.22 + 0.03 * i, 1.0))
		port.draw_arc(c, r + 6.0, 0, TAU, 64, Color(0.3, 0.3, 0.28), 12.0)
		for k in 8:
			var a := TAU * k / 8.0
			port.draw_circle(c + Vector2(cos(a), sin(a)) * (r + 6.0), 5.0, Color(0.15, 0.15, 0.14))
		# gelembung dan partikel naik
		for k in 22:
			var t := fmod(_clock * (0.15 + 0.02 * (k % 5)) + k * 0.137, 1.0)
			var x := c.x + sin(k * 12.9898) * r * 0.8
			var y := c.y + r - t * r * 2.0
			if Vector2(x, y).distance_to(c) < r - 4.0:
				port.draw_circle(Vector2(x, y), 2.0 + (k % 3), Color(0.6, 0.9, 0.9, 0.35)))
	_cabin.add_child(port)
	_cabin_text = _lbl(_cabin, "", 22, Color(0.8, 1.0, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
	_box(_cabin_text, Control.PRESET_CENTER_BOTTOM, Vector2(-450, -296), Vector2(900, 84))
	_cabin_bar_bg = _batang()
	_box(_cabin_bar_bg, Control.PRESET_CENTER_BOTTOM, Vector2(-133, -198), Vector2(266, 14))
	_cabin.add_child(_cabin_bar_bg)
	_cabin_bar = _isi_batang(Color(0.5, 1.0, 0.8))
	_cabin_bar_bg.add_child(_cabin_bar)
	_root.add_child(_cabin)


func _build_pause() -> void:
	_pause = Control.new()
	_full(_pause)
	_pause.visible = false
	_pause.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0, 0.01, 0.015, 0.72)
	_full(bg)
	_pause.add_child(bg)
	var pm := _pelat_menu(_pause, 420, 10)
	_pause_main = pm.get_parent()
	_lbl(pm, "JEDA", 28, Gaya.GADING)
	_garis(pm)
	_btn(pm, "Lanjutkan", func() -> void: set_pause(false))
	_btn(pm, "Peta", func() -> void:
		set_pause(false)
		toggle_map(true))
	_btn(pm, "Opsi", func() -> void:
		_pause_main.visible = false
		_pause_opts.visible = true)
	_btn(pm, "Mulai ulang dari checkpoint", func() -> void:
		get_tree().paused = false
		Game.respawn())
	_btn(pm, "Keluar", func() -> void: get_tree().quit())
	var po := _pelat_menu(_pause, 560, 7)
	_pause_opts = po.get_parent()
	_pause_opts.visible = false
	_lbl(po, "OPSI", 26, Gaya.GADING)
	_garis(po)
	var c1 := CheckButton.new()
	c1.text = "Indikator bunyi"
	c1.button_pressed = Game.opt_noise_indicator
	c1.add_theme_font_size_override("font_size", 18)
	c1.toggled.connect(func(v: bool) -> void: Game.opt_noise_indicator = v)
	po.add_child(c1)
	var c0 := CheckButton.new()
	c0.text = "Tanda pada benda yang bisa dipakai"
	c0.button_pressed = Game.opt_tanda
	c0.add_theme_font_size_override("font_size", 18)
	c0.toggled.connect(func(v: bool) -> void:
		Game.opt_tanda = v
		Game.save_settings())
	po.add_child(c0)
	var c2 := CheckButton.new()
	c2.text = "Hitung mundur peluncuran lebih lambat"
	c2.button_pressed = Game.opt_slow_timer
	c2.add_theme_font_size_override("font_size", 18)
	c2.toggled.connect(func(v: bool) -> void: Game.opt_slow_timer = v)
	po.add_child(c2)
	c1.toggled.connect(func(_v: bool) -> void: Game.save_settings())
	c2.toggled.connect(func(_v: bool) -> void: Game.save_settings())
	var ct := CheckButton.new()
	ct.text = "Kontrol sentuh"
	ct.button_pressed = Game.touch_mode
	ct.add_theme_font_size_override("font_size", 18)
	ct.toggled.connect(func(v: bool) -> void: Game.set_touch_forced(v))
	po.add_child(ct)
	_opt_touch_box = VBoxContainer.new()
	(_opt_touch_box as VBoxContainer).add_theme_constant_override("separation", 6)
	po.add_child(_opt_touch_box)
	_slider_row(_opt_touch_box, "Ukuran tombol", 0.8, 1.4, Game.touch_scale, func(v: float) -> void:
		Game.touch_scale = v
		Game.settings_changed.emit()
		Game.save_settings())
	_slider_row(_opt_touch_box, "Sensitivitas geser", 0.5, 2.0, Game.touch_sens, func(v: float) -> void:
		Game.touch_sens = v
		Game.save_settings())
	var cv := CheckButton.new()
	cv.text = "Getar"
	cv.button_pressed = Game.touch_vibrate
	cv.add_theme_font_size_override("font_size", 18)
	cv.toggled.connect(func(v: bool) -> void:
		Game.touch_vibrate = v
		Game.save_settings())
	_opt_touch_box.add_child(cv)
	var dl := _lbl(po, "Kesulitan", 18, Color(1, 1, 1))
	dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ob := OptionButton.new()
	ob.add_item("Mudah (kerusakan 60%)")
	ob.add_item("Normal")
	ob.add_item("Sulit (kerusakan 140%)")
	ob.select(0 if Game.opt_damage_scale < 0.8 else (2 if Game.opt_damage_scale > 1.2 else 1))
	ob.add_theme_font_size_override("font_size", 18)
	ob.item_selected.connect(func(i: int) -> void:
		Game.opt_damage_scale = [0.6, 1.0, 1.4][i]
		Game.save_settings())
	po.add_child(ob)
	_btn(po, "Kembali", func() -> void:
		_pause_opts.visible = false
		_pause_main.visible = true)
	_root.add_child(_pause)


func _build_death() -> void:
	_death = Control.new()
	_full(_death)
	_death.visible = false
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0, 0, 0.88)
	_full(bg)
	_death.add_child(bg)
	var l := _lbl(_death, "ANDA GUGUR", 54, Color(0.85, 0.15, 0.1), HORIZONTAL_ALIGNMENT_CENTER)
	_box(l, Control.PRESET_CENTER, Vector2(-450, -50), Vector2(900, 70))
	_root.add_child(_death)


func _build_end() -> void:
	_end = Control.new()
	_full(_end)
	_end.visible = false
	_end.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 1)
	_full(bg)
	_end.add_child(bg)
	_end.theme = _root.theme
	Gaya.latar(_end, 0.5)
	add_child(_end)


func _build_title() -> void:
	_title = Control.new()
	_full(_title)
	_title.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.02, 0.03, 0.96)
	_full(bg)
	_title.add_child(bg)
	Gaya.latar(_title, 0.25)
	var box := _pelat_menu(_title, 720, 10)
	var t := _lbl(box, "NEREVOID", 72, Gaya.GADING, HORIZONTAL_ALIGNMENT_CENTER)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl(box, "STASIUN NADIR", 22, Color(0.9, 0.6, 0.25), HORIZONTAL_ALIGNMENT_CENTER)
	_garis(box)
	var bb := VBoxContainer.new()
	bb.alignment = BoxContainer.ALIGNMENT_CENTER
	bb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bb.add_theme_constant_override("separation", 10)
	box.add_child(bb)
	_btn(bb, "Mulai misi", func() -> void: start_requested.emit(false))
	_btn(bb, "Keluar", func() -> void: get_tree().quit())
	_garis(box, Color(1, 1, 1, 0.14))
	var help := _lbl(box, "WASD gerak   Shift lari   Ctrl/C jongkok   E interaksi (tahan untuk operasi)\nKlik kiri tembak   R isi ulang   H perban   G lempar benda   Q pemancar getar\nF senter   Tab tujuan   M peta   Esc jeda\n\nBunyi menarik makhluk. Mesin yang kamu nyalakan juga.", 16, Color(0.7, 0.75, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help = help
	_root.add_child(_title)


# ------------------------------------------------------------------ kontrol tampilan
func is_modal() -> bool:
	return _title.visible or _pause.visible or note_open or map_open or _end.visible or _death.visible


func hide_title() -> void:
	_title.visible = false


func set_pause(on: bool) -> void:
	_pause.visible = on
	_pause_main.visible = true
	_pause_opts.visible = false
	get_tree().paused = on
	_update_mouse()


func toggle_map(on: bool) -> void:
	map_open = on
	_map.visible = on
	if on:
		_map_canvas.queue_redraw()
	Game.input_locked = on or note_open
	_update_mouse()


func show_note(title: String, body: String) -> void:
	note_open = true
	_note_title.text = title
	for k: String in TINTA_BB:
		body = body.replace(k, TINTA_BB[k])
	_note_body.text = body
	_note_body.scroll_to_line(0)
	_note.visible = true
	Game.input_locked = true
	_update_mouse()


func close_note() -> void:
	if not note_open:
		return
	note_open = false
	_note.visible = false
	Game.input_locked = map_open
	_update_mouse()


func _update_mouse() -> void:
	var free := _pause.visible or _title.visible or _end.visible or _death.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if (free or Game.touch_mode) else Input.MOUSE_MODE_CAPTURED


func fade_to(a: float, dur: float) -> Tween:
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_fade, "color:a", a, dur)
	return tw


func set_cabin(on: bool, text := "") -> void:
	cabin_active = on
	_cabin.visible = on
	_cross.visible = not on
	_cabin_text.text = text


func set_cabin_text(t: String, bar := -1.0) -> void:
	_cabin_text.text = t
	_cabin_bar_bg.visible = bar >= 0.0
	_cabin_bar.size.x = 260.0 * clampf(bar, 0.0, 1.0)


func show_end(lines: Array) -> void:
	for c in _end.get_children():
		if c is Label:
			c.queue_free()
	_end.visible = true
	_update_mouse()
	var box := _pelat_menu(_end, 680, 14)
	var t := _lbl(box, "NEREVOID", 72, Color(0.85, 0.92, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for ln in lines:
		_lbl(box, str(ln), 22, Color(0.8, 0.85, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
	var bb := VBoxContainer.new()
	bb.add_theme_constant_override("separation", 10)
	box.add_child(bb)
	_btn(bb, "Main lagi", func() -> void:
		Game.new_game()
		Game.started = true
		get_tree().paused = false
		get_tree().reload_current_scene())
	_btn(bb, "Keluar", func() -> void: get_tree().quit())


# ------------------------------------------------------------------ pembaruan
func _on_objective(t: String) -> void:
	_objective.text = t
	_obj_t = 7.0
	_obj_title.visible = t != ""


func _on_subtitle(speaker: String, text: String, seconds: float) -> void:
	_sub_queue.append([speaker, text, seconds])


func _on_toast(t: String) -> void:
	_toast.text = t
	_toast_t = 2.6


func _on_died(_cause: String) -> void:
	_death.visible = true
	_update_mouse()
	var tw := create_tween()
	tw.tween_interval(2.4)
	tw.tween_callback(Game.respawn)


func _refresh_stats() -> void:
	_ammo.text = "%d / %d" % [Game.mag, Game.reserve]
	var parts: Array[String] = []
	if Game.bandages > 0:
		parts.append("Perban x%d [H]" % Game.bandages)
	if Game.emitters > 0:
		parts.append("Pemancar getar x%d [Q]" % Game.emitters)
	_chips.text = "   ".join(parts)
	var it: Array[String] = []
	var names := {"modul_daya": "Modul daya", "roda_katup": "Roda katup", "kartu": "Kartu akses",
		"koper": "Koper arsip", "aktuator": "Aktuator cadangan", "senter": "Senter", "peta": "Peta kertas"}
	for k in names:
		if Game.has_item(k):
			it.append(names[k])
	_items.text = "\n".join(it)


func _process(delta: float) -> void:
	_clock += delta
	_vig_mat.set_shader_parameter("t", _clock)
	_hurt = maxf(0.0, _hurt - delta * 1.6)
	_vig_mat.set_shader_parameter("hurt", _hurt)
	var low := 0.0
	if Game.health < 35.0:
		low = clampf((35.0 - Game.health) / 35.0, 0.0, 1.0)
	_vig_mat.set_shader_parameter("low", low)
	# prompt interaksi
	var show_prompt := false
	if player and player.alive and player.focus and not Game.input_locked and not cabin_active:
		show_prompt = true
		if player.focus_reason != "":
			_prompt.text = player.focus_reason
			_prompt.modulate = Color(1, 1, 1, 0.55)
		else:
			var key := "[E] " if player.focus.hold_time <= 0.0 else "[Tahan E] "
			if Game.touch_mode:
				key = ""
			_prompt.text = key + player.focus.prompt + (" (tahan)" if Game.touch_mode and player.focus.hold_time > 0.0 else "")
			_prompt.modulate = Color(1, 1, 1, 1)
		var prog := player.interact_progress()
		_prompt_bar_bg.visible = prog > 0.0
		_prompt_bar.size.x = 220.0 * prog
	_prompt.visible = show_prompt and not Game.touch_mode   # di mode sentuh teksnya ada di tombol interaksi
	if not show_prompt:
		_prompt_bar_bg.visible = false
	# tujuan memudar; Tab menampilkan lagi
	var tab := Input.is_action_pressed("tujuan") and not _title.visible
	if _obj_t > 0.0:
		_obj_t -= delta
	var a := 1.0 if (tab or _obj_t > 0.0) else 0.0
	if not tab and _obj_t <= 1.0 and _obj_t > 0.0:
		a = _obj_t
	_objective.modulate.a = lerpf(_objective.modulate.a, a, minf(1.0, delta * 8.0))
	_obj_title.modulate.a = _objective.modulate.a
	_items.visible = tab or Game.has_item("koper")
	# subtitle
	if _sub_t > 0.0:
		_sub_t -= delta
		if _sub_t <= 0.0:
			_subtitle.text = ""
	if _sub_t <= 0.0 and not _sub_queue.is_empty():
		var s: Array = _sub_queue.pop_front()
		var who := str(s[0])
		var line := str(s[1])
		_subtitle.text = ("[center][b]%s[/b]  %s[/center]" % [who, line]) if who != "" else ("[center][i]%s[/i][/center]" % line)
		_sub_t = float(s[2])
	# toast
	if _toast_t > 0.0:
		_toast_t -= delta
		_toast.modulate.a = clampf(_toast_t * 2.0, 0.0, 1.0)
	else:
		_toast.modulate.a = 0.0
	_noise_ring.queue_redraw()
	_alas.queue_redraw()
	_subtitle.visible = not (_pause.visible or _title.visible)
	_cross.visible = not (_title.visible or _pause.visible or note_open or map_open or cabin_active)
	var in_game := Game.started and not _title.visible
	_ammo.visible = in_game and not cabin_active
	_chips.visible = in_game and not cabin_active
	if cabin_active:
		_port.queue_redraw()
	if map_open and fmod(_clock, 0.5) < delta:
		_map_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _title.visible or _end.visible or _death.visible:
		return
	if event.is_action_pressed("jeda"):
		if note_open:
			close_note()
		elif map_open:
			toggle_map(false)
		else:
			set_pause(not _pause.visible)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interaksi") and note_open:
		close_note()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("peta") and Game.has_item("peta") and not _pause.visible and not note_open:
		toggle_map(not map_open)


# ------------------------------------------------------------------ peta
func _draw_map() -> void:
	var c := _map_canvas
	var deck := "A"
	var py := 0.0
	if player:
		py = player.global_position.y - 1.0
		deck = "A" if py > -3.0 else ("B" if py > -8.5 else "C")
		if py < -8.0 and player.global_position.x < -26.0 and player.global_position.z > 5.0 and player.global_position.z < 15.0 and py > -11.0:
			deck = "C"
	c.draw_string(Gaya.fon(800), Vector2(4, 28), "STASIUN NADIR", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Gaya.TINTA)
	c.draw_string(Gaya.fon(500), Vector2(220, 27), {"A": "Dek A · Dok", "B": "Dek B · Bengkel dan lab", "C": "Dek C · Pompa dan hanggar"}[deck], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Gaya.TINTA_PUDAR)
	var ya := func(_k: String, _d := false) -> bool: return true
	Cetak.lukis(c, Rect2(0, 52, c.size.x, c.size.y - 82), DECKS[deck], Pintu.V1[deck], Rect2(-43, -7, 86, 32), {
		"tampak": ya, "lewat": ya, "pemain": {"pos": player.global_position, "yaw": player.rotation.y} if player else {}})
	c.draw_string(Gaya.fon(500), Vector2(4, c.size.y - 6), "Panah biru: posisi Anda   ·   [M] atau [Esc] menutup", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Gaya.TINTA_PUDAR)


func refresh_map() -> void:
	if map_open:
		_map_canvas.queue_redraw()


# ------------------------------------------------------------------ mode sentuh
func _slider_row(parent: Control, text: String, lo: float, hi: float, val: float, cb: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(170, 0)
	l.add_theme_font_size_override("font_size", 18)
	row.add_child(l)
	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = 0.05
	sl.value = val
	sl.custom_minimum_size = Vector2(190, 30)
	sl.value_changed.connect(func(v: float) -> void: cb.call(v))
	row.add_child(sl)
	parent.add_child(row)


func _center(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BOTH
	c.offset_left = 0.0
	c.offset_right = 0.0
	c.offset_top = 0.0
	c.offset_bottom = 0.0


## tempatkan kontrol dengan offset relatif terhadap jangkar (tidak bergantung ukuran induk saat dipanggil)
func _box(c: Control, preset: Control.LayoutPreset, off: Vector2, sz: Vector2) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = off.x
	c.offset_top = off.y
	c.offset_right = off.x + sz.x
	c.offset_bottom = off.y + sz.y
	c.grow_horizontal = Control.GROW_DIRECTION_END
	c.grow_vertical = Control.GROW_DIRECTION_END


func _apply_touch_layout() -> void:
	var t := Game.touch_mode
	if _opt_touch_box:
		_opt_touch_box.visible = t
	if t:
		_box(_ammo, Control.PRESET_CENTER_TOP, Vector2(-150, 14), Vector2(300, 40))
		_ammo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_box(_chips, Control.PRESET_CENTER_TOP, Vector2(-210, 54), Vector2(420, 28))
		_chips.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_box(_items, Control.PRESET_TOP_LEFT, Vector2(28, 96), Vector2(320, 120))
		_items.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_subtitle.custom_minimum_size = Vector2(0, 0)
		_box(_subtitle, Control.PRESET_CENTER_BOTTOM, Vector2(-420, -110), Vector2(580, 70))
		_help.text = "Joystick kiri untuk bergerak (dorong penuh untuk lari)\nGeser layar kanan untuk melihat\nTombol TEMBAK dan ambil/pakai muncul di kanan bawah\n\nBunyi menarik makhluk. Mesin yang kamu nyalakan juga."
	else:
		_box(_ammo, Control.PRESET_BOTTOM_RIGHT, Vector2(-330, -76), Vector2(300, 40))
		_ammo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_box(_chips, Control.PRESET_BOTTOM_RIGHT, Vector2(-450, -38), Vector2(420, 28))
		_chips.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_box(_items, Control.PRESET_TOP_RIGHT, Vector2(-350, 24), Vector2(320, 120))
		_items.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_subtitle.custom_minimum_size = Vector2(0, 0)
		_box(_subtitle, Control.PRESET_CENTER_BOTTOM, Vector2(-450, -150), Vector2(900, 60))
		_help.text = "WASD gerak   Shift lari   Ctrl/C jongkok   E interaksi (tahan untuk operasi)\nKlik kiri tembak   R isi ulang   H perban   G lempar benda   Q pemancar getar\nF senter   Tab tujuan   M peta   Esc jeda\n\nBunyi menarik makhluk. Mesin yang kamu nyalakan juga."


func _notification(what: int) -> void:
	if not Game.started or Game.finished or _title == null:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not is_modal() and not cabin_active:
			set_pause(true)
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# tombol kembali Android: tutup panel terbuka, atau buka/tutup jeda
		if note_open:
			close_note()
		elif map_open:
			toggle_map(false)
		elif not (_title.visible or _end.visible or _death.visible):
			set_pause(not _pause.visible)
