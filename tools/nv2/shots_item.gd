extends SceneTree
## Foto semua titik interaksi dari mata pemain. Jendela nyata:
##   NV2_SAVE_DIR=<jalur> godot --path . --resolution 960x540 --script res://tools/nv2/shots_item.gd -- <folder> [v1] [hanya=A,B]
## V2: posisi stand/look tiap zona. V1: arah kamera pertama yang bebas halangan ke kotak interaksi.

var keluar := ""
var hanya: PackedStringArray = []


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	keluar = a[0]
	for s in a:
		if s.begins_with("hanya="):
			hanya = s.substr(6).split(",")
	DirAccess.make_dir_recursive_absolute(keluar)
	if a.has("v1"):
		_v1()
	else:
		_v2()


func simpan(nama: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_jpg(keluar + "/" + nama + ".jpg", 0.88)


func _v2() -> void:
	await process_frame
	await process_frame
	var main: Node = (load("res://scenes/nv2/main_v2.tscn") as PackedScene).instantiate()
	main.tanpa_menu = true
	root.add_child(main)
	main._buat_sesi()
	main.mulai_baru(1)
	main.pemain._semua_input = false
	main.ida.pakai_input_nyata = false
	main.hud.opsi["tanda"] = false      # foto bendanya saja
	await frames(20)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.fov = 60.0
	cam.current = true
	var lampu := OmniLight3D.new()
	lampu.light_energy = 0.7
	lampu.omni_range = 5.0
	cam.add_child(lampu)
	var n := 0
	for t in main.ida.zona:
		if not hanya.is_empty() and not hanya.has(String(t)):
			continue
		var z: Dictionary = main.ida.zona[t]
		var st: Vector3 = z["stand"]
		var lk: Vector3 = z["look"]
		var mata := st + Vector3(0, 1.6, 0)
		if mata.distance_to(lk) < 0.2:
			continue
		main.pemain.taruh_di_kaki(st, 0.0)
		cam.global_position = mata
		cam.look_at(lk, Vector3.UP if absf((lk - mata).normalized().y) < 0.98 else Vector3.RIGHT)
		await frames(6)
		await simpan(String(t).replace(":", "_").to_lower())
		n += 1
	print("FOTO V2 ", n)
	quit()


func _v1() -> void:
	await process_frame
	await process_frame
	var game: Node = root.get_node("Game")
	game.started = false
	change_scene_to_file("res://scenes/main.tscn")
	await frames(40)
	var lv: Node = game.level
	lv.hud.hide_title()
	var cam := Camera3D.new()
	lv.add_child(cam)
	cam.fov = 55.0
	cam.current = true
	var lampu := OmniLight3D.new()
	lampu.light_energy = 0.9
	lampu.omni_range = 5.0
	cam.add_child(lampu)
	var daftar: Dictionary = lv.interactables
	var ruang := cam.get_world_3d().direct_space_state
	var n := 0
	for k in daftar:
		if not is_instance_valid(daftar[k]) or (not hanya.is_empty() and not hanya.has(String(k))):
			continue
		var p: Vector3 = (daftar[k] as Node3D).global_position
		var pilih := p + Vector3(0, 0.6, 1.4)
		var jauh := -1.0
		for i in 12:
			var d := Vector3(sin(i * TAU / 12.0), 0.5, cos(i * TAU / 12.0)).normalized()
			var q := PhysicsRayQueryParameters3D.create(p + d * 0.35, p + d * 1.7, 1)
			var h := ruang.intersect_ray(q)
			var s: float = 1.7 if h.is_empty() else (h.position as Vector3).distance_to(p)
			if s > jauh + 0.05:
				jauh = s
				pilih = p + d * maxf(s - 0.15, 0.5)
		cam.global_position = pilih
		cam.look_at(p, Vector3.UP)
		await frames(6)
		await simpan("v1_" + String(k))
		n += 1
	print("FOTO V1 ", n)
	quit()
