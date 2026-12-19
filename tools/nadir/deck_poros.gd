extends RefCounted
## Poros tangga: AB (A 0 m -> B -6 m) dan BC (B -6 m -> catwalk C -10 m). Tangga berbalik dengan bordes.

const Kit = preload("res://tools/nadir/kit.gd")
const Rm = preload("res://tools/nadir/rooms.gd")
const Dress = preload("res://tools/nadir/dress.gd")

const ST := {"wall": "wall_dark", "floor": "concrete", "stripe": "stripe_a", "noribs": true}


static func define() -> void:
	Rm.room("AB", "TANGGA AB", 26.0, 10.0, 3.6, 8.4, -6.0, 9.4, ST)
	Rm.room("BC", "TANGGA BC", -29.8, 6.0, 3.6, 8.4, -10.0, 7.4, ST)
	Rm.link("A05b", "AB", 11.2, 1.8, 2.6, 0.0)
	Rm.link("B01", "AB", 11.2, 1.8, 2.6, -6.0)
	Rm.link("B05", "BC", -28.0, 1.8, 2.6, -6.0)
	Rm.link("BC", "C01", 7.1, 1.8, 2.6, -10.0)
	Rm.link("BC", "C01", 12.65, 2.6, 1.4, -7.1, "window")


static func dress() -> void:
	_ab()
	_bc()


static func _slab(n: Node3D, x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	Kit.box(n, "Bordes", Vector3((x0 + x1) / 2.0, y - 0.15, (z0 + z1) / 2.0), Vector3(x1 - x0, 0.3, z1 - z0), Kit.mat("grate"), true)
	Kit.box(n, "BordesBorda", Vector3((x0 + x1) / 2.0, y - 0.32, (z0 + z1) / 2.0), Vector3(x1 - x0, 0.12, z1 - z0), Kit.mat("metal_dark"))


static func _ab() -> void:
	var n := Rm.enter("AB")
	var L := Rm.flight_len(3.0)          # 4,32 m
	_slab(n, 26.0, 29.6, 10.0, 12.2, 0.0)
	_slab(n, 26.0, 29.6, 12.2 + L, 18.4, -3.0)
	Rm.flight(n, false, 12.2, 12.2 + L, 26.0, 27.5, 0.0, -3.0)
	Rm.flight(n, false, 12.2 + L, 12.2, 28.1, 29.6, -3.0, -6.0)
	# pagar: tepi selatan bordes atas (sisi timur terbuka) dan tepi tangga
	Rm.rail(n, Vector3(27.5, 0, 12.2), Vector3(29.6, 0, 12.2), 1.05, true)
	Rm.rail(n, Vector3(27.5, 0, 12.2), Vector3(27.5, 0, 10.0), 1.05, false, false)
	Rm.hand_slope(n, Vector3(27.5, 0, 12.2), Vector3(27.5, -3.0, 12.2 + L))
	Rm.hand_slope(n, Vector3(28.1, -3.0, 12.2 + L), Vector3(28.1, -6.0, 12.2))
	# pipa vertikal dan kabel sepanjang poros
	Kit.pipe(n, "PipaPoros", Vector3(26.3, -6.0, 10.3), Vector3(26.3, 3.2, 10.3), 0.08, Kit.mat("metal_light"), false, true)
	Kit.pipe(n, "KabelPoros", Vector3(29.3, -6.0, 10.25), Vector3(29.3, 3.2, 10.25), 0.04, Kit.mat("black"))
	# penanda dek
	Kit.label(n, "DEK A", Vector3(26.02, 1.9, 14.5), 90, 0.012, Color(0.7, 0.88, 1.0), 64)
	Kit.label(n, "▲  KONTROL", Vector3(26.02, 1.35, 14.5), 90, 0.005, Color(0.7, 0.88, 1.0), 64)
	Kit.label(n, "DEK B", Vector3(26.02, -4.1, 14.5), 90, 0.012, Color(1.0, 0.75, 0.35), 64)
	Kit.label(n, "▼  BENGKEL", Vector3(26.02, -4.65, 14.5), 90, 0.005, Color(1.0, 0.75, 0.35), 64)
	Kit.label(n, "-3 m", Vector3(29.58, -2.2, 17.2), -90, 0.01, Color(0.85, 0.9, 0.95), 64)
	for y in [2.3, -0.4, -3.3, -5.4]:
		Rm.cage("AB", Vector3(27.8, y, 10.05), 0)
	Rm.cage("AB", Vector3(27.8, -2.4, 18.35), 180)
	Rm.lamp("AB", 27.8, 14.0, 0)
	Kit.decal(n, Vector3(29.55, -4.0, 14.5), Vector3.LEFT, Vector2(2.4, 3.0), "streak", 0.0, Color(1, 1, 1, 0.8))
	Kit.decal(n, Vector3(27.8, -5.99, 11.0), Vector3.UP, Vector2(2.4, 1.6), "stain", 0.0, Color(0.5, 0.45, 0.4, 0.7))


static func _bc() -> void:
	var n := Rm.enter("BC")
	var L := Rm.flight_len(2.0)          # 2,70 m
	_slab(n, -29.8, -26.2, 6.0, 8.2, -6.0)
	_slab(n, -29.8, -26.2, 8.2 + L, 14.4, -8.0)
	Rm.flight(n, false, 8.2, 8.2 + L, -29.8, -28.3, -6.0, -8.0)
	Rm.flight(n, false, 8.2 + L, 8.2, -27.7, -26.2, -8.0, -10.0)
	Rm.rail(n, Vector3(-28.3, -6.0, 8.2), Vector3(-26.2, -6.0, 8.2), 1.05, true)
	Rm.hand_slope(n, Vector3(-28.3, -6.0, 8.2), Vector3(-28.3, -8.0, 8.2 + L))
	Rm.hand_slope(n, Vector3(-27.7, -8.0, 8.2 + L), Vector3(-27.7, -10.0, 8.2))
	# jalur P-03 turun mengikuti poros, menembus dinding timur menuju ruang pompa
	Rm.p03(n, [Vector3(-28.5, -3.0, 6.05), Vector3(-28.5, -3.0, 14.0), Vector3(-26.7, -3.0, 14.0), Vector3(-26.7, -7.6, 14.0), Vector3(-25.9, -7.6, 14.0)])
	Dress.sleeve(n, Vector3(-28.5, -3.0, 6.0), 0.12, true)
	Dress.sleeve(n, Vector3(-26.2, -7.6, 14.0), 0.12, false)
	Kit.label(n, "DEK B", Vector3(-29.78, -4.3, 12.6), 90, 0.012, Color(1.0, 0.75, 0.35), 64)
	Kit.label(n, "▼  POMPA", Vector3(-29.78, -4.85, 12.6), 90, 0.005, Color(0.5, 1.0, 0.85), 64)
	Kit.label(n, "DEK C  CATWALK", Vector3(-29.78, -8.8, 12.6), 90, 0.007, Color(0.5, 1.0, 0.85), 64)
	Kit.sign_plate(n, "IKUTI PIPA P-03  ▼", Vector3(-27.0, -7.0, 14.38), 180, 1.7, 0.3, Color(1.0, 0.82, 0.1), "black", 0.0035)
	Kit.sign_plate(n, "PERHATIAN: TINGGI AIR\nDI RUANG POMPA", Vector3(-26.24, -5.2, 10.2), -90, 1.4, 0.4, Color(1.0, 0.45, 0.3), "black", 0.003)
	for y in [-3.4, -5.4, -7.4, -9.2]:
		Rm.cage("BC", Vector3(-28.0, y, 6.05), 0)
	Rm.cage("BC", Vector3(-28.0, -6.2, 14.35), 180)
	Rm.lamp("BC", -28.0, 10.5, 0, "cyan")
	Rm.lamp("BC", -28.0, 7.2, 0, "warm")
	Kit.decal(n, Vector3(-26.25, -8.9, 12.0), Vector3.LEFT, Vector2(2.0, 2.6), "streak", 0.0, Color(0.4, 0.7, 0.8, 0.9))
	Kit.decal(n, Vector3(-28.0, -9.99, 7.0), Vector3.UP, Vector2(2.6, 1.8), "stain", 0.0, Color(0.1, 0.2, 0.25, 0.9))
