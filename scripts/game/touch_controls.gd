class_name TouchControls
extends CanvasLayer
## Kontrol sentuh untuk Android/iOS (aktif otomatis di perangkat sentuh, atau lewat opsi di desktop).
##   - Joystick mengambang di sisi kiri (muncul di bawah ibu jari). Dorong penuh = lari.
##   - Geser di sisi kanan untuk melihat. Tombol tembak juga bisa digeser untuk membidik.
##   - Tombol hanya muncul bila relevan (interaksi, perban, pemancar, senter, kabin) agar layar tetap bersih.
## Seluruh tampilan digambar dalam satu Control; semua jari dilacak per indeks sentuhan (multi-touch aman).

const Gaya = preload("res://scripts/ui/gaya_ui.gd")
const STICK_RADIUS := 74.0
const DEAD_ZONE := 0.14
const SPRINT_ON := 0.93
const SPRINT_OFF := 0.80
const TOP_BAR := 96.0
const LOOK_LIMIT := 140.0

var player: Player
var hud: Hud

var _ui: Control
var _active := false
var _touches: Dictionary = {}          # indeks -> {"role": String, "id": String}
var _stick_idx := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _stick_sprint := false
var _held_actions: Dictionary = {}     # nama aksi -> true
var _crouch_latched := false
var _btns: Array[Dictionary] = []
var _alpha := 0.55
var _idle_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 11
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_draw_ui)
	add_child(_ui)
	_build_buttons()
	_ui.visible = false
	Game.settings_changed.connect(func() -> void: _ui.queue_redraw())


func setup(p: Player, h: Hud) -> void:
	player = p
	hud = h


# ------------------------------------------------------------------ definisi tombol
func _btn(id: String, action: String, anchor: String, off: Vector2, r: float, mode: String, cond: Callable) -> void:
	_btns.append({"id": id, "action": action, "anchor": anchor, "off": off, "r": r, "mode": mode, "cond": cond, "idx": -1})


func _build_buttons() -> void:
	var always := func() -> bool: return not _in_cabin()
	_btn("tembak", "tembak", "br", Vector2(-104, -108), 62.0, "hold", always)
	_btn("interaksi", "interaksi", "br", Vector2(-104, -236), 50.0, "hold", func() -> bool:
		return (not _in_cabin()) and player != null and player.focus != null)
	_btn("isi_ulang", "isi_ulang", "br", Vector2(-228, -62), 34.0, "hold", func() -> bool:
		return (not _in_cabin()) and Game.mag < Game.MAG_SIZE and Game.reserve > 0)
	_btn("lompat", "lompat", "br", Vector2(-228, -150), 34.0, "hold", always)
	_btn("jongkok", "jongkok", "br", Vector2(-310, -104), 34.0, "toggle", always)
	_btn("lempar", "lempar", "br", Vector2(-300, -200), 30.0, "hold", always)
	_btn("perban", "perban", "br", Vector2(-224, -238), 30.0, "hold", func() -> bool:
		return (not _in_cabin()) and Game.bandages > 0 and Game.health < Game.MAX_HEALTH - 0.5)
	_btn("pemancar", "pemancar", "br", Vector2(-380, -150), 30.0, "hold", func() -> bool:
		return (not _in_cabin()) and Game.emitters > 0)
	_btn("senter", "senter", "br", Vector2(-380, -66), 30.0, "hold", func() -> bool:
		return (not _in_cabin()) and Game.has_item("senter"))
	_btn("jeda", "jeda", "tr", Vector2(-44, 46), 26.0, "tap", func() -> bool: return true)
	_btn("tujuan", "tujuan", "tr", Vector2(-112, 46), 26.0, "hold", func() -> bool: return not _in_cabin())
	_btn("peta", "peta", "tr", Vector2(-180, 46), 26.0, "tap", func() -> bool:
		return (not _in_cabin()) and Game.has_item("peta"))
	# kabin kapal selam: dua tombol besar di tengah bawah
	_btn("kunci_koper", "isi_ulang", "bc", Vector2(-120, -120), 56.0, "hold", func() -> bool:
		return _in_cabin() and Game.has_item("koper") and not Game.flag("koper_terkunci"))
	_btn("palka", "interaksi", "bc", Vector2(120, -120), 56.0, "hold", func() -> bool:
		return _in_cabin() and not Game.flag("palka_tertutup"))


func _in_cabin() -> bool:
	return hud != null and hud.cabin_active


# ------------------------------------------------------------------ tata letak
func _viewport_size() -> Vector2:
	return get_viewport().get_visible_rect().size


## area aman layar (takik/pojok bulat) dalam koordinat viewport
func safe_rect() -> Rect2:
	var vp := _viewport_size()
	var win := Vector2(DisplayServer.window_get_size())
	var r := Rect2(Vector2.ZERO, vp)
	if win.x < 1.0 or win.y < 1.0:
		return r
	var sa := DisplayServer.get_display_safe_area()
	if sa.size.x <= 0 or sa.size.y <= 0:
		return r
	var k := Vector2(vp.x / win.x, vp.y / win.y)
	var left := clampf(float(sa.position.x), 0.0, win.x * 0.2) * k.x
	var top := clampf(float(sa.position.y), 0.0, win.y * 0.2) * k.y
	var right := clampf(win.x - float(sa.position.x + sa.size.x), 0.0, win.x * 0.2) * k.x
	var bottom := clampf(win.y - float(sa.position.y + sa.size.y), 0.0, win.y * 0.2) * k.y
	return Rect2(Vector2(left, top), vp - Vector2(left + right, top + bottom))


func btn_center(b: Dictionary) -> Vector2:
	var sr := safe_rect()
	var s := Game.touch_scale
	var off: Vector2 = b.off
	match String(b.anchor):
		"br":
			return sr.end + off * s
		"tr":
			return Vector2(sr.end.x, sr.position.y) + off * s
		_:
			return Vector2(sr.position.x + sr.size.x * 0.5, sr.end.y) + off * s


func btn_radius(b: Dictionary) -> float:
	return float(b.r) * Game.touch_scale


func btn_visible(b: Dictionary) -> bool:
	if int(b.idx) >= 0:
		return true
	var c: Callable = b.cond
	return bool(c.call())


func stick_radius() -> float:
	return STICK_RADIUS * Game.touch_scale


# ------------------------------------------------------------------ aktif/nonaktif
func _compute_active() -> bool:
	if not Game.touch_mode or player == null or hud == null:
		return false
	if not Game.started or Game.finished or not player.alive:
		return false
	if get_tree().paused or hud.is_modal():
		return false
	return true


func _process(delta: float) -> void:
	var now := _compute_active()
	if now != _active:
		_active = now
		if not now:
			release_all()
		_ui.visible = now
	if not _active:
		return
	var touching := not _touches.is_empty()
	_idle_t = 0.0 if touching else _idle_t + delta
	var target := 0.9 if touching else (0.55 if _idle_t < 4.0 else 0.38)
	_alpha = lerpf(_alpha, target, minf(1.0, delta * 6.0))
	_ui.queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		release_all()


# ------------------------------------------------------------------ aksi
func _act(name: String, pressed: bool, strength := 1.0) -> void:
	var was: bool = _held_actions.get(name, false)
	if pressed == was:
		return
	var ev := InputEventAction.new()
	ev.action = name
	ev.pressed = pressed
	ev.strength = strength if pressed else 0.0
	Input.parse_input_event(ev)
	if pressed:
		_held_actions[name] = true
	else:
		_held_actions.erase(name)


func _tap(name: String) -> void:
	var a := InputEventAction.new()
	a.action = name
	a.pressed = true
	Input.parse_input_event(a)
	var b := InputEventAction.new()
	b.action = name
	b.pressed = false
	Input.parse_input_event(b)


func release_all() -> void:
	for n in _held_actions.keys():
		Input.action_release(n)
	_held_actions.clear()
	_touches.clear()
	_stick_idx = -1
	_stick_sprint = false
	for b in _btns:
		b.idx = -1
	# pegangan jongkok bersifat tuas: lepaskan juga agar pemain tidak terjebak jongkok
	_crouch_latched = false


# ------------------------------------------------------------------ input sentuhan
func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_down(t.index, t.position)
		else:
			_up(t.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		_move(d.index, d.position, d.relative)


func _hit_button(pos: Vector2) -> int:
	var best := -1
	var best_d := 1e9
	for i in _btns.size():
		var b: Dictionary = _btns[i]
		if not btn_visible(b):
			continue
		var d := pos.distance_to(btn_center(b))
		if d <= btn_radius(b) * 1.18 and d < best_d:
			best = i
			best_d = d
	return best


func _down(idx: int, pos: Vector2) -> void:
	if _touches.has(idx):
		return
	var bi := _hit_button(pos)
	if bi >= 0:
		var b: Dictionary = _btns[bi]
		if int(b.idx) >= 0:
			return
		b.idx = idx
		_touches[idx] = {"role": "btn", "id": String(b.id), "bi": bi}
		_press_button(b)
		Game.vibrate(10)
		return
	if _in_cabin():
		return   # di kabin hanya tombol yang aktif; sentuhan lain diabaikan
	var vp := _viewport_size()
	var sr := safe_rect()
	if pos.x < sr.position.x + sr.size.x * 0.42 and pos.y > TOP_BAR and _stick_idx == -1:
		_stick_idx = idx
		var r := stick_radius()
		_stick_origin = Vector2(
			clampf(pos.x, sr.position.x + r + 8.0, sr.position.x + sr.size.x * 0.42),
			clampf(pos.y, TOP_BAR + r, vp.y - r - 8.0))
		_stick_pos = pos
		_touches[idx] = {"role": "stick", "id": "stick"}
		_update_stick()
		return
	_touches[idx] = {"role": "look", "id": "look"}


func _up(idx: int) -> void:
	if not _touches.has(idx):
		return
	var t: Dictionary = _touches[idx]
	_touches.erase(idx)
	match String(t.role):
		"stick":
			_stick_idx = -1
			_stick_sprint = false
			for a in ["maju", "mundur", "kiri", "kanan", "lari"]:
				_act(a, false)
		"btn":
			var b: Dictionary = _btns[int(t.bi)]
			b.idx = -1
			_release_button(b)


func _move(idx: int, pos: Vector2, rel: Vector2) -> void:
	if not _touches.has(idx):
		return
	var t: Dictionary = _touches[idx]
	match String(t.role):
		"stick":
			_stick_pos = pos
			_update_stick()
		"look":
			_look(rel)
		"btn":
			if String(t.id) == "tembak":
				_look(rel)


func _look(rel: Vector2) -> void:
	if player == null:
		return
	var r := rel.limit_length(LOOK_LIMIT) * Game.touch_sens
	player.look_by(r)


func _press_button(b: Dictionary) -> void:
	var mode := String(b.mode)
	var action := String(b.action)
	if mode == "tap":
		_tap(action)
	elif mode == "toggle":
		_crouch_latched = not _crouch_latched
		_act(action, _crouch_latched)
	else:
		_act(action, true)


func _release_button(b: Dictionary) -> void:
	var mode := String(b.mode)
	if mode == "hold":
		_act(String(b.action), false)


func _update_stick() -> void:
	var r := stick_radius()
	var v := _stick_pos - _stick_origin
	var dist := v.length()
	var norm := minf(dist / r, 1.0)
	if dist > r:
		_stick_pos = _stick_origin + v / dist * r
	var mag := 0.0
	if norm > DEAD_ZONE:
		mag = (norm - DEAD_ZONE) / (1.0 - DEAD_ZONE)
	var dir := v.normalized() if dist > 0.001 else Vector2.ZERO
	var vec := dir * mag
	_axis("kanan", maxf(vec.x, 0.0))
	_axis("kiri", maxf(-vec.x, 0.0))
	_axis("mundur", maxf(vec.y, 0.0))
	_axis("maju", maxf(-vec.y, 0.0))
	# lari: dorong penuh; histeresis agar tidak berkedip
	if not _stick_sprint and norm >= SPRINT_ON:
		_stick_sprint = true
		if _crouch_latched:
			_crouch_latched = false
			_act("jongkok", false)
	elif _stick_sprint and norm < SPRINT_OFF:
		_stick_sprint = false
	_act("lari", _stick_sprint)


func _axis(name: String, strength: float) -> void:
	if strength > 0.001:
		Input.action_press(name, strength)
		_held_actions[name] = true
	elif _held_actions.get(name, false):
		Input.action_release(name)
		_held_actions.erase(name)


# ------------------------------------------------------------------ gambar
func _draw_ui() -> void:
	if not _active:
		return
	var a := _alpha
	# joystick
	var r := stick_radius()
	if _in_cabin():
		pass
	elif _stick_idx >= 0:
		Gaya.gelang(_ui, _stick_origin, r, "gelang_alas", 0.6 * a + 0.3)
		Gaya.gelang(_ui, _stick_pos, r * 0.42, "gelang_utama" if _stick_sprint else "gelang", 0.5 * a + 0.45)
	else:
		var sr := safe_rect()
		var ghost := Vector2(sr.position.x + 150.0 * Game.touch_scale, sr.end.y - 130.0 * Game.touch_scale)
		Gaya.gelang(_ui, ghost, r, "gelang_alas", 0.35 * a + 0.12)
		Gaya.gelang(_ui, ghost, r * 0.42, "gelang", 0.35 * a + 0.12)
	# tombol
	for b in _btns:
		if not btn_visible(b):
			continue
		var c := btn_center(b)
		var rr := btn_radius(b)
		var id := String(b.id)
		var pressed: bool = int(b.idx) >= 0 or (id == "jongkok" and _crouch_latched)
		Gaya.gelang(_ui, c, rr, "gelang_tekan" if pressed else ("gelang_utama" if id == "interaksi" else "gelang"), 1.0 if pressed else 0.5 * a + 0.4)
		Gaya.ikon(_ui, id, c, rr, Color(0.97, 0.97, 0.93, 1.0 if pressed else 0.4 * a + 0.55))
		if id == "interaksi" and player != null and player.focus != null:
			Gaya.papan_teks(_ui, c, rr, player.focus.prompt if player.focus_reason == "" else "...", 17, safe_rect())
		if id in ["kunci_koper", "palka"]:
			var cap := "KUNCI KOPER" if id == "kunci_koper" else "PUTAR PALKA"
			var sz2: Vector2 = Gaya.fon(600).get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
			Gaya.tulis(_ui, c + Vector2(-sz2.x / 2.0, rr + 22.0), cap, 16, Color(0.8, 1, 0.9, 0.95))
