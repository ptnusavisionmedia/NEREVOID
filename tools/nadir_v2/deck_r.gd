extends RefCounted
## Dek R (Y = -6), Karantina V3: koridor bertirai, dekontaminasi, lab basah, kolam biak, kamar jenazah, gudang senjata, ruang aman, sel lift.
## Hanya dimuat bila NV2_WORK diawali v3. Koordinat: catatan NV3 01; penanda: docs/nv3/KONTRAK.md §2.

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Rm = preload("res://tools/nadir_v2/rooms.gd")
const Dress = preload("res://tools/nadir_v2/dress.gd")
const B = preload("res://tools/nadir_v2/nv3_bantu.gd")

const Y := -6.0
const ST := {"wall": "wall_r", "floor": "floor_r", "stripe": "stripe_r"}
const TAB := [
	["R01", "KORIDOR KARANTINA", -23.4, -21.0, 3.0, 17.8, Y, 3.2, ["KARANTINA", "PAKAI MASKER", "DILARANG MASUK", "BAHAN HAYATI"]],
	["R02", "DEKONTAMINASI", -19.8, -9.2, 10.0, 6.0, Y, 3.4, ["DEKONTAMINASI", "BILAS 3 MENIT", "LEPAS PAKAIAN"]],
	["R03", "LAB BASAH", -19.8, -16.8, 10.0, 7.0, Y, 3.4, ["LAB BASAH", "BAHAN HAYATI", "PAKAI SARUNG TANGAN"]],
	["R04", "KOLAM BIAK", -36.0, -19.4, 12.0, 10.0, Y, 4.4, ["KOLAM BIAK", "JANGAN DISENTUH", "BAHAN HAYATI"], {"nofloor": true}],
	["R05", "RUANG AMAN KARANTINA", -32.4, -8.8, 8.4, 5.6, Y, 3.2, ["RUANG AMAN", "PINTU DARURAT"], {"wall": "wall_h", "floor": "floor_h"}],
	["R06", "GUDANG SENJATA", -23.4, -27.6, 7.0, 6.0, Y, 3.2, ["GUDANG SENJATA", "PETUGAS BERWENANG"], {"wall": "wall_dark", "floor": "floor_m"}],
	["R07", "KAMAR JENAZAH", -36.0, -27.0, 12.0, 7.0, Y, 3.4, ["KAMAR JENAZAH", "JAGA SUHU"]],
	["LFR", "LIFT BARANG", -19.8, -21.0, 3.6, 3.6, Y, 3.0, ["LIFT BARANG", "BEBAN 2.000 KG"], {"wall": "metal_light", "floor": "floor_m", "stripe": "yellow"}],
]
const PINTU := [
	["R01", "LFR", -19.2, 1.8, 2.6], ["R01", "R02", -5.4, 1.8, 2.6], ["R02", "R03", -12.6, 1.8, 2.6], ["R01", "R03", -14.8, 1.8, 2.6, "R03"],
	["R01", "R04", -12.2, 1.8, 2.6], ["R04", "R07", -33.6, 1.8, 2.6], ["R07", "R06", -24.4, 1.8, 2.6], ["R01", "R06", -21.9, 1.8, 2.6, "R06"],
	["R01", "R05", -6.4, 1.8, 2.6], ["R05", "B05", -25.2, 1.8, 2.6, "R05"],
]
# cekungan kolam
const KX0 := -33.6
const KX1 := -26.4
const KZ0 := -17.0
const KZ1 := -12.2
const DASAR := 0.35


static func define() -> void:
	B.ruang(TAB, ST)
	B.pintu(PINTU)


static func dress() -> void:
	_r01()
	_r02()
	_r03()
	_r04()
	_r05()
	_r06()
	_r07()
	B.lift("LFR", "DEK KARANTINA")
	B.pasang_pintu("R")
	B.hemat("R")


static func _r01() -> void:
	var id := "R01"
	var n := Rm.enter(id)
	B.plafon(id, 0.55, -0.5)
	B.lampu(id, [[-21.9, -5.2, 90, "cyan"], [-21.9, -8.6, 90, "mati"], [-21.9, -12.2, 90, ""], [-21.9, -15.6, 90, "mati"], [-21.9, -19.2, 90, "red"]])
	B.tirai(id, Vector2(-23.36, -8.0), Vector2(-20.44, -8.0), 2.5, Vector2(0.35, 0.65))
	B.tirai(id, Vector2(-23.36, -16.9), Vector2(-20.44, -16.9), 2.5, Vector2(0.5, 0.8))
	B.got(id, -22.02, -15.9, -21.78, -9.0)
	var r := B.rak(id, "E", -9.0)
	B.P_rak(id, r, 0.0, 0)
	var bk := B.rapat(id, "bangku", "W", -17.0)
	B.P_di(id, bk, "bangku", 0.3, 0.0)
	B.rapat(id, "barrel", "E", -11.6)
	B.rapat(id, "barrel", "E", -12.35)
	B.rapat(id, "crate_s", "W", -4.0, 0.08)
	B.rapat(id, "crate_s", "E", -17.3, 0.08)
	# karang menjalar dari pintu kolam
	B.sarang(id, "W", -9.6)
	B.taruh(id, "sarang_telur", -22.95, -13.7, 40.0)
	B.papan(id, "W", -4.4, 2.1, "KARANTINA", 1.1, 0.26, Color(0.6, 0.95, 1.0), "stensil")
	B.papan(id, "E", -7.75, 2.1, "PAKAI MASKER", 1.0, 0.26)
	B.papan(id, "E", -10.2, 2.1, "▲ LIFT BARANG", 1.1, 0.26, Color(1.0, 0.78, 0.3))
	Dress.puddle(n, Vector3(-21.6, Y, -11.0), 1.6)
	Dress.puddle(n, Vector3(-22.2, Y, -18.4), 1.3)
	B.S(id, -21.9, -10.4, 180.0)
	B.S(id, -21.9, -14.8, 180.0)
	B.S(id, -21.9, -18.9, 180.0)


static func _r02() -> void:
	var id := "R02"
	var n := Rm.enter(id)
	B.plafon(id, -0.5, 0.0)
	B.lampu(id, [[-17.6, -5.0, 0, "cyan"], [-11.6, -5.0, 0, ""]])
	B.kurung(id, "N", -18.6, 2.6, true)
	# bilik bilas di sisi utara
	for x: float in [-17.25, -15.45, -13.86]:
		B.sekat(id, Vector2(x, -9.14), Vector2(x, -7.2), 2.1, "wall_r")
	B.tirai(id, Vector2(-19.7, -7.18), Vector2(-17.3, -7.18), 2.15, Vector2(0.3, 0.7))
	B.tirai(id, Vector2(-17.2, -7.18), Vector2(-15.5, -7.18), 2.15)
	for x: float in [-18.55, -16.35]:
		B.got(id, x - 0.4, -8.6, x + 0.4, -7.8)
		Kit.pipe_path(n, "PipaBilas", [Vector3(x, Y + 0.9, -9.14), Vector3(x, Y + 2.3, -9.14), Vector3(x, Y + 2.3, -8.55)], 0.018, Kit.mat("metal"))
		Kit.cyl(n, "KepalaBilas", Vector3(x, Y + 2.262, -8.52), 0.09, 0.045, Kit.mat("metal"), false, Vector3.ZERO, 18)
		Kit.box(n, "KatupBilas", Vector3(x, Y + 1.32, -9.155), Vector3(0.24, 0.1, 0.1), Kit.mat("metal"))
	var nk := B.rapat(id, "nakas", "N", -14.66)
	B.P_di(id, nk, "nakas", 0.13, 0.12)
	B.tirai(id, Vector2(-13.7, -7.1), Vector2(-13.7, -3.25), 2.5, Vector2(0.3, 0.75))
	B.rapat(id, "diving_suit", "S", -18.75)
	B.rapat(id, "locker_row", "S", -16.7)
	B.rapat(id, "locker_row", "S", -15.1)
	var m := B.rapat(id, "meja_polos", "S", -12.0)
	B.P_di(id, m, "meja_polos", 0.0, 0.05)
	var r := B.rak(id, "E", -7.6)
	B.P_rak(id, r, 0.0, 0)
	B.K_dinding("L_R02", id, "E", -4.6, 1.35, 0.5, 0.6, 0.85)
	B.papan(id, "S", -12.0, 2.1, "BILAS 3 MENIT", 1.3, 0.26, Color(0.6, 0.95, 1.0))
	B.papan(id, "W", -8.0, 2.4, "DEKONTAMINASI", 1.4, 0.26, Color(0.6, 0.95, 1.0))
	Dress.puddle(n, Vector3(-18.4, Y, -8.0), 1.5)
	Dress.puddle(n, Vector3(-15.8, Y, -6.0), 1.8)
	B.S(id, -17.3, -5.8, 180.0)
	B.S(id, -11.2, -6.0, 180.0)


static func _r03() -> void:
	var id := "R03"
	var n := Rm.enter(id)
	B.plafon(id, -0.5, 0.45)
	B.lampu(id, [[-15.6, -13.0, 0, "cyan"], [-12.1, -14.6, 0, "mati"], [-18.4, -11.4, 90, ""]])
	B.kurung(id, "E", -10.6, 2.4)
	var lab: Array = []
	for x: float in [-15.6, -12.1]:
		lab.append(B.taruh(id, "meja_lab", x, -12.61, 0.0))
		lab.append(B.taruh(id, "meja_lab", x, -13.39, 180.0))
	B.K_di("K_TAKARAN_R03", id, lab[0], "meja_lab", -0.2, 0.15)
	B.papan(id, "S", -18.9, 2.4, "TAKAR SESUAI RESEP", 1.3, 0.26, Color(0.6, 0.95, 1.0))
	B.P_di(id, lab[1], "meja_lab", -0.2, 0.15)
	B.P_di(id, lab[2], "meja_lab", 0.62, 0.22)
	B.P_di(id, lab[3], "meja_lab", -0.2, 0.15)
	B.rapat(id, "lemari_asam", "N", -15.8)
	B.taruh(id, "tabung_sampel", -12.55, -16.1)
	B.taruh(id, "tabung_sampel", -10.8, -16.1)
	B.rapat(id, "lemari_obat", "S", -18.9)
	var r := B.rak(id, "S", -16.65)
	B.P_rak(id, r, 0.0, 0)
	B.gantung(id, "wastafel", "S", -15.2, 0.008, 0.6)
	var r2 := B.rak(id, "E", -11.2)
	B.P_rak(id, r2, 0.2, 0)
	B.papan(id, "N", -11.7, 3.1, "SPESIMEN HIDUP", 1.3, 0.26, Color(0.6, 1.0, 0.7))
	B.got(id, -18.0, -11.35, -14.2, -11.17)
	B.taruh(id, "nv2_shards", -11.8, -14.7, 30.0)
	Dress.puddle(n, Vector3(-11.8, Y, -14.9), 2.0)
	B.S(id, -18.1, -12.7, -90.0)
	B.S(id, -14.6, -11.15, 90.0)
	B.S(id, -18.3, -15.75, 180.0)


static func _r04() -> void:
	var id := "R04"
	var R: Dictionary = Rm.ROOMS[id]
	var n := Rm.enter(id)
	var m := Kit.mat("floor_r")
	# lantai mengelilingi cekungan (atas di Y)
	for f: Array in [[R.x0 - 0.3, R.z0 - 0.3, R.x1 + 0.3, KZ0], [R.x0 - 0.3, KZ1, R.x1 + 0.3, R.z1 + 0.3], [R.x0 - 0.3, KZ0, KX0, KZ1], [KX1, KZ0, R.x1 + 0.3, KZ1]]:
		Kit.box(n, "Piso", Vector3((f[0] + f[2]) / 2.0, Y - 0.15, (f[1] + f[3]) / 2.0), Vector3(f[2] - f[0], 0.3, f[3] - f[1]), m, true)
	var yb := Y - DASAR
	Kit.box(n, "DasarKolam", Vector3((KX0 + KX1) / 2.0, yb - 0.1, (KZ0 + KZ1) / 2.0), Vector3(KX1 - KX0 + 0.6, 0.2, KZ1 - KZ0 + 0.6), m, true)
	for s: float in [KZ0 - 0.06, KZ1 + 0.06]:
		Kit.box(n, "SisiKolam", Vector3((KX0 + KX1) / 2.0, Y - 0.24, s), Vector3(KX1 - KX0, 0.4, 0.13), Kit.mat("concrete"), true)
	# lereng masuk di sisi barat dan timur (19 derajat), jadi pemain tidak pernah terjebak
	B.jala(n, "LerengKolam", [
		[Vector3(KX0, Y - 0.001, KZ0), Vector3(KX0 + 1.0, yb + 0.001, KZ0), Vector3(KX0 + 1.0, yb + 0.001, KZ1), Vector3(KX0, Y - 0.001, KZ1)],
		[Vector3(KX1 - 1.0, yb + 0.001, KZ0), Vector3(KX1, Y - 0.001, KZ0), Vector3(KX1, Y - 0.001, KZ1), Vector3(KX1 - 1.0, yb + 0.001, KZ1)]], "floor_r")
	# lereng di kedua sisi panjang jembatan: tanpa ini tepinya undakan 0,35 m yang menghentikan pemain
	B.jala(n, "LerengJembatan", [
		[Vector3(-31.65, yb + 0.001, KZ0), Vector3(-30.65, Y - 0.001, KZ0), Vector3(-30.65, Y - 0.001, KZ1), Vector3(-31.65, yb + 0.001, KZ1)],
		[Vector3(-29.35, Y - 0.001, KZ0), Vector3(-28.35, yb + 0.001, KZ0), Vector3(-28.35, yb + 0.001, KZ1), Vector3(-29.35, Y - 0.001, KZ1)]], "floor_r")
	# bibir kolam dan pagar di sisi tegak
	for s: float in [KZ0 - 0.12, KZ1 + 0.12]:
		Rm.floor_strip(n, Vector3(KX0, Y, s), Vector3(KX1, Y, s), 0.14, "hazard")
		Rm.rail(n, Vector3(KX0 + 0.05, Y, s), Vector3(-30.75, Y, s), 1.05)
		Rm.rail(n, Vector3(-29.25, Y, s), Vector3(KX1 - 0.05, Y, s), 1.05)
	for s: float in [KX0 - 0.12, KX1 + 0.12]:
		Rm.floor_strip(n, Vector3(s, Y, KZ0), Vector3(s, Y, KZ1), 0.14, "hazard")
	# jembatan kisi di tengah, rata dengan lantai
	Kit.box(n, "JembatanKisi", Vector3(-30.0, Y - 0.03, (KZ0 + KZ1) / 2.0), Vector3(1.3, 0.06, KZ1 - KZ0 - 0.01), Kit.mat("grate"), true)
	for x: float in [-30.6, -29.4]:
		Kit.box(n, "BalokJembatan", Vector3(x, Y - 0.1, (KZ0 + KZ1) / 2.0), Vector3(0.07, 0.08, KZ1 - KZ0 - 0.02), Kit.mat("metal_dark"))
		for z: float in [-15.8, -13.4]:
			Kit.box(n, "KakiJembatan", Vector3(x, Y - 0.24, z), Vector3(0.07, 0.24, 0.07), Kit.mat("metal_dark"))
	# permukaan air: mesh tersendiri
	var air := MeshInstance3D.new()
	air.name = "K3_AIR_R04"
	var pm := PlaneMesh.new()
	pm.size = Vector2(KX1 - KX0 - 0.02, KZ1 - KZ0 - 0.02)
	pm.subdivide_width = 11
	pm.subdivide_depth = 9
	air.mesh = pm
	air.material_override = Kit.mat("air_kolam")
	air.position = Vector3((KX0 + KX1) / 2.0, Y - 0.12, (KZ0 + KZ1) / 2.0)
	air.set_meta("tanpa_gabung", true)
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Kit._own(air, n)
	B.plafon(id, 0.6, -0.6, "metal", 0.1)
	B.lampu(id, [[-33.6, -11.0, 0, "cyan"], [-26.0, -11.0, 0, "mati"], [-30.0, -15.6, 90, "cyan"], [-25.4, -17.4, 90, ""], [-34.6, -17.6, 90, "red"]])
	# katup pengatur air
	for k: Array in [["K_KATUP1_R04", "W", -15.4, "nv2_merah", "KATUP MERAH", Color(1.0, 0.45, 0.4)], ["K_KATUP2_R04", "N", -28.0, "k3_biru", "KATUP BIRU", Color(0.5, 0.75, 1.0)], ["K_KATUP3_R04", "E", -15.4, "pipe_p03", "KATUP KUNING", Color(1.0, 0.85, 0.3)]]:
		B.K_dinding(k[0], id, k[1], k[2], 1.2, 0.8, 0.9)
		B.pipa_naik(id, k[1], k[2], 1.66, k[3])
		B.papan(id, k[1], k[2] + 0.85, 2.0, k[4], 0.8, 0.22, k[5])
	B.taruh(id, "tabung_sampel", -28.0, -10.1, 180.0)
	B.taruh(id, "tabung_sampel", -31.9, -10.1, 180.0)
	B.papan(id, "S", -29.2, 3.0, "KOLAM BIAK 4", 1.2, 0.3, Color(0.6, 1.0, 0.7))
	var mj := B.rapat(id, "meja_polos", "S", -35.1)
	B.P_di(id, mj, "meja_polos", 0.2, 0.05)
	var c := B.rapat(id, "crate_s", "N", -24.65, 0.09)
	B.P_di(id, c, "crate_s", 0.0, 0.1)
	var r := B.rak(id, "S", -25.0)
	B.P_rak(id, r, -0.2, 0)
	B.tanda("P_R04_%d" % B._no(B.N_P, id), id, Vector3(-32.12, yb, -14.6), Vector3(-32.12, yb, -15.75), "lantai")
	B.taruh(id, "sarang_gumpal", -35.3, -18.75, 30.0)
	B.sarang(id, "W", -11.4)
	B.taruh(id, "sarang_telur", -32.12, -12.95, 80.0, -DASAR)
	B.taruh(id, "sarang_telur", -27.88, -16.2, 200.0, -DASAR)
	B.S(id, -34.4, -14.4, -90.0)
	B.S(id, -25.4, -16.4, 180.0)
	B.S(id, -29.95, -10.75, -90.0)
	B.S(id, -30.4, -18.2, 180.0)


static func _r05() -> void:
	var id := "R05"
	B.plafon(id, 0.45, 0.0)
	B.lampu(id, [[-30.0, -6.0, 0, "warm"], [-26.2, -6.0, 0, "warm"]])
	Rm.floor_patch(id, -30.4, -7.0, -26.8, -4.9, "kain_h", 0.012)
	B.tanda("K_PETI_R05", id, Vector3(-28.4, Y, -8.44), Vector3(-28.4, Y, -7.35), "lantai")
	B.papan(id, "N", -28.4, 1.75, "PETI BARANG", 1.0, 0.22, Color(1.0, 0.82, 0.5))
	var m := B.rapat(id, "meja_polos", "W", -6.0)
	B.K_di("K_LOG_R05", id, m, "meja_polos", -0.38, 0.0)
	B.P_di(id, m, "meja_polos", 0.45, 0.05)
	B.rebah(0.33, 0.024)
	B.papan(id, "W", -6.0, 1.75, "CATATAN AWAK", 1.0, 0.22, Color(1.0, 0.82, 0.5))
	B.rapat(id, "ranjang_susun", "S", -28.45)
	B.rapat(id, "lemari_obat", "S", -31.6)
	var nk := B.rapat(id, "nakas", "S", -29.85)
	B.P_di(id, nk, "nakas", 0.13, 0.12)
	var r := B.rak(id, "N", -25.0)
	B.P_rak(id, r, -0.2, 0)
	B.rapat(id, "crate_s", "N", -31.6, 0.08)
	B.papan(id, "E", -4.4, 2.1, "RUANG AMAN", 1.2, 0.28, Color(0.6, 1.0, 0.7))
	B.T("T_R05", id, -27.4, -5.95, 90.0)


static func _r06() -> void:
	var id := "R06"
	var n := Rm.enter(id)
	B.plafon(id, -0.45, 0.45)
	B.lampu(id, [[-21.4, -24.6, 90, ""], [-18.0, -24.6, 90, "warm"]])
	B.kurung(id, "W", -26.6, 2.2, true)
	B.rapat(id, "rak_senjata", "N", -19.5)
	B.rapat(id, "rak_senjata", "N", -17.6)
	var c := B.taruh(id, "crate_m", -19.7, -24.4)
	B.P_xy(id, -19.7, 1.217, -24.4, -19.7, -23.2)
	B.rebah(0.21, 0.0365)
	var m := B.rapat(id, "meja_polos", "E", -23.4)
	B.P_di(id, m, "meja_polos", -0.35, 0.05)
	B.P_di(id, m, "meja_polos", 0.35, 0.05)
	var r := B.rak(id, "S", -18.3)
	B.P_rak(id, r, -0.3, 0)
	B.P_rak(id, r, 0.3, 0)
	var c2 := B.rapat(id, "crate_s", "N", -22.75, 0.09)
	B.P_di(id, c2, "crate_s", 0.0, 0.1)
	c.name = "PetiAmunisi"
	# kerangkeng tempat senjata: sekat rendah berkaca di depan rak
	B.sekat(id, Vector2(-21.0, -27.54), Vector2(-21.0, -26.0), 2.2, "metal_light", 1.0)
	B.papan(id, "N", -18.55, 2.45, "GUDANG SENJATA", 1.6, 0.3, Color(1.0, 0.6, 0.4), "stensil")
	B.papan(id, "E", -26.2, 1.9, "PETUGAS BERWENANG", 1.3, 0.26, Color(1.0, 0.78, 0.3))
	Rm.floor_patch(id, -23.2, -22.0, -20.6, -21.7, "hazard", 0.012)
	Dress.puddle(n, Vector3(-21.8, Y, -25.6), 1.2)
	B.S(id, -21.9, -25.0, 180.0)
	B.S(id, -18.0, -25.9, 90.0)


static func _r07() -> void:
	var id := "R07"
	var n := Rm.enter(id)
	B.plafon(id, -0.5, 0.0)
	B.lampu(id, [[-33.8, -23.2, 90, "mati"], [-30.4, -23.2, 0, "cyan"], [-26.8, -22.6, 90, ""], [-34.6, -21.0, 0, "red"]])
	B.rapat(id, "laci_jenazah", "N", -32.0)
	B.rapat(id, "laci_jenazah_buka", "N", -28.0)
	B.rapat(id, "laci_jenazah", "W", -22.6)
	var o1 := B.taruh(id, "meja_otopsi", -30.5, -23.2)
	var o2 := B.taruh(id, "meja_otopsi", -27.0, -22.8, 90.0)
	B.P_xy(id, -30.1, 0.881, -23.1, -30.1, -22.25)
	var m := B.rapat(id, "meja_polos", "S", -24.9)
	B.P_di(id, m, "meja_polos", 0.1, 0.05)
	var r := B.rak(id, "S", -31.25)
	B.P_rak(id, r, 0.2, 0)
	B.P_xy(id, -27.0, 0.881, -22.4, -26.05, -22.4)
	var nk := B.rapat(id, "nakas", "N", -25.0)
	B.P_di(id, nk, "nakas", 0.13, 0.12)
	B.gantung(id, "wastafel", "S", -28.2, 0.008, 0.6)
	B.tirai(id, Vector2(-28.75, -24.0), Vector2(-28.75, -20.06), 2.4, Vector2(0.15, 0.55))
	B.got(id, -31.4, -21.95, -29.6, -21.8)
	B.papan(id, "S", -24.9, 2.0, "CATATAN OTOPSI", 1.2, 0.24, Color(0.6, 0.95, 1.0))
	Rm.stain(n, Vector3(-30.4, Y + 0.012, -24.3), Vector3.UP, Vector2(1.8, 1.2), "stain", 40.0, Color(0.25, 0.05, 0.03, 0.9))
	Dress.puddle(n, Vector3(-33.8, Y, -21.6), 1.5)
	o1.name = "MejaOtopsi1"
	o2.name = "MejaOtopsi2"
	B.S(id, -34.0, -25.3, 180.0)
	B.S(id, -29.15, -24.75, 180.0)
	B.S(id, -25.4, -22.1, 180.0)
	B.S(id, -32.7, -21.9, 180.0)
