extends RefCounted
## C03 Hanggar V2 (NV2 M04): 26 x 20 m, X 13,6..39,6, Z 2..22. Ceruk barat, bak, rel pengunci (pemukul K-2 utara/selatan),
## peti 2 dengan pembuka kait, ceruk timur CP7 dengan soket aktuator dan tuas, palka barat daya ke C04, bukaan C05 (4,5 m).

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Rm = preload("res://tools/nadir_v2/rooms.gd")
const Dress = preload("res://tools/nadir_v2/dress.gd")
const Nm = preload("res://tools/nadir_v2/nv2_mech.gd")
const Nb = preload("res://tools/nadir_v2/nv2_build.gd")

const Y := -14.0
const PH := 2.6              # tinggi pelat pelindung
const REL_X := 26.6
const REL_Z0 := 8.5
const REL_Z1 := 15.5
const PETI2 := Vector3(24.0, Y, 19.5)
const K2N := Vector3(26.6, Y, 4.4)
const K2S := Vector3(32.0, Y, 19.6)
const AKT := Vector3(39.2, Y, 10.4)
const TUASR := Vector3(39.2, Y, 11.8)
const PALKA := Vector3(18.6, Y, 22.0)
const BAK := Vector3(15.4, Y, 4.2)

# ceruk pemain: nama, pusat (X,Z), jalur
const CERUK := {
	"BARAT": Vector3(15.6, Y, 11.0), "UTARA_BAK": Vector3(19.1, Y, 3.0), "UTARA_BARAT": Vector3(23.9, Y, 3.0),
	"UTARA_TIMUR": Vector3(29.7, Y, 3.0), "TIMUR_DINDING": Vector3(38.6, Y, 3.0), "PALKA": Vector3(18.5, Y, 20.9),
	"PETI2": Vector3(24.0, Y, 21.0), "SELATAN_SETELAH_PETI": Vector3(27.9, Y, 21.0), "SELATAN_DALAM_K2": Vector3(36.1, Y, 21.0),
	"PILAR_BARAT": Vector3(24.4, Y, 12.6), "PELINDUNG_TIMUR": Vector3(28.8, Y, 12.6), "TIMUR_CP7": Vector3(38.0, Y, 11.0),
}


static func build() -> void:
	var n := Rm.enter("C03")
	_floor(n)
	_niche_w(n)
	_bak(n)
	_bays(n)
	_columns(n)
	_east_niche(n)
	_peti(n)
	_k2(n)
	_pockets(n)
	_props(n)
	_lights_signs(n)
	_pipes(n)
	_mechs(n)
	_markers()


# ---------------------------------------------------------------- marka lantai
static func _floor(n: Node3D) -> void:
	var red := "nv2_merah"
	# panah merah arah masuk Penghantam dari C05 (X 35)
	Rm.floor_strip(n, Vector3(35.0, Y, 2.5), Vector3(35.0, Y, 5.4), 0.32, red)
	Rm.floor_strip(n, Vector3(34.55, Y, 5.1), Vector3(35.0, Y, 5.9), 0.28, red)
	Rm.floor_strip(n, Vector3(35.45, Y, 5.1), Vector3(35.0, Y, 5.9), 0.28, red)
	Rm.floor_strip(n, Vector3(33.9, Y, 3.0), Vector3(33.9, Y, 5.2), 0.12, "hazard")
	Rm.floor_strip(n, Vector3(36.1, Y, 3.0), Vector3(36.1, Y, 5.2), 0.12, "hazard")
	# garis rute pinggir dan tengah (kuning) dan lingkar putar
	Rm.floor_strip(n, Vector3(17.2, Y, 6.2), Vector3(34.4, Y, 6.2), 0.1, "yellow")
	Rm.floor_strip(n, Vector3(35.6, Y, 6.2), Vector3(37.0, Y, 6.2), 0.1, "yellow")
	Rm.floor_strip(n, Vector3(17.2, Y, 17.2), Vector3(37.0, Y, 17.2), 0.1, "yellow")
	Rm.floor_strip(n, Vector3(17.6, Y, 11.0), Vector3(23.4, Y, 11.0), 0.14, "stripe_c")
	Rm.floor_strip(n, Vector3(29.6, Y, 11.0), Vector3(34.05, Y, 11.0), 0.14, "stripe_c")
	# bingkai peringatan rumah palang (empat garis bahaya di sekeliling, tidak menumpuk pelat palang)
	for dx in [-0.75, 0.75]:
		Rm.floor_strip(n, Vector3(REL_X + dx, Y, REL_Z0 - 0.3), Vector3(REL_X + dx, Y, REL_Z1 + 0.3), 0.14, "hazard")
	Rm.floor_strip(n, Vector3(REL_X - 0.6, Y, REL_Z0 - 0.3), Vector3(REL_X + 0.6, Y, REL_Z0 - 0.3), 0.14, "hazard")
	Rm.floor_strip(n, Vector3(REL_X - 0.6, Y, REL_Z1 + 0.3), Vector3(REL_X + 0.6, Y, REL_Z1 + 0.3), 0.14, "hazard")
	for p in [Vector3(21.0, Y, 12.0), Vector3(32.0, Y, 12.0)]:
		Kit.torus(n, "LingkarPutar", p + Vector3(0, 0.008, 0), 3.0, 0.03, Kit.mat("yellow"))
	# titik umpan (lantai) utara dan selatan
	for p in [K2N, K2S]:
		Kit.torus(n, "TitikUmpan", p + Vector3(0, 0.008, 0), 0.7, 0.04, Kit.mat("lamp_cyan"))
		Kit.torus(n, "TitikUmpanDalam", p + Vector3(0, 0.008, 0), 0.35, 0.03, Kit.mat("nv2_putih"))


# ---------------------------------------------------------------- bay perlindungan
## bay pada dinding utara/selatan: interior [xa,xb] x 2 m dari dinding; pelat depan, pelat ujung
static func _bay(n: Node3D, nm: String, xa: float, xb: float, north: bool, end_w: bool, end_e: bool, front: bool) -> void:
	var zw: float = 2.0 if north else 22.0
	var zf: float = 4.1 if north else 19.9
	var sgn: float = 1.0 if north else -1.0
	var zc: float = zw + sgn * 1.1          # pusat pelat ujung (menutup dinding hingga pelat depan)
	var xl := xa - (0.2 if end_w else 0.0)
	var xr := xb + (0.2 if end_e else 0.0)
	if front:
		Nb.plate(n, nm + "_Depan", (xl + xr) / 2.0, zf, xr - xl, 0.2, Y, PH, true)
	if end_w:
		Nb.plate(n, nm + "_UjungB", xa - 0.1, zc, 2.2, 0.2, Y, PH, false)
	if end_e:
		Nb.plate(n, nm + "_UjungT", xb + 0.1, zc, 2.2, 0.2, Y, PH, false)
	# pelat penahan benturan (bollard kuning) di sudut depan bay
	var bol: Array = []
	if end_w:
		bol.append(xa - 0.25)
	if end_e:
		bol.append(xb + 0.25)
	for bx in bol:
		Kit.cyl(n, nm + "_Bollard", Vector3(bx, Y + 0.45, zf + sgn * 0.45), 0.09, 0.9, Kit.mat("yellow"), true, Vector3.ZERO, 10)
	# marka lantai ceruk
	Rm.floor_strip(n, Vector3(xa + 0.1, Y, zw + sgn * 1.0), Vector3(xb - 0.1, Y, zw + sgn * 1.0), 1.5, "stripe_c")
	var l := Kit.label(n, "AMAN", Vector3((xa + xb) / 2.0, Y + 0.013, zw + sgn * 1.0), 0, 0.007, Color(0.9, 1.0, 0.95), 64)
	l.rotation_degrees = Vector3(-90, 0 if north else 180, 0)


static func _bays(n: Node3D) -> void:
	_bay(n, "NB1", 18.0, 20.2, true, true, false, true)
	_bay(n, "NB2", 22.8, 25.0, true, false, true, true)
	_bay(n, "NB3", 28.6, 30.8, true, true, false, true)
	_bay(n, "NB4", 37.6, 39.6, true, true, false, false)
	_bay(n, "SB1", 17.4, 19.6, false, true, false, false)
	_bay(n, "SB3", 26.8, 29.0, false, true, false, true)
	_bay(n, "SB4", 35.0, 37.2, false, false, true, true)


# ---------------------------------------------------------------- pilar tengah
static func _columns(n: Node3D) -> void:
	for p in [Vector3(24.4, Y, 11.0), Vector3(28.8, Y, 11.0)]:
		Kit.box(n, "Kolom", p + Vector3(0, 3.5, 0), Vector3(1.2, 7.0, 1.2), Kit.mat("concrete"), true)
		for yy in [0.4, 3.5, 6.6]:
			Kit.box(n, "CincinKolom", p + Vector3(0, yy, 0), Vector3(1.34, 0.16, 1.34), Kit.mat("wall_dark"))
		Kit.box(n, "PitaKolom", p + Vector3(0, 1.2, 0.0), Vector3(1.22, 0.8, 1.22), Kit.mat("hazard"))
		Kit.box(n, "PelatKaki", p + Vector3(0, 0.05, 0), Vector3(1.8, 0.1, 1.8), Kit.mat("metal_dark"))
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				Kit.cyl(n, "BautKaki", p + Vector3(sx * 0.78, 0.13, sz * 0.78), 0.04, 0.06, Kit.mat("metal"), false, Vector3.ZERO, 6)


# ---------------------------------------------------------------- ceruk barat (C03_CerukBarat)
static func _niche_w(n: Node3D) -> void:
	# kepala plat utara dan selatan ceruk; bukaan 1,9 m ke jalur utara dan selatan; penahan miring di timur
	Nb.plate(n, "CerukBarat_StubU", 14.5, 9.1, 1.8, 0.2, Y, PH, true)
	Nb.plate(n, "CerukBarat_StubS", 14.5, 12.9, 1.8, 0.2, Y, PH, true)
	var pm := Kit.node3d(n, "PenahanMiring", Vector3(17.35, Y, 11.0), Vector3(0, 12, 0))
	Kit.box(pm, "Pelat", Vector3(0, PH / 2.0, 0), Vector3(0.2, PH, 3.2), Kit.mat("metal_dark"), true)
	Kit.box(pm, "Pita", Vector3(0, 0.5, 0), Vector3(0.222, 0.28, 3.1), Kit.mat("hazard"))
	Kit.box(pm, "Rusuk", Vector3(0.14, PH / 2.0, 0), Vector3(0.08, PH, 0.2), Kit.mat("metal_light"))
	for sz in [-1, 1]:
		Kit.cyl(pm, "BollardMiring", Vector3(0.45, 0.45, sz * 1.5), 0.09, 0.9, Kit.mat("yellow"), true, Vector3.ZERO, 10)
	# denah dan dua tombol umpan di muka barat penahan (menghadap barat ke pintu masuk)
	var g := Kit.node3d(pm, "PapanUmpan", Vector3(-0.12, 0, 0), Vector3(0, 0, 0))
	Kit.box(g, "Denah", Vector3(0, 1.55, 0), Vector3(0.03, 0.95, 1.5), Kit.mat("black"))
	Kit.box(g, "DenahLayar", Vector3(-0.02, 1.6, 0), Vector3(0.012, 0.8, 1.38), Kit.mat("nv2_layar"))
	Kit.sign_plate(g, "DENAH HANGGAR", Vector3(-0.025, 2.15, 0), -90, 1.4, 0.2, Color(0.6, 1.0, 0.9), "black", 0.003)
	# ikon sederhana pada denah: palka (barat daya), panel (timur), peti 2 (selatan)
	Kit.box(g, "IkonPalka", Vector3(-0.03, 1.38, 0.5), Vector3(0.012, 0.12, 0.12), Kit.mat("lamp_warm"))
	Kit.box(g, "IkonPanel", Vector3(-0.03, 1.72, -0.55), Vector3(0.012, 0.12, 0.12), Kit.mat("lamp_cyan"))
	Kit.box(g, "IkonPeti2", Vector3(-0.03, 1.38, 0.1), Vector3(0.012, 0.1, 0.16), Kit.mat("nv2_putih"))
	Nb.label_fit(g, "▶ PANEL 39 m", Vector3(-0.03, 1.2, -0.3), -90, 0.6, Color(1.0, 0.85, 0.3), 40)
	for i in 2:
		var z: float = -0.4 + i * 0.8
		Kit.cyl(g, "TombolUmpan_%s" % ("U" if i == 0 else "S"), Vector3(-0.04, 0.95, z), 0.07, 0.05, Kit.mat("lamp_cyan" if i == 0 else "lamp_warm"), false, Vector3(0, 0, 90), 12)
		Nb.label_fit(g, "K-2 UTARA\n══" if i == 0 else "K-2 SELATAN\n▲", Vector3(-0.03, 0.78, z), -90, 0.6, Color(0.8, 0.95, 1.0), 40)
	# lampu kerja kecil di atas papan
	Kit.omni(n, Vector3(15.9, Y + 2.3, 11.0), Color(0.5, 0.95, 0.85), 0.9, 4.0, false, "LuzCeruk")


# ---------------------------------------------------------------- bak penampungan
static func _bak(n: Node3D) -> void:
	var c := BAK
	Kit.box(n, "BakPenampung", c + Vector3(0, 0.5, 0), Vector3(2.4, 1.0, 2.4), Kit.mat("metal_dark"), true)
	Kit.box(n, "TutupBak", c + Vector3(0, 1.03, 0), Vector3(2.46, 0.06, 2.46), Kit.mat("grate"))
	Kit.box(n, "RangkaBak", c + Vector3(0, 1.0, 0), Vector3(2.5, 0.04, 2.5), Kit.mat("yellow"))
	Kit.box(n, "PalkaBak", c + Vector3(-0.6, 1.08, -0.6), Vector3(0.6, 0.05, 0.6), Kit.mat("yellow"))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			Kit.cyl(n, "KakiBak", c + Vector3(sx * 1.1, 0.04, sz * 1.1), 0.12, 0.08, Kit.mat("metal"), false, Vector3.ZERO, 8)
	Kit.sign_plate(n, "BAK PENAMPUNGAN", c + Vector3(0, 0.65, 1.22), 0, 1.5, 0.28, Color(0.6, 1.0, 0.9), "black", 0.003)
	# kaca ukur bak di sisi timur (akses aman di timur bak)
	Kit.box(n, "PelatUkurBak", c + Vector3(1.26, 0.62, 0.0), Vector3(0.04, 0.9, 0.22), Kit.mat("black"))
	Kit.box(n, "KacaUkurBak", c + Vector3(1.285, 0.62, 0.0), Vector3(0.012, 0.8, 0.12), Kit.mat("glass"))


# ---------------------------------------------------------------- ceruk timur CP7 dan panel
static func _east_niche(n: Node3D) -> void:
	Nb.plate(n, "CerukTimur_U", 38.0, 9.3, 3.2, 0.2, Y, PH, true)
	Nb.plate(n, "CerukTimur_S", 38.0, 12.9, 3.2, 0.2, Y, PH, true)
	# penahan benturan timur: deretan tiang baja 1,3 m (pandangan ke panel tetap terbuka di atasnya dan di sela tiang); rapat bagi Penghantam dan pemain
	for i in 5:
		var bz: float = 9.9 + i * 0.55
		Kit.cyl(n, "TiangPenahanTimur", Vector3(34.5, Y + 0.65, bz), 0.2, 1.3, Kit.mat("metal_dark"), true, Vector3.ZERO, 12)
		Kit.cyl(n, "TopiTiangTimur", Vector3(34.5, Y + 1.32, bz), 0.23, 0.05, Kit.mat("yellow"), false, Vector3.ZERO, 12)
		Kit.cyl(n, "AlasTiangTimur", Vector3(34.5, Y + 0.04, bz), 0.3, 0.08, Kit.mat("metal"), false, Vector3.ZERO, 12)
	Rm.floor_strip(n, Vector3(34.5, Y, 9.5), Vector3(34.5, Y, 12.6), 0.7, "hazard")
	Rm.floor_strip(n, Vector3(36.7, Y, 11.0), Vector3(39.3, Y, 11.0), 2.6, "stripe_c")
	var l := Kit.label(n, "PULIH", Vector3(38.0, Y + 0.013, 11.0), 0, 0.007, Color(0.9, 1.0, 0.95), 64)
	l.rotation_degrees = Vector3(-90, 90, 0)
	# pelat dinding panel
	Kit.box(n, "PelatPanelTimur", Vector3(39.57, Y + 1.5, 11.1), Vector3(0.04, 2.4, 2.8), Kit.mat("metal_dark"))
	Kit.sign_plate(n, "PANEL TIMUR  AKT • REL", Vector3(39.54, Y + 2.9, 11.1), -90, 2.0, 0.28, Color(1.0, 0.82, 0.2), "black", 0.0034)


# ---------------------------------------------------------------- peti 1 dan peti 2 (pembuka kait)
static func _peti(n: Node3D) -> void:
	# peti 1 (kelompok dekat palka)
	Rm.put("C03", "crate_l", Vector3(21.4, Y, 19.4), 0)
	Rm.put("C03", "crate_s", Vector3(21.0, Y + 1.6, 19.4), 20)
	# peti 2: 2,4 x 1,4 x 1,9 m
	var c := PETI2
	var mm := Kit.mat("metal_light")
	Kit.box(n, "Peti2", c + Vector3(0, 0.95, 0), Vector3(2.4, 1.9, 1.4), Kit.mat("rust"), true)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			Kit.box(n, "Peti2Pilar", c + Vector3(sx * 1.16, 0.95, sz * 0.66), Vector3(0.09, 1.93, 0.09), Kit.mat("metal_dark"))
	Kit.box(n, "Peti2PitaA", c + Vector3(0, 1.91, 0), Vector3(2.42, 0.03, 0.18), Kit.mat("metal_dark"))
	Kit.box(n, "Peti2Tutup", c + Vector3(0, 1.915, 0), Vector3(2.3, 0.02, 1.3), mm)
	# nomor 2 pada muka timur dan atas (stensil putih; 3 mm di atas permukaan)
	var l1 := Kit.label(n, "2", c + Vector3(1.204, 0.95, 0.0), -90, 0.02, Color(0.92, 0.94, 0.95), 64)
	l1.name = "Nomor2_Timur"
	var l2 := Kit.label(n, "2", c + Vector3(0.0, 1.926, 0.0), 0, 0.02, Color(0.92, 0.94, 0.95), 64)
	l2.rotation_degrees = Vector3(-90, 0, 0)
	l2.name = "Nomor2_Atas"
	var l3 := Kit.label(n, "2", c + Vector3(-1.204, 0.95, 0.0), 90, 0.02, Color(0.92, 0.94, 0.95), 64)
	l3.name = "Nomor2_Barat"
	# dua pegangan putih terbenam pada muka selatan (jalur bersih tetap 1,8 m)
	for sx in [-1, 1]:
		Kit.box(n, "CekunganPegangan", c + Vector3(sx * 0.82, 0.62, 0.7 - 0.02), Vector3(0.5, 0.14, 0.05), Kit.mat("black"))
		Kit.box(n, "PeganganPutih", c + Vector3(sx * 0.82, 0.62, 0.7 - 0.045), Vector3(0.44, 0.05, 0.03), Kit.mat("nv2_putih"))
	# pelat pembuka tetap (di bawah ikon lengan): "SELATAN • PETI 2 • PEMBUKA KAIT"
	Kit.box(n, "PelatPembuka", c + Vector3(0, 1.3, 0.7 + 0.01), Vector3(1.1, 0.7, 0.03), Kit.mat("black"))
	Kit.sign_plate(n, "SELATAN • PETI 2\nPEMBUKA KAIT", c + Vector3(0, 0.96, 0.7 + 0.04), 0, 1.0, 0.22, Color(1.0, 0.82, 0.2), "black", 0.0028)
	Kit.box(n, "IkonLenganDasar", c + Vector3(0, 1.56, 0.7 + 0.03), Vector3(0.14, 0.14, 0.012), Kit.mat("nv2_putih"))
	# panel kendali ulang K-2 pada sisi barat dan timur peti
	_relure(n, "PETI2_BARAT", Vector3(22.8, Y, 19.5), -90.0)
	_relure(n, "PETI2_TIMUR", Vector3(25.2, Y, 19.5), 90.0)
	# penahan benturan: bumper baja rendah di kaki muka utara peti 2 (tidak menyempitkan lintasan)
	Kit.box(n, "BumperPeti2", c + Vector3(0, 0.12, -0.74), Vector3(2.5, 0.24, 0.08), Kit.mat("yellow"))


## panel kendali ulang K-2 menempel pada sisi benda: yaw menunjukkan arah menghadap muka panel
static func _relure(n: Node3D, nm: String, face_pos: Vector3, face_yaw: float) -> void:
	var g := Kit.node3d(n, "KendaliUlang_" + nm, face_pos + Vector3(0, 1.2, 0), Vector3(0, face_yaw, 0))
	Kit.box(g, "Papan", Vector3(0, 0, 0.02), Vector3(0.5, 0.34, 0.03), Kit.mat("black"))
	Kit.cyl(g, "TombolU", Vector3(-0.1, 0.03, 0.055), 0.04, 0.03, Kit.mat("lamp_cyan"), false, Vector3(90, 0, 0), 10)
	Kit.cyl(g, "TombolS", Vector3(0.1, 0.03, 0.055), 0.04, 0.03, Kit.mat("lamp_warm"), false, Vector3(90, 0, 0), 10)
	Kit.label(g, "K-2", Vector3(0, 0.12, 0.04), 0, 0.0022, Color(0.8, 0.95, 1.0), 40)
	Rm_mark_relure(nm, face_pos, face_yaw)


static func Rm_mark_relure(nm: String, face_pos: Vector3, face_yaw: float) -> void:
	var fwd := Vector3(sin(deg_to_rad(face_yaw)), 0, cos(deg_to_rad(face_yaw)))
	Nm.P("ST_K2_ULANG_" + nm, face_pos + fwd * 0.7, face_yaw, "C03", {"panel": face_pos + Vector3(0, 1.2, 0), "keterangan": "kendali ulang K-2, kedua pilihan tersedia"})


# ---------------------------------------------------------------- pemukul K-2 utara dan selatan
static func _k2(n: Node3D) -> void:
	_k2_unit(n, "UTARA", Vector3(26.6, Y, 2.0), 0.0, 2)
	_k2_unit(n, "SELATAN", Vector3(32.0, Y, 22.0), 180.0, 3)
	# tiang rumah palang dengan panel ulang menghadap lintasan (tiang statik, bukan palang)
	for end in [[REL_Z0, 180.0, "TENGAH_UTARA"], [REL_Z1, 0.0, "TENGAH_SELATAN"]]:
		var z: float = end[0]
		Kit.box(n, "TiangRumahPalang", Vector3(REL_X, Y + 0.9, z + (-0.3 if z < 12.0 else 0.3)), Vector3(1.0, 1.8, 0.5), Kit.mat("metal_dark"), true)
		Kit.box(n, "TiangRumahPita", Vector3(REL_X, Y + 0.3, z + (-0.3 if z < 12.0 else 0.3)), Vector3(1.02, 0.3, 0.52), Kit.mat("hazard"))
		_relure(n, end[2], Vector3(REL_X, Y, z + (-0.55 if z < 12.0 else 0.55)) + Vector3(0, -0.3, 0), 180.0 if z < 12.0 else 0.0)


## satu unit pemukul di dinding: kepala dan pelat, lambang, dua denyut lampu. wall = titik pada permukaan dinding dalam
static func _k2_unit(n: Node3D, nm: String, wall: Vector3, yaw: float, lines: int) -> void:
	var g := Kit.node3d(n, "K2_" + nm, wall, Vector3(0, yaw, 0))   # +Z lokal = menjauhi dinding ke dalam ruangan
	var md := Kit.mat("metal_dark")
	Kit.box(g, "PelatDinding", Vector3(0, 1.2, 0.08), Vector3(2.0, 1.6, 0.16), md, true)
	Kit.box(g, "PelatPukul", Vector3(0, 1.2, 0.2), Vector3(1.2, 0.9, 0.06), Kit.mat("rust"))
	Kit.box(g, "RelPemukul", Vector3(0, 1.2, 0.9), Vector3(0.14, 0.14, 1.4), Kit.mat("metal"))
	Kit.box(g, "KepalaPemukul", Vector3(0, 1.2, 0.34), Vector3(0.5, 0.4, 0.3), Kit.mat("yellow"), true)
	Kit.box(g, "BatangPemukul", Vector3(0, 1.2, 0.95), Vector3(0.12, 0.12, 1.0), Kit.mat("metal_light"))
	Kit.box(g, "SilinderPemukul", Vector3(0, 1.2, 1.45), Vector3(0.36, 0.36, 0.5), md, false)
	# lambang: dua garis (utara) atau segitiga (selatan)
	if lines == 2:
		for i in 2:
			Kit.box(g, "LambangGaris", Vector3(-0.2 + i * 0.4, 1.95, 0.21), Vector3(0.16, 0.5, 0.012), Kit.mat("nv2_putih"))
	else:
		Kit.label(g, "▲", Vector3(0, 1.95, 0.21), 0, 0.02, Color(0.92, 0.94, 0.95), 64)
	Kit.sign_plate(g, "K-2 " + nm, Vector3(0, 2.45, 0.19), 0, 1.3, 0.24, Color(0.6, 1.0, 0.9), "black", 0.003)
	# dua lampu denyut (cahaya nyata di titik fisik umpan)
	for i in 2:
		Kit.box(g, "LampuDenyut_%d" % (i + 1), Vector3(-0.8 + i * 1.6, 0.55, 0.19), Vector3(0.12, 0.12, 0.03), Kit.mat("lamp_cyan"))
	Kit.omni(g, Vector3(0, 1.0, 0.9), Color(0.5, 0.95, 0.9), 0.6, 3.0, false, "LuzDenyut")
	# kaki rel
	for sx in [-1, 1]:
		Kit.box(g, "KakiRel", Vector3(sx * 0.9, 0.4, 0.3), Vector3(0.14, 0.8, 0.3), md)


# ---------------------------------------------------------------- kantong servis (kemunculan Perayap)
static func _pockets(n: Node3D) -> void:
	# kantong utara: X 13,6..15,6 / Z 5,8..8,6; kantong selatan: Z 15,2..18,0; pintu servis di sisi timur
	var md := Kit.mat("metal_dark")
	for k in 2:
		var z0: float = 5.8 if k == 0 else 15.2
		var z1: float = z0 + 2.8
		Nb.plate(n, "KantongPelatU_%d" % k, 14.6, z0 - 0.1, 2.0, 0.2, Y, PH, true)
		Nb.plate(n, "KantongPelatS_%d" % k, 14.6, z1 + 0.1, 2.0, 0.2, Y, PH, true)
		# pelat timur dengan bukaan pintu 1,8 m di tengah
		var zc := (z0 + z1) / 2.0
		Nb.plate(n, "KantongTimurA_%d" % k, 15.7, (z0 - 0.2 + zc - 0.9) / 2.0, zc - 0.9 - (z0 - 0.2), 0.2, Y, PH, false)
		Nb.plate(n, "KantongTimurB_%d" % k, 15.7, (zc + 0.9 + z1 + 0.2) / 2.0, z1 + 0.2 - (zc + 0.9), 0.2, Y, PH, false)
		Kit.box(n, "LubangServis", Vector3(13.65, Y + 0.45, zc), Vector3(0.06, 0.8, 1.0), Kit.mat("black"))
		Kit.box(n, "KisiLubangServis", Vector3(13.68, Y + 0.45, zc), Vector3(0.03, 0.8, 0.98), Kit.mat("grate"))
		Kit.sign_plate(n, "SERVIS", Vector3(15.58, Y + 2.3, zc), 90, 0.9, 0.2, Color(1.0, 0.45, 0.3), "black", 0.0028)


# ---------------------------------------------------------------- perabot lain
static func _props(n: Node3D) -> void:
	Rm.put("C03", "cabinet_power", Vector3(14.1, Y, 3.3), 90)
	Rm.put("C03", "rack_equip", Vector3(14.2, Y, 19.4), 90)
	Rm.put("C03", "barrel", Vector3(14.4, Y, 21.0))
	Rm.put("C03", "barrel", Vector3(14.9, Y, 21.3))
	Rm.put("C03", "workbench", Vector3(33.4, Y, 21.58), 180)
	Rm.put("C03", "cart", Vector3(30.6, Y, 20.9), 70)
	Rm.put("C03", "crate_m", Vector3(35.0, Y, 14.2), 15)
	Rm.put("C03", "crate_m", Vector3(36.8, Y, 14.4), -10)
	Rm.put("C03", "crate_s", Vector3(35.4, Y + 1.2, 14.2), 30)
	Rm.put("C03", "debris_pile", Vector3(38.6, Y, 16.6), 20)
	Rm.put("C03", "fire_ext", Vector3(13.9, Y + 0.7, 7.2), 90)
	Rm.put("C03", "med_box", Vector3(13.9, Y + 1.4, 20.4), 90)
	for i in 3:
		Kit.pipe(n, "Selang", Vector3(30.0, Y + 0.05, 14.0 + i * 0.12), Vector3(32.4, Y + 0.05, 14.8 - i * 0.2), 0.045, Kit.mat("black"))
	for p in [Vector3(20.0, Y, 9.2), Vector3(31.0, Y, 14.5), Vector3(36.0, Y, 7.5), Vector3(18.0, Y, 15.0)]:
		Dress.puddle(n, p, 2.2)
	Kit.label(n, "ARAH MASUK ▼", Vector3(35.0, Y + 0.013, 7.0), 0, 0.006, Color(0.9, 0.2, 0.15), 64).rotation_degrees = Vector3(-90, 0, 0)


static func _lights_signs(n: Node3D) -> void:
	for p in [Vector2(19.0, 7.0), Vector2(25.0, 7.0), Vector2(31.0, 7.0), Vector2(36.5, 7.2), Vector2(19.0, 15.0), Vector2(33.0, 15.8), Vector2(21.0, 18.0), Vector2(30.0, 18.2)]:
		Dress.hang_lamp(n, "C03", p.x, p.y, Y + 4.4, "cyan", 0)
	Dress.hang_lamp(n, "C03", 21.5, 11.0, Y + 4.4, "", 0)
	Dress.hang_lamp(n, "C03", 33.0, 11.0, Y + 4.4, "", 0)
	for z in [6.0, 16.0]:
		Rm.cage("C03", Vector3(13.7, Y + 3.2, z), 90)
	for x in [20.0, 31.0]:
		Rm.cage("C03", Vector3(x, Y + 3.2, 2.1), 0)
	for x in [20.0, 30.0, 36.5]:
		Rm.cage("C03", Vector3(x, Y + 3.2, 21.9), 180)
	for z in [5.0, 17.0]:
		Rm.cage("C03", Vector3(39.5, Y + 3.2, z), -90)
	Rm.cage("C03", Vector3(31.9, Y + 3.4, 2.1), 0, true)
	Rm.cage("C03", Vector3(24.0, Y + 2.9, 21.9), 180)
	Kit.omni(n, Vector3(26.4, Y + 2.4, 19.6), Color(0.9, 0.95, 1.0), 0.6, 3.5, false, "LuzPeti2")
	Nb.ceiling_pipes(n, "C03", true)
	Nb.duct_run(n, Vector3(13.8, Y + 6.5, 3.4), Vector3(39.4, Y + 6.5, 3.4), 1.0, 0.7)
	Kit.sign_plate(n, "C03  HANGGAR", Vector3(26.0, Y + 6.0, 21.96), 180, 3.0, 0.6, Color(0.6, 1.0, 0.9), "black", 0.0055)
	Kit.sign_plate(n, "PERAWATAN ALAT BERAT\nJALUR KHUSUS ▼", Vector3(35.0, Y + 4.5, 2.0 + 0.04), 0, 2.4, 0.5, Color(1.0, 0.45, 0.3), "black", 0.0035)
	Kit.sign_plate(n, "PALKA ▼ BARAT DAYA", Vector3(15.9, Y + 3.9, 12.9), 180, 1.7, 0.3, Color(1.0, 0.82, 0.2), "black", 0.0032)
	Kit.sign_plate(n, "PANEL ▸ TIMUR", Vector3(37.0, Y + 3.9, 9.4), 180, 1.5, 0.3, Color(1.0, 0.82, 0.2), "black", 0.0032)
	Kit.sign_plate(n, "◂ RUTE UTARA", Vector3(14.2, Y + 2.9, 7.0), 90, 1.2, 0.26, Color(1.0, 0.82, 0.2), "black", 0.003)
	Kit.sign_plate(n, "RUTE SELATAN ◂", Vector3(14.2, Y + 2.9, 16.8), 90, 1.4, 0.26, Color(1.0, 0.82, 0.2), "black", 0.003)


static func _pipes(n: Node3D) -> void:
	Rm.p03(n, [Vector3(13.3, -11.25, 9.75), Vector3(15.4, -11.25, 9.75), Vector3(15.4, -11.25, 5.0), Vector3(15.4, -12.92, 5.0)])
	Dress.sleeve(n, Vector3(13.6, -11.25, 9.75), 0.12, false)
	Kit.cyl(n, "FlangeBak", Vector3(15.4, -12.92, 5.0), 0.26, 0.06, Kit.mat("black"), false, Vector3.ZERO, 14)
	Kit.cyl(n, "KlemP03Bak", Vector3(15.4, -11.9, 5.0), 0.16, 0.12, Kit.mat("metal_dark"), false, Vector3.ZERO, 10)


# ---------------------------------------------------------------- mekanisme
static func _mechs(n: Node3D) -> void:
	_mech_rel(n)
	_mech_aktuator(n)
	_mech_kait(n)
	_mech_palka(n)
	_mech_pintu_c05(n)
	_mech_servis(n)
	_mech_bak(n)


## rel pengunci transfer: awal (rata dengan lantai) / maju (palang naik 2,5 m). Sweep = isi volume sapuan
static func _mech_rel(n: Node3D) -> void:
	var m := Nm.mech(n, "REL_C03", "palang", "C03", ["awal", "maju"], "awal",
		"Palang pengunci transfer X 26,6, Z 8,5..15,5 (lebar 0,8 m, naik 2,5 m). Tuas di (39,2/11,8). Sweep = volume sapuan untuk cek terhalang sebelum/selama gerak. Dua lintasan tepi tetap bebas pada kedua keadaan.")
	var cx := REL_X
	var zc := (REL_Z0 + REL_Z1) / 2.0
	var ln := REL_Z1 - REL_Z0
	for st in ["awal", "maju"]:
		var s := Nm.state(m, st)
		var up: bool = st == "maju"
		# pelat lantai berumah palang (bingkai gelap tipis; permukaan palang rata 14 mm di atas lantai)
		Kit.box(s, "PelatRel", Vector3(cx, Y + 0.007, zc), Vector3(0.8, 0.014, ln), Kit.mat("metal_dark"))
		Kit.box(s, "CelahRumah", Vector3(cx, Y + 0.0165, zc), Vector3(0.5, 0.005, ln - 0.4), Kit.mat("black"))
		if up:
			# palang berpalang rapat: balok bawah, atas, tiang tiap 0,25 m
			Kit.box(s, "BalokBawah", Vector3(cx, Y + 0.12, zc), Vector3(0.8, 0.2, ln), Kit.mat("metal_dark"))
			Kit.box(s, "BalokAtas", Vector3(cx, Y + 2.4, zc), Vector3(0.8, 0.2, ln), Kit.mat("metal_dark"))
			Kit.box(s, "PitaAtas", Vector3(cx, Y + 2.4, zc), Vector3(0.82, 0.12, ln - 0.1), Kit.mat("hazard"))
			Kit.box(s, "BalokTengah", Vector3(cx, Y + 1.25, zc), Vector3(0.6, 0.1, ln), Kit.mat("metal"))
			var nb := int(ln / 0.25)
			for i in nb + 1:
				var z := REL_Z0 + 0.06 + i * ((ln - 0.12) / nb)
				Kit.box(s, "Palang", Vector3(cx, Y + 1.25, z), Vector3(0.1, 2.3, 0.07), Kit.mat("metal_light"))
			for z in [REL_Z0 + 0.1, REL_Z1 - 0.1]:
				Kit.box(s, "TiangUjung", Vector3(cx, Y + 1.25, z), Vector3(0.7, 2.5, 0.2), Kit.mat("metal_dark"))
			Kit.add_box_shape(s, Vector3(cx, Y + 1.25, zc), Vector3(0.8, 2.5, ln))
		else:
			# kepala palang rata dengan lantai (tidak menumpuk): tanda arah gerak di pelat
			for i in int(ln / 1.4):
				Kit.box(s, "TandaGerak", Vector3(cx, Y + 0.0205, REL_Z0 + 0.7 + i * 1.4), Vector3(0.5, 0.005, 0.5), Kit.mat("yellow"))
		# tuas: bergerak dari atas (awal) ke bawah (maju) + indikator
		var pv := TUASR + Vector3(-0.2, 1.1, 0)
		var ang := 50.0 if not up else -40.0
		var tip := Vector3(-0.3 * cos(deg_to_rad(ang)), 0.3 * sin(deg_to_rad(ang)), 0)
		Kit.pipe(s, "BatangTuasRel", pv, pv + tip, 0.024, Kit.mat("metal"))
		Kit.sph(s, "KnopTuasRel", pv + tip, 0.055, Kit.mat("led_g") if up else Kit.mat("led_a"))
		Kit.box(s, "LampuRel", TUASR + Vector3(-0.15, 1.7, 0.0), Vector3(0.03, 0.12, 0.12), Kit.mat("led_g") if up else Kit.mat("led_r"))
		Nb.label_fit(s, "PALKA SIAP" if up else "PALANG RATA", TUASR + Vector3(-0.17, 1.55, 0.0), -90, 0.6, Color(0.6, 1.0, 0.7) if up else Color(1.0, 0.7, 0.3), 44)
		Nm.end_state()
	# dudukan tuas (statik)
	var dud := Kit.node3d(m, "DudukanTuasRel", TUASR)
	Kit.box(dud, "Badan", Vector3(0.15, 0.55, 0), Vector3(0.5, 1.1, 0.5), Kit.mat("metal_dark"), false)
	Kit.cyl(dud, "Engsel", Vector3(-0.1, 1.1, 0), 0.05, 0.14, Kit.mat("metal"), false, Vector3(90, 0, 0), 10)
	Kit.sign_plate(dud, "TUAS REL", Vector3(-0.11, 1.35, 0.0), -90, 0.8, 0.2, Color(1.0, 0.82, 0.2), "black", 0.0028)
	Nm.sweep(m, "Sweep", Vector3(cx, Y + 1.25, zc), Vector3(1.0, 2.7, ln + 0.1), {"keterangan": "isi volume ini harus kosong sebelum palang naik"})
	Nm.navblock(m, "maju", cx - 0.5, REL_Z0, cx + 0.5, REL_Z1, Y, 2.5)
	Nm.finish(m)


## dudukan aktuator: kosong (gambar rahang) / terpasang (MOTOR TERHUBUNG)
static func _mech_aktuator(n: Node3D) -> void:
	var m := Nm.mech(n, "DUDUKAN_AKTUATOR_C03", "dudukan", "C03", ["kosong", "terpasang"], "kosong",
		"Soket kuning segi enam dengan dua pita hitam di (39,2/10,4), cocok dengan benda B05. kosong=gambar rahang; terpasang=model terpasang + lampu MOTOR TERHUBUNG.")
	var c := AKT + Vector3(0.15, 1.1, 0)
	for st in ["kosong", "terpasang"]:
		var s := Nm.state(m, st)
		var on: bool = st == "terpasang"
		# kotak soket menempel pada pelat dinding, menghadap barat
		Kit.box(s, "RumahSoket", c + Vector3(0.1, 0, 0), Vector3(0.12, 0.62, 0.62), Kit.mat("metal_dark"), false)
		Kit.cyl(s, "SoketHeks", c + Vector3(-0.02, 0, 0), 0.24, 0.1, Kit.mat("yellow"), false, Vector3(0, 0, 90), 6)
		for i in 2:
			Kit.box(s, "PitaHitam", c + Vector3(-0.075, -0.07 + i * 0.14, 0), Vector3(0.012, 0.045, 0.34), Kit.mat("black"))
		if on:
			Kit.cyl(s, "AktuatorTerpasang", c + Vector3(-0.2, 0, 0), 0.2, 0.28, Kit.mat("yellow"), false, Vector3(0, 0, 90), 6)
			for i in 2:
				Kit.box(s, "PitaAktuator", c + Vector3(-0.345, -0.07 + i * 0.14, 0), Vector3(0.012, 0.045, 0.3), Kit.mat("black"))
			Kit.pipe(s, "KabelAktuator", c + Vector3(-0.3, -0.15, 0.1), c + Vector3(-0.1, -0.5, 0.35), 0.02, Kit.mat("black"))
			Kit.box(s, "LampuMotor", c + Vector3(0.0, 0.4, 0.0), Vector3(0.02, 0.1, 0.18), Kit.mat("led_g"))
			Nb.label_fit(s, "MOTOR TERHUBUNG", c + Vector3(-0.07, 0.55, 0.0), -90, 0.8, Color(0.6, 1, 0.7), 40)
		else:
			# gambar rahang berbaris: dua rahang pipih sebagai panduan, lampu merah
			for i in 2:
				Kit.box(s, "GambarRahang", c + Vector3(-0.076, 0.0, -0.17 + i * 0.34), Vector3(0.008, 0.28, 0.06), Kit.mat("nv2_putih"))
			Kit.box(s, "LampuMotor", c + Vector3(0.0, 0.4, 0.0), Vector3(0.02, 0.1, 0.18), Kit.mat("led_r"))
			Nb.label_fit(s, "AKTUATOR BELUM TERPASANG", c + Vector3(-0.07, 0.55, 0.0), -90, 1.0, Color(1.0, 0.5, 0.35), 40)
		Nm.end_state()
	Nm.finish(m)


## kait peti 2: macet / bebas
static func _mech_kait(n: Node3D) -> void:
	var m := Nm.mech(n, "KAIT_PETI2", "pembuka", "C03", ["macet", "bebas"], "macet",
		"Pembuka kait pada muka selatan peti 2 (24/20,2). macet=tuas tegak, lampu merah KAIT MACET; bebas=tuas turun, KAIT BEBAS. Rak kabin ikut berubah di MECH_RAK_KABIN.")
	var c := PETI2 + Vector3(0, 1.3, 0.72)
	for st in ["macet", "bebas"]:
		var s := Nm.state(m, st)
		var free: bool = st == "bebas"
		var ang := -50.0 if free else 50.0
		var pv := c + Vector3(0, -0.1, 0.03)
		var tip := Vector3(0, 0.3 * sin(deg_to_rad(ang)), 0.3 * cos(deg_to_rad(ang)))
		Kit.cyl(s, "EngselPembuka", pv, 0.045, 0.16, Kit.mat("metal"), false, Vector3(0, 0, 90), 10)
		Kit.pipe(s, "TuasPembuka", pv, pv + tip, 0.026, Kit.mat("metal_light"))
		Kit.sph(s, "KnopPembuka", pv + tip, 0.05, Kit.mat("led_g") if free else Kit.mat("led_r"))
		Kit.box(s, "LampuKait", c + Vector3(0.38, 0.22, 0.02), Vector3(0.1, 0.1, 0.02), Kit.mat("led_g") if free else Kit.mat("led_r"))
		Nb.label_fit(s, "KAIT BEBAS" if free else "KAIT MACET", c + Vector3(0, 0.27, 0.035), 0, 0.6, Color(0.6, 1, 0.7) if free else Color(1, 0.5, 0.35), 44)
		# ikon rantai: tertutup (macet) atau terbuka (bebas)
		for i in 2:
			var ox: float = -0.3 + i * (0.3 if free else 0.18)
			Kit.torus(s, "Rantai", c + Vector3(ox, 0.0, 0.04), 0.05, 0.012, Kit.mat("nv2_putih"), Vector3(90, 0, 0))
		Nm.end_state()
	Nm.finish(m)


## palka C03 -> C04 (sambungan kedap, lebar 1,8 m): daun meluncur ke dalam dinding C03
static func _mech_palka(n: Node3D) -> void:
	var m := Nm.mech(n, "PALKA_C04", "pintu", "C03", ["tertutup", "terbuka", "tersegel"], "tertutup",
		"Pintu kedap C03->C04 di (18,6/22). tertutup=terkunci sampai PALKA SIAP (rel maju); terbuka=daun masuk ke dinding; tersegel=segel keberangkatan. Tidak ada jalan kaki ke laut.")
	var zc := 22.15
	for st in ["tertutup", "terbuka", "tersegel"]:
		var s := Nm.state(m, st)
		var open: bool = st == "terbuka"
		var dx: float = 2.05 if open else 0.0
		if not open:
			Kit.box(s, "DaunPalka", Vector3(PALKA.x, Y + 1.2, zc), Vector3(1.84, 2.4, 0.2), Kit.mat("metal_dark"), true)
			Kit.box(s, "ReinforcoPalka", Vector3(PALKA.x, Y + 1.2, zc - 0.11), Vector3(1.5, 2.0, 0.02), Kit.mat("metal_light"))
			Kit.torus(s, "RodaPalka", Vector3(PALKA.x, Y + 1.2, zc - 0.13), 0.27, 0.025, Kit.mat("yellow"), Vector3(90, 0, 0))
			Kit.cyl(s, "CuboPalka", Vector3(PALKA.x, Y + 1.2, zc - 0.13), 0.06, 0.1, Kit.mat("metal"), false, Vector3(90, 0, 0), 10)
			for i in 3:
				Kit.box(s, "RaioPalka", Vector3(PALKA.x, Y + 1.2, zc - 0.13), Vector3(0.52, 0.024, 0.024), Kit.mat("yellow"), false, Vector3(0, 0, i * 60))
			Kit.box(s, "FaixaPalka", Vector3(PALKA.x, Y + 0.28, zc - 0.115), Vector3(1.6, 0.4, 0.012), Kit.mat("hazard"))
		else:
			# daun di dalam dinding timur bukaan (tanpa kolisi)
			Kit.box(s, "DaunPalkaBuka", Vector3(PALKA.x + dx, Y + 1.2, zc), Vector3(1.84, 2.4, 0.2), Kit.mat("metal_dark"))
		var lk := "led_r" if st == "tertutup" else ("led_g" if open else "led_a")
		Kit.box(s, "LampuPalka", Vector3(PALKA.x + 1.18, Y + 2.0, 21.99), Vector3(0.1, 0.1, 0.02), Kit.mat(lk))
		Nb.label_fit(s, {"tertutup": "PALKA TERKUNCI", "terbuka": "PALKA TERBUKA", "tersegel": "PALKA TERSEGEL"}[st], Vector3(PALKA.x, Y + 2.65, 21.99), 180, 1.5, Color(1, 0.5, 0.35) if st == "tertutup" else (Color(0.6, 1, 0.7) if open else Color(1, 0.85, 0.3)), 44)
		if st == "tersegel":
			for i in 2:
				Kit.box(s, "BatangSegel", Vector3(PALKA.x, Y + 0.7 + i * 1.0, 22.0 - 0.03), Vector3(2.1, 0.08, 0.06), Kit.mat("metal"))
		Nm.end_state()
	Nm.finish(m)


## pintu alat berat C05 (khusus makhluk): tertutup / melengkung (dua baut jatuh) / terbuka
static func _mech_pintu_c05(n: Node3D) -> void:
	var m := Nm.mech(n, "PINTU_C05", "pintu_makhluk", "C03", ["tertutup", "melengkung", "terbuka"], "tertutup",
		"Bukaan C05 selebar 4,5 m (X 32,75..37,25, tinggi 4 m) di Z 1,4..2. Hanya untuk makhluk; pemain tidak pernah melewatinya. melengkung=pelat menggembung ke hanggar + dua baut jatuh; terbuka=daun masuk ke dinding; tutup kembali setelah ekor lewat.")
	var zc := 1.85
	for st in ["tertutup", "melengkung", "terbuka"]:
		var s := Nm.state(m, st)
		var bulge: float = 0.2 if st == "melengkung" else 0.0
		if st != "terbuka":
			var nslat := 9
			for i in nslat:
				var u := (i + 0.5) / nslat           # 0..1 melintasi bukaan
				var x := 32.75 + u * 4.5
				var off: float = bulge * (1.0 - pow((u - 0.5) * 2.0, 2.0)) * 1.0
				Kit.box(s, "SlatPintu", Vector3(x, Y + 2.0, zc + off), Vector3(4.5 / nslat, 4.0, 0.2), Kit.mat("metal_dark"), true)
				Kit.box(s, "SlatRusuk", Vector3(x, Y + 2.0, zc + off + 0.11), Vector3(0.1, 3.7, 0.03), Kit.mat("metal_light"))
			Kit.box(s, "PitaPintu", Vector3(35.0, Y + 0.25, zc + 0.115 + bulge * 0.2), Vector3(4.3, 0.4, 0.012), Kit.mat("hazard"))
			Kit.box(s, "KunciPintu", Vector3(35.0, Y + 2.0, zc + 0.115 + bulge), Vector3(0.5, 0.5, 0.03), Kit.mat("yellow"))
		else:
			for sg in [-1, 1]:
				Kit.box(s, "DaunPintuBuka", Vector3(35.0 + sg * 4.0, Y + 2.0, zc), Vector3(2.3, 4.0, 0.2), Kit.mat("metal_dark"))
		if st == "melengkung":
			for p in [Vector3(34.3, 0.06, 2.55), Vector3(35.8, 0.06, 3.05)]:
				Kit.cyl(s, "BautJatuh", Vector3(p.x, Y + p.y, p.z), 0.05, 0.14, Kit.mat("metal"), false, Vector3(90, 20, 0), 6)
		Nm.end_state()
	Nm.sweep(m, "Sweep", Vector3(35.0, Y + 2.0, 2.2), Vector3(4.7, 4.0, 1.4), {"keterangan": "ambang pintu alat berat; kosong sebelum menutup"})
	Nm.navblock(m, "tertutup", 32.75, 1.7, 37.25, 2.0, Y, 4.0)
	Nm.finish(m)


## pintu servis dua kantong Perayap: terbuka / terkunci
static func _mech_servis(n: Node3D) -> void:
	var m := Nm.mech(n, "PINTU_SERVIS_C03", "pintu_makhluk", "C03", ["terbuka", "terkunci"], "terbuka",
		"Dua pintu servis kantong Perayap (X 15,7; Z 7,2 dan 16,6; lebar 1,8 m). terkunci setelah badan lewat (NV2 M04 §4.3).")
	for st in ["terbuka", "terkunci"]:
		var s := Nm.state(m, st)
		for k in 2:
			var zc: float = 7.2 if k == 0 else 16.6
			if st == "terkunci":
				Kit.box(s, "DaunServis_%d" % k, Vector3(15.7, Y + 1.15, zc), Vector3(0.14, 2.3, 1.8), Kit.mat("metal_light"), true)
				Kit.box(s, "PitaServis_%d" % k, Vector3(15.78, Y + 0.45, zc), Vector3(0.012, 0.3, 1.6), Kit.mat("hazard"))
				Kit.box(s, "LampuServis_%d" % k, Vector3(15.78, Y + 1.9, zc + 0.7), Vector3(0.012, 0.1, 0.1), Kit.mat("led_r"))
			else:
				Kit.box(s, "DaunServisBuka_%d" % k, Vector3(15.7, Y + 1.15, zc - 1.15), Vector3(0.14, 2.3, 0.5), Kit.mat("metal_light"))
				Kit.box(s, "LampuServis_%d" % k, Vector3(15.78, Y + 1.9, zc + 0.95), Vector3(0.012, 0.1, 0.1), Kit.mat("led_g"))
		Nm.end_state()
	Nm.navblock(m, "terkunci", 15.6, 6.3, 15.8, 8.1, Y, 2.3)
	Nm.navblock(m, "terkunci_s", 15.6, 15.7, 15.8, 17.5, Y, 2.3)
	Nm.finish(m)


## bak penampungan dan kaca ukur: kosong / naik / penuh (pelampung); kaca ukur jarak jauh di C01 ikut
static func _mech_bak(n: Node3D) -> void:
	var m := Nm.mech(n, "BAK_C03", "indikator", "C03", ["kosong", "naik", "penuh"], "kosong",
		"Pelampung bak penampungan (kaca ukur di sisi timur bak dan kaca ukur jarak jauh di C01 dinding timur Z 13,6).")
	var fl := {"kosong": 0.0, "naik": 0.5, "penuh": 1.0}
	for st in ["kosong", "naik", "penuh"]:
		var s := Nm.state(m, st)
		var f: float = fl[st]
		Kit.box(s, "PelampungBak", BAK + Vector3(1.285, 0.28 + f * 0.6, 0.0), Vector3(0.016, 0.06, 0.08), Kit.mat("lamp_cyan"))
		Kit.box(s, "PelampungUkurC01", Vector3(-3.575, Y + 0.8 + f * 1.4, 13.6), Vector3(0.016, 0.07, 0.1), Kit.mat("lamp_cyan"))
		Nm.end_state()
	Nm.finish(m)


# ---------------------------------------------------------------- penanda
static func _markers() -> void:
	var f := Y
	# T27–T29, T31
	Nm.I("I_C03_AKTUATOR", AKT + Vector3(0.0, 1.1, 0), Vector3(38.0, f, 10.4), AKT + Vector3(0.1, 1.1, 0), "C03", 1.8)
	Nm.I("I_C03_REL", TUASR + Vector3(-0.2, 1.1, 0), Vector3(38.0, f, 11.8), TUASR + Vector3(-0.3, 1.2, 0), "C03", 1.8)
	Nm.I("I_C03_PALKA", Vector3(PALKA.x, f + 1.2, 22.0), Vector3(PALKA.x, f, 20.8), Vector3(PALKA.x, f + 1.2, 22.1), "C03", 2.0)
	Nm.I("I_C03_KAIT", PETI2 + Vector3(0, 1.2, 0.72), Vector3(24.0, f, 21.0), PETI2 + Vector3(0, 1.2, 0.74), "C03", 1.6)
	# CP7 dan titik penting
	Nm.P("CP7", Vector3(38.0, f, 11.0), 90.0, "C03", {"keterangan": "ceruk timur dengan penahan solid, menghadap barat"})
	Nm.P("ST_K2_C03_UTARA", K2N, 0.0, "C03", {"pemukul": Vector3(26.6, f + 1.2, 2.2), "lambang": "dua garis", "kaki_awal": Vector3(26.6, f, 4.4), "arah_tubuh": 180.0})
	Nm.P("ST_K2_C03_SELATAN", K2S, 180.0, "C03", {"pemukul": Vector3(32.0, f + 1.2, 21.8), "lambang": "segitiga", "kaki_awal": Vector3(32.0, f, 19.6), "arah_tubuh": 0.0, "terpisah_dari_peti2": true})
	Nm.P("ST_K2_C03_TOMBOL_UTARA", Vector3(16.4, f, 11.0), -90.0, "C03", {"tombol": Vector3(17.18, f + 0.95, 10.6), "keterangan": "tombol umpan utara di ceruk barat"})
	Nm.P("ST_K2_C03_TOMBOL_SELATAN", Vector3(16.4, f, 11.0), -90.0, "C03", {"tombol": Vector3(17.18, f + 0.95, 11.4), "keterangan": "tombol umpan selatan di ceruk barat"})
	for k in CERUK:
		var p: Vector3 = CERUK[k]
		Nm.P("ST_C03_CERUK_" + k, p, 0.0, "C03", {"keterangan": "ceruk bersih >= 1,8 x 2 m"})
	Nm.P("ST_C03_PINTU_BERAT", Vector3(35.0, f, 1.85), 180.0, "C03", {"keterangan": "bukaan C05; Penghantam masuk ke arah selatan"})
	# zona terlarang rute Penghantam (NV2 M04 §4.4: patroli tidak masuk ceruk CP7, ceruk barat, kantong servis; dipakai pembuat rute runtime)
	Nm.P("ST_C03_LARANG_CP7", Vector3(38.0, f, 11.0), 0.0, "C03", {"kotak": Vector3(3.4, 2.6, 3.6), "alasan": "CP7 dan panel"})
	Nm.P("ST_C03_LARANG_CERUK_BARAT", Vector3(15.6, f, 11.0), 0.0, "C03", {"kotak": Vector3(3.6, 2.6, 3.8), "alasan": "ceruk barat dan ambang C02"})
	Nm.P("ST_C03_LARANG_KANTONG_UTARA", Vector3(14.6, f, 7.2), 0.0, "C03", {"kotak": Vector3(2.0, 2.6, 2.8), "alasan": "kantong servis utara"})
	Nm.P("ST_C03_LARANG_KANTONG_SELATAN", Vector3(14.6, f, 16.6), 0.0, "C03", {"kotak": Vector3(2.0, 2.6, 2.8), "alasan": "kantong servis selatan"})
	Nm.P("ST_C03_LINGKAR_BARAT", Vector3(21.0, f, 12.0), 0.0, "C03", {"radius": 3.0})
	Nm.P("ST_C03_LINGKAR_TIMUR", Vector3(32.0, f, 12.0), 0.0, "C03", {"radius": 3.0})
	Nm.P("ST_C03_PITA_UTARA", Vector3(27.0, f, 5.95), 0.0, "C03", {"z0": 4.2, "z1": 7.7})
	Nm.P("ST_C03_PITA_SELATAN", Vector3(27.0, f, 17.15), 0.0, "C03", {"z0": 15.6, "z1": 18.7})
	# SP: kantong awal utara/selatan dan Penghantam
	Nm.P("SP_C03-01", Vector3(14.6, f, 7.2), -90.0, "C03", {
		"patrol": [Vector3(14.6, f, 7.2), Vector3(17.0, f, 6.4), Vector3(21.4, f, 5.6), Vector3(17.0, f, 6.4)],
		"escape": Vector3(14.6, f, 7.2), "slot": "C03-01", "asal": "kantong awal utara"})
	Nm.P("SP_C03-02", Vector3(14.6, f, 16.6), -90.0, "C03", {
		"patrol": [Vector3(14.6, f, 16.6), Vector3(17.2, f, 16.4), Vector3(19.6, f, 17.2), Vector3(17.2, f, 16.4)],
		"escape": Vector3(14.6, f, 16.6), "slot": "C03-02", "asal": "kantong awal selatan"})
	Nm.P("SP_C03-03", Vector3(35.0, f, -3.2), 180.0, "C05", {
		"patrol": [Vector3(35.0, f, -3.2), Vector3(35.0, f, 0.4), Vector3(35.0, f, 4.6), Vector3(32.0, f, 8.0), Vector3(32.0, f, 12.0), Vector3(21.0, f, 12.0)],
		"escape": Vector3(35.0, f, -3.2), "slot": "C03-03", "asal": "B06 -> terowongan -> C05 -> C03"})
