extends "res://tools/nv3/test_dunia3.gd"
## Foto senapan AR-7 dan papan nama: godot --path . --resolution 1280x720 --script res://tools/nv3/foto_baru.gd -- <folder> [senapan] [papan] [peta]
var ke_folder := ""


func foto(n: String) -> void:
	for i in 10:
		await process_frame
	root.get_texture().get_image().save_jpg(ke_folder + "/" + n + ".jpg", 0.9)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	ke_folder = a[0]
	await mulai()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await tik(50)
	tanpa_musuh()
	if "senapan" in a:
		k.terima("ar7", 1)
		k.terima("peluru_ar7", 90)
		k.berubah.emit("senjata")
		m.pemain.taruh_di_kaki(d.penanda["P_R06_1"].get_meta("stand", d.penanda["P_R06_1"].global_position))
		await tik(60)
		await foto("ar_siap")
		m.pemain._semua_input = true
		Input.action_press("k3_bidik")
		await tik(40)
		await foto("ar_bidik")
		Input.action_release("k3_bidik")
		k.s["mag"]["ar7"] = 5
		m.pemain.start_reload()
		await tik(48)
		await foto("ar_isi")
		m.pemain._semua_input = false
	if "papan" in a:
		print("PAPAN %d dari %d pintu" % [m.dunia3.get_node("K3Papan").papan.size(), d.pintu.size()])
		for x: Dictionary in m.dunia3.get_node("K3Papan").papan:
			print("  ", x["teks"], " ", x["node"].global_position, " ", "buka" if x["buka"] else "KUNCI")
		m.pemain._viewmodel.visible = false
		var i := 0
		for x: Dictionary in m.dunia3.get_node("K3Papan").papan:
			i += 1
			if i % 7 != 3:
				continue
			var n: Node3D = x["node"]
			var kaki_: Vector3 = n.global_position + n.global_basis.z * 2.2
			m.pemain.taruh_di_kaki(Vector3(kaki_.x, floorf(kaki_.y / 2.0) * 2.0 if kaki_.y < -13.5 else (0.0 if kaki_.y > 0.0 else (-6.0 if kaki_.y > -6.0 else (-12.0 if kaki_.y > -12.0 else -14.0))), kaki_.z))
			hadap(n.global_position - Vector3(0, 0.8, 0))
			await tik(12)
			await foto("p_%02d" % i)
	if "peta" in a:
		m.runtime.nav_kotor = true
		m.runtime.susun_navigasi()
		m.pemain.taruh_di_kaki(d.penanda["T_H02"].global_position)
		tanpa_musuh()
		for r: String in ["A02", "A03", "A04", "H01", "H02", "H03", "B01", "B02", "R01", "M01"]:
			m.hud.visited[r] = true
		k.terima("sg4", 1)
		k.terima("perban", 2)
		m.sesi.terima_kerusakan(35.0, "uji") if m.sesi.has_method("terima_kerusakan") else null
		k._set_fakta("konsol_diperiksa")
		await tik(300)
		await foto("hud")
		for q: String in ["P_H03_1", "P_R05_1", "P_H05_1"]:
			var w: Vector3 = d.penanda[q].get_meta("stand", d.penanda[q].global_position)
			m.pemain.taruh_di_kaki(w + (w - d.penanda[q].global_position).slide(Vector3.UP).normalized() * 1.6)
			hadap(d.penanda[q].global_position)
			await tik(90)
			await foto("tanda_" + q)
		m.pemain.taruh_di_kaki(d.penanda["T_H02"].global_position)
		await tik(40)
		m.hud.minta_bantuan()
		m.hud.minta_bantuan()
		m.hud.minta_bantuan()
		await tik(40)
		await foto("hud_petunjuk")
		for w: String in ["A", "B", "C"]:
			m.hud._deck_peta = w
			m.hud.buka_buku("peta")
			await foto("peta_" + w)
			if w == "A":
				m.hud._denah.perbesar(2.2, Vector2(300, 150))
				await foto("peta_besar")
			m.hud.tutup_semua()
	quit()
