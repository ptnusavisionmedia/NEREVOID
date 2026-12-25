extends "res://tools/nv3/test_dunia3.gd"
## Foto tiap ruang V3 dari dalam permainan: godot --path . --resolution 1280x720 --script res://tools/nv3/foto_ruang3.gd -- <folder>


func _run() -> void:
	var ke_folder: String = OS.get_cmdline_user_args()[0]
	await mulai()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tanpa_musuh()
	m.hud.visible = false
	m.pemain._viewmodel.visible = false
	d.ui.visible = false
	var cam := Camera3D.new()
	cam.fov = 82.0
	cam.near = 0.05
	root.add_child(cam)
	var sp: PhysicsDirectSpaceState3D = m.pemain.get_world_3d().direct_space_state
	for w: String in K3Denah.SAYAP:
		for r: Array in K3Denah.SAYAP[w]:
			var y: float = K3Denah.Y[w]
			var c := Vector3(r[2] + r[4] / 2.0, y + 1.0, r[3] + r[5] / 2.0)
			m.pemain.taruh_di_kaki(NavigationServer3D.map_get_closest_point(m.pemain.get_world_3d().navigation_map, c))
			await tik(20)
			var calon: Array = []
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					for dalam: float in [0.75, 1.5]:
						var p := Vector3(c.x + sx * (r[4] / 2.0 - dalam), y + 1.9, c.z + sz * (r[5] / 2.0 - dalam))
						var bebas := 0.0
						for i in 9:                          # seberapa jauh pandangan terbuka ke arah tengah
							var u: Vector3 = (c - p).normalized().rotated(Vector3.UP, (i - 4) * 0.14) * 14.0
							var h: Dictionary = sp.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + u, 1))
							bebas += p.distance_to(h.position) if not h.is_empty() else 14.0
						calon.append([bebas, p])
			calon.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
			cam.global_position = calon[0][1]
			cam.look_at(c + (c - calon[0][1]).normalized() * 0.5, Vector3.UP)
			cam.current = true
			for i in 25:
				await process_frame
			root.get_texture().get_image().save_jpg(ke_folder + "/" + r[0] + ".jpg", 0.9)
	quit()
