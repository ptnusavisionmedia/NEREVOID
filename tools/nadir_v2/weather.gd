extends RefCounted
## Pelapukan otomatis per ruangan: kotoran dasar dinding, bocoran karat, cat mengelupas, retakan,
## noda lantai/plafon, kertas berserakan, serta detail dinding tipis (kisi ventilasi, kotak sambungan,
## konduit, stensil). Semua deterministik (seed dari id ruangan) dan hanya visual (tanpa kolisi),
## jadi tidak mengubah jalur navigasi. Detail bervolume diuji tabrakan dengan mesh yang sudah ada
## agar tidak menembus rak, loker, pintu, atau lampu.

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Rm = preload("res://tools/nadir_v2/rooms.gd")

const SIDES := ["N", "S", "W", "E"]
const YAW := {"N": 0.0, "S": 180.0, "W": 90.0, "E": -90.0}
const NORMAL := {"N": Vector3(0, 0, 1), "S": Vector3(0, 0, -1), "W": Vector3(1, 0, 0), "E": Vector3(-1, 0, 0)}

static var _z := 0.0          # penambah offset kecil agar decal bertumpuk tidak z-fight
static var stat := {"decal": 0, "detail": 0, "kertas": 0}


static func apply() -> void:
	stat = {"decal": 0, "detail": 0, "kertas": 0}
	for id in Rm.ROOMS:
		_room(id)
	print("[nadir] pelapukan: %d decal, %d detail dinding, %d kertas" % [stat.decal, stat.detail, stat.kertas])


static func _room(id: String) -> void:
	var R: Dictionary = Rm.ROOMS[id]
	if R.node == null:
		return
	var rg := RandomNumberGenerator.new()
	rg.seed = hash("weather_" + id)
	var obs := _collect(R.node)
	Rm.enter(id)
	for side in SIDES:
		_wall(R, side, rg, obs)
	if not R.st.get("nofloor", false):
		_floor(R, rg, obs)
	if not R.st.get("noceil", false):
		_ceiling(R, rg)


# ---------------------------------------------------------------- rintangan
static func _collect(n: Node) -> Array:
	var out: Array = []
	_collect_rec(n, Transform3D.IDENTITY, out, true)
	return out


static func _collect_rec(n: Node, xf: Transform3D, out: Array, is_root: bool) -> void:
	var cur := xf
	if n is Node3D and not is_root:
		cur = xf * (n as Node3D).transform
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null and not (mi.mesh is QuadMesh) and mi.visible and not (mi.name as String).begins_with("Piso") and not (mi.name as String).begins_with("Teto") and not (mi.name as String).begins_with("Dinding"):
			var bb: AABB = cur * mi.mesh.get_aabb()
			if bb.size.x < 30.0 and bb.size.y < 30.0 and bb.size.z < 30.0:
				out.append(bb)
	for c in n.get_children():
		_collect_rec(c, cur, out, false)


## rangkaian bukaan: transform node ruangan diabaikan karena node ruangan ada di titik asal dek
static func _free(obs: Array, bb: AABB) -> bool:
	for o in obs:
		if (o as AABB).intersects(bb):
			return false
	return true


# ---------------------------------------------------------------- dinding
static func _wall(R: Dictionary, side: String, rg: RandomNumberGenerator, obs: Array) -> void:
	var along_x := side == "N" or side == "S"
	var lo: float = R.x0 if along_x else R.z0
	var hi: float = R.x1 if along_x else R.z1
	var face: float = {"N": R.z0, "S": R.z1, "W": R.x0, "E": R.x1}[side]
	var n: Node3D = R.node
	var nrm: Vector3 = NORMAL[side]
	# interval bebas antara bukaan (diperlebar 0.3 m)
	var cuts: Array = []
	for op in R.open[side]:
		cuts.append([op.c - op.w / 2.0 - 0.3, op.c + op.w / 2.0 + 0.3])
	cuts.sort_custom(func(a, b): return a[0] < b[0])
	var spans: Array = []
	var cur := lo + 0.15
	for c in cuts:
		if c[0] > cur + 0.8:
			spans.append([cur, minf(c[0], hi - 0.15)])
		cur = maxf(cur, c[1])
	if hi - 0.15 > cur + 0.8:
		spans.append([cur, hi - 0.15])
	var top: float = R.y + R.h
	for sp in spans:
		var a: float = sp[0]
		var b: float = sp[1]
		var len := b - a
		# kotoran dasar dinding berkesinambungan
		var u := a
		while u < b - 0.3:
			var w := minf(rg.randf_range(2.0, 3.6), b - u)
			_dec(n, along_x, face, (u + w / 2.0), R.y + 0.5, nrm, Vector2(w + 0.2, rg.randf_range(0.8, 1.3)), "dirt", 0.0, Color(1, 1, 1, 0.75))
			u += w * 0.92
		# bocoran vertikal dari plafon
		var nstreak := int(len / 3.0) + rg.randi_range(0, 1)
		for i in nstreak:
			var uu := rg.randf_range(a + 0.3, b - 0.3)
			var hh := rg.randf_range(1.4, minf(2.6, R.h - 0.2))
			var tint := Color(0.32, 0.42, 0.48, 0.7) if rg.randf() < 0.4 else Color(0.85, 0.7, 0.55, 0.8)
			_dec(n, along_x, face, uu, top - hh / 2.0 - 0.12, nrm, Vector2(rg.randf_range(0.5, 1.0), hh), "streak", 0.0, tint)
		# cat mengelupas, retakan, bercak karat
		for i in int(len / 4.0) + rg.randi_range(0, 1):
			_dec(n, along_x, face, rg.randf_range(a + 0.4, b - 0.4), R.y + rg.randf_range(0.8, 2.2), nrm, Vector2.ONE * rg.randf_range(0.9, 1.7), "peel", rg.randf_range(0, 360), Color(1, 1, 1, rg.randf_range(0.6, 0.95)))
		if rg.randf() < 0.7:
			_dec(n, along_x, face, rg.randf_range(a + 0.4, b - 0.4), R.y + rg.randf_range(0.9, 2.0), nrm, Vector2(rg.randf_range(0.7, 1.1), rg.randf_range(1.2, 2.0)), "crack", rg.randf_range(-12, 12), Color(1, 1, 1, 0.8))
		for i in int(len / 5.0):
			_dec(n, along_x, face, rg.randf_range(a + 0.4, b - 0.4), R.y + rg.randf_range(0.2, 1.0), nrm, Vector2.ONE * rg.randf_range(0.7, 1.3), "rustpatch", rg.randf_range(0, 360), Color(1, 1, 1, 0.9))
		# detail tipis bervolume
		if len >= 2.4 and R.h >= 2.8:
			_detail(R, side, rg, obs, a, b, face)


static func _dec(n: Node3D, along_x: bool, face: float, u: float, y: float, nrm: Vector3, size: Vector2, key: String, roll: float, tint: Color) -> void:
	_z += 0.0007
	if _z > 0.02:
		_z = 0.0
	tint.a = snappedf(tint.a, 0.25)   # sedikit varian bahan agar decal dapat digabung per bahan
	var pos := Vector3(u, y, face) if along_x else Vector3(face, y, u)
	Kit.decal(n, pos + nrm * _z, nrm, size, key, roll, tint)
	stat.decal += 1


## pilih salah satu: kisi ventilasi, kotak sambungan + konduit, konduit horizontal, stensil
static func _detail(R: Dictionary, side: String, rg: RandomNumberGenerator, obs: Array, a: float, b: float, face: float) -> void:
	if rg.randf() > 0.95:
		return
	var along_x := side == "N" or side == "S"
	var n: Node3D = R.node
	var top: float = R.y + R.h
	var kind := rg.randi_range(0, 4)
	var half: float = [0.4, 0.2, 1.3, 0.7, 0.15][kind]
	var y: float = [R.y + 2.05, R.y + 1.45, top - 0.62, R.y + 1.9, R.y + R.h / 2.0][kind]
	var yaw: float = YAW[side]
	var nrm: Vector3 = NORMAL[side]
	for attempt in 10:
		var u := rg.randf_range(a + half + 0.2, b - half - 0.2) if b - a > half * 2 + 0.5 else (a + b) / 2.0
		var pos := Vector3(u, y, face) if along_x else Vector3(face, y, u)
		var xf := Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0)), pos)
		var ext := Vector3(half * 2.0, 0.5, 0.16)
		var cy := 0.0
		if kind == 1:
			ext = Vector3(0.34, (top - y) + 0.3, 0.16)
			cy = (top - y) / 2.0 - 0.15
		if kind == 4:
			ext = Vector3(0.3, R.h - 0.1, 0.16)
		var local := AABB(Vector3(-ext.x / 2.0, cy - ext.y / 2.0, 0.015), ext)
		if not _free(obs, xf * local):
			continue
		var g := Kit.node3d(n, "Detalhe", pos, Vector3(0, yaw, 0))
		match kind:
			0:
				_vent(g)
			1:
				_junction(g, top - y)
			2:
				_conduit(g, half * 2.0)
			3:
				_stencil(g, R, rg)
			4:
				_riser(g, R.h, rg)
		_dec(n, along_x, face, u, y - 0.7 if kind != 2 else y - 0.4, nrm, Vector2(0.9, 1.3), "streak", 0.0, Color(0.5, 0.45, 0.4, 0.55))
		obs.append(xf * local)
		stat.detail += 1
		return


static func _vent(g: Node3D) -> void:
	Kit.box(g, "Moldura", Vector3(0, 0, 0.03), Vector3(0.84, 0.5, 0.06), Kit.mat("metal_dark"))
	Kit.box(g, "Fundo", Vector3(0, 0, 0.058), Vector3(0.72, 0.38, 0.01), Kit.mat("black"))
	for i in 5:
		Kit.box(g, "Veneziana", Vector3(0, -0.14 + i * 0.07, 0.07), Vector3(0.72, 0.022, 0.035), Kit.mat("metal"), false, Vector3(-28, 0, 0))
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			Kit.box(g, "Parafuso", Vector3(sx * 0.4, sy * 0.21, 0.065), Vector3(0.03, 0.03, 0.02), Kit.mat("metal_light"))


static func _junction(g: Node3D, up: float) -> void:
	Kit.box(g, "Caixa", Vector3(0, 0, 0.07), Vector3(0.32, 0.42, 0.14), Kit.mat("metal_dark"))
	Kit.box(g, "Porta", Vector3(0, -0.02, 0.145), Vector3(0.28, 0.34, 0.012), Kit.mat("metal_light"))
	Kit.box(g, "Trava", Vector3(0.1, -0.02, 0.155), Vector3(0.03, 0.06, 0.02), Kit.mat("black"))
	Kit.box(g, "LED", Vector3(-0.09, 0.13, 0.155), Vector3(0.025, 0.025, 0.01), Kit.mat("led_a"))
	Kit.pipe(g, "Konduit", Vector3(0, 0.21, 0.05), Vector3(0, up, 0.05), 0.022, Kit.mat("metal_light"), false, true)
	Kit.pipe(g, "KonduitBawah", Vector3(0.1, -0.21, 0.05), Vector3(0.1, -0.5, 0.05), 0.018, Kit.mat("black"))


static func _conduit(g: Node3D, length: float) -> void:
	Kit.pipe(g, "Konduit", Vector3(-length / 2.0, 0, 0.04), Vector3(length / 2.0, 0, 0.04), 0.028, Kit.mat("metal_light"), false, true)
	Kit.pipe(g, "KonduitB", Vector3(-length / 2.0, -0.11, 0.035), Vector3(length / 2.0, -0.11, 0.035), 0.015, Kit.mat("black"))
	Kit.box(g, "KotakUjung", Vector3(-length / 2.0 - 0.04, 0, 0.05), Vector3(0.1, 0.1, 0.09), Kit.mat("metal_dark"))
	Kit.box(g, "KotakUjung", Vector3(length / 2.0 + 0.04, 0, 0.05), Vector3(0.1, 0.1, 0.09), Kit.mat("metal_dark"))


## pipa tegak dari lantai ke plafon dengan braket dan roda katup
static func _riser(g: Node3D, hgt: float, rg: RandomNumberGenerator) -> void:
	var h2 := hgt / 2.0 - 0.1
	Kit.pipe(g, "Pipa", Vector3(0, -h2, 0.07), Vector3(0, h2, 0.07), 0.05, Kit.mat("metal_light"))
	for i in 4:
		var yy := -h2 + 0.3 + i * (2.0 * h2 - 0.6) / 3.0
		Kit.box(g, "Braket", Vector3(0, yy, 0.04), Vector3(0.14, 0.05, 0.06), Kit.mat("metal_dark"))
		Kit.cyl(g, "Cinta", Vector3(0, yy, 0.07), 0.065, 0.05, Kit.mat("metal_dark"), false, Vector3.ZERO, 10)
	var vy := rg.randf_range(-0.4, 0.5)
	Kit.cyl(g, "BadanKatup", Vector3(0, vy, 0.07), 0.075, 0.12, Kit.mat("metal_dark"), false, Vector3.ZERO, 10)
	Kit.cyl(g, "BatangKatup", Vector3(0, vy, 0.14), 0.012, 0.1, Kit.mat("metal"), false, Vector3(90, 0, 0), 6)
	Kit.torus(g, "RodaKatup", Vector3(0, vy, 0.2), 0.09, 0.012, Kit.mat("yellow"), Vector3(90, 0, 0))
	Kit.cyl(g, "Sambungan", Vector3(0, -h2 + 0.02, 0.07), 0.08, 0.05, Kit.mat("metal_dark"), false, Vector3.ZERO, 10)


static func _stencil(g: Node3D, R: Dictionary, rg: RandomNumberGenerator) -> void:
	var words: Array = R.st.get("stencil", ["JALUR AIR LAUT", "TEKANAN: JANGAN BUKA", "PERAWATAN BERKALA", "PINTU DARURAT", "AWAS: KABEL BERTEGANGAN", "JALUR PEMBUANGAN", "BAHAN KIMIA", "JANGAN DISENTUH"])   # nv2_: kosakata stensil per ruang (opsional)
	var t: String = words[rg.randi() % words.size()]
	Kit.box(g, "Plat", Vector3(0, 0, 0.008), Vector3(1.4, 0.34, 0.014), Kit.mat("black"))
	Kit.box(g, "Faixa", Vector3(0, -0.145, 0.016), Vector3(1.4, 0.04, 0.006), Kit.mat("hazard"))
	Kit.label(g, t, Vector3(0, 0.03, 0.02), 0, 0.0028, Color(0.88, 0.75, 0.35), 40)


# ---------------------------------------------------------------- lantai dan plafon
static func _floor(R: Dictionary, rg: RandomNumberGenerator, obs: Array) -> void:
	var n: Node3D = R.node
	var w: float = R.x1 - R.x0
	var d: float = R.z1 - R.z0
	var area := w * d
	var cnt := clampi(int(area / 10.0), 2, 18)
	for i in cnt:
		var p := Vector3(rg.randf_range(R.x0 + 0.5, R.x1 - 0.5), R.y, rg.randf_range(R.z0 + 0.5, R.z1 - 0.5))
		var s := rg.randf_range(0.8, 2.2)
		if rg.randf() < 0.45:
			Kit.decal(n, p + Vector3(0, 0.006 + _bump(), 0), Vector3.UP, Vector2(s, s * 0.7), "stain", rg.randf() * 90.0, Color(0.04, 0.10, 0.14, 0.9), 0.04)
		else:
			Kit.decal(n, p + Vector3(0, 0.005 + _bump(), 0), Vector3.UP, Vector2(s, s * 0.8), "stain", rg.randf() * 90.0, Color(0.5, 0.5, 0.5, 0.6))
		stat.decal += 1
	# kertas dan serpihan kecil, tidak diletakkan di atas prop
	var papers := clampi(int(area / 18.0), 1, 8)
	var tries := 0
	while papers > 0 and tries < 40:
		tries += 1
		var p2 := Vector3(rg.randf_range(R.x0 + 0.4, R.x1 - 0.4), R.y, rg.randf_range(R.z0 + 0.4, R.z1 - 0.4))
		var bb := AABB(p2 + Vector3(-0.2, 0.001, -0.2), Vector3(0.4, 0.05, 0.4))
		if not _free(obs, bb):
			continue
		var yaw := rg.randf() * 360.0
		if rg.randf() < 0.75:
			Kit.box(n, "Papel", p2 + Vector3(0, 0.007, 0), Vector3(0.3, 0.004, 0.21), Kit.mat("paper"), false, Vector3(rg.randf_range(-3, 3), yaw, rg.randf_range(-3, 3)))
		else:
			Kit.cyl(n, "Lata", p2 + Vector3(0, 0.05, 0), 0.045, 0.1, Kit.mat("rust"), false, Vector3(90, yaw, 0), 8)
		obs.append(bb)
		papers -= 1
		stat.kertas += 1


static func _ceiling(R: Dictionary, rg: RandomNumberGenerator) -> void:
	var n: Node3D = R.node
	var top: float = R.y + R.h
	var cnt := clampi(int((R.x1 - R.x0) * (R.z1 - R.z0) / 20.0), 1, 8)
	for i in cnt:
		var p := Vector3(rg.randf_range(R.x0 + 0.6, R.x1 - 0.6), top - 0.002 - _bump(), rg.randf_range(R.z0 + 0.6, R.z1 - 0.6))
		var s := rg.randf_range(1.2, 2.8)
		Kit.decal(n, p, Vector3.DOWN, Vector2(s, s), "stain", rg.randf() * 90.0, Color(0.55, 0.5, 0.42, 0.6))
		stat.decal += 1


static func _bump() -> float:
	_z += 0.0007
	if _z > 0.02:
		_z = 0.0
	return _z
