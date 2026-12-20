extends SceneTree
## Kinerja gameplay NV2 pada peta kanonik dengan ancaman aktif (bukan tiruan): frame time, biaya skrip dan memori di B03, C01 dan hanggar C03.
## Pemain otomatis menjalankan rute A sampai tiap titik ukur, lalu jendela ukur 15 dtk dipakai dengan ancaman AKTIF dipenuhi
## sampai batas mode (Sulit: 4 aktif). Jalankan:
##   NV2_SAVE_DIR=<folder> godot --path . --resolution 1280x720 --script res://tools/nv2/perf_v2.gd          (jendela nyata: frame time dan render)
##   NV2_SAVE_DIR=<folder> godot --headless --path . --script res://tools/nv2/perf_v2.gd                      (tanpa render: biaya skrip/fisika/memori)
## Angka render hanya bermakna pada mode jendela. Hasil ditulis ke keluaran standar (ditangkap ke docs/nv2/bukti/integrasi/perf_*.log).

const Bot := preload("res://tools/nv2/bot_v2.gd")
const Rute := preload("res://tools/nv2/rute_v2.gd")

var bot: Node = null
var hasil: Array = []
const JENDELA := 15.0


func _initialize() -> void:
	_jalan()


func _jalan() -> void:
	if OS.get_environment("NV2_SAVE_DIR") == "":
		print("NV2_SAVE_DIR wajib diisi")
		quit(2)
		return
	await process_frame
	bot = Bot.new()
	root.add_child(bot)
	bot.set_skala(4.0)           # perjalanan menuju titik ukur dipercepat; jendela ukur dijalankan pada skala 1
	await bot.bangun(2)          # Sulit: 26 slot, 4 aktif
	bot.pasang_pencatat()
	print("peta kanonik, mode Sulit; renderer=%s; headless=%s" % [str(RenderingServer.get_video_adapter_name()), str(DisplayServer.get_name() == "headless")])
	var daftar: Array = Rute.rute("A")
	var titik_ukur: Dictionary = {"B03_KACA": "B03 galeri lab", "C01_MOTOR": "C01 pompa", "C03_REL": "Hanggar C03"}
	var i: int = 0
	var mundur_ct: int = 0
	var anggaran_nyata: int = Time.get_ticks_msec() + 720000      # batas 12 menit nyata (timeout shell tidak mematikan proses jendela)
	while i < daftar.size():
		if Time.get_ticks_msec() > anggaran_nyata:
			print("perf: anggaran waktu habis di langkah ", i)
			break
		var st: Array = daftar[i]
		var jenis: String = str(st[0])
		if bot.mati_flag:
			await bot.frames(120)
			continue
		var ok: bool = true
		if jenis.begins_with("@"):
			ok = await _khusus(st)
		else:
			var opsi: Dictionary = st[2] if st.size() > 2 else {}
			var r: Dictionary = await bot.langkah(jenis, str(st[1]), opsi)
			ok = bool(r.get("ok", false)) or bool(opsi.get("boleh_tolak", false))
			if ok and titik_ukur.has(jenis):
				await ukur(str(titik_ukur[jenis]))
		if ok:
			i += 1
			mundur_ct = 0
		else:
			if not bot.mati_flag and not bot.monster_dekat(16.0).is_empty() and mundur_ct < 10:
				mundur_ct += 1
				await bot.mundur_aman()
			else:
				mundur_ct += 1
				if mundur_ct > 12:
					print("perf: rute terhenti di langkah ", st)
					break
			await bot.detik(1.0)
	print("== RINGKASAN PERF")
	for h in hasil:
		print(h)
	bot.bersih()
	quit(0)


func _khusus(st: Array) -> bool:
	match str(st[0]):
		"@tunggu":
			await bot.detik(float(st[1]))
		"@tunggu_kondisi":
			var n: int = 0
			while bot.sesi.kondisi < int(st[1]) and n < 60 * 90:
				if bot.mati_flag:
					return true
				await bot.frames(30)
				n += 30
		"@konfirmasi_akhir":
			return true
		"@ke":
			var m: Marker3D = bot.hub.marker(str(st[1]))
			if m != null:
				await bot.jalan_ke(m.global_position, 0.6)
	return true


func isi_ancaman() -> int:
	## memenuhi batas aktif dengan makhluk nyata di sektor pemain (bahan "ramai"); kembalikan jumlah aktif
	var a = bot.ancaman
	var s: NV2Session = bot.sesi
	var n_aktif: int = s.jumlah_aktif()
	var sektor: String = ""
	var kp: Vector3 = bot.kaki()
	var tersedia: Array = []
	for sid in a.urutan:
		var sl: Dictionary = a.slots[sid]
		if str(sl.status) in ["belum", "menunggu"] and a.marker_ada("SP_" + sid):
			tersedia.append([a.marker_pos("SP_" + sid).distance_to(kp), sid])
	tersedia.sort()
	for e in tersedia:
		if n_aktif >= s.batas_aktif():
			break
		var sid: String = e[1]
		var pos: Vector3 = a.marker_pos("SP_" + sid)
		if absf(pos.y - kp.y) > 3.0 or pos.distance_to(kp) > 40.0:
			continue
		a._pasang_node(sid, pos)
		a._set_status(sid, "hadir", "perf_ramai")
		n_aktif += 1
	return n_aktif


func ukur(nama: String) -> void:
	bot.lepas_semua()
	var n_aktif: int = isi_ancaman()
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	await bot.frames(60)
	var a = bot.ancaman
	var l0: int = a.prof_langkah
	var m0: int = a.prof_mgr_total
	var o0: int = a.prof_mon_total
	var frames_t: Array = []
	var t_lalu: int = Time.get_ticks_usec()
	var n: int = 0
	var proses_ms: Array = []
	var fisika_ms: Array = []
	var kejar: bool = true
	var mulai_game: float = bot._jam
	var batas_nyata: int = Time.get_ticks_msec() + 60000
	var jeda_ct: int = 0
	while bot._jam - mulai_game < JENDELA and Time.get_ticks_msec() < batas_nyata:
		await process_frame
		if paused:
			# jendela kehilangan fokus -> HUD membuka Jeda (perilaku sah); tutup agar pengukuran berlanjut
			jeda_ct += 1
			if jeda_ct > 30:
				jeda_ct = 0
				await bot.tutup_panel_modal()
			continue
		var t_kini: int = Time.get_ticks_usec()
		frames_t.append(float(t_kini - t_lalu) / 1000.0)
		t_lalu = t_kini
		proses_ms.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		fisika_ms.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		# pemain berjalan perlahan agar persepsi/pengejaran makhluk bekerja
		if n % 240 == 0 and not bot.monster_dekat(30.0).is_empty():
			pass
		n += 1
	frames_t.sort()
	var rata: float = 0.0
	for x in frames_t:
		rata += float(x)
	rata /= maxf(1.0, float(frames_t.size()))
	var p95: float = frames_t[int(frames_t.size() * 0.95)] if frames_t.size() > 0 else 0.0
	var mx: float = frames_t[frames_t.size() - 1] if frames_t.size() > 0 else 0.0
	var pr: float = 0.0
	for x in proses_ms:
		pr += float(x)
	pr /= maxf(1.0, float(proses_ms.size()))
	var fs: float = 0.0
	for x in fisika_ms:
		fs += float(x)
	fs /= maxf(1.0, float(fisika_ms.size()))
	var langkah: float = maxf(1.0, float(a.prof_langkah) - float(l0))
	var mgr_ms: float = (float(a.prof_mgr_total) - float(m0)) / 1000.0 / langkah
	var mon_ms: float = (float(a.prof_mon_total) - float(o0)) / 1000.0 / langkah
	var baris: String = "%s | aktif=%d (batas %d) | frame rata %.2f ms (%.0f fps) p95 %.2f maks %.2f | TIME_PROCESS %.2f ms TIME_PHYSICS %.2f ms | skrip ancaman: pengelola %.3f ms + makhluk %.3f ms per langkah fisika | memori statis %.1f MB, objek %d, simpul %d | gambar %d, video mem %.1f MB | tertinggi RAM %.1f MB" % [
		nama, n_aktif, bot.sesi.batas_aktif(), rata, 1000.0 / maxf(rata, 0.001), p95, mx, pr, fs, mgr_ms, mon_ms,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC_MAX) / 1048576.0]
	print("UKUR ", baris)
	hasil.append(baris)
	bot.set_skala(4.0)
