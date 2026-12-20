extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
const Nm = preload("res://tools/nadir_v2/nv2_mech.gd")
## Uji FISIK GABUNGAN (INT-PETA) pada stasiun_nadir.tscn utuh: kapsul pemain aktual (r 0,5, t 2,0; jalan 3,0 m/s, jalan membawa koper
## 2,7 m/s) berjalan berurutan CP0 > CP1 > CP2 > CP3 > CP4 > CP5 > CP5B > CP6 > CP7 > C04/CP8 dan kembali (dan rute yang boleh dikunjungi
## ulang), dengan keadaan MECH yang benar tiap tahap (diatur seperti runtime: satu S_* tampak, kolisi lain mati). Bukti negatif:
## A00, B06 dan C05 tidak bisa dimasuki pemain; tahap sebelum syarat (pintu tertutup) menahan.
##   godot --headless --path . --script res://tools/nadir_v2/route_all.gd        (NV2_WORK=<nama> untuk build pribadi)
## Simulasi dipercepat 4x (240 langkah fisika/dtk nyata, tiap langkah 1/60 dtk permainan): hasil identik dengan 60 Hz.
## Kode keluar 1 bila ada GAGAL.

const WALK := 3.0
const CASE_WALK := 2.7

# ---- tahap A: CP0 -> CP1 -> CP2 (waypoint [x, z])
const A_CP0_CP1 := [[-27.0, 12.0], [-23.7, 12.0], [-21.5, 12.6], [-19.0, 13.2], [-18.4, 14.75], [-17.1, 14.75], [-12.8, 15.0], [-9.6, 15.0], [-8.7, 15.0],
	[-7.2, 15.0], [-6.2, 14.0], [-4.5, 13.0], [-4.5, 11.7], [-4.5, 10.0], [-3.0, 8.8], [0.0, 8.0], [1.0, 5.5]]
const A_CP0_CP1_R := [[-27.0, 12.0], [-23.7, 12.0], [-21.5, 12.6], [-20.6, 13.8], [-20.6, 15.2], [-20.6, 17.3], [-20.6, 19.0], [-20.0, 20.1], [-12.0, 20.1],
	[-9.6, 20.1], [-8.7, 20.1], [-7.2, 20.1], [-6.2, 17.5], [-6.2, 14.0], [-4.5, 13.0], [-4.5, 11.7], [-4.5, 10.0], [-3.0, 8.8], [0.0, 8.0], [1.0, 5.5]]
const A_CP1_CP2 := [[1.0, 5.5], [3.0, 5.5], [4.1, 5.5], [6.0, 5.5], [14.0, 5.5], [22.0, 5.5], [23.4, 6.5], [23.4, 7.3], [23.9, 9.0], [24.6, 11.0], [25.7, 11.0], [26.75, 11.0],
	[26.75, 12.8], [26.75, 14.5], [26.75, 16.0], [27.6, 17.5], [28.85, 16.6], [28.85, 14.5], [28.85, 12.8], [28.0, 11.0], [27.8, 11.0]]
# ---- tahap B
const B_KISI := [[27.8, 11.0], [25.7, 11.0], [24.0, 11.2], [21.0, 11.2], [17.0, 11.3], [12.5, 11.5], [11.0, 12.3], [9.1, 12.3], [8.2, 12.3],
	[5.5, 12.4], [3.0, 12.5], [2.2, 12.5], [1.8, 13.4], [1.5, 14.0], [0.5, 14.0], [-1.0, 14.0], [-2.5, 14.0]]
const B_KARET := [[27.8, 11.0], [25.7, 11.0], [24.0, 11.4], [23.5, 14.5], [21.5, 17.2], [20.5, 17.2], [18.4, 17.2], [14.0, 17.3], [11.2, 16.5],
	[10.4, 15.7], [9.1, 15.7], [8.2, 15.7], [6.0, 15.7], [3.6, 15.7], [2.0, 14.6], [1.5, 14.0], [0.5, 14.0], [-1.0, 14.0], [-2.5, 14.0]]
const B_LAB_UTARA := [[-2.5, 14.0], [-3.5, 12.4], [-4.4, 12.4], [-5.5, 12.7], [-6.5, 13.0], [-8.0, 11.0], [-10.0, 10.4], [-11.0, 10.8], [-14.0, 10.3],
	[-16.5, 9.0], [-17.8, 7.5], [-17.8, 6.4], [-17.8, 5.7], [-17.8, 4.5], [-17.8, 2.8]]
const B_GUDANG_BC := [[-17.8, 2.8], [-19.5, 2.4], [-21.0, 2.8], [-22.1, 2.8], [-23.2, 2.6], [-26.2, 2.4], [-27.3, 3.0], [-28.0, 4.6], [-28.0, 5.7], [-28.0, 7.2]]
const BC_BAWAH := [[-28.0, 7.2], [-29.05, 8.6], [-29.05, 10.6], [-28.0, 12.6], [-26.95, 10.5], [-26.95, 8.6], [-27.5, 7.1], [-25.9, 7.1], [-24.6, 7.1]]
# ---- tahap C
const C_POROS := [[-24.6, 7.1], [-24.4, 7.1], [-24.4, 3.2], [-20.4, 3.2], [-20.4, 5.0], [-20.4, 10.8], [-20.4, 13.4]]
const C_POROS_C02 := [[-20.4, 13.4], [-19.3, 13.1], [-18.5, 14.6], [-17.4, 16.6], [-16.5, 18.2], [-7.4, 18.2], [-7.4, 11.4], [-5.0, 11.0], [-3.3, 11.0], [-1.5, 11.0]]
const C_C02_C03 := [[-1.5, 11.0], [12.5, 11.0], [13.3, 11.0], [15.6, 11.0, "ceruk barat"]]
const C_TENGAH := [[15.6, 11.0, "ceruk barat"], [16.5, 12.5], [16.6, 13.7], [18.4, 13.6], [23.0, 13.1], [24.4, 12.6, "pilar barat rel"], [28.8, 12.6, "pelindung timur rel"], [33.5, 13.0],
	[35.4, 12.9], [35.7, 11.8], [37.0, 11.3], [38.0, 11.0, "CP7 ceruk timur"]]
const C_UTARA := [[15.6, 11.0, "ceruk barat"], [16.5, 9.9], [16.5, 7.0], [17.2, 5.6], [19.2, 5.0], [21.2, 4.6], [21.4, 3.4], [19.1, 3.0, "utara: timur bak"], [21.4, 3.4], [22.2, 3.2], [23.9, 3.0, "utara: pelindung barat"],
	[22.2, 3.4], [22.2, 5.4], [28.0, 5.4, "lewat K-2 utara"], [31.6, 4.8], [31.6, 3.4], [29.7, 3.0, "utara: pelindung timur"], [31.6, 3.4], [31.6, 5.2], [37.0, 5.4], [38.6, 4.6], [38.6, 3.0, "utara: kaki dinding timur"],
	[38.6, 4.6], [37.0, 6.5], [35.6, 8.5], [35.6, 10.3], [36.8, 11.0], [38.0, 11.0, "CP7 ceruk timur"]]
const C_SELATAN := [[15.6, 11.0, "ceruk barat"], [16.5, 12.6], [16.6, 14.0], [17.0, 17.4], [18.4, 19.0], [18.5, 20.9, "selatan: palka"], [20.2, 21.0], [22.0, 21.0], [24.0, 21.0, "selatan: belakang peti 2"],
	[25.8, 21.0], [25.9, 18.6], [29.8, 18.8], [29.9, 20.8], [27.9, 21.0, "selatan: setelah peti"], [29.9, 20.8], [29.9, 18.8], [33.8, 18.6], [33.8, 20.8], [36.1, 21.0, "selatan: sisi dalam K-2"],
	[33.8, 20.8], [33.8, 18.0], [33.4, 13.2], [35.4, 12.9], [35.7, 11.8], [37.0, 11.3], [38.0, 11.0, "CP7 ceruk timur"]]
const C_TEPI_PALKA := [[38.0, 11.0], [37.0, 11.3], [35.7, 11.8], [35.4, 12.9], [33.4, 13.2], [33.8, 18.0], [29.9, 18.8], [25.9, 18.6], [25.8, 21.0], [24.0, 21.0], [20.2, 21.0], [18.5, 20.9], [18.6, 21.6]]
const C_PALKA_AMBANG := [[18.6, 20.9], [18.6, 22.3], [18.0, 23.0], [18.0, 24.0], [18.0, 25.3]]
const SEG_MAX := 6.0

var _body: CharacterBody3D
var _shape: CapsuleShape3D
var _st: Node
var _fails := 0
var _lulus := 0
var _gravity := 9.8
var _tabel: Array = []


func _initialize() -> void:
	_run()


func _rev(a: Array) -> Array:
	var r := a.duplicate()
	r.reverse()
	return r


func _cat(parts: Array) -> Array:
	var out: Array = []
	for p in parts:
		for w in p:
			if out.is_empty() or (out[-1][0] != w[0] or out[-1][1] != w[1]):
				out.append(w)
	return out


func _atur(id: String, st: String) -> void:
	if not Nm.set_state(_st, id, st):
		_fails += 1
		print("  !! MECH %s/%s tidak ada" % [id, st])


func _bawaan() -> void:
	var d := {"SEKAT_A03A": "terbuka", "SEKAT_KONTROL": "terbuka", "PINTU_A04_TIMUR": "terkunci", "PINTU_LAB": "tertutup", "PINTU_B04": "tertutup",
		"PINTU_GUDANG": "tertutup", "PINTU_BC": "tertutup", "SEGEL_C02": "tertutup", "AIR_C01": "0", "REL_C03": "awal", "PALKA_C04": "tertutup",
		"PINTU_C05": "tertutup", "UAP_C01": "on", "KAIT_PETI2": "macet", "SEKAT_LAB": "A"}
	for k in d:
		_atur(k, d[k])


func _spawn(x: float, y: float, z: float) -> void:
	_body.velocity = Vector3.ZERO
	_body.global_position = Vector3(x, y + _shape.height / 2.0 + 0.1, z)


func _kaki_y() -> float:
	return _body.global_position.y - _shape.height / 2.0


## berjalan lewat waypoint; kembali {ok, t, marks}. y_akhir NAN = tidak diperiksa.
func _walk(label: String, pts: Array, y0: float, y_end: float, speed := WALK, expect_block := false, tabel := false) -> Dictionary:
	_spawn(pts[0][0], y0, pts[0][1])
	for i in 30:
		await physics_frame
	var ok := true
	var t_total := 0.0
	var where := ""
	var marks: Array = []
	if pts[0].size() > 2:
		marks.append([String(pts[0][2]), 0.0])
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
			if d.length() < 0.3:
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
			if cur.distance_to(last) > 0.12:
				last = cur
				stall = 0.0
			if stall > 1.5 or tseg > 40.0:
				ok = false
				where = "wp#%d (%.2f, %.2f) posisi (%.2f, %.2f, %.2f)" % [k, tx, tz, p.x, _kaki_y(), p.z]
				break
			if _body.global_position.y < y0 - 30.0:
				ok = false
				where = "jatuh pada wp#%d" % k
				break
		if not ok:
			break
		if pts[k].size() > 2:
			marks.append([String(pts[k][2]), t_total])
	var yf := _kaki_y()
	if expect_block:
		var pass_ := not ok
		print("  [%s] %s  %s" % [label, "LULUS (terblokir sesuai harapan)" if pass_ else "GAGAL (seharusnya terblokir; y=%.2f)" % yf, where])
		_catat(pass_)
		return {"ok": pass_, "t": t_total, "marks": marks}
	if ok and not is_nan(y_end) and absf(yf - y_end) > 0.15:
		ok = false
		where = "y akhir %.3f, diharapkan %.3f" % [yf, y_end]
	var ex := ""
	if tabel and ok and marks.size() > 1:
		var worst := 0.0
		for i in range(1, marks.size()):
			worst = maxf(worst, float(marks[i][1]) - float(marks[i - 1][1]))
		ex = "  antar-pelindung maks %.1f s (batas %.1f)" % [worst, SEG_MAX]
		if worst > SEG_MAX:
			ok = false
		_tabel.append([label, worst, speed])
	print("  [%s] %s  y akhir %.2f  %.1f s @%.1f m/s %s %s" % [label, "LULUS" if ok else "GAGAL", yf, t_total, speed, ex, where])
	_catat(ok)
	return {"ok": ok, "t": t_total, "marks": marks}


func _catat(ok: bool) -> void:
	if ok:
		_lulus += 1
	else:
		_fails += 1


## titik harus bebas: kapsul pemain pada (x,y,z) tidak berpotongan dengan kolisi dan lantai ada <= 6 cm
func _titik_bebas(label: String, p: Vector3) -> void:
	var sp := (_st as Node3D).get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.5
	cap.height = 2.0
	q.shape = cap
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 1.06, 0))
	q.collision_mask = 1
	var hit := sp.intersect_shape(q, 4)
	var rq := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.5, 0), p + Vector3(0, -0.5, 0), 1)
	var fl := sp.intersect_ray(rq)
	var ok := hit.is_empty() and not fl.is_empty() and absf((fl.position as Vector3).y - p.y) < 0.06
	print("  [%s] %s" % [label, "LULUS" if ok else "GAGAL (bentur=%d lantai=%s)" % [hit.size(), str(fl.get("position", "-"))]])
	_catat(ok)


func _run() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	Engine.physics_ticks_per_second = 240
	Engine.time_scale = 4.0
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
	for i in 12:
		await physics_frame
	var t0 := Time.get_ticks_msec()
	_st.set("kondisi", 4)
	_bawaan()
	await physics_frame
	var r: Dictionary

	print("== TAHAP 0: CP0 > CP1 (A: dok, pos, A03a sekat terbuka, simpang, kontrol) ==")
	_st.set("kondisi", 0)
	await physics_frame
	r = await _walk("CP0 > CP1 lewat A03a", A_CP0_CP1, 0.0, 0.0)
	r = await _walk("CP0 > CP1 lewat A03r (jalur servis)", A_CP0_CP1_R, 0.0, 0.0)
	r = await _walk("CP1 > CP0 lewat A03r (kembali ke dok)", _rev(A_CP0_CP1_R), 0.0, 0.0)
	r = await _walk("CP1 > CP0 lewat A03a (kembali)", _rev(A_CP0_CP1), 0.0, 0.0)
	_atur("SEKAT_A03A", "tertutup")
	await physics_frame
	r = await _walk("sekat A03a TERTUTUP menahan jalur langsung", [[-12.8, 15.0], [-7.2, 15.0]], 0.0, 0.0, WALK, true)
	r = await _walk("sekat A03a tertutup: jalur servis A03r tetap bisa (CP0 > CP1)", A_CP0_CP1_R, 0.0, 0.0)
	_atur("SEKAT_A03A", "terbuka")
	print("== TAHAP 1: CP1 > CP2 (A04 > A05a > A05b > AB) ==")
	_st.set("kondisi", 1)
	await physics_frame
	r = await _walk("pintu A04 timur TERKUNCI menahan", [[1.0, 5.5], [8.0, 5.5]], 0.0, 0.0, WALK, true)
	_atur("PINTU_A04_TIMUR", "terbuka")
	await physics_frame
	r = await _walk("CP1 > CP2 (tangga AB turun)", A_CP1_CP2, 0.0, -6.0)
	r = await _walk("CP2 > CP1 (tangga AB naik)", _rev(A_CP1_CP2), -6.0, 0.0)
	r = await _walk("CP0 > CP2 sambung (A lengkap)", _cat([A_CP0_CP1, A_CP1_CP2]), 0.0, -6.0)
	print("== TAHAP 2: CP2 > CP3 (B01 > B02 > galeri B03); kedua rute B01 ==")
	_st.set("kondisi", 2)
	_atur("PINTU_LAB", "tertutup")
	await physics_frame
	r = await _walk("pintu lab TERTUTUP menahan di B02", [[2.0, 14.0], [-1.0, 14.0]], -6.0, -6.0, WALK, true)
	_atur("PINTU_LAB", "terbuka")
	await physics_frame
	r = await _walk("CP2 > CP3 rute KISI", B_KISI, -6.0, -6.0)
	r = await _walk("CP2 > CP3 rute KARET", B_KARET, -6.0, -6.0)
	r = await _walk("CP3 > CP2 rute KISI (kembali)", _rev(B_KISI), -6.0, -6.0)
	r = await _walk("CP3 > CP2 rute KARET (kembali)", _rev(B_KARET), -6.0, -6.0)
	print("== TAHAP 3: CP3 > CP4 (lab > arsip), balik ==")
	_st.set("kondisi", 3)
	_atur("PINTU_B04", "tertutup")
	await physics_frame
	r = await _walk("pintu arsip TERTUTUP menahan", [[-17.8, 8.0], [-17.8, 4.5]], -6.0, -6.0, WALK, true)
	_atur("PINTU_B04", "terbuka")
	await physics_frame
	r = await _walk("CP3 > CP4", B_LAB_UTARA, -6.0, -6.0)
	r = await _walk("CP4 > CP3 (B04 > B03)", _rev(B_LAB_UTARA), -6.0, -6.0)
	print("== TAHAP 4: CP4 > CP5 (gudang > BC) ==")
	_atur("PINTU_GUDANG", "tertutup")
	await physics_frame
	r = await _walk("pintu gudang TERTUTUP menahan", [[-19.5, 2.8], [-24.0, 2.8]], -6.0, -6.0, WALK, true)
	_atur("PINTU_GUDANG", "terbuka")
	_atur("PINTU_BC", "tertutup")
	await physics_frame
	r = await _walk("pintu BC TERTUTUP menahan", [[-28.0, 3.0], [-28.0, 7.0]], -6.0, -6.0, WALK, true)
	_atur("PINTU_BC", "terbuka")
	await physics_frame
	r = await _walk("CP4 > CP5", B_GUDANG_BC, -6.0, -6.0)
	r = await _walk("CP5 > CP4", _rev(B_GUDANG_BC), -6.0, -6.0)
	print("== TAHAP 5: CP5 > catwalk C01 > CP5B (BC turun, tangga barat) ==")
	_st.set("kondisi", 4)
	await physics_frame
	r = await _walk("CP5 > catwalk C01 (BC turun)", BC_BAWAH, -6.0, -10.0)
	r = await _walk("catwalk C01 > CP5B", C_POROS, -10.0, -14.0)
	r = await _walk("CP5B > catwalk > BC > CP5 (naik)", _cat([_rev(C_POROS), _rev(BC_BAWAH)]), -14.0, -6.0)
	print("== TAHAP 6: CP5B > CP6 > CP7 (C02 segel, hanggar rel awal) ==")
	_atur("SEGEL_C02", "tertutup")
	await physics_frame
	r = await _walk("segel C02 TERTUTUP menahan", [[-5.0, 11.0], [-2.0, 11.0], [0.0, 11.0]], -14.0, -14.0, WALK, true)
	_atur("SEGEL_C02", "terbuka")
	_atur("AIR_C01", "3")
	await physics_frame
	r = await _walk("CP5B > CP6 > ceruk barat C03", _cat([C_POROS_C02, C_C02_C03]), -14.0, -14.0)
	r = await _walk("ceruk barat > CP6 > C01 (kembali)", _rev(_cat([C_POROS_C02, C_C02_C03])), -14.0, -14.0)
	r = await _walk("C03 tengah: ceruk barat > CP7", C_TENGAH, -14.0, -14.0, CASE_WALK, false, true)
	r = await _walk("C03 utara: ceruk barat > CP7", C_UTARA, -14.0, -14.0, CASE_WALK, false, true)
	r = await _walk("C03 selatan: ceruk barat > CP7", C_SELATAN, -14.0, -14.0, CASE_WALK, false, true)
	r = await _walk("rel AWAL: CP7 > palka barat daya lewat jalur tepi", C_TEPI_PALKA, -14.0, -14.0, CASE_WALK)
	print("== TAHAP 7: rel MAJU; kembali lewat kedua tepi; jalur tepi ke palka ==")
	_atur("REL_C03", "maju")
	await physics_frame
	r = await _walk("rel maju: tengah terblokir", [[24.4, 11.0], [29.0, 11.0]], -14.0, -14.0, WALK, true)
	r = await _walk("rel maju: CP7 > ceruk barat lewat tepi utara", _rev(C_UTARA), -14.0, -14.0, CASE_WALK, false)
	r = await _walk("rel maju: CP7 > ceruk barat lewat tepi selatan", _rev(C_SELATAN), -14.0, -14.0, CASE_WALK, false)
	r = await _walk("rel maju: CP7 > palka barat daya lewat jalur tepi", C_TEPI_PALKA, -14.0, -14.0, CASE_WALK)
	_atur("PALKA_C04", "tertutup")
	await physics_frame
	r = await _walk("palka TERTUTUP menahan", [[18.6, 20.9], [18.6, 23.4]], -14.0, -14.0, WALK, true)
	_atur("PALKA_C04", "terbuka")
	await physics_frame
	r = await _walk("palka terbuka > C04 > ambang kabin (CP8 lewat perpindahan runtime)", C_PALKA_AMBANG, -14.0, -13.1, WALK)
	r = await _walk("ambang kabin > palka > C03 (kembali)", _rev(C_PALKA_AMBANG), -13.1, -14.0, WALK)
	_titik_bebas("CP8 (kabin lokal) bebas kapsul", (_st.find_child("CP8", true, false) as Node3D).global_position)
	print("== BUKTI NEGATIF: A00, B06, C05 tidak bisa dimasuki pemain ==")
	_bawaan()
	await physics_frame
	r = await _walk("A00: dari dok ke arah visor (dinding kedap)", [[-32.0, 12.0], [-38.0, 12.0]], 0.0, 0.0, WALK, true)
	r = await _walk("A00: dari sisi utara visor", [[-32.0, 10.6], [-37.0, 10.6]], 0.0, 0.0, WALK, true)
	r = await _walk("A00: dari sisi selatan visor", [[-32.0, 13.4], [-37.0, 13.4]], 0.0, 0.0, WALK, true)
	_atur("PINTU_LAB", "terbuka")
	await physics_frame
	r = await _walk("B06: dari B03 lewat kaca (J08)", [[-20.3, 18.0], [-26.0, 18.0]], -6.0, -6.0, WALK, true)
	r = await _walk("B06: dari B03 celah selatan", [[-20.3, 16.6], [-26.0, 16.6]], -6.0, -6.0, WALK, true)
	r = await _walk("B06: dari B03 celah utara", [[-20.3, 19.4], [-26.0, 19.4]], -6.0, -6.0, WALK, true)
	r = await _walk("C05: pintu berat tertutup bagi pemain", [[35.0, 5.0], [35.0, 0.0]], -14.0, -14.0, WALK, true)
	_atur("PINTU_C05", "melengkung")
	await physics_frame
	r = await _walk("C05: pintu 'melengkung' (jalur makhluk) tetap menahan pemain", [[35.0, 5.0], [35.0, 0.0]], -14.0, -14.0, WALK, true)
	_bawaan()
	print("== sambungan antar-dek (uji kapsul pada tiap bukaan, dua arah) ==")
	_atur("PINTU_LAB", "terbuka")
	_atur("PINTU_B04", "terbuka")
	_atur("PINTU_GUDANG", "terbuka")
	_atur("PINTU_BC", "terbuka")
	_atur("PINTU_A04_TIMUR", "terbuka")
	await physics_frame
	r = await _walk("B01 timur (X 25,4) <-> AB: kapsul lewat sisi utara dan selatan bukaan bersama Z 10,1..11,9 (jarak jamb 0,52 m)", [[23.5, 10.62], [26.5, 10.62], [26.5, 11.38], [23.5, 11.38]], -6.0, -6.0)
	r = await _walk("B01 timur: bukaan sempit bukan di luar Z 10,1..11,9", [[23.5, 9.4], [26.5, 9.4]], -6.0, -6.0, WALK, true)
	r = await _walk("BC <-> C01 ambang catwalk Z 7,2 (dua arah)", [[-27.0, 7.1], [-25.0, 7.1], [-27.0, 7.1]], -10.0, -10.0)
	print("== RINGKASAN route_all: LULUS=%d GAGAL=%d (%.0f dtk nyata) ==" % [_lulus, _fails, (Time.get_ticks_msec() - t0) / 1000.0])
	if not _tabel.is_empty():
		print("   waktu antar-pelindung terburuk per rute C03:")
		for t in _tabel:
			print("     %s: %.1f s @%.1f m/s (batas %.1f)" % [t[0], t[1], t[2], SEG_MAX])
	Engine.time_scale = 1.0
	quit(1 if _fails > 0 else 0)
