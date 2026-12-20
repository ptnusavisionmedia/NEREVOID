extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
## Ukur FPS Stasiun Nadir dari kamera pemain di titik-titik representatif (vsync mati).
##   godot --path . --resolution 1280x720 --script res://tools/nadir_v2/perf_test.gd

const POINTS := [
	["A01 dok (CP0)", [-27.0, 1.6, 12.0], [-18, 1.5, 12.0]],
	["A03 simpang", [-8.0, 1.6, 14.8], [-2, 1.4, 17.0]],
	["A04 kontrol + jendela", [1.5, 1.6, 9.5], [-4, 1.3, 3.0]],
	["A05a koridor 20 m", [5.0, 1.6, 5.5], [24, 1.5, 5.5]],
	["AB poros atas", [27.0, 1.6, 10.6], [28.2, -1.5, 15.5]],
	["B01 bengkel dari AB", [24.6, -4.4, 11.3], [14, -4.6, 14.0]],
	["B03 galeri (terburuk V1)", [-0.5, -4.4, 14.0], [-14, -4.4, 14.5]],
	["B03 sisi tangki", [-8.0, -4.4, 15.0], [-12.3, -3.0, 18.6]],
	["B04 arsip", [-17.8, -4.4, 4.3], [-17.8, -4.6, -2.4]],
	["C01 pompa dari catwalk", [-24.6, -8.4, 7.2], [-14.6, -10.5, 11.0]],
	["C01 pompa lantai (poros)", [-20.4, -12.4, 13.4], [-14.6, -12.0, 9.0]],
	["C03 hanggar dari ceruk barat", [15.6, -12.4, 11.0], [29, -12.2, 12.0]],
	["C03 hanggar ceruk timur", [38.0, -12.4, 11.0], [25, -12.2, 11.0]],
	["C04 peluncuran + kapal", [18.6, -12.4, 21.5], [19.6, -12.2, 27.6]],
]


func _initialize() -> void:
	_run()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var t_load := Time.get_ticks_msec()
	var spath := OS.get_environment("NV2_PETA")      # kontrol: scene V1 (hanya dibaca) pada titik kamera yang sama
	var ps := load(spath if spath != "" else Paths.station()) as PackedScene
	var st := ps.instantiate()
	print("== waktu muat+instansiasi: %d ms" % (Time.get_ticks_msec() - t_load))
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		st.set("kualitas", int(args[0]))   # 0 AUTO, 1 TINGGI, 2 SEIMBANG, 3 RINGAN
	root.add_child(st)
	var cam := Camera3D.new()
	cam.far = 4000.0
	root.add_child(cam)
	cam.current = true
	for i in 90:
		await process_frame
	print("== profil kualitas efektif: ", ["AUTO", "TINGGI", "SEIMBANG", "RINGAN"][st.profil_efektif() + 0] if st.has_method("profil_efektif") else "?")
	print("== GPU: ", RenderingServer.get_video_adapter_name(), " | ", root.size, " | metode: ", ProjectSettings.get_setting("rendering/renderer/rendering_method"))
	print("%-40s %8s %8s %8s %8s %7s %9s" % ["Titik", "FPS rata", "ms rata", "ms p95", "ms maks", "draw", "prim(k)"])
	var all_ms: Array = []
	for pt in POINTS:
		var p: Array = pt[1]
		var l: Array = pt[2]
		cam.global_position = Vector3(p[0], p[1], p[2])
		cam.look_at(Vector3(l[0], l[1], l[2]), Vector3.UP)
		for i in 40:
			await process_frame
		var times: Array = []
		var t_prev := Time.get_ticks_usec()
		for i in 240:
			await process_frame
			var t := Time.get_ticks_usec()
			times.append((t - t_prev) / 1000.0)
			t_prev = t
		var sum := 0.0
		for x in times:
			sum += x
		var avg := sum / times.size()
		var sorted := times.duplicate()
		sorted.sort()
		var p95: float = sorted[int(sorted.size() * 0.95)]
		var mx: float = sorted[sorted.size() - 1]
		var draws := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0
		all_ms.append(avg)
		print("%-40s %8.1f %8.2f %8.2f %8.2f %7d %9.0f" % [pt[0], 1000.0 / avg, avg, p95, mx, draws, prims])
	var worst := 0.0
	var tot := 0.0
	for a in all_ms:
		worst = maxf(worst, a)
		tot += a
	# profil memori (monitor Performance; MB)
	var mb := 1.0 / (1024.0 * 1024.0)
	print("== memori: statis %.0f MB (puncak %.0f) | tekstur %.0f MB | buffer render %.0f MB | video %.0f MB | objek %d | simpul %d" % [
		Performance.get_monitor(Performance.MEMORY_STATIC) * mb, Performance.get_monitor(Performance.MEMORY_STATIC_MAX) * mb,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) * mb, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) * mb,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) * mb, int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	print("== Rata-rata semua titik: %.1f FPS | terburuk: %.1f FPS (%.2f ms)" % [1000.0 / (tot / all_ms.size()), 1000.0 / worst, worst])
	quit()
