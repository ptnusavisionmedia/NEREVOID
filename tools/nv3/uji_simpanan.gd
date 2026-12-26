extends "res://tools/nv3/tamat_k3.gd"
## Reproduksi simpanan pemain: muat, laporkan tujuan, jejak, musuh, lalu coba berjalan ke tujuan dan menekannya.
func _jalan() -> void:
	await process_frame
	bot = BotK.new()
	root.add_child(bot)
	bot.set_skala(3.0)
	await bot.bangun(1, {"lanjut": true})
	bot.pasang_pencatat()
	var s: NV2Session = bot.sesi
	print("TUJUAN %s | %s | cp=%s | kaki=%s ruang=%s | dialog=%s panel=%s" % [s.tujuan_id, str(s.tujuan_kini() if s.has_method("tujuan_kini") else ""), s.cp, str(bot.kaki()), bot.d3.ruang, s.dialog_aktif(), daftar_modal()])
	for i in 6:
		await bot.detik(2.0)
		print("t=%d hp=%d kaki=%s musuh=%s" % [i * 2, int(s.hp), str(bot.kaki()), str(bot.monster_dekat(14.0).map(func(m: Node3D) -> String: return "%s %.0fm" % [str(m.name), m.global_position.distance_to(bot.kaki())]))])
	for t in ["B02_SOKET", "B01_RODA"]:
		var z: Dictionary = bot.ida.zona.get(t, {})
		if z.is_empty():
			print("%s: TIDAK ADA ZONA" % t)
			continue
		var jalur: PackedVector3Array = NavigationServer3D.map_get_path(bot.peta_nav(), bot.kaki(), z["stand"], true)
		print("%s stand=%s ujung=%s (%d titik)" % [t, str(z["stand"]), str(jalur[-1]) if not jalur.is_empty() else "-", jalur.size()])
	var r: Dictionary = await bot.langkah("B02_PANEL" if s.tujuan_id == "T08" else "B02_SOKET", "")
	print("HASIL PANEL %s -> tujuan %s, buntu %s" % [str(r), s.tujuan_id, str(bot.buntu)])
	bot.bersih()
	quit(0)
