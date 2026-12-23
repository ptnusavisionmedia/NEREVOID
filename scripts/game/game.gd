extends Node
## Autoload "Game": keadaan permainan (flag, barang, amunisi, checkpoint), bus kejadian, dan input.
## Seluruh keadaan dunia diturunkan dari data di sini sehingga muat ulang checkpoint cukup memuat ulang scene.

signal noise_made(pos: Vector3, radius: float, kind: String)
signal objective_changed(text: String)
signal subtitle(speaker: String, text: String, seconds: float)
signal flag_changed(flag_name: String)
signal stats_changed
signal toast(text: String)
signal player_died(cause: String)
signal checkpoint_saved(idx: int)
signal ending(kind: String)
signal settings_changed

const MAX_HEALTH := 100.0
const MAG_SIZE := 8

var flags: Dictionary = {}
var items: Dictionary = {}
var taken: Dictionary = {}
var dead: Dictionary = {}
var mag := MAG_SIZE
var reserve := 8
var health := MAX_HEALTH
var bandages := 0
var emitters := 0
var objective := ""
var kondisi := 0
var checkpoint := -1
var cp_pos := Vector3.ZERO
var cp_yaw := 0.0
var play_time := 0.0
var deaths := 0
var started := false
var finished := false
var input_locked := false

# opsi
var opt_noise_indicator := false
var opt_tanda := true          # tanda di atas benda yang bisa dipakai
var opt_slow_timer := false
var opt_damage_scale := 1.0      # mudah 0,6 / normal 1,0 / sulit 1,4

# kontrol sentuh
var touch_mode := false
var touch_scale := 1.0        # 0,8 .. 1,4
var touch_sens := 1.0         # 0,5 .. 2,0
var touch_vibrate := true
var touch_forced := false     # paksa mode sentuh di desktop (uji / layar sentuh)

const SETTINGS_PATH := "user://pengaturan.cfg"

var station: Node = null
var player: Node3D = null
var level: Node = null
var touch_ui: Node = null

var _snap: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	_register_input()
	apply_input_mode()


## Android dan iOS otomatis memakai kontrol sentuh; desktop bisa dipaksa lewat opsi atau argumen --touch
func detect_touch() -> bool:
	return OS.has_feature("android") or OS.has_feature("ios") or touch_forced or ("--touch" in OS.get_cmdline_user_args())


func apply_input_mode() -> void:
	touch_mode = detect_touch()
	if not InputMap.has_action("tembak"):
		InputMap.add_action("tembak")
	# di mode sentuh, tombol mouse (hasil emulasi dari sentuhan) tidak boleh menembak
	InputMap.action_erase_events("tembak")
	if not touch_mode:
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("tembak", mb)
	settings_changed.emit()


func set_touch_forced(v: bool) -> void:
	touch_forced = v
	apply_input_mode()
	save_settings()


func vibrate(ms: int) -> void:
	if touch_mode and touch_vibrate:
		Input.vibrate_handheld(ms)


func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) != OK:
		return
	opt_noise_indicator = bool(cf.get_value("game", "indikator_bunyi", false))
	opt_tanda = bool(cf.get_value("game", "tanda_benda", true))
	opt_slow_timer = bool(cf.get_value("game", "hitung_mundur_lambat", false))
	opt_damage_scale = clampf(float(cf.get_value("game", "kerusakan", 1.0)), 0.4, 2.0)
	touch_scale = clampf(float(cf.get_value("sentuh", "ukuran", 1.0)), 0.8, 1.4)
	touch_sens = clampf(float(cf.get_value("sentuh", "sensitivitas", 1.0)), 0.5, 2.0)
	touch_vibrate = bool(cf.get_value("sentuh", "getar", true))
	touch_forced = bool(cf.get_value("sentuh", "paksa", false))


func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("game", "indikator_bunyi", opt_noise_indicator)
	cf.set_value("game", "tanda_benda", opt_tanda)
	cf.set_value("game", "hitung_mundur_lambat", opt_slow_timer)
	cf.set_value("game", "kerusakan", opt_damage_scale)
	cf.set_value("sentuh", "ukuran", touch_scale)
	cf.set_value("sentuh", "sensitivitas", touch_sens)
	cf.set_value("sentuh", "getar", touch_vibrate)
	cf.set_value("sentuh", "paksa", touch_forced)
	cf.save(SETTINGS_PATH)   # gagal diam-diam bila folder pengguna tidak bisa ditulis


func _process(delta: float) -> void:
	if started and not finished and not get_tree().paused:
		play_time += delta


# ------------------------------------------------------------------ input
func _register_input() -> void:
	var keys := {
		"maju": KEY_W, "mundur": KEY_S, "kiri": KEY_A, "kanan": KEY_D,
		"lari": KEY_SHIFT, "jongkok": KEY_CTRL, "lompat": KEY_SPACE,
		"interaksi": KEY_E, "isi_ulang": KEY_R, "perban": KEY_H,
		"lempar": KEY_G, "pemancar": KEY_Q, "senter": KEY_F,
		"tujuan": KEY_TAB, "peta": KEY_M, "jeda": KEY_ESCAPE,
	}
	for a in keys:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
		var ev := InputEventKey.new()
		ev.physical_keycode = keys[a]
		InputMap.action_add_event(a, ev)
	if not InputMap.has_action("tembak"):
		InputMap.add_action("tembak")
	# alternatif jongkok: C
	var c := InputEventKey.new()
	c.physical_keycode = KEY_C
	InputMap.action_add_event("jongkok", c)


# ------------------------------------------------------------------ flag dan barang
func flag(n: String) -> bool:
	return flags.get(n, false)


func set_flag(n: String, v := true) -> void:
	if flags.get(n, false) == v:
		return
	flags[n] = v
	flag_changed.emit(n)


func has_item(n: String) -> bool:
	return items.get(n, false)


func give_item(n: String) -> void:
	items[n] = true
	stats_changed.emit()


func remove_item(n: String) -> void:
	items.erase(n)
	stats_changed.emit()


func set_objective(t: String) -> void:
	objective = t
	objective_changed.emit(t)


func say(speaker: String, text: String, seconds := 4.0) -> void:
	subtitle.emit(speaker, text, seconds)


func notify(t: String) -> void:
	toast.emit(t)


func emit_noise(pos: Vector3, radius: float, kind := "") -> void:
	if radius <= 0.0:
		return
	noise_made.emit(pos, radius, kind)


# ------------------------------------------------------------------ peluru dan kesehatan
func add_reserve(n: int) -> void:
	reserve += n
	stats_changed.emit()


func add_bandage(n := 1) -> void:
	bandages += n
	stats_changed.emit()


func add_emitter(n := 1) -> void:
	emitters += n
	stats_changed.emit()


# ------------------------------------------------------------------ checkpoint
func save_checkpoint(idx: int, pos: Vector3, yaw: float) -> void:
	if idx <= checkpoint:
		return
	checkpoint = idx
	cp_pos = pos
	cp_yaw = yaw
	_snap = {
		"flags": flags.duplicate(), "items": items.duplicate(), "taken": taken.duplicate(),
		"dead": dead.duplicate(), "mag": mag, "reserve": reserve, "health": health,
		"bandages": bandages, "emitters": emitters, "objective": objective, "kondisi": kondisi,
	}
	checkpoint_saved.emit(idx)


func new_game() -> void:
	flags.clear()
	items.clear()
	taken.clear()
	dead.clear()
	mag = MAG_SIZE
	reserve = 8
	health = MAX_HEALTH
	bandages = 0
	emitters = 0
	objective = ""
	kondisi = 0
	checkpoint = -1
	play_time = 0.0
	deaths = 0
	finished = false
	input_locked = false
	_snap = {}


func respawn() -> void:
	if _snap.is_empty():
		new_game()
	else:
		flags = _snap.flags.duplicate()
		items = _snap.items.duplicate()
		taken = _snap.taken.duplicate()
		dead = _snap.dead.duplicate()
		mag = _snap.mag
		reserve = _snap.reserve
		bandages = _snap.bandages
		emitters = _snap.emitters
		objective = _snap.objective
		kondisi = _snap.kondisi
		health = maxf(float(_snap.health), 60.0)
	deaths += 1
	input_locked = false
	get_tree().paused = false
	get_tree().reload_current_scene()


func fmt_time(t: float) -> String:
	return "%02d:%02d" % [floori(t / 60.0), int(t) % 60]
