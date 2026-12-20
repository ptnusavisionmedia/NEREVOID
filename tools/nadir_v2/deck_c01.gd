extends RefCounted
## C01 Ruang Pompa V2 (NV2 M03): catwalk U Y=-10, lantai Y=-14, dua tangga 23 kenaikan, poros barat dengan roda,
## jalur uap Z 6,5..8,5 (dua kisi, tiga ceruk, jalur balik kering Z 4,3..6,3), panel atas, tuas timur, pipa P-03.

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Rm = preload("res://tools/nadir_v2/rooms.gd")
const Dress = preload("res://tools/nadir_v2/dress.gd")
const Nm = preload("res://tools/nadir_v2/nv2_mech.gd")
const Nb = preload("res://tools/nadir_v2/nv2_build.gd")

const Y := -14.0
const CY := -10.0
const PC := Vector3(-14.6, Y, 11.0)
# stasiun
const STAIR_W_X := -20.4    # BARAT • POROS: kepala Z 4,4 -> kaki Z 10,4
const STAIR_E_X := -9.3     # TIMUR • PELEPAS: kepala Z 17,6 -> kaki Z 11,6
const POROS := Vector3(-20.4, Y, 14.8)
const PANEL_ATAS := Vector3(-23.45, CY, 5.5)
const VENT1_X := -17.5
const VENT2_X := -12.7
const LANE_Z0 := 6.5
const LANE_Z1 := 8.5
const GATE2_X := -15.1
const GATE3_X := -10.6
const TUAS := Vector3(-9.5, Y, 7.5)
const PP_POS := Vector3(-22.0, Y, 14.5)   # panel poros (sakelar motor + uji aliran), di barat pelat poros
const PP_YAW := -13.0


## titik lokal panel poros -> dunia (+Z lokal = menjauhi muka; muka menghadap -Z lokal)
static func pp_world(local: Vector3) -> Vector3:
	return PP_POS + Basis(Vector3.UP, deg_to_rad(PP_YAW)) * local


static func build() -> void:
	var n := Rm.enter("C01")
	_catwalk(n)
	_stairs(n)
	_pump(n)
	_pipes(n)
	_poros(n)
	_lane(n)
	_panel_atas(n)
	_segel_side(n)
	_dressing(n)
	_lights(n)
	_mechs(n)
	_markers()


# ---------------------------------------------------------------- catwalk dan tangga
static func _catwalk(n: Node3D) -> void:
	Rm.catwalk(n, -25.6, 2.0, -23.2, 20.0, CY)      # lengan barat (BC masuk di Z 7,1)
	Rm.catwalk(n, -23.2, 2.0, -6.5, 4.4, CY)        # lengan utara: kepala tangga BARAT, titik pandang jendela laut
	Rm.catwalk(n, -23.2, 17.6, -7.0, 20.0, CY)      # lengan selatan: kepala tangga TIMUR
	for z in [2.4, 7.0, 11.5, 16.0, 19.6]:
		Kit.cyl(n, "Pilar", Vector3(-24.6, (CY + Y) / 2.0, z), 0.13, CY - Y - 0.1, Kit.mat("yellow"), true, Vector3.ZERO, 10)
	for x in [-18.0, -13.0, -8.0]:
		Kit.cyl(n, "Pilar", Vector3(x, (CY + Y) / 2.0, 3.0), 0.13, CY - Y - 0.1, Kit.mat("yellow"), true, Vector3.ZERO, 10)
	for x in [-16.0, -12.5]:
		Kit.cyl(n, "Pilar", Vector3(x, (CY + Y) / 2.0, 19.0), 0.13, CY - Y - 0.1, Kit.mat("yellow"), true, Vector3.ZERO, 10)
	# pagar tepi dalam (1,05 m, solid). Sela: mulut tangga dan pedestal panel atas.
	Rm.rail(n, Vector3(-23.2, CY, 4.4), Vector3(-23.2, CY, 4.9), 1.05, true)
	Rm.rail(n, Vector3(-23.2, CY, 6.1), Vector3(-23.2, CY, 17.6), 1.05, true)
	Rm.rail(n, Vector3(-23.2, CY, 4.4), Vector3(STAIR_W_X - 0.85, CY, 4.4), 1.05, true)
	Rm.rail(n, Vector3(STAIR_W_X + 0.85, CY, 4.4), Vector3(-6.5, CY, 4.4), 1.05, true)
	Rm.rail(n, Vector3(-6.5, CY, 4.4), Vector3(-6.5, CY, 2.0), 1.05, true)
	Rm.rail(n, Vector3(-23.2, CY, 17.6), Vector3(STAIR_E_X - 0.85, CY, 17.6), 1.05, true)
	Rm.rail(n, Vector3(STAIR_E_X + 0.85, CY, 17.6), Vector3(-7.0, CY, 17.6), 1.05, true)
	Rm.rail(n, Vector3(-7.0, CY, 17.6), Vector3(-7.0, CY, 20.0), 1.05, true)


static func _stairs(n: Node3D) -> void:
	# BARAT • POROS: menghadap selatan, kepala Z 4,4 (Y -10) -> kaki Z 10,4 (Y -14), 23 kenaikan
	Nb.stair(n, false, 4.4, 10.4, STAIR_W_X - 0.75, STAIR_W_X + 0.75, CY, Y, 23)
	_stair_sides(n, 4.4, 10.4, STAIR_W_X - 0.75, STAIR_W_X + 0.75)
	Nb.stair_skirt(n, 4.4, 10.4, STAIR_W_X - 0.75, CY, Y, Y, 8)
	Nb.stair_skirt(n, 4.4, 10.4, STAIR_W_X + 0.75, CY, Y, Y, 8)
	# TIMUR • PELEPAS: menghadap utara, kepala Z 17,6 -> kaki Z 11,6
	Nb.stair(n, false, 17.6, 11.6, STAIR_E_X - 0.75, STAIR_E_X + 0.75, CY, Y, 23)
	_stair_sides(n, 17.6, 11.6, STAIR_E_X - 0.75, STAIR_E_X + 0.75)
	Nb.stair_skirt(n, 17.6, 11.6, STAIR_E_X - 0.75, CY, Y, Y, 8)
	Nb.stair_skirt(n, 17.6, 11.6, STAIR_E_X + 0.75, CY, Y, Y, 8)
	# penanda tangga di dinding dekat kepala tangga (ikon roda / tekanan)
	Kit.sign_plate(n, "▼  BARAT • POROS\n◎ RODA", Vector3(STAIR_W_X, CY + 1.55, 2.03), 0, 1.9, 0.56, Color(1.0, 0.82, 0.1), "black", 0.0038)
	Kit.sign_plate(n, "▼  TIMUR • PELEPAS\n◎ TEKANAN", Vector3(STAIR_E_X, CY + 1.55, 19.97), 180, 2.0, 0.56, Color(0.6, 1.0, 0.9), "black", 0.0038)


## pagar samping tangga: kolisi miring + pegangan
static func _stair_sides(n: Node3D, u0: float, u1: float, v0: float, v1: float) -> void:
	var dy := Y - CY
	var run := absf(u1 - u0)
	var l := sqrt(run * run + dy * dy)
	var s := 1.0 if u1 > u0 else -1.0
	var phi := atan2(-dy, run * s)
	var ang := rad_to_deg(phi)
	var mid_u := (u0 + u1) / 2.0
	var mid_y := (CY + Y) / 2.0
	# pagar kolisi dipendekkan 1 m di ujung bawah agar tidak menjepit pemain yang keluar dari kaki tangga
	var d := Vector3(0, dy / l, s * run / l)
	var c := Vector3(0, mid_y + 0.6, mid_u) - d * 0.5
	for v in [v0 + 0.03, v1 - 0.03]:
		Kit.add_box_shape(n, Vector3(v, c.y, c.z), Vector3(0.06, 1.0, l - 1.0), Vector3(ang, 0, 0))
		Nb.handrail(n, false, u0, u1, v, CY, Y)


# ---------------------------------------------------------------- pompa utama (P-03)
static func _pump(n: Node3D) -> void:
	var pc := PC
	var wc := Kit.mat("wall_c")
	var md := Kit.mat("metal_dark")
	var ml := Kit.mat("metal_light")
	Kit.cyl(n, "Plinto", pc + Vector3(0, 0.3, 0), 2.2, 0.6, Kit.mat("concrete"), true, Vector3.ZERO, 28)
	Kit.cyl(n, "Corpo", pc + Vector3(0, 2.8, 0), 1.8, 4.4, wc, true, Vector3.ZERO, 28)
	for yy in [1.0, 2.4, 3.8, 5.0]:
		Kit.cyl(n, "Flange", pc + Vector3(0, yy, 0), 1.95, 0.16, md, false, Vector3.ZERO, 28)
		for i in 12:
			var a := i * TAU / 12.0
			Kit.cyl(n, "Bolt", pc + Vector3(cos(a) * 1.85, yy + 0.1, sin(a) * 1.85), 0.05, 0.08, Kit.mat("metal"), false, Vector3.ZERO, 6)
	Kit.cyl(n, "Motor", pc + Vector3(0, 5.8, 0), 1.2, 1.6, Kit.mat("yellow"), true, Vector3.ZERO, 24)
	for i in 8:
		Kit.cyl(n, "SiripM", pc + Vector3(0, 5.15 + i * 0.2, 0), 1.26, 0.04, md, false, Vector3.ZERO, 24)
	Kit.cyl(n, "Topo", pc + Vector3(0, 6.7, 0), 0.7, 0.25, Kit.mat("metal"), false, Vector3.ZERO, 20)
	# pipa masuk dari bawah lantai (barat dan timur), pipa keluar ke selatan; semua berakhir pada flensa lantai
	for sx in [-1, 1]:
		var xe: float = sx * 3.4
		Kit.cyl(n, "Entrada", pc + Vector3(sx * 2.6, 1.6, 0), 0.65, 1.6, ml, true, Vector3(0, 0, 90), 20)
		Kit.cyl(n, "FlangeE", pc + Vector3(sx * 1.84, 1.6, 0), 0.8, 0.12, md, false, Vector3(0, 0, 90), 20)
		Kit.sph(n, "SikuEntrada", pc + Vector3(xe, 1.6, 0), 0.65, ml)
		Kit.cyl(n, "TurunEntrada", pc + Vector3(xe, 0.8, 0), 0.65, 1.6, ml, true, Vector3.ZERO, 20)
		Kit.cyl(n, "FlangeLantaiE", pc + Vector3(xe, 0.07, 0), 0.9, 0.14, md, false, Vector3.ZERO, 20)
	Kit.cyl(n, "Saida", pc + Vector3(0, 1.6, 3.0), 0.5, 2.4, ml, true, Vector3(90, 0, 0), 20)
	Kit.sph(n, "SikuSaida", pc + Vector3(0, 1.6, 4.2), 0.5, ml)
	Kit.cyl(n, "TurunSaida", pc + Vector3(0, 0.8, 4.2), 0.5, 1.6, ml, true, Vector3.ZERO, 20)
	Kit.cyl(n, "FlangeLantai", pc + Vector3(0, 0.07, 4.2), 0.72, 0.14, md, false, Vector3.ZERO, 20)
	Kit.cyl(n, "FlangeSiku", pc + Vector3(0, 1.6, 1.9), 0.62, 0.1, md, false, Vector3(90, 0, 0), 20)
	# manometer di badan (menghadap selatan); jarum tengah merah
	for i in 3:
		Kit.cyl(n, "Manometro", pc + Vector3(-1.0 + i * 1.0, 3.3, 1.77), 0.17, 0.06, ml, false, Vector3(90, 0, 0), 16)
		Kit.cyl(n, "MostradorM", pc + Vector3(-1.0 + i * 1.0, 3.3, 1.81), 0.145, 0.01, Kit.mat("screen_a") if i != 1 else Kit.mat("screen_r"), false, Vector3(90, 0, 0), 16)
	Kit.box(n, "Placa", pc + Vector3(0, 2.0, 1.78), Vector3(0.9, 0.4, 0.04), Kit.mat("paper"))
	Kit.sign_plate(n, "P-03  POMPA UTAMA", pc + Vector3(0, 4.3, 1.82), 0, 1.5, 0.3, Color(1.0, 0.82, 0.1), "black", 0.0034)
	# visor merah berpelindung pada badan motor (menghadap barat daya); satu-satunya sumber cahaya darurat merah
	var ang := -45.0
	var dir := Vector3(sin(deg_to_rad(ang)), 0, cos(deg_to_rad(ang)))
	var vis := Kit.node3d(n, "VisorMotor", pc + Vector3(0, 5.8, 0) + dir * 1.24, Vector3(0, ang, 0))
	Kit.box(vis, "RumahVisor", Vector3.ZERO, Vector3(0.74, 0.54, 0.22), md)
	Kit.box(vis, "KacaMerah", Vector3(0, 0, 0.115), Vector3(0.5, 0.34, 0.02), Kit.mat("screen_r"))
	for i in 3:
		Kit.box(vis, "PelindungVisor", Vector3(-0.16 + i * 0.16, 0, 0.14), Vector3(0.025, 0.4, 0.025), Kit.mat("black"))
	Kit.box(vis, "BingkaiAtas", Vector3(0, 0.22, 0.13), Vector3(0.6, 0.03, 0.05), md)
	Kit.box(vis, "BingkaiBawah", Vector3(0, -0.22, 0.13), Vector3(0.6, 0.03, 0.05), md)
	Kit.omni(n, pc + Vector3(0, 5.8, 0) + dir * 2.0, Color(1.0, 0.12, 0.07), 1.0, 3.2, false, "LuzVisor")
	# lantai kisi di sekeliling tepi plinto bukan bagian denah; cat nomor


# ---------------------------------------------------------------- pipa P-03 kuning dua cincin gelap
static func _pipes(n: Node3D) -> void:
	var yy := -7.6
	# BC -> persimpangan T1 -> motor
	Rm.p03(n, [Vector3(-25.9, yy, 14.0), Vector3(-21.2, yy, 14.0), Vector3(-14.6, yy, 14.0), Vector3(-14.6, yy, 12.1)])
	# cabang ke katup poros: turun tepat di atas tepi barat pelat poros (tidak memotong lorong), masuk badan katup dari barat
	Rm.p03(n, [Vector3(-21.2, yy, 14.0), Vector3(-21.2, yy, 14.8), Vector3(-21.2, Y + 0.75, 14.8), Vector3(-21.0, Y + 0.75, 14.8)])
	Kit.cyl(n, "TiangRiserP03", Vector3(-21.2, Y + 0.5, 14.8), 0.15, 1.0, Kit.mat("pipe_p03"), true, Vector3.ZERO, 12)
	Kit.cyl(n, "FlangeMotorP03", Vector3(-14.6, yy, 12.2), 0.26, 0.08, Kit.mat("black"), false, Vector3(90, 0, 0), 14)
	Dress.sleeve(n, Vector3(-25.9, yy, 14.0), 0.12, false)
	# dari motor menerus: sisi timur motor -> ke utara -> timur di atas jalur uap -> turun di dekat sekat C02
	Rm.p03(n, [Vector3(-13.5, yy, 11.0), Vector3(-12.0, yy, 11.0), Vector3(-12.0, yy, 9.75), Vector3(-5.6, yy, 9.75), Vector3(-5.6, -11.25, 9.75), Vector3(-3.3, -11.25, 9.75)])
	Kit.cyl(n, "FlangeMotorP03B", Vector3(-13.45, yy, 11.0), 0.26, 0.08, Kit.mat("black"), false, Vector3(0, 0, 90), 14)
	Dress.sleeve(n, Vector3(-3.6, -11.25, 9.75), 0.12, false)
	# pipa kecil kaca ukur bak -> bergabung ke pipa turun P-03
	var sm := Kit.mat("metal_light")
	Kit.pipe(n, "PipaUkur", Vector3(-3.95, -11.4, 13.6), Vector3(-3.95, -9.3, 13.6), 0.04, sm, false, false)
	Kit.pipe(n, "PipaUkur", Vector3(-3.95, -9.3, 13.6), Vector3(-3.95, -9.3, 9.75), 0.04, sm, false, true)
	Kit.pipe(n, "PipaUkur", Vector3(-3.95, -9.3, 9.75), Vector3(-5.6, -9.3, 9.75), 0.04, sm, false, false)
	Kit.cyl(n, "KlemTee", Vector3(-5.6, -9.3, 9.75), 0.19, 0.13, Kit.mat("metal_dark"), false, Vector3.ZERO, 12)


# ---------------------------------------------------------------- poros barat (roda, cabang aliran, panel poros)
static func _poros(n: Node3D) -> void:
	var p := POROS
	var md := Kit.mat("metal_dark")
	var ym := Kit.mat("yellow")
	Kit.box(n, "PlatPoros", p + Vector3(0, 0.03, 0), Vector3(1.8, 0.06, 1.7), md, false)
	Kit.box(n, "PlatPorosBingkai", p + Vector3(0, 0.07, 0), Vector3(1.9, 0.02, 1.8), Kit.mat("hazard"))
	# badan katup: silinder rebah sepanjang X, tiga cabang
	Kit.cyl(n, "BadanKatup", p + Vector3(0, 0.75, 0), 0.24, 1.3, Kit.mat("wall_c"), true, Vector3(0, 0, 90), 18)
	Kit.cyl(n, "FlangeKatupB", p + Vector3(-0.66, 0.75, 0), 0.32, 0.08, md, false, Vector3(0, 0, 90), 18)
	Kit.cyl(n, "FlangeKatupT", p + Vector3(0.66, 0.75, 0), 0.32, 0.08, md, false, Vector3(0, 0, 90), 18)
	Kit.cyl(n, "Rumah", p + Vector3(0, 0.98, 0), 0.2, 0.5, Kit.mat("wall_c"), false, Vector3.ZERO, 16)
	Kit.cyl(n, "Haste", p + Vector3(0, 1.0, 0), 0.032, 0.1, Kit.mat("metal"), false, Vector3.ZERO, 8)
	# cabang: KE BAK (lurus ke timur lalu masuk lantai), BALIK KE LORONG (cabang ke selatan lalu masuk lantai)
	Kit.pipe(n, "CabangBak", p + Vector3(0.7, 0.75, 0), p + Vector3(1.5, 0.75, 0), 0.17, Kit.mat("pipe_p03"), false, false)
	Kit.cyl(n, "FlangeCabangBak", p + Vector3(1.55, 0.75, 0), 0.26, 0.08, md, false, Vector3(0, 0, 90), 14)
	Kit.pipe(n, "CabangLorong", p + Vector3(0, 0.75, 0.2), p + Vector3(0, 0.75, 0.85), 0.17, Kit.mat("wall_c"), false, false)
	Kit.cyl(n, "FlangeCabangLorong", p + Vector3(0, 0.75, 0.9), 0.26, 0.08, md, false, Vector3(90, 0, 0), 14)
	Kit.cyl(n, "LuvaLantaiBak", p + Vector3(1.8, 0.07, 0), 0.34, 0.14, md, false, Vector3.ZERO, 14)
	Kit.cyl(n, "LuvaLantaiLorong", p + Vector3(0, 0.07, 1.15), 0.34, 0.14, md, false, Vector3.ZERO, 14)
	# papan arah pada badan katup (menghadap utara, ke pemain)
	Kit.box(n, "PapanAliran", p + Vector3(0, 0.62, -0.255), Vector3(0.64, 0.5, 0.02), Kit.mat("black"))
	# pemain menghadap selatan: timur (bak) berada di kiri layar
	Nb.label_fit(n, "◂ KE BAK", p + Vector3(0.0, 0.6, -0.27), 180, 0.4, Color(0.5, 1.0, 0.85), 44)
	Nb.label_fit(n, "▼ BALIK KE LORONG", p + Vector3(0.0, 0.46, -0.27), 180, 0.56, Color(0.9, 0.9, 0.95), 40)
	# marka lantai arah aliran
	Rm.floor_strip(n, p + Vector3(0.2, 0, -1.1), p + Vector3(5.2, 0, -0.5), 0.1, "yellow")
	Rm.floor_strip(n, Vector3(-14.6, Y, 15.9), p + Vector3(1.8, 0, 0.5), 0.1, "stripe_c")
	# panel poros (sakelar motor + tombol uji), di timur poros menghadap barat laut
	var pp := Kit.node3d(n, "PanelPoros", PP_POS, Vector3(0, PP_YAW, 0))
	Kit.box(pp, "Badan", Vector3(0, 0.6, 0), Vector3(0.7, 1.2, 0.42), md, true)
	Kit.box(pp, "Miring", Vector3(0, 1.0, 0.0), Vector3(0.64, 0.05, 0.44), Kit.mat("metal_light"), false, Vector3(-20, 0, 0))
	Kit.box(pp, "Layar", Vector3(0, 0.98, -0.2), Vector3(0.48, 0.28, 0.02), Kit.mat("black"), false, Vector3(-62, 0, 0))
	Kit.box(pp, "LayarE", Vector3(0, 0.98, -0.213), Vector3(0.42, 0.22, 0.01), Kit.mat("screen_g"), false, Vector3(-62, 0, 0))
	Kit.cyl(pp, "SakelarMotor", Vector3(-0.17, 0.78, -0.23), 0.055, 0.06, Kit.mat("lamp_red"), false, Vector3(90, 0, 0), 12)
	Kit.cyl(pp, "TombolUji", Vector3(0.17, 0.78, -0.23), 0.055, 0.06, Kit.mat("lamp_cyan"), false, Vector3(90, 0, 0), 12)
	Nb.label_fit(pp, "MOTOR", Vector3(-0.17, 0.66, -0.221), 180, 0.26, Color(1, 0.85, 0.3), 40)
	Nb.label_fit(pp, "UJI ALIRAN", Vector3(0.17, 0.66, -0.221), 180, 0.3, Color(0.5, 1, 0.9), 40)
	Kit.sign_plate(pp, "PANEL POROS", Vector3(0, 1.42, -0.215), 180, 0.7, 0.2, Color(1.0, 0.82, 0.1), "black", 0.0028)
	Kit.box(pp, "KabelPanel", Vector3(0, 0.1, 0.3), Vector3(0.12, 0.2, 0.2), Kit.mat("black"))
	# lantai kisi inspeksi dipindah ke dinding barat Z 17 (M03 §2)
	Kit.box(n, "KisiInspeksi", Vector3(-24.9, Y + 0.05, 17.0), Vector3(1.4, 0.1, 2.2), Kit.mat("grate"), true)
	Kit.box(n, "BingkaiKisi", Vector3(-24.9, Y + 0.025, 17.0), Vector3(1.6, 0.05, 2.4), Kit.mat("yellow"))
	Kit.sign_plate(n, "KISI INSPEKSI", Vector3(-25.55, Y + 1.2, 17.0), 90, 1.2, 0.26, Color(0.6, 1.0, 0.9), "black", 0.0032)


# ---------------------------------------------------------------- jalur uap, jalur balik kering, tuas timur
static func _lane(n: Node3D) -> void:
	var md := Kit.mat("metal_dark")
	var h := 2.4
	var x0 := -17.6
	var x1 := -9.1
	# dinding selatan jalur (Z 8,5..8,66) dari X -17,6 sampai belakang tuas
	Nb.bx(n, "DindingJalurS", Vector3(x0, Y, 8.5), Vector3(x1, Y + h, 8.66), md, true)
	Nb.bx(n, "PitaJalurS", Vector3(x0, Y + 0.1, 8.5 - 0.006), Vector3(x1, Y + 0.38, 8.5), Kit.mat("hazard"))
	# sekat utara jalur (Z 6,3..6,5) dengan dua gerbang satu arah di tengah dan ujung
	var gw := 0.7
	var pieces := [[x0, GATE2_X - gw], [GATE2_X + gw, GATE3_X - gw], [GATE3_X + gw, x1]]
	for pc in pieces:
		Nb.bx(n, "SekatBalik", Vector3(pc[0], Y, 6.3), Vector3(pc[1], Y + h, 6.5), md, true)
		Nb.bx(n, "PitaSekat", Vector3(pc[0], Y + 0.1, 6.5), Vector3(pc[1], Y + 0.38, 6.506), Kit.mat("hazard"))
	# dinding utara jalur balik (Z 4,1..4,3) dan tembok belakang tuas (X -9,1..-8,9, Z 4,1..8,66)
	Nb.bx(n, "DindingBalikU", Vector3(x0, Y, 4.1), Vector3(x1, Y + h, 4.3), md, true)
	Nb.bx(n, "DindingBalikBarat", Vector3(x0 - 0.2, Y, 2.0), Vector3(x0, Y + h, 4.3), md, true)
	Nb.bx(n, "TembokTuas", Vector3(x1, Y, 4.1), Vector3(x1 + 0.2, Y + h + 0.4, 8.66), md, true)
	Nb.bx(n, "RangkaTembok", Vector3(x1 - 0.04, Y + h, 4.1), Vector3(x1 + 0.24, Y + h + 0.4, 8.7), Kit.mat("metal_light"))
	# kisi uap (X 0,5 m x lebar jalur 2,0 m), bingkai kuning, mulut pipa di bawah
	for vx in [VENT1_X, VENT2_X]:
		Kit.box(n, "KisiUap", Vector3(vx, Y + 0.03, 7.5), Vector3(0.5, 0.06, 2.0), Kit.mat("grate"), false)
		Kit.box(n, "BingkaiUap", Vector3(vx, Y + 0.015, 7.5), Vector3(0.62, 0.03, 2.12), Kit.mat("yellow"))
		Kit.box(n, "LubangUap", Vector3(vx, Y + 0.0, 7.5), Vector3(0.44, 0.02, 1.94), Kit.mat("black"))
		# katup dan indikator peringatan di sekat balik (sisi jalur balik) dan di dinding selatan jalur
		Kit.cyl(n, "KatupUap", Vector3(vx, Y + 1.4, 6.2), 0.16, 0.1, md, false, Vector3(90, 0, 0), 12)
		Kit.torus(n, "RodaUap", Vector3(vx, Y + 1.4, 6.12), 0.18, 0.02, Kit.mat("yellow"), Vector3(90, 0, 0))
		Kit.pipe(n, "PipaUap", Vector3(vx, Y + 1.4, 6.2), Vector3(vx, Y + 0.02, 6.2), 0.06, Kit.mat("metal_light"), false, false)
		Kit.sign_plate(n, "UAP", Vector3(vx, Y + 2.0, 8.47), 180, 0.8, 0.24, Color(1.0, 0.82, 0.1), "black", 0.003)
		Kit.sign_plate(n, "AKAN MENYEMBUR", Vector3(vx, Y + 1.7, 8.47), 180, 1.3, 0.2, Color(1.0, 0.45, 0.3), "black", 0.0028)
	# tanda satu arah di gerbang (sisi jalur: dari ceruk keluar; sisi balik: dilarang masuk)
	for gx in [GATE2_X, GATE3_X]:
		Kit.sign_plate(n, "KELUAR ▲", Vector3(gx, Y + 2.25, 6.52), 0, 0.9, 0.22, Color(0.5, 1.0, 0.7), "black", 0.0028)
		Kit.sign_plate(n, "SATU ARAH", Vector3(gx, Y + 2.25, 6.28), 180, 0.9, 0.22, Color(1.0, 0.45, 0.3), "black", 0.0028)
	# ceruk aman (marka lantai)
	for cx in [-18.7, GATE2_X, GATE3_X]:
		Rm.floor_strip(n, Vector3(cx - 0.9, Y, 7.5), Vector3(cx + 0.9, Y, 7.5), 0.9, "stripe_c")
		Kit.label(n, "AMAN", Vector3(cx, Y + 0.013, 7.5), 0, 0.007, Color(0.9, 1.0, 0.95), 64).rotation_degrees = Vector3(-90, 0, 0)
	# dudukan tuas (statik): tiang dengan engsel; lengan ada di keadaan
	Kit.box(n, "DudukanTuas", TUAS + Vector3(-0.06, 0.55, 0), Vector3(0.3, 1.1, 0.5), md, true)
	Kit.box(n, "PelatTuas", TUAS + Vector3(-0.22, 0.9, 0), Vector3(0.02, 0.5, 0.42), Kit.mat("black"))
	Kit.cyl(n, "EngselTuas", TUAS + Vector3(-0.235, 0.95, 0), 0.045, 0.1, Kit.mat("metal"), false, Vector3(90, 0, 0), 10)
	Kit.sign_plate(n, "TUAS PELEPAS", TUAS + Vector3(-0.235, 1.52, 0), -90, 0.7, 0.2, Color(1.0, 0.82, 0.1), "black", 0.0028)
	Kit.sign_plate(n, "KUNCI NADIR", Vector3(x1 - 0.005, Y + 2.3, 6.4), -90, 1.0, 0.22, Color(0.6, 1.0, 0.9), "black", 0.003)


# ---------------------------------------------------------------- panel atas (jembatan atas)
static func _panel_atas(n: Node3D) -> void:
	var p := PANEL_ATAS
	var md := Kit.mat("metal_dark")
	var g := Kit.node3d(n, "PanelAtas", p)
	Kit.box(g, "Badan", Vector3(0, 0.52, 0), Vector3(0.46, 1.04, 1.12), md, true)
	Kit.box(g, "Atas", Vector3(0.0, 1.06, 0), Vector3(0.52, 0.06, 1.2), Kit.mat("yellow"))
	# permukaan menghadap barat (-X). Tiga tab fisik berurutan
	var fx := -0.235
	Kit.box(g, "PelatDepan", Vector3(fx, 0.62, 0), Vector3(0.02, 0.8, 1.0), Kit.mat("black"))
	Kit.box(g, "LayarKamera", Vector3(fx - 0.011, 0.88, 0), Vector3(0.012, 0.3, 0.74), Kit.mat("screen_b"))
	Kit.sign_plate(g, "TAMPILAN POROS • KAMERA TETAP", Vector3(fx - 0.03, 1.02, 0), -90, 0.8, 0.1, Color(0.7, 0.9, 1.0), "black", 0.0022)
	var tabs := ["AWAK", "ALIRAN", "PELEPAS ATAS"]
	for i in 3:
		var z := -0.34 + i * 0.34
		Kit.box(g, "Tab%d" % (i + 1), Vector3(fx - 0.02, 0.52, z), Vector3(0.04, 0.12, 0.3), Kit.mat("metal_light"))
		Nb.label_fit(g, tabs[i], Vector3(fx - 0.042, 0.52, z), -90, 0.27, Color(0.1, 0.1, 0.12), 40)
		Kit.box(g, "TabLED%d" % (i + 1), Vector3(fx - 0.01, 0.62, z), Vector3(0.02, 0.025, 0.08), Kit.mat("led_a"))
	Kit.box(g, "TombolMotor", Vector3(fx - 0.02, 0.3, -0.25), Vector3(0.04, 0.1, 0.1), Kit.mat("lamp_red"))
	Nb.label_fit(g, "NYALAKAN P-03", Vector3(fx - 0.042, 0.19, -0.25), -90, 0.4, Color(1.0, 0.85, 0.3), 40)
	Kit.box(g, "TombolUji", Vector3(fx - 0.02, 0.3, 0.25), Vector3(0.04, 0.1, 0.1), Kit.mat("lamp_cyan"))
	Nb.label_fit(g, "UJI ALIRAN", Vector3(fx - 0.042, 0.19, 0.25), -90, 0.34, Color(0.5, 1.0, 0.9), 40)
	Kit.sign_plate(n, "PANEL ATAS  ▸  P-03", p + Vector3(0.0, 1.55, 0.0), -90, 1.3, 0.26, Color(0.6, 1.0, 0.9), "black", 0.0032)
	# tiang penggantung papan (menyatu ke pedestal)
	Kit.cyl(n, "TiangPapan", p + Vector3(0.1, 1.3, 0), 0.03, 0.5, Kit.mat("yellow"), false, Vector3.ZERO, 8)
	# pembaca gelang di dinding barat (J12/J13), sebelah kiri pintu BC
	var rd := Vector3(-25.58, CY + 1.15, 5.4)
	Kit.box(n, "PembacaGelang", rd, Vector3(0.04, 0.34, 0.26), Kit.mat("black"))
	Kit.box(n, "PembacaLayar", rd + Vector3(0.025, 0.04, 0), Vector3(0.012, 0.18, 0.2), Kit.mat("screen_g"))
	Kit.sign_plate(n, "AWAK • GELANG", rd + Vector3(0.03, 0.3, 0), 90, 0.7, 0.16, Color(0.6, 1.0, 0.9), "black", 0.0026)


# ---------------------------------------------------------------- sisi C01 pintu segel dan kaca ukur bak
static func _segel_side(n: Node3D) -> void:
	var md := Kit.mat("metal_dark")
	# papan nama dan lampu status di dinding timur sekitar sekat
	Kit.sign_plate(n, "◂ C02  GERBANG DRAINASE", Vector3(-3.64, Y + 3.75, 11.0), -90, 1.9, 0.3, Color(0.6, 1.0, 0.9), "black", 0.0035)
	# kaca ukur bak jarak jauh (tabung kaca di dinding timur, Z 13,6)
	Kit.box(n, "PelatUkur", Vector3(-3.64, Y + 1.5, 13.6), Vector3(0.04, 1.9, 0.5), md)
	Kit.box(n, "TabungUkurDalam", Vector3(-3.6, Y + 1.5, 13.6), Vector3(0.02, 1.6, 0.16), Kit.mat("black"))
	Kit.box(n, "KacaUkur", Vector3(-3.585, Y + 1.5, 13.6), Vector3(0.012, 1.6, 0.16), Kit.mat("glass"))
	for i in 5:
		Kit.box(n, "SkalaUkur", Vector3(-3.58, Y + 0.8 + i * 0.35, 13.78), Vector3(0.02, 0.012, 0.12), Kit.mat("nv2_putih"))
	Kit.sign_plate(n, "BAK PENAMPUNGAN\n(UKUR JARAK JAUH)", Vector3(-3.62, Y + 2.65, 13.6), -90, 1.1, 0.3, Color(0.6, 1.0, 0.9), "black", 0.0028)
	Kit.cyl(n, "KlemUkur", Vector3(-3.95, Y + 2.6, 13.6), 0.07, 0.1, md, false, Vector3(0, 0, 90), 8)
	Kit.pipe(n, "PipaUkurAtas", Vector3(-3.6, Y + 2.35, 13.6), Vector3(-3.95, Y + 2.6, 13.6), 0.04, Kit.mat("metal_light"), false, false)


# ---------------------------------------------------------------- perabot, noda
static func _dressing(n: Node3D) -> void:
	Rm.put("C01", "crate_m", Vector3(-6.0, Y, 4.2), 5)
	Rm.put("C01", "barrel", Vector3(-4.4, Y, 5.4))
	Rm.put("C01", "barrel", Vector3(-4.0, Y, 6.0))
	Rm.put("C01", "cabinet_power", Vector3(-3.88, Y, 7.4), -90)
	Rm.put("C01", "rack_equip", Vector3(-3.95, Y, 15.8), -90)
	Rm.put("C01", "debris_pile", Vector3(-22.4, Y, 6.2), 20)
	Rm.put("C01", "fire_ext", Vector3(-3.7, Y + 0.7, 18.8), -90)
	Rm.put("C01", "cart", Vector3(-22.6, Y, 10.0), 30)
	for p in [Vector3(-9.0, Y, 14.6), Vector3(-6.4, Y, 12.6), Vector3(-12.0, Y, 16.6), Vector3(-17.0, Y, 12.4), Vector3(-5.2, Y, 16.2)]:
		Dress.puddle(n, p, 2.0)
	Dress.puddle(n, Vector3(-18.7, Y, 7.8), 1.6)
	Dress.puddle(n, Vector3(-12.0, Y, 8.0), 1.4)
	# garis air lama pada dinding utara dan selatan (tinggi 1,25 m dari lantai = garis putih)
	for k in 2:
		var wz: float = 2.0 if k == 0 else 20.0
		Kit.decal(n, Vector3(-14.6, Y + 1.25, wz + (0.01 if k == 0 else -0.01)), Vector3(0, 0, 1 if k == 0 else -1), Vector2(21.0, 0.7), "stain", 0.0, Color(0.1, 0.25, 0.25, 0.8))
	Kit.sign_plate(n, "C01  RUANG POMPA", Vector3(-14.5, Y + 6.0, 2.04), 0, 2.6, 0.5, Color(0.6, 1.0, 0.9), "black", 0.0045)
	Kit.sign_plate(n, "KATUP P-03 • POROS", Vector3(-20.4, Y + 2.7, 17.6), 180, 1.7, 0.26, Color(1.0, 0.82, 0.1), "black", 0.0032)
	Nb.ceiling_pipes(n, "C01", true)
	Nb.duct_run(n, Vector3(-25.0, Y + 6.6, 19.5), Vector3(-4.0, Y + 6.6, 19.5), 0.9, 0.7)


static func _lights(n: Node3D) -> void:
	Kit.omni(n, Vector3(-14.6, Y + 6.0, 6.0), Color(0.55, 1.0, 0.9), 1.4, 11.0, true)
	for p in [Vector3(-22.0, -9.0, 12.4), Vector3(-9.4, -9.0, 14.0), Vector3(-17.0, -9.0, 17.0)]:
		Dress.hang_lamp(n, "C01", p.x, p.z, p.y, "cyan", 0)
	Rm.lamp("C01", -14.6, 6.0, 0, "red")
	# lampu kerja di sekeliling plinto pompa
	for a in [90.0]:
		var rad := deg_to_rad(a)
		Rm.cage("C01", PC + Vector3(sin(rad), 0, cos(rad)) * 2.3 + Vector3(0, 1.4, 0), a)
	# sangkar dinding: barat, utara, selatan, timur
	for zz in [4.0, 10.6, 17.0]:
		Rm.cage("C01", Vector3(-25.5, -8.2, zz), 90)
	for xx in [-20.0, -14.0, -11.4]:
		Rm.cage("C01", Vector3(xx, -8.2, 2.1), 0)
	for xx in [-21.5, -15.0, -11.0]:
		Rm.cage("C01", Vector3(xx, -8.2, 19.9), 180)
	Rm.cage("C01", Vector3(-3.7, Y + 2.8, 9.0), -90, true)
	Rm.cage("C01", Vector3(-3.7, Y + 2.8, 16.8), -90)
	Rm.cage("C01", Vector3(-3.7, Y + 2.8, 5.4), -90)
	# lampu kerja jalur uap (cahaya redup dari strip yang tampak)
	for xx in [-15.1, -11.0]:
		Kit.omni(n, Vector3(xx, Y + 2.0, 7.5), Color(0.4, 0.9, 0.8), 0.7, 3.4, false, "LuzJalur")


# ---------------------------------------------------------------- mekanisme
static func _mechs(n: Node3D) -> void:
	_mech_roda(n)
	_mech_uap(n)
	_mech_pelepas_atas(n)
	_mech_pelepas_bawah(n)
	_mech_indikator(n)


## roda poros: kosong (dudukan telanjang + garis tepi penanda), lorong, bak
static func _mech_roda(n: Node3D) -> void:
	var m := Nm.mech(n, "RODA_POROS", "visual", "C01", ["kosong", "lorong", "bak"], "kosong",
		"Roda katup P-03 pada poros barat (-20,4/14,8). kosong=belum dipasang (T20); lorong=BALIK KE LORONG; bak=KE BAK. Panah dan pita mengikuti arah.")
	var p := POROS + Vector3(0, 1.05, 0)
	# keadaan kosong: dudukan bertanda cincin tipis bercahaya (siluet roda, tanpa kolisi)
	var s0 := Nm.state(m, "kosong")
	Kit.torus(s0, "SiluetRoda", p + Vector3(0, 0.12, 0), 0.3, 0.012, Kit.mat("led_a"), Vector3(0, 0, 0))
	Kit.cyl(s0, "SiluetPoros", p + Vector3(0, 0.0, 0), 0.04, 0.1, Kit.mat("led_a"), false, Vector3.ZERO, 8)
	Nm.end_state()
	for st in ["lorong", "bak"]:
		var s := Nm.state(m, st)
		var ang := 0.0 if st == "lorong" else 90.0
		Kit.torus(s, "AroRoda", p + Vector3(0, 0.12, 0), 0.3, 0.028, Kit.mat("yellow"), Vector3(0, ang, 0))
		Kit.cyl(s, "CuboRoda", p + Vector3(0, 0.12, 0), 0.06, 0.12, Kit.mat("metal"), false, Vector3.ZERO, 10)
		for i in 4:
			Kit.box(s, "RaioRoda", p + Vector3(0, 0.12, 0), Vector3(0.58, 0.024, 0.024), Kit.mat("yellow"), false, Vector3(0, ang + i * 45.0, 0))
		# penunjuk pada roda (satu raio dicat putih)
		Kit.box(s, "PenunjukRoda", p + Vector3(0.0, 0.145, 0.0) + Basis.from_euler(Vector3(0, deg_to_rad(ang), 0)) * Vector3(0.2, 0, 0), Vector3(0.12, 0.02, 0.03), Kit.mat("nv2_putih"), false, Vector3(0, ang, 0))
		# panah aliran pada badan katup (menghadap utara): bak = ke timur (kiri layar), lorong = ke selatan/lantai (bawah)
		if st == "bak":
			Kit.box(s, "PanahAliran", POROS + Vector3(0.0, 0.77, -0.269), Vector3(0.34, 0.06, 0.008), Kit.mat("lamp_cyan"))
			Kit.box(s, "PanahKepala", POROS + Vector3(0.19, 0.77, -0.269), Vector3(0.085, 0.085, 0.008), Kit.mat("lamp_cyan"), false, Vector3(0, 0, 45))
		else:
			Kit.box(s, "PanahAliran", POROS + Vector3(0.0, 0.77, -0.269), Vector3(0.06, 0.16, 0.008), Kit.mat("lamp_cyan"))
			Kit.box(s, "PanahKepala", POROS + Vector3(0.0, 0.69, -0.269), Vector3(0.085, 0.085, 0.008), Kit.mat("lamp_cyan"), false, Vector3(0, 0, 45))
		var sgn := 1.0 if st == "bak" else -1.0
		# pita pada kaca pengamat (kaca di badan katup): bergerak ke bak atau kembali ke lorong
		Kit.box(s, "KacaPengamat", POROS + Vector3(0.0, 0.45, -0.25), Vector3(0.4, 0.1, 0.012), Kit.mat("glass"))
		Kit.box(s, "PitaAliran", POROS + Vector3(sgn * 0.08, 0.45, -0.256), Vector3(0.18, 0.04, 0.008), Kit.mat("liquid"))
		Nm.end_state()
	Nm.finish(m)


## uap: off / on. Celah 1 (-17,5/7,5) dan 2 (-12,7/7,5); Sweep = volume bahaya
static func _mech_uap(n: Node3D) -> void:
	var m := Nm.mech(n, "UAP_C01", "bahaya", "C01", ["off", "on"], "on",
		"Dua celah uap di lantai jalur bawah. on = siklus aktif (runtime: 1,5 s peringatan, 2 s semburan, 5 s bebas; Cerita 7 s), geser setengah periode. Node Sweep_1/Sweep_2 = volume bahaya, Plume_n = tampilan semburan, Peringatan_n = lampu.")
	for st in ["off", "on"]:
		var s := Nm.state(m, st)
		var on: bool = st == "on"
		for i in 2:
			var vx: float = VENT1_X if i == 0 else VENT2_X
			var lk := "led_a" if on else "black"
			Kit.box(s, "Peringatan_%d" % (i + 1), Vector3(vx, Y + 2.3, 8.485), Vector3(0.3, 0.1, 0.02), Kit.mat(lk))
			if on:
				var pl := _cone(s, "Plume_%d" % (i + 1), Vector3(vx, Y + 1.35, 7.5), 0.22, 0.75, 2.5)
				pl.visible = false
		Nm.end_state()
	Nm.sweep(m, "Sweep_1", Vector3(VENT1_X, Y + 1.2, 7.5), Vector3(1.0, 2.4, 2.0), {"vent": 1, "bibir_aman": Vector3(-18.7, Y, 7.5)})
	Nm.sweep(m, "Sweep_2", Vector3(VENT2_X, Y + 1.2, 7.5), Vector3(1.0, 2.4, 2.0), {"vent": 2, "bibir_aman": Vector3(-15.1, Y, 7.5)})
	Nm.finish(m)


static func _cone(parent: Node3D, nm: String, pos: Vector3, r_bottom: float, r_top: float, h: float) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bottom
	cm.height = h
	cm.radial_segments = 14
	cm.rings = 1
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = cm
	mi.material_override = Kit.mat("nv2_uap")
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi, true)
	mi.owner = Kit.OWN
	return mi


## pelepas atas (panel bypass): terkunci / terbuka
static func _mech_pelepas_atas(n: Node3D) -> void:
	var m := Nm.mech(n, "PELEPAS_ATAS", "pelepas", "C01", ["terkunci", "terbuka"], "terkunci",
		"Bypass pada panel atas (-23,45/5,5). terkunci=sumbat bergaris, peredam bening; terbuka=bypass terhubung, kaca peredam berembun, TEKANAN LEPAS. Diagram siku adalah UI runtime.")
	var g0 := PANEL_ATAS
	for st in ["terkunci", "terbuka"]:
		var s := Nm.state(m, st)
		var ok: bool = st == "terbuka"
		# kaca peredam dan pipa bypass di sisi timur pedestal (terlihat dari catwalk utara)
		Kit.box(s, "KacaPeredam", g0 + Vector3(0.0, 1.32, 0.0), Vector3(0.22, 0.28, 0.22), Kit.mat("glass_dirty") if ok else Kit.mat("glass"))
		Kit.box(s, "LampuBypass", g0 + Vector3(-0.24, 0.74, 0.0), Vector3(0.012, 0.05, 0.3), Kit.mat("led_g") if ok else Kit.mat("led_r"))
		Nb.label_fit(s, "TEKANAN LEPAS" if ok else "BYPASS TERTUTUP", g0 + Vector3(-0.252, 0.8, 0.0), -90, 0.6, Color(0.6, 1, 0.7) if ok else Color(1, 0.5, 0.35), 40)
		Nm.end_state()
	Nm.finish(m)


## pelepas bawah: tuas timur (tertahan / lepas). tertahan: tuas atas, gerbang satu arah tertutup; lepas: tuas turun, gerbang terbuka dua arah
static func _mech_pelepas_bawah(n: Node3D) -> void:
	var m := Nm.mech(n, "PELEPAS_BAWAH", "pelepas", "C01", ["tertahan", "lepas"], "tertahan",
		"Tuas mekanis di (-9,5/7,5), jangkauan dari ceruk terakhir (-10,6/7,5). tertahan: tuas tegak, Gerbang_2/Gerbang_3 satu arah (dibuka runtime dari dalam ceruk lewat ZonaCeruk_n); lepas: tuas turun, gerbang terbuka dua arah, uap mati. Satu cara cukup; panel atas setara.")
	var pv := TUAS + Vector3(-0.235, 0.95, 0)
	var gx: Array = [GATE2_X, GATE3_X]
	for st in ["tertahan", "lepas"]:
		var s := Nm.state(m, st)
		var rel: bool = st == "lepas"
		var arm := Kit.node3d(s, "LenganTuas", pv, Vector3(0, 0, 0))
		# lengan dari engsel; tertahan menjulur ke atas-barat, lepas turun ke bawah-barat
		var ang := -40.0 if rel else 40.0
		Kit.box(arm, "Lengan", Vector3(-0.12, 0.0, 0.0) + Vector3(0.0, 0.0, 0.0), Vector3(0.05, 0.05, 0.05), Kit.mat("metal"), false)
		arm.rotation_degrees = Vector3(0, 0, 0)
		var dirv := Vector3(-sin(deg_to_rad(ang)) * 0.0, 0, 0)
		var tip := Vector3(-0.28 * cos(deg_to_rad(ang)), 0.28 * sin(deg_to_rad(ang)), 0)
		Kit.pipe(arm, "BatangTuas", Vector3.ZERO, tip, 0.022, Kit.mat("metal"))
		Kit.sph(arm, "KnopTuas", tip, 0.05, Kit.mat("led_g") if rel else Kit.mat("led_r"))
		Kit.box(s, "LampuTuas", TUAS + Vector3(-0.235, 1.18, 0.0), Vector3(0.012, 0.07, 0.07), Kit.mat("led_g") if rel else Kit.mat("led_r"))
		Nb.label_fit(s, "TEKANAN LEPAS" if rel else "TEKANAN TERTAHAN", TUAS + Vector3(-0.245, 1.3, 0.0), -90, 0.45, Color(0.6, 1, 0.7) if rel else Color(1, 0.5, 0.35), 40)
		for i in 2:
			var x: float = gx[i]
			if not rel:
				# gerbang satu arah tertutup, kolisi sendiri agar runtime dapat membukanya per gerbang
				Kit.begin_body(s, "Col_Gerbang_%d" % (i + 2))
				Kit.box(s, "Gerbang_%d" % (i + 2), Vector3(x, Y + 1.2, 6.4), Vector3(1.4, 2.4, 0.1), Kit.mat("metal_light"), true)
				Kit.end_body()
				Kit.box(s, "GerbangPita_%d" % (i + 2), Vector3(x, Y + 0.55, 6.46), Vector3(1.36, 0.3, 0.012), Kit.mat("hazard"))
				Kit.box(s, "GerbangLampu_%d" % (i + 2), Vector3(x + 0.52, Y + 1.95, 6.46), Vector3(0.1, 0.1, 0.012), Kit.mat("led_a"))
			else:
				# daun terbuka, merapat ke sekat di kiri bukaan (tanpa kolisi)
				Kit.box(s, "GerbangBuka_%d" % (i + 2), Vector3(x - 0.9, Y + 1.2, 6.36), Vector3(0.1, 2.4, 0.5), Kit.mat("metal_light"))
				Kit.box(s, "GerbangLampu_%d" % (i + 2), Vector3(x - 0.9, Y + 1.95, 6.62), Vector3(0.1, 0.1, 0.012), Kit.mat("led_g"))
		Nm.end_state()
	# zona ceruk (runtime membuka gerbang saat pemain berada di dalam ceruk)
	Nm.sweep(m, "ZonaCeruk_2", Vector3(GATE2_X, Y + 1.0, 7.5), Vector3(1.8, 2.0, 1.8), {"gerbang": "Gerbang_2"})
	Nm.sweep(m, "ZonaCeruk_3", Vector3(GATE3_X, Y + 1.0, 7.5), Vector3(1.8, 2.0, 1.8), {"gerbang": "Gerbang_3"})
	Nm.finish(m)


## indikator lokal: teks status di jendela segel, panel poros dan panel atas dari satu keadaan
static func _mech_indikator(n: Node3D) -> void:
	var m := Nm.mech(n, "INDIKATOR_C01", "indikator", "C01", ["awal", "tertahan", "lepas", "nol"], "awal",
		"Teks/lampu status yang diduplikasi di jendela segel (-3,64/11), panel poros dan panel atas. awal=TEKANAN TINGGI; tertahan=TEKANAN TERTAHAN (garis putih); lepas=TEKANAN LEPAS • PENGURASAN BERJALAN; nol=BEDA TEKANAN NOL • KUNCI LEPAS.")
	var texts := {"awal": "AIR PENUH\nTEKANAN TINGGI", "tertahan": "TEKANAN TERTAHAN", "lepas": "TEKANAN LEPAS\nPENGURASAN BERJALAN", "nol": "BEDA TEKANAN NOL\nKUNCI LEPAS"}
	var cols := {"awal": Color(1.0, 0.45, 0.3), "tertahan": Color(1.0, 0.8, 0.2), "lepas": Color(0.6, 1.0, 0.8), "nol": Color(0.5, 1.0, 0.6)}
	var lamp := {"awal": "led_r", "tertahan": "led_a", "lepas": "led_a", "nol": "led_g"}
	for st in ["awal", "tertahan", "lepas", "nol"]:
		var s := Nm.state(m, st)
		var t: String = texts[st]
		var c: Color = cols[st]
		# jendela segel (di atas pintu, menghadap barat)
		Nb.label_fit(s, t, Vector3(-3.625, Y + 3.05, 11.0), -90, 1.5, c, 48)
		Kit.box(s, "LampuSegel", Vector3(-3.62, Y + 3.3, 11.9), Vector3(0.02, 0.1, 0.1), Kit.mat(lamp[st]))
		# panel poros (layar kecil)
		Nb.label_fit(s, t.replace("\n", " "), pp_world(Vector3(0.0, 1.17, -0.26)), PP_YAW + 180.0, 0.46, c, 32)
		# panel atas
		Nb.label_fit(s, t.replace("\n", " "), PANEL_ATAS + Vector3(-0.252, 0.95, 0.0), -90, 0.8, c, 32)
		Nm.end_state()
	Nm.finish(m)


# ---------------------------------------------------------------- penanda
static func _markers() -> void:
	var f := Y
	# T19–T26
	Nm.I("I_C01_CATWALK", Vector3(-25.5, CY + 1.15, 5.4), Vector3(-24.5, CY, 5.6), Vector3(-25.58, CY + 1.15, 5.4), "C01", 2.2)
	Nm.I("I_C01_CATWALK_ALT", Vector3(STAIR_E_X, CY + 0.5, 18.3), Vector3(STAIR_E_X, CY, 18.5), Vector3(STAIR_E_X, CY - 1.0, 16.0), "C01", 2.2)
	Nm.I("I_C01_POROS", POROS + Vector3(0, 1.05, 0), Vector3(-20.4, f, 13.4), POROS + Vector3(0, 1.17, 0), "C01", 1.6)
	Nm.I("I_C01_ALIRAN", POROS + Vector3(0, 0.77, -0.269), Vector3(-20.4, f, 13.4), POROS + Vector3(0, 0.77, -0.269), "C01", 1.6)
	Nm.I("I_C01_ALIRAN_ALT", PANEL_ATAS + Vector3(-0.255, 0.52, 0.0), Vector3(-24.6, CY, 5.5), PANEL_ATAS + Vector3(-0.255, 0.52, 0.0), "C01", 1.6)
	Nm.I("I_C01_MOTOR", pp_world(Vector3(-0.17, 0.78, -0.24)), Vector3(-21.7, f, 13.2), pp_world(Vector3(-0.17, 0.78, -0.24)), "C01", 1.6)
	Nm.I("I_C01_MOTOR_ALT", PANEL_ATAS + Vector3(-0.255, 0.3, -0.25), Vector3(-24.6, CY, 5.1), PANEL_ATAS + Vector3(-0.255, 0.3, -0.25), "C01", 1.6)
	Nm.I("I_C01_GARIS", Vector3(-3.65, Y + 1.25, 11.0), Vector3(-5.4, f, 11.0), Vector3(-3.6, Y + 1.25, 11.0), "C01", 2.4)
	Nm.I("I_C01_GARIS_ALT", PANEL_ATAS + Vector3(-0.255, 0.95, 0.0), Vector3(-24.6, CY, 5.5), PANEL_ATAS + Vector3(-0.255, 0.95, 0.0), "C01", 1.6)
	Nm.I("I_C01_LEPAS", PANEL_ATAS + Vector3(-0.255, 0.52, 0.34), Vector3(-24.6, CY, 5.9), PANEL_ATAS + Vector3(-0.255, 0.52, 0.34), "C01", 1.6, {"cara": "atas"})
	Nm.I("I_C01_LEPAS_ALT", TUAS + Vector3(-0.235, 0.95, 0), Vector3(GATE3_X, f, 7.5), TUAS + Vector3(-0.28, 1.05, 0), "C01", 1.4, {"cara": "bawah", "kisi_uap": [Vector3(VENT1_X, f, 7.5), Vector3(VENT2_X, f, 7.5)]})
	Nm.I("I_C02_SEGEL", Vector3(-3.64, Y + 3.05, 11.0), Vector3(-5.4, f, 11.0), Vector3(-3.64, Y + 3.05, 11.0), "C01", 2.4)
	Nm.I("I_C02_SEGEL_ALT", pp_world(Vector3(0.0, 0.98, -0.21)), Vector3(-21.7, f, 13.2), pp_world(Vector3(0.0, 0.98, -0.21)), "C01", 1.8)
	# tempat pulih dan titik aman
	Nm.P("CP5B", Vector3(-20.4, f, 13.4), 180.0, "C01", {"keterangan": "poros kering, menghadap roda; di luar celah uap dan daun pengaman"})
	for i in 3:
		var xs: Array = [-18.7, GATE2_X, GATE3_X]
		Nm.P("ST_C01_CERUK_UAP_%d" % (i + 1), Vector3(xs[i], f, 7.5), -90.0, "C01", {"keterangan": "area aman jalur uap"})
	Nm.P("ST_C01_KAKI_BARAT", Vector3(STAIR_W_X, f, 10.9), 180.0, "C01", {})
	Nm.P("ST_C01_KAKI_TIMUR", Vector3(STAIR_E_X, f, 11.1), 0.0, "C01", {})
	Nm.P("ST_C01_JALUR_BALIK", Vector3(-12.0, f, 5.3), 90.0, "C01", {"keterangan": "jalur balik kering Z 4,3..6,3"})
	Nm.P("ST_C01_PELAMPUNG", Vector3(-3.6, Y + 0.35, 11.0), -90.0, "C01", {})
