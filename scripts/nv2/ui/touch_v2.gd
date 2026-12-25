class_name NV2Touch
extends CanvasLayer
## Kontrol sentuh V2 (turunan scripts/game/touch_controls.gd, tanpa ketergantungan pada Game/Hud V1).
##   - Stik mengambang di kiri. Geser di sisi kanan untuk melihat. Tiap jari satu fungsi sampai dilepas.
##   - Tombol: Interaksi (muncul bila ada sasaran), Bantuan, Peta, Catatan, Jeda, Lempar, Senter, Perban, Tembak.
##   - Jari pandang yang melintasi tombol tidak menekannya (peran ditetapkan saat jari turun).
##   - Sasaran sentuh >= 48 px (radius minimal 24) dengan sela >= 8 px pada skala 1.
## Semua aksi dikirim sebagai InputEventAction sehingga sama dengan papan ketik.

const Gaya = preload("res://scripts/ui/gaya_ui.gd")
const STICK_RADIUS := 74.0
const DEAD_ZONE := 0.14
const SPRINT_ON := 0.93
const SPRINT_OFF := 0.80
const TOP_BAR := 80.0
const LOOK_LIMIT := 140.0
const MIN_R := 24.0

var player: Node
var hud: Node
var session: Node
var aktif_diizinkan: bool = false      # mode sentuh menyala (perangkat sentuh, --touch atau opsi)
var skala: float = 1.0                 # 0,8 .. 1,4
var sens: float = 1.0                  # 0,5 .. 2,0
var getar: bool = true
var area_uji: Rect2 = Rect2()          # bila diisi (uji), menggantikan area aman layar

var _ui: Control
var _active: bool = false
var _touches: Dictionary = {}          # indeks -> {"role": String, "id": String}
var _stick_idx: int = -1
var _stick_origin: Vector2 = Vector2.ZERO
var _stick_pos: Vector2 = Vector2.ZERO
var _stick_sprint: bool = false
var _held_actions: Dictionary = {}
var _btns: Array[Dictionary] = []
var _alpha: float = 0.6
var _idle_t: float = 0.0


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


func pasang(p: Node, h: Node, s: Node) -> void:
	player = p
	hud = h
	session = s


# ------------------------------------------------------------------ definisi tombol
func _btn(id: String, action: String, anchor: String, off: Vector2, r: float, mode: String, cap: String, cond: Callable) -> void:
	_btns.append({"id": id, "action": action, "anchor": anchor, "off": off, "r": r, "mode": mode, "cap": cap, "cond": cond, "idx": -1})


func _fokus_ada() -> bool:
	if player == null:
		return false
	var f: Variant = player.get("focus")
	if f != null:
		return true
	var s: Variant = player.get("interact_prompt")
	return s != null and String(s) != ""


func _punya(nama: String) -> bool:
	return session != null and session.has_method("sudah_punya") and bool(session.call("sudah_punya", nama))


func _prop_int(o: Object, nama: String) -> int:
	if o == null:
		return 0
	var v: Variant = o.get(nama)
	return int(v) if v != null else 0


func _k3() -> bool:
	return session != null and session.get("kampanye") != null


func _build_buttons() -> void:
	_btn("tembak", "tembak", "br", Vector2(-104, -100), 52.0, "hold", "Tembak", func() -> bool:
		return _prop_int(session, "peluru") > 0 or _k3())
	_btn("interaksi", "interaksi", "br", Vector2(-104, -214), 46.0, "hold", "Ambil", func() -> bool:
		return _fokus_ada())
	_btn("lempar", "lempar", "br", Vector2(-214, -62), 30.0, "hold", "Lempar", func() -> bool: return true)
	_btn("senter", "senter", "br", Vector2(-290, -62), 30.0, "hold", "Senter", func() -> bool:
		return _punya("senter"))
	_btn("perban", "perban", "br", Vector2(-214, -134), 30.0, "hold", "Perban", func() -> bool:
		return (_prop_int(session, "perban") > 0 or (_k3() and (session.kampanye.punya("perban") or session.kampanye.punya("p3k")))) and float(session.get("hp")) < float(session.get("hp_max")) - 0.5)
	_btn("isi_ulang", "k3_isi", "br", Vector2(-290, -134), 30.0, "tap", "Isi", func() -> bool: return _k3() and session.kampanye.bisa_isi())
	_btn("k3_ganti", "k3_ganti", "br", Vector2(-214, -206), 30.0, "tap", "Ganti", _k3)
	_btn("k3_bidik", "k3_bidik", "br", Vector2(-290, -206), 30.0, "hold", "Bidik", _k3)
	_btn("k3_tas", "k3_tas", "tr", Vector2(-308, 36), 26.0, "tap", "Tas", _k3)
	# deret atas kanan: Bantuan, Peta, Catatan, Jeda
	_btn("jeda", "nv2_jeda", "tr", Vector2(-36, 36), 26.0, "tap", "Jeda", func() -> bool: return true)
	_btn("jurnal", "nv2_jurnal", "tr", Vector2(-104, 36), 26.0, "tap", "Buku", func() -> bool: return true)
	_btn("peta", "nv2_peta", "tr", Vector2(-172, 36), 26.0, "tap", "Peta", func() -> bool: return true)
	_btn("bantuan", "nv2_bantuan", "tr", Vector2(-240, 36), 26.0, "tap", "Bantu", func() -> bool: return true)


# ------------------------------------------------------------------ tata letak
func _viewport_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func safe_rect() -> Rect2:
	var vp := _viewport_size()
	if area_uji.size.x > 0.0:
		return area_uji
	var win := Vector2(DisplayServer.window_get_size())
	var r := Rect2(Vector2.ZERO, vp)
	if win.x < 1.0 or win.y < 1.0:
		return r
	var sa: Rect2i = DisplayServer.get_display_safe_area()
	if sa.size.x <= 0 or sa.size.y <= 0:
		return r
	var k := Vector2(vp.x / win.x, vp.y / win.y)
	var left := clampf(float(sa.position.x), 0.0, win.x * 0.2) * k.x
	var top := clampf(float(sa.position.y), 0.0, win.y * 0.2) * k.y
	var right := clampf(win.x - float(sa.position.x + sa.size.x), 0.0, win.x * 0.2) * k.x
	var bottom := clampf(win.y - float(sa.position.y + sa.size.y), 0.0, win.y * 0.2) * k.y
	return Rect2(Vector2(left, top), vp - Vector2(left + right, top + bottom))


func btn_radius(b: Dictionary) -> float:
	return maxf(MIN_R, float(b.r) * skala)


func btn_center(b: Dictionary) -> Vector2:
	var sr := safe_rect()
	var off: Vector2 = b.off
	var c: Vector2
	match String(b.anchor):
		"br":
			c = sr.end + off * skala
		"tr":
			c = Vector2(sr.end.x, sr.position.y) + off * skala
		_:
			c = Vector2(sr.position.x + sr.size.x * 0.5, sr.end.y) + off * skala
	var r := btn_radius(b)
	return Vector2(clampf(c.x, sr.position.x + r + 2.0, sr.end.x - r - 2.0), clampf(c.y, sr.position.y + r + 2.0, sr.end.y - r - 2.0))


func btn_visible(b: Dictionary) -> bool:
	if int(b.idx) >= 0:
		return true
	var c: Callable = b.cond
	return bool(c.call())


func tombol_terlihat() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for b in _btns:
		if btn_visible(b):
			r.append(b)
	return r


func stick_radius() -> float:
	return STICK_RADIUS * skala


# ------------------------------------------------------------------ aktif / nonaktif
func hitung_aktif() -> bool:
	if not aktif_diizinkan or player == null:
		return false
	var hidup: Variant = player.get("alive")
	if hidup != null and not bool(hidup):
		return false
	if get_tree().paused:
		return false
	if hud != null and hud.has_method("is_modal") and bool(hud.call("is_modal")):
		return false
	return true


func _process(delta: float) -> void:
	var now := hitung_aktif()
	if now != _active:
		_active = now
		if not now:
			release_all()
		_ui.visible = now
	if not _active:
		return
	var touching := not _touches.is_empty()
	_idle_t = 0.0 if touching else _idle_t + delta
	var target := 0.9 if touching else (0.6 if _idle_t < 4.0 else 0.42)
	_alpha = lerpf(_alpha, target, minf(1.0, delta * 6.0))
	_ui.queue_redraw()


func sedang_aktif() -> bool:
	return _active


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		release_all()


# ------------------------------------------------------------------ aksi
func _act(name: String, pressed: bool, strength: float = 1.0) -> void:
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


func jumlah_sentuhan() -> int:
	return _touches.size()


# ------------------------------------------------------------------ masukan sentuh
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
		if getar:
			Input.vibrate_handheld(10)
		return
	var vp := _viewport_size()
	var sr := safe_rect()
	if pos.x < sr.position.x + sr.size.x * 0.42 and pos.y > TOP_BAR and _stick_idx == -1:
		_stick_idx = idx
		var r := stick_radius()
		_stick_origin = Vector2(
			clampf(pos.x, sr.position.x + r + 8.0, sr.position.x + sr.size.x * 0.42),
			clampf(pos.y, TOP_BAR + r, maxf(TOP_BAR + r, vp.y - r - 8.0)))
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
				_look(rel)   # tombol tembak boleh digeser untuk membidik


func _look(rel: Vector2) -> void:
	if player == null or not player.has_method("look_by"):
		return
	player.call("look_by", rel.limit_length(LOOK_LIMIT) * sens)


func _press_button(b: Dictionary) -> void:
	if String(b.mode) == "tap":
		_tap(String(b.action))
	else:
		_act(String(b.action), true)


func _release_button(b: Dictionary) -> void:
	if String(b.mode) == "hold":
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
	if not _stick_sprint and norm >= SPRINT_ON:
		_stick_sprint = true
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
	var r := stick_radius()
	if _stick_idx >= 0:
		Gaya.gelang(_ui, _stick_origin, r, "gelang_alas", 0.6 * a + 0.3)
		Gaya.gelang(_ui, _stick_pos, r * 0.42, "gelang_utama" if _stick_sprint else "gelang", 0.5 * a + 0.45)
	else:
		var sr := safe_rect()
		var ghost := Vector2(sr.position.x + 120.0 * skala, sr.end.y - 100.0 * skala)
		Gaya.gelang(_ui, ghost, r, "gelang_alas", 0.35 * a + 0.12)
		Gaya.gelang(_ui, ghost, r * 0.42, "gelang", 0.35 * a + 0.12)
	for b in _btns:
		if not btn_visible(b):
			continue
		var c := btn_center(b)
		var rr := btn_radius(b)
		var id := String(b.id)
		var pressed := int(b.idx) >= 0
		Gaya.gelang(_ui, c, rr, "gelang_tekan" if pressed else ("gelang_utama" if id == "interaksi" else "gelang"), 1.0 if pressed else 0.5 * a + 0.45)
		Gaya.ikon(_ui, id, c, rr, Color(0.97, 0.97, 0.93, 1.0 if pressed else 0.35 * a + 0.6))
		var cap := String(b.cap)
		var fs := clampi(int(rr * 0.42), 11, 14)
		var sz: Vector2 = Gaya.fon(600).get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		Gaya.tulis(_ui, c + Vector2(-sz.x * 0.5, rr + fs * 0.55), cap, fs, Color(0.97, 0.97, 0.93, 0.95))
		if id == "interaksi" and player != null:
			var txt := ""
			var f: Variant = player.get("focus")
			if f != null and f is Object and (f as Object).get("prompt") != null:
				txt = String((f as Object).get("prompt"))
			elif player.get("interact_prompt") != null:
				txt = String(player.get("interact_prompt"))
			if txt != "":
				Gaya.papan_teks(_ui, c, rr, txt, 17, safe_rect())
