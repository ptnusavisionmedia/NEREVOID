extends "res://tools/nv3/foto_ui.gd"
## Foto tata letak sentuh kampanye: godot --path . --resolution 1280x720 --script res://tools/nv3/foto_sentuh3.gd -- <folder> --touch


func _run() -> void:
	ke_folder = OS.get_cmdline_user_args()[0]
	await mulai()
	tanpa_musuh()
	k.terima("sg4", 1)
	k.pegang("p9")
	m.pemain.taruh_di_kaki(d.penanda["T_H02"].global_position)
	hadap(d.penanda["K_PETI_H02"].global_position)
	await tik(40)
	await foto("sentuh")
	m.sesi.hp = 40.0
	k.s["mag"]["p9"] = 3
	m.pemain.toggle_flashlight()
	k.s["fakta"].append("tekanan")
	m.pemain.taruh_di_kaki(d.penanda["S_M06_1"].global_position)
	for i in 100:
		m.sesi.hp = 60.0
		await tik(2)
		if d.bos != null:
			break
	await foto("sentuh_bos")
	m.sesi.hp = 100.0
	m.ui3.buka_tas()
	await foto("sentuh_tas")
	m.hud.tutup_semua()
	m.ui3.buka_tekanan()
	await foto("sentuh_tekanan")
	m.hud.tutup_semua()
	m.ui3.buka_peti()
	await foto("sentuh_peti")
	quit()
