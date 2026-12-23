extends RefCounted
## Dek A (Y = 0): dok transfer, pos jaga, simpang, ruang kontrol, koridor ke tangga AB.

const Kit = preload("res://tools/nadir/kit.gd")
const Rm = preload("res://tools/nadir/rooms.gd")
const Dress = preload("res://tools/nadir/dress.gd")

const ST := {"wall": "wall_a", "floor": "floor_a", "stripe": "stripe_a"}


static func define() -> void:
	Rm.room("A00", "TRANSFER", -40.6, 8, 6, 8, 0, 3.4, ST)
	Rm.room("A01", "DOK", -34, 6, 10, 12, 0, 3.4, ST)
	Rm.room("A02", "POS JAGA", -23.4, 8, 6, 8, 0, 3.4, ST)
	Rm.room("A03a", "PENDEKATAN", -16.8, 13.5, 7.8, 3, 0, 3.2, ST)
	Rm.room("A03", "SIMPANG", -8.4, 12, 8, 10, 0, 4.2, ST)
	Rm.room("A03s", "CERUK SERVIS", 0.2, 16, 3, 3, 0, 3.2, ST)
	Rm.room("A03r", "LORONG DOK", -29, 18.6, 20, 3, 0, 3.2, ST)
	Rm.room("A04", "KONTROL", -8.2, 1.4, 12, 10, 0, 4.0, ST)
	Rm.room("A05a", "KORIDOR TIMUR", 4.4, 4, 20, 3, 0, 3.2, ST)
	Rm.room("A05b", "KORIDOR AB", 22.4, 7.6, 3, 9, 0, 3.2, ST)
	# hubungan
	Rm.link("A01", "A00", 12.0, 1.8, 2.6, NAN, "sealed")
	Rm.link("A01", "A00", 15.2, 1.0, 0.9, 1.2, "window")
	Rm.link("A01", "A02", 12.0)
	Rm.link("A02", "A03a", 14.75)
	Rm.link("A03a", "A03", 15.0, 2.2, 2.7, NAN, "hatch")
	Rm.link("A03", "A03s", 17.5, 2.6, 2.7, NAN, "arch")
	Rm.link("A03", "A04", -4.3, 2.2, 2.7, NAN, "hatch")
	Rm.link("A03", "A03r", 20.1)
	Rm.link("A01", "A03r", -26.5)
	Rm.link("A04", "A05a", 5.5)
	Rm.link("A05a", "A05b", 23.4)
	# jendela ke laut
	Rm.window("A02", "N", -20.4, 2.6, 1.1, 1.3)
	Rm.window("A04", "N", -2.2, 9.0, 0.9, 2.5)
	Rm.window("A03r", "S", -24.0, 2.4, 1.0, 1.3)
	Rm.window("A03r", "S", -14.0, 2.4, 1.0, 1.3)
	Rm.window("A05a", "N", 8.0, 2.4, 1.0, 1.3)
	Rm.window("A05a", "N", 15.0, 2.4, 1.0, 1.3)


static func dress() -> void:
	_a00()
	_a01()
	_a02()
	_corridors()
	_a03()
	_a04()


# ---------------------------------------------------------------- A00 ruang transfer
static func _a00() -> void:
	var n := Rm.enter("A00")
	# pintu luar (rusak, masih terkunci) di dinding barat
	var g := Kit.node3d(n, "PintuLuar", Vector3(-40.6 + 0.06, 0, 12), Vector3(0, 90, 0))
	Kit.begin_body(g, "Col")
	Kit.box(g, "Folha", Vector3(0, 1.35, 0.06), Vector3(2.4, 2.7, 0.14), Kit.mat("metal_dark"), true)
	Kit.end_body()
	Kit.box(g, "Moldura", Vector3(0, 1.35, 0.02), Vector3(2.9, 3.2, 0.08), Kit.mat("yellow"))
	Kit.box(g, "Reforco", Vector3(0, 1.35, 0.15), Vector3(2.0, 2.3, 0.04), Kit.mat("rust"))
	Kit.torus(g, "Roda", Vector3(0, 1.4, 0.2), 0.32, 0.03, Kit.mat("yellow"), Vector3(90, 0, 0))
	for i in 3:
		Kit.box(g, "Raio", Vector3(0, 1.4, 0.2), Vector3(0.62, 0.028, 0.028), Kit.mat("yellow"), false, Vector3(0, 0, i * 60))
	Kit.box(g, "Dobra", Vector3(0.6, 1.0, 0.18), Vector3(0.9, 0.08, 0.05), Kit.mat("metal"), false, Vector3(0, 0, 38))
	Kit.box(g, "LampadaSegel", Vector3(1.0, 2.2, 0.18), Vector3(0.16, 0.16, 0.05), Kit.mat("led_r"))
	Kit.box(g, "FaixaPerigo", Vector3(0, 0.3, 0.17), Vector3(2.2, 0.4, 0.02), Kit.mat("hazard"))
	Kit.decal(g, Vector3(0.3, 1.0, 0.2), Vector3(0, 0, 1), Vector2(2.4, 2.8), "streak", 0.0, Color(0.55, 0.75, 0.9, 0.9))
	Kit.decal(g, Vector3(-0.5, 0.3, 0.2), Vector3(0, 0, 1), Vector2(1.6, 0.7), "stain", 0.0, Color(0.4, 0.6, 0.75, 0.9))
	Rm.put("A00", "lamp_strip_red", Vector3(-37.6, 3.4, 12), 90)
	Rm.cage("A00", Vector3(-34.65, 2.7, 10), 90, true)
	Rm.cage("A00", Vector3(-34.65, 2.7, 14), 90, true)
	# bangku dan alat selam
	Rm.put("A00", "bunk_stool", Vector3(-39.6, 0, 9.2))
	Rm.put("A00", "bunk_stool", Vector3(-38.8, 0, 9.4))
	Rm.put("A00", "diving_suit", Vector3(-35.4, 0, 9.0), -90)
	Rm.put("A00", "locker_row", Vector3(-39.8, 0, 8.25), 0)
	Dress.pipes_ceiling(n, "A00", false)
	Dress.puddle(n, Vector3(-37.6, 0, 12), 3.0)
	# air (kondisi: tergenang mulai Setelah serangan)
	var w := Kit.node3d(n, "Kond_AirTransfer", Vector3(-37.6, 1.2, 12))
	Kit.kond(w, [Rm.K_SERANGAN, Rm.K_DAYA, Rm.K_ARSIP, Rm.K_INSPEKSI])
	Kit.box(w, "Air", Vector3.ZERO, Vector3(5.9, 2.4, 7.9), Kit.mat("water"))
	Kit.box(w, "Permukaan", Vector3(0, 1.19, 0), Vector3(5.9, 0.02, 7.9), Kit.mat("water_surf"))
	# kondisi kering: lantai basah + genangan kecil
	var dry := Kit.node3d(n, "Kond_TransferKering", Vector3(-37.6, 0, 12))
	Kit.kond(dry, [Rm.K_KEDATANGAN])
	Kit.decal(dry, Vector3(0, 0.01, 0), Vector3.UP, Vector2(4.5, 6.0), "stain", 0.0, Color(0.35, 0.5, 0.6, 0.55))


# ---------------------------------------------------------------- A01 dok
static func _a01() -> void:
	var n := Rm.enter("A01")
	# cincin dok pada dinding barat (x = -34)
	var c := Vector3(-33.85, 1.4, 12.0)
	Kit.torus(n, "CincinDok", c, 1.55, 0.14, Kit.mat("metal_dark"), Vector3(0, 0, 90))
	Kit.torus(n, "SegelKaret", c + Vector3(0.05, 0, 0), 1.32, 0.07, Kit.mat("black"), Vector3(0, 0, 90))
	Kit.torus(n, "CincinLuar", c + Vector3(0.12, 0, 0), 1.78, 0.04, Kit.mat("yellow"), Vector3(0, 0, 90))
	var ang: Array[float] = [24.0, 138.0]      # dua pengunci hidraulis, sengaja tidak sejajar
	var ext: Array[float] = [0.82, 0.55]
	var off: Array[float] = [0.0, 14.0]
	for i in 2:
		var a: float = deg_to_rad(ang[i])
		var dir := Vector3(0, sin(a), cos(a))
		var base := c + dir * 2.15 + Vector3(0.12, 0, 0)
		var tip: Vector3 = c + dir * (2.15 - ext[i]) + Vector3(0.12, 0, 0)
		Kit.pipe(n, "Pengunci", base, tip, 0.1, Kit.mat("metal"))
		Kit.pipe(n, "PengunciSilinder", base, base + (tip - base) * 0.35, 0.145, Kit.mat("yellow"))
		Kit.box(n, "KepalaPengunci", tip, Vector3(0.3, 0.2, 0.34), Kit.mat("metal_dark"), false, Vector3(off[i] + ang[i] * -1.0, 0, 0))
		Kit.box(n, "BantalanPengunci", base + dir * 0.1, Vector3(0.2, 0.34, 0.34), Kit.mat("black"), false, Vector3(-ang[i], 0, 0))
	Kit.decal(n, Vector3(-33.97, 0.8, 9.6), Vector3.RIGHT, Vector2(1.6, 2.2), "streak", 0.0, Color(0.6, 0.8, 0.95, 0.9))
	Kit.decal(n, Vector3(-33.97, 0.5, 14.6), Vector3.RIGHT, Vector2(2.0, 1.4), "stain", 30.0, Color(0.4, 0.6, 0.75, 0.9))
	# marcação lantai
	Rm.floor_patch("A01", -33.5, 8.8, -32.2, 15.2, "hazard", 0.014)
	# panel dok (interaksi dibuat di level.gd)
	Kit.item(n, "panel_dok", "utuh", Vector3(-33.6, 0, 10.2))
	Rm.floor_strip(n, Vector3(-31.6, 0, 12), Vector3(-24.2, 0, 12), 0.12, "stripe_a")
	Rm.floor_strip(n, Vector3(-27.4, 0, 12.6), Vector3(-26.4, 0, 18.0), 0.12, "stripe_a")
	# perabot sisi utara
	Rm.put("A01", "locker_row", Vector3(-32.4, 0, 6.28), 0)
	Rm.put("A01", "locker_row", Vector3(-30.8, 0, 6.28), 0)
	Rm.put("A01", "diving_suit", Vector3(-28.6, 0, 6.6), 0)
	Rm.put("A01", "diving_suit", Vector3(-27.7, 0, 6.6), 0)
	Rm.put("A01", "bunk_stool", Vector3(-29.0, 0, 8.2))
	Rm.put("A01", "bunk_stool", Vector3(-28.3, 0, 8.7))
	Rm.put("A01", "cabinet_power", Vector3(-24.28, 0, 7.6), -90)
	# peti di sisi selatan, jauh dari jalur
	Rm.put("A01", "crate_m", Vector3(-32.6, 0, 17.0), 8)
	Rm.put("A01", "crate_s", Vector3(-31.1, 0, 17.4), -12)
	Rm.put("A01", "crate_s", Vector3(-32.4, 1.0, 17.1), 25)
	Rm.put("A01", "barrel", Vector3(-29.9, 0, 17.4))
	Rm.put("A01", "barrel", Vector3(-29.2, 0, 17.55))
	Rm.put("A01", "fire_ext", Vector3(-24.1, 0.7, 16.5), -90)
	Rm.put("A01", "shards", Vector3(-33.0, 0, 9.0), 20)
	# tanda
	Kit.sign_plate(n, "A01  DOK TRANSFER", Vector3(-29.0, 2.55, 6.04), 0, 2.2, 0.4, Color(0.9, 0.95, 1), "black", 0.005)
	Kit.sign_plate(n, "SEGEL LUAR:\nJANGAN DIBUKA", Vector3(-33.95, 2.2, 8.6), 90, 1.3, 0.42, Color(1, 0.35, 0.25), "black", 0.0032)
	Kit.sign_plate(n, "KE KONTROL  ▸", Vector3(-24.06, 2.9, 14.6), -90, 1.4, 0.3, Color(0.7, 0.9, 1), "black", 0.0035)
	# jejak kaki basah dari sisi transfer
	for i in 7:
		Kit.decal(n, Vector3(-32.0 + i * 1.1, 0, 12.0 + (0.25 if i % 2 == 0 else -0.25)), Vector3.UP, Vector2(0.45, 0.7), "stain", i * 17.0, Color(0.35, 0.5, 0.6, 0.8))
	Dress.puddle(n, Vector3(-32.6, 0, 12.0), 2.6)
	# cahaya
	Rm.lamp("A01", -30.0, 9.0)
	Rm.lamp("A01", -30.0, 15.0)
	Rm.lamp("A01", -27.0, 9.0)
	Rm.lamp("A01", -27.0, 15.0)
	Rm.cage("A01", Vector3(-33.95, 2.6, 9.6), 90, true)
	Rm.cage("A01", Vector3(-33.95, 2.6, 14.4), 90, true)
	Dress.pipes_ceiling(n, "A01", true)
	# titik mulai (sisi kering, menghadap pos jaga ke timur)
	Rm.mark("Marker_TitikMulai", Vector3(-27.0, 0.0, 12.0), -90)


# ---------------------------------------------------------------- A02 pos jaga
static func _a02() -> void:
	var n := Rm.enter("A02")
	Rm.put("A02", "desk_guard", Vector3(-20.6, 0, 12.0), -90)
	var ch := Rm.put("A02", "chair", Vector3(-19.4, 0.22, 11.2), 70, Vector3(0, 0, 78))
	Rm.put("A02", "chair", Vector3(-18.6, 0, 13.4), 200)
	Rm.put("A02", "locker_row", Vector3(-21.6, 0, 8.28), 0)
	Rm.put("A02", "locker_row", Vector3(-20.0, 0, 8.28), 0)
	Rm.put("A02", "diving_suit", Vector3(-18.4, 0, 8.7), 0)
	Rm.put("A02", "radio_charger", Vector3(-17.43, 1.3, 9.6), -90)
	# denah evakuasi di dinding selatan
	var g := Kit.node3d(n, "DenahEvakuasi", Vector3(-21.2, 1.75, 15.96), Vector3(0, 180, 0))
	Kit.box(g, "Moldura", Vector3.ZERO, Vector3(2.1, 1.4, 0.05), Kit.mat("black"))
	Kit.box(g, "Papan", Vector3(0, 0, 0.03), Vector3(1.96, 1.26, 0.015), Kit.mat("paper"))
	for r in [[-0.5, 0.2, 0.55, 0.34], [0.35, 0.2, 0.7, 0.34], [-0.05, -0.2, 1.7, 0.1], [0.55, -0.35, 0.5, 0.32]]:
		Kit.box(g, "Ruang", Vector3(r[0], r[1], 0.045), Vector3(r[2], r[3], 0.01), Kit.mat("metal_light"))
	for i in 5:
		Kit.box(g, "Rute", Vector3(-0.75 + i * 0.32, -0.2, 0.055), Vector3(0.22, 0.03, 0.01), Kit.mat("lamp_red"))
	Kit.box(g, "AndaDiSini", Vector3(-0.75, -0.2, 0.06), Vector3(0.07, 0.07, 0.01), Kit.mat("led_r"))
	Kit.label(g, "DENAH EVAKUASI", Vector3(0, 0.55, 0.06), 0, 0.0034, Color(0.1, 0.1, 0.1), 56)
	Kit.label(g, "ANDA DI SINI", Vector3(-0.7, -0.33, 0.06), 0, 0.002, Color(0.7, 0.05, 0.05), 40)
	# peta kertas yang diambil (interaksi di level.gd); di kanan baju selam agar terlihat
	var pt := Kit.node3d(n, "PetaKertas", Vector3(-17.76, 1.55, 8.024))
	Kit.kond(pt, [Rm.K_KEDATANGAN, Rm.K_SERANGAN, Rm.K_DAYA, Rm.K_ARSIP, Rm.K_INSPEKSI])
	Kit.item(pt, "peta")
	# bubble di balik jendela utara
	Dress.bubbles(n, Vector3(-20.4, 0.4, 6.6), 6)
	# jejak air dari arah koridor
	for i in 6:
		Kit.decal(n, Vector3(-17.8 - i * 0.55, 0, 14.5 - i * 0.55), Vector3.UP, Vector2(0.5, 0.75), "stain", 40.0 + i * 9, Color(0.35, 0.5, 0.6, 0.8))
	Dress.puddle(n, Vector3(-18.6, 0, 14.6), 1.5)
	Rm.lamp("A02", -20.4, 10.0)
	Rm.lamp("A02", -20.4, 14.0)
	Dress.pipes_ceiling(n, "A02", true)
	Kit.sign_plate(n, "POS JAGA\nPERIKSA KARTU", Vector3(-22.9, 2.5, 8.04), 0, 1.4, 0.4, Color(0.9, 0.95, 1), "black", 0.0035)


# ---------------------------------------------------------------- koridor
static func _corridors() -> void:
	Dress.corridor("A03a", true)
	Dress.corridor("A03r", true)
	Dress.corridor("A05a", true)
	Dress.corridor("A05b", false)
	var n := Rm.enter("A03a")
	Kit.sign_plate(n, "SIMPANG 12 m  ▸", Vector3(-12.8, 2.4, 13.54), 0, 1.5, 0.3, Color(1.0, 0.75, 0.3), "black", 0.0035)
	Rm.put("A03a", "med_box", Vector3(-14.0, 1.4, 16.48), 180)
	Rm.put("A03a", "fire_ext", Vector3(-11.0, 0.7, 16.5), 180)
	var r := Rm.enter("A03r")
	Kit.sign_plate(r, "KE DOK  ◂", Vector3(-26.4, 2.4, 18.64), 0, 1.4, 0.3, Color(0.7, 0.9, 1), "black", 0.0035)
	Kit.sign_plate(r, "JALUR PULANG: SEGEL LUAR RUSAK", Vector3(-17.0, 2.5, 18.64), 0, 2.6, 0.3, Color(1.0, 0.4, 0.3), "black", 0.0035)
	Rm.put("A03r", "crate_s", Vector3(-28.35, 0, 21.0), 20)
	Rm.put("A03r", "barrel", Vector3(-28.2, 0, 19.2))
	Rm.put("A03r", "cart", Vector3(-11.6, 0, 21.15), 0)
	Rm.put("A03r", "fire_ext", Vector3(-20.0, 0.7, 18.9), 0)
	var s := Rm.enter("A05a")
	Kit.sign_plate(s, "TANGGA AB  ▸", Vector3(21.0, 2.4, 7.04), 180, 1.5, 0.3, Color(0.7, 0.9, 1), "black", 0.0035)
	Kit.sign_plate(s, "BENGKEL ▼ B", Vector3(21.0, 2.0, 7.04), 180, 1.5, 0.3, Color(1.0, 0.75, 0.3), "black", 0.0035)
	Rm.put("A05a", "fire_ext", Vector3(10.5, 0.7, 3.98), 0)
	Rm.put("A05a", "crate_s", Vector3(18.0, 0, 6.4), 12)
	var b := Rm.enter("A05b")
	Kit.sign_plate(b, "TANGGA AB ▸", Vector3(24.0, 2.4, 7.64), 0, 1.5, 0.3, Color(0.7, 0.9, 1), "black", 0.0035)


# ---------------------------------------------------------------- A03 simpang
static func _a03() -> void:
	var n := Rm.enter("A03")
	# pilar besar yang menghalangi pandangan ke ceruk
	Kit.box(n, "Pilar", Vector3(-4.4, 2.1, 17.0), Vector3(1.4, 4.2, 1.4), Kit.mat("concrete"), true)
	for y in [0.5, 2.1, 3.7]:
		Kit.box(n, "CincinPilar", Vector3(-4.4, y, 17.0), Vector3(1.55, 0.14, 1.55), Kit.mat("wall_dark"))
	Kit.box(n, "FaixaPilar", Vector3(-4.4, 1.0, 16.28), Vector3(1.4, 0.5, 0.02), Kit.mat("hazard"))
	Kit.decal(n, Vector3(-4.4, 1.6, 16.29), Vector3(0, 0, -1), Vector2(1.2, 1.8), "streak", 0.0, Color(1, 1, 1, 0.9))
	# sekat geser: rel di plafon dan daun yang diretraksi
	Kit.box(n, "RelSekat", Vector3(-6.8, 3.9, 15.0), Vector3(0.12, 0.14, 5.0), Kit.mat("metal"))
	Kit.item(n, "daun_sekat", "utuh", Vector3(-8.1, 1.4, 17.7), Vector3(0, 90, 0), {}, Vector3(0.8, 1.037, 1.0))
	# detail simpang
	Rm.put("A03", "crate_m", Vector3(-1.6, 0, 20.8), 12)
	Rm.put("A03", "crate_s", Vector3(-1.2, 0, 19.7), -22)
	Rm.put("A03", "cabinet_power", Vector3(-6.5, 0, 12.28), 0)
	Rm.put("A03", "locker_row", Vector3(-3.4, 0, 12.28), 0)
	Rm.put("A03", "debris_pile", Vector3(-6.9, 0, 21.2), 30)
	Rm.put("A03", "shards", Vector3(-4.5, 0, 13.6), 0)
	Rm.put("A03", "fire_ext", Vector3(-0.5, 0.7, 14.0), -90)
	Rm.floor_patch("A03", -3.0, 15.4, -0.5, 19.6, "hazard", 0.014)
	# jejak gelap dari ceruk menuju kontrol
	for i in 6:
		Kit.decal(n, Vector3(-1.0 - i * 0.55, 0, 17.4 - i * 0.9), Vector3.UP, Vector2(0.8, 1.2), "stain", 15.0 * i, Color(0.55, 0.45, 0.4, 0.75))
	Dress.puddle(n, Vector3(-4.3, 0, 14.0), 2.0)
	Kit.sign_plate(n, "SIMPANG A03", Vector3(-4.4, 3.3, 12.04), 0, 1.6, 0.34, Color(0.9, 0.95, 1), "black", 0.0035)
	Kit.sign_plate(n, "KONTROL ▲", Vector3(-4.3, 3.05, 12.04), 0, 1.2, 0.26, Color(0.7, 0.9, 1), "black", 0.003)
	Rm.lamp("A03", -5.5, 14.0)
	Rm.lamp("A03", -2.0, 14.0)
	Rm.lamp("A03", -5.5, 20.0)
	Rm.cage("A03", Vector3(-0.45, 2.7, 17.5), -90, true)
	Dress.pipes_ceiling(n, "A03", true)
	Rm.mark("Marker_SimpangSerangan", Vector3(-6.2, 0, 15.0), -90)
	Rm.mark("Marker_Monster_Biasa", Vector3(1.7, 0, 17.5), 90)
	# ceruk servis
	var s := Rm.enter("A03s")
	Rm.put("A03s", "cabinet_power", Vector3(2.93, 0, 17.5), -90)
	Rm.put("A03s", "crate_s", Vector3(0.95, 0, 18.35), 20)
	Rm.put("A03s", "fire_ext", Vector3(1.3, 0.7, 16.02), 0)
	Rm.cage("A03s", Vector3(0.25, 2.5, 17.5), 90, false)
	Kit.decal(s, Vector3(1.7, 0.01, 17.5), Vector3.UP, Vector2(2.4, 2.4), "stain", 0.0, Color(0.5, 0.4, 0.35, 0.8))


# ---------------------------------------------------------------- A04 ruang kontrol
static func _a04() -> void:
	var n := Rm.enter("A04")
	var cx := -2.2
	var segs := [[0.0, 3.6, 0.0], [-1.85, 3.95, 28.0], [1.85, 3.95, -28.0], [-3.4, 4.8, 56.0], [3.4, 4.8, -56.0]]
	for sg in segs:
		Rm.put("A04", "console_seg", Vector3(cx + sg[0], 0, sg[1]), sg[2])
	Rm.put("A04", "chair", Vector3(cx, 0, 5.5), 180)
	Rm.put("A04", "chair", Vector3(cx - 1.7, 0, 5.8), 160)
	Rm.put("A04", "chair", Vector3(cx + 1.6, 0, 6.2), 215)
	# rak peralatan di dinding barat
	Rm.put("A04", "rack_equip", Vector3(-7.6, 0, 3.4), 90)
	Rm.put("A04", "rack_equip", Vector3(-7.6, 0, 4.4), 90)
	Rm.put("A04", "rack_equip", Vector3(-7.6, 0, 9.2), 90)
	Rm.put("A04", "cabinet_power", Vector3(-7.95, 0, 6.8), 90)
	# panel skema fisik tiga dek di dinding timur
	Dress.schema_panel(n, Vector3(3.72, 1.95, 8.9), -90)
	Rm.put("A04", "locker_row", Vector3(-3.0, 0, 11.14), 180)
	Rm.put("A04", "fire_ext", Vector3(3.7, 0.7, 2.6), -90)
	Rm.put("A04", "chair", Vector3(1.5, 0, 9.4), 120)
	Kit.sign_plate(n, "A04  KONTROL", Vector3(-5.6, 3.3, 11.04), 180, 1.8, 0.36, Color(0.9, 0.95, 1), "black", 0.0035)
	Kit.sign_plate(n, "BENGKEL ▼ B  ▸", Vector3(3.74, 3.0, 5.5), -90, 1.6, 0.3, Color(1.0, 0.75, 0.3), "black", 0.0035)
	Kit.sign_plate(n, "TANGGA AB  ▸", Vector3(3.74, 2.7, 5.5), -90, 1.6, 0.3, Color(0.7, 0.9, 1), "black", 0.0035)
	# cahaya: tenang, dominan layar
	Rm.lamp("A04", -5.5, 7.5)
	Rm.lamp("A04", 1.2, 7.5)
	Rm.lamp("A04", -2.2, 9.7, 0)
	Rm.lamp("A04", -5.5, 3.0, 0)
	Rm.lamp("A04", 1.2, 3.0, 0)
	Kit.omni(n, Vector3(cx, 1.6, 3.4), Color(0.3, 0.6, 1.0), 1.0, 7.0)
	Kit.omni(n, Vector3(3.2, 2.0, 8.9), Color(0.3, 0.9, 0.6), 0.7, 5.0)
	Dress.pipes_ceiling(n, "A04", true)
	Dress.bubbles(n, Vector3(-2.2, 0.0, 0.5), 12)
	Dress.floor_cables(n, [Vector3(-7.0, 0, 3.6), Vector3(-4.0, 0, 3.0), Vector3(cx, 0, 3.3)])
	Rm.mark("Marker_PanelKontrol", Vector3(3.2, 0, 8.9), -90)
