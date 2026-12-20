extends RefCounted
## Fungsi dekorasi bersama (pipa plafon, genangan, gelembung, koridor, panel skema).

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Rm = preload("res://tools/nadir_v2/rooms.gd")
const Props = preload("res://tools/nadir_v2/props.gd")


## dua pipa dan satu rak kabel di plafon, sejajar sisi terpanjang
static func pipes_ceiling(n: Node3D, id: String, cable := true) -> void:
	var R: Dictionary = Rm.ROOMS[id]
	var w: float = R.x1 - R.x0
	var d: float = R.z1 - R.z0
	var y: float = R.y + R.h - 0.32
	var along_x := w >= d
	var mm := Kit.mat("metal_light")
	var ym := Kit.mat("metal_dark")
	if along_x:
		var a := Vector3(R.x0 + 0.1, y, R.z0 + 0.35)
		var b := Vector3(R.x1 - 0.1, y, R.z0 + 0.35)
		nv2_pipe(n, "PipaPlafon", a, b, 0.08, mm)
		nv2_pipe(n, "PipaPlafon", a + Vector3(0, 0.2, 0.22), b + Vector3(0, 0.2, 0.22), 0.055, ym)
		if cable:
			Rm.cable_tray(n, Vector3(R.x0 + 0.1, y + 0.02, R.z1 - 0.4), Vector3(R.x1 - 0.1, y + 0.02, R.z1 - 0.4), 0.36)
	else:
		var a2 := Vector3(R.x0 + 0.35, y, R.z0 + 0.1)
		var b2 := Vector3(R.x0 + 0.35, y, R.z1 - 0.1)
		nv2_pipe(n, "PipaPlafon", a2, b2, 0.08, mm)
		nv2_pipe(n, "PipaPlafon", a2 + Vector3(0.22, 0.2, 0), b2 + Vector3(0.22, 0.2, 0), 0.055, ym)
		if cable:
			Rm.cable_tray(n, Vector3(R.x1 - 0.4, y + 0.02, R.z0 + 0.1), Vector3(R.x1 - 0.4, y + 0.02, R.z1 - 0.1), 0.36)


## nv2_: pipa lurus sejajar sumbu dipecah per <= 4,5 m dengan luva penyambung, agar satu mesh statis tidak
## membentang melewati banyak lampu (anggaran M05: maks 8 lampu per chunk). Visual tetap satu pipa bersambung.
static func nv2_pipe(n: Node3D, nm: String, a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var d := b - a
	var l := d.length()
	var segs := maxi(1, ceili(l / 4.5))
	var rot := Vector3(0, 0, 90) if absf(d.x) >= absf(d.z) else Vector3(90, 0, 0)
	for i in segs:
		var p0 := a + d * (float(i) / segs)
		var p1 := a + d * (float(i + 1) / segs)
		# nv2_ (INT-PETA): sambungan tanpa tumpang tindih; celah 3 mm antar ruas (tutup ujung tidak identik/sebidang, luva menutup celah)
		if i < segs - 1:
			p1 -= d.normalized() * 0.0015
		if i > 0:
			p0 += d.normalized() * 0.0015
		Kit.pipe(n, nm, p0, p1, r, m, false, true)
		if i > 0:
			Kit.cyl(n, nm + "_luva", p0, r + 0.025, 0.1, Kit.mat("metal_dark"), false, rot, 14)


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
	Kit.box(g, "Moldura", Vector3.ZERO, Vector3(3.5, 2.1, 0.07), Kit.mat("black"))
	Kit.box(g, "Layar", Vector3(0, 0, 0.04), Vector3(3.36, 1.96, 0.015), Kit.mat("screen_b"))
	Kit.label(g, "STASIUN NADIR - SKEMA DEK", Vector3(0, 0.88, 0.06), 0, 0.0028, Color(0.85, 0.95, 1.0), 56)
	var rows := [
		["DEK A", 0.45, [["DOK", "GAGAL", "screen_r", 0.8], ["KONTROL", "AKTIF", "screen_g", 0.8], ["TGA AB", "", "screen_g", 0.6]]],
		["DEK B", -0.05, [["BENGKEL", "", "screen_a", 0.7], ["LAB", "TERKUNCI", "screen_r", 0.7], ["ARSIP", "", "screen_a", 0.6], ["GUDANG", "", "screen_a", 0.6]]],
		["DEK C", -0.55, [["POMPA", "", "screen_g", 0.7], ["DRAINASE", "TERGENANG", "screen_a", 0.85], ["HANGGAR", "", "screen_g", 0.85]]],
	]
	for r in rows:
		Kit.label(g, r[0], Vector3(-1.52, r[1], 0.06), 0, 0.0028, Color(0.7, 0.85, 1.0), 52)
		var x := -1.05
		for c in r[2]:
			var w: float = c[3]
			Kit.box(g, "Sel", Vector3(x + w / 2.0, r[1], 0.05), Vector3(w - 0.05, 0.3, 0.012), Kit.mat(c[2]))
			Kit.label(g, c[0], Vector3(x + w / 2.0, r[1] + 0.03, 0.06), 0, 0.0021, Color(0.02, 0.04, 0.05), 40)
			if c[1] != "":
				Kit.label(g, c[1], Vector3(x + w / 2.0, r[1] - 0.07, 0.06), 0, 0.0015, Color(0.02, 0.04, 0.05), 34)
			x += w
	Kit.box(g, "Kapal", Vector3(1.05, -0.85, 0.05), Vector3(1.5, 0.2, 0.012), Kit.mat("screen_g"))
	Kit.label(g, "KAPAL INSPEKSI: TERSEDIA", Vector3(1.05, -0.85, 0.06), 0, 0.0017, Color(0.02, 0.05, 0.03), 40)
	Kit.label(g, "DEK A > B  TANGGA AB   B > C  TANGGA BC", Vector3(-0.5, -0.85, 0.06), 0, 0.0014, Color(0.7, 0.85, 1.0), 40)


## luva penetrasi pipa pada dinding; sumbu_z = true bila dinding tegak lurus Z
static func sleeve(n: Node3D, pos: Vector3, r: float, sumbu_z: bool) -> void:
	var rot := Vector3(90, 0, 0) if sumbu_z else Vector3(0, 0, 90)
	Kit.cyl(n, "Luva", pos, r + 0.07, 0.1, Kit.mat("metal_dark"), false, rot, 16)
	Kit.cyl(n, "LuvaB", pos, r + 0.03, 0.16, Kit.mat("black"), false, rot, 16)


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
	for i in 4:
		var o := Vector3(rg.randf_range(-0.35, 0.35), 0, rg.randf_range(-0.35, 0.35))
		Kit.pipe(n, "KabelPutus", base + o, base + o + Vector3(rg.randf_range(-0.2, 0.2), -rg.randf_range(0.9, 1.6), rg.randf_range(-0.2, 0.2)), 0.025, bm)
	Kit.box(n, "BungaApi", base + Vector3(0.1, -1.3, 0.1), Vector3(0.05, 0.05, 0.05), Kit.mat("lamp_warm"))
	puddle(n, Vector3(base.x, R.y, base.z), 1.4)
	# panel dinding terkelupas pada dinding terpanjang
	var at2: float = rg.randf_range(0.2, 0.8) * L
	# nv2_: panel terkelupas/rongga tidak boleh menutupi jendela, pintu atau benda yang ditandai ruang (R["nv2_keep"] = [[u0, u1], ...])
	var wall_side := "N" if long_x else "W"
	for _try in 14:
		var cc: float = (R.x0 if long_x else R.z0) + at2
		var blocked := false
		for op in R.open[wall_side]:
			if absf(cc - float(op.c)) < float(op.w) / 2.0 + 0.9:
				blocked = true
		for kp in R.get("nv2_keep", []):
			if cc > float(kp[0]) - 0.55 and cc < float(kp[1]) + 0.55:
				blocked = true
		if not blocked:
			break
		at2 = rg.randf_range(0.2, 0.8) * L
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
