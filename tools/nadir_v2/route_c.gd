extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
const Nm = preload("res://tools/nadir_v2/nv2_mech.gd")
## Uji rute Dek C V2 dengan badan fisik: kapsul pemain (r 0,5, t 2,0) pada kecepatan jalan nyata scripts/player.gd
## (WALK 3,0 m/s; membawa koper x0,9 = 2,7 m/s = kecepatan jalan terendah selain jongkok) dan kapsul Penghantam (r 0,65, t 2,3).
##   NV2_WORK=mapc godot --headless --path . --script res://tools/nadir_v2/route_c.gd
## Setiap waypoint [x, z] atau [x, z, "label"]; y dibaca dari lantai. Gagal bila tidak maju >0,15 m dalam 2 detik.
## Keadaan mekanisme (MECH_*) diatur lewat Nm.set_state (logika yang sama dengan runtime: hanya satu S_* tampil dan berkolisi).

const WALK := 3.0
const CASE_WALK := 2.7           # 3,0 x 0,9 (carrying_case); batas bawah jalan nyata
const SEG_MAX := 6.0             # NV2 M04 §3: maksimal 6 s antar pelindung; 8 s tiba di umpan, cadangan >= 2 s

var _body: CharacterBody3D
var _shape: CapsuleShape3D
var _st: Node
var _fails := 0
var _gravity := 9.8
var _rows: Array = []


func _initialize() -> void:
	_run()


func _spawn(x: float, y: float, z: float, h: float) -> void:
	_body.velocity = Vector3.ZERO
	_body.global_position = Vector3(x, y + h / 2.0 + 0.1, z)


func _reset_states() -> void:
	var d := {"SEGEL_C02": "tertutup", "AIR_C01": "0", "REL_C03": "awal", "PALKA_C04": "tertutup", "PINTU_C05": "tertutup",
		"PELEPAS_BAWAH": "tertahan", "PELEPAS_ATAS": "terkunci", "UAP_C01": "on", "KAIT_PETI2": "macet", "RAK_KABIN": "terbuka",
		"DUDUKAN_AKTUATOR_C03": "kosong", "RODA_POROS": "kosong", "PINTU_SERVIS_C03": "terbuka", "INDIKATOR_C01": "awal"}
	for k in d:
		if not Nm.set_state(_st, k, d[k]):
			print("  !! MECH tidak ditemukan: ", k)


## buka gerbang satu arah ceruk i (2 atau 3) seperti runtime saat pemain berada di dalam ceruk
func _gate(i: int, open: bool) -> void:
	var n := _st.find_child("Col_Gerbang_%d" % i, true, false)
	if n == null:
		print("  !! Col_Gerbang_%d tidak ada" % i)
		return
	(n as CollisionObject3D).collision_layer = 0 if open else 1


func _set_body(r: float, h: float) -> void:
	_shape.radius = r
	_shape.height = h


## berjalan lewat waypoint; kembali {ok, time, dist, end_y, marks:[{label,t,d}]}
func _walk(name: String, pts: Array, y0: float, speed := CASE_WALK, expect_block := false, quiet := false) -> Dictionary:
	var h := _shape.height
	_spawn(pts[0][0], y0, pts[0][1], h)
	for i in 30:
		await physics_frame
	var ok := true
	var t_total := 0.0
	var dist := 0.0
	var marks: Array = []
	var prev := Vector2(_body.global_position.x, _body.global_position.z)
	var fail_at := ""
	for k in range(1, pts.size()):
		var tx: float = pts[k][0]
		var tz: float = pts[k][1]
		var stall := 0.0
		var last := Vector2(_body.global_position.x, _body.global_position.z)
		var tseg := 0.0
		while true:
			await physics_frame
			var p := _body.global_position
			var d := Vector3(tx - p.x, 0, tz - p.z)
			if d.length() < 0.2:
				break
			d = d.normalized()
			_body.velocity.x = d.x * speed
			_body.velocity.z = d.z * speed
			if not _body.is_on_floor():
				_body.velocity.y -= _gravity * (1.0 / 60.0)
			_body.move_and_slide()
			t_total += 1.0 / 60.0
			tseg += 1.0 / 60.0
			stall += 1.0 / 60.0
			var cur := Vector2(_body.global_position.x, _body.global_position.z)
			dist += cur.distance_to(prev)
			prev = cur
			if cur.distance_to(last) > 0.12:
				last = cur
				stall = 0.0
			if stall > 1.5 or tseg > 40.0 or _body.global_position.y < y0 - 25.0:
				ok = false
				fail_at = "wp#%d (%.2f, %.2f) posisi (%.2f, %.2f, %.2f)" % [k, tx, tz, p.x, p.y, p.z]
				break
		if not ok:
			break
		if pts[k].size() > 2:
			marks.append({"label": pts[k][2], "t": t_total, "d": dist})
	var endy := _body.global_position.y - h / 2.0 - 0.1
	var res := {"ok": ok, "time": t_total, "dist": dist, "end_y": endy, "marks": marks}
	if expect_block:
		if ok:
			print("  [%s] GAGAL: seharusnya terblokir tetapi sampai (y=%.2f)" % [name, endy])
			_fails += 1
		else:
			print("  [%s] LULUS (terblokir sesuai harapan) di %s" % [name, fail_at])
		res["ok"] = not ok
		return res
	if not ok:
		print("  [%s] GAGAL menuju %s" % [name, fail_at])
		_fails += 1
		return res
	if not quiet:
		print("  [%s] LULUS, y akhir %.2f, panjang %.1f m, %.1f s @%.1f m/s" % [name, endy, dist, t_total, speed])
	return res


func _expect_y(res: Dictionary, name: String, y: float, tol := 0.2) -> void:
	if res.ok and absf(float(res.end_y) - y) > tol:
		print("  [%s] GAGAL: y akhir %.2f, diharapkan %.2f" % [name, float(res.end_y), y])
		_fails += 1


## tabel waktu antar ceruk: pts bertanda label ceruk; hitung waktu @2.7 dan @3.0 dari panjang lintasan nyata
func _table(title: String, res: Dictionary) -> void:
	if not res.ok:
		print("  [%s] tabel dilewati (rute gagal)" % title)
		return
	var prev_t := 0.0
	var prev_d := 0.0
	var prev_l := "awal"
	print("  -- Waktu antar pelindung: %s (maks %.1f s; kecepatan 2,7 m/s dan 3,0 m/s)" % [title, SEG_MAX])
	for m in res.marks:
		var dd: float = float(m.d) - prev_d
		var t27 := dd / CASE_WALK
		var t30 := dd / WALK
		var verdict := "OK" if t27 <= SEG_MAX else "MELEBIHI"
		if t27 > SEG_MAX:
			_fails += 1
		print("     %-26s -> %-26s %5.1f m  %.1f s @2.7 | %.1f s @3.0  cadangan %.1f s dari 8 s  [%s]" % [prev_l, m.label, dd, t27, t30, 8.0 - t27, verdict])
		prev_t = float(m.t)
		prev_d = float(m.d)
		prev_l = String(m.label)


func _run() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	var ps := load(Paths.station()) as PackedScene
	_st = ps.instantiate()
	root.add_child(_st)
	_body = CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	_shape = CapsuleShape3D.new()
	_shape.radius = 0.5
	_shape.height = 2.0
	cs.shape = _shape
	_body.add_child(cs)
	root.add_child(_body)
	for i in 10:
		await physics_frame
	_st.set("kondisi", 4)
	await physics_frame
	var r: Dictionary
	var Y := -14.0

	print("== C01: BC -> catwalk -> tangga ==")
	_reset_states()
	await physics_frame
	r = await _walk("BC -> catwalk barat -> cabang utara -> tangga BARAT • POROS -> CP5B",
		[[-27.0, 7.1], [-25.0, 7.1], [-24.4, 7.1], [-24.4, 3.2], [-20.4, 3.2], [-20.4, 5.0], [-20.4, 10.8], [-20.4, 13.4]], -10.0, WALK)
	_expect_y(r, "BARAT • POROS", Y)
	r = await _walk("catwalk barat -> cabang selatan -> tangga TIMUR (kaki)",
		[[-24.4, 7.1], [-24.4, 18.8], [-9.3, 18.8], [-9.3, 16.9], [-9.3, 11.2]], -10.0, WALK)
	_expect_y(r, "TIMUR • PELEPAS", Y)
	r = await _walk("kaki tangga TIMUR -> jalur kering selatan -> poros (CP5B)",
		[[-9.3, 11.2], [-7.4, 11.4], [-7.4, 18.2], [-16.5, 18.2], [-17.4, 16.6], [-18.5, 14.6], [-19.3, 13.1], [-20.4, 13.4]], Y, WALK)
	r = await _walk("poros -> naik tangga BARAT -> catwalk -> BC",
		[[-20.4, 13.4], [-20.4, 10.8], [-20.4, 5.0], [-20.4, 3.2], [-24.4, 3.2], [-24.4, 7.1], [-25.4, 7.1], [-27.0, 7.1]], Y, WALK)
	_expect_y(r, "naik BARAT -> BC", -10.0)
	r = await _walk("lantai -> naik tangga TIMUR -> catwalk selatan",
		[[-9.3, 11.2], [-9.3, 16.9], [-9.3, 18.8]], Y, WALK)
	_expect_y(r, "naik TIMUR", -10.0)
	# di bawah catwalk dapat dilalui; ramp tidak bisa dipanjat dari samping
	r = await _walk("kolong catwalk barat", [[-23.9, 9.5], [-23.9, 12.5], [-23.9, 16.0]], Y, WALK)
	r = await _walk("kolong ramp tangga BARAT ditutup kisi", [[-22.0, 7.0], [-20.4, 7.0]], Y, WALK, true)
	r = await _walk("kolong ramp tangga TIMUR ditutup kisi", [[-7.4, 14.5], [-9.3, 14.5]], Y, WALK, true)

	print("== C01: jalur uap, ceruk dan jalur balik ==")
	r = await _walk("poros -> mulut barat jalur uap -> ceruk 1,2,3 (kisi dilalui)",
		[[-20.4, 13.4], [-19.2, 11.3], [-18.7, 9.2], [-18.7, 7.5, "ceruk 1 (-18.7)"], [-15.1, 7.5, "ceruk 2 (-15.1)"], [-10.6, 7.5, "ceruk 3 (-10.6)"]], Y, CASE_WALK)
	_table("jalur uap C01", r)
	var rr: Dictionary = await _walk("ceruk 2 -> gerbang tertutup dari dalam (terhalang bila belum dibuka)", [[-15.1, 7.5], [-15.1, 5.4]], Y, WALK, true)
	_gate(2, true)
	_gate(3, true)
	r = await _walk("ceruk 2 -> gerbang satu arah dibuka dari dalam -> jalur balik -> mulut barat -> kaki tangga",
		[[-15.1, 7.5], [-15.1, 5.4], [-17.4, 5.2], [-18.7, 6.5], [-19.0, 9.0], [-20.4, 10.8]], Y, WALK)
	r = await _walk("ceruk 3 -> gerbang 3 -> jalur balik", [[-10.6, 7.5], [-10.6, 5.4], [-14.0, 5.2], [-18.0, 5.4]], Y, WALK)
	_gate(2, false)
	_gate(3, false)
	r = await _walk("jalur balik -> lorong uap dari luar ditolak (gerbang menutup)", [[-12.0, 5.2], [-15.1, 5.2], [-15.1, 7.5]], Y, WALK, true)
	r = await _walk("kaki tangga TIMUR tidak bisa memotong ke tuas (tembok belakang)", [[-8.0, 7.5], [-10.0, 7.5]], Y, WALK, true)
	r = await _walk("jalur uap dari sisi selatan ditutup penghalang", [[-14.0, 9.6], [-14.0, 7.5]], Y, WALK, true)
	# keadaan lepas: gerbang terbuka dua arah
	Nm.set_state(_st, "PELEPAS_BAWAH", "lepas")
	await physics_frame
	r = await _walk("lepas: lorong uap dari jalur balik dua arah", [[-18.0, 5.4], [-12.0, 5.4], [-15.1, 5.4], [-15.1, 7.5], [-10.6, 7.5]], Y, WALK)
	_reset_states()

	print("== C01 -> C02 -> C03 ==")
	r = await _walk("C01 -> C02 (segel TERTUTUP)", [[-5.0, 11.0], [-2.0, 11.0], [0.0, 11.0]], Y, WALK, true)
	Nm.set_state(_st, "SEGEL_C02", "terbuka")
	Nm.set_state(_st, "AIR_C01", "3")
	await physics_frame
	r = await _walk("C01 -> C02 -> C03 -> ceruk barat (segel TERBUKA)", [[-5.0, 11.0], [-3.3, 11.0], [-1.5, 11.0, "CP6"], [12.5, 11.0], [13.3, 11.0], [15.6, 11.0, "ceruk barat"]], Y, WALK)
	r = await _walk("C03 ceruk barat -> C02 -> C01 (kembali)", [[15.6, 11.0], [13.3, 11.0], [-1.5, 11.0], [-3.3, 11.0], [-5.0, 11.0]], Y, WALK)
	_reset_states()

	print("== C03: tiga rute ke ceruk timur CP7 (keadaan rel awal) ==")
	Nm.set_state(_st, "SEGEL_C02", "terbuka")
	var center := [[15.6, 11.0, "ceruk barat"], [16.5, 12.5], [16.6, 13.7], [18.4, 13.6], [23.0, 13.1], [24.4, 12.6, "pilar barat rel"], [28.8, 12.6, "pelindung timur rel"], [33.5, 13.0],
		[35.4, 12.9], [35.7, 11.8], [37.0, 11.3], [38.0, 11.0, "CP7 ceruk timur"]]
	r = await _walk("tengah (rel rata)", center, Y, CASE_WALK)
	_table("rute tengah", r)
	var north := [[15.6, 11.0, "ceruk barat"], [16.5, 9.9], [16.5, 7.0], [17.2, 5.6], [19.2, 5.0, "x"], [21.2, 4.6], [21.4, 3.4], [19.1, 3.0, "utara: timur bak"], [21.4, 3.4], [22.2, 3.2], [23.9, 3.0, "utara: pelindung barat"],
		[22.2, 3.4], [22.2, 5.4], [28.0, 5.4, "lewat K-2 utara"], [31.6, 4.8], [31.6, 3.4], [29.7, 3.0, "utara: pelindung timur"], [31.6, 3.4], [31.6, 5.2], [37.0, 5.4], [38.6, 4.6], [38.6, 3.0, "utara: kaki dinding timur"],
		[38.6, 4.6], [37.0, 6.5], [35.6, 8.5], [35.6, 10.3], [36.8, 11.0], [38.0, 11.0, "CP7 ceruk timur"]]
	r = await _walk("utara", north, Y, CASE_WALK)
	_table("rute utara", r)
	var south := [[15.6, 11.0, "ceruk barat"], [16.5, 12.6], [16.6, 14.0], [17.0, 17.4], [18.4, 19.0], [18.5, 20.9, "selatan: palka"], [20.2, 21.0], [22.0, 21.0], [24.0, 21.0, "selatan: belakang peti 2"],
		[25.8, 21.0], [25.9, 18.6], [29.8, 18.8], [29.9, 20.8], [27.9, 21.0, "selatan: setelah peti"], [29.9, 20.8], [29.9, 18.8], [33.8, 18.6], [33.8, 20.8], [36.1, 21.0, "selatan: sisi dalam K-2"],
		[33.8, 20.8], [33.8, 18.0], [33.4, 13.2], [35.4, 12.9], [35.7, 11.8], [37.0, 11.3], [38.0, 11.0, "CP7 ceruk timur"]]
	r = await _walk("selatan", south, Y, CASE_WALK)
	_table("rute selatan", r)
	r = await _walk("ke titik umpan: K-2 utara (26,6/4,4) dan selatan (32/19,6)", [[26.6, 6.0], [26.6, 4.4], [26.6, 6.0], [32.0, 17.0], [32.0, 19.6]], Y, WALK)

	print("== C03: rel MAJU (palang naik 2,5 m): jalur tengah tertutup, dua tepi tetap ==")
	Nm.set_state(_st, "REL_C03", "maju")
	await physics_frame
	r = await _walk("tengah sesudah rel maju terblokir", [[24.4, 11.0], [29.0, 11.0]], Y, WALK, true)
	var rev_n := north.duplicate()
	rev_n.reverse()
	r = await _walk("pulang utara (CP7 -> ceruk barat) setelah rel", rev_n, Y, CASE_WALK)
	var rev_s := south.duplicate()
	rev_s.reverse()
	r = await _walk("pulang selatan (CP7 -> ceruk barat) setelah rel", rev_s, Y, CASE_WALK)
	r = await _walk("tepi utara melintasi garis rel (X 26,6) di Z 5,4", [[22.0, 5.4], [31.0, 5.4]], Y, WALK)
	r = await _walk("tepi selatan melintasi garis rel (X 26,6) di Z 17,2", [[22.0, 17.2], [31.0, 17.2]], Y, WALK)
	r = await _walk("jalur tepi ke palka barat daya (dari CP7)", [[38.0, 11.0], [37.0, 11.3], [35.7, 11.8], [35.4, 12.9], [33.4, 13.2], [33.8, 18.0], [29.9, 18.8], [25.9, 18.6], [25.8, 21.0], [24.0, 21.0], [20.2, 21.0], [18.5, 20.9], [18.6, 21.6]], Y, CASE_WALK)
	_reset_states()

	print("== C03 -> palka -> C04 ==")
	Nm.set_state(_st, "SEGEL_C02", "terbuka")
	r = await _walk("palka TERTUTUP menahan", [[18.6, 20.9], [18.6, 23.4]], Y, WALK, true)
	Nm.set_state(_st, "PALKA_C04", "terbuka")
	await physics_frame
	r = await _walk("palka terbuka -> C04 -> ambang kabin (platform)", [[18.6, 20.9], [18.6, 22.3], [18.0, 23.0], [18.0, 24.0], [18.0, 25.3]], Y, WALK)
	_expect_y(r, "platform ambang", Y + 0.9, 0.25)
	r = await _walk("C04 -> kembali ke C03 (dua arah)", [[18.0, 25.3], [18.0, 24.0], [18.0, 23.0], [18.6, 22.3], [18.6, 20.9]], Y + 0.9, WALK)
	r = await _walk("tidak ada jalan kaki ke laut (gerbang timur)", [[22.0, 31.0], [24.7, 27.6], [26.5, 27.6]], Y, WALK, true)
	r = await _walk("tidak menembus lambung kapal", [[18.0, 25.2], [18.0, 27.6]], Y + 0.9, WALK, true)
	r = await _walk("C05 tertutup bagi pemain", [[35.0, 5.0], [35.0, 0.0]], Y, WALK, true)
	_reset_states()

	print("== Penghantam (kapsul r 0,65 t 2,3): C05 -> hanggar, rel maju ==")
	_set_body(0.65, 2.3)
	Nm.set_state(_st, "PINTU_C05", "terbuka")
	Nm.set_state(_st, "REL_C03", "maju")
	await physics_frame
	r = await _walk("Penghantam C05 -> pita utara -> lingkar barat -> K-2 utara target", [[35.0, -3.2], [35.0, 0.6], [35.0, 3.0], [33.0, 6.0], [27.0, 6.0], [26.6, 4.4]], Y, WALK)
	r = await _walk("Penghantam C05 -> lingkar timur (32/12) -> K-2 selatan target via pita selatan",
		[[35.0, -3.2], [35.0, 3.0], [33.0, 7.5], [32.0, 12.0], [32.0, 16.5], [32.0, 19.6]], Y, WALK)
	r = await _walk("Penghantam lingkar timur -> pita utara -> lingkar barat (21/12) -> pita selatan -> lingkar timur",
		[[32.0, 12.0], [31.0, 6.5], [27.0, 6.0], [22.0, 7.5], [21.0, 12.0], [22.0, 16.5], [27.0, 17.2], [31.0, 17.0], [32.0, 12.0]], Y, WALK)
	r = await _walk("Penghantam lurus dari lingkar barat ke ceruk barat berakhir pada muka penahan miring", [[21.0, 12.0], [15.6, 11.0]], Y, WALK, true)
	r = await _walk("Penghantam lurus dari lingkar timur ke CP7 berakhir pada muka penahan timur", [[32.0, 12.0], [38.0, 11.0]], Y, WALK, true)
	r = await _walk("Penghantam tidak masuk ke C02 (segel tertutup)", [[14.6, 11.0], [10.0, 11.0]], Y, WALK, true)
	_set_body(0.5, 2.0)
	_reset_states()

	print("== Ringkasan: %d kegagalan ==" % _fails)
	quit(1 if _fails > 0 else 0)
