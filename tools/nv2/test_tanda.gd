extends SceneTree
## Uji tanda di atas benda interaksi pada peta asli.
##   NV2_SAVE_DIR=<jalur> godot --headless --path . --script res://tools/nv2/test_tanda.gd -- [v1] [foto=<folder>]
## V2: tiap zona tombol harus bertanda dari tempat berdirinya, zona selesai dan opsi mati tidak bertanda.

var lulus := 0
var gagal := 0
var foto := ""


func cek(c: bool, nama: String, rinci := "") -> void:
	if c:
		lulus += 1
	else:
		gagal += 1
	print("LULUS  " if c else "GAGAL  ", nama, "  ", "" if c else rinci)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func simpan(nama: String) -> void:
	if foto != "":
		await process_frame
		await process_frame
		root.get_texture().get_image().save_jpg(foto + "/" + nama + ".jpg", 0.9)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for s in a:
		if s.begins_with("foto="):
			foto = s.substr(5)
			DirAccess.make_dir_recursive_absolute(foto)
	await process_frame
	await process_frame
	if a.has("v1"):
		await _v1()
	else:
		await _v2()
	print("== RINGKASAN: LULUS=%d GAGAL=%d" % [lulus, gagal])
	quit(1 if gagal > 0 else 0)


func hadap(p: Node3D, mata: Vector3, ke: Vector3) -> void:
	var d := ke - mata
	p.rotation.y = atan2(-d.x, -d.z)
	(p.get_node("Head") as Node3D).rotation.x = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.4, 1.4)


func _v2() -> void:
	var main: Node = (load("res://scenes/nv2/main_v2.tscn") as PackedScene).instantiate()
	main.tanpa_menu = true
	root.add_child(main)
	main._buat_sesi()
	main.mulai_baru(1)
	main.ancaman.ancaman_aktif = false
	var ida: Node = main.ida
	var p: Node3D = main.pemain
	p._semua_input = false
	ida.pakai_input_nyata = false
	await frames(20)
	var tertutup := 0
	for k: String in ida.zona:
		var z: Dictionary = ida.zona[k]
		var titik: String = z.titik
		if titik in ida.OTOMATIS:
			continue
		var selesai: bool = ida.titik_selesai(titik)
		p.taruh_di_kaki(z.stand, 0.0)
		await frames(2)
		hadap(p, p.cam.global_position, z.look)
		await create_timer(0.35).timeout
		var fk: String = str(ida.fokus.get("kunci", ""))
		if selesai:
			tertutup += 1
			cek(not ida.tanda.tampil.has(k), "%s belum/tidak berguna: tanpa tanda" % k)
		else:
			cek(ida.tanda.tampil.has(k) or (ida.fokus_titik() == titik and ida.tanda.tampil.has(fk)), "%s bertanda" % k, "fokus=" + fk)
			if titik == "B05_AKTUATOR":
				cek(not (ida.tanda.tampil.has("B05_AKTUATOR") and ida.tanda.tampil.has("B05_AKTUATOR_ALT")), "satu benda satu tanda (%s)" % k)
			if fk == k:
				cek(bool(ida.tanda.tampil.get(k, {}).get("fokus", false)), "%s memakai lencana tombol saat dibidik" % k)
			await simpan("tanda_" + k.to_lower())
	print("tanpa tanda di awal: ", tertutup)
	# opsi
	var z0: Dictionary = ida.zona["A03_UJI"]
	p.taruh_di_kaki(z0.stand, 0.0)
	await frames(2)
	hadap(p, p.cam.global_position, z0.look)
	main.hud.opsi["tanda"] = false
	await create_timer(0.4).timeout
	cek(ida.tanda.tampil.is_empty(), "opsi mati: tidak ada tanda")
	main.hud.opsi["tanda"] = true
	await create_timer(0.4).timeout
	cek(ida.tanda.tampil.has("A03_UJI"), "opsi hidup lagi: tanda kembali")
	# benda selesai
	cek(not ida.titik_selesai("B01_MODUL"), "modul belum diambil: masih bertanda")
	main.sesi.S["barang"]["modul"] = "dibawa"
	cek(ida.titik_selesai("B01_MODUL"), "modul diambil: tanda hilang")
	main.sesi.S["diambil"].append("A04_PERBAN")
	cek(ida.titik_selesai("A04_PERBAN") and not ida.titik_selesai("B05_PERBAN"), "hanya perban yang diambil kehilangan tanda")
	for t in NV2Session.AKSI:
		ida.titik_selesai(t)


func _v1() -> void:
	var game: Node = root.get_node("Game")
	change_scene_to_file("res://scenes/main.tscn")
	await frames(40)
	var lv: Node = game.level
	lv.hud.hide_title()
	game.started = true
	game.input_locked = false
	for m in lv.monsters.values():
		if is_instance_valid(m):
			m.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new()
	lv.add_child(cam)
	cam.current = true
	var ruang := cam.get_world_3d().direct_space_state
	for n in get_nodes_in_group("interactable"):
		if not is_instance_valid(n) or not n.enabled:
			continue
		var c: Vector3 = n.global_position
		var pilih := Vector3.INF
		for i in 16:
			var dr := Vector3(sin(i * TAU / 16.0), 0.35, cos(i * TAU / 16.0)) * 1.8
			var h := ruang.intersect_ray(PhysicsRayQueryParameters3D.create(c + dr, c + dr * 0.35, 1))
			if h.is_empty() and ruang.intersect_ray(PhysicsRayQueryParameters3D.create(c + dr * 0.35, c + dr, 1)).is_empty():
				pilih = c + dr
				break
		if pilih == Vector3.INF:
			print("LEWATI ", n.prompt, " (tidak ada arah kamera bebas)")
			continue
		cam.global_position = pilih
		cam.look_at(c)
		await create_timer(0.35).timeout
		cek(lv.tanda.tampil.has(n.get_instance_id()), "V1 bertanda: %s" % n.prompt)
		await simpan("v1tanda_" + String(n.prompt).to_lower().replace(" ", "_").left(24))
	game.opt_tanda = false
	await create_timer(0.3).timeout
	cek(lv.tanda.tampil.is_empty(), "V1 opsi mati: tidak ada tanda")
	game.opt_tanda = true
