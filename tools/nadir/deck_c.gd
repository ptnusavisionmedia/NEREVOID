extends RefCounted
## Dek C (catwalk Y = -10, lantai Y = -14): ruang pompa, lorong drainase, hanggar, ruang peluncuran.

const Kit = preload("res://tools/nadir/kit.gd")
const Rm = preload("res://tools/nadir/rooms.gd")
const Dress = preload("res://tools/nadir/dress.gd")

const ST := {"wall": "wall_c", "floor": "floor_c", "stripe": "stripe_c"}
const Y := -14.0


static func define() -> void:
	Rm.room("C01", "RUANG POMPA", -25.6, 2, 22, 18, Y, 7.2, ST)
	Rm.room("C02", "LORONG DRAINASE", -3.0, 9.5, 16, 3, Y, 3.2, ST)
	Rm.room("C03", "HANGGAR", 13.6, 2, 15.4, 20, Y, 7.0, ST)
	Rm.room("C04", "RUANG PELUNCURAN", 29.6, 6, 10, 12, Y, 7.0, ST)
	Rm.room("C05", "AKSES ALAT BERAT", 18.0, -5.2, 6, 6.6, Y, 4.6, ST)
	var seal := [Rm.K_KEDATANGAN, Rm.K_SERANGAN, Rm.K_DAYA, Rm.K_ARSIP]
	Rm.link("C01", "C02", 11.0, 1.8, 2.6, NAN, "door", {"barrier": seal})
	Rm.link("C02", "C03", 11.0, 1.8, 2.6, NAN, "door", {"barrier": seal})
	Rm.link("C03", "C04", 12.0, 1.8, 2.4, NAN, "hatch")
	Rm.link("C03", "C04", 8.6, 2.6, 1.5, Y + 0.9, "window")
	Rm.link("C03", "C04", 15.4, 2.6, 1.5, Y + 0.9, "window")
	Rm.link("C03", "C05", 21.0, 4.5, 3.6, NAN, "gate")
	Rm.window("C01", "N", -8.0, 3.0, 5.0, 1.6)
	Rm.window("C03", "N", 15.6, 2.6, 1.2, 1.8)
	Rm.window("C04", "E", 7.8, 1.4, 1.6, 1.0)
	Rm.window("C04", "E", 16.2, 1.4, 1.6, 1.0)


static func dress() -> void:
	_c01()
	_c02()
	_c03()
	_c04()
	_c05()


# ---------------------------------------------------------------- C01 ruang pompa
static func _c01() -> void:
	var n := Rm.enter("C01")
	var pc := Vector3(-14.6, Y, 11.0)
	Rm.put("C01", "pump_main", pc, 0)
	# catwalk U (Y = -10)
	var cy := -10.0
	Rm.catwalk(n, -25.6, 2.0, -23.6, 20.0, cy)
	Rm.catwalk(n, -23.6, 2.0, -11.5, 4.0, cy)
	Rm.catwalk(n, -23.6, 18.0, -11.5, 20.0, cy)
	for z in [2.4, 7.0, 11.5, 16.0, 19.6]:
		Kit.cyl(n, "Pilar", Vector3(-24.6, (cy + Y) / 2.0, z), 0.13, cy - Y, Kit.mat("yellow"), true, Vector3.ZERO, 10)
	for x in [-20.0, -16.0, -12.0]:
		Kit.cyl(n, "Pilar", Vector3(x, (cy + Y) / 2.0, 3.0), 0.13, cy - Y, Kit.mat("yellow"), true, Vector3.ZERO, 10)
		Kit.cyl(n, "Pilar", Vector3(x, (cy + Y) / 2.0, 19.0), 0.13, cy - Y, Kit.mat("yellow"), true, Vector3.ZERO, 10)
	# pagar sisi dalam catwalk
	Rm.rail(n, Vector3(-23.6, cy, 4.0), Vector3(-23.6, cy, 18.0), 1.05, true)
	Rm.rail(n, Vector3(-23.6, cy, 4.0), Vector3(-11.5, cy, 4.0), 1.05, true)
	Rm.rail(n, Vector3(-23.6, cy, 18.0), Vector3(-11.5, cy, 18.0), 1.05, true)
	# dua tangga ke lantai pompa di sisi berlawanan
	Rm.flight(n, true, -11.5, -5.8, 2.0, 3.5, cy, Y)
	Rm.flight(n, true, -11.5, -5.8, 18.5, 20.0, cy, Y)
	Rm.hand_slope(n, Vector3(-11.5, cy, 3.55), Vector3(-11.5 + Rm.flight_len(4.0), Y, 3.55))
	Rm.hand_slope(n, Vector3(-11.5, cy, 18.45), Vector3(-11.5 + Rm.flight_len(4.0), Y, 18.45))
	# katup tanpa roda di sisi kering, kisi inspeksi besar di seberangnya
	Rm.put("C01", "valve_stem", Vector3(-7.0, Y, 15.2), 0)
	Kit.box(n, "KisiInspeksi", Vector3(-20.5, Y + 0.05, 15.6), Vector3(3.2, 0.1, 3.4), Kit.mat("grate"), true)
	Kit.box(n, "BingkaiKisi", Vector3(-20.5, Y + 0.02, 15.6), Vector3(3.6, 0.05, 3.8), Kit.mat("yellow"))
	Kit.box(n, "Lubang", Vector3(-20.5, Y - 0.2, 15.6), Vector3(3.1, 0.3, 3.3), Kit.mat("black"))
	Kit.omni(n, Vector3(-20.5, Y - 0.1, 15.6), Color(0.3, 0.9, 0.7), 0.8, 4.5)
	# pipa pembuangan dari pompa -> katup -> menembus ke lorong drainase menuju bak penampungan
	var pm := Kit.mat("metal_light")
	Kit.pipe(n, "PipaBuang", Vector3(-14.6, Y + 1.6, 15.2), Vector3(-14.6, Y + 2.7, 15.2), 0.5, pm)
	Kit.pipe(n, "PipaBuang", Vector3(-14.6, Y + 2.7, 15.2), Vector3(-7.0, Y + 2.7, 15.2), 0.3, pm, false, true)
	Kit.pipe(n, "PipaBuang", Vector3(-7.0, Y + 2.7, 15.2), Vector3(-7.0, Y + 2.7, 11.0), 0.3, pm, false, true)
	Kit.pipe(n, "PipaBuang", Vector3(-7.0, Y + 2.7, 11.0), Vector3(-2.7, Y + 2.7, 11.0), 0.3, pm, false, true)
	Kit.pipe(n, "CabangKatup", Vector3(-7.0, Y + 2.7, 15.2), Vector3(-7.0, Y + 1.0, 15.2), 0.1, pm)
	Kit.sph(n, "Siku", Vector3(-7.0, Y + 2.7, 15.2), 0.33, pm)
	Kit.sph(n, "SikuB", Vector3(-7.0, Y + 2.7, 11.0), 0.33, pm)
	Dress.sleeve(n, Vector3(-3.6, Y + 2.7, 11.0), 0.3, false)
	# pipa masuk pompa menuju dinding barat
	Kit.pipe(n, "PipaMasuk", Vector3(-19.4, Y + 1.6, 11.0), Vector3(-25.0, Y + 1.6, 11.0), 0.55, pm, true, true)
	Kit.cyl(n, "FlangeDinding", Vector3(-25.3, Y + 1.6, 11.0), 0.8, 0.14, Kit.mat("metal_dark"), false, Vector3(0, 0, 90), 20)
	# P-03: berakhir di mesin yang harus dihidupkan kembali
	Rm.p03(n, [Vector3(-25.9, -7.6, 14.0), Vector3(-16.4, -7.6, 14.0), Vector3(-16.4, -7.6, 11.8), Vector3(-16.35, Y + 3.6, 11.8)])
	Kit.box(n, "NosleP03", Vector3(-16.1, Y + 3.6, 11.6), Vector3(0.7, 0.42, 0.42), Kit.mat("pipe_p03"), false, Vector3(0, 20, 0))
	Kit.cyl(n, "FlangeP03", Vector3(-16.4, Y + 3.6, 11.8), 0.26, 0.08, Kit.mat("black"), false, Vector3(0, 0, 90), 14)
	Kit.sign_plate(n, "P-03  ▸  MESIN POMPA", Vector3(-24.9, -7.0, 14.0), 90, 1.8, 0.3, Color(1.0, 0.82, 0.1), "black", 0.003)
	# lainnya
	Rm.put("C01", "crate_m", Vector3(-8.5, Y, 4.9), 5)
	Rm.put("C01", "barrel", Vector3(-4.4, Y, 5.2))
	Rm.put("C01", "barrel", Vector3(-4.0, Y, 5.8))
	Rm.put("C01", "cabinet_power", Vector3(-3.88, Y, 8.0), -90)
	Rm.put("C01", "rack_equip", Vector3(-3.95, Y, 14.2), -90)
	Rm.put("C01", "debris_pile", Vector3(-22.0, Y, 5.0), 20)
	Rm.put("C01", "fire_ext", Vector3(-3.7, Y + 0.7, 18.4), -90)
	Rm.put("C01", "cart", Vector3(-20.0, Y, 8.4), 30)
	for i in 4:
		Dress.puddle(n, Vector3(-11.0 + i * 2.2, Y, 14.6 + (i % 2) * 2.0), 2.4)
	# garis air lama pada dinding dan tinggi air pada pompa
	for k in 2:
		var wz: float = 2.0 if k == 0 else 20.0
		Kit.decal(n, Vector3(-14.6, Y + 2.0, wz + (0.01 if k == 0 else -0.01)), Vector3(0, 0, 1 if k == 0 else -1), Vector2(21.0, 0.9), "stain", 0.0, Color(0.1, 0.25, 0.25, 0.8))
	Kit.label(n, "-13 m", Vector3(-12.9, Y + 1.0, 12.84), 0, 0.006, Color(0.6, 1.0, 0.85), 60)
	Kit.label(n, "-12 m", Vector3(-12.9, Y + 2.0, 12.84), 0, 0.006, Color(0.6, 1.0, 0.85), 60)
	Kit.label(n, "-11 m", Vector3(-12.9, Y + 3.0, 12.84), 0, 0.006, Color(0.6, 1.0, 0.85), 60)
	# cahaya
	Kit.omni(n, Vector3(-14.6, Y + 6.0, 11.0), Color(0.55, 1.0, 0.9), 1.5, 16.0, true)
	for x in [-20.0, -12.0, -6.0]:
		Dress.hang_lamp(n, "C01", x, 3.0, cy - 0.3, "cyan", 0)
		Dress.hang_lamp(n, "C01", x, 19.0, cy - 0.3, "cyan", 0)
	Dress.hang_lamp(n, "C01", -24.6, 11.0, cy - 0.3, "cyan", 90)
	Rm.lamp("C01", -14.6, 6.0, 0, "red")
	# lampu kerja pada plinth pompa (menerangi lantai)
	for a in [0.0, 90.0, 180.0, 270.0]:
		var rad := deg_to_rad(a)
		var off := Vector3(sin(rad), 0, cos(rad)) * 2.75
		Rm.cage("C01", pc + off + Vector3(0, 1.4, 0), a)
	for p2 in [Vector3(-7.0, Y + 2.4, 16.0)]:
		Rm.cage("C01", p2, 0)
	# cahaya darurat merah pada badan pompa: bersumber dari lampu indikator (lubang kaca merah), tanpa fixture yang menempel di silinder
	Kit.omni(n, Vector3(-14.6, Y + 3.2, 13.4), Color(1.0, 0.12, 0.07), 1.3, 4.6)
	Rm.cage("C01", Vector3(-3.7, Y + 2.8, 11.0 - 2.0), -90, true)
	for zz in [5.0, 14.5]:
		Rm.cage("C01", Vector3(-24.5, Y + 2.2, zz), 90)
	Dress.pipes_ceiling(n, "C01", true)
	Rm.duct(n, Vector3(-25.0, Y + 6.6, 20.0 - 0.5), Vector3(-4.0, Y + 6.6, 20.0 - 0.5), 0.9, 0.7)
	Kit.sign_plate(n, "C01  RUANG POMPA", Vector3(-6.0, Y + 6.0, 2.04), 0, 2.6, 0.5, Color(0.6, 1.0, 0.9), "black", 0.0045)
	Kit.sign_plate(n, "GERBANG DRAINASE ▸", Vector3(-3.64, Y + 3.5, 11.0), -90, 1.7, 0.3, Color(0.6, 1.0, 0.9), "black", 0.0035)
	Kit.sign_plate(n, "KATUP P-03", Vector3(-7.0, Y + 3.5, 16.2), 180, 1.1, 0.26, Color(1.0, 0.82, 0.1), "black", 0.0032)
	Kit.sign_plate(n, "KISI INSPEKSI", Vector3(-20.5, Y + 2.6, 17.4), 180, 1.2, 0.26, Color(0.6, 1.0, 0.9), "black", 0.0032)
	Rm.mark("Marker_Pompa", pc + Vector3(0, 0, 3.0), 0)
	Rm.mark("Marker_PorosKatup", Vector3(-7.0, Y, 15.8), 0)
	Rm.mark("Marker_KisiInspeksi", Vector3(-20.5, Y, 15.6), 0)
	Rm.mark("Marker_GerbangDrainase", Vector3(-4.2, Y, 11.0), -90)


# ---------------------------------------------------------------- C02 lorong drainase
static func _c02() -> void:
	var n := Rm.enter("C02")
	# pipa pembuangan menyusuri plafon menuju bak penampungan di hanggar
	var pm := Kit.mat("metal_light")
	Kit.pipe(n, "PipaBuang", Vector3(-3.0, Y + 2.7, 11.0), Vector3(13.0, Y + 2.7, 11.0), 0.3, pm, false, true)
	Dress.sleeve(n, Vector3(13.0, Y + 2.7, 11.0), 0.3, false)
	for x in [1.0, 5.0, 9.0]:
		Rm.lamp("C02", x, 11.0, 0, "cyan")
	Rm.cage("C02", Vector3(-2.95, Y + 2.2, 10.1), 90)
	Dress.pipes_ceiling(n, "C02", false)
	# garis air lama (tetap terlihat saat terkuras) dan lumut
	for k in 2:
		var wz: float = 9.5 if k == 0 else 12.5
		Kit.decal(n, Vector3(5.0, Y + 2.2, wz + (0.01 if k == 0 else -0.01)), Vector3(0, 0, 1 if k == 0 else -1), Vector2(15.0, 0.7), "stain", 0.0, Color(0.05, 0.25, 0.2, 0.95))
		Kit.decal(n, Vector3(5.0, Y + 1.0, wz + (0.01 if k == 0 else -0.01)), Vector3(0, 0, 1 if k == 0 else -1), Vector2(15.0, 2.0), "streak", 0.0, Color(0.2, 0.5, 0.4, 0.7))
	for i in 5:
		Dress.puddle(n, Vector3(-1.0 + i * 3.2, Y, 11.0 + (i % 2) * 0.6 - 0.3), 1.8)
	Rm.floor_patch("C02", -3.0, 9.5, 13.0, 12.5, "floor_wet", 0.01)
	Kit.sign_plate(n, "C02  LORONG DRAINASE", Vector3(5.0, Y + 2.7, 9.54), 0, 2.2, 0.3, Color(0.6, 1.0, 0.9), "black", 0.004)
	Kit.sign_plate(n, "HANGGAR ▸", Vector3(10.5, Y + 2.3, 9.54), 0, 1.2, 0.26, Color(0.6, 1.0, 0.9), "black", 0.003)
	# air (kondisi: terisi pada kondisi 0..3; terkuras pada Inspeksi penuh)
	var w := Kit.node3d(n, "Kond_AirDrainase", Vector3(5.0, Y + 1.6, 11.0))
	Kit.kond(w, [Rm.K_KEDATANGAN, Rm.K_SERANGAN, Rm.K_DAYA, Rm.K_ARSIP])
	Kit.box(w, "Air", Vector3.ZERO, Vector3(15.9, 3.1, 2.9), Kit.mat("water"))
	for i in 3:
		Kit.sph(w, "Gelembung", Vector3(-4 + i * 4.5, 1.2, 0.3), 0.08, Kit.mat("bubble"))
	Kit.omni(w, Vector3(10.0, 0.4, 0.0), Color(0.6, 0.9, 0.8), 0.8, 5.0)


# ---------------------------------------------------------------- C03 hanggar
static func _c03() -> void:
	var n := Rm.enter("C03")
	# kolom struktural
	for p in [[16.5, 4.5], [25.5, 4.5], [16.5, 19.5], [25.5, 19.5]]:
		Kit.box(n, "Kolom", Vector3(p[0], Y + 3.5, p[1]), Vector3(1.0, 7.0, 1.0), Kit.mat("concrete"), true)
		for y in [0.4, 3.5, 6.6]:
			Kit.box(n, "CincinKolom", Vector3(p[0], Y + y, p[1]), Vector3(1.14, 0.16, 1.14), Kit.mat("wall_dark"))
		Kit.box(n, "FaixaKolom", Vector3(p[0], Y + 1.2, p[1] + 0.51), Vector3(1.0, 0.8, 0.02), Kit.mat("hazard"))
	# dua kelompok peti besar (jalur pinggir melewatinya)
	Rm.put("C03", "crate_l", Vector3(19.8, Y, 7.0), 8)
	Rm.put("C03", "crate_l", Vector3(22.3, Y, 7.3), -6)
	Rm.put("C03", "crate_m", Vector3(21.0, Y + 1.6, 7.1), 15)
	Rm.put("C03", "crate_m", Vector3(24.8, Y, 7.4), 80)
	Rm.put("C03", "crate_l", Vector3(20.2, Y, 17.0), -10)
	Rm.put("C03", "crate_l", Vector3(22.8, Y, 16.8), 12)
	Rm.put("C03", "crate_s", Vector3(21.4, Y + 1.6, 16.9), 30)
	Rm.put("C03", "crate_m", Vector3(18.0, Y, 17.6), 100)
	# bak penampungan tertutup (ujung pipa pembuangan)
	Kit.box(n, "BakPenampung", Vector3(14.25, Y + 0.5, 5.9), Vector3(1.0, 1.0, 2.2), Kit.mat("metal_dark"), true)
	Kit.box(n, "TutupBak", Vector3(14.25, Y + 1.03, 5.9), Vector3(1.1, 0.06, 2.3), Kit.mat("grate"))
	Kit.box(n, "PalkaBak", Vector3(14.25, Y + 1.08, 5.4), Vector3(0.6, 0.06, 0.6), Kit.mat("yellow"))
	var pm := Kit.mat("metal_light")
	Kit.pipe(n, "PipaBuang", Vector3(13.6, Y + 2.7, 11.0), Vector3(14.25, Y + 2.7, 11.0), 0.3, pm)
	Kit.pipe(n, "PipaBuang", Vector3(14.25, Y + 2.7, 11.0), Vector3(14.25, Y + 2.7, 5.9), 0.3, pm, false, true)
	Kit.pipe(n, "PipaBuang", Vector3(14.25, Y + 2.7, 5.9), Vector3(14.25, Y + 1.1, 5.9), 0.3, pm)
	Kit.sph(n, "SikuB1", Vector3(14.25, Y + 2.7, 11.0), 0.33, pm)
	Kit.sph(n, "SikuB2", Vector3(14.25, Y + 2.7, 5.9), 0.33, pm)
	Kit.sign_plate(n, "BAK PENAMPUNGAN", Vector3(14.25, Y + 1.6, 4.76), 0, 1.4, 0.26, Color(0.6, 1.0, 0.9), "black", 0.003)
	# garis lantai: rute tengah (pendek) dan tepi
	Rm.floor_strip(n, Vector3(14.2, Y, 11.0), Vector3(28.8, Y, 11.0), 0.14, "stripe_c")
	Rm.floor_strip(n, Vector3(14.4, Y, 3.4), Vector3(27.4, Y, 3.4), 0.1, "yellow")
	Rm.floor_strip(n, Vector3(27.4, Y, 3.4), Vector3(27.4, Y, 11.0), 0.1, "yellow")
	Rm.floor_strip(n, Vector3(14.4, Y, 20.6), Vector3(27.4, Y, 20.6), 0.1, "yellow")
	Rm.floor_strip(n, Vector3(27.4, Y, 20.6), Vector3(27.4, Y, 11.0), 0.1, "yellow")
	Rm.floor_patch("C03", 27.2, 9.6, 28.9, 14.4, "hazard", 0.014)
	# perlengkapan: kereta, selang, tabung, peralatan di dinding barat/selatan
	Rm.put("C03", "workbench", Vector3(21.0, Y, 21.58), 180)
	Rm.put("C03", "cabinet_power", Vector3(14.1, Y, 8.6), 90)
	Rm.put("C03", "cabinet_power", Vector3(14.1, Y, 14.2), 90)
	Rm.put("C03", "rack_equip", Vector3(14.2, Y, 17.8), 90)
	Rm.put("C03", "barrel", Vector3(23.4, Y, 20.9))
	Rm.put("C03", "barrel", Vector3(24.0, Y, 21.1))
	Rm.put("C03", "cart", Vector3(26.2, Y, 19.4), 70)
	Rm.put("C03", "debris_pile", Vector3(23.9, Y, 9.2), 20)
	Rm.put("C03", "fire_ext", Vector3(14.0, Y + 0.7, 20.8), 90)
	Rm.put("C03", "med_box", Vector3(13.9, Y + 1.4, 12.8), 90)
	for i in 3:
		Kit.pipe(n, "Selang", Vector3(17.0, Y + 0.05, 21.0 - i * 0.15), Vector3(19.5, Y + 0.05, 19.0 - i * 0.3), 0.045, Kit.mat("black"))
	# P-03 tidak lagi di sini; tanda orientasi besar
	Kit.sign_plate(n, "C03  HANGGAR", Vector3(21.0, Y + 6.0, 21.96), 180, 3.0, 0.6, Color(0.6, 1.0, 0.9), "black", 0.0055)
	Kit.sign_plate(n, "PALKA  ▸", Vector3(28.9, Y + 3.7, 12.0), -90, 1.4, 0.34, Color(1.0, 0.82, 0.2), "black", 0.0035)
	Kit.sign_plate(n, "PERAWATAN ALAT BERAT\nJALUR KHUSUS", Vector3(21.0, Y + 4.6, 1.96), 0, 2.4, 0.5, Color(1.0, 0.45, 0.3), "black", 0.0035)
	Kit.sign_plate(n, "◂ RUTE PINGGIR", Vector3(14.2, Y + 2.8, 3.0), 90, 1.0, 0.26, Color(1.0, 0.82, 0.2), "black", 0.0032)
	# cahaya kerja (digantung agar lantai terang)
	for x in [17.0, 22.0, 27.0]:
		Dress.hang_lamp(n, "C03", x, 8.8, Y + 4.4, "cyan", 0)
		Dress.hang_lamp(n, "C03", x, 14.4, Y + 4.4, "cyan", 0)
		Dress.hang_lamp(n, "C03", x, 19.5, Y + 4.4, "cyan", 0)
	Rm.cage("C03", Vector3(14.0 + 0.1, Y + 3.2, 11.0 - 3.0), 90)
	Rm.cage("C03", Vector3(14.0 + 0.1, Y + 3.2, 11.0 + 3.0), 90)
	Rm.cage("C03", Vector3(28.95, Y + 3.0, 4.5), -90, true)
	Rm.cage("C03", Vector3(28.95, Y + 3.0, 19.5), -90, true)
	Dress.pipes_ceiling(n, "C03", true)
	Rm.duct(n, Vector3(13.8, Y + 6.5, 3.2), Vector3(28.8, Y + 6.5, 3.2), 1.0, 0.7)
	Rm.mark("Marker_Monster_Tank_Jalur", Vector3(21.0, Y, 3.4), 180)
	Rm.mark("Marker_Palka", Vector3(28.7, Y, 12.0), -90)
	Rm.mark("Marker_BakPenampung", Vector3(14.25, Y + 1.1, 5.9), 0)


# ---------------------------------------------------------------- C04 ruang peluncuran
static func _c04() -> void:
	var n := Rm.enter("C04")
	var sc := Vector3(34.4, Y, 12.0)
	# rel peluncuran + dudukan (cradle)
	Kit.box(n, "Rel1", Vector3(35.0, Y + 0.06, 11.2), Vector3(9.0, 0.12, 0.14), Kit.mat("metal"))
	Kit.box(n, "Rel2", Vector3(35.0, Y + 0.06, 12.8), Vector3(9.0, 0.12, 0.14), Kit.mat("metal"))
	for i in 10:
		Kit.box(n, "Bantalan", Vector3(30.6 + i * 0.9, Y + 0.02, 12.0), Vector3(0.28, 0.05, 2.0), Kit.mat("wall_dark"))
	Kit.box(n, "Cradle1", Vector3(34.4, Y + 0.45, 10.9), Vector3(7.4, 0.3, 0.3), Kit.mat("yellow"))
	Kit.box(n, "Cradle2", Vector3(34.4, Y + 0.45, 13.1), Vector3(7.4, 0.3, 0.3), Kit.mat("yellow"))
	for x in [31.8, 34.4, 37.0]:
		Kit.box(n, "CradlePe", Vector3(x, Y + 0.25, 10.9), Vector3(0.3, 0.5, 0.3), Kit.mat("metal_dark"))
		Kit.box(n, "CradlePe", Vector3(x, Y + 0.25, 13.1), Vector3(0.3, 0.5, 0.3), Kit.mat("metal_dark"))
	Rm.put("C04", "sub_mini", sc + Vector3(0, 0.25, 0), 0)
	# gerbang luar (tertutup), motor gerbang dengan soket aktuator
	Kit.begin_body(n, "ColGerbang")
	Kit.box(n, "Gerbang", Vector3(39.35, Y + 2.4, 12.0), Vector3(0.4, 4.8, 5.4), Kit.mat("metal_dark"), true)
	Kit.end_body()
	Kit.box(n, "GerbangArmasi", Vector3(39.13, Y + 2.4, 12.0), Vector3(0.05, 4.4, 5.0), Kit.mat("metal_light"))
	for i in 3:
		Kit.box(n, "GerbangRusuk", Vector3(39.1, Y + 0.9 + i * 1.5, 12.0), Vector3(0.08, 0.16, 5.0), Kit.mat("wall_dark"))
	Kit.box(n, "GerbangHazard", Vector3(39.12, Y + 0.35, 12.0), Vector3(0.04, 0.5, 5.0), Kit.mat("hazard"))
	for sz in [-1, 1]:
		Kit.torus(n, "RodaGerbang", Vector3(39.08, Y + 2.2, 12.0 + sz * 1.6), 0.4, 0.035, Kit.mat("yellow"), Vector3(0, 0, 90))
	Kit.box(n, "MotorGerbang", Vector3(38.9, Y + 1.0, 8.6), Vector3(0.9, 1.8, 1.2), Kit.mat("yellow"), true)
	Kit.cyl(n, "SoketAktuator", Vector3(38.42, Y + 1.1, 8.6), 0.24, 0.1, Kit.mat("black"), false, Vector3(0, 0, 90), 6)
	Kit.cyl(n, "SoketRing", Vector3(38.45, Y + 1.1, 8.6), 0.3, 0.06, Kit.mat("metal"), false, Vector3(0, 0, 90), 6)
	Kit.box(n, "SoketLED", Vector3(38.42, Y + 1.7, 8.6), Vector3(0.04, 0.12, 0.12), Kit.mat("led_r"))
	Kit.sign_plate(n, "SOKET AKTUATOR  AKT", Vector3(38.4, Y + 2.3, 8.6), -90, 1.3, 0.26, Color(1.0, 0.82, 0.2), "black", 0.003)
	# panel peluncuran dan tuas (di seberang palka)
	Rm.put("C04", "console_seg", Vector3(38.7, Y, 15.8), -90)
	var lv := Kit.node3d(n, "TuasPeluncuran", Vector3(38.5, Y + 1.25, 15.8))
	Kit.box(lv, "Dasar", Vector3.ZERO, Vector3(0.2, 0.08, 0.2), Kit.mat("metal_dark"))
	Kit.box(lv, "Tuas", Vector3(0, 0.17, 0), Vector3(0.04, 0.34, 0.04), Kit.mat("metal"), false, Vector3(0, 0, 24))
	Kit.sph(lv, "Knop", Vector3(-0.07, 0.36, 0), 0.04, Kit.mat("led_r"))
	Kit.sign_plate(n, "PELUNCURAN", Vector3(39.2, Y + 2.2, 15.8), -90, 1.3, 0.28, Color(1.0, 0.45, 0.3), "black", 0.0032)
	# palka kapal (landmark): disorot lampu kerja
	Dress.hang_lamp(n, "C04", 33.0, 9.6, Y + 5.0, "", 0)
	Dress.hang_lamp(n, "C04", 36.0, 14.4, Y + 5.0, "", 0)
	Kit.spot(n, Vector3(33.0, Y + 6.2, 8.0), Vector3(34.0, Y + 3.3, 12.0), Color(1.0, 0.95, 0.85), 4.0, 12.0, 38.0, true)
	Kit.spot(n, Vector3(36.0, Y + 6.2, 16.0), Vector3(34.5, Y + 2.0, 12.0), Color(0.85, 0.95, 1.0), 3.0, 12.0, 38.0, false)
	Rm.cage("C04", Vector3(29.65, Y + 3.0, 7.0), 90)
	Rm.cage("C04", Vector3(29.65, Y + 3.0, 17.0), 90)
	Dress.pipes_ceiling(n, "C04", true)
	Kit.decal(n, Vector3(34.4, Y + 0.02, 12.0), Vector3.UP, Vector2(8.0, 5.0), "stain", 0.0, Color(0.1, 0.14, 0.16, 0.7))
	Rm.put("C04", "barrel", Vector3(31.0, Y, 6.8))
	Rm.put("C04", "crate_m", Vector3(31.4, Y, 16.9), 20)
	Kit.sign_plate(n, "C04  RUANG PELUNCURAN", Vector3(34.4, Y + 6.0, 17.96), 180, 2.8, 0.5, Color(0.6, 1.0, 0.9), "black", 0.005)
	Rm.mark("Marker_KapalSelam", sc, 0)
	Rm.mark("Marker_PalkaKapal", sc + Vector3(-0.6, 3.7, 0), 0)
	Rm.mark("Marker_SoketAktuator", Vector3(38.1, Y + 1.1, 8.6), -90)
	Rm.mark("Marker_PanelPeluncuran", Vector3(38.1, Y + 1.0, 15.8), -90)
	Rm.mark("Marker_TuasPeluncuran", Vector3(38.3, Y + 1.25, 15.8), -90)
	Rm.mark("Marker_GerbangLuar", Vector3(38.8, Y, 12.0), -90)


# ---------------------------------------------------------------- C05 akses alat berat
static func _c05() -> void:
	var n := Rm.enter("C05")
	Rm.floor_strip(n, Vector3(19.0, Y, -2.0), Vector3(23.0, Y, -2.0), 0.14, "yellow")
	Rm.floor_patch("C05", 19.0, -4.6, 23.0, 1.0, "hazard", 0.014)
	for sx in [18.7, 23.3]:
		Kit.box(n, "RelTank", Vector3(sx, Y + 0.05, -2.0), Vector3(0.14, 0.1, 6.4), Kit.mat("metal"))
	Rm.put("C05", "crate_l", Vector3(18.9, Y, -4.2), 10)
	Rm.put("C05", "barrel", Vector3(23.3, Y, -4.6))
	Rm.put("C05", "debris_pile", Vector3(22.8, Y, -3.2), 30)
	Rm.lamp("C05", 21.0, -3.0, 0, "red")
	Rm.cage("C05", Vector3(21.0, Y + 3.2, -5.15), 0, true)
	Dress.pipes_ceiling(n, "C05", false)
	Kit.sign_plate(n, "AKSES ALAT BERAT  -  DILARANG", Vector3(21.0, Y + 3.6, 1.34), 180, 2.6, 0.4, Color(1.0, 0.4, 0.3), "black", 0.0035)
	Rm.mark("Marker_Monster_Tank", Vector3(21.0, Y, -3.2), 180)
