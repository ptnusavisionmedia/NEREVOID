class_name Hud
extends CanvasLayer
## Antarmuka NEREVOID: prompt interaksi, tujuan, subtitle, amunisi, vinyet kerusakan, catatan,
## peta kertas, menu jeda/opsi, layar judul, kematian, kabin kapal selam, dan layar akhir.

signal start_requested(continue_game: bool)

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
var _prompt_bar: ColorRect
var _prompt_bar_bg: ColorRect
var _objective: Label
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
var _cabin_bar: ColorRect
var _cabin_bar_bg: ColorRect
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
	l.add_theme_constant_override("outline_size", 4)
	l.horizontal_alignment = halign
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _full(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _btn(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(260, 42)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _build() -> void:
	_root = Control.new()
	_full(_root)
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

	_noise_ring = Control.new()
	_full(_noise_ring)
	_noise_ring.draw.connect(func() -> void:
		if not Game.opt_noise_indicator or player == null:
			return
		var r := clampf(player.noise_level, 0.0, 40.0) * 3.0
		var pos := Vector2(70, _noise_ring.size.y - 90)
		_noise_ring.draw_arc(pos, 22.0, 0, TAU, 32, Color(1, 1, 1, 0.25), 2.0)
		_noise_ring.draw_arc(pos, 4.0 + r * 0.5, 0, TAU, 32, Color(1.0, 0.55, 0.2, 0.9), 2.5)
		_noise_ring.draw_string(ThemeDB.fallback_font, pos + Vector2(-26, 42), "BUNYI", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.6)))
	_root.add_child(_noise_ring)

	_prompt = _lbl(_root, "", 22, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER)
	_box(_prompt, Control.PRESET_CENTER, Vector2(-350, 40), Vector2(700, 30))
	_prompt_bar_bg = ColorRect.new()
	_prompt_bar_bg.color = Color(0, 0, 0, 0.6)
	_box(_prompt_bar_bg, Control.PRESET_CENTER, Vector2(-110, 82), Vector2(220, 8))
	_prompt_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_prompt_bar_bg)
	_prompt_bar = ColorRect.new()
	_prompt_bar.color = Color(1.0, 0.75, 0.25)
	_prompt_bar.size = Vector2(0, 8)
	_prompt_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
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

	# catatan / bacaan
	_note = PanelContainer.new()
	_center(_note)
	_note.custom_minimum_size = Vector2(720, 380)
	_note.visible = false
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 12)
	_note.add_child(nv)
	_note_title = Label.new()
	_note_title.add_theme_font_size_override("font_size", 26)
	_note_title.add_theme_color_override("font_color", Color(1.0, 0.8, 0.4))
	nv.add_child(_note_title)
	_note_body = RichTextLabel.new()
	_note_body.bbcode_enabled = true
	_note_body.fit_content = false
	_note_body.custom_minimum_size = Vector2(680, 270)
	_note_body.add_theme_font_size_override("normal_font_size", 20)
	nv.add_child(_note_body)
	var hint := Label.new()
	hint.text = "[E] atau [Esc] untuk menutup"
	hint.add_theme_font_size_override("font_size", 14)
	hint.modulate = Color(1, 1, 1, 0.6)
	nv.add_child(hint)
	_btn(nv, "Tutup", close_note)
	_root.add_child(_note)

	# peta kertas
	_map = PanelContainer.new()
	_center(_map)
	_map.custom_minimum_size = Vector2(1000, 470)
	_map.visible = false
	_map_canvas = Control.new()
	_map_canvas.custom_minimum_size = Vector2(980, 440)
	_map_canvas.draw.connect(_draw_map)
	_map.add_child(_map_canvas)
	var mclose := Button.new()
	mclose.text = "Tutup"
	mclose.add_theme_font_size_override("font_size", 18)
	mclose.position = Vector2(860, 8)
	mclose.size = Vector2(110, 38)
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
		var c := port.size / 2.0 + Vector2(0, -90)
		var r := minf(port.size.x, port.size.y) * 0.25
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
	_cabin_text = _lbl(_cabin, "", 24, Color(0.8, 1.0, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
	_box(_cabin_text, Control.PRESET_CENTER_BOTTOM, Vector2(-450, -270), Vector2(900, 100))
	_cabin_bar_bg = ColorRect.new()
	_cabin_bar_bg.color = Color(0, 0, 0, 0.6)
	_box(_cabin_bar_bg, Control.PRESET_CENTER_BOTTOM, Vector2(-130, -166), Vector2(260, 10))
	_cabin.add_child(_cabin_bar_bg)
	_cabin_bar = ColorRect.new()
	_cabin_bar.color = Color(0.5, 1.0, 0.8)
	_cabin_bar.size = Vector2(0, 10)
	_cabin_bar_bg.add_child(_cabin_bar)
	_root.add_child(_cabin)


func _build_pause() -> void:
	_pause = Control.new()
	_full(_pause)
	_pause.visible = false
	_pause.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.7)
	_full(bg)
	_pause.add_child(bg)
	_pause_main = VBoxContainer.new()
	(_pause_main as VBoxContainer).add_theme_constant_override("separation", 12)
	_center(_pause_main)
	_lbl(_pause_main, "JEDA", 36, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER)
	_btn(_pause_main, "Lanjutkan", func() -> void: set_pause(false))
	_btn(_pause_main, "Peta", func() -> void:
		set_pause(false)
		toggle_map(true))
	_btn(_pause_main, "Opsi", func() -> void:
		_pause_main.visible = false
		_pause_opts.visible = true)
	_btn(_pause_main, "Mulai ulang dari checkpoint", func() -> void:
		get_tree().paused = false
		Game.respawn())
	_btn(_pause_main, "Keluar", func() -> void: get_tree().quit())
	_pause.add_child(_pause_main)
	_pause_opts = VBoxContainer.new()
	(_pause_opts as VBoxContainer).add_theme_constant_override("separation", 12)
	_center(_pause_opts)
	_pause_opts.visible = false
	_lbl(_pause_opts, "OPSI", 36, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER)
	var c1 := CheckButton.new()
	c1.text = "Indikator bunyi"
	c1.button_pressed = Game.opt_noise_indicator
	c1.add_theme_font_size_override("font_size", 20)
	c1.toggled.connect(func(v: bool) -> void: Game.opt_noise_indicator = v)
	_pause_opts.add_child(c1)
	var c0 := CheckButton.new()
	c0.text = "Tanda pada benda yang bisa dipakai"
	c0.button_pressed = Game.opt_tanda
	c0.add_theme_font_size_override("font_size", 20)
	c0.toggled.connect(func(v: bool) -> void:
		Game.opt_tanda = v
		Game.save_settings())
	_pause_opts.add_child(c0)
	var c2 := CheckButton.new()
	c2.text = "Hitung mundur peluncuran lebih lambat"
	c2.button_pressed = Game.opt_slow_timer
	c2.add_theme_font_size_override("font_size", 20)
	c2.toggled.connect(func(v: bool) -> void: Game.opt_slow_timer = v)
	_pause_opts.add_child(c2)
	c1.toggled.connect(func(_v: bool) -> void: Game.save_settings())
	c2.toggled.connect(func(_v: bool) -> void: Game.save_settings())
	var ct := CheckButton.new()
	ct.text = "Kontrol sentuh"
	ct.button_pressed = Game.touch_mode
	ct.add_theme_font_size_override("font_size", 20)
	ct.toggled.connect(func(v: bool) -> void: Game.set_touch_forced(v))
	_pause_opts.add_child(ct)
	_opt_touch_box = VBoxContainer.new()
	(_opt_touch_box as VBoxContainer).add_theme_constant_override("separation", 6)
	_pause_opts.add_child(_opt_touch_box)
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
	var dl := _lbl(_pause_opts, "Kesulitan", 18, Color(1, 1, 1))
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
	_pause_opts.add_child(ob)
	_btn(_pause_opts, "Kembali", func() -> void:
		_pause_opts.visible = false
		_pause_main.visible = true)
	_pause.add_child(_pause_opts)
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
	add_child(_end)


func _build_title() -> void:
	_title = Control.new()
	_full(_title)
	_title.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.02, 0.03, 0.96)
	_full(bg)
	_title.add_child(bg)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_center(box)
	box.custom_minimum_size = Vector2(600, 0)
	_title.add_child(box)
	var t := _lbl(box, "NEREVOID", 80, Color(0.85, 0.92, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl(box, "STASIUN NADIR", 22, Color(0.9, 0.6, 0.25), HORIZONTAL_ALIGNMENT_CENTER)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 24)
	box.add_child(sp)
	var bb := VBoxContainer.new()
	bb.alignment = BoxContainer.ALIGNMENT_CENTER
	bb.add_theme_constant_override("separation", 10)
	box.add_child(bb)
	_btn(bb, "Mulai misi", func() -> void: start_requested.emit(false))
	_btn(bb, "Keluar", func() -> void: get_tree().quit())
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
	_note_body.text = body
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
	var box := VBoxContainer.new()
	_center(box)
	box.custom_minimum_size = Vector2(600, 0)
	box.add_theme_constant_override("separation", 16)
	_end.add_child(box)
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
	var font := ThemeDB.fallback_font
	var deck := "A"
	var py := 0.0
	if player:
		py = player.global_position.y - 1.0
		deck = "A" if py > -3.0 else ("B" if py > -8.5 else "C")
		if py < -8.0 and player.global_position.x < -26.0 and player.global_position.z > 5.0 and player.global_position.z < 15.0 and py > -11.0:
			deck = "C"
	var sc := 11.0
	var ox := 41.0
	var zmin := {"A": 0.0, "B": -4.0, "C": -6.0}[deck] as float
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.82, 0.76, 0.6), true)
	c.draw_string(font, Vector2(20, 30), "DENAH STASIUN NADIR   DEK %s" % deck, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.25, 0.15, 0.05))
	var origin := Vector2(20, 50)
	for r in DECKS[deck]:
		var rect := Rect2(origin + Vector2((r[2] + ox) * sc, (r[3] - zmin) * sc), Vector2(r[4] * sc, r[5] * sc))
		c.draw_rect(rect, Color(0.9, 0.85, 0.7), true)
		c.draw_rect(rect, Color(0.3, 0.2, 0.1), false, 2.0)
		if str(r[1]) != "" and rect.size.x > 40:
			c.draw_string(font, rect.position + Vector2(5, 17), str(r[1]), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 6, 12, Color(0.25, 0.15, 0.05))
	if player:
		var pp := origin + Vector2((player.global_position.x + ox) * sc, (player.global_position.z - zmin) * sc)
		var dirv := Vector2(-sin(player.rotation.y), -cos(player.rotation.y))
		c.draw_circle(pp, 6.0, Color(0.8, 0.1, 0.05))
		c.draw_line(pp, pp + dirv * 14.0, Color(0.8, 0.1, 0.05), 3.0)
	c.draw_string(font, Vector2(20, c.size.y - 12), "Merah: posisi Anda   [M] atau [Esc] menutup", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.25, 0.15, 0.05))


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
