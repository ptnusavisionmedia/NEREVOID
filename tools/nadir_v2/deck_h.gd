extends RefCounted
## Dek H (Y = 0), Sayap Hunian V3: koridor barikade, kantin, dapur, kamar awak, klinik, kamar Ratih, ruang aman, sel lift.
## Hanya dimuat bila NV2_WORK diawali v3. Koordinat: catatan NV3 01; penanda: docs/nv3/KONTRAK.md §2.

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Rm = preload("res://tools/nadir_v2/rooms.gd")
const Dress = preload("res://tools/nadir_v2/dress.gd")
const B = preload("res://tools/nadir_v2/nv3_bantu.gd")

const Y := 0.0
const ST := {"wall": "wall_h", "floor": "floor_h", "stripe": "stripe_h"}
const TAB := [
	["H01", "KORIDOR HUNIAN", -23.4, -20.0, 3.0, 27.4, Y, 3.2, ["SAYAP HUNIAN", "JAGA KETENANGAN", "JALUR EVAKUASI", "PINTU DARURAT"]],
	["H02", "RUANG AMAN HUNIAN", -19.8, 1.4, 6.0, 6.0, Y, 3.2, ["RUANG AMAN", "PINTU DARURAT"], {"floor": "floor_h"}],
	["H03", "KANTIN", -19.8, -9.2, 10.0, 10.0, Y, 3.6, ["KANTIN", "JAGA KEBERSIHAN", "ANTRE DI KIRI"]],
	["H04", "DAPUR", -19.8, -16.8, 10.0, 7.0, Y, 3.2, ["DAPUR", "AWAS PANAS", "CUCI TANGAN"], {"wall": "wall_r", "floor": "floor_r"}],
	["H05", "KAMAR AWAK", -33.0, -4.6, 9.0, 10.0, Y, 3.2, ["KAMAR AWAK", "JAGA KETENANGAN", "PERIKSA MASKER"]],
	["H06", "KLINIK", -33.0, -13.2, 9.0, 8.0, Y, 3.2, ["KLINIK", "CUCI TANGAN", "STERIL"], {"wall": "wall_r", "floor": "floor_r"}],
	["H07", "KAMAR RATIH", -31.0, -20.0, 7.0, 6.2, Y, 3.2, ["RUANG PRIBADI", "JANGAN DISENTUH"]],
	["LFH", "LIFT BARANG", -19.8, -21.0, 3.6, 3.6, Y, 3.0, ["LIFT BARANG", "BEBAN 2.000 KG"], {"wall": "metal_light", "floor": "floor_m", "stripe": "yellow"}],
]
## [a, b, pusat, lebar, tinggi, ruang tempat berdiri]
const PINTU := [
	["A02", "H01", -21.9, 1.8, 2.6, "A02", 0.85], ["H01", "H02", 4.4, 1.8, 2.6], ["H01", "H03", -2.6, 1.8, 2.6], ["H03", "H04", -12.4, 1.8, 2.6],
	["H01", "H05", 2.6, 1.8, 2.6], ["H01", "H06", -9.2, 1.8, 2.6], ["H05", "H06", -30.6, 1.8, 2.6, "H06"], ["H01", "H07", -16.6, 1.8, 2.6],
	["H01", "LFH", -18.5, 1.8, 2.6],
]


static func define() -> void:
	B.mulai()
	B.ruang(TAB, ST)
	B.pintu(PINTU)
	B.jendela("H03", "H04", -17.0, 2.0, 1.0, 1.1)
	Rm.window("H01", "N", -21.9, 1.6, 1.0, 1.3)
	Rm.window("H07", "W", -15.9, 1.6, 1.0, 1.3)


static func dress() -> void:
	_h01()
	_h02()
	_h03()
	_h04()
	_h05()
	_h06()
	_h07()
	B.lift("LFH", "DEK HUNIAN")
	B.pasang_pintu("H")
	B.hemat("H")


static func _h01() -> void:
	var id := "H01"
	var n := Rm.enter(id)
	B.plafon(id, 0.55, -0.5)
	B.lampu(id, [[-21.9, 5.6, 90, ""], [-21.9, 1.0, 90, "mati"], [-21.9, -3.8, 90, "warm"], [-21.9, -8.2, 90, ""], [-21.9, -12.6, 90, "mati"], [-21.9, -17.2, 90, "red"]])
	B.kurung(id, "E", -7.4, 2.0)
	Rm.floor_strip(n, Vector3(-20.75, Y, -19.8), Vector3(-20.75, Y, 7.2), 0.1, "stripe_h")
	# barikade 1: peti merapat ke barat, celah di timur
	B.rapat(id, "crate_m", "W", -0.75, 0.08)
	B.taruh(id, "crate_s", -22.72, -0.62, 12.0, 1.2)
	B.papan_kayu(id, -22.7, 0.12, 0.0, 1.0, 3)
	# barikade 2: meja rebah dari timur
	B.meja_rebah(id, -21.12, -6.3, 0.0, 1.3)
	B.rapat(id, "crate_s", "E", -5.3, 0.08)
	# barikade 3: sekat api setengah lorong dan drum
	B.sekat(id, Vector2(-23.36, -13.0), Vector2(-22.1, -13.0), 2.3, "metal_light", 1.1)
	B.taruh(id, "barrel", -22.98, -13.45, 40.0)
	B.taruh(id, "barrel", -20.8, -11.6, 10.0)
	var bk := B.rapat(id, "bangku", "W", -4.4)
	B.P_di(id, bk, "bangku", 0.4, 0.0)
	var r := B.rak(id, "W", -11.55)
	B.P_rak(id, r, 0.2, 0)
	B.papan(id, "W", 4.75, 2.05, "SAYAP HUNIAN", 1.1, 0.26, Color(0.95, 0.85, 0.68), "stensil")
	B.papan(id, "W", -5.0, 2.1, "▲ KLINIK   ▼ KANTIN", 1.5, 0.26)
	B.papan(id, "E", -15.6, 2.1, "▲ LIFT BARANG", 1.2, 0.26, Color(1.0, 0.78, 0.3))
	B.cerita(id, [[-13.0, -7.9], [-6.2, 0.2], [1.0, 4.4]])
	Dress.puddle(n, Vector3(-21.7, Y, -14.6), 1.5)
	B.S(id, -21.9, -15.0, 180.0)
	B.S(id, -21.7, -8.9, 180.0)
	B.S(id, -21.9, 1.6, 180.0)


static func _h02() -> void:
	var id := "H02"
	B.plafon(id, 0.45, 0.0)
	B.lampu(id, [[-16.8, 3.2, 0, "warm"], [-16.8, 5.8, 0, "warm"]])
	Rm.floor_patch(id, -18.6, 3.2, -15.2, 5.7, "kain_h", 0.012)
	B.tanda("K_PETI_H02", id, Vector3(-17.4, Y, 1.76), Vector3(-17.4, Y, 2.85), "lantai")
	B.papan(id, "N", -17.4, 1.75, "PETI BARANG", 1.0, 0.22, Color(1.0, 0.82, 0.5))
	var m := B.rapat(id, "meja_polos", "E", 4.4)
	B.K_di("K_LOG_H02", id, m, "meja_polos", -0.38, 0.0)
	B.P_di(id, m, "meja_polos", 0.45, 0.05)
	B.papan(id, "E", 4.4, 1.75, "CATATAN AWAK", 1.0, 0.22, Color(1.0, 0.82, 0.5))
	B.rapat(id, "ranjang_susun", "S", -15.2)
	var nk := B.rapat(id, "nakas", "S", -16.62)
	B.P_di(id, nk, "nakas", 0.13, 0.1)
	var r := B.rak(id, "N", -15.3)
	B.P_rak(id, r, -0.25, 0)
	B.rapat(id, "locker_row", "S", -18.4)
	B.rapat(id, "nakas", "W", 2.6)
	B.papan(id, "W", 2.3, 2.1, "RUANG AMAN", 1.2, 0.28, Color(0.6, 1.0, 0.7))
	B.T("T_H02", id, -17.2, 4.4, -90.0)


static func _h03() -> void:
	var id := "H03"
	var n := Rm.enter(id)
	B.plafon(id, 0.6, -0.55)
	B.lampu(id, [[-17.4, -6.2, 0, "warm"], [-12.2, -6.8, 0, "mati"], [-17.0, -1.6, 0, "mati"], [-11.6, -1.8, 0, ""]])
	B.kurung(id, "N", -14.6, 2.2)
	# meja saji di bawah loket
	B.taruh(id, "meja_makan", -17.0, -8.72)
	B.papan(id, "N", -17.0, 2.55, "LOKET SAJI", 1.3, 0.26, Color(1.0, 0.85, 0.6))
	# meja makan
	B.taruh(id, "meja_makan", -16.6, -6.0)
	B.taruh(id, "bangku", -16.6, -5.4)
	B.taruh(id, "bangku", -16.5, -6.62, 4.0)
	B.taruh(id, "meja_makan", -16.6, 0.32)
	B.taruh(id, "bangku", -16.6, -0.3, -3.0)
	B.taruh(id, "meja_makan", -11.75, 0.32)
	B.taruh(id, "bangku", -11.7, -0.3, 2.0)
	B.meja_rebah(id, -12.0, -5.2, 90.0)
	B.tiang(id, -14.2, -4.6, 0.45)
	B.rapat(id, "kulkas", "E", -1.75)
	B.rapat(id, "barrel", "E", -8.6)
	# papan pengumuman dengan jadwal pembukaan kantin
	var g := B.muka(id, "W", -5.5, 1.55)
	Kit.box(n, "PapanPengumuman", g + Vector3(0.015, 0, 0), Vector3(0.05, 1.1, 1.7), Kit.mat("wood"), true)
	for f: Array in [[-6.1, 1.8, 0.24, 0.32, 3.0], [-6.05, 1.35, 0.3, 0.22, -4.0], [-4.95, 1.85, 0.22, 0.3, -2.0], [-5.0, 1.38, 0.24, 0.32, 5.0]]:
		Kit.box(n, "Pengumuman", Vector3(-19.758, f[1], f[0]), Vector3(0.006, f[3], f[2]), Kit.mat("paper"), false, Vector3(f[4], 0, 0))
	B.papan(id, "W", -5.5, 2.25, "PENGUMUMAN", 1.2, 0.22)
	B.P_xy(id, -19.76, 1.55, -5.5, -18.9, -5.5, "dinding")
	B.P_xy(id, -15.95, 0.761, -6.0, -15.12, -6.0)
	B.P_xy(id, -15.92, 0.761, 0.3, -15.15, 0.1)
	var r := B.rak(id, "E", -5.2)
	B.P_rak(id, r, 0.0, 0)
	B.P_xy(id, -12.4, 0.761, 0.3, -13.15, 0.05)
	B.papan(id, "S", -11.75, 2.2, "KANTIN NADIR\nDIBUKA 14 AGUSTUS", 2.4, 0.62, Color(1.0, 0.86, 0.6))
	B.papan(id, "E", -5.2, 2.35, "BUANG SISA DI SINI", 1.4, 0.24)
	Dress.puddle(n, Vector3(-13.6, Y, -7.9), 1.6)
	B.S(id, -14.2, -7.3, 180.0)
	B.S(id, -13.2, -2.4, 90.0)
	B.S(id, -18.6, -4.2, -90.0)
	B.S(id, -11.0, -7.4, 180.0)


static func _h04() -> void:
	var id := "H04"
	var n := Rm.enter(id)
	B.plafon(id, -0.5, 0.0)
	B.lampu(id, [[-16.0, -14.6, 0, "cyan"], [-12.2, -12.4, 0, "mati"]])
	B.kurung(id, "W", -13.2, 2.1, true)
	B.rapat(id, "dapur_bak", "N", -16.6)
	var bak := B.taruh(id, "nakas", -19.4, -16.3)
	bak.name = "Nakas"
	B.rapat(id, "dapur_kompor", "N", -15.05)
	# sungkup asap di atas kompor
	Kit.box(n, "Sungkup", Vector3(-15.05, 2.12, -16.38), Vector3(1.3, 0.28, 0.8), Kit.mat("metal_light"))
	Kit.box(n, "SungkupBibir", Vector3(-15.05, 1.96, -16.37), Vector3(1.36, 0.06, 0.86), Kit.mat("metal"))
	Kit.box(n, "CerobongSungkup", Vector3(-15.05, 2.72, -16.55), Vector3(0.5, 0.98, 0.42), Kit.mat("metal_dark"))
	B.rapat(id, "kulkas", "N", -13.05)
	B.rapat(id, "kulkas", "N", -12.12)
	B.rapat(id, "shelf_unit", "N", -10.88)
	# meja kerja tengah
	var a := B.taruh(id, "meja_polos", -16.1, -12.9)
	var b := B.taruh(id, "meja_polos", -14.58, -12.9)
	B.sekat(id, Vector2(-13.86, -9.87), Vector2(-13.86, -11.3), 2.1, "metal_light", 1.0)
	var c := B.rapat(id, "crate_s", "S", -17.0, 0.09)
	B.taruh(id, "crate_m", -10.5, -10.72, 90.0)
	B.P_di(id, a, "meja_polos", -0.3, 0.05)
	B.P_xy(id, -15.85, 0.912, -16.3, -15.95, -15.5)
	B.P_xy(id, -10.5, 1.2, -11.0, -10.5, -12.0)
	B.P_di(id, b, "meja_polos", 0.3, 0.0, 0.9, -1.0)
	B.P_di(id, c, "crate_s", 0.0, 0.1)
	B.K_dinding("K_BEBAN_H04", id, "E", -13.0, 1.4, 1.2, 0.95)
	B.papan(id, "E", -13.0, 2.15, "PEMBAGI BEBAN DAPUR", 1.6, 0.24, Color(1.0, 0.78, 0.3))
	B.papan(id, "W", -11.9, 1.9, "CUCI TANGAN", 1.1, 0.24)
	Dress.puddle(n, Vector3(-12.6, Y, -14.4), 1.7)
	Rm.stain(n, Vector3(-16.4, Y + 0.012, -15.1), Vector3.UP, Vector2(1.6, 1.1), "stain", 30.0, Color(0.25, 0.05, 0.03, 0.9))
	B.S(id, -18.5, -13.8, -90.0)
	B.S(id, -11.5, -13.9, 180.0)


static func _h05() -> void:
	var id := "H05"
	var n := Rm.enter(id)
	B.plafon(id, 0.55, -0.5)
	B.lampu(id, [[-26.0, 2.6, 0, "warm"], [-30.8, 2.4, 90, "mati"], [-27.4, -2.4, 0, ""], [-31.2, -2.2, 90, "red"]])
	B.rapat(id, "ranjang_susun", "W", -0.6)
	B.rapat(id, "ranjang_susun", "W", 3.0)
	B.rapat(id, "ranjang_susun", "S", -28.9)
	B.rapat(id, "ranjang_susun", "S", -25.45)
	B.rapat(id, "ranjang_susun", "N", -25.35)
	B.rapat(id, "locker_row", "N", -28.35)
	B.sekat(id, Vector2(-29.4, 0.4), Vector2(-26.0, 0.4), 2.1, "wall_h")
	B.sekat(id, Vector2(-29.4, 0.34), Vector2(-29.4, -1.6), 2.1, "wall_h")
	B.papan(id, "S", -28.9, 2.25, "SENA", 0.7, 0.22, Color(0.95, 0.85, 0.68), "stensil")
	B.papan(id, "W", 3.0, 2.25, "BIMA", 0.7, 0.22, Color(0.95, 0.85, 0.68), "stensil")
	var nk := B.rapat(id, "nakas", "S", -27.52)
	B.P_di(id, nk, "nakas", -0.13, 0.12)
	var m := B.taruh(id, "meja_polos", -27.6, 0.82)
	B.P_di(id, m, "meja_polos", 0.35, 0.0)
	var nk2 := B.rapat(id, "nakas", "W", 0.8)
	B.P_di(id, nk2, "nakas", -0.13, 0.12)
	var r := B.rak(id, "E", -0.6)
	B.P_rak(id, r, 0.2, 0)
	var m2 := B.taruh(id, "meja_polos", -29.82, -0.6, -90.0)
	B.P_di(id, m2, "meja_polos", -0.2, 0.0)
	var c := B.taruh(id, "crate_s", -27.2, -0.22, 180.0)
	B.P_di(id, c, "crate_s", 0.0, 0.1)
	B.K_dinding("L_H05", id, "E", -1.85, 1.35, 0.5, 0.6, 0.85)
	Rm.floor_patch(id, -28.6, 1.9, -26.2, 3.6, "kain_h", 0.012)
	Kit.box(n, "KasurJatuh", Vector3(-25.0, Y + 0.075, 0.9), Vector3(0.8, 0.14, 1.7), Kit.mat("cloth"), false, Vector3(0, 14, 0))
	Rm.stain(n, Vector3(-30.9, Y + 0.012, 1.6), Vector3.UP, Vector2(1.8, 1.2), "stain", 60.0, Color(0.25, 0.05, 0.03, 0.9))
	B.S(id, -25.2, -2.1, 180.0)
	B.S(id, -30.9, -2.6, 180.0)
	B.S(id, -30.4, 2.9, -90.0)


static func _h06() -> void:
	var id := "H06"
	var n := Rm.enter(id)
	B.plafon(id, -0.5, 0.0)
	B.lampu(id, [[-31.2, -11.6, 90, "mati"], [-26.4, -11.6, 90, "cyan"], [-29.0, -7.4, 0, ""]])
	for x: float in [-32.1, -29.3]:
		B.taruh(id, "ranjang_klinik", x, -12.06, -90.0)
	B.taruh(id, "ranjang_klinik", -24.62, -12.06, -90.0)
	B.tirai(id, Vector2(-30.75, -13.05), Vector2(-30.75, -10.5), 2.2, Vector2(0.7, 1.0))
	B.tirai(id, Vector2(-27.55, -13.05), Vector2(-27.55, -10.5), 2.2)
	B.tirai(id, Vector2(-30.6, -10.45), Vector2(-27.7, -10.45), 2.2, Vector2(0.35, 0.75))
	B.sekat(id, Vector2(-26.5, -10.42), Vector2(-24.06, -10.42), 2.1, "metal_light", 1.0)
	var nk := B.rapat(id, "nakas", "N", -28.4)
	var nk2 := B.rapat(id, "nakas", "N", -25.55)
	var m := B.rapat(id, "meja_polos", "W", -8.6)
	B.P_di(id, m, "meja_polos", 0.35, 0.05)
	B.P_di(id, nk, "nakas", 0.13, 0.12, 0.85)
	B.P_di(id, nk2, "nakas", -0.13, 0.12, 0.85)
	var r := B.rak(id, "E", -6.1)
	B.P_rak(id, r, 0.2, 0)
	B.gantung(id, "wastafel", "W", -6.2, 0.008, 0.6)
	B.rapat(id, "lemari_obat", "S", -28.92)
	B.tanda("K_BRANKAS_H06", id, Vector3(-27.76, Y, -5.58), Vector3(-27.76, Y, -6.75), "lantai")
	var bk := B.rapat(id, "bangku", "S", -26.14)
	B.P_di(id, bk, "bangku", -0.3, 0.0)
	B.papan(id, "S", -25.85, 1.9, "RUANG TUNGGU KLINIK", 1.5, 0.26)
	B.papan(id, "W", -8.6, 1.9, "DOKTER JAGA", 1.1, 0.24)
	B.got(id, -29.9, -9.75, -28.7, -9.55)
	Rm.stain(n, Vector3(-28.9, Y + 0.012, -9.0), Vector3.UP, Vector2(2.0, 1.3), "stain", 15.0, Color(0.25, 0.05, 0.03, 0.9))
	B.S(id, -30.4, -8.2, -90.0)
	B.S(id, -26.6, -7.8, -90.0)


static func _h07() -> void:
	var id := "H07"
	var n := Rm.enter(id)
	B.plafon(id, 0.5, 0.0)
	B.lampu(id, [[-26.6, -16.8, 0, "warm"], [-29.7, -17.0, 90, "mati"]])
	B.rapat(id, "ranjang_susun", "N", -26.65)
	var nk := B.rapat(id, "nakas", "N", -25.2)
	var m := B.rapat(id, "meja_polos", "S", -26.3)
	B.P_di(id, m, "meja_polos", 0.2, 0.05)
	B.P_di(id, nk, "nakas", 0.13, 0.12)
	var r := B.rak(id, "N", -30.2)
	B.P_rak(id, r, 0.2, 0)
	var r2 := B.rak(id, "S", -30.1)
	B.P_rak(id, r2, -0.2, 0)
	B.sekat(id, Vector2(-28.4, -19.94), Vector2(-28.4, -18.5), 1.9, "wood")
	B.K_dinding("K_KETUKAN_H07", id, "S", -27.95, 1.4, 0.95, 0.75)
	B.papan(id, "S", -26.3, 1.95, "DR. RATIH", 0.9, 0.24, Color(0.95, 0.85, 0.68))
	Rm.floor_patch(id, -28.0, -17.9, -25.2, -15.9, "kain_h", 0.012)
	B.papan(id, "N", -26.65, 2.3, "GETARAN = SUARA", 1.3, 0.24, Color(0.95, 0.85, 0.68), "stensil")
	Dress.puddle(n, Vector3(-30.0, Y, -15.6), 1.2)
	B.S(id, -27.0, -17.0, -90.0)
