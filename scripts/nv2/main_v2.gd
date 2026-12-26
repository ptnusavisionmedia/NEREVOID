extends Node
## Scene masuk NEREVOID V2.2 "Stasiun Nadir": menyusun peta V2, pemain, NV2Session, NV2Threat, NV2Hud, runtime mekanisme,
## pengikat interaksi dan penghubung. Menu: Permainan baru (Cerita/Normal/Sulit), Lanjutkan, Pratinjau peta bebas.
## Jalankan: godot --path . res://scenes/nv2/main_v2.tscn
## Argumen uji (lingkungan): NV2_AUTOSTART=1, NV2_MODE=0|1|2|cerita|normal|sulit, NV2_CONTINUE=1, NV2_PRATINJAU=1,
## NV2_SAVE_DIR=<jalur>, NV2_PETA=<res://...tscn>. Juga argumen setelah `--`: --autostart --mode=1 --continue --pratinjau.

const PlayerScript := preload("res://scripts/nv2/player_v2.gd")
const RuntimeScript := preload("res://scripts/nv2/world/mech_runtime.gd")
const InteraksiScript := preload("res://scripts/nv2/world/interaksi_dunia.gd")
const PenghubungScript := preload("res://scripts/nv2/world/penghubung.gd")
const KameraScript := preload("res://scripts/nv2/world/kamera_bebas.gd")
const Pemain3Script := preload("res://scripts/nv3/pemain3.gd")
const PETA_KAMPANYE := "res://scenes/levels/nadir_v2/v3/stasiun_nadir.tscn"
const NAV_KAMPANYE := "res://data/nav_v2/v3/nadir_v2_nav_%d.res"
const PETA_BAWAAN := "res://scenes/levels/nadir_v2/stasiun_nadir.tscn"

signal dunia_siap

const Gaya = preload("res://scripts/ui/gaya_ui.gd")
var peta_path: String = PETA_BAWAAN
var peta_instans: Node3D = null          # uji: peta pengganti (mis. dunia dummy); dipakai sekali
var nav_override: NavigationMesh = null  # uji: navmesh pengganti
var skala_waktu: float = 1.0             # uji: mempercepat gerak mekanisme
var tanpa_menu: bool = false             # uji: tidak membuat menu
var tunda_pulih: float = 1.6
var sesi: NV2Session = null
var peta: Node3D = null
var pemain: CharacterBody3D = null
var hud: NV2Hud = null
var ancaman: NV2Threat = null
var runtime: Node = null
var ida: Node = null
var hub: Node = null
var suara: NV2Suara = null
var kamera: Node3D = null
var dunia3: K3Dunia = null
var ui3: K3Ui = null
var menu: CanvasLayer = null
var mode_pilihan: int = 1
var sedang_main: bool = false
var pratinjau: bool = false


func _ready() -> void:
	var peta_env: String = OS.get_environment("NV2_PETA")
	if peta_env != "":
		peta_path = peta_env
	if tanpa_menu:
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var auto: bool = OS.get_environment("NV2_AUTOSTART") == "1" or "--autostart" in args
	var lanjut: bool = OS.get_environment("NV2_CONTINUE") == "1" or "--continue" in args
	var prat: bool = OS.get_environment("NV2_PRATINJAU") == "1" or "--pratinjau" in args
	var md: String = OS.get_environment("NV2_MODE").to_lower()
	for a in args:
		if a.begins_with("--mode="):
			md = a.substr(7).to_lower()
	match md:
		"0", "cerita": mode_pilihan = 0
		"2", "sulit": mode_pilihan = 2
		_: mode_pilihan = 1
	_buat_sesi()
	if prat:
		mulai_pratinjau()
	elif lanjut:
		lanjutkan()
	elif auto:
		mulai_baru(mode_pilihan, OS.get_environment("NV2_KAMPANYE") == "1" or "--kampanye" in args)
	elif EngineDebugger.is_active() or "--langsung" in args:      # tombol Start di editor Godot
		main_langsung()
	else:
		_tampil_menu()


func _buat_sesi() -> void:
	if sesi != null and is_instance_valid(sesi):
		return
	sesi = NV2Session.new()
	sesi.name = "NV2Session"
	add_child(sesi)
	sesi.dimuat.connect(_cocokkan_dunia)


## Simpanan dari menu jeda bisa berasal dari jenis permainan lain (kampanye atau rute singkat): bangun ulang dunianya.
func _cocokkan_dunia(_info: Dictionary) -> void:
	if sedang_main and not pratinjau and (sesi.kampanye != null) != (dunia3 != null):
		(func() -> void:
			_bersihkan_dunia()
			_bangun_dunia()).call_deferred()


# ================================================================== menu
func _tampil_menu() -> void:
	_bersihkan_dunia()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu = CanvasLayer.new()
	menu.layer = 40
	add_child(menu)
	var akar := Control.new()
	akar.set_anchors_preset(Control.PRESET_FULL_RECT)
	akar.theme = Gaya.tema_baru()
	menu.add_child(akar)
	Gaya.latar(akar)
	var tengah := CenterContainer.new()
	tengah.set_anchors_preset(Control.PRESET_FULL_RECT)
	akar.add_child(tengah)
	var pelat := PanelContainer.new()
	tengah.add_child(pelat)
	var kotak := VBoxContainer.new()
	kotak.custom_minimum_size = Vector2(440, 0)
	kotak.add_theme_constant_override("separation", 10)
	pelat.add_child(kotak)
	var judul := Label.new()
	judul.text = "NEREVOID · Stasiun Nadir"
	judul.add_theme_font_size_override("font_size", 30)
	judul.add_theme_font_override("font", Gaya.fon(800))
	judul.add_theme_color_override("font_color", Gaya.GADING)
	kotak.add_child(judul)
	var garis := ColorRect.new()
	garis.color = Color(Gaya.KUNING, 0.8)
	garis.custom_minimum_size.y = 2
	kotak.add_child(garis)
	var sub := Label.new()
	sub.text = "Pilih mode lalu mulai. Pratinjau peta tidak mengubah simpanan."
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_color_override("font_color", Color(0.74, 0.79, 0.80))
	kotak.add_child(sub)
	var baris := HBoxContainer.new()
	kotak.add_child(baris)
	var grup := ButtonGroup.new()
	var nama: Array[String] = ["Mudah", "Normal", "Sulit"]
	for i in 3:
		var b := Button.new()
		b.text = nama[i]
		b.theme_type_variation = &"Pilihan"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.button_group = grup
		b.button_pressed = (i == mode_pilihan)
		b.custom_minimum_size = Vector2(130, 52)
		b.pressed.connect(func() -> void: mode_pilihan = i)
		baris.add_child(b)
	var baru := Button.new()
	baru.text = "Kampanye penuh"
	baru.custom_minimum_size = Vector2(0, 56)
	baru.pressed.connect(func() -> void: mulai_baru(mode_pilihan, true))
	kotak.add_child(baru)
	var singkat := Button.new()
	singkat.text = "Rute singkat"
	singkat.custom_minimum_size = Vector2(0, 56)
	singkat.pressed.connect(func() -> void: mulai_baru(mode_pilihan))
	kotak.add_child(singkat)
	var lanjut := Button.new()
	lanjut.text = "Lanjutkan"
	lanjut.custom_minimum_size = Vector2(0, 56)
	lanjut.disabled = not sesi.slot_terpakai(0)
	lanjut.pressed.connect(lanjutkan)
	kotak.add_child(lanjut)
	var prat := Button.new()
	prat.text = "Pratinjau peta bebas"
	prat.custom_minimum_size = Vector2(0, 56)
	prat.pressed.connect(mulai_pratinjau)
	kotak.add_child(prat)
	if lanjut.disabled:
		var info := Label.new()
		info.text = "Belum ada simpanan."
		kotak.add_child(info)
	(baru as Control).grab_focus()


func _tutup_menu() -> void:
	if menu != null and is_instance_valid(menu):
		menu.queue_free()
	menu = null


# ================================================================== alur
func mulai_baru(mode: int, penuh := false, slot := 0) -> bool:
	_tutup_menu()
	_buat_sesi()
	_bersihkan_dunia()
	sesi.baru(mode, slot, penuh)
	_bangun_dunia()
	return true


## Tombol Start di editor: langsung masuk Kampanye penuh. Lanjut dari simpanan kampanye terbaru yang belum tamat;
## bila tidak ada, mulai baru di slot kosong. Simpanan yang sudah ada tidak pernah ditimpa.
func main_langsung() -> void:
	var lanjut := -1
	var kosong := -1
	var baru_t := -1
	for i in 3:
		var pil: Dictionary = NV2Simpan.pilih_terbaik(i)
		if not pil["ada_berkas"]:
			if kosong < 0:
				kosong = i
			continue
		var t: Dictionary = pil["terbaik"]
		if t.is_empty() or not ((t["data"]["S"] as Dictionary).get("k3") is Dictionary):
			continue
		var lap: Dictionary = NV2Simpan.baca_berkas_laporan(NV2Simpan.path_laporan(i))
		if lap["ok"] and str(lap["data"].get("trip_id", "")) == str(t["data"].get("trip_id", "")) and int(lap["data"].get("percobaan", 1)) == int(t["data"]["S"].get("percobaan", 1)):
			continue
		var waktu: int = FileAccess.get_modified_time(t["path"])
		if waktu > baru_t:
			baru_t = waktu
			lanjut = i
	if lanjut >= 0:
		lanjutkan(lanjut)
	elif kosong >= 0:
		mulai_baru(mode_pilihan, true, kosong)
	else:
		_tampil_menu()


func lanjutkan(slot := 0) -> Dictionary:
	_tutup_menu()
	_buat_sesi()
	_bersihkan_dunia()
	var r: Dictionary = sesi.muat(slot)
	if not bool(r.get("ok", false)):
		push_warning("NV2: " + str(r.get("pesan", "")))
		_tampil_menu()
		return r
	_bangun_dunia()
	if hub != null:
		hub._pada_dimuat(r)
	return r


func mulai_pratinjau() -> void:
	## mode terpisah: tanpa sesi, tanpa ancaman, kondisi peta tidak diubah
	_tutup_menu()
	_bersihkan_dunia()
	pratinjau = true
	peta = _buat_peta()
	if peta == null:
		_tampil_menu()
		return
	add_child(peta)
	runtime = RuntimeScript.new()
	runtime.name = "MechRuntime"
	add_child(runtime)
	runtime.siapkan(null, peta)
	kamera = KameraScript.new()
	kamera.name = "KameraBebas"
	add_child(kamera)
	var ap: Node = peta.get_node_or_null("Marcadores/NV2/CP0")
	if ap is Node3D:
		kamera.global_position = (ap as Node3D).global_position + Vector3(0, 1.7, 0)
	else:
		kamera.global_position = Vector3(0, 3, 6)
	kamera.keluar.connect(func() -> void: _tampil_menu())
	sedang_main = true
	dunia_siap.emit()


func _buat_peta() -> Node3D:
	if peta_instans != null:
		var p: Node3D = peta_instans
		peta_instans = null
		return p
	var jalur: String = PETA_KAMPANYE if sesi != null and sesi.kampanye != null and not pratinjau else peta_path
	if not ResourceLoader.exists(jalur):
		push_error("NV2: peta tidak ditemukan: " + jalur)
		return null
	var ps: PackedScene = load(jalur)
	return ps.instantiate() as Node3D


func _buat_pemain() -> CharacterBody3D:
	var p := CharacterBody3D.new()
	p.set_script(Pemain3Script if sesi != null and sesi.kampanye != null else PlayerScript)
	p.name = "Pemain"
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.5
	cap.height = 2.0
	cs.shape = cap
	p.add_child(cs)
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 0.6, 0)
	p.add_child(head)
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	head.add_child(cam)
	return p


func _bangun_dunia() -> void:
	var peta_uji: bool = peta_instans != null          # dunia uji kecil: tanpa zona turunan
	peta = _buat_peta()
	if peta == null:
		return
	add_child(peta)
	pemain = _buat_pemain()
	add_child(pemain)
	pemain.pasang(sesi, null)
	runtime = RuntimeScript.new()
	runtime.name = "MechRuntime"
	runtime.nav_override = nav_override
	runtime.skala_waktu = skala_waktu
	if sesi.kampanye != null:
		runtime.nav_path = NAV_KAMPANYE
		K3Ui.daftarkan_aksi()
	add_child(runtime)
	hud = NV2Hud.new()
	hud.name = "NV2Hud"
	add_child(hud)
	hud.pasang(sesi, pemain)
	hud.slot_aktif = sesi.slot_aktif
	runtime.siapkan(sesi, peta, pemain, hud)
	ancaman = NV2Threat.new()
	ancaman.name = "NV2Threat"
	add_child(ancaman)
	ancaman.peta_berat = runtime.peta_berat_rid()
	ancaman.siapkan(sesi, peta, pemain)
	pemain.ancaman = ancaman
	ida = InteraksiScript.new()
	ida.name = "InteraksiDunia"
	add_child(ida)
	ida.siapkan(sesi, peta, pemain, runtime, hud, not peta_uji)
	hub = PenghubungScript.new()
	hub.name = "Penghubung"
	hub.tunda_pulih = tunda_pulih
	add_child(hub)
	hub.siapkan(sesi, ancaman, pemain, runtime, ida, hud, peta)
	if sesi.kampanye != null:
		_bangun_kampanye()
	hub.tempatkan_di_cp()
	suara = NV2Suara.new()
	add_child(suara)
	suara.siapkan(self)
	if DisplayServer.get_name() != "headless" and not (OS.get_environment("NV2_TANPA_TANGKAP") == "1"):
		var g: Node = get_node_or_null("/root/Game")
		if g == null or not bool(g.get("touch_mode")):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	sedang_main = true
	dunia_siap.emit()


func _bangun_kampanye() -> void:
	dunia3 = K3Dunia.new()
	add_child(dunia3)
	ui3 = K3Ui.new()
	add_child(ui3)
	ui3.siapkan(self, dunia3)
	dunia3.ui = ui3
	pemain.ui = ui3
	hud.k3 = ui3
	hub.k3 = dunia3
	dunia3.siapkan(self)
	var jejak := K3Jejak.new()
	dunia3.add_child(jejak)
	jejak.siapkan(dunia3, hub)
	hud.k3_jejak = jejak
	var papan := K3Papan.new()
	dunia3.add_child(papan)
	papan.siapkan(dunia3)
	for w: String in K3Denah.SAYAP:             # makhluk V2 tidak memasuki sayap V3; sayap itu punya musuhnya sendiri
		for r: Array in K3Denah.SAYAP[w]:
			ancaman.ruang_list.append({"kode": r[0], "aabb": AABB(Vector3(r[2], K3Denah.Y[w] - 0.5, r[3]), Vector3(r[4], 4.0, r[5]))})
			ancaman.aman.append(str(r[0]))
	pemain.pasang_kampanye(sesi.kampanye, dunia3)


func _bersihkan_dunia() -> void:
	for n in [suara, dunia3, ui3, kamera, hub, ida, ancaman, hud, runtime, pemain, peta]:
		if n != null and is_instance_valid(n):
			(n as Node).queue_free()
	suara = null
	dunia3 = null
	ui3 = null
	kamera = null
	hub = null
	ida = null
	ancaman = null
	hud = null
	runtime = null
	pemain = null
	peta = null
	sedang_main = false
	pratinjau = false
	get_tree().paused = false
