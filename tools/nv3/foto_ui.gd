extends "res://tools/nv3/test_dunia3.gd"
## Foto HUD dan panel V3: godot --path . --resolution 1280x720 --script res://tools/nv3/foto_ui.gd -- <folder> [kotak]
var ke_folder := ""


func foto(n: String) -> void:
	for i in 14:
		await process_frame
	root.get_texture().get_image().save_jpg(ke_folder + "/" + n + ".jpg", 0.9)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	ke_folder = a[0]
	kotak = "kotak" in a
	await mulai()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tanpa_musuh()
	k.s["kap"] = 12
	for x: Array in [["sg4", 1], ["mesiu", 3], ["perban", 2], ["antiseptik", 1], ["peluru_sg4", 6], ["kunci_dapur", 1], ["segel_ratih", 1], ["kunci_senjata", 1]]:
		k.terima(x[0], x[1])
	m.pemain.taruh_di_kaki(d.penanda["T_H02"].global_position)
	await tik(40)
	await foto("hud_p9")
	k.terima("tb1", 1)
	for id: String in ["pisau", "p9", "sg4", "tb1"]:
		k.pegang(id)
		await tik(40)
		await foto("s_%s" % id)
		m.pemain._semua_input = true
		Input.action_press("k3_bidik")
		await tik(40)
		await foto("s_%s_bidik" % id)
		Input.action_release("k3_bidik")
		m.pemain._semua_input = false
	for n: String in ["K_PETI_H02", "K_LOG_H02", "K_BEBAN_H04", "K_BRANKAS_H06", "K_KETUKAN_H07", "K_TAKARAN_R03", "K_TEKANAN_M05", "K_TURBIN_M02", "K_AKUMULATOR_M06", "K_SEGEL_B04",
			"K_SEKERING_A04", "K_LIFT_LFH", "K_KATUP1_R04", "K_KATUP2_R04", "K_KATUP3_R04", "K_UAP1_M06", "P_H03_1", "P_H05_1", "P_R04_4", "D_H03_H04", "D_M01_M06", "D_R01_R04", "D_R05_B05", "D_M04_M05", "D_A02_H01"]:
		if not d.penanda.has(n):
			print("TANPA PENANDA ", n)
			continue
		ke(n)
		if n.begins_with("D_"):
			var pt: Dictionary = d.pintu[n]
			m.pemain.taruh_di_kaki(pt["asal"] + pt["normal"] * (2.6 if d.k.D.PINTU[n].get("b", "") != "" else 2.6))
			hadap(pt["asal"] + Vector3(0, 1.3, 0))
		else:
			hadap(d.ida.zona.get("K3:" + n, {"look": d.penanda[n].global_position})["look"])
		await tik(20)
		m.pemain._viewmodel.visible = false
		await foto("b_" + n)
		m.pemain._viewmodel.visible = true
	m.ui3.buka_tas()
	await foto("tas")
	m.hud.tutup_semua()
	for f: Array in [["buka_peti", "peti"], ["buka_beban", "beban"], ["buka_brankas", "brankas"], ["buka_takaran", "takaran"], ["buka_ketukan", "ketukan"], ["buka_tekanan", "tekanan"]]:
		m.ui3.call(f[0])
		await foto(f[1])
		m.hud.tutup_semua()
	m.sesi.autosimpan = false
	m.sesi.S["daya_dialirkan"] = true
	m.ui3.buka_lift("LFH")
	await foto("lift")
	m.hud.tutup_semua()
	m.ui3.baca("N05")
	await foto("catatan")
	m.hud.tutup_semua()
	for r: Array in K3Denah.SAYAP["H"]:
		m.hud.visited[r[0]] = true
	m.hud._deck_peta = "H"
	m.hud.buka_buku("peta")
	m.hud._deck_peta = "H"
	await foto("peta")
	quit()
