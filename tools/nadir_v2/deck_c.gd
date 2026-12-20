extends RefCounted
## Dek C V2 (catwalk Y = -10, lantai Y = -14): C01 ruang pompa, C02 lorong drainase, C03 hanggar, C04 ruang peluncuran + kabin, C05 akses alat berat.
## Koordinat dan batas mengikuti NV2 M03/M04 (meter, +X timur, -Z utara). C01 di deck_c01.gd, C03 di deck_c03.gd.

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Rm = preload("res://tools/nadir_v2/rooms.gd")
const Dress = preload("res://tools/nadir_v2/dress.gd")
const Nm = preload("res://tools/nadir_v2/nv2_mech.gd")
const Nb = preload("res://tools/nadir_v2/nv2_build.gd")
const C01 = preload("res://tools/nadir_v2/deck_c01.gd")
const C03 = preload("res://tools/nadir_v2/deck_c03.gd")

const ST := {"wall": "wall_c", "floor": "floor_c", "stripe": "stripe_c"}
const Y := -14.0
## asal ruang kabin lokal NADIR-2 (di bawah stasiun, di luar jangkauan jendela); semua penanda kabin memakai ruang ini
const CABIN := Vector3(19.6, -40.0, 27.6)
const SHIP := Vector3(19.6, Y, 27.6)


static func define() -> void:
	Nm.reset()
	Rm.room("C01", "RUANG POMPA", -25.6, 2, 22, 18, Y, 7.2, ST)
	Rm.room("C02", "LORONG DRAINASE", -3.0, 9.5, 16, 3, Y, 3.2, ST)
	Rm.room("C03", "HANGGAR", 13.6, 2, 26, 20, Y, 7.0, ST)
	Rm.room("C04", "RUANG PELUNCURAN", 13.6, 22.6, 12, 10, Y, 7.0, ST)
	Rm.room("C05", "AKSES ALAT BERAT", 32.0, -5.2, 6, 6.6, Y, 4.6, ST)
	# sekat segel C02: tanpa daun statis; daun bergeser ada di MECH_SEGEL_C02 (masuk ke dinding C01 dan C03)
	Rm.link("C01", "C02", 11.0, 2.0, 2.6, NAN, "arch")
	Rm.link("C02", "C03", 11.0, 2.0, 2.6, NAN, "arch")
	Rm.link("C03", "C04", 18.6, 1.8, 2.4, NAN, "hatch")
	Rm.link("C03", "C04", 15.4, 2.0, 1.5, Y + 0.9, "window")
	Rm.link("C03", "C04", 21.0, 2.0, 1.5, Y + 0.9, "window")
	Rm.link("C03", "C05", 35.0, 4.5, 4.0, NAN, "hatch", {"nosign": true})
	Rm.window("C01", "N", -8.0, 3.0, 5.0, 1.6)
	Rm.window("C03", "N", 15.6, 2.6, 1.2, 1.8)
	Rm.window("C04", "E", 23.75, 1.4, 1.6, 1.0)
	Rm.window("C04", "E", 31.45, 1.4, 1.6, 1.0)


static func dress() -> void:
	C01.build()
	_c02()
	C03.build()
	_c04()
	_c05()
	_trim_lights_c04()
	_manifest()


## nv2_ (INT-PETA): anggaran lampu M05 §6 / batas Mobile. Dua chunk lantai C04 dekat (16-20, 25-30) terkena 9 lampu;
## lampu strip C04 dikecilkan jangkauannya 5,0 -> 4,2 m (sama dengan dek A), sumber cahaya tidak berpindah.
static func _trim_lights_c04() -> void:
	var n: Node = Rm.ROOMS["C04"].node
	for l in n.find_children("*", "OmniLight3D", true, false):
		var ol := l as OmniLight3D
		if String(ol.get_parent().name).begins_with("lamp_strip"):
			ol.omni_range = minf(ol.omni_range, 4.2)


static func _manifest() -> void:
	var dir := ProjectSettings.globalize_path("res://data/nv2")
	Nm.write_manifest(dir, "c")


# ---------------------------------------------------------------- C02 lorong drainase
static func _c02() -> void:
	var n := Rm.enter("C02")
	var pm := Kit.mat("metal_light")
	# jalur P-03 menyusuri dinding utara di bawah plafon menuju hanggar; pipa lain dan rak kabel di sisi selatan
	Nb.p03_run(n, Vector3(-3.3, -11.25, 9.75), Vector3(13.3, -11.25, 9.75))
	Dress.sleeve(n, Vector3(-3.0, -11.25, 9.75), 0.12, false)
	Dress.sleeve(n, Vector3(13.0, -11.25, 9.75), 0.12, false)
	Nb.pipe_run(n, "PipaPlafon", Vector3(-2.9, -11.1, 12.2), Vector3(12.9, -11.1, 12.2), 0.06, Kit.mat("metal_dark"), 4.0)
	Nb.tray_run(n, Vector3(-2.9, -10.95, 11.9), Vector3(12.9, -10.95, 11.9), 0.3, 4.0)
	for x in [1.0, 5.0, 9.0]:
		Rm.lamp("C02", x, 11.0, 0, "cyan")
	Rm.cage("C02", Vector3(-2.95, Y + 2.2, 12.25), 90)
	Rm.cage("C02", Vector3(12.95, Y + 2.2, 12.25), -90)
	# garis putih permanen (relief 3 mm, Y -12,75) pada kedua dinding sisi; lumut di bawahnya
	for k in 2:
		var wz: float = 9.5 if k == 0 else 12.5
		var sg: float = 1.0 if k == 0 else -1.0
		Kit.box(n, "GarisPutihDinding", Vector3(5.0, Y + 1.25, wz + sg * 0.0015), Vector3(15.9, 0.06, 0.003), Kit.mat("nv2_putih"))
		for q in 3:
			var qx: float = 0.0 + q * 5.0 + 0.5
			Kit.decal(n, Vector3(qx + 2.0, Y + 0.7, wz + sg * 0.01), Vector3(0, 0, sg), Vector2(4.8, 1.3), "streak", 0.0, Color(0.2, 0.5, 0.4, 0.7))
			Kit.decal(n, Vector3(qx + 2.0, Y + 1.6, wz + sg * 0.01), Vector3(0, 0, sg), Vector2(4.8, 0.7), "stain", 0.0, Color(0.05, 0.25, 0.2, 0.95))
	for i in 5:
		Dress.puddle(n, Vector3(-1.0 + i * 3.2, Y, 11.0 + (i % 2) * 0.6 - 0.3), 1.8)
	Kit.sign_plate(n, "C02  LORONG DRAINASE", Vector3(5.0, Y + 2.7, 9.54), 0, 2.2, 0.3, Color(0.6, 1.0, 0.9), "black", 0.004)
	Kit.sign_plate(n, "HANGGAR ▸", Vector3(10.5, Y + 2.3, 9.54), 0, 1.2, 0.26, Color(0.6, 1.0, 0.9), "black", 0.003)
	# kamera muat (J15) pada dinding utara dekat ujung timur: layar REKAMAN, denah di dinding selatan
	var cam := Kit.node3d(n, "KameraMuat", Vector3(11.2, Y + 1.5, 9.5))
	Kit.box(cam, "RumahLayar", Vector3(0, 0, 0.04), Vector3(1.2, 0.8, 0.08), Kit.mat("black"))
	Kit.box(cam, "Layar", Vector3(0, 0, 0.085), Vector3(1.08, 0.68, 0.01), Kit.mat("nv2_layar"))
	Nb.label_fit(cam, "KAMERA MUAT • REKAMAN", Vector3(0, 0.25, 0.095), 0, 1.0, Color(1.0, 0.85, 0.35), 44)
	Kit.box(cam, "KepalaKamera", Vector3(0.0, 0.62, 0.15), Vector3(0.2, 0.16, 0.26), Kit.mat("metal_dark"))
	Kit.box(cam, "LensaKamera", Vector3(0.0, 0.62, 0.285), Vector3(0.1, 0.1, 0.02), Kit.mat("lamp_red"))
	Kit.cyl(cam, "TiangKamera", Vector3(0.0, 0.84, 0.08), 0.025, 0.4, Kit.mat("metal"), false, Vector3.ZERO, 8)
	var den := Kit.node3d(n, "DenahMuat", Vector3(11.4, Y + 1.5, 12.5), Vector3(0, 180, 0))
	Kit.box(den, "Rumah", Vector3(0, 0, 0.04), Vector3(1.4, 0.9, 0.08), Kit.mat("black"))
	Kit.box(den, "Layar", Vector3(0, 0, 0.085), Vector3(1.28, 0.78, 0.01), Kit.mat("nv2_layar"))
	Nb.label_fit(den, "DENAH HANGGAR\nBD: PALKA • T: PANEL • S: PETI 2", Vector3(0, 0.27, 0.095), 0, 1.2, Color(0.85, 1.0, 0.9), 40)
	Kit.box(den, "IkonPalka", Vector3(-0.45, -0.18, 0.095), Vector3(0.1, 0.1, 0.01), Kit.mat("lamp_warm"))
	Kit.box(den, "IkonPanel", Vector3(0.45, -0.05, 0.095), Vector3(0.1, 0.1, 0.01), Kit.mat("lamp_cyan"))
	Kit.box(den, "IkonPeti2", Vector3(0.05, -0.22, 0.095), Vector3(0.14, 0.1, 0.01), Kit.mat("nv2_putih"))
	_mech_air(n)
	_mech_segel(n)


## tinggi air C02: 0 (penuh, Y -10,95), 1 (-11,85), 2 (garis putih -12,75; tekanan tertahan), 3 (kering)
static func _mech_air(n: Node3D) -> void:
	var m := Nm.mech(n, "AIR_C01", "air", "C02", ["0", "1", "2", "3"], "0",
		"Tinggi air di C02 (X -3..13, Z 9,5..12,5). 0=penuh Y -10,95; 1=-11,85; 2=garis putih Y -12,75 (TEKANAN TERTAHAN); 3=kering (hanya lantai lembap + garis lama). Permukaan hanya di dalam C02; tidak ada air di C01/C03. Atribut meta: y_permukaan.")
	var lv := {"0": -10.95, "1": -11.85, "2": -12.75}
	var wm := Kit.mat("nv2_air")
	for st in ["0", "1", "2", "3"]:
		var s := Nm.state(m, st)
		if lv.has(st):
			var top: float = lv[st]
			var h: float = top - Y
			Kit.box(s, "Air", Vector3(5.0, Y + h / 2.0, 11.0), Vector3(15.96, h, 2.96), wm)
			for i in 3:
				Kit.sph(s, "Gelembung", Vector3(-1.0 + i * 5.0, top - 0.4, 10.6 + i * 0.4), 0.07, Kit.mat("bubble"))
			s.set_meta("y_permukaan", top)
		else:
			Rm.floor_patch("C02", -2.99, 9.55, 12.99, 12.45, "floor_wet", 0.01)
			s.set_meta("y_permukaan", Y)
		Nm.end_state()
	Nm.finish(m)


## sekat segel C02: dua daun (barat di dinding C01, timur di dinding C03) dengan kaca pengamat
static func _mech_segel(n: Node3D) -> void:
	var m := Nm.mech(n, "SEGEL_C02", "pintu", "C02", ["tertutup", "terbuka"], "tertutup",
		"Dua daun segel C02 (X -3,45 dan X 13,45, lebar 2 m, tinggi 2,6 m, daun masuk ke dinding C01/C03 saat terbuka). Terbuka hanya saat air rendah + tekanan nol + kunci lepas. Garis putih timbul di jendela barat (Y -12,75). Sweep_barat/Sweep_timur = ambang yang harus kosong sebelum menutup.")
	var md := Kit.mat("metal_dark")
	for st in ["tertutup", "terbuka"]:
		var s := Nm.state(m, st)
		var open: bool = st == "terbuka"
		for k in 2:
			var x: float = -3.45 if k == 0 else 13.45
			var dz: float = -2.2 if open else 0.0       # menggeser ke utara, masuk ke massa dinding
			var zc := 11.0 + dz
			# bingkai daun: empat balok mengelilingi jendela 1,0 x 1,4 (barat) / 1,2 x 1,0 (timur)
			var ww: float = 1.0 if k == 0 else 1.2
			var hh: float = 1.4 if k == 0 else 1.0
			var y0w: float = Y + 0.55 if k == 0 else Y + 1.0
			var solid := not open
			Kit.box(s, "DaunBawah", Vector3(x, (Y + y0w) / 2.0, zc), Vector3(0.22, y0w - Y, 2.04), md, solid)
			Kit.box(s, "DaunAtas", Vector3(x, (y0w + hh + Y + 2.6) / 2.0, zc), Vector3(0.22, Y + 2.6 - (y0w + hh), 2.04), md, solid)
			Kit.box(s, "DaunKiri", Vector3(x, y0w + hh / 2.0, zc - (ww + 1.0) / 2.0 - 0.02), Vector3(0.22, hh, 1.0 - ww / 2.0 + 0.04), md, solid)
			Kit.box(s, "DaunKanan", Vector3(x, y0w + hh / 2.0, zc + (ww + 1.0) / 2.0 + 0.02), Vector3(0.22, hh, 1.0 - ww / 2.0 + 0.04), md, solid)
			Kit.box(s, "KacaDaun", Vector3(x, y0w + hh / 2.0, zc), Vector3(0.04, hh, ww), Kit.mat("glass"), solid)
			if k == 0:
				# garis putih timbul pada sisi bingkai jendela (menghadap C01); satu garis, di tinggi Y -12,75
				Kit.box(s, "GarisPutihJendela", Vector3(-3.567, Y + 1.25, zc), Vector3(0.012, 0.05, ww + 0.1), Kit.mat("nv2_putih"))
				Kit.box(s, "TandaPelampungBawah", Vector3(-3.57, Y + 0.34, zc + 0.55), Vector3(0.012, 0.1, 0.4), Kit.mat("led_a"))
				Nb.label_fit(s, "▼ PELAMPUNG", Vector3(-3.583, Y + 0.34, zc + 0.55), -90, 0.36, Color(0.1, 0.1, 0.1), 32)
				Kit.box(s, "LampuDaunB", Vector3(-3.57, Y + 1.9, zc + 0.8), Vector3(0.012, 0.09, 0.09), Kit.mat("led_g") if open else Kit.mat("led_r"))
			else:
				Kit.box(s, "LampuDaunT", Vector3(13.57, Y + 2.0, zc + 0.8), Vector3(0.012, 0.09, 0.09), Kit.mat("led_g") if open else Kit.mat("led_r"))
				Nb.label_fit(s, "REKAMAN LAMA", Vector3(13.567, Y + 2.3, zc), -90, 1.0, Color(1.0, 0.8, 0.3), 36)
		Nm.end_state()
	Nm.sweep(m, "Sweep_barat", Vector3(-3.3, Y + 1.3, 11.0), Vector3(0.8, 2.6, 2.2), {"keterangan": "ambang C01-C02"})
	Nm.sweep(m, "Sweep_timur", Vector3(13.3, Y + 1.3, 11.0), Vector3(0.8, 2.6, 2.2), {"keterangan": "ambang C02-C03"})
	Nm.navblock(m, "tertutup", -3.6, 10.0, -3.0, 12.0, Y, 2.6)
	Nm.navblock(m, "tertutup_t", 13.0, 10.0, 13.6, 12.0, Y, 2.6)
	Nm.finish(m)
	# penanda C02
	Nm.P("CP6", Vector3(-1.5, Y, 11.0), -90.0, "C02", {"keterangan": "ambang kering sisi C02, setelah kunci lepas"})
	Nm.I("I_C02_KAMERA", Vector3(11.2, Y + 1.5, 9.55), Vector3(11.4, Y, 11.0), Vector3(11.2, Y + 1.5, 9.55), "C02", 2.4)
	Nm.I("I_C02_KAMERA_ALT", Vector3(17.18, Y + 1.6, 11.0), Vector3(14.8, Y, 11.0), Vector3(17.18, Y + 1.6, 11.0), "C03", 2.0, {"keterangan": "ambang masuk C03 memanggil data J15 yang sama"})
	Nm.P("ST_C02_KACA_TIMUR", Vector3(11.6, Y, 11.0), -90.0, "C02", {"keterangan": "zona kamera J15 (11,6/11)"})


# ---------------------------------------------------------------- C04 ruang peluncuran dan kabin lokal
static func _c04() -> void:
	var n := Rm.enter("C04")
	var md := Kit.mat("metal_dark")
	# rel kapal di dalam C04, sejajar badan kapal, menuju gerbang laut (timur)
	Kit.box(n, "RelKapal1", Vector3(20.2, Y + 0.06, 26.8), Vector3(10.4, 0.12, 0.14), Kit.mat("metal"))
	Kit.box(n, "RelKapal2", Vector3(20.2, Y + 0.06, 28.4), Vector3(10.4, 0.12, 0.14), Kit.mat("metal"))
	for i in 11:
		Kit.box(n, "Bantalan", Vector3(15.4 + i * 0.9, Y + 0.02, 27.6), Vector3(0.28, 0.05, 2.0), Kit.mat("wall_dark"))
	Kit.box(n, "Cradle1", Vector3(19.6, Y + 0.45, 26.5), Vector3(7.4, 0.3, 0.3), Kit.mat("yellow"))
	Kit.box(n, "Cradle2", Vector3(19.6, Y + 0.45, 28.7), Vector3(7.4, 0.3, 0.3), Kit.mat("yellow"))
	for x in [17.0, 19.6, 22.2]:
		Kit.box(n, "CradlePe", Vector3(x, Y + 0.25, 26.5), Vector3(0.3, 0.5, 0.3), md)
		Kit.box(n, "CradlePe", Vector3(x, Y + 0.25, 28.7), Vector3(0.3, 0.5, 0.3), md)
	Rm.put("C04", "sub_mini", SHIP + Vector3(0, 0.25, 0), 0)
	# gerbang laut (dinding timur X 25,6, sumbu Z 27,6): tertutup, motor di sisi utara; kapal bergerak ke +X
	Kit.begin_body(n, "ColGerbang")
	Kit.box(n, "Gerbang", Vector3(25.35, Y + 2.4, 27.6), Vector3(0.4, 4.8, 5.4), md, true)
	Kit.end_body()
	Kit.box(n, "GerbangArmasi", Vector3(25.13, Y + 2.4, 27.6), Vector3(0.05, 4.4, 5.0), Kit.mat("metal_light"))
	for i in 3:
		Kit.box(n, "GerbangRusuk", Vector3(25.1, Y + 0.9 + i * 1.5, 27.6), Vector3(0.08, 0.16, 5.0), Kit.mat("wall_dark"))
	Kit.box(n, "GerbangHazard", Vector3(25.12, Y + 0.35, 27.6), Vector3(0.04, 0.5, 5.0), Kit.mat("hazard"))
	for sz in [-1, 1]:
		Kit.torus(n, "RodaGerbang", Vector3(25.08, Y + 2.2, 27.6 + sz * 1.6), 0.4, 0.035, Kit.mat("yellow"), Vector3(0, 0, 90))
	Kit.box(n, "MotorGerbang", Vector3(25.0, Y + 1.0, 23.6), Vector3(0.9, 1.8, 1.0), Kit.mat("yellow"), true)
	Kit.box(n, "PipaSinyal", Vector3(24.85, Y + 2.2, 23.3), Vector3(0.12, 0.12, 0.6), Kit.mat("black"))
	Kit.sign_plate(n, "GERBANG LAUT  ▸  KAPAL BERGERAK KE TIMUR", Vector3(25.07, Y + 4.9, 27.6), -90, 3.4, 0.3, Color(0.6, 1.0, 0.9), "black", 0.0034)
	# lampu kerja dan sorotan palka kapal
	Dress.hang_lamp(n, "C04", 18.4, 25.4, Y + 5.0, "", 0)
	Dress.hang_lamp(n, "C04", 21.6, 29.8, Y + 5.0, "", 0)
	Kit.spot(n, Vector3(18.0, Y + 6.2, 24.2), Vector3(19.6, Y + 3.0, 27.6), Color(1.0, 0.95, 0.85), 4.0, 12.0, 38.0, true)
	Kit.spot(n, Vector3(22.0, Y + 6.2, 31.0), Vector3(19.8, Y + 2.0, 27.6), Color(0.85, 0.95, 1.0), 3.0, 12.0, 38.0, false)
	Rm.cage("C04", Vector3(13.65, Y + 3.0, 25.0), 90)
	Rm.cage("C04", Vector3(13.65, Y + 3.0, 30.0), 90)
	Rm.cage("C04", Vector3(19.0, Y + 3.0, 32.5), 180)
	Dress.pipes_ceiling(n, "C04", true)
	Kit.decal(n, Vector3(17.6, Y + 0.02, 27.6), Vector3.UP, Vector2(4.0, 5.0), "stain", 0.0, Color(0.1, 0.14, 0.16, 0.7))
	Kit.decal(n, Vector3(21.6, Y + 0.02, 27.6), Vector3.UP, Vector2(4.0, 5.0), "stain", 90.0, Color(0.1, 0.14, 0.16, 0.7))
	Rm.put("C04", "barrel", Vector3(14.4, Y, 31.6))
	Rm.put("C04", "crate_m", Vector3(24.2, Y, 31.4), 20)
	Kit.sign_plate(n, "C04  RUANG PELUNCURAN", Vector3(19.6, Y + 6.0, 32.56), 180, 2.8, 0.5, Color(0.6, 1.0, 0.9), "black", 0.005)
	# ambang kabin: platform + penghubung kering (tabung berbingkai) dari sisi kiri lambung ke kabin lokal
	_ambang(n)
	_cabin(n)
	Nm.P("ST_C04_KAPAL", SHIP, 0.0, "C04", {"keterangan": "tengah awal NADIR-2, haluan ke timur (+X)", "panjang": 7.0})
	Nm.P("ST_C04_GERBANG_LAUT", Vector3(25.1, Y, 27.6), -90.0, "C04", {"keterangan": "gerbang laut X 25,6; kapal bergerak ke +X"})
	Nm.P("ST_C04_AMBANG_MASUK", Vector3(18.0, Y, 24.0), 180.0, "C04", {"keterangan": "kaki platform ambang kabin"})
	Nm.P("ST_C04_PALKA_DALAM", Vector3(18.6, Y, 23.4), 180.0, "C04", {"keterangan": "sisi C04 dari palka C03"})
	_mech_rak(n)


static func _ambang(n: Node3D) -> void:
	var md := Kit.mat("metal_dark")
	var ym := Kit.mat("yellow")
	# platform setinggi 0,9 m pada sisi utara lambung; naik lewat ramp 29 derajat dengan 5 anak tangga (satu bidang miring kolisi)
	Kit.box(n, "PlatformAmbang", Vector3(18.0, Y + 0.45, 25.35), Vector3(2.0, 0.9, 1.7), md, true)
	Kit.box(n, "PlatformAtas", Vector3(18.0, Y + 0.92, 25.35), Vector3(2.0, 0.06, 1.7), Kit.mat("grate"))
	Nb.stair(n, false, 24.5, 22.9, 17.3, 18.7, Y + 0.9, Y, 5)
	Rm.rail(n, Vector3(17.0, Y + 0.95, 24.5), Vector3(17.0, Y + 0.95, 26.2), 1.0, true)
	Rm.rail(n, Vector3(19.0, Y + 0.95, 24.5), Vector3(19.0, Y + 0.95, 26.2), 1.0, true)
	Kit.cyl(n, "TabungAmbang", Vector3(18.0, Y + 1.95, 26.3), 0.72, 0.5, Kit.mat("metal_light"), false, Vector3(90, 0, 0), 20)
	Kit.torus(n, "BingkaiAmbang", Vector3(18.0, Y + 1.95, 26.04), 0.72, 0.06, ym, Vector3(90, 0, 0))
	Kit.torus(n, "BingkaiAmbangLambung", Vector3(18.0, Y + 1.95, 26.55), 0.72, 0.05, md, Vector3(90, 0, 0))
	Kit.sign_plate(n, "MASUK KABIN • AMBANG KERING", Vector3(18.0, Y + 3.0, 24.8), 0, 1.7, 0.26, Color(1.0, 0.82, 0.2), "black", 0.0032)
	Nm.I("I_C04_AMBANG", Vector3(18.0, Y + 1.95, 26.04), Vector3(18.0, Y + 0.95, 25.2), Vector3(18.0, Y + 1.95, 26.3), "C04", 1.8, {"keterangan": "titik masuk kabin; keluar lewat tabung yang sama"})


# ---------------------------------------------------------------- kabin lokal NADIR-2 (skala kapal)
static func _cabin(n: Node3D) -> void:
	var o := CABIN
	var c := Kit.node3d(n, "KabinNadir2", o)
	c.set_meta("asal", o)
	c.set_meta("keterangan", "ruang kabin lokal; pemain dipindah pendek dari ambang C04; kamera kabin bebas dinding")
	var md := Kit.mat("metal_dark")
	Kit.begin_body(c, "Col")
	# lantai, plafon, dinding (x: haluan ke +X; z: lebar). Interior 3,0 x 2,4 x 2,1 m
	Kit.box(c, "LantaiKabin", Vector3(0, -0.05, 0), Vector3(3.4, 0.1, 2.8), Kit.mat("floor_c"), true)
	Kit.box(c, "PlafonKabin", Vector3(0, 2.15, 0), Vector3(3.4, 0.1, 2.8), Kit.mat("ceil"), true)
	Kit.box(c, "DindingUtaraKabin", Vector3(0, 1.05, -1.25), Vector3(3.4, 2.1, 0.1), Kit.mat("wall_dark"), true)
	Kit.box(c, "DindingSelatanKabin", Vector3(0, 1.05, 1.25), Vector3(3.4, 2.1, 0.1), Kit.mat("wall_dark"), true)
	Kit.box(c, "DindingHaluanKabin", Vector3(1.6, 1.05, 0), Vector3(0.1, 2.1, 2.4), Kit.mat("wall_dark"), true)
	Kit.box(c, "DindingBuritanKabin", Vector3(-1.6, 1.05, 0), Vector3(0.1, 2.1, 2.4), Kit.mat("wall_dark"), true)
	Kit.end_body()
	# cat kuning aus kapal, porthole amber (selaras badan kapal), tali dan rangka
	for i in 4:
		Kit.box(c, "RusukKabin", Vector3(-1.0 + i * 0.75, 1.05, -1.19), Vector3(0.08, 2.0, 0.04), Kit.mat("sub_cat"))
	Kit.cyl(c, "Porthole", Vector3(0.4, 1.4, -1.19), 0.22, 0.05, Kit.mat("glass"), false, Vector3(90, 0, 0), 18)
	Kit.torus(c, "BingkaiPorthole", Vector3(0.4, 1.4, -1.206), 0.22, 0.03, Kit.mat("metal"), Vector3(90, 0, 0))
	Kit.omni(c, Vector3(0.0, 1.9, 0.0), Color(1.0, 0.72, 0.4), 1.1, 4.5, false, "LuzKabin")
	Kit.box(c, "LampuPlafonKabin", Vector3(0.0, 2.08, 0.0), Vector3(1.0, 0.04, 0.2), Kit.mat("lamp_warm"))
	# dua kursi di haluan dan panel peluncuran terpisah di dinding haluan
	for sz in [-0.55, 0.55]:
		Kit.box(c, "KursiDudukan", Vector3(0.75, 0.4, sz), Vector3(0.5, 0.1, 0.5), Kit.mat("cloth"))
		Kit.box(c, "KursiSandaran", Vector3(0.5, 0.85, sz), Vector3(0.1, 0.8, 0.5), Kit.mat("cloth"))
		Kit.box(c, "KursiKaki", Vector3(0.75, 0.2, sz), Vector3(0.12, 0.4, 0.12), md)
	Kit.box(c, "PanelLuncur", Vector3(1.5, 0.95, 0.0), Vector3(0.2, 0.9, 1.6), md)
	Kit.box(c, "PanelLuncurMiring", Vector3(1.4, 1.25, 0.0), Vector3(0.22, 0.05, 1.5), Kit.mat("metal_light"), false, Vector3(0, 0, -20))
	Kit.box(c, "LayarLuncur", Vector3(1.38, 1.18, -0.35), Vector3(0.02, 0.28, 0.5), Kit.mat("screen_a"))
	Kit.box(c, "TombolLuncur", Vector3(1.38, 1.18, 0.35), Vector3(0.05, 0.1, 0.18), Kit.mat("lamp_red"))
	Nb.label_fit(c, "TUTUP PALKA DAN LUNCURKAN", Vector3(1.389, 1.4, 0.0), -90, 1.4, Color(1.0, 0.6, 0.3), 44)
	Kit.sign_plate(c, "PANEL PELUNCURAN", Vector3(1.43, 1.75, 0.0), -90, 1.3, 0.22, Color(1.0, 0.45, 0.3), "black", 0.003)
	# pintu balik (buritan) dan tangga kecil ke ambang
	Kit.box(c, "PintuBalik", Vector3(-1.53, 0.95, 0.0), Vector3(0.05, 1.8, 0.9), Kit.mat("metal_light"))
	Kit.torus(c, "RodaPintuBalik", Vector3(-1.5, 1.0, 0.0), 0.2, 0.022, Kit.mat("yellow"), Vector3(0, 0, 90))
	Kit.sign_plate(c, "KELUAR • KE C03", Vector3(-1.52, 1.95, 0.0), 90, 1.0, 0.18, Color(0.6, 1.0, 0.9), "black", 0.0028)
	_rak_static(c)
	# penanda kabin (posisi dunia = asal + lokal)
	var cp8 := o + Vector3(-0.2, 0.0, 0.4)
	Nm.P("CP8", cp8, 180.0, "C04", {"lokal": Vector3(-0.2, 0.0, 0.4), "asal_kabin": o, "keterangan": "di depan kursi dan rak koper, menghadap rak (selatan), di luar volume pintu dan perpindahan kursi"})
	var rak := o + Vector3(-0.3, 0.9, 1.2)
	Nm.I("I_C04_RAK", rak, cp8, rak, "C04", 1.8, {"kabin_lokal": true})
	Nm.I("I_C04_KUNCI", rak + Vector3(0, 0.1, 0), cp8, rak + Vector3(0, 0.1, 0), "C04", 1.8, {"kabin_lokal": true})
	Nm.I("I_C04_LUNCUR", o + Vector3(1.38, 1.18, 0.35), o + Vector3(0.5, 0.0, 0.0) + Vector3(0, 0, 0.35), o + Vector3(1.38, 1.18, 0.35), "C04", 1.6, {"kabin_lokal": true})
	Nm.I("I_C04_DARURAT", o + Vector3(1.38, 1.18, -0.35), o + Vector3(0.5, 0.0, 0.0) + Vector3(0, 0, -0.35), o + Vector3(1.38, 1.18, -0.35), "C04", 1.6, {"kabin_lokal": true, "keterangan": "dialog J17; fokus awal Batal"})
	Nm.P("ST_C04_KABIN_MASUK", o + Vector3(-1.0, 0.0, 0.0), -90.0, "C04", {"keterangan": "posisi pendek setelah ambang, menghadap haluan"})


## rak koper statis (sandaran dan rel); lengan pengikat dan koper ada di MECH_RAK_KABIN
static func _rak_static(c: Node3D) -> void:
	var md := Kit.mat("metal_dark")
	Kit.box(c, "RakDasar", Vector3(-0.3, 0.55, 1.1), Vector3(1.1, 0.06, 0.3), md)
	Kit.box(c, "RakSandaran", Vector3(-0.3, 0.9, 1.2), Vector3(1.1, 0.8, 0.04), md)
	for sx in [-1, 1]:
		Kit.box(c, "RakPenopang", Vector3(-0.3 + sx * 0.5, 0.3, 1.1), Vector3(0.06, 0.6, 0.3), md)
	Kit.sign_plate(c, "RAK KOPER • PENGIKAT", Vector3(-0.3, 1.45, 1.19), 180, 1.0, 0.2, Color(1.0, 0.82, 0.2), "black", 0.003)


## rak kabin: terbuka (lengan pengikat terbuka, tanpa koper) / terkunci (kedua kait rapat, koper di rak)
static func _mech_rak(n: Node3D) -> void:
	var m := Nm.mech(n, "RAK_KABIN", "rak", "C04", ["terbuka", "terkunci"], "terbuka",
		"Rak koper di kabin lokal (asal %s). terbuka=lengan pengikat terbuka (macet/bebas mengikuti MECH_KAIT_PETI2, koper belum di rak); terkunci=dua kait rapat + dua tanda kunci, koper di rak. Hanya bebas bila kait peti 2 bebas." % [str(CABIN)])
	var o := CABIN
	for st in ["terbuka", "terkunci"]:
		var s := Nm.state(m, st)
		var lock: bool = st == "terkunci"
		for i in 2:
			var x: float = -0.3 + (-0.35 if i == 0 else 0.35)
			var ang := 0.0 if lock else 70.0
			var pv := o + Vector3(x, 0.62, 1.05)
			Kit.pipe(s, "LenganKait_%d" % i, pv, pv + Vector3(0.0, 0.2 * sin(deg_to_rad(ang)), -0.34 * cos(deg_to_rad(ang))), 0.022, Kit.mat("metal"))
			Kit.box(s, "TandaKunci_%d" % i, o + Vector3(x, 1.12, 1.17), Vector3(0.1, 0.1, 0.012), Kit.mat("led_g") if lock else Kit.mat("led_a"))
		if lock:
			Kit.begin_body(s, "Col_Koper")
			Kit.box(s, "KoperDiRak", o + Vector3(-0.3, 0.77, 0.9), Vector3(0.62, 0.28, 0.42), Kit.mat("case"), true)
			Kit.end_body()
			Kit.box(s, "KoperCanto", o + Vector3(-0.3, 0.77, 0.9), Vector3(0.64, 0.04, 0.44), Kit.mat("metal"))
			Nb.label_fit(s, "KOPER TERKUNCI", o + Vector3(-0.3, 1.28, 1.17), 180, 0.6, Color(0.6, 1, 0.7), 36)
		else:
			Nb.label_fit(s, "RAK TERBUKA", o + Vector3(-0.3, 1.28, 1.17), 180, 0.6, Color(1.0, 0.8, 0.3), 36)
		Nm.end_state()
	Nm.finish(m)


# ---------------------------------------------------------------- C05 akses alat berat (khusus makhluk)
static func _c05() -> void:
	var n := Rm.enter("C05")
	Rm.floor_strip(n, Vector3(33.0, Y, -2.0), Vector3(37.0, Y, -2.0), 0.14, "yellow")
	Rm.floor_patch("C05", 33.0, -4.6, 37.0, 1.0, "hazard", 0.014)
	for sx in [32.7, 37.3]:
		Kit.box(n, "RelTank", Vector3(sx, Y + 0.05, -2.0), Vector3(0.14, 0.1, 6.4), Kit.mat("metal"))
	Rm.put("C05", "crate_l", Vector3(32.9, Y, -4.2), 10)
	Rm.put("C05", "barrel", Vector3(37.2, Y, -4.6))
	Rm.put("C05", "debris_pile", Vector3(36.8, Y, -3.2), 30)
	# mulut terowongan peralatan di dinding utara (tertutup kisi): jalur Penghantam dari B06
	Kit.box(n, "MulutTerowongan", Vector3(35.0, Y + 1.6, -5.17), Vector3(2.6, 3.2, 0.06), Kit.mat("black"))
	Kit.box(n, "KisiTerowongan", Vector3(35.0, Y + 1.6, -5.12), Vector3(2.7, 3.3, 0.04), Kit.mat("grate"))
	Kit.box(n, "BingkaiTerowongan", Vector3(35.0, Y + 3.3, -5.11), Vector3(2.9, 0.16, 0.08), Kit.mat("yellow"))
	for i in 3:
		Kit.box(n, "GoresanTerowongan", Vector3(34.3 + i * 0.7, Y + 0.7, -5.1), Vector3(0.08, 1.4, 0.012), Kit.mat("rust"), false, Vector3(0, 0, 10 - i * 8))
	Rm.lamp("C05", 35.0, -3.0, 0, "red")
	Rm.cage("C05", Vector3(35.0, Y + 3.2, -5.1), 0, true)
	Dress.pipes_ceiling(n, "C05", false)
	Kit.sign_plate(n, "AKSES ALAT BERAT  -  DILARANG", Vector3(35.0, Y + 4.2, 1.36), 180, 2.6, 0.4, Color(1.0, 0.4, 0.3), "black", 0.0035)
	Nm.P("ST_C05_TEROWONGAN", Vector3(35.0, Y, -4.6), 180.0, "C05", {"keterangan": "mulut terowongan dari B06; hanya makhluk"})
	Nm.P("ST_C05_DALAM", Vector3(35.0, Y, -2.0), 180.0, "C05", {"keterangan": "ruang tunggu Penghantam sebelum pintu melengkung"})
