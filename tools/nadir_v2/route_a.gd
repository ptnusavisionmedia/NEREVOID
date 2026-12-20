extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
## Uji jalan fisik Dek A + poros AB (V2.2, M01 §5). Kapsul pemain aktual (r 0,5, tinggi 2,0; jalan 3 m/s, lari 5 m/s;
## sudut lantai maks 46, snap 0,35; gravitasi proyek). Setiap rute dijalankan dengan keadaan MECH tertentu.
##   NV2_WORK=mapa godot --headless --path . --script res://tools/nadir_v2/route_a.gd
## Keluaran: ringkasan Lulus/Gagal per rute; kode keluar 1 bila ada yang gagal. Tidak ada pemeriksaan yang dilonggarkan:
## rute "terblokir" harus benar-benar terblokir dan rute lain harus mencapai titik akhir dengan y yang benar.

const PINTU := [[-27.0, 12.0], [-24.6, 12.0], [-23.7, 12.0]]
# rute A: pos -> A03a -> sekat -> A03 -> kontrol -> A04 -> lorong -> A05b -> AB -> CP2
const MAIN_A := [
	[-27.0, 12.0], [-23.7, 12.0], [-21.5, 12.6], [-19.0, 13.2], [-18.4, 14.75], [-17.1, 14.75], [-12.8, 15.0], [-9.6, 15.0], [-8.7, 15.0],
	[-7.2, 15.0], [-6.2, 14.0], [-4.5, 13.0], [-4.5, 11.7], [-4.5, 10.0], [-3.0, 8.8], [0.0, 8.0], [1.0, 5.5], [3.0, 5.5], [4.1, 5.5],
	[6.0, 5.5], [14.0, 5.5], [22.0, 5.5], [23.4, 6.5], [23.4, 7.3], [23.9, 9.0], [24.6, 11.0], [25.7, 11.0], [26.75, 11.0],
	[26.75, 12.8], [26.75, 14.5], [26.75, 16.0], [27.6, 17.5], [28.85, 16.6], [28.85, 14.5], [28.85, 12.8], [28.0, 11.0], [27.8, 11.0],
]
# rute B: pos -> leher -> A03r -> A03 -> kontrol
const MAIN_B := [
	[-27.0, 12.0], [-23.7, 12.0], [-21.5, 12.6], [-20.6, 13.8], [-20.6, 15.2], [-20.6, 17.3], [-20.6, 19.0], [-20.0, 20.1], [-12.0, 20.1],
	[-9.6, 20.1], [-8.7, 20.1], [-7.2, 20.1], [-6.2, 17.5], [-6.2, 14.0], [-4.5, 13.0], [-4.5, 11.7], [-4.5, 10.0], [-3.0, 8.8], [0.0, 8.0], [1.0, 5.5],
]
const A04_AB := [[1.0, 5.5], [3.0, 5.5], [4.1, 5.5], [6.0, 5.5], [14.0, 5.5], [22.0, 5.5], [23.4, 6.5], [23.4, 7.3], [23.9, 9.0], [24.6, 11.0], [25.7, 11.0], [26.75, 11.0],
	[26.75, 12.8], [26.75, 14.5], [26.75, 16.0], [27.6, 17.5], [28.85, 16.6], [28.85, 14.5], [28.85, 12.8], [28.0, 11.0], [27.8, 11.0]]

var _body: CharacterBody3D
var _st: Node
var _fails := 0
var _gravity := 9.8
var _log: Array = []


func _initialize() -> void:
	_run()


func _mech(id: String, state: String) -> void:
	var m := _st.find_child("MECH_" + id, true, false)
	if m == null:
		print("  GAGAL: MECH_%s tidak ada" % id)
		_fails += 1
		return
	var states: Array = m.get_meta("states")
	if not states.has(state):
		print("  GAGAL: MECH_%s tidak punya keadaan %s" % [id, state])
		_fails += 1
		return
	for s in m.get_children():
		if String(s.name).begins_with("S_"):
			var on: bool = String(s.name) == "S_" + state
			(s as Node3D).visible = on
			for b in s.find_children("*", "CollisionObject3D", true, false):
				(b as CollisionObject3D).collision_layer = 1 if on else 0


func _spawn(x: float, y: float, z: float) -> void:
	_body.velocity = Vector3.ZERO
	_body.global_position = Vector3(x, y + 1.02, z)


## berjalan sepanjang titik; ok bila setiap titik tercapai (jarak < 0,35) dan y akhir sesuai. expect_block: harus terhenti
func _walk(label: String, pts: Array, y0: float, y_end: float, speed := 3.0, expect_block := false, block_near := Vector2(NAN, NAN)) -> bool:
	_spawn(pts[0][0], y0, pts[0][1])
	for i in 40:
		await physics_frame
	var ok := true
	var where := ""
	for k in range(1, pts.size()):
		var tx: float = pts[k][0]
		var tz: float = pts[k][1]
		var t := 0.0
		var stall := 0.0
		var last := Vector2(_body.global_position.x, _body.global_position.z)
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
			t += 1.0 / 60.0
			stall += 1.0 / 60.0
			var cur := Vector2(_body.global_position.x, _body.global_position.z)
			if cur.distance_to(last) > 0.12:
				last = cur
				stall = 0.0
			if stall > 1.5 or t > 30.0:
				ok = false
				where = "wp#%d (%.2f, %.2f), posisi (%.2f, %.2f, %.2f)" % [k, tx, tz, p.x, p.y - 1.02, p.z]
				break
			if _body.global_position.y < y0 - 25.0:
				ok = false
				where = "jatuh dari lantai pada wp#%d" % k
				break
		if not ok:
			break
	var yf := _body.global_position.y - 1.02
	if expect_block:
		var pass_ := not ok
		if pass_ and not is_nan(block_near.x):
			var bp := Vector2(_body.global_position.x, _body.global_position.z)
			if bp.distance_to(block_near) > 2.5:
				pass_ = false
				where += " (terblokir terlalu jauh dari %s)" % str(block_near)
		print("  [%s] %s  %s" % [label, "LULUS (terblokir sesuai harapan)" if pass_ else "GAGAL (seharusnya terblokir)", where])
		_log.append([label, pass_])
		if not pass_:
			_fails += 1
		return pass_
	if ok and absf(yf - y_end) > 0.12:
		ok = false
		where = "y akhir %.3f, diharapkan %.3f" % [yf, y_end]
	print("  [%s] %s  y akhir %.3f  %s" % [label, "LULUS" if ok else "GAGAL", yf, where])
	_log.append([label, ok])
	if not ok:
		_fails += 1
	return ok


func _reverse(a: Array) -> Array:
	var r := a.duplicate()
	r.reverse()
	return r


func _run() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	var ps := load(Paths.station()) as PackedScene
	_st = ps.instantiate()
	root.add_child(_st)
	_body = CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.5
	cap.height = 2.0
	cs.shape = cap
	_body.add_child(cs)
	_body.collision_layer = 8
	_body.collision_mask = 5
	_body.floor_max_angle = deg_to_rad(46.0)
	_body.floor_snap_length = 0.35
	root.add_child(_body)
	for i in 10:
		await physics_frame
	_st.set("kondisi", 1)
	await physics_frame
	print("== Dek A + AB: sekat terbuka, pintu timur terbuka (J03 tercatat) ==")
	_mech("SEKAT_A03A", "terbuka")
	_mech("SEKAT_KONTROL", "terbuka")
	_mech("PINTU_A04_TIMUR", "terbuka")
	await physics_frame
	await _walk("A: CP0 -> CP2 lewat A03a (jalan)", MAIN_A, 0.0, -6.0)
	await _walk("A: CP2 -> CP0 lewat A03a (jalan)", _reverse(MAIN_A), -6.0, 0.0)
	await _walk("A: CP0 -> CP2 lewat A03a (lari)", MAIN_A, 0.0, -6.0, 5.0)
	await _walk("A: CP2 -> CP0 lewat A03a (lari)", _reverse(MAIN_A), -6.0, 0.0, 5.0)
	await _walk("B: CP0 -> A04 lewat leher + A03r", MAIN_B, 0.0, 0.0)
	await _walk("B: A04 -> CP0 lewat A03r + leher (balik)", _reverse(MAIN_B), 0.0, 0.0)
	await _walk("B+: CP1 -> CP2 lewat A05a, A05b, AB", A04_AB, 0.0, -6.0)
	var back: Array = _reverse(A04_AB)
	await _walk("B+: CP2 -> CP1 (naik kedua lintasan)", back, -6.0, 0.0)
	# ceruk A05 terjangkau dan buntu
	await _walk("A05: masuk ceruk (14, 9.4) dari lorong", [[14.0, 5.5], [14.0, 7.3], [14.0, 9.4]], 0.0, 0.0)
	await _walk("A05: keluar ceruk ke lorong", [[14.0, 9.4], [14.0, 7.3], [14.0, 5.5]], 0.0, 0.0)
	await _walk("A03s: mulut kantong di balik pilar", [[-2.5, 14.5], [-1.8, 17.5], [1.5, 17.5], [2.2, 17.5]], 0.0, 0.0)
	await _walk("A03r: berdiri di tombol uji (-18.1, 20.1) dan titik investigasi (-26.6, 20.1)", [[-12.0, 20.1], [-18.1, 20.1], [-26.6, 20.1]], 0.0, 0.0)
	print("== Dek A: sekat A03a TERTUTUP ==")
	_mech("SEKAT_A03A", "tertutup")
	await physics_frame
	await _walk("A03a -> A03 harus terblokir", [[-12.8, 15.0], [-9.6, 15.0], [-7.2, 15.0]], 0.0, 0.0, 3.0, true, Vector2(-9.6, 15.0))
	await _walk("A03 -> A03a harus terblokir", [[-7.2, 15.0], [-9.6, 15.0], [-12.8, 15.0]], 0.0, 0.0, 3.0, true, Vector2(-7.0, 15.0))
	await _walk("B: CP0 -> A04 lewat A03r (sekat A03a tertutup)", MAIN_B, 0.0, 0.0)
	await _walk("B: A04 -> CP0 lewat A03r (sekat A03a tertutup) = kembali ke dok", _reverse(MAIN_B), 0.0, 0.0)
	_mech("SEKAT_A03A", "terbuka")
	print("== Sekat kontrol TERTUTUP ==")
	_mech("SEKAT_KONTROL", "tertutup")
	await physics_frame
	await _walk("A03 -> A04 harus terblokir", [[-4.5, 13.5], [-4.5, 12.0], [-4.5, 10.0]], 0.0, 0.0, 3.0, true, Vector2(-4.5, 12.8))
	await _walk("A04 -> A03 harus terblokir", [[-4.5, 9.0], [-4.5, 11.0], [-4.5, 13.0]], 0.0, 0.0, 3.0, true, Vector2(-4.5, 10.0))
	_mech("SEKAT_KONTROL", "terbuka")
	print("== Pintu timur A04 TERKUNCI (sebelum J03) ==")
	_mech("PINTU_A04_TIMUR", "terkunci")
	await physics_frame
	await _walk("A04 -> A05a harus terblokir", [[1.0, 5.5], [3.0, 5.5], [5.0, 5.5]], 0.0, 0.0, 3.0, true, Vector2(3.0, 5.5))
	await _walk("A05a -> A04 harus terblokir", [[6.0, 5.5], [4.1, 5.5], [2.0, 5.5]], 0.0, 0.0, 3.0, true, Vector2(4.9, 5.5))
	_mech("PINTU_A04_TIMUR", "terbuka")
	print("== Kisi relung A03r ==")
	_mech("KISI_A03R", "tertutup")
	await physics_frame
	await _walk("relung Perayap tertutup: tidak dapat dimasuki", [[-24.0, 20.1], [-26.6, 19.4], [-28.4, 19.2]], 0.0, 0.0, 3.0, true, Vector2(-27.0, 19.4))
	await _walk("bilik pemukul K-2 tidak dapat dimasuki", [[-24.0, 20.0], [-26.6, 20.0], [-28.4, 20.0]], 0.0, 0.0, 3.0, true, Vector2(-27.2, 20.0))
	print("== Ringkasan: %d kegagalan dari %d rute ==" % [_fails, _log.size()])
	quit(1 if _fails > 0 else 0)
