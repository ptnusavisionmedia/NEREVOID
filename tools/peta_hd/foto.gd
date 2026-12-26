extends "res://tools/nv3/test_dunia3.gd"
## Foto peta dalam permainan untuk memeriksa kulit Blender.
## godot --path . --resolution 1280x720 --script res://tools/peta_hd/foto.gd -- <folder> <daftar.json>
## daftar.json: [[nama, [lihat x,y,z], jarak, (opsional) [mata x,y,z]], ...]; tanpa mata: dicari di arah yang paling lapang


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var daftar: Array = JSON.parse_string(FileAccess.get_file_as_string(a[1]))
	await mulai()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tanpa_musuh()
	m.hud.visible = false
	m.pemain._viewmodel.visible = false
	d.ui.visible = false
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.05
	root.add_child(cam)
	var senter := SpotLight3D.new()           # lampu isi seperti senter (spot: tidak memakan jatah 8 OmniLight per mesh)
	senter.light_energy = 1.0
	senter.spot_range = 8.0
	senter.spot_angle = 55.0
	cam.add_child(senter)
	var sp: PhysicsDirectSpaceState3D = m.pemain.get_world_3d().direct_space_state
	for e: Array in daftar:
		var t := Vector3(e[1][0], e[1][1], e[1][2])
		var jarak: float = e[2]
		var mata := Vector3.ZERO
		var terbaik := -1.0
		for i in 16:
			for naik: float in [0.35, 0.8, -0.2]:
				var u := Vector3(cos(TAU * i / 16.0), 0.0, sin(TAU * i / 16.0))
				var q := t + u * jarak + Vector3(0, naik, 0)
				# dari calon mata ke sasaran; yang terhalang paling dekat sasaran menang
				var h: Dictionary = sp.intersect_ray(PhysicsRayQueryParameters3D.create(q, t, 1))
				var nilai: float = jarak if h.is_empty() else jarak - (h.position as Vector3).distance_to(t)
				var h2: Dictionary = sp.intersect_ray(PhysicsRayQueryParameters3D.create(t + u * 0.35, q, 1))
				if not h2.is_empty():
					nilai -= 1.0
				if naik == 0.35:
					nilai += 0.05
				if nilai > terbaik:
					terbaik = nilai
					mata = q
		if e.size() > 3:
			mata = Vector3(e[3][0], e[3][1], e[3][2])
		var peta: RID = m.pemain.get_world_3d().navigation_map
		m.pemain.taruh_di_kaki(NavigationServer3D.map_get_closest_point(peta, mata - Vector3(0, 1.4, 0)))
		tanpa_musuh()
		await tik(6)
		cam.global_position = mata
		cam.look_at(t, Vector3.UP if absf((t - mata).normalized().y) < 0.98 else Vector3.RIGHT)
		cam.current = true
		for i in 8:
			await process_frame
		root.get_texture().get_image().save_jpg(a[0] + "/" + String(e[0]) + ".jpg", 0.9)
	quit()
