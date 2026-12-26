extends "res://tools/nv3/foto_ui.gd"
## Foto pertarungan: sarang di tiap ruang, hitungan bertahan, dan tiap jenis musuh dari jarak main.
##   godot --path . --resolution 1280x720 --script res://tools/nv3/foto_tempur.gd -- <folder> [sarang|musuh]


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	ke_folder = a[0]
	await mulai()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tanpa_musuh()
	m.ui3._bab = 1
	m.ui3._bab_t = 99.0
	k.terima("sg4", 1)
	if not "musuh" in a:
		for n: String in D.SARANG:
			k.s["mati"].erase(n)
			k._set_fakta(D.SARANG_SYARAT[n[2]])
		d._antre_serbu.clear()
		for n: String in D.SARANG:
			var p: Vector3 = d.penanda[D.SARANG[n]].global_position
			var jauh := Vector3.ZERO
			for i in 16:                               # sisi paling lapang di sekitar sarang
				var v := Vector3(2.6, 0, 0).rotated(Vector3.UP, TAU * i / 16.0)
				var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.UP + v * 1.3, 1)
				if K3Denah.ruang_di(p + v) == n.split("_")[1] and get_root().get_world_3d().direct_space_state.intersect_ray(q).is_empty():
					jauh = v
			m.pemain.taruh_di_kaki(p + jauh)
			await tik(20)
			if not d.sarang.has(n):
				print("TIDAK TUMBUH ", n)
				continue
			hadap(p + Vector3(0, 0.6, 0))
			await tik(100)
			m.sesi.hp = 100.0
			await foto("t_" + n)
	if not "sarang" in a:
		for n: String in D.SARANG:
			k.musuh_mati(n)
		d.muat_ulang()
		var i := 0
		for j: Array in [["awak", "X_1"], ["awak", "X_2"], ["awak", "X_3"], ["anakan", "X_4"], ["selam_berat", "X_5"], ["pemburu", "X_6"]]:
			i += 1
			m.pemain.taruh_di_kaki(d.penanda["S_H03_1"].global_position + Vector3(0, 0, 0.1))
			var p: Vector3 = d.penanda["S_H03_2"].global_position
			var arah: Vector3 = (p - m.pemain.kaki()).normalized()
			var x: K3Makhluk = K3Makhluk.buat(j[0], "S_H03_" + j[1], d)
			d.add_child(x)
			x.global_position = m.pemain.kaki() + arah * 3.0
			x.pos_tahu = m.pemain.kaki()
			x._ganti(K3Makhluk.S.KEJAR)
			hadap(x.global_position + Vector3(0, float(x.c["tinggi"]) * 0.55, 0))
			await tik(14)
			m.sesi.hp = 100.0
			hadap(x.global_position + Vector3(0, float(x.c["tinggi"]) * 0.55, 0))
			await foto("m_%d_%s" % [i, j[0]])
			x.queue_free()
			await tik(3)
		m.hud.tutup_semua()                             # jendela uji yang kehilangan fokus membuka menu jeda
		await pakai("K_BEBAN_H04")
		hadap(d.penanda["K_BEBAN_H04"].global_position + Vector3(0, 0, 5))
		for _u in 7:
			await tik(60)
			m.sesi.hp = 100.0
			m.hud.tutup_semua()
		await foto("t_bertahan")
	quit()
