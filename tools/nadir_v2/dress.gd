extends RefCounted
## Fungsi dekorasi bersama (pipa plafon, genangan, gelembung, koridor, panel skema).

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Rm = preload("res://tools/nadir_v2/rooms.gd")
const Pipa = preload("res://tools/pipa_hd/pipa.gd")
const Props = preload("res://tools/nadir_v2/props.gd")


## seluruh pipa ruangan (model Blender, tools/pipa_hd) dan satu rak kabel di plafon, sejajar sisi terpanjang
static func pipes_ceiling(n: Node3D, id: String, cable := true) -> void:
	var R: Dictionary = Rm.ROOMS[id]
	Pipa.ruang(Kit, n, "v2", id)
	if not cable:
		return
	var y: float = R.y + R.h - 0.3
	if R.x1 - R.x0 >= R.z1 - R.z0:
		Rm.cable_tray(n, Vector3(R.x0 + 0.1, y, R.z1 - 0.4), Vector3(R.x1 - 0.1, y, R.z1 - 0.4), 0.36, R.y + R.h)
	else:
		Rm.cable_tray(n, Vector3(R.x1 - 0.4, y, R.z0 + 0.1), Vector3(R.x1 - 0.4, y, R.z1 - 0.1), 0.36, R.y + R.h)


static func puddle(n: Node3D, pos: Vector3, size: float) -> void:
	Kit.decal(n, pos + Vector3(0, 0.006, 0), Vector3.UP, Vector2(size, size * 0.7), "stain", Kit.rng.randf() * 90.0, Color(0.04, 0.10, 0.14, 0.92), 0.04)


static func bubbles(n: Node3D, base: Vector3, count: int) -> void:
	var g := Kit.node3d(n, "Bolhas", base)
	var bm := Kit.mat("bubble")
	for i in count:
		var r := Kit.rng.randf_range(0.04, 0.11)
		Kit.sph(g, "Bolha", Vector3(Kit.rng.randf_range(-0.6, 0.6), 0.25 + i * 0.32, Kit.rng.randf_range(-0.3, 0.3)), r, bm)


## lorong: rak kabel+pipa, lampu tiap ~4 m, garis warna lantai
static func corridor(id: String, long_x: bool) -> void:
	var R: Dictionary = Rm.ROOMS[id]
	var n := Rm.enter(id)
	pipes_ceiling(n, id, true)
	var L: float = (R.x1 - R.x0) if long_x else (R.z1 - R.z0)
	var cnt := maxi(1, int(L / 4.2))
	for i in cnt:
		var t := (i + 0.5) / cnt
		if long_x:
			Rm.lamp(id, lerpf(R.x0, R.x1, t), (R.z0 + R.z1) / 2.0, 0.0)
		else:
			Rm.lamp(id, (R.x0 + R.x1) / 2.0, lerpf(R.z0, R.z1, t), 90.0)
	corridor_story(id, long_x, hash(id))
	if long_x:
		Rm.floor_strip(n, Vector3(R.x0 + 0.2, R.y, R.z1 - 0.35), Vector3(R.x1 - 0.2, R.y, R.z1 - 0.35), 0.1, st_stripe(R))
	else:
		Rm.floor_strip(n, Vector3(R.x1 - 0.35, R.y, R.z0 + 0.2), Vector3(R.x1 - 0.35, R.y, R.z1 - 0.2), 0.1, st_stripe(R))


static func st_stripe(R: Dictionary) -> String:
	return String(R.st.get("stripe", "stripe_a"))


static func floor_cables(n: Node3D, pts: Array) -> void:
	for i in pts.size() - 1:
		for k in 2:
			Kit.pipe(n, "CaboPiso", pts[i] + Vector3(0, 0.035, k * 0.07), pts[i + 1] + Vector3(0, 0.035, k * 0.07), 0.03, Kit.mat("black"))


## panel skema tiga dek di ruang kontrol
static func schema_panel(n: Node3D, pos: Vector3, yaw: float) -> void:
	var g := Kit.node3d(n, "PanelSkema", pos, Vector3(0, yaw, 0))
	Kit.Papan.gambar(Kit, g, "skema_v2", "layar_dinding", Vector3(0, 0, -0.02), Vector3.ZERO, 3.5, 2.1)


## lampu gantung dengan rantai dari plafon
static func hang_lamp(n: Node3D, id: String, x: float, z: float, y: float, variant := "", yaw := 0.0) -> void:
	var R: Dictionary = Rm.ROOMS[id]
	var top: float = R.y + R.h
	# rantai dibuat oleh LampFix setelah posisi lampu dipastikan punya jalur bebas ke plafon
	var nm := "lamp_strip" + ("_" + variant if variant != "" else "")
	Kit.inst(R.node, Props.path(nm), Vector3(x, y, z), Vector3(0, yaw, 0)).set_meta("hung", top)


## cerita kecil per lorong: kabel putus menggantung, panel dinding terkelupas, bocoran, marka
static func corridor_story(id: String, long_x: bool, seed_v: int) -> void:
	var R: Dictionary = Rm.ROOMS[id]
	var n: Node3D = R.node
	var rg := RandomNumberGenerator.new()
	rg.seed = seed_v
	var L: float = (R.x1 - R.x0) if long_x else (R.z1 - R.z0)
	var top: float = R.y + R.h
	var cxm: float = (R.x0 + R.x1) / 2.0
	var czm: float = (R.z0 + R.z1) / 2.0
	var bm := Kit.mat("black")
	# kabel putus menggantung dari panel plafon yang lepas
	var at: float = rg.randf_range(0.25, 0.75) * L
	var base := Vector3(R.x0 + at, top, czm) if long_x else Vector3(cxm, top, R.z0 + at)
	Kit.box(n, "PanelPlafonLepas", base + Vector3(0, -0.04, 0), Vector3(1.0, 0.06, 1.0), Kit.mat("ceil"), false, Vector3(rg.randf_range(-14, 14), rg.randf_range(0, 90), rg.randf_range(-14, 14)))
	Kit.box(n, "LubangPlafon", base + Vector3(0, 0.016, 0), Vector3(1.0, 0.04, 1.0), bm)
	var dek_v3 := id.substr(0, 1) in ["H", "R", "M"]
	var api := base
	for i in 4:
		var o := Vector3(rg.randf_range(-0.35, 0.35), 0, rg.randf_range(-0.35, 0.35))
		var ujung := base + o + Vector3(rg.randf_range(-0.2, 0.2), -rg.randf_range(0.9, 1.6), rg.randf_range(-0.2, 0.2))
		Kit.pipe(n, "KabelPutus", base + o, ujung, 0.025, bm)
		api = ujung                                       # bunga api di ujung kabel, bukan di udara
	Kit.box(n, "BungaApi", api, Vector3(0.05, 0.05, 0.05), Kit.mat("lamp_warm"))
	puddle(n, Vector3(base.x, R.y, base.z), 1.4)
	# panel dinding terkelupas pada dinding terpanjang
	var at2: float = rg.randf_range(0.2, 0.8) * L
	# nv2_: panel terkelupas/rongga tidak boleh menutupi jendela, pintu atau benda yang ditandai ruang (R["nv2_keep"] = [[u0, u1], ...])
	var wall_side := "N" if long_x else "W"
	var cadangan := at2
	for _try in 56:
		if _try == 14:
			cadangan = at2
		var cc: float = (R.x0 if long_x else R.z0) + at2
		var blocked := false
		for op in R.open[wall_side]:
			if absf(cc - float(op.c)) < float(op.w) / 2.0 + 0.9:
				blocked = true
		for kp in R.get("nv2_keep", []):
			if cc > float(kp[0]) - 0.55 and cc < float(kp[1]) + 0.55:
				blocked = true
		# rusuk dinding tiap 4 m (rooms.gd): panel tidak boleh memotong rusuk
		if L > 6.0 and absf(fposmod(cc - (R.x0 if long_x else R.z0), 4.0) - 2.0) < 0.78:
			blocked = true
		if not blocked:
			break
		if _try == 55:
			at2 = cadangan                                # tidak ada tempat kosong sama sekali: undian terakhir
			break
		# 14 undian gagal: sapu dinding berurutan sampai ada tempat kosong
		at2 = rg.randf_range(0.2, 0.8) * L if _try < 14 else lerpf(0.2, 0.8, (_try - 14) / 40.0) * L
	if dek_v3:
		at2 += 0.012                                      # sisi rongga tidak sebidang dengan sisi rusuk
	if long_x:
		var px: float = R.x0 + at2
		Kit.box(n, "RongggaDinding", Vector3(px, R.y + 1.3, R.z0 + 0.02), Vector3(0.9, 1.2, 0.06), bm)
		Kit.box(n, "PanelTerkelupas", Vector3(px + 0.15, R.y + 1.25, R.z0 + 0.1), Vector3(0.9, 1.2, 0.04), Kit.mat("metal_light"), false, Vector3(rg.randf_range(10, 25), 0, rg.randf_range(8, 18)))
	else:
		var pz: float = R.z0 + at2
		Kit.box(n, "RongggaDinding", Vector3(R.x0 + 0.02, R.y + 1.3, pz), Vector3(0.06, 1.2, 0.9), bm)
		Kit.box(n, "PanelTerkelupas", Vector3(R.x0 + 0.1, R.y + 1.25, pz + 0.15), Vector3(0.04, 1.2, 0.9), Kit.mat("metal_light"), false, Vector3(rg.randf_range(8, 18), 0, rg.randf_range(10, 25)))
	# bocoran kecil di pipa plafon
	Kit.decal(n, Vector3(R.x0 + rg.randf_range(0.2, 0.8) * (R.x1 - R.x0), R.y, R.z0 + rg.randf_range(0.2, 0.8) * (R.z1 - R.z0)), Vector3.UP, Vector2(1.8, 1.2), "stain", rg.randf() * 90.0, Color(0.08, 0.16, 0.2, 0.9))
