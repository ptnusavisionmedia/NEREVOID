extends RefCounted
## Poros tangga: AB (A 0 m -> B -6 m) dan BC (B -6 m -> catwalk C -10 m). Tangga berbalik dengan bordes.

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Rm = preload("res://tools/nadir_v2/rooms.gd")
const Dress = preload("res://tools/nadir_v2/dress.gd")

const ST := {"wall": "wall_dark", "floor": "concrete", "stripe": "stripe_a", "noribs": true}


static func define() -> void:
	Rm.room("AB", "TANGGA AB", 26.0, 10.0, 3.6, 8.4, -6.0, 9.4, ST)
	Rm.room("BC", "TANGGA BC", -29.8, 6.0, 3.6, 8.4, -10.0, 7.4, ST)
	Rm.link("A05b", "AB", 11.0, 1.8, 2.6, 0.0)
	Rm.link("B01", "AB", 11.0, 1.8, 2.6, -6.0)
	Rm.link("B05", "BC", -28.0, 1.8, 2.6, -6.0, "arch")   # nv2_: daun pintu = MECH_PINTU_BC (deck_b.gd)
	Rm.link("BC", "C01", 7.2, 1.8, 2.6, -10.0)            # M02: pusat Z 7.2, tanpa anak tangga di ambang
	Rm.link("BC", "C01", 12.65, 2.6, 1.4, -8.25, "window")   # INT-PETA (M11): sill diturunkan 1,1 m: puncak -6,85 (5 cm di bawah plafon C01 -6,8), tidak lagi memotong 0,3 m ke dalam C01


static func dress() -> void:
	_ab()
	_bc()


static func _slab(n: Node3D, x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	Kit.box(n, "Bordes", Vector3((x0 + x1) / 2.0, y - 0.15, (z0 + z1) / 2.0), Vector3(x1 - x0, 0.3, z1 - z0), Kit.mat("grate"), true)
	Kit.box(n, "BordesBorda", Vector3((x0 + x1) / 2.0, y - 0.32, (z0 + z1) / 2.0), Vector3(x1 - x0 + 0.01, 0.12, z1 - z0 + 0.01), Kit.mat("metal_dark"))


## Poros AB (M01 §4): dua lintasan 17 anak tangga, bordes datar Y 0 / -3 / -6, sudut +-33,7 derajat.
## Lintasan barat X 26..27,5 turun ke selatan (Z 12 -> 16,5), celah berpagar X 27,5..28,1,
## lintasan timur X 28,1..29,6 turun ke utara (Z 16,5 -> 12). CP2 di (27,8, -6, 11) menghadap barat.
const AB_N := 17


## satu lintasan: visual 17 kenaikan sama tinggi + satu bidang kolisi bersudut. z0 -> z1 menurun y0 -> y1 pada lebar [v0, v1].
static func _ab_flight(n: Node3D, v0: float, v1: float, z0: float, z1: float, y0: float, y1: float) -> void:
	var run: float = absf(z1 - z0)
	var dir: float = 1.0 if z1 > z0 else -1.0
	var dy: float = y1 - y0
	var rise: float = dy / AB_N
	var t: float = run / AB_N
	var w: float = v1 - v0
	var vc: float = (v0 + v1) / 2.0
	var tm := Kit.mat("metal_light")
	var ym := Kit.mat("yellow")
	for k in range(1, AB_N + 1):
		var ytop: float = y0 + rise * k
		var zc: float = z0 + dir * t * (k - 0.5)
		Kit.box(n, "Degrau", Vector3(vc, ytop - absf(rise) * 0.7, zc), Vector3(w, absf(rise) * 1.4, t), tm)
		if k < AB_N:
			Kit.box(n, "Nariz", Vector3(vc, ytop + 0.006, z0 + dir * (t * k - 0.03)), Vector3(w, 0.012, 0.06), ym)
	var L: float = sqrt(run * run + dy * dy)
	var phi: float = atan2(-dy, run * dir)
	var nrm := Vector3(0, cos(phi), sin(phi))
	if nrm.y < 0.0:
		nrm = -nrm
	var mid := Vector3(vc, (y0 + y1) / 2.0, (z0 + z1) / 2.0)
	# kolisi tunggal: permukaan atas tepat melalui garis nariz
	Kit.add_box_shape(n, mid - nrm * 0.1, Vector3(w, 0.2, L), Vector3(rad_to_deg(phi), 0, 0))
	# longarina dan alas bawah (menutup sisi bawah)
	for sv in [v0 + 0.027, v1 - 0.027]:
		Kit.box(n, "Longarina", Vector3(sv, mid.y, mid.z) - nrm * 0.22, Vector3(0.06, 0.55, L), Kit.mat("metal_dark"), false, Vector3(rad_to_deg(phi), 0, 0))
	Kit.box(n, "AlasBawah", mid - nrm * 0.47, Vector3(w, 0.05, L), Kit.mat("metal_dark"), false, Vector3(rad_to_deg(phi), 0, 0))


static func _ab() -> void:
	var n := Rm.enter("AB")
	# bordes: atas (Y 0, Z 10..12), tengah (Y -3, Z 16,5..18,4); lantai bawah (Y -6) = lantai ruang
	_slab(n, 26.0, 29.6, 10.0, 12.0, 0.0)
	_slab(n, 26.0, 29.6, 16.5, 18.4, -3.0)
	_ab_flight(n, 26.0, 27.5, 12.0, 16.5, 0.0, -3.0)
	_ab_flight(n, 28.1, 29.6, 16.5, 12.0, -3.0, -6.0)
	# pagar: tepi jatuh bordes atas (sisi timur), celah tengah di bordes tengah, tangan rel menyusuri rampa
	Rm.rail(n, Vector3(27.5, 0, 12.0), Vector3(29.6, 0, 12.0), 1.05, true)
	Rm.rail(n, Vector3(27.5, -3.0, 16.5), Vector3(28.1, -3.0, 16.5), 1.05, true, false)
	Rm.hand_slope(n, Vector3(27.5, -0.2, 12.3), Vector3(27.5, -3.0, 16.5))      # mulai 0,3 m di atas rampa: tiang tidak sebidang dengan tiang pagar bordes
	Rm.hand_slope(n, Vector3(28.1, -3.0, 16.5), Vector3(28.1, -6.0, 12.0))
	# pipa vertikal dan kabel sepanjang poros (menembus bordes atas dengan kerah)
	Kit.pipe(n, "PipaPoros", Vector3(26.3, -6.0, 10.16), Vector3(26.3, 3.2, 10.16), 0.08, Kit.mat("metal_light"), false, true)
	Kit.pipe(n, "KabelPoros", Vector3(26.7, -6.0, 10.14), Vector3(26.7, 3.2, 10.14), 0.04, Kit.mat("black"))
	Kit.cyl(n, "KerahPipaPoros", Vector3(26.3, 0.04, 10.16), 0.14, 0.08, Kit.mat("metal_dark"), false, Vector3.ZERO, 14)
	# penanda dek
	Kit.label(n, "DEK A", Vector3(26.02, 1.9, 14.5), 90, 0.012, Color(0.7, 0.88, 1.0), 64)
	Kit.label(n, "▲  KONTROL", Vector3(26.02, 1.35, 14.5), 90, 0.005, Color(0.7, 0.88, 1.0), 64)
	Kit.label(n, "DEK B", Vector3(26.02, -4.1, 14.5), 90, 0.012, Color(1.0, 0.75, 0.35), 64)
	Kit.label(n, "▼  BENGKEL", Vector3(26.02, -4.65, 14.5), 90, 0.005, Color(1.0, 0.75, 0.35), 64)
	Kit.label(n, "-3 m", Vector3(29.58, -2.2, 17.2), -90, 0.01, Color(0.85, 0.9, 0.95), 64)
	# papan bawah: gambar modul B02 (persegi) dan roda C01 (bundar), menghadap lintasan timur yang berakhir di Z 12
	var pb := Kit.node3d(n, "PapanBengkel", Vector3(28.85, -4.0, 10.0), Vector3(0, 0, 0))
	Kit.box(pb, "Pelat", Vector3(0, 0, 0.03), Vector3(2.0, 1.3, 0.06), Kit.mat("black"))
	Kit.label(pb, "BENGKEL  B", Vector3(0, 0.5, 0.068), 0, 0.0042, Color(1.0, 0.75, 0.35), 56)
	Kit.box(pb, "ModulB02", Vector3(-0.5, -0.02, 0.08), Vector3(0.46, 0.46, 0.03), Kit.mat("metal_light"))
	for i in 3:
		Kit.box(pb, "PetakDaya", Vector3(-0.64 + i * 0.14, -0.02, 0.1), Vector3(0.1, 0.34, 0.012), Kit.mat("led_a"))
	Kit.torus(pb, "RodaC01", Vector3(0.5, -0.02, 0.085), 0.23, 0.035, Kit.mat("yellow"), Vector3(90, 0, 0))
	for i in 3:
		Kit.box(pb, "RaioRoda", Vector3(0.5, -0.02, 0.085), Vector3(0.46, 0.03, 0.03), Kit.mat("yellow"), false, Vector3(0, 0, i * 60))
	Kit.label(pb, "MODUL B02", Vector3(-0.5, -0.4, 0.068), 0, 0.0024, Color(0.9, 0.95, 1.0), 40)
	Kit.label(pb, "RODA C01", Vector3(0.5, -0.4, 0.068), 0, 0.0024, Color(0.9, 0.95, 1.0), 40)
	for y in [2.4, -1.5, -3.6, -5.3]:
		Rm.cage("AB", Vector3(27.8, y, 10.05), 0)
	Rm.cage("AB", Vector3(27.8, -2.4, 18.35), 180)
	Rm.lamp("AB", 27.8, 14.0, 0)
	Kit.decal(n, Vector3(29.55, -4.0, 14.5), Vector3.LEFT, Vector2(2.4, 3.0), "streak", 0.0, Color(1, 1, 1, 0.8))
	Kit.decal(n, Vector3(27.8, -5.99, 11.0), Vector3.UP, Vector2(2.4, 1.6), "stain", 0.0, Color(0.5, 0.45, 0.4, 0.7))
	# penanda KONTRAK: tempat pulih CP2 dan sasaran T04
	Rm.nv2_marker("CP2", Vector3(27.8, -6.0, 11.0), {"room": "AB", "yaw": 90.0, "tipe": "cp"})
	Rm.nv2_marker("I_AB_BAWAH", Vector3(27.8, -5.0, 11.0), {"room": "AB", "stand": Vector3(27.8, -6.0, 11.0), "look": Vector3(25.9, -4.7, 11.0), "radius": 2.0})
	Rm.nv2_marker("ST_AB_BORDES_ATAS", Vector3(26.75, 0.0, 11.0), {"room": "AB", "stand": Vector3(26.75, 0.0, 11.6), "look": Vector3(26.75, -0.75, 13.2), "radius": 1.5})
	Rm.nv2_marker("ST_AB_PAPAN_BENGKEL", Vector3(28.85, -4.0, 10.06), {"room": "AB", "stand": Vector3(28.85, -6.0, 11.2), "look": Vector3(28.85, -4.0, 10.06), "radius": 2.0})
	Rm.mark("Marker_CP2", Vector3(27.8, -6.0, 11.0), 90)


static func _bc() -> void:
	var n := Rm.enter("BC")
	var L := Rm.flight_len(2.0)          # 2,70 m
	_slab(n, -29.8, -26.2, 6.0, 8.2, -6.0)
	_slab(n, -29.8, -26.2, 8.2 + L, 14.4, -8.0)
	Rm.flight(n, false, 8.2, 8.2 + L, -29.8, -28.3, -6.0, -8.0)
	Rm.flight(n, false, 8.2 + L, 8.2, -27.7, -26.2, -8.0, -10.0)
	Rm.rail(n, Vector3(-28.3, -6.0, 8.2), Vector3(-26.2, -6.0, 8.2), 1.05, true, false)   # tanpa tiang awal: tiang di (-28.3, 8.2) sudah dibuat hand_slope
	Kit.cyl(n, "Poste", Vector3(-26.2, -6.0 + 0.525, 8.2), 0.025, 1.05, Kit.mat("yellow"), false, Vector3.ZERO, 8)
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
