class_name GameLevel
extends Node3D
## Pengendali level Stasiun Nadir: menempatkan objek interaktif di marker peta, memunculkan makhluk,
## menjalankan alur misi lima tahap, checkpoint, navigasi per kondisi, ambient audio, dan ending.

const TandaRef = preload("res://scripts/game/tanda_interaksi.gd")
const NAV_PATH := "res://data/nav/nadir_nav_%d.res"
const LAUNCH_SECONDS := 60.0
const PUMP_SECONDS := 38.0

var station: Node
var player: Player
var hud: Hud
var markers: Dictionary = {}
var marker_yaw: Dictionary = {}
var nav_region: NavigationRegion3D
var monsters: Dictionary = {}
var interactables: Dictionary = {}
var _zones_t := 0.0
var _ambush: Monster
var _ambush_slam_done := false
var _sekat: Dictionary = {}
var _drone: AudioStreamPlayer
var _amb_t := 8.0
var _cabin_mode := false
var _cabin_lock := 0.0
var _cabin_close := 0.0
var _launch_left := -1.0
var _launch_running := false
var _launching := false
var _tank_gate_t := -1.0
var _mission_loops: Array[Node] = []
var _ready_done := false
var tanda: Node3D


func _ready() -> void:
	Game.level = self
	station = get_parent().get_node("StasiunNadir")
	Game.station = station
	player = get_parent().get_node("Player") as Player
	var mk := station.get_node("Marcadores")
	for m in mk.get_children():
		if m is Marker3D:
			var key := String(m.name).trim_prefix("Marker_")
			markers[key] = (m as Marker3D).global_position
			marker_yaw[key] = (m as Marker3D).global_rotation.y
	# navigasi
	nav_region = NavigationRegion3D.new()
	add_child(nav_region)
	set_kondisi(Game.kondisi, false)
	# antarmuka
	hud = Hud.new()
	add_child(hud)
	hud.bind_player(player)
	_buat_tanda()
	var touch := TouchControls.new()
	add_child(touch)
	touch.setup(player, hud)
	Game.touch_ui = touch
	hud.start_requested.connect(_on_start_requested)
	player.died.connect(_on_player_died)
	Game.flag_changed.connect(func(_n: String) -> void: _update_objective())
	_setup_ambient()
	# posisi awal / checkpoint
	if Game.checkpoint >= 0:
		player.global_position = Game.cp_pos
		player.rotation.y = Game.cp_yaw
	if Game.started:
		hud.hide_title()
		Game.input_locked = false
	else:
		Game.input_locked = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	_build_world()
	_ready_done = true
	if Game.started:
		hud.fade_to(0.0, 0.0)
		_resume_after_load()
	hud.refresh_map()


func _on_start_requested(_cont: bool) -> void:
	Game.new_game()
	Game.started = true
	Game.input_locked = false
	hud.hide_title()
	hud._update_mouse()
	hud.fade_to(0.0, 0.0)
	Game.save_checkpoint(0, player.global_position, player.rotation.y)
	Game.set_objective("Ambil koper arsip dari laboratorium.")
	await get_tree().create_timer(1.0).timeout
	Game.say("PENJEMPUT", "Ambil koper dari lab. Hubungi kami dari dok begitu kau siap dijemput.", 5.5)
	await get_tree().create_timer(5.0).timeout
	Game.notify("WASD bergerak, Shift lari, Ctrl jongkok. Tekan E pada benda yang menyala.")


func _resume_after_load() -> void:
	hud.fade_to(0.0, 0.0)
	_update_objective()
	if Game.flag("tuas") and not Game.flag("palka_tertutup"):
		_start_launch(false)


# ------------------------------------------------------------------ kondisi dan navigasi
func set_kondisi(k: int, announce := true) -> void:
	Game.kondisi = k
	if station:
		station.set("kondisi", k)
	_apply_overrides()
	var idx := k
	if k == 2 and Game.flag("gudang_manual"):
		idx = 3
	var nm := load(NAV_PATH % idx) as NavigationMesh
	if nm and nav_region:
		nav_region.navigation_mesh = nm
	if announce and is_inside_tree():
		hud.refresh_map()


func _apply_overrides() -> void:
	if station == null:
		return
	for n in get_tree().get_nodes_in_group("nadir_kond"):
		if n.has_meta("item") and station.is_ancestor_of(n):
			(n as Node3D).visible = not Game.taken.get(String(n.get_meta("item")), false)
	if Game.flag("gudang_manual"):
		var n := station.find_child("Barreira_B04_B05", true, false)
		if n is Node3D:
			(n as Node3D).visible = false
			for c in n.find_children("*", "CollisionObject3D", true, false):
				(c as CollisionObject3D).collision_layer = 0


func noise_mult(pos: Vector3) -> float:
	# jalur kisi B02 ribut, jalur karet senyap, catwalk C01 berdering
	if pos.y < -4.0 and pos.y > -8.0 and pos.x > 0.8 and pos.x < 8.8 and pos.z > 11.0 and pos.z < 17.0:
		return 2.0 if pos.z < 15.0 else 0.4
	if pos.y > -12.8 and pos.y < -9.0 and pos.x > -25.6 and pos.x < -3.6 and pos.z > 2.0 and pos.z < 20.0:
		return 1.8
	return 1.0


# ------------------------------------------------------------------ util penempatan
func _floor_at(p: Vector3) -> Variant:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.5, 0), p + Vector3(0, -2.5, 0), 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty() or h.normal.y < 0.85:
		return null
	return h.position


func _clear_spot(p: Vector3, half := Vector3(0.35, 0.25, 0.35)) -> Vector3:
	## cari titik lantai bebas terdekat dari p (spiral), agar kotak suplai tidak menembus benda
	var space := get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	box.size = half * 2.0
	for ring in range(0, 9):
		var steps := 1 if ring == 0 else 10 + ring * 2
		for s in steps:
			var ang := TAU * s / steps
			var cand := p + Vector3(cos(ang), 0, sin(ang)) * ring * 0.4
			var fl: Variant = _floor_at(cand)
			if fl == null:
				continue
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = box
			q.transform = Transform3D(Basis.IDENTITY, (fl as Vector3) + Vector3(0, half.y + 0.06, 0))
			q.collision_mask = 1
			if space.intersect_shape(q, 1).is_empty():
				return fl
	return p


func _mat(c: Color, emit := 0.0, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m


func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


func _add_glow(parent: Node3D, pos: Vector3, col: Color, energy := 0.7, rng := 2.6) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	parent.add_child(l)


const ItemModel := preload("res://scripts/game/item_model.gd")


func _item_visual(kind: String) -> Node3D:
	var n := Node3D.new()
	# holder pickup berada 5 cm di atas lantai: model diturunkan agar menapak
	var y := -0.05
	match kind:
		"senter":
			ItemModel.pasang(n, "senter", "wadah", Vector3(0, y, 0))
			ItemModel.pasang(n, "senter", "utuh", Vector3(0.02, y + 0.08, 0))
		"perban":
			ItemModel.pasang(n, "perban", "utuh", Vector3(0, y, 0))
		"peluru":
			ItemModel.pasang(n, "peluru", "utuh", Vector3(0, y, 0))
		"pemancar":
			ItemModel.pasang(n, "pemancar", "utuh", Vector3(0, y, 0))
		"catatan":
			ItemModel.pasang(n, "catatan", "utuh", Vector3(0, y, 0))
		_:
			ItemModel.pasang(n, kind)
	return n


func _make_interact(pos: Vector3, size: Vector3, text: String, hold := 0.0, on_do := Callable(), gate := Callable(), noise := 0.0, key := "") -> Interactable:
	var it := Interactable.make(self, pos, size, text, hold)
	it.gate = gate
	it.noise_radius = noise
	if on_do.is_valid():
		it.activated.connect(func(_by: Node) -> void: on_do.call())
	if key != "":
		interactables[key] = it
	return it


## benda yang dapat diambil: visual + interaksi; id mencegah muncul ulang setelah diambil
func _pickup(pid: String, pos: Vector3, kind: String, text: String, on_take: Callable, hold := 0.5, glow := Color(1.0, 0.8, 0.3), snap_floor := false) -> Interactable:
	## kind "" = memakai model bawaan peta (disembunyikan saat diambil lewat meta "item")
	if Game.taken.get(pid, false):
		return null
	var holder := Node3D.new()
	add_child(holder)
	var p := pos
	if snap_floor:
		p = _clear_spot(pos)
	holder.global_position = p + Vector3(0, 0.05 if snap_floor else 0.0, 0)
	if kind != "":
		holder.add_child(_item_visual(kind))
	_add_glow(holder, Vector3(0, 0.45, 0), glow, 0.6, 2.4)
	var it := _make_interact(p + Vector3(0, 0.25 if snap_floor else 0.0, 0), Vector3(0.9, 0.7, 0.9), text, hold, Callable(), Callable(), 5.0, pid)
	it.activated.connect(func(_by: Node) -> void:
		Game.taken[pid] = true
		holder.queue_free()
		it.queue_free()
		_apply_overrides()
		Sfx.play_ui("ambil")
		on_take.call())
	return it


## tanda di atas benda yang bisa dipakai
func _buat_tanda() -> void:
	tanda = TandaRef.new()
	tanda.name = "Tanda"
	tanda.sumber = _sumber_tanda
	tanda.aktif = func() -> bool: return Game.opt_tanda and Game.started and player.alive and not Game.input_locked
	tanda.teks_tombol = func() -> String: return "" if Game.touch_mode else "E"
	add_child(tanda)


func _sumber_tanda() -> Array:
	var a: Array = []
	for n in get_tree().get_nodes_in_group("interactable"):
		var it := n as Interactable
		if it == null or not it.enabled or it.is_queued_for_deletion() or not is_ancestor_of(it):
			continue
		var kotak: Vector3 = ((it.get_child(0) as CollisionShape3D).shape as BoxShape3D).size
		a.append({"id": it.get_instance_id(), "pos": it.global_position + Vector3(0, minf(kotak.y * 0.25, 0.3), 0),
			"fokus": player.focus == it, "terkunci": it.reason() != "",
			"toleransi": minf(maxf(kotak.x, kotak.z) * 0.5 + 0.2, 1.2), "abaikan": [player.get_rid(), it.get_rid()]})
	return a


func _show_note(title: String, body: String) -> void:
	Sfx.play_ui("klik", -6.0)
	hud.show_note(title, body)


# ------------------------------------------------------------------ dunia
func _build_world() -> void:
	_build_pickups()
	_build_stage1()
	_build_stage2()
	_build_stage3()
	_build_stage4()
	_build_stage5()
	_spawn_monsters()


func _build_pickups() -> void:
	# tahap 1: pos jaga
	_pickup("senter", Vector3(-17.4, 0, 8.9), "senter", "Ambil senter", func() -> void:
		Game.give_item("senter")
		Game.notify("Senter diambil. Tekan F untuk menyalakan."), 0.4, Color(1, 0.9, 0.5), true)
	var denah := _make_interact(Vector3(-18.2, 1.5, 8.2), Vector3(1.4, 1.0, 0.5), "Ambil peta kertas", 0.0, Callable(), Callable(), 0.0, "peta")
	var peta_model: Node3D = station.find_child("PetaKertas", true, false)
	if Game.has_item("peta"):
		denah.enabled = false
		if peta_model != null:
			peta_model.visible = false
	else:
		denah.activated.connect(func(_by: Node) -> void:
			Game.give_item("peta")
			denah.enabled = false
			if peta_model != null:
				peta_model.visible = false
			Sfx.play_ui("ambil")
			Game.notify("Peta kertas diambil. Tekan M untuk membuka.")
			Game.say("", "Denah tiga dek. Bengkel ada di dek tengah, hanggar di dek bawah."))
	_pickup("catatan_jaga", Vector3(-20.8, 0, 12.4), "catatan", "Baca catatan jaga", func() -> void:
		_show_note("CATATAN JAGA, POS DOK", "Jangan menyalakan pompa saat uji. Mereka bereaksi pada getaran.\n\nJika terdengar gesekan di kisi, jangan lari. Tutup sekat servis di simpang dan tunggu sampai sunyi.\n\nKartu akses arsip dibawa kepala peneliti. Terakhir terlihat di ruang observasi."), 0.3, Color(1, 1, 0.8), true)
	# peluru awal dan perban
	_pickup("p_a04", Vector3(-3.0, 0, 3.2), "perban", "Ambil perban", func() -> void:
		Game.add_bandage(1)
		Game.notify("Perban +1"), 0.5, Color(0.5, 1, 0.5), true)
	_pickup("p_b01_peluru", Vector3(16.0, -6, 9.3), "peluru", "Ambil peluru", func() -> void:
		Game.add_reserve(6)
		Game.notify("Peluru +6"), 0.5, Color(1, 0.8, 0.3), true)
	_pickup("p_b01_perban", Vector3(22.0, -6, 18.8), "perban", "Ambil perban", func() -> void:
		Game.add_bandage(1)
		Game.notify("Perban +1"), 0.5, Color(0.5, 1, 0.5), true)
	_pickup("catatan_teknisi", Vector3(14.0, -6, 9.6), "catatan", "Baca catatan teknisi", func() -> void:
		_show_note("CATATAN TEKNISI, BENGKEL", "LANTAI KISI BERDERING. Bila ada yang berkeliaran, pakai jalur karet di balik rak.\n\nModul daya ada di dudukan kiri. Roda katup di dudukan kanan, untuk katup manual di dek C.\n\nMakhluk yang buta tetap mendengar. Diam itu aman, berlari tidak."), 0.3, Color(1, 1, 0.8), true)
	_pickup("p_b03_peluru", Vector3(-2.0, -6, 19.0), "peluru", "Ambil peluru", func() -> void:
		Game.add_reserve(4)
		Game.notify("Peluru +4"), 0.5, Color(1, 0.8, 0.3), true)
	_pickup("p_b05_peluru", Vector3(-30.0, -6, 3.8), "peluru", "Ambil peluru", func() -> void:
		Game.add_reserve(8)
		Game.notify("Peluru +8"), 0.5, Color(1, 0.8, 0.3), true)
	_pickup("p_b05_getar1", Vector3(-30.0, -6, -1.2), "pemancar", "Ambil pemancar getar", func() -> void:
		Game.add_emitter(2)
		Game.notify("Pemancar getar +2. Lempar dengan Q untuk memancing makhluk."), 0.5, Color(1, 0.5, 0.1), true)
	_pickup("p_b05_perban", Vector3(-24.0, -6, 4.4), "perban", "Ambil perban", func() -> void:
		Game.add_bandage(1)
		Game.notify("Perban +1"), 0.5, Color(0.5, 1, 0.5), true)
	_pickup("p_c01_peluru", Vector3(-24.0, -10, 4.0), "peluru", "Ambil peluru", func() -> void:
		Game.add_reserve(6)
		Game.notify("Peluru +6"), 0.5, Color(1, 0.8, 0.3), true)
	_pickup("p_c01_getar", Vector3(-24.0, -10, 17.5), "pemancar", "Ambil pemancar getar", func() -> void:
		Game.add_emitter(1)
		Game.notify("Pemancar getar +1"), 0.5, Color(1, 0.5, 0.1), true)
	_pickup("p_c01_perban", Vector3(-24.0, -10, 10.0), "perban", "Ambil perban", func() -> void:
		Game.add_bandage(1)
		Game.notify("Perban +1"), 0.5, Color(0.5, 1, 0.5), true)
	_pickup("p_c03_peluru", Vector3(15.0, -14, 19.5), "peluru", "Ambil peluru", func() -> void:
		Game.add_reserve(6)
		Game.notify("Peluru +6"), 0.5, Color(1, 0.8, 0.3), true)
	_pickup("p_c03_perban", Vector3(15.0, -14, 16.0), "perban", "Ambil perban", func() -> void:
		Game.add_bandage(1)
		Game.notify("Perban +1"), 0.5, Color(0.5, 1, 0.5), true)


# ------------------------------------------------------------------ tahap 1
func _door_slab(key: String, pos: Vector3, size: Vector3, flag_name: String) -> void:
	var holder := Node3D.new()
	add_child(holder)
	holder.global_position = pos
	var tipis_x := size.x < size.z
	ItemModel.pasang(holder, "daun_sekat", "utuh", Vector3.ZERO, Vector3(0, 90 if tipis_x else 0, 0), null, {}, Callable(),
			Vector3((size.z if tipis_x else size.x) / 2.5, size.y / 2.7, 1.45))
	var it := Interactable.make(self, pos, size + Vector3(0.0, 0.0, 0.0), "Tutup sekat", 2.0)
	it.noise_radius = 8.0
	it.add_to_group("sekat_it")
	var st := {"holder": holder, "it": it, "closed": Game.flag(flag_name), "base_y": pos.y, "size": size}
	_sekat[key] = st
	interactables[key] = it
	_apply_sekat(key, false)
	it.activated.connect(func(_by: Node) -> void:
		var closed: bool = not st.closed
		st.closed = closed
		Game.set_flag(flag_name, closed)
		_apply_sekat(key, true)
		Game.emit_noise(pos, 8.0, "pintu")
		Sfx.play_at("pintu", pos, 2.0))


func _apply_sekat(key: String, animate: bool) -> void:
	var st: Dictionary = _sekat[key]
	var it: Interactable = st.it
	var holder: Node3D = st.holder
	var closed: bool = st.closed
	it.blocks_movement = closed
	it.prompt = "Buka sekat" if closed else "Tutup sekat"
	it.hold_time = 1.0 if closed else 2.0
	if closed:
		it.add_to_group("sekat")
	else:
		it.remove_from_group("sekat")
	var up := float(st.base_y) + float(st.size.y)
	var down := float(st.base_y)
	if animate:
		holder.visible = true
		var tw := create_tween()
		tw.tween_property(holder, "global_position:y", down if closed else up, 0.9)
		if not closed:
			tw.tween_callback(func() -> void: holder.visible = false)
	else:
		holder.global_position.y = down if closed else up
		holder.visible = closed


func _build_stage1() -> void:
	# sekat servis: pendekatan A03a / simpang A03, dan pintu simpang / kontrol A04
	_door_slab("sekat_simpang", Vector3(-8.7, 1.35, 15.0), Vector3(0.3, 2.7, 2.2), "sekat_a03a")
	_door_slab("sekat_kontrol", Vector3(-4.3, 1.35, 11.7), Vector3(2.2, 2.7, 0.3), "sekat_a04")
	# panel dok A01
	_make_interact(Vector3(-33.5, 1.2, 10.2), Vector3(0.9, 1.4, 1.6), "Periksa panel dok", 0.0, _on_dock_panel, Callable(), 0.0, "panel_dok")
	# panel kontrol A04
	var pk: Vector3 = markers.get("PanelKontrol", Vector3(3.2, 0, 8.9))
	_make_interact(pk + Vector3(0, 1.0, 0), Vector3(1.8, 2.0, 1.8), "Baca status stasiun", 0.0, _on_control_panel, Callable(), 0.0, "panel_kontrol")


func _on_dock_panel() -> void:
	if not Game.flag("radio_pecah"):
		_show_note("PANEL DOK TRANSFER", "SEGEL LUAR: TERKUNCI\nKAPAL PENJEMPUT: MENUNGGU PANGGILAN\n\nGunakan radio bahu untuk memanggil penjemput.")
		return
	if not Game.flag("dok_gagal"):
		Game.set_flag("dok_gagal")
		Game.say("", "Panel: KEGAGALAN PENGUNCIAN SAMBUNGAN LUAR.", 4.0)
	_show_note("PANEL DOK TRANSFER", "SEGEL LUAR: [color=#ff5533]GAGAL[/color]\nRUANG TRANSFER: [color=#ff5533]TERGENANG[/color]\nKOMUNIKASI UTAMA: [color=#ff5533]TIDAK ADA SINYAL[/color]\n\nPintu akses tetap tertutup. Penjemputan lewat dok tidak mungkin.\nRute alternatif: ruang kontrol, kapal inspeksi.")


func _on_control_panel() -> void:
	var first := not Game.flag("kontrol_dibaca")
	Game.set_flag("kontrol_dibaca")
	_show_note("STATUS STASIUN NADIR", "DOK TRANSFER: [color=#ff5533]GAGAL[/color]\nLABORATORIUM NEREID: [color=#ffaa33]TERKUNCI (daya servis mati)[/color]\nDRAINASE C02: [color=#ffaa33]TERGENANG[/color]\nGERBANG HANGGAR: [color=#ff5533]TIDAK ADA DAYA[/color]\nKAPAL INSPEKSI NADIR-2: [color=#55ff88]TERSEDIA, RAIL PELUNCURAN[/color]\n\nBengkel (dek B) memulihkan sirkuit servis. Tangga AB di ujung koridor timur.")
	if first:
		Game.say("", "Kapal inspeksi masih ada. Jalan keluarnya ke bawah.", 4.0)


# ------------------------------------------------------------------ tahap 2
func _build_stage2() -> void:
	var md: Vector3 = markers.get("ModulDaya", Vector3(22.8, -5.02, 17.6))
	_pickup("modul_daya", md, "", "Ambil modul daya", func() -> void:
		Game.give_item("modul_daya")
		Game.notify("Modul daya diambil. Pasang di panel distribusi daya (B02)."), 0.8)
	var rk: Vector3 = markers.get("RodaKatup", Vector3(19.4, -4.75, 19.2))
	_pickup("roda_katup", rk, "", "Ambil roda katup", func() -> void:
		Game.give_item("roda_katup")
		Game.notify("Roda katup diambil. Dipakai di katup manual dek C."), 0.8)
	var pd: Vector3 = markers.get("PanelDaya", Vector3(2.0, -6, 12.0))
	_make_interact(pd + Vector3(0, 1.0, 0), Vector3(1.8, 2.0, 1.6), "Pasang modul daya", 3.0, _on_power_panel, func() -> String:
		if Game.flag("modul_terpasang"):
			return "Daya servis sudah pulih."
		if not Game.has_item("modul_daya"):
			return "Panel daya: modul belum terpasang."
		return "", 25.0, "panel_daya")


func _on_power_panel() -> void:
	Game.remove_item("modul_daya")
	Game.set_flag("modul_terpasang")
	set_kondisi(2)
	var pd: Vector3 = markers.get("PanelDaya", Vector3(2.0, -6, 12.0))
	Sfx.play_at("percik", pd + Vector3(0, 1, 0), 2.0)
	var node := Node3D.new()
	add_child(node)
	node.global_position = pd + Vector3(0, 1.2, 0)
	var loop := Sfx.loop_on(node, "dengung", 4.0, 45.0)
	_mission_loops.append(node)
	Game.say("", "Panel menyala. Sesuatu bergerak di koridor.", 3.5)
	# dengung menarik makhluk selama 25 detik
	var tw := create_tween()
	tw.set_loops(int(25.0 / 0.7))
	tw.tween_callback(func() -> void: Game.emit_noise(node.global_position, 28.0, "mesin"))
	tw.tween_interval(0.7)
	tw.finished.connect(func() -> void:
		loop.stop()
		node.queue_free())
	Game.notify("Pintu laboratorium menyala.")


# ------------------------------------------------------------------ tahap 3
func _build_stage3() -> void:
	var tr: Vector3 = markers.get("TerminalRekaman", Vector3(-2.2, -6, 7.4))
	_make_interact(tr + Vector3(0, 1.0, 0), Vector3(1.5, 1.6, 1.4), "Putar rekaman terminal", 0.0, func() -> void:
		Game.set_flag("rekaman_diputar")
		Sfx.play_ui("statis")
		Game.say("KEPALA PENELITI", "Matikan pompanya. Setiap menyala, dia menghantam sisi tangki yang sama.", 6.0)
		_show_note("REKAMAN OBSERVASI, KEPALA PENELITI", "[i]Kepala peneliti:[/i]\n\"Matikan pompanya. Setiap menyala, dia menghantam sisi tangki yang sama.\"\n\n[color=#aaaaaa]Catatan terminal: subjek mengikuti getaran dari pemancar kecil dan kembali ke tangki saat sinyal dipindah. Saat pompa stasiun menyala, sebagian subjek gelisah.\n\nSalinan arsip lengkap: brankas ruang arsip. Kartu akses ada di meja observasi.[/color]"), Callable(), 0.0, "terminal")
	var kt: Vector3 = markers.get("Kartu", Vector3(-2.35, -4.88, 6.72))
	_pickup("kartu", kt, "", "Ambil kartu akses", func() -> void:
		Game.give_item("kartu")
		Game.notify("Kartu akses kepala peneliti diambil. Pembaca kartu ada di ruang arsip."), 0.5, Color(0.4, 0.8, 1.0))
	var pb: Vector3 = markers.get("PembacaKartu", Vector3(-17.2, -4.4, -1.54))
	_make_interact(pb + Vector3(0, -0.4, 0), Vector3(1.6, 1.6, 1.2), "Buka brankas arsip", 2.0, _on_safe_open, func() -> String:
		if Game.flag("brankas_terbuka"):
			return "Brankas sudah terbuka."
		if not Game.has_item("kartu"):
			return "Pembaca kartu: butuh kartu akses."
		return "", 20.0, "brankas")
	# tuas manual pintu gudang (jalur mundur sebelum brankas)
	_make_interact(Vector3(-21.4, -4.6, -1.0), Vector3(0.7, 1.2, 1.4), "Buka pintu gudang (manual)", 1.5, func() -> void:
		Game.set_flag("gudang_manual")
		_apply_overrides()
		set_kondisi(Game.kondisi, false)
		Sfx.play_at("pintu", Vector3(-22.0, -5.0, 0.2), 2.0)
		Game.emit_noise(Vector3(-22.0, -5.0, 0.2), 10.0, "pintu")
		Game.notify("Pintu gudang terbuka. Jalur mundur tersedia."), func() -> String:
		if Game.flag("gudang_manual") or Game.kondisi >= 3:
			return "Pintu gudang sudah terbuka."
		return "", 8.0, "tuas_gudang")
	var ak: Vector3 = markers.get("Aktuator", Vector3(-25.2, -5, 3.4))
	_pickup("aktuator", ak, "", "Ambil aktuator cadangan", func() -> void:
		Game.give_item("aktuator")
		Game.notify("Aktuator cadangan diambil. Untuk penggerak gerbang hanggar."), 0.8)


func _on_safe_open() -> void:
	Game.remove_item("kartu")
	Game.set_flag("brankas_terbuka_proses")
	var pb: Vector3 = markers.get("PembacaKartu", Vector3(-17.2, -4.4, -1.54))
	Game.say("", "Motor brankas berputar. Terlalu keras.", 3.0)
	var node := Node3D.new()
	add_child(node)
	node.global_position = pb
	var loop := Sfx.loop_on(node, "motor", 3.0, 45.0)
	var tw := create_tween()
	tw.set_loops(15)
	tw.tween_callback(func() -> void: Game.emit_noise(node.global_position, 32.0, "mesin"))
	tw.tween_interval(0.8)
	tw.finished.connect(func() -> void:
		loop.stop()
		node.queue_free()
		Game.set_flag("brankas_terbuka")
		set_kondisi(3)
		Sfx.play_at("pintu", pb, 3.0)
		_spawn_koper())
	interactables["brankas"].enabled = false


func _spawn_koper() -> void:
	var kp: Vector3 = markers.get("Koper", Vector3(-17.7, -4.88, -2.14))
	_pickup("koper", kp, "", "Ambil koper arsip", func() -> void:
		Game.give_item("koper")
		player.carrying_case = true
		Game.set_flag("koper_diambil")
		Game.notify("Koper arsip diambil. Kecepatan berkurang sedikit.")
		Game.say("", "Rekaman pengujian, laporan insiden, keputusan riset. Bukti.", 4.0)
		Game.save_checkpoint(3, player.global_position, player.rotation.y), 0.8, Color(1, 0.85, 0.2))


# ------------------------------------------------------------------ tahap 4
func _build_stage4() -> void:
	var pk: Vector3 = markers.get("PorosKatup", Vector3(-7, -14, 15.8))
	_make_interact(pk + Vector3(0, 1.0, 0), Vector3(1.6, 2.2, 1.6), "Pasang roda katup", 5.0, func() -> void:
		Game.remove_item("roda_katup")
		Game.set_flag("roda_terpasang")
		Sfx.play_at("percik", pk + Vector3(0, 1, 0), 0.0)
		Game.notify("Arus dialihkan ke bak penampung. Nyalakan pompa."), func() -> String:
		if Game.flag("roda_terpasang"):
			return "Katup manual sudah dialihkan."
		if not Game.has_item("roda_katup"):
			return "Katup manual: roda hilang. Ada di bengkel."
		return "", 10.0, "katup")
	var pm: Vector3 = markers.get("Pompa", Vector3(-14.6, -14, 14))
	_make_interact(pm + Vector3(0, 1.0, 0), Vector3(2.4, 2.2, 2.4), "Nyalakan pompa", 3.0, _on_pump_start, func() -> String:
		if Game.flag("pompa_hidup"):
			return "Pompa sedang bekerja."
		if not Game.flag("roda_terpasang"):
			return "Pompa: arus tertutup. Pasang roda katup dulu."
		return "", 20.0, "pompa")


func _on_pump_start() -> void:
	Game.set_flag("pompa_hidup")
	var pm: Vector3 = markers.get("Pompa", Vector3(-14.6, -14, 14))
	var node := Node3D.new()
	add_child(node)
	node.global_position = pm + Vector3(0, 1.0, 0)
	var loop := Sfx.loop_on(node, "pompa", 6.0, 60.0)
	Game.say("", "Pompa menyala. Seluruh lantai bergetar.", 3.5)
	var tw := create_tween()
	tw.set_loops(int(PUMP_SECONDS / 0.8))
	tw.tween_callback(func() -> void:
		Game.emit_noise(node.global_position, 40.0, "mesin")
		if player and player.global_position.distance_to(node.global_position) < 30.0:
			player.add_trauma(0.18))
	tw.tween_interval(0.8)
	tw.finished.connect(func() -> void:
		loop.stop()
		node.queue_free())
	# makhluk dari jalur inspeksi
	var ki: Vector3 = markers.get("KisiInspeksi", Vector3(-20.5, -14, 15.6))
	_spawn("cepat_c01", "cepat", ki, Monster.S.CHASE)
	_spawn("biasa_c01", "biasa", Vector3(-24.0, -14, 17.5), Monster.S.CHASE)
	# air surut
	var water := station.find_child("Kond_AirDrainase", true, false) as Node3D
	if water:
		var base_y := water.position.y
		var tw2 := create_tween()
		tw2.tween_method(func(t: float) -> void:
			var s := maxf(0.02, 1.0 - t)
			water.scale.y = s
			water.position.y = base_y - 1.55 * (1.0 - s), 0.0, 1.0, PUMP_SECONDS)
		tw2.tween_callback(func() -> void:
			set_kondisi(4)
			Game.notify("Air surut. Lorong ke hanggar terbuka.")
			Game.say("", "Marka di dinding menunjukkan jalur ke hanggar.", 3.5))
	else:
		get_tree().create_timer(PUMP_SECONDS).timeout.connect(func() -> void: set_kondisi(4))


# ------------------------------------------------------------------ tahap 5
func _build_stage5() -> void:
	var sk: Vector3 = markers.get("SoketAktuator", Vector3(38.1, -12.9, 8.6))
	_make_interact(sk + Vector3(0, 0.0, 0), Vector3(1.4, 1.6, 1.4), "Pasang aktuator cadangan", 4.0, func() -> void:
		Game.remove_item("aktuator")
		Game.set_flag("aktuator_terpasang")
		Sfx.play_at("motor", sk, 0.0)
		Game.notify("Penggerak gerbang aktif. Panel peluncuran siap."), func() -> String:
		if Game.flag("aktuator_terpasang"):
			return "Penggerak gerbang sudah terpasang."
		if not Game.has_item("aktuator"):
			return "Soket penggerak kosong. Aktuator cadangan ada di gudang."
		return "", 15.0, "soket")
	var tp: Vector3 = markers.get("TuasPeluncuran", Vector3(38.3, -12.75, 15.8))
	_make_interact(tp, Vector3(1.4, 1.8, 1.4), "Tarik tuas peluncuran", 2.0, func() -> void:
		Game.set_flag("tuas")
		Game.save_checkpoint(5, player.global_position, player.rotation.y)
		_start_launch(true), func() -> String:
		if Game.flag("tuas"):
			return "Ruang peluncuran sedang terisi."
		if not Game.flag("aktuator_terpasang"):
			return "Panel peluncuran: penggerak belum aktif."
		return "", 20.0, "tuas")
	var ks: Vector3 = markers.get("KapalSelam", Vector3(34.4, -14, 12))
	_make_interact(ks + Vector3(0, 1.3, -1.6), Vector3(3.2, 2.4, 1.0), "Masuk kapal selam", 1.5, _enter_cabin, func() -> String:
		if not Game.flag("tuas"):
			return "Kapal selam NADIR-2. Aktifkan panel peluncuran dulu."
		if Game.flag("palka_tertutup"):
			return ""
		return "", 0.0, "palka")


func _start_launch(fresh: bool) -> void:
	_launch_left = LAUNCH_SECONDS * (1.5 if Game.opt_slow_timer else 1.0)
	_launch_running = true
	Game.set_objective("Masuk ke kapal selam.")
	var tp: Vector3 = markers.get("TuasPeluncuran", Vector3(38.3, -12.75, 15.8))
	var node := Node3D.new()
	add_child(node)
	node.global_position = tp
	Sfx.loop_on(node, "motor", 6.0, 70.0)
	_mission_loops.append(node)
	var tw := create_tween()
	tw.set_loops(80)
	tw.tween_callback(func() -> void: Game.emit_noise(node.global_position, 45.0, "mesin"))
	tw.tween_interval(0.8)
	Game.say("", "Ruang peluncuran mulai terisi. Getarannya merambat ke seluruh rel.", 4.0)
	_tank_gate_t = 5.0 if fresh else 3.0


func _tank_break_in() -> void:
	var gate := Vector3(21.0, -13.0, 1.7)
	Sfx.play_at("ledakan", gate, 6.0, 90.0)
	if player:
		player.add_trauma(0.7)
	Game.emit_noise(gate, 40.0, "benda")
	var tank: Monster = monsters.get("tank")
	if tank and tank.state != Monster.S.DEAD:
		tank.wake(markers.get("Monster_Tank_Jalur", Vector3(21, -14, 3.4)))
		Game.say("", "Sesuatu besar menghancurkan gerbang C05.", 3.5)


func _enter_cabin() -> void:
	if _cabin_mode:
		return
	_cabin_mode = true
	_cabin_lock = 0.0
	_cabin_close = 0.0
	player.invulnerable = true
	Game.input_locked = true
	hud.fade_to(1.0, 0.5).tween_callback(func() -> void:
		hud.set_cabin(true, "")
		hud.fade_to(0.0, 0.5))
	Sfx.play_ui("pintu")


func _cabin_process(delta: float) -> void:
	if not hud.cabin_active:
		return
	var txt := ""
	var barv := -1.0
	var closed := Game.flag("palka_tertutup")
	if not closed:
		var lock_hold := Input.is_action_pressed("isi_ulang") and Game.has_item("koper") and not Game.flag("koper_terkunci")
		var close_hold := Input.is_action_pressed("interaksi")
		if lock_hold:
			_cabin_lock += delta / 3.0
			barv = _cabin_lock
			if _cabin_lock >= 1.0:
				Game.remove_item("koper")
				player.carrying_case = false
				Game.set_flag("koper_terkunci")
				Sfx.play_ui("klik")
		else:
			_cabin_lock = 0.0
		if close_hold and not lock_hold:
			_cabin_close += delta / 4.0
			barv = _cabin_close
			if _cabin_close >= 1.0:
				Game.set_flag("palka_tertutup")
				Sfx.play_ui("pintu")
				Game.emit_noise(player.global_position, 20.0, "pintu")
		elif not lock_hold:
			_cabin_close = 0.0
		var lines: Array[String] = []
		if Game.has_item("koper") and not Game.flag("koper_terkunci"):
			lines.append("[Tahan R] Kunci koper di rak kargo")
		elif Game.flag("koper_terkunci"):
			lines.append("Koper terkunci di rak kargo")
		lines.append("[Tahan E] Putar roda palka")
		lines.append("Di luar: suara cakar pada lambung.")
		txt = "\n".join(lines)
	else:
		player.invulnerable = true
		if _launch_left > 0.0:
			txt = "Palka tertutup. Ruang peluncuran terisi: %s" % Game.fmt_time(_launch_left)
			barv = 1.0 - _launch_left / (LAUNCH_SECONDS * (1.5 if Game.opt_slow_timer else 1.0))
		elif not _launching:
			_launching = true
			_do_launch()
	hud.set_cabin_text(txt, barv)


func _do_launch() -> void:
	hud.set_cabin_text("Gerbang luar terbuka. Rel melepas lambung.", 1.0)
	Sfx.play_ui("ledakan", 2.0)
	var loop := AudioStreamPlayer.new()
	loop.stream = Sfx.get_stream("naik")
	loop.volume_db = -4.0
	add_child(loop)
	loop.play()
	Game.set_objective("")
	await get_tree().create_timer(5.0).timeout
	hud.set_cabin_text("Naik menuju permukaan.", -1.0)
	await get_tree().create_timer(5.0).timeout
	Game.say("PENJEMPUT", "Kami melihat kendaraanmu. Kau bawa arsipnya?", 4.5)
	await get_tree().create_timer(4.8).timeout
	var intact := Game.flag("koper_terkunci")
	if intact:
		Game.say("PRAJURIT", "Kopernya utuh. Siapkan pengangkatan.", 4.0)
	else:
		Game.say("PRAJURIT", "Koper terbuka saat peluncuran. Sebagian arsip tidak bisa diselamatkan.", 5.0)
	await get_tree().create_timer(4.5).timeout
	hud.fade_to(1.0, 1.5)
	await get_tree().create_timer(1.8).timeout
	Game.finished = true
	loop.stop()
	hud.set_cabin(false, "")
	var lines: Array = [
		"MISI SELESAI: " + ("arsip utuh" if intact else "arsip rusak"),
		"Waktu %s    Gugur %d kali" % [Game.fmt_time(Game.play_time), Game.deaths],
		"Peluru tersisa %d" % (Game.mag + Game.reserve),
	]
	hud.show_end(lines)
	Game.ending.emit("utuh" if intact else "rusak")


# ------------------------------------------------------------------ makhluk
func _ground(p: Vector3) -> Vector3:
	var f: Variant = _floor_at(p)
	return f as Vector3 if f != null else p


func _spawn(mid: String, kind: String, pos: Vector3, st := Monster.S.IDLE, radius := 0.0) -> Monster:
	if Game.dead.get(mid, false):
		return null
	var m := Monster.spawn(self, kind, _ground(pos), mid, st, radius)
	monsters[mid] = m
	m.died_sig.connect(func(_mm: Monster) -> void: pass)
	return m


func _spawn_monsters() -> void:
	var attacked := Game.flag("radio_pecah")
	var bs: Vector3 = markers.get("Monster_Biasa", Vector3(1.7, 0, 17.5))
	if attacked:
		_spawn("biasa_a03s", "biasa", bs, Monster.S.IDLE, 5.0)
	else:
		_ambush = _spawn("biasa_a03s", "biasa", bs, Monster.S.AMBUSH)
	_spawn("biasa_a05", "biasa", Vector3(14.0, 0, 5.5), Monster.S.IDLE, 5.0)
	_spawn("pend_b01", "pendengar", markers.get("Monster_Pendengar", Vector3(12, -6, 17)), Monster.S.IDLE, 5.0)
	_spawn("pend_b01b", "pendengar", Vector3(20.0, -6, 12.0), Monster.S.IDLE, 3.0)
	_spawn("cepat_lab", "cepat", markers.get("Monster_Cepat", Vector3(-20, -6, 14.2)), Monster.S.IDLE, 5.0)
	_spawn("biasa_b05", "biasa", Vector3(-27.0, -6, 1.5), Monster.S.IDLE, 3.0)
	_spawn("biasa_c03", "biasa", Vector3(15.4, -14, 6.0), Monster.S.IDLE, 4.0)
	_spawn("cepat_c03", "cepat", Vector3(27.0, -14, 18.0), Monster.S.IDLE, 3.0)
	if not Game.flag("tuas"):
		_spawn("tank", "tank", Vector3(-27.4, -6, 18.8), Monster.S.DORMANT)
	else:
		var t := _spawn("tank", "tank", markers.get("Monster_Tank_Jalur", Vector3(21, -14, 3.4)), Monster.S.IDLE)
		if t:
			t.state = Monster.S.CHASE


# ------------------------------------------------------------------ objektif dan zona
func _update_objective() -> void:
	var t := ""
	if not Game.flag("radio_pecah"):
		t = "Ambil koper arsip dari laboratorium."
	elif not Game.flag("dok_gagal"):
		t = "Kembali ke dok transfer."
	elif not Game.flag("kontrol_dibaca"):
		t = "Cari jalan lain di ruang kontrol."
	elif not Game.flag("modul_terpasang"):
		t = "Pulihkan daya di dek servis."
	elif not Game.flag("koper_diambil"):
		t = "Capai Laboratorium Nereid dan ambil koper arsip."
	elif not Game.flag("pompa_hidup"):
		t = "Kuras lorong ke hanggar."
	elif not Game.flag("tuas"):
		t = "Buka gerbang hanggar dan luncurkan kapal selam mini."
	elif not Game.flag("palka_tertutup"):
		t = "Masuk ke kapal selam."
	if t != "" and t != Game.objective:
		Game.set_objective(t)


func _in_box(p: Vector3, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> bool:
	return p.x >= x0 and p.x <= x1 and p.y >= y0 and p.y <= y1 and p.z >= z0 and p.z <= z1


func _check_zones() -> void:
	if not Game.started or Game.finished or not player.alive:
		return
	var p := player.global_position
	# serangan skrip di simpang
	if _ambush and not Game.flag("radio_pecah") and _ambush.state == Monster.S.AMBUSH:
		var sa: Vector3 = markers.get("SimpangSerangan", Vector3(-6.2, 0, 15))
		var d := Vector2(p.x - sa.x, p.z - sa.z).length()
		if d < 3.0 and p.y < 2.5:
			_ambush.ambush_trigger(player)
			_ambush_slam_done = false
			Game.say("", "Gesekan. Sangat dekat.", 2.0)
	if _ambush and not Game.flag("radio_pecah") and _ambush.state != Monster.S.AMBUSH and not _ambush_slam_done:
		if _ambush.global_position.distance_to(p) < 2.6:
			_ambush_slam_done = true
			_radio_slam()
	# kembali ke dok setelah serangan
	if Game.flag("radio_pecah") and Game.kondisi == 0 and _in_box(p, -34.0, -24.0, -1.0, 4.0, 6.0, 18.0):
		set_kondisi(1)
		Sfx.play_ui("percik")
		Game.notify("Ruang transfer tergenang.")
		Game.set_objective("Periksa panel dok.")
	if Game.flag("dok_gagal") and not Game.flag("a04_masuk") and _in_box(p, -8.0, 3.5, -1.0, 4.0, 1.5, 11.0):
		Game.set_flag("a04_masuk")
		Game.save_checkpoint(1, p, player.rotation.y)
	if not Game.flag("b01_masuk") and _in_box(p, 9.5, 25.0, -8.0, -4.0, 8.0, 20.0):
		Game.set_flag("b01_masuk")
		Game.save_checkpoint(2, p, player.rotation.y)
	if Game.flag("koper_diambil") and not Game.flag("c01_masuk") and _in_box(p, -25.0, -4.0, -12.5, -8.5, 2.0, 20.0):
		Game.set_flag("c01_masuk")
		Game.save_checkpoint(4, p, player.rotation.y)
		Game.say("", "Katup manual di lantai pompa. Hati-hati dengan kisi.", 3.5)
	if not Game.flag("lab_masuk") and Game.kondisi >= 2 and _in_box(p, -21.0, 0.0, -8.0, -4.0, 6.5, 21.5):
		Game.set_flag("lab_masuk")
		Game.say("", "Kaca pecah. Tangki kosong. Sesuatu pernah keluar dari sini.", 4.0)
	if not Game.flag("hanggar_masuk") and _in_box(p, 13.0, 29.0, -15.0, -12.0, 3.0, 21.0):
		Game.set_flag("hanggar_masuk")
		Game.say("", "Hanggar. Kapal selam di rel peluncuran, di sisi seberang.", 4.0)


func _radio_slam() -> void:
	var dir := player.global_position - _ambush.global_position
	dir.y = 0.0
	player.knock(dir, 9.0)
	player.hurt(12.0, _ambush.global_position, "Perayap")
	Game.set_flag("radio_pecah")
	Sfx.play_ui("statis", 4.0)
	Game.say("", "Radio di bahu pecah. Sunyi total.", 3.5)
	Game.notify("Radio rusak. Tutup sekat servis! [E tahan pada sekat]")


# ------------------------------------------------------------------ tick
func _physics_process(delta: float) -> void:
	if not _ready_done:
		return
	_zones_t -= delta
	if _zones_t <= 0.0:
		_zones_t = 0.15
		_check_zones()
	if _launch_running and _launch_left > 0.0:
		_launch_left -= delta
	if _tank_gate_t > 0.0:
		_tank_gate_t -= delta
		if _tank_gate_t <= 0.0:
			_tank_break_in()
	if _cabin_mode:
		_cabin_process(delta)
	_amb_t -= delta
	if _amb_t <= 0.0 and Game.started and player.alive:
		_amb_t = randf_range(6.0, 14.0)
		var snd := "tetes" if randf() < 0.55 else "derit"
		var off := Vector3(randf_range(-9, 9), randf_range(0.5, 2.5), randf_range(-9, 9))
		Sfx.play_at(snd, player.global_position + off, -6.0, 25.0)
	_update_drone()


func _setup_ambient() -> void:
	_drone = AudioStreamPlayer.new()
	_drone.stream = Sfx.get_stream("drone")
	_drone.volume_db = -16.0
	add_child(_drone)
	_drone.play()


func _update_drone() -> void:
	if player == null:
		return
	var y := player.global_position.y
	var target := -20.0
	if y < -9.0:
		target = -12.0
	elif y < -3.0:
		target = -15.0
	_drone.volume_db = lerpf(_drone.volume_db, target, 0.02)


func _on_player_died(cause: String) -> void:
	Game.say("", "Gugur: %s." % cause, 2.0)
