extends "res://tools/nv3/test_dunia3.gd"
## Foto makhluk V3 di peta asli: godot --path . --resolution 1280x720 --script res://tools/nv3/foto_makhluk3.gd -- <folder>
var ke_folder := ""


func foto(n: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_jpg(ke_folder + "/" + n + ".jpg", 0.9)


func _run() -> void:
	ke_folder = OS.get_cmdline_user_args()[0]
	await mulai()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tanpa_musuh()
	m.hud.visible = false
	m.pemain.taruh_di_kaki(d.penanda["T_H02"].global_position)
	await tik(30)
	d.set_physics_process(false)
	var peta: RID = m.pemain.get_world_3d().navigation_map
	for x: Array in [["awak", "H03", "S_H03_1", "a"], ["awak", "H03", "S_H03_1", "b"], ["awak", "H03", "S_H03_1", "c"], ["awak", "H03", "S_H03_1", "d"], ["selam_berat", "R04", "S_R04_1", "a"], ["anakan", "H01", "S_H01_1", "a"], ["pemburu", "H01", "S_H01_1", "a"]]:
		var p: Vector3 = d.penanda[x[2]].global_position
		var arah: Vector3 = Vector3.ZERO
		for a in 16:                                  # berdiri di tempat yang bebas, 2,6 m di depan makhluk
			var u: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * a / 16.0) * 2.6
			var q: Vector3 = NavigationServer3D.map_get_closest_point(peta, p + u)
			if q.distance_to(p + u) < 0.3 and m.pemain.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.2, 0), q + Vector3(0, 1.2, 0), 1)).is_empty():
				arah = u
				break
		m.pemain.taruh_di_kaki(NavigationServer3D.map_get_closest_point(peta, p + arah))
		var mk: K3Makhluk = d._munculkan("FOTO_%s_%s" % [x[0], x[3]], x[0], p)
		mk.look_at(p + arah, Vector3.UP)
		mk.set_physics_process(false)
		hadap(p + Vector3(0, float(mk.c["tinggi"]) * 0.55, 0))
		if not m.pemain.is_flashlight_on():
			m.pemain.toggle_flashlight()
		await tik(25)
		await foto("%s_%s_1diam" % [x[0], x[3]])
		mk.velocity = mk.global_basis * Vector3(0, 0, -2.5)
		for i in 20:
			mk._gerakkan(1.0 / 60.0)
		await foto("%s_%s_2jalan" % [x[0], x[3]])
		mk.velocity = Vector3.ZERO
		mk.st = K3Makhluk.S.ANCANG
		mk._t = float(mk.c["ancang"]) * 0.75
		for i in 3:
			mk._gerakkan(1.0 / 60.0)
		await foto("%s_%s_3serang" % [x[0], x[3]])
		mk.set_physics_process(true)
		m.sesi.hp = 100.0
		mk._mundur() if x[0] == "pemburu" else mk.mati()
		await tik(80 if x[0] != "pemburu" else 8)
		if not is_instance_valid(mk):
			continue
		hadap(mk.global_position + Vector3(0, 0.3, 0))
		await tik(5)
		await foto("%s_%s_4mati" % [x[0], x[3]])
		m.pemain.taruh_di_kaki(NavigationServer3D.map_get_closest_point(peta, p + arah.rotated(Vector3.UP, 1.2)))
		hadap(mk.global_position + Vector3(0, 0.2, 0))
		await tik(5)
		await foto("%s_%s_5mati" % [x[0], x[3]])
		mk.queue_free()
		await tik(5)
	d.set_physics_process(true)
	k.s["fakta"].append("tekanan")
	m.pemain.taruh_di_kaki(d.penanda["S_M06_1"].global_position if d.penanda.has("S_M06_1") else d.penanda["K_AKUMULATOR_M06"].global_position)
	for i in 200:
		m.sesi.hp = 100.0
		await tik(2)
		if d.bos != null:
			break
	if d.bos == null:
		print("BOS TIDAK MUNCUL")
		quit()
		return
	var b: Node3D = d.bos
	b.set_physics_process(false)
	m.pemain.taruh_di_kaki(NavigationServer3D.map_get_closest_point(peta, b.to_global(Vector3(0.6, 0, -6.0))))
	hadap(b.global_position + Vector3(0, 2.2, 0))
	await tik(20)
	await foto("induk_1tutup")
	b.terbuka = 3.0
	for i in 60:
		b._gerakkan(1.0 / 60.0)
	await foto("induk_2buka")
	for c in b.find_children("*", "CollisionShape3D", true, false):
		var bb: AABB = c.shape.get_debug_mesh().get_aabb()
		print("SASARAN ", c.global_position - b.global_position, " ", bb.size)
	b.terbuka = 0.0
	b._serang = {"t": 0.8, "lama": 1.0}
	for i in 60:
		b._gerakkan(1.0 / 60.0)
	await foto("induk_3serang")
	quit()
