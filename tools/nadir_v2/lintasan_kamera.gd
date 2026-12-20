extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
const Nm = preload("res://tools/nadir_v2/nv2_mech.gd")
## Inspeksi visual BERGERAK (M06 §3, "rekaman pendek saat bergerak"): kamera setinggi mata pemain berjalan sepanjang rute utama
## dengan empat mode gerak (pelan, lari, mundur, menoleh) dan merekam bingkai berurutan pada renderer Mobile desktop.
## Dua bingkai berdekatan dibandingkan untuk mendeteksi KEDIPAN / z-fighting: piksel yang berubah banyak antara B[i] dan A=B[i-1]
## tetapi kembali ke nilai semula pada C=B[i+1] (|A-C| kecil, |B-A| besar) adalah kedipan temporal (bukan gerak halus). Peta panas
## bingkai terburuk disimpan sebagai PNG. Bukan pengganti penilaian manusia (gambar diam + lihat sendiri).
##   godot --path . --resolution 1280x720 --script res://tools/nadir_v2/lintasan_kamera.gd -- <out_dir> [mode=pelan,lari,mundur,menoleh] [seg=<n>] [langkah=<int>]
##   (NV2_WORK=<nama> untuk build pribadi). Keluaran: <out_dir>/lintasan_<seg>_<mode>_*.png dan lintasan_ringkasan.txt
## Langkah gerak tetap per bingkai (bukan menurut waktu nyata): pelan 0,04 m, lari 0,17 m, mundur 0,05 m, menoleh 0,04 m + 1,5 derajat.

const EYE := 1.6
## segmen rute utama: [nama, y lantai awal, waypoint [x,z]...] (kamera memakai y lantai dari raycast + 1,6 m)
const SEGMEN := [
	["A01_A02_A03", 0.0, [[-27.0, 12.0], [-23.7, 12.0], [-21.5, 12.6], [-19.0, 13.2], [-18.4, 14.75], [-17.1, 14.75], [-12.8, 15.0]]],
	["A03_A04", 0.0, [[-9.6, 15.0], [-8.7, 15.0], [-7.2, 15.0], [-6.2, 14.0], [-4.5, 13.0], [-4.5, 11.7], [-4.5, 10.0], [-3.0, 8.8], [0.0, 8.0], [1.0, 5.5]]],
	["A05a_AB", 0.0, [[1.0, 5.5], [3.0, 5.5], [4.1, 5.5], [6.0, 5.5], [14.0, 5.5], [22.0, 5.5], [23.4, 6.5], [23.4, 7.3], [23.9, 9.0], [24.6, 11.0], [25.7, 11.0], [26.75, 11.0], [26.75, 12.8], [26.75, 14.5], [26.75, 16.0]]],
	["AB_B01", -3.0, [[27.6, 17.5], [28.85, 16.6], [28.85, 14.5], [28.85, 12.8], [28.0, 11.0], [27.8, 11.0], [25.7, 11.0], [24.0, 11.2], [21.0, 11.2], [17.0, 11.3], [12.5, 11.5]]],
	["B02_B03", -6.0, [[11.0, 12.3], [9.1, 12.3], [8.2, 12.3], [5.5, 12.4], [3.0, 12.5], [2.2, 12.5], [1.8, 13.4], [1.5, 14.0], [0.5, 14.0], [-1.0, 14.0], [-2.5, 14.0], [-3.5, 12.4], [-4.4, 12.4], [-5.5, 12.7], [-6.5, 13.0], [-8.0, 11.0]]],
	["B03_B04_B05", -6.0, [[-10.0, 10.4], [-11.0, 10.8], [-14.0, 10.3], [-16.5, 9.0], [-17.8, 7.5], [-17.8, 5.7], [-17.8, 2.8], [-19.5, 2.4], [-21.0, 2.8], [-22.1, 2.8], [-23.2, 2.6], [-26.2, 2.4], [-27.3, 3.0], [-28.0, 4.6], [-28.0, 5.7], [-28.0, 7.2]]],
	["BC_C01", -6.0, [[-28.0, 7.2], [-29.05, 8.6], [-29.05, 10.6], [-28.0, 12.6], [-26.95, 10.5], [-26.95, 8.6], [-27.5, 7.1], [-25.9, 7.1], [-24.6, 7.1], [-24.4, 7.1], [-24.4, 3.2], [-20.4, 3.2], [-20.4, 5.0], [-20.4, 10.8], [-20.4, 13.4]]],
	["C01_C02_C03", -14.0, [[-20.4, 13.4], [-19.3, 13.1], [-18.5, 14.6], [-17.4, 16.6], [-16.5, 18.2], [-7.4, 18.2], [-7.4, 11.4], [-5.0, 11.0], [-3.3, 11.0], [-1.5, 11.0], [12.5, 11.0], [13.3, 11.0], [15.6, 11.0],
		[16.5, 12.5], [16.6, 13.7], [18.4, 13.6], [23.0, 13.1], [24.4, 12.6], [28.8, 12.6]]],
	["C03_C04", -14.0, [[38.0, 11.0], [37.0, 11.3], [35.7, 11.8], [35.4, 12.9], [33.4, 13.2], [33.8, 18.0], [29.9, 18.8], [25.9, 18.6], [25.8, 21.0], [24.0, 21.0], [20.2, 21.0], [18.5, 20.9], [18.6, 21.6],
		[18.6, 22.3], [18.0, 23.0], [18.0, 24.0], [18.0, 25.3]]],
]

var _out := ""
var _modes: Array = ["pelan", "lari", "mundur", "menoleh"]
var _only := -1
var _simpan: Array = []      # [seg, mode, bingkai]: simpan bingkai f-1, f, f+1 sebagai PNG
var _st: Node
var _cam: Camera3D
var _summary: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("argumen: out_dir [mode=..] [seg=n]")
		quit(1)
		return
	_out = args[0]
	for a in args.slice(1):
		if a.begins_with("mode="):
			_modes = a.substr(5).split(",")
		if a.begins_with("seg="):
			_only = int(a.substr(4))
		if a.begins_with("simpan="):
			_simpan = a.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	_run()


func _open_all() -> void:
	for id in ["PINTU_A04_TIMUR", "PINTU_LAB", "PINTU_B04", "PINTU_GUDANG", "PINTU_BC", "SEGEL_C02", "PALKA_C04"]:
		Nm.set_state(_st, id, "terbuka")
	Nm.set_state(_st, "AIR_C01", "3")


func _floor_y(x: float, z: float, hint: float) -> float:
	var sp := (_st as Node3D).get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, hint + 2.5, z), Vector3(x, hint - 4.0, z), 1)
	var h := sp.intersect_ray(q)
	return float(h.position.y) if not h.is_empty() else hint


func _run() -> void:
	var spath := OS.get_environment("NV2_PETA")       # kontrol: mis. res://scenes/levels/nadir/stasiun_nadir.tscn (V1, hanya dibaca)
	var ps := load(spath if spath != "" else Paths.station()) as PackedScene
	_st = ps.instantiate()
	root.add_child(_st)
	_cam = Camera3D.new()
	_cam.far = 400.0
	_cam.fov = 75.0
	root.add_child(_cam)
	_cam.current = true
	for i in 10:
		await process_frame
	_st.set("kondisi", 4)
	_open_all()
	var we := _st.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we != null:
		we.environment.ambient_light_energy = 0.55
	await process_frame
	var seg_i := 0
	for sg in SEGMEN:
		if _only >= 0 and seg_i != _only:
			seg_i += 1
			continue
		for mode in _modes:
			await _rekam(seg_i, String(sg[0]), sg[2], String(mode), float(sg[1]))
		seg_i += 1
	var f := FileAccess.open(_out + "/lintasan_ringkasan.txt", FileAccess.WRITE)
	f.store_string("\n".join(_summary))
	f.close()
	print("\n".join(_summary))
	quit()


## poin-poin lintasan: titik tiap langkah (posisi, yaw) menurut mode
## kamera berada di dalam kolisi padat (jalur kamera menembus benda): bingkai itu dilewati dari ukuran kedipan dan dilaporkan
func _dalam_padat(p: Vector3) -> bool:
	var sp := (_st as Node3D).get_world_3d().direct_space_state
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p
	q.collision_mask = 1
	return not sp.intersect_point(q, 1).is_empty()


func _lintasan(pts: Array, mode: String, hint: float) -> Array:
	var step := 0.04
	match mode:
		"lari":
			step = 0.17
		"mundur":
			step = 0.05
		"menoleh":
			step = 0.04
	var out: Array = []
	var yfl := hint
	var phase := 0.0
	for k in range(1, pts.size()):
		var a := Vector2(pts[k - 1][0], pts[k - 1][1])
		var b := Vector2(pts[k][0], pts[k][1])
		var d := a.distance_to(b)
		var n := maxi(1, int(d / step))
		var dir := (b - a).normalized()
		var yaw := atan2(-dir.x, -dir.y)       # menghadap arah jalan (-Z = yaw 0)
		for i in n:
			var p := a.lerp(b, float(i) / n)
			yfl = _floor_y(p.x, p.y, yfl)
			var y := yaw
			if mode == "mundur":
				y = yaw + PI
			elif mode == "menoleh":
				phase += 0.026
				y = yaw + sin(phase) * deg_to_rad(65.0)
			out.append([Vector3(p.x, yfl + EYE, p.y), y, _dalam_padat(Vector3(p.x, yfl + EYE, p.y))])
	return out


func _rekam(idx: int, nama: String, pts: Array, mode: String, hint: float) -> void:
	var lt := _lintasan(pts, mode, hint)
	var prev: Array = []        # tiga bingkai grayscale terakhir (PackedByteArray 320x180)
	var worst := [0.0, -1]
	var worst_img: Image = null
	var sum_blink := 0.0
	var n_blink := 0
	var frames := 0
	var dalam := 0
	var gambar_awal: Image = null
	var gambar_tengah: Image = null
	for i in lt.size():
		var e: Array = lt[i]
		if bool(e[2]):
			dalam += 1
			prev.clear()
			continue
		_cam.global_position = e[0]
		_cam.rotation = Vector3(0.0, e[1], 0.0)
		await process_frame
		await RenderingServer.frame_post_draw      # baca ulang hanya setelah bingkai selesai digambar (tanpa ini sesekali terbaca bingkai setengah jadi)
		var img := root.get_viewport().get_texture().get_image()
		if img == null:
			continue
		if i == 0:
			gambar_awal = img.duplicate()
		if i == lt.size() / 2:
			gambar_tengah = img.duplicate()
		if _simpan.size() == 3 and int(_simpan[0]) == idx and String(_simpan[1]) == mode and absi(i - int(_simpan[2])) <= 1:
			img.save_png("%s/bingkai_%02d_%s_%d.png" % [_out, idx, mode, i])
			print("   bingkai %d: kamera %s yaw %.1f derajat" % [i, str(_cam.global_position), rad_to_deg(_cam.rotation.y)])
		var g := img.duplicate()
		g.resize(320, 180, Image.INTERPOLATE_BILINEAR)
		g.convert(Image.FORMAT_L8)
		var gd: PackedByteArray = g.get_data()
		prev.append(gd)
		if prev.size() > 3:
			prev.pop_front()
		frames += 1
		if prev.size() == 3:
			var A: PackedByteArray = prev[0]
			var B: PackedByteArray = prev[1]
			var C: PackedByteArray = prev[2]
			var cnt := 0
			var heat := PackedByteArray()
			heat.resize(A.size())
			for k in A.size():
				var ab := absi(int(B[k]) - int(A[k]))
				var ac := absi(int(C[k]) - int(A[k]))
				var bc := absi(int(B[k]) - int(C[k]))
				if ab > 40 and bc > 40 and ac < 14:
					cnt += 1
					heat[k] = 255
			var frac := float(cnt) / float(A.size())
			sum_blink += frac
			if frac > float(worst[0]):
				worst = [frac, i]
				worst_img = Image.create_from_data(320, 180, false, Image.FORMAT_L8, heat)
				worst_img.convert(Image.FORMAT_RGB8)
			if frac > 0.002:
				n_blink += 1
	var tag := "%02d_%s_%s" % [idx, nama, mode]
	if gambar_awal != null:
		gambar_awal.save_png("%s/lintasan_%s_awal.png" % [_out, tag])
	if gambar_tengah != null:
		gambar_tengah.save_png("%s/lintasan_%s_tengah.png" % [_out, tag])
	if worst_img != null and float(worst[0]) > 0.0005:
		worst_img.save_png("%s/lintasan_%s_kedip_peta.png" % [_out, tag])
	var avg := sum_blink / maxf(1.0, float(frames - 2))
	var line := "%-28s %-8s bingkai=%4d  kedipan: rata-rata %.4f%%  terburuk %.3f%% (bingkai %d)  bingkai>0,2%%: %d  kamera-dalam-benda: %d" % [nama, mode, frames, avg * 100.0, float(worst[0]) * 100.0, int(worst[1]), n_blink, dalam]
	_summary.append(line)
	print(line)
