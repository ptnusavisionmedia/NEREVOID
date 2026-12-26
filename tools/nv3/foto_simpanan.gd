extends "res://tools/nv3/tamat_k3.gd"
## Foto dari mata pemain pada simpanan pemain, lalu daftar tinggi semua titik yang harus ditekan.
var ke_folder := ""


func jepret(n: String) -> void:
	for i in 20:
		await process_frame
	root.get_texture().get_image().save_jpg(ke_folder + "/" + n + ".jpg", 0.9)


func _jalan() -> void:
	ke_folder = OS.get_cmdline_user_args()[0]
	await process_frame
	bot = BotK.new()
	root.add_child(bot)
	await bot.bangun(1, {"lanjut": true})
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var p: Node = bot.pemain
	await bot.detik(1.0)
	await jepret("0_muat")
	for x: Array in [[Vector3(8.6, -6.0, 12.4), Vector3(2.2, -4.4, 12.4), "1_masuk"], [Vector3(4.6, -6.0, 12.5), Vector3(2.2, -4.5, 11.5), "2_dekat"], [Vector3(2.2, -6.0, 12.6), Vector3(2.2, -4.85, 11.5), "3_soket"], [Vector3(2.2, -6.0, 12.6), Vector3(2.2, -3.55, 11.07), "4_dongak"]]:
		p.taruh_di_kaki(x[0])
		await bot.frames(5)
		bot.hadap(x[1]) if bot.has_method("hadap") else null
		var arah: Vector3 = x[1] - (x[0] + Vector3(0, 1.6, 0))
		p.rotation.y = atan2(-arah.x, -arah.z)
		p.cam.rotation.x = atan2(arah.y, Vector2(arah.x, arah.z).length())
		await bot.detik(0.5)
		await jepret(x[2])
		print("%s fokus=%s prompt=%s" % [x[2], bot.ida.fokus_titik(), str(p.get("interact_prompt"))])
	print("== titik di luar tinggi pandang wajar (0.5..1.9 m)")
	for kz: String in bot.ida.zona:
		var z: Dictionary = bot.ida.zona[kz]
		var t: Vector3 = z.get("target", z.get("pandang", z.get("pos", Vector3.ZERO)))
		var h: float = t.y - (z["stand"] as Vector3).y
		if (h < 0.5 or h > 1.9) and not str(z["titik"]) in bot.ida.OTOMATIS:
			print("  %-18s tinggi %.2f" % [kz, h])
	print("KUNCI ZONA ", bot.ida.zona["B02_PANEL"])
	bot.bersih()
	quit(0)
