extends "res://tools/nv3/test_dunia3.gd"
## FPS kampanye dalam permainan sungguhan (HUD, musuh, senjata, senter) dari penanda tiap ruang; jalankan sendirian.
##   godot --path . --resolution 1280x720 --script res://tools/nv3/perf_k3.gd


func _run() -> void:
	await mulai()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var hasil: Array = []
	var ruang := {}
	for n: String in d.penanda:
		var b := n.split("_")
		if b[0] == "S" and not ruang.has(b[1]):
			ruang[b[1]] = n
	for r: String in ["H02", "R05", "M03"]:
		ruang[r] = "T_" + r
	for r: String in ruang:
		if r == "M06":
			k.s["fakta"].append("tekanan") if not "tekanan" in k.s["fakta"] else null
		var p: Vector3 = d.penanda[ruang[r]].global_position
		m.pemain.taruh_di_kaki(p)
		if not m.pemain.is_flashlight_on():
			m.pemain.toggle_flashlight()
		await tik(60)
		var jumlah := 0.0
		var ms: Array = []
		for arah in 4:                               # empat penjuru
			m.pemain.rotation.y = PI / 2.0 * arah
			m.sesi.hp = 100.0
			for i in 15:
				await process_frame
			var t0 := Time.get_ticks_usec()
			for i in 60:
				await process_frame
				var t1 := Time.get_ticks_usec()
				ms.append((t1 - t0) / 1000.0)
				t0 = t1
		ms.sort()
		for x: float in ms:
			jumlah += x
		var rata: float = jumlah / ms.size()
		hasil.append([r, 1000.0 / rata])
		print("%-4s rata %6.1f FPS  p95 %5.2f ms  maks %5.2f ms  draw %d  musuh %d" % [r, 1000.0 / rata, ms[int(ms.size() * 0.95)], ms[-1],
			int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), d.musuh.size()])
	hasil.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	var tot := 0.0
	for h: Array in hasil:
		tot += 1000.0 / float(h[1])
	print("RINGKASAN perf_k3: rata %.1f FPS | terburuk %s %.1f FPS | %d ruang" % [1000.0 / (tot / hasil.size()), hasil[0][0], hasil[0][1], hasil.size()])
	quit()
