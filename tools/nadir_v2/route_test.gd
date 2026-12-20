extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
## Uji rute Stasiun Nadir memakai badan fisik setara pemain (kapsul r=0,5 t=2, 5 m/s, gravitasi proyek).
##   godot --headless --path . --script res://tools/nadir_v2/route_test.gd
## Setiap waypoint [x, z]; y dibaca dari lantai. Gagal bila tidak maju >0,15 m dalam 2 detik.

const MAIN := [
	[-27.0, 12.0], [-23.1, 12.0], [-21.8, 9.8], [-19.0, 10.0], [-18.4, 13.5], [-17.1, 14.75], [-12.8, 15.0], [-8.7, 15.0],
	[-7.0, 14.8], [-4.3, 13.5], [-4.3, 11.7], [-4.3, 9.0], [-0.5, 8.5], [2.5, 6.0], [4.1, 5.5], [10.0, 5.5], [22.9, 5.5],
	[23.4, 6.8], [23.9, 9.0], [24.5, 11.2], [25.7, 11.2], [27.2, 11.1],                      # tangga AB (atas)
	[26.75, 12.6], [26.75, 16.0], [27.8, 17.5], [28.85, 16.2], [28.85, 12.6], [28.0, 11.2],
	[25.7, 11.2], [24.0, 11.2], [17.4, 12.2], [10.5, 13.6], [9.1, 14.0],                       # bengkel
	[8.2, 14.0], [7.6, 12.5], [4.5, 12.5], [1.5, 12.5], [1.5, 14.0], [0.5, 14.0],              # B02 jalur kisi
	[-1.0, 14.0], [-4.0, 14.5], [-5.8, 14.6], [-8.0, 14.6], [-13.0, 14.5], [-16.5, 14.5],      # lab, garis lari
	[-18.5, 11.5], [-17.8, 7.6], [-17.8, 5.7], [-17.0, 4.0], [-17.0, -0.6], [-19.5, 0.2],     # arsip, brankas
	[-22.1, 0.2], [-23.5, 0.2], [-27.0, 1.5], [-28.0, 4.5], [-28.0, 5.7], [-28.0, 7.1],         # gudang, tangga BC
	[-29.05, 8.6], [-29.05, 10.6], [-28.0, 12.8], [-26.95, 10.5], [-26.95, 8.6], [-27.5, 7.1],
	[-25.9, 7.1], [-24.6, 7.1], [-24.6, 3.0], [-20.0, 3.0], [-12.0, 3.0], [-11.4, 2.75],       # catwalk pompa
	[-8.5, 2.75], [-6.2, 2.75], [-4.9, 2.75], [-4.9, 4.5], [-6.0, 9.0], [-4.5, 11.0], [-3.3, 11.0],
	[0.0, 11.0], [12.5, 11.0], [13.3, 11.0], [15.5, 11.0], [24.0, 11.0], [29.3, 12.0],         # drainase, hanggar, palka
	[30.2, 12.0], [30.4, 9.0], [35.0, 9.0],
]

const ALT_B02_RUBBER := [[9.1, 14.0], [8.2, 14.0], [7.6, 15.8], [4.5, 15.9], [1.5, 15.8], [1.5, 14.0], [0.5, 14.0], [-1.0, 14.0]]
const ALT_LAB_NORTH := [[-5.8, 14.6], [-9.0, 9.0], [-12.0, 8.0], [-16.5, 8.0], [-17.8, 7.6], [-17.8, 5.7], [-17.8, 4.0]]
const ALT_PUMP_SOUTH := [[-24.6, 7.1], [-24.6, 19.0], [-20.0, 19.0], [-12.0, 19.0], [-11.4, 19.25], [-8.5, 19.25], [-6.2, 19.25], [-5.0, 17.0], [-5.0, 11.0], [-3.3, 11.0]]
const ALT_HANGAR_NORTH := [[13.3, 11.0], [15.6, 8.5], [15.4, 6.0], [15.4, 3.3], [18.0, 3.2], [27.4, 3.4], [27.4, 8.0], [28.5, 10.5], [29.3, 12.0], [30.4, 9.0]]
const REV_PUMP := [[-4.9, 8.0], [-4.9, 4.5], [-4.9, 2.75], [-6.2, 2.75], [-8.5, 2.75], [-11.4, 2.75], [-12.5, 3.0], [-20.0, 3.0], [-24.6, 3.0], [-24.6, 7.1]]
const ALT_HANGAR_SOUTH := [[13.3, 11.0], [15.0, 14.5], [15.0, 20.7], [18.0, 20.7], [27.4, 20.5], [27.4, 15.5], [28.5, 13.5], [29.3, 12.0], [30.4, 15.0]]

var _body: CharacterBody3D
var _st: Node
var _fails := 0
var _gravity := 9.8


func _initialize() -> void:
	_run()


func _spawn(x: float, y: float, z: float) -> void:
	_body.velocity = Vector3.ZERO
	_body.global_position = Vector3(x, y + 1.15, z)


func _walk(name: String, pts: Array, y0: float, expect_block := false) -> bool:
	_spawn(pts[0][0], y0, pts[0][1])
	for i in 30:
		await physics_frame
	var ok := true
	var last_y := y0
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
			if d.length() < 0.35:
				break
			d = d.normalized()
			_body.velocity.x = d.x * 5.0
			_body.velocity.z = d.z * 5.0
			if not _body.is_on_floor():
				_body.velocity.y -= _gravity * (1.0 / 60.0)
			_body.move_and_slide()
			t += 1.0 / 60.0
			stall += 1.0 / 60.0
			var cur := Vector2(_body.global_position.x, _body.global_position.z)
			if cur.distance_to(last) > 0.15:
				last = cur
				stall = 0.0
			if stall > 2.0 or t > 25.0:
				ok = false
				break
			if _body.global_position.y < y0 - 25.0:
				ok = false
				break
		if not ok:
			var p2 := _body.global_position
			if expect_block:
				print("  [%s] diblokir di (%.1f, %.1f, %.1f) saat menuju (%.1f, %.1f)  [sesuai harapan]" % [name, p2.x, p2.y, p2.z, tx, tz])
				return true
			print("  [%s] GAGAL menuju wp#%d (%.2f, %.2f); posisi (%.2f, %.2f, %.2f)" % [name, k, tx, tz, p2.x, p2.y, p2.z])
			_fails += 1
			return false
		last_y = _body.global_position.y - 1.15
	if expect_block:
		print("  [%s] GAGAL: seharusnya terblokir tetapi sampai (y=%.2f)" % [name, last_y])
		_fails += 1
		return false
	print("  [%s] LULUS, y akhir %.2f (%d waypoint)" % [name, last_y, pts.size()])
	return true


func _run() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	var ps := load(Paths.station()) as PackedScene
	_st = ps.instantiate()
	root.add_child(_st)
	_body = CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = CapsuleShape3D.new()
	_body.add_child(cs)
	root.add_child(_body)
	for i in 10:
		await physics_frame
	print("== Kondisi 4: Inspeksi penuh ==")
	_st.set("kondisi", 4)
	await physics_frame
	await _walk("rute utama dok -> palka", MAIN, 0.0)
	var rev := MAIN.duplicate()
	rev.reverse()
	await _walk("rute balik palka -> dok", rev, -14.0)
	await _walk("B02 jalur karet", ALT_B02_RUBBER, -6.0)
	await _walk("lab: jalur utara pulau alat", ALT_LAB_NORTH, -6.0)
	await _walk("pompa: tangga selatan", ALT_PUMP_SOUTH, -10.0)
	await _walk("pompa: naik dari lantai ke catwalk (tangga utara)", REV_PUMP, -14.0)
	await _walk("hanggar: rute pinggir utara", ALT_HANGAR_NORTH, -14.0)
	await _walk("hanggar: rute pinggir selatan", ALT_HANGAR_SOUTH, -14.0)
	print("== Kondisi 0: Kedatangan (lab terkunci) ==")
	_st.set("kondisi", 0)
	await physics_frame
	await _walk("B02 -> lab", [[2.0, 14.0], [-1.0, 14.0]], -6.0, true)
	await _walk("C01 -> C02", [[-5.0, 11.0], [0.0, 11.0]], -14.0, true)
	await _walk("dok -> kontrol tetap terbuka", MAIN.slice(0, 22), 0.0)
	print("== Kondisi 1: Setelah serangan ==")
	_st.set("kondisi", 1)
	await physics_frame
	await _walk("B02 -> lab", [[2.0, 14.0], [-1.0, 14.0]], -6.0, true)
	print("== Kondisi 2: Daya pulih (lab terbuka, gudang terkunci) ==")
	_st.set("kondisi", 2)
	await physics_frame
	await _walk("B02 -> lab terbuka", [[2.0, 14.0], [-1.0, 14.0]], -6.0)
	await _walk("arsip -> gudang", [[-19.5, 0.2], [-24.0, 0.2]], -6.0, true)
	print("== Kondisi 3: Arsip diamankan (gudang terbuka, drainase terisolasi) ==")
	_st.set("kondisi", 3)
	await physics_frame
	await _walk("arsip -> gudang", [[-19.5, 0.2], [-24.0, 0.2]], -6.0)
	await _walk("C01 -> C02", [[-5.0, 11.0], [0.0, 11.0]], -14.0, true)
	print("== Ringkasan: %d kegagalan ==" % _fails)
	quit(1 if _fails > 0 else 0)
