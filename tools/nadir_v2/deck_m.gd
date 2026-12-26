extends RefCounted
## Dek M (Y = -14), Dek Mesin V3: koridor turbin, ruang turbin, gudang kimia, kendali tekanan, ruang aman, sarang, sel lift.
## Hanya dimuat bila NV2_WORK diawali v3. Koordinat: catatan NV3 01; penanda: docs/nv3/KONTRAK.md §2.

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Rm = preload("res://tools/nadir_v2/rooms.gd")
const Dress = preload("res://tools/nadir_v2/dress.gd")
const B = preload("res://tools/nadir_v2/nv3_bantu.gd")
const V2 = preload("res://tools/nadir_v2/nv3_ruang_v2.gd")

const Y := -14.0
const ST := {"wall": "wall_m", "floor": "floor_m", "stripe": "stripe_m"}
const TAB := [
	["M01", "KORIDOR TURBIN", -23.4, -21.0, 3.0, 22.4, Y, 3.6, ["DEK MESIN", "AWAS UAP PANAS", "PAKAI PELINDUNG TELINGA", "PERAWATAN BERKALA"]],
	["M02", "RUANG TURBIN", -19.8, -16.8, 10.0, 13.8, Y, 6.4, ["RUANG TURBIN", "AWAS UAP PANAS", "BAGIAN BERPUTAR"]],
	["M03", "RUANG AMAN MESIN", -19.8, -2.4, 7.0, 3.8, Y, 3.2, ["RUANG AMAN", "PINTU DARURAT"], {"floor": "rubber"}],
	["M04", "GUDANG KIMIA", -33.0, -6.0, 9.0, 7.4, Y, 3.6, ["BAHAN KIMIA", "MUDAH TERBAKAR", "PAKAI SARUNG TANGAN"]],
	["M05", "KENDALI TEKANAN", -33.0, -14.0, 9.0, 7.4, Y, 3.6, ["KENDALI TEKANAN", "JANGAN DISENTUH", "PERAWATAN BERKALA"]],
	["M06", "SARANG", -43.0, -32.6, 19.0, 18.0, Y, 6.8, ["RUANG AKUMULATOR", "AWAS UAP PANAS"], {"wall": "wall_s", "floor": "floor_wet", "ceil": "wall_s"}],
	["LFM", "LIFT BARANG", -19.8, -21.0, 3.6, 3.6, Y, 3.0, ["LIFT BARANG", "BEBAN 2.000 KG"], {"wall": "metal_light", "floor": "floor_m", "stripe": "yellow"}],
]
const PINTU := [
	["M01", "LFM", -19.2, 1.8, 2.6], ["M01", "M02", -12.6, 1.8, 2.6], ["M01", "M03", -0.5, 1.8, 2.6], ["M01", "M04", -1.2, 1.8, 2.6],
	["M04", "M05", -31.0, 1.8, 2.6, "M05"], ["M01", "M05", -8.6, 1.8, 2.6], ["M01", "M06", -17.6, 3.0, 3.0], ["M01", "C01", -21.9, 1.8, 2.6, "M01"],
]
const PILAR := [[-39.4, -30.7], [-33.6, -30.7], [-28.0, -30.7], [-40.0, -16.5], [-34.6, -16.5], [-29.4, -16.5]]


static func define() -> void:
	B.ruang(TAB, ST)
	B.pintu(PINTU)


static func dress() -> void:
	_m01()
	_m02()
	_m03()
	_m04()
	_m05()
	_m06()
	B.lift("LFM", "DEK MESIN")
	B.pasang_pintu("M")
	B.hemat("M")
	# aula besar: lampu gantung perlu jangkauan lebih jauh
	for q: Array in [["M06", 9.5, 1.9], ["M02", 6.2, 1.2]]:
		for l in (Rm.ROOMS[q[0]].node as Node).find_children("*", "OmniLight3D", true, false):
			if String(l.get_parent().name).begins_with("lamp_strip"):
				(l as OmniLight3D).omni_range = q[1]
				(l as OmniLight3D).light_energy *= float(q[2])
	V2.pasang()          # titik NV3 di ruang V2 (A, B, C); semua ruang sudah berdiri


static func _m01() -> void:
	var id := "M01"
	var n := Rm.enter(id)
	B.plafon(id, 0.55, -0.5, "rust", 0.11)
	B.lampu(id, [[-21.9, -0.6, 90, ""], [-21.9, -4.6, 90, "mati"], [-21.9, -8.6, 90, "warm"], [-21.9, -13.0, 90, "mati"], [-21.9, -17.6, 90, "red"]])
	B.kurung(id, "E", -9.6, 2.3)
	Rm.floor_strip(n, Vector3(-20.75, Y, -20.8), Vector3(-20.75, Y, 1.2), 0.1, "stripe_m")
	B.rapat(id, "cabinet_power", "W", -4.9)
	B.rapat(id, "crate_m", "E", -5.0, 0.08)
	B.rapat(id, "cabinet_power", "W", -12.6)
	B.rapat(id, "barrel", "E", -9.7)
	B.rapat(id, "barrel", "E", -8.95)
	var r := B.rak(id, "W", -13.9)
	B.P_rak(id, r, 0.2, 0)
	var c := B.rapat(id, "crate_s", "N", -22.75, 0.09)
	B.P_di(id, c, "crate_s", 0.0, 0.1)
	B.sekat(id, Vector2(-21.55, -14.75), Vector2(-20.44, -14.75), 2.3, "metal_light", 1.1)
	B.sarang(id, "E", -16.6)
	B.taruh(id, "sarang_telur", -20.95, -15.6, 70.0)
	B.kantong(id, -22.4, -20.2)
	B.papan(id, "E", -2.2, 2.2, "DEK MESIN", 1.0, 0.26, Color(1.0, 0.78, 0.3), "stensil")
	B.papan(id, "W", -10.2, 2.2, "▲ TURBIN", 0.9, 0.24)
	B.papan(id, "E", -5.95, 2.3, "PAKAI PELINDUNG TELINGA", 1.3, 0.26, Color(1.0, 0.85, 0.3))
	B.cerita(id, [[-15.5, 1.4]])
	Dress.puddle(n, Vector3(-22.2, Y, -10.8), 1.5)
	B.S(id, -21.9, -11.0, 180.0)
	B.S(id, -21.9, -7.2, 180.0)
	B.S(id, -22.3, -16.0, 180.0)


static func _m02() -> void:
	var id := "M02"
	var n := Rm.enter(id)
	# lampu tinggi menggantung
	for l: Array in [[-17.6, -13.6, "warm"], [-14.4, -8.75, ""], [-17.6, -4.8, "warm"], [-10.9, -4.9, "red"], [-10.9, -11.6, ""]]:
		Dress.hang_lamp(n, id, l[0], l[1], Y + 3.7, l[2], 0.0)
	# dua turbin dan saluran buangnya
	for z: float in [-10.9, -6.6]:
		B.taruh(id, "turbin", -14.4, z)
		Kit.pipe_path(n, "SaluranUap", [Vector3(-16.0, Y + 1.7, z), Vector3(-16.0, Y + 4.9, z), Vector3(-19.85, Y + 4.9, z)], 0.24, Kit.mat("rust"))
		Kit.pipe(n, "SaluranBuang", Vector3(-13.1, Y + 1.7, z), Vector3(-13.1, Y + 6.45, z), 0.2, Kit.mat("metal"))
		Kit.flange(n, Vector3(-13.1, Y + 3.0, z), Vector3.UP, 0.2)
		Kit.flange(n, Vector3(-16.0, Y + 3.2, z), Vector3.UP, 0.24)
		Rm.floor_patch(id, -17.1, z - 1.3, -11.7, z + 1.3, "hazard", 0.01)
	# balok derek melintang
	for z: float in [-14.0, -8.75, -4.4]:
		Kit.box(n, "BalokDerek", Vector3(-14.8, Y + 5.75, z), Vector3(10.1, 0.36, 0.26), Kit.mat("yellow"))
		Kit.box(n, "SayapBalok", Vector3(-14.8, Y + 5.56, z), Vector3(10.1, 0.05, 0.4), Kit.mat("metal_dark"))
	Kit.box(n, "Kereta", Vector3(-12.4, Y + 5.38, -8.75), Vector3(0.6, 0.32, 0.55), Kit.mat("metal_dark"))
	Kit.cyl(n, "TaliDerek", Vector3(-12.4, Y + 4.75, -8.75), 0.014, 1.0, Kit.mat("metal"), false, Vector3.ZERO, 6)
	Kit.box(n, "BlokKait", Vector3(-12.4, Y + 4.18, -8.75), Vector3(0.18, 0.26, 0.14), Kit.mat("yellow"))
	Kit.torus(n, "Kait", Vector3(-12.4, Y + 3.96, -8.75), 0.1, 0.02, Kit.mat("metal"), Vector3(90, 0, 0))
	# tangki di utara, pipanya diteruskan ke plafon
	B.taruh(id, "tank_m", -11.6, -15.1)
	B.taruh(id, "tank_s", -16.2, -15.6)
	for p: Array in [[-11.6, -15.1, 0.2], [-16.2, -15.6, 0.14]]:
		Kit.pipe(n, "PipaTangki", Vector3(p[0], Y + 4.4, p[1]), Vector3(p[0], Y + 6.45, p[1]), p[2], Kit.mat("metal"))
	B.K_dinding("K_TURBIN_M02", id, "E", -8.8, 1.4, 1.2, 0.95)
	B.papan(id, "E", -8.8, 2.2, "PANEL TURBIN", 1.3, 0.26, Color(1.0, 0.78, 0.3))
	var m := B.rapat(id, "meja_polos", "W", -8.75)
	B.P_di(id, m, "meja_polos", 0.1, 0.05)
	var r := B.rak(id, "S", -15.8)
	B.P_rak(id, r, 0.0, 0)
	var c := B.rapat(id, "crate_m", "S", -10.8, 0.1)
	B.P_di(id, c, "crate_m", -0.2, 0.1)
	var r2 := B.rak(id, "W", -5.0)
	B.P_rak(id, r2, 0.0, 0)
	var c2 := B.rapat(id, "crate_s", "N", -18.95, 0.1)
	B.P_di(id, c2, "crate_s", 0.0, 0.1)
	B.rapat(id, "cabinet_power", "S", -12.6)
	B.rapat(id, "barrel", "S", -18.6)
	B.rapat(id, "barrel", "S", -19.3)
	Dress.puddle(n, Vector3(-17.9, Y, -10.0), 1.8)
	Dress.puddle(n, Vector3(-11.4, Y, -12.6), 1.5)
	B.S(id, -18.2, -10.6, -90.0)
	B.S(id, -14.4, -8.75, 90.0)
	B.S(id, -10.95, -12.5, 180.0)
	B.S(id, -17.9, -4.9, 180.0)


static func _m03() -> void:
	var id := "M03"
	B.plafon(id, 0.4, 0.0)
	B.lampu(id, [[-17.9, -0.5, 0, "warm"], [-14.6, -0.5, 0, "warm"]])
	Rm.floor_patch(id, -17.6, -1.2, -14.4, 0.2, "kain_h", 0.012)
	B.tanda("K_PETI_M03", id, Vector3(-16.2, Y, -2.04), Vector3(-16.2, Y, -0.95), "lantai")
	B.papan(id, "N", -16.2, 1.75, "PETI BARANG", 1.0, 0.22, Color(1.0, 0.82, 0.5))
	var m := B.rapat(id, "meja_polos", "E", -0.5)
	B.K_di("K_LOG_M03", id, m, "meja_polos", -0.38, 0.0)
	B.P_di(id, m, "meja_polos", 0.45, 0.05)
	B.papan(id, "E", -0.5, 1.75, "CATATAN AWAK", 1.0, 0.22, Color(1.0, 0.82, 0.5))
	B.rapat(id, "ranjang_susun", "S", -16.4)
	var nk := B.rapat(id, "nakas", "S", -14.95)
	B.P_di(id, nk, "nakas", -0.13, 0.12)
	var r := B.rak(id, "N", -14.75)
	B.P_rak(id, r, -0.2, 0)
	B.rapat(id, "barrel", "S", -18.5)
	B.papan(id, "N", -18.8, 2.1, "RUANG AMAN", 1.2, 0.28, Color(0.6, 1.0, 0.7))
	B.T("T_M03", id, -17.7, -0.5, -90.0)


static func _m04() -> void:
	var id := "M04"
	var n := Rm.enter(id)
	B.plafon(id, 0.55, -0.5)
	B.lampu(id, [[-25.6, -3.0, 0, ""], [-31.2, -3.2, 0, "warm"], [-29.8, 0.0, 0, "mati"]])
	B.kurung(id, "S", -31.6, 2.2, true)
	# dua rak bolak-balik membentuk lorong
	B.taruh(id, "shelf_unit", -27.38, -1.7, 90.0)
	B.taruh(id, "shelf_unit", -28.06, -1.7, -90.0)
	B.rapat(id, "shelf_unit", "S", -29.4)
	B.rapat(id, "shelf_unit", "S", -25.4)
	for p: Array in [[-32.6, 1.0, 10.0], [-31.9, 0.95, 60.0], [-32.55, 0.32, 130.0]]:
		B.taruh(id, "barrel", p[0], p[1], p[2])
	var m := B.rapat(id, "meja_polos", "N", -28.6)
	B.P_di(id, m, "meja_polos", 0.0, 0.05)
	B.rebah(0.29, 0.0235)
	var r := B.rak(id, "W", -2.0)
	B.P_rak(id, r, -0.3, 0)
	B.P_rak(id, r, 0.3, 0)
	var c := B.rapat(id, "crate_m", "N", -25.6, 0.1)
	B.P_di(id, c, "crate_m", 0.0, 0.15)
	var c2 := B.taruh(id, "crate_s", -29.0, -1.75, 90.0)
	B.P_di(id, c2, "crate_s", 0.0, 0.1, 0.0, -1.0)
	var r2 := B.rak(id, "W", -5.1)
	B.P_rak(id, r2, 0.0, 0)
	B.K_dinding("L_M04", id, "E", -2.9, 1.35, 0.5, 0.6, 0.85)
	B.papan(id, "N", -28.6, 2.0, "BAHAN KIMIA", 1.3, 0.28, Color(1.0, 0.6, 0.3), "stensil")
	B.papan(id, "E", 0.6, 2.2, "MUDAH TERBAKAR", 0.9, 0.24, Color(1.0, 0.6, 0.3))
	Rm.stain(n, Vector3(-31.9, Y + 0.012, 0.0), Vector3.UP, Vector2(1.9, 1.4), "stain", 20.0, Color(0.25, 0.3, 0.05, 0.9))
	B.S(id, -25.5, -2.9, 180.0)
	B.S(id, -30.9, -3.4, 180.0)
	B.S(id, -30.9, -0.6, 90.0)


static func _m05() -> void:
	var id := "M05"
	var n := Rm.enter(id)
	B.plafon(id, -0.55, 0.5, "rust", 0.1)
	B.lampu(id, [[-29.0, -11.8, 0, "warm"], [-25.8, -9.4, 90, ""], [-31.6, -8.8, 90, "mati"]])
	B.K_dinding("K_TEKANAN_M05", id, "N", -29.0, 1.4, 1.3, 1.0)
	B.papan(id, "N", -29.0, 2.25, "KENDALI TEKANAN", 1.6, 0.28, Color(1.0, 0.78, 0.3))
	B.rapat(id, "papan_ukur", "W", -10.0)
	B.papan(id, "W", -10.0, 2.45, "TEKANAN JALUR UAP", 1.5, 0.26)
	B.rapat(id, "console_seg", "N", -26.0)
	B.rapat(id, "cabinet_power", "N", -24.75)
	# konsol tengah menghadap papan ukur
	B.taruh(id, "console_seg", -28.4, -9.95, 0.0)
	B.taruh(id, "crate_s", -28.4, -10.95, 180.0)
	var m := B.rapat(id, "meja_polos", "S", -28.3)
	B.P_di(id, m, "meja_polos", 0.2, 0.05)
	var r := B.rak(id, "S", -25.4)
	B.P_rak(id, r, 0.0, 0)
	var nk := B.rapat(id, "nakas", "N", -32.4)
	B.P_di(id, nk, "nakas", 0.13, 0.12)
	B.P_xy(id, -28.4, 1.0, -11.0, -28.4, -12.05)
	for x: float in [-31.6, -30.4]:
		B.pipa_naik(id, "N", x, 0.6, "rust", 0.07)
	Dress.puddle(n, Vector3(-30.8, Y, -11.4), 1.5)
	B.S(id, -26.2, -10.6, 180.0)
	B.S(id, -30.5, -9.2, 180.0)


static func _m06() -> void:
	var id := "M06"
	var n := Rm.enter(id)
	var R: Dictionary = Rm.ROOMS[id]
	for i in PILAR.size():
		var p: Array = PILAR[i]
		B.tiang(id, p[0], p[1], 0.96)
		B.taruh(id, "sarang_pilar", p[0], p[1], i * 90.0)
		B.kantong(id, p[0] + 1.5, p[1] + (0.9 if i < 3 else -0.6))
	# balok plafon di atas pilar dan pipa besar lama
	for z: float in [-30.7, -16.5]:
		Kit.box(n, "BalokAtap", Vector3(-33.5, Y + 6.55, z), Vector3(19.1, 0.54, 0.6), Kit.mat("wall_dark"))
	for x: float in [-38.0, -30.5]:
		Kit.box(n, "BalokAtap2", Vector3(x, Y + 6.62, -23.6), Vector3(0.4, 0.38, 13.6), Kit.mat("wall_dark"))
	# empat ruas bersambung flensa: satu mesh sepanjang ruang akan terkena lebih dari 8 lampu
	var ruas := [-43.05, -39.0, -34.0, -29.0, -23.95]
	for i in 4:
		Kit.pipe(n, "PipaInduk", Vector3(ruas[i], Y + 5.6, -26.8), Vector3(ruas[i + 1], Y + 5.6, -26.8), 0.34, Kit.mat("rust"))
		Kit.pipe(n, "PipaInduk2", Vector3(ruas[i], Y + 5.85, -20.4), Vector3(ruas[i + 1], Y + 5.85, -20.4), 0.2, Kit.mat("metal_dark"))
	for x: float in [-39.0, -34.0, -29.0]:
		Kit.flange(n, Vector3(x, Y + 5.6, -26.8), Vector3.RIGHT, 0.34)
		Kit.flange(n, Vector3(x, Y + 5.85, -20.4), Vector3.RIGHT, 0.2)
		Kit.box(n, "GantunganPipa", Vector3(x + 0.5, Y + 6.35, -26.8), Vector3(0.08, 0.95, 0.5), Kit.mat("metal_dark"))
		Kit.box(n, "GantunganPipa", Vector3(x + 0.5, Y + 6.42, -20.4), Vector3(0.08, 0.8, 0.34), Kit.mat("metal_dark"))
	for l: Array in [[-26.6, -19.6, "red"], [-33.8, -27.0, "red"], [-33.8, -19.4, "warm"], [-40.4, -23.6, "red"], [-27.0, -28.4, ""]]:
		Dress.hang_lamp(n, id, l[0], l[1], Y + 4.3, l[2], 0.0)
	# stasiun
	B.tanda("K_AKUMULATOR_M06", id, Vector3(-42.4, Y, -20.6), Vector3(-41.0, Y, -20.6), "lantai", {"yaw": -90.0})
	B.K_dinding("K_UAP1_M06", id, "N", -36.2, 1.3, 0.8, 0.9)
	B.pipa_naik(id, "N", -36.2, 1.76, "rust", 0.09)
	B.K_dinding("K_UAP2_M06", id, "S", -31.9, 1.3, 0.8, 0.9)
	B.pipa_naik(id, "S", -31.9, 1.76, "rust", 0.09)
	B.K_dinding("K_UAP3_M06", id, "E", -24.6, 1.3, 0.8, 0.9)
	B.pipa_naik(id, "E", -24.6, 1.76, "rust", 0.09)
	for k: Array in [["N", -36.2, "KATUP UAP 1"], ["S", -31.9, "KATUP UAP 2"], ["E", -24.6, "KATUP UAP 3"]]:
		B.papan(id, k[0], k[1], 2.42, k[2], 0.75, 0.2, Color(1.0, 0.78, 0.3))
	B.papan(id, "W", -20.6, 2.5, "AKUMULATOR UTAMA", 1.8, 0.3, Color(1.0, 0.78, 0.3))
	# barang di pinggir
	var c := B.rapat(id, "crate_m", "N", -31.0, 0.1)
	B.P_di(id, c, "crate_m", 0.0, 0.15)
	var c2 := B.rapat(id, "crate_s", "W", -28.6, 0.1)
	B.P_di(id, c2, "crate_s", 0.0, 0.1)
	var c3 := B.rapat(id, "crate_m", "S", -38.0 + 0.8, 0.1)
	B.P_di(id, c3, "crate_m", 0.3, 0.15)
	var c4 := B.rapat(id, "crate_s", "E", -28.7, 0.1)
	B.P_di(id, c4, "crate_s", 0.0, 0.1)
	var c5 := B.rapat(id, "crate_s", "S", -27.0, 0.1)
	B.P_di(id, c5, "crate_s", 0.0, 0.1)
	var c6 := B.rapat(id, "crate_s", "W", -16.4, 0.1)
	B.P_di(id, c6, "crate_s", 0.0, 0.1)
	# jaringan sarang
	for s: Array in [["W", -24.6], ["W", -31.4], ["N", -39.0], ["N", -26.4], ["S", -35.1], ["S", -41.6], ["E", -21.0], ["E", -31.0]]:
		B.sarang(id, s[0], s[1])
	for g: Array in [[-42.0, -26.4, 20.0], [-42.1, -31.6, 200.0], [-24.9, -26.6, 100.0], [-36.0, -31.9, 60.0 ], [-42.0, -23.2, 300.0], [-25.0, -31.6, 10.0]]:
		if g[0] == -36.0:
			continue
		B.taruh(id, "sarang_gumpal", g[0], g[1], g[2])
	for t: Array in [[-41.4, -27.4, 0.0], [-40.9, -31.7, 120.0], [-26.2, -31.7, 50.0], [-41.5, -24.4, 250.0], [-30.9, -15.3, 90.0]]:
		B.taruh(id, "sarang_telur", t[0], t[1], t[2])
	for k: Array in [[-41.4, -25.4], [-36.4, -23.0], [-31.0, -21.6], [-26.0, -23.4], [-34.8, -28.2]]:
		B.kantong(id, k[0], k[1])
	for d: Array in [[-38.0, -22.0, 3.4], [-31.0, -26.0, 3.0], [-34.0, -18.6, 2.6]]:
		Rm.stain(n, Vector3(d[0], Y + 0.012, d[1]), Vector3.UP, Vector2(d[2], d[2] * 0.75), "stain", d[0] * 9.0, Color(0.28, 0.05, 0.05, 0.9), )
	# pendar jaringan di sudut barat, supaya sosok induk terbaca dari pintu
	Kit.omni(n, Vector3(-41.2, Y + 1.6, -26.6), Color(1.0, 0.36, 0.24), 1.5, 7.0)
	Kit.omni(n, Vector3(-28.5, Y + 2.0, -23.6), Color(0.75, 0.32, 0.28), 0.9, 8.0)
	B.tanda("T_INDUK", id, Vector3(-38.6, Y, -23.6), Vector3(-38.6, Y, -23.6), "lantai", {"yaw": -90.0})
	for s: Array in [[-36.6, -28.4], [-30.8, -28.4], [-26.4, -25.4], [-37.4, -18.9], [-32.0, -18.9], [-40.2, -27.0], [-26.6, -21.6], [-33.6, -23.6]]:
		B.S(id, s[0], s[1], -90.0)
