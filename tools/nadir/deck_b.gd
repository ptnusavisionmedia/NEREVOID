extends RefCounted
## Dek B (Y = -6): bengkel, distribusi daya, laboratorium, arsip, gudang, sel subjek.

const Kit = preload("res://tools/nadir/kit.gd")
const Rm = preload("res://tools/nadir/rooms.gd")
const Dress = preload("res://tools/nadir/dress.gd")

const ST := {"wall": "wall_b", "floor": "floor_b", "stripe": "stripe_b"}
const Y := -6.0


static func define() -> void:
	Rm.room("B01", "BENGKEL", 9.4, 8, 16, 12, Y, 4.4, ST)
	Rm.room("B02", "DISTRIBUSI DAYA", 0.8, 11, 8, 6, Y, 3.4, ST)
	Rm.room("B03", "LABORATORIUM", -21.8, 6, 22, 16, Y, 5.0, ST)
	Rm.room("B04", "ARSIP", -21.8, -2.6, 8, 8, Y, 3.4, ST)
	Rm.room("B05", "GUDANG AKTUATOR", -32.4, -2.6, 10, 8, Y, 3.8, ST)
	Rm.room("B06", "SEL SUBJEK BERAT", -32.4, 15, 10, 8, Y, 4.4, ST)
	Rm.link("B01", "B02", 14.0)
	Rm.link("B02", "B03", 14.0, 1.8, 2.6, NAN, "door", {"barrier": [Rm.K_KEDATANGAN, Rm.K_SERANGAN]})
	Rm.link("B03", "B04", -17.8)
	Rm.link("B04", "B05", 0.2, 1.8, 2.6, NAN, "door", {"barrier": [Rm.K_KEDATANGAN, Rm.K_SERANGAN, Rm.K_DAYA]})
	Rm.link("B03", "B06", 18.5, 3.0, 2.3, Y + 0.9, "window")
	Rm.window("B03", "N", -4.0, 3.2, 1.1, 1.6)
	Rm.window("B06", "S", -27.4, 2.4, 1.2, 1.2)


static func dress() -> void:
	_b01()
	_b02()
	_b03()
	_b04()
	_b05()
	_b06()


## barang misi: dipertahankan sebagai node terpisah (tidak digabung) agar bisa disembunyikan saat diambil
static func _item(n: Node3D, item_id: String) -> void:
	Kit.kond(n, [Rm.K_KEDATANGAN, Rm.K_SERANGAN, Rm.K_DAYA, Rm.K_ARSIP, Rm.K_INSPEKSI])
	n.set_meta("item", item_id)


static func _power_module(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var g := Kit.node3d(parent, "ModulDaya", pos, Vector3(0, yaw, 0))
	_item(g, "modul_daya")
	Kit.box(g, "Corpo", Vector3(0, 0.18, 0), Vector3(0.5, 0.36, 0.7), Kit.mat("yellow"))
	Kit.box(g, "Alca", Vector3(0, 0.38, 0), Vector3(0.3, 0.05, 0.05), Kit.mat("black"))
	Kit.box(g, "Muka", Vector3(0, 0.18, 0.36), Vector3(0.4, 0.26, 0.02), Kit.mat("black"))
	Kit.box(g, "LED", Vector3(0.12, 0.26, 0.375), Vector3(0.05, 0.05, 0.01), Kit.mat("led_g"))
	Kit.box(g, "LED2", Vector3(-0.12, 0.26, 0.375), Vector3(0.05, 0.05, 0.01), Kit.mat("led_a"))
	Kit.box(g, "Soket", Vector3(0, 0.1, 0.375), Vector3(0.16, 0.08, 0.01), Kit.mat("metal"))
	Kit.box(g, "Etiket", Vector3(0, 0.3, 0.37), Vector3(0.18, 0.05, 0.006), Kit.mat("paper"))


static func _stand(parent: Node3D, pos: Vector3, yaw: float, label: String) -> Node3D:
	var g := Kit.node3d(parent, "Dudukan_" + label.substr(0, 6).replace(" ", "_"), pos, Vector3(0, yaw, 0))
	Kit.begin_body(g, "Col")
	Kit.box(g, "Dudukan", Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 0.7), Kit.mat("metal_dark"), true)
	Kit.end_body()
	Kit.box(g, "Tampo", Vector3(0, 0.92, 0), Vector3(1.0, 0.06, 0.8), Kit.mat("yellow"))
	Kit.box(g, "FaixaHazard", Vector3(0, 0.3, 0.355), Vector3(0.9, 0.3, 0.012), Kit.mat("hazard"))
	Kit.cyl(g, "TiangPapan", Vector3(0, 1.2, -0.3), 0.02, 0.5, Kit.mat("metal"), false, Vector3.ZERO, 8)
	Kit.sign_plate(g, label, Vector3(0, 1.5, -0.3), 0, 1.1, 0.3, Color(1.0, 0.8, 0.3), "black", 0.0028)
	return g


# ---------------------------------------------------------------- B01 bengkel
static func _b01() -> void:
	var n := Rm.enter("B01")
	Rm.put("B01", "workbench", Vector3(14.0, Y, 8.42), 0)
	Rm.put("B01", "workbench", Vector3(20.8, Y, 8.42), 0)
	Rm.put("B01", "motor_block", Vector3(17.4, Y, 14.8), 0)
	Rm.floor_patch("B01", 14.9, 13.2, 19.9, 16.4, "hazard", 0.014)
	# dudukan modul daya dan roda katup di sepanjang jalur masuk
	var st1 := _stand(n, Vector3(22.8, Y, 17.6), 180, "DUDUKAN MODUL DAYA")
	_power_module(n, Vector3(22.8, Y + 0.95, 17.6), 180)
	var st2 := _stand(n, Vector3(19.4, Y, 19.4), 180, "DUDUKAN RODA KATUP")
	_item(Rm.put("B01", "valve_wheel", Vector3(19.4, Y + 1.25, 19.2), 0), "roda_katup")
	Rm.put("B01", "shelf_unit", Vector3(12.0, Y, 19.68), 180)
	Rm.put("B01", "shelf_unit", Vector3(15.4, Y, 19.68), 180)
	Rm.put("B01", "crate_m", Vector3(24.4, Y, 19.0), 100)
	Rm.put("B01", "crate_s", Vector3(24.7, Y, 17.6), 80)
	Rm.put("B01", "barrel", Vector3(10.3, Y, 19.2))
	Rm.put("B01", "barrel", Vector3(10.9, Y, 19.45))
	Rm.put("B01", "debris_pile", Vector3(10.4, Y, 9.3), 20)
	Rm.put("B01", "cabinet_power", Vector3(25.12, Y, 9.2), -90)
	Rm.put("B01", "fire_ext", Vector3(25.3, Y + 0.7, 14.8), -90)
	Rm.put("B01", "cart", Vector3(21.5, Y, 10.3), 20)
	Rm.put("B01", "chair", Vector3(14.2, Y, 9.8), 190)
	# lampu: kuning natrium; kerja di bangku
	for x in [12.4, 17.4, 22.4]:
		Rm.lamp("B01", x, 10.8, 0, "warm")
		Rm.lamp("B01", x, 17.8, 0, "warm")
	Rm.cage("B01", Vector3(14.0, Y + 2.6, 8.05), 0)
	Rm.cage("B01", Vector3(20.8, Y + 2.6, 8.05), 0)
	Rm.duct(n, Vector3(9.6, Y + 4.0, 9.0), Vector3(25.2, Y + 4.0, 9.0), 0.7, 0.5)
	Dress.pipes_ceiling(n, "B01", true)
	# trilho derek tambahan, tumpahan minyak
	for i in 4:
		Kit.decal(n, Vector3(13.5 + i * 2.7, Y, 13.0 + i * 0.5), Vector3.UP, Vector2(1.6, 1.2), "stain", 20.0 * i, Color(0.04, 0.04, 0.04, 0.9))
	Dress.puddle(n, Vector3(17.0, Y, 17.6), 1.6)
	Kit.sign_plate(n, "B01  BENGKEL", Vector3(17.4, Y + 3.5, 8.04), 0, 2.2, 0.4, Color(1.0, 0.8, 0.4), "black", 0.005)
	Kit.sign_plate(n, "PANEL DAYA  ◂", Vector3(9.46 + 0.0, Y + 3.0, 14.0), 90, 1.6, 0.3, Color(1.0, 0.8, 0.4), "black", 0.0035)
	Kit.sign_plate(n, "TANGGA AB  ▸  A", Vector3(25.34, Y + 3.0, 14.0), -90, 1.8, 0.3, Color(0.7, 0.9, 1.0), "black", 0.0035)
	Rm.mark("Marker_ModulDaya", Vector3(22.8, Y + 0.98, 17.6), 180)
	Rm.mark("Marker_RodaKatup", Vector3(19.4, Y + 1.25, 19.2), 180)
	Rm.mark("Marker_Monster_Pendengar", Vector3(12.0, Y, 17.0), -90)


# ---------------------------------------------------------------- B02 distribusi daya
static func _b02() -> void:
	var n := Rm.enter("B02")
	Rm.floor_patch("B02", 0.8, 11.0, 8.8, 13.55, "grate", 0.016)
	Rm.floor_patch("B02", 0.8, 14.75, 8.8, 17.0, "rubber", 0.016)
	for x in [3.2, 4.3, 5.9, 6.6]:
		Rm.put("B02", "rack_equip", Vector3(x, Y, 14.2), 0)
	Rm.put("B02", "cabinet_power", Vector3(1.5, Y, 11.28), 0)
	Rm.put("B02", "cabinet_power", Vector3(2.6, Y, 11.28), 0)
	Rm.put("B02", "cabinet_power", Vector3(7.8, Y, 11.28), 0)
	Rm.put("B02", "debris_pile", Vector3(8.0, Y, 16.4), 20)
	# kabel daya dari kabinet menuju pintu lab, dan cabang ke hanggar
	var cy := Y + 2.9
	for i in 3:
		var o := i * 0.08
		Kit.pipe(n, "KabelDaya", Vector3(1.5, Y + 2.0, 11.5 + o), Vector3(1.5, cy + o, 11.5 + o), 0.035, Kit.mat("black"))
		Kit.pipe(n, "KabelDaya", Vector3(1.5, cy + o, 11.5 + o), Vector3(0.95, cy + o, 14.0 - 0.1 + o), 0.035, Kit.mat("black"))
	Kit.pipe(n, "KabelCabang", Vector3(2.6, Y + 2.0, 11.5), Vector3(2.6, cy + 0.2, 11.5), 0.04, Kit.mat("black"))
	Kit.pipe(n, "KabelCabang", Vector3(2.6, cy + 0.2, 11.5), Vector3(8.4, cy + 0.2, 11.5), 0.04, Kit.mat("black"))
	Kit.pipe(n, "KabelCabang", Vector3(8.4, cy + 0.2, 11.5), Vector3(8.4, Y + 0.2, 11.5), 0.04, Kit.mat("black"))
	Kit.sign_plate(n, "HANGGAR  C", Vector3(5.8, cy + 0.55, 11.35), 0, 1.0, 0.22, Color(0.6, 1.0, 0.9), "black", 0.003)
	Rm.lamp("B02", 2.4, 12.4, 0, "warm")
	Rm.lamp("B02", 6.4, 12.4, 0, "warm")
	Rm.lamp("B02", 4.4, 15.9, 0, "warm")
	Rm.lamp("B02", 0.9 + 0.1, 14.0, 90, "red")
	Dress.pipes_ceiling(n, "B02", true)
	Kit.sign_plate(n, "JALUR LANGSUNG\nLANTAI KISI", Vector3(8.5, Y + 2.2, 11.04), 0, 1.4, 0.4, Color(1.0, 0.8, 0.4), "black", 0.003)
	Kit.sign_plate(n, "JALUR KARET\nTERISOLASI", Vector3(8.5, Y + 2.2, 16.96), 180, 1.4, 0.4, Color(1.0, 0.8, 0.4), "black", 0.003)
	Rm.mark("Marker_PanelDaya", Vector3(2.0, Y, 12.0), 180)


# ---------------------------------------------------------------- B03 laboratorium
static func _b03() -> void:
	var n := Rm.enter("B03")
	# partisi kaca galeri observasi (x = -5.8), dengan celah jebol z 12.6..16.6
	var px := -5.8
	var segs := [[6.0, 12.6], [16.6, 22.0]]
	for sg in segs:
		var z0: float = sg[0]
		var z1: float = sg[1]
		Kit.box(n, "PartisiBawah", Vector3(px, Y + 0.5, (z0 + z1) / 2.0), Vector3(0.2, 1.0, z1 - z0), Kit.mat("wall_dark"), true)
		var z := z0
		while z < z1 - 0.01:
			var w := minf(2.0, z1 - z)
			var broken: bool = (absf(z - 10.6) < 0.1 or absf(z - 16.6) < 0.1)
			var gh := 1.4 if broken else 2.6
			Kit.box(n, "Kaca", Vector3(px, Y + 1.0 + gh / 2.0, z + w / 2.0), Vector3(0.06, gh, w - 0.06), Kit.mat("glass_dirty"), true)
			Kit.box(n, "Tiang", Vector3(px, Y + 2.4, z), Vector3(0.14, 4.8, 0.14), Kit.mat("metal_dark"))
			z += w
	Kit.box(n, "TiangUjungA", Vector3(px, Y + 2.4, 12.6), Vector3(0.14, 4.8, 0.14), Kit.mat("metal_dark"))
	Kit.box(n, "TiangUjungB", Vector3(px, Y + 2.4, 16.6), Vector3(0.14, 4.8, 0.14), Kit.mat("metal_dark"))
	Kit.box(n, "BalokAtas", Vector3(px, Y + 3.8, 14.0), Vector3(0.2, 0.2, 16.0), Kit.mat("metal_dark"))
	# kaca berserakan ke sisi galeri observasi
	Rm.put("B03", "shards", Vector3(-3.6, Y, 13.4), 10)
	Rm.put("B03", "shards", Vector3(-4.3, Y, 16.0), 70)
	Rm.put("B03", "shards", Vector3(-2.2, Y, 11.6), 140)
	Rm.put("B03", "shards", Vector3(-6.4, Y, 14.6), 30)
	Rm.put("B03", "shards", Vector3(-7.6, Y, 15.2), 100)
	# galeri: terminal rekaman + kartu, konsol menghadap kaca
	Rm.put("B03", "terminal_rec", Vector3(-2.2, Y, 6.5), 0)
	var card := Kit.node3d(n, "KartuPeneliti", Vector3(-2.35, Y + 1.1, 6.72), Vector3(-12, 20, 0))
	_item(card, "kartu")
	Kit.box(card, "Kartu", Vector3.ZERO, Vector3(0.09, 0.006, 0.058), Kit.mat("yellow"))
	Kit.box(card, "Pita", Vector3(0.0, 0.004, 0.0), Vector3(0.09, 0.002, 0.012), Kit.mat("led_g"))
	Kit.box(card, "Foto", Vector3(-0.026, 0.004, -0.008), Vector3(0.022, 0.002, 0.026), Kit.mat("paper"))
	Rm.put("B03", "console_seg", Vector3(-2.6, Y, 9.6), -90)
	Rm.put("B03", "console_seg", Vector3(-2.6, Y, 18.8), -90)
	Rm.put("B03", "chair", Vector3(-1.5, Y, 9.6), -80)
	Rm.put("B03", "rack_equip", Vector3(-4.4, Y, 20.8), 150, Vector3(0, 0, 22))  # rak terseret arus
	Rm.put("B03", "cabinet_power", Vector3(0.0 - 0.28 + 0.0, Y, 20.0), -90)
	# empat tangki
	Rm.put("B03", "tank_l_broken", Vector3(-12.3, Y, 18.6), 0)
	Rm.put("B03", "tank_m", Vector3(-17.8, Y, 19.6), 0)
	Rm.put("B03", "tank_s", Vector3(-20.7, Y, 11.0), 0)
	Rm.put("B03", "tank_s", Vector3(-8.4, Y, 7.6), 0)
	# pulau alat
	Rm.put("B03", "workbench", Vector3(-13.0, Y, 10.9), 0)
	Rm.put("B03", "workbench", Vector3(-13.0, Y, 12.1), 180)
	Rm.put("B03", "rack_equip", Vector3(-15.1, Y, 11.5), 90)
	Rm.put("B03", "chair", Vector3(-14.5, Y, 13.2), 40, Vector3(0, 0, 70))
	# pipa besar pemutus pandangan + panel pecah
	Kit.cyl(n, "PipaBesar", Vector3(-9.0, Y + 2.5, 11.4), 0.5, 5.0, Kit.mat("wall_c"), true, Vector3.ZERO, 20)
	for y in [0.6, 2.4, 4.2]:
		Kit.cyl(n, "FlangePipa", Vector3(-9.0, Y + y, 11.4), 0.62, 0.14, Kit.mat("metal_dark"), false, Vector3.ZERO, 20)
	Kit.box(n, "PanelPecah", Vector3(-7.4, Y + 1.5, 6.4), Vector3(1.8, 2.6, 0.12), Kit.mat("metal_light"), true, Vector3(14, 8, 0))
	Kit.box(n, "PanelPecahB", Vector3(-8.4, Y + 0.6, 6.7), Vector3(0.9, 1.2, 0.08), Kit.mat("metal_dark"), false, Vector3(70, 20, 0))
	# jejak benturan: seretan cairan dan goresan menuju koridor
	for i in 7:
		var t := i / 6.0
		var p := Vector3(lerpf(-11.0, 0.0, t), Y, lerpf(17.0, 14.0, t))
		Kit.decal(n, p, Vector3.UP, Vector2(2.4, 1.1), "stain", -14.0, Color(0.15, 0.55, 0.45, 0.85))
	Dress.puddle(n, Vector3(-14.5, Y, 16.2), 3.4)
	Dress.puddle(n, Vector3(-9.5, Y, 14.2), 2.2)
	Rm.floor_patch("B03", -16.0, 15.8, -8.5, 21.8, "floor_wet", 0.01)
	Rm.put("B03", "debris_pile", Vector3(-9.5, Y, 20.6), 70)
	Rm.put("B03", "debris_pile", Vector3(-4.8, Y, 7.4), 10)
	Rm.put("B03", "med_box", Vector3(-0.1 - 0.2, Y + 1.5, 11.4), -90)
	# P-03: patah dekat tangki pertama (tangki kecil utara)
	var ym := Kit.mat("pipe_p03")
	Kit.pipe(n, "P03Patah", Vector3(-8.4, Y + 4.55, 7.6), Vector3(-8.4, Y + 5.0 - 0.2, 7.6), 0.12, ym)
	Kit.pipe(n, "P03Patah", Vector3(-8.4, Y + 4.55, 7.6), Vector3(-9.3, Y + 4.1, 7.0), 0.12, ym, false)
	Kit.decal(n, Vector3(-8.4, Y + 4.0, 6.02), Vector3(0, 0, 1), Vector2(1.0, 2.4), "streak", 0.0, Color(0.15, 0.5, 0.4, 0.9))
	Rm.p03(n, [Vector3(-11.4, Y + 3.0, 6.45), Vector3(-15.5, Y + 3.0, 6.45)])
	Kit.sph(n, "BocorP03", Vector3(-10.0, Y + 4.1, 6.8), 0.14, Kit.mat("liquid"))
	Dress.sleeve(n, Vector3(-15.5, Y + 3.0, 6.0), 0.12, true)
	# lampu: sian lab, merah darurat di titik jebol
	Rm.lamps_line("B03", Vector2(-18.0, 8.0), Vector2(-9.0, 8.0), 3, 0, "cyan")
	Rm.lamps_line("B03", Vector2(-18.0, 20.0), Vector2(-9.0, 20.0), 3, 0, "cyan")
	Rm.lamp("B03", -14.0, 14.0, 90, "cyan")
	Rm.lamp("B03", -5.0, 14.0, 90, "red")
	Rm.lamp("B03", -2.5, 8.0, 0, "cyan")
	Rm.lamp("B03", -2.5, 20.0, 0, "cyan")
	Rm.cage("B03", Vector3(-5.7, Y + 3.6, 12.4), 90, true)
	Rm.cage("B03", Vector3(-5.7, Y + 3.6, 16.8), 90, true)
	Kit.omni(n, Vector3(-12.0, Y + 4.4, 14.0), Color(0.5, 1.0, 0.85), 1.1, 13.0, true)
	Dress.pipes_ceiling(n, "B03", true)
	Rm.duct(n, Vector3(-21.0, Y + 4.55, 14.0), Vector3(-6.4, Y + 4.55, 14.0), 0.9, 0.5)
	Kit.sign_plate(n, "B03  LABORATORIUM OBSERVASI", Vector3(-2.7, Y + 4.0, 6.04), 0, 2.6, 0.4, Color(0.6, 1.0, 0.9), "black", 0.0045)
	Kit.sign_plate(n, "ARSIP ▲", Vector3(-17.8, Y + 3.4, 6.04), 0, 1.0, 0.3, Color(1.0, 0.8, 0.4), "black", 0.0035)
	Kit.sign_plate(n, "RUANG SUBJEK BERAT  ◂  AKSES DITUTUP", Vector3(-21.7, Y + 3.3, 18.5), 90, 2.4, 0.3, Color(1.0, 0.4, 0.3), "black", 0.003)
	Rm.mark("Marker_TerminalRekaman", Vector3(-2.2, Y, 7.4), 180)
	Rm.mark("Marker_Kartu", Vector3(-2.35, Y + 1.12, 6.72), 180)
	Rm.mark("Marker_Monster_Cepat", Vector3(-20.0, Y, 14.2), -90)


# ---------------------------------------------------------------- B04 arsip
static func _b04() -> void:
	var n := Rm.enter("B04")
	var sp := Vector3(-17.8, Y, -2.14)
	Rm.put("B04", "safe_body", sp, 0)
	var dc := Rm.put("B04", "safe_door_closed", sp, 0)
	Kit.kond(dc, [Rm.K_KEDATANGAN, Rm.K_SERANGAN, Rm.K_DAYA])
	var dop := Rm.put("B04", "safe_door_open", sp, 0)
	Kit.kond(dop, [Rm.K_ARSIP, Rm.K_INSPEKSI])
	_item(Rm.put("B04", "case_hard", sp + Vector3(0.1, 1.12, 0.0), 12), "koper")
	Kit.box(n, "RelPintu", Vector3(-17.8, Y + 0.01, -1.4), Vector3(3.0, 0.02, 0.1), Kit.mat("metal"))
	Kit.box(n, "RelPintuB", Vector3(-17.8, Y + 0.01, -1.1), Vector3(3.0, 0.02, 0.1), Kit.mat("metal"))
	Rm.put("B04", "shelf_unit", Vector3(-14.15, Y, 1.4), -90)
	Rm.put("B04", "shelf_unit", Vector3(-14.15, Y, 3.6), -90)
	# meja dokumen
	Kit.box(n, "Meja", Vector3(-19.4, Y + 0.76, 3.1), Vector3(1.8, 0.06, 0.9), Kit.mat("wood"), true)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			Kit.box(n, "KakiMeja", Vector3(-19.4 + sx * 0.8, Y + 0.38, 3.1 + sz * 0.38), Vector3(0.06, 0.76, 0.06), Kit.mat("metal_dark"))
	for i in 4:
		Kit.box(n, "Dokumen", Vector3(-19.9 + i * 0.35, Y + 0.8 + i * 0.01, 3.0 + (i % 2) * 0.15), Vector3(0.3, 0.02, 0.22), Kit.mat("paper"), false, Vector3(0, i * 17 - 20, 0))
	Rm.put("B04", "chair", Vector3(-19.3, Y, 4.1), 190)
	Rm.floor_patch("B04", -20.8, 1.9, -17.9, 4.5, "rubber", 0.012)
	Kit.box(n, "Pelembap", Vector3(-21.2, Y + 0.45, 4.8), Vector3(0.5, 0.9, 0.4), Kit.mat("metal_light"), true)
	Kit.box(n, "PelembapLED", Vector3(-21.2, Y + 0.7, 4.6), Vector3(0.05, 0.05, 0.01), Kit.mat("led_g"))
	Rm.lamp("B04", -18.0, 0.5, 0, "warm")
	Rm.lamp("B04", -18.0, 3.4, 0, "warm")
	Rm.cage("B04", Vector3(-17.8, Y + 2.9, -2.55), 0)
	Dress.pipes_ceiling(n, "B04", false)
	# jalur P-03 melintasi arsip (di plafon)
	Rm.p03(n, [Vector3(-15.5, Y + 3.0, 5.4), Vector3(-15.5, Y + 3.0, -1.0), Vector3(-21.8, Y + 3.0, -1.0)])
	Dress.sleeve(n, Vector3(-15.5, Y + 3.0, 5.4), 0.12, true)
	Dress.sleeve(n, Vector3(-21.8, Y + 3.0, -1.0), 0.12, false)
	Kit.sign_plate(n, "B04  ARSIP  -  AREA KERING", Vector3(-17.8, Y + 3.1, 5.34), 180, 2.0, 0.36, Color(0.95, 0.9, 0.75), "black", 0.004)
	Kit.sign_plate(n, "GUDANG ◂", Vector3(-21.74, Y + 2.9, 0.2), 90, 1.0, 0.3, Color(1.0, 0.8, 0.4), "black", 0.0035)
	Rm.mark("Marker_Brankas", sp + Vector3(0, 1.1, 0.8), 180)
	Rm.mark("Marker_PembacaKartu", sp + Vector3(0.6, 1.6, 0.6), 180)
	Rm.mark("Marker_Koper", sp + Vector3(0.1, 1.12, 0.0), 180)


# ---------------------------------------------------------------- B05 gudang aktuator
static func _b05() -> void:
	var n := Rm.enter("B05")
	Rm.put("B05", "shelf_unit", Vector3(-30.2, Y, -2.3), 0)
	Rm.put("B05", "shelf_unit", Vector3(-27.9, Y, -2.3), 0)
	Rm.put("B05", "shelf_unit", Vector3(-25.6, Y, -2.3), 0)
	Rm.put("B05", "shelf_unit", Vector3(-32.1, Y, 0.0), 90)
	Rm.put("B05", "crate_l", Vector3(-30.9, Y, 3.4), 10)
	Rm.put("B05", "crate_m", Vector3(-30.6, Y + 1.6, 3.3), -15)
	Rm.put("B05", "crate_m", Vector3(-31.2, Y, 1.4), 90)
	Rm.put("B05", "barrel", Vector3(-24.0, Y, -1.2))
	Rm.put("B05", "barrel", Vector3(-23.4, Y, -1.0))
	Rm.put("B05", "debris_pile", Vector3(-31.5, Y, 4.9), 0)
	# dudukan aktuator (bentuk/warna cocok dengan soket gerbang hanggar)
	var g := _stand(n, Vector3(-25.2, Y, 3.4), 0, "AKTUATOR CADANGAN  AKT-02")
	var a := Kit.node3d(n, "AktuatorCadangan", Vector3(-25.2, Y + 0.97, 3.4))
	_item(a, "aktuator")
	Kit.cyl(a, "Corpo", Vector3(0, 0.26, 0), 0.24, 0.5, Kit.mat("yellow"), false, Vector3.ZERO, 6)
	Kit.cyl(a, "Faixa", Vector3(0, 0.15, 0), 0.255, 0.07, Kit.mat("black"), false, Vector3.ZERO, 6)
	Kit.cyl(a, "FaixaB", Vector3(0, 0.38, 0), 0.255, 0.07, Kit.mat("black"), false, Vector3.ZERO, 6)
	Kit.cyl(a, "Poros", Vector3(0, 0.62, 0), 0.07, 0.24, Kit.mat("metal"), false, Vector3.ZERO, 10)
	for i in 3:
		Kit.box(a, "Orelha", Vector3(0, 0.26, 0), Vector3(0.6, 0.05, 0.08), Kit.mat("metal_dark"), false, Vector3(0, i * 60, 0))
	Rm.lamp("B05", -29.0, 1.0, 0, "warm")
	Rm.lamp("B05", -25.5, 1.0, 0, "warm")
	Rm.cage("B05", Vector3(-31.9, Y + 2.7, 3.4), 90)
	Dress.pipes_ceiling(n, "B05", false)
	Rm.p03(n, [Vector3(-22.4, Y + 3.0, -1.0), Vector3(-28.5, Y + 3.0, -1.0), Vector3(-28.5, Y + 3.0, 5.4)])
	Dress.sleeve(n, Vector3(-22.4, Y + 3.0, -1.0), 0.12, false)
	Dress.sleeve(n, Vector3(-28.5, Y + 3.0, 5.4), 0.12, true)
	Kit.sign_plate(n, "B05  GUDANG AKTUATOR", Vector3(-27.4, Y + 3.0, -2.54), 0, 2.2, 0.36, Color(1.0, 0.8, 0.4), "black", 0.004)
	Kit.sign_plate(n, "TANGGA BC  ▼  C", Vector3(-28.0, Y + 3.0, 5.34), 180, 1.7, 0.3, Color(0.6, 1.0, 0.9), "black", 0.0035)
	Rm.mark("Marker_Aktuator", Vector3(-25.2, Y + 1.0, 3.4), 0)


# ---------------------------------------------------------------- B06 sel subjek berat
static func _b06() -> void:
	var n := Rm.enter("B06")
	# sel rusak: jeruji bengkok, bekas cakar, ranjang terbalik, lubang di dinding
	for i in 9:
		var x := -31.4 + i * 1.0
		if i in [3, 4, 5]:
			# jeruji dibengkokkan keluar: sisa atas menggantung, sisa bawah menekuk ke luar sel
			var sgn: float = [-1.0, 1.0, -1.0][i - 3]
			Kit.cyl(n, "JerujiAtas", Vector3(x, Y + 3.7, 15.4), 0.04, 1.4, Kit.mat("metal_dark"), false, Vector3.ZERO, 8)
			Kit.cyl(n, "JerujiAtasPatah", Vector3(x + sgn * 0.05, Y + 2.95, 15.4 - 0.12), 0.04, 0.5, Kit.mat("metal_dark"), false, Vector3(-24, 0, sgn * 6), 8)
			Kit.cyl(n, "JerujiBawah", Vector3(x, Y + 0.55, 15.4), 0.04, 1.1, Kit.mat("metal_dark"), false, Vector3.ZERO, 8)
			Kit.cyl(n, "JerujiBawahTekuk", Vector3(x + sgn * 0.08, Y + 1.3, 15.4 + 0.3), 0.04, 0.8, Kit.mat("metal_dark"), false, Vector3(52, 0, sgn * 8), 8)
		else:
			Kit.cyl(n, "Jeruji", Vector3(x, Y + 2.2, 15.4), 0.04, 4.4, Kit.mat("metal_dark"), false, Vector3.ZERO, 8)
	Kit.box(n, "PalangAtas", Vector3(-27.0, Y + 4.38, 15.4), Vector3(8.6, 0.08, 0.1), Kit.mat("metal_dark"))
	Kit.box(n, "PalangBawah", Vector3(-27.0, Y + 0.04, 15.4), Vector3(8.6, 0.08, 0.1), Kit.mat("metal_dark"))
	Kit.box(n, "Ranjang", Vector3(-24.3, Y + 0.5, 21.0), Vector3(2.0, 0.12, 1.0), Kit.mat("metal_light"), false, Vector3(0, 20, 78))
	Kit.box(n, "Lubang", Vector3(-32.0, Y + 1.5, 19.0), Vector3(0.4, 2.6, 3.0), Kit.mat("black"))
	Kit.pipe(n, "Cabo", Vector3(-31.8, Y + 4.2, 17.5), Vector3(-30.5, Y + 2.0, 18.0), 0.04, Kit.mat("black"))
	for i in 6:
		Kit.decal(n, Vector3(-31.9, Y + 1.7 + (i % 3) * 0.35, 17.4 + i * 0.5), Vector3.RIGHT, Vector2(0.15, 1.3), "streak", i * 8.0, Color(0.5, 0.45, 0.4, 0.9))
	Kit.decal(n, Vector3(-27.0, Y, 19.0), Vector3.UP, Vector2(5.0, 4.0), "stain", 0.0, Color(0.3, 0.12, 0.1, 0.8))
	Rm.put("B06", "debris_pile", Vector3(-26.0, Y, 17.5), 40)
	Rm.put("B06", "shards", Vector3(-24.0, Y, 19.0), 80)
	Rm.lamp("B06", -27.2, 19.0, 0, "red")
	Rm.lamp("B06", -27.2, 22.0, 0, "red")
	Rm.cage("B06", Vector3(-27.4, Y + 3.0, 15.05), 0, true)
	Rm.cage("B06", Vector3(-22.45, Y + 3.2, 19.0), -90, true)
	Dress.pipes_ceiling(n, "B06", false)
	Kit.sign_plate(n, "B06  SUBJEK BERAT\nPENAHANAN DIJEBOL", Vector3(-27.4, Y + 3.3, 22.96), 180, 2.2, 0.5, Color(1.0, 0.35, 0.25), "black", 0.0035)
