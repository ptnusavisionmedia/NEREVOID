extends RefCounted
## Dek A (Y = 0) V2.2: transfer, dok, pos jaga, leher A03r, simpang, kontrol, lorong timur, ceruk, belokan AB.
## Sumber koordinat: vault NV2 M01 (rentang X/Z, bukaan, posisi berdiri). Penanda dan mekanisme mengikuti
## KONTRAK §3-§4 (docs/nv2/KONTRAK.md). Seluruh angka dalam meter, +X timur, -Z utara.

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Rm = preload("res://tools/nadir_v2/rooms.gd")
const Dress = preload("res://tools/nadir_v2/dress.gd")
const Props = preload("res://tools/nadir_v2/props.gd")
const Paths = preload("res://tools/nadir_v2/paths.gd")

const ST := {"wall": "wall_a", "floor": "floor_a", "stripe": "stripe_a"}

## pusat dan jari-jari cincin dok (R = garis tengah, r = penampang)
const RING_C := Vector3(-33.85, 1.45, 12.0)
const RING_R := 1.3
const RING_r := 0.14

## manifes mekanisme (diisi saat dress, ditulis oleh nv2_manifest)
static var MECHS: Array = []


# ---------------------------------------------------------------- definisi ruang dan bukaan
static func define() -> void:
	MECHS.clear()
	Rm.room("A00", "TRANSFER", -40.6, 8, 6, 8, 0, 3.4, ST)
	Rm.room("A01", "DOK", -34, 6, 10, 12, 0, 3.4, ST)
	Rm.room("A02", "POS JAGA", -23.4, 8, 6, 8, 0, 3.4, ST)
	Rm.room("A03a", "PENDEKATAN", -16.8, 13.5, 7.8, 3, 0, 3.2, ST)
	Rm.room("A03", "SIMPANG", -8.4, 12, 8, 10, 0, 4.2, ST)
	Rm.room("A03s", "CERUK SERVIS", 0.2, 16, 3, 3, 0, 3.2, ST)
	Rm.room("A03r", "LORONG DOK", -29, 18.6, 20, 3, 0, 3.2, ST)
	# leher baru A03r -> pos: dua dinding + 1,4 m ruang = 2,6 m (Z 16..18,6), lebar bersih 2,0
	Rm.room("A03n", "LEHER A03R", -21.6, 16.6, 2.0, 1.4, 0, 3.2, ST)
	Rm.room("A04", "KONTROL", -8.2, 1.4, 12, 10, 0, 4.0, ST)
	Rm.room("A05a", "KORIDOR TIMUR", 4.4, 4, 20, 3, 0, 3.2, ST)
	Rm.room("A05", "CERUK PANTAU", 12, 7.6, 4, 3, 0, 3.2, ST)
	Rm.room("A05b", "KORIDOR AB", 22.4, 7.6, 3, 9, 0, 3.2, ST)
	# bukaan bersama (satu bingkai per bukaan, dinding dipotong lewat daftar ini)
	Rm.link("A01", "A00", 12.0, 1.4, 1.0, 0.95, "window")          # visor inspeksi; bidang kedap tetap solid
	Rm.link("A01", "A02", 12.0, 2.0)
	Rm.link("A02", "A03a", 14.75, 1.8)
	Rm.link("A02", "A03n", -20.6, 2.0, 2.6, NAN, "arch")
	Rm.link("A03n", "A03r", -20.6, 2.0, 2.6, NAN, "arch")
	Rm.link("A03a", "A03", 15.0, 2.0, 2.7, NAN, "hatch")           # MECH_SEKAT_A03A
	Rm.link("A03r", "A03", 20.1, 2.0)
	Rm.link("A03", "A03s", 17.5, 2.2, 2.7, NAN, "arch")
	Rm.link("A03", "A04", -4.5, 2.0, 2.7, NAN, "hatch")            # MECH_SEKAT_KONTROL
	Rm.link("A04", "A05a", 5.5, 2.0, 2.7, NAN, "hatch")            # MECH_PINTU_A04_TIMUR
	Rm.link("A05a", "A05", 14.0, 2.0, 2.6, NAN, "arch")
	Rm.link("A05a", "A05b", 23.4, 1.8, 2.6, NAN, "arch")
	# jendela ke laut
	Rm.window("A02", "N", -20.4, 2.6, 1.1, 1.3)
	Rm.window("A04", "N", -2.2, 9.0, 0.9, 2.5)
	Rm.window("A03r", "S", -24.0, 2.4, 1.0, 1.3)
	Rm.window("A03r", "S", -14.0, 2.4, 1.0, 1.3)
	Rm.window("A05a", "N", 8.0, 2.4, 1.0, 1.3)
	Rm.window("A05a", "N", 15.0, 2.4, 1.0, 1.3)
	Rm.window("A05", "E", 9.7, 0.8, 1.3, 0.5)


static func dress() -> void:
	_a00()
	_a01()
	_a02()
	_corridors()
	_leher()
	_a03()
	_a03r_k2()
	_a04()
	_a05()
	_markers()
	_trim_lights()


# ---------------------------------------------------------------- pembantu umum
## panel tombol dinding: pangkal pelat menempel pada muka dinding di titik `pos`, depan = +Z lokal (yaw)
static func _wall_btn(parent: Node3D, nm: String, pos: Vector3, yaw: float, cap_mat := "led_g") -> Node3D:
	var g := Kit.node3d(parent, nm, pos, Vector3(0, yaw, 0))
	Kit.box(g, "Pelat", Vector3(0, 0, 0.03), Vector3(0.34, 0.46, 0.06), Kit.mat("metal_dark"))
	Kit.box(g, "Bingkai", Vector3(0, 0, 0.065), Vector3(0.28, 0.4, 0.012), Kit.mat("black"))
	Kit.cyl(g, "Tombol", Vector3(0, 0.02, 0.09), 0.07, 0.05, Kit.mat("yellow"), false, Vector3(90, 0, 0), 14)
	Kit.box(g, "Lampu", Vector3(0, 0.15, 0.078), Vector3(0.07, 0.05, 0.012), Kit.mat(cap_mat))
	Kit.box(g, "Stiker", Vector3(0, -0.14, 0.078), Vector3(0.22, 0.07, 0.006), Kit.mat("paper"))
	return g


## dudukan pendek berdiri bebas dengan tombol di muka +Z lokal
static func _ped_btn(parent: Node3D, nm: String, pos: Vector3, yaw: float) -> Node3D:
	var g := Kit.node3d(parent, nm, pos, Vector3(0, yaw, 0))
	Kit.begin_body(g, "Col")
	Kit.box(g, "Badan", Vector3(0, 0.6, 0), Vector3(0.4, 1.2, 0.4), Kit.mat("metal_dark"), true)
	Kit.end_body()
	Kit.box(g, "Tutup", Vector3(0, 1.22, 0), Vector3(0.46, 0.04, 0.46), Kit.mat("metal"))
	var b := _wall_btn(g, "Panel", Vector3(0, 1.0, 0.2), 0.0)
	Kit.box(g, "Alas", Vector3(0, 0.03, 0), Vector3(0.5, 0.06, 0.5), Kit.mat("black"))
	return b


static func _plate(parent: Node3D, text: String, pos: Vector3, yaw: float, w := 1.4, h := 0.3, col := Color(0.7, 0.9, 1.0), px := 0.0035) -> void:
	Kit.sign_plate(parent, text, pos, yaw, w, h, col, "black", px)


## kisi bergaris: rel dan batang (visual saja). Bidang di X = x, membentang Z z0..z1 (lokal bila `lokal`: sumbu X lokal z0..z1).
static func _grille_visual(parent: Node3D, x: float, z0: float, z1: float, nm: String, lokal := false) -> void:
	var ln: float = z1 - z0
	var zc: float = (z0 + z1) / 2.0
	var size_rail := Vector3(0.06, 0.06, ln) if not lokal else Vector3(ln, 0.06, 0.06)
	for y in [0.12, 1.35, 2.58]:
		var p := Vector3(x + 0.0, y, zc) if not lokal else Vector3(zc, y, 0.0)
		Kit.box(parent, nm + "Rel", p, size_rail, Kit.mat("metal_dark"))
	var nb := int(round(ln / 0.12))
	for i in range(1, nb):
		var t: float = z0 + ln * float(i) / nb
		var pb := Vector3(x, 1.35, t) if not lokal else Vector3(t, 1.35, 0.0)
		Kit.box(parent, nm + "Batang", pb, Vector3(0.03, 2.5, 0.03), Kit.mat("black"))


## partisi pelindung (tempat sembunyi makhluk): panel penyekat berbingkai + dudukan pipa vertikal, tebal 0,12 m
static func _partition(n: Node3D, x: float, z0: float, z1: float, hgt := 1.9) -> void:
	var zc: float = (z0 + z1) / 2.0
	Kit.begin_body(n, "ColPartisi")
	Kit.box(n, "PartisiPelat", Vector3(x, hgt / 2.0, zc), Vector3(0.12, hgt, z1 - z0), Kit.mat("wall_a"), true)
	Kit.end_body()
	Kit.box(n, "PartisiRangka", Vector3(x, 0.05, zc), Vector3(0.3, 0.1, z1 - z0 + 0.1), Kit.mat("metal_dark"))
	Kit.box(n, "PartisiBalok", Vector3(x, hgt + 0.04, zc), Vector3(0.2, 0.08, z1 - z0), Kit.mat("metal_light"))
	Kit.box(n, "PartisiStripe", Vector3(x, 1.0, zc), Vector3(0.14, 0.1, z1 - z0 - 0.1), Kit.mat("stripe_a"))
	# dudukan pipa: pipa tegak menyambung lantai ke balok atas pada ujung terjauh dari dinding utara/selatan
	var zp: float = z0 + 0.1 if zc < 5.5 else z1 - 0.1
	Kit.pipe(n, "PartisiPipa", Vector3(x + 0.12, 0.1, zp), Vector3(x + 0.12, hgt, zp), 0.06, Kit.mat("metal_light"), false, false)
	Kit.cyl(n, "PartisiPipaKlem", Vector3(x + 0.12, hgt * 0.5, zp), 0.09, 0.08, Kit.mat("yellow"), false, Vector3.ZERO, 14)


# ---------------------------------------------------------------- mekanisme: daun geser
## Membangun MECH_<id> dengan dua S_ (pose daun). poses = {keadaan: pusat Vector3}; ukuran = ukuran daun.
## Setiap S_ memuat visual + StaticBody3D sendiri; keadaan non-default disembunyikan dan kolisinya dimatikan
## (runtime menukar). Sweep = Area3D volume sapuan (lapisan player 8 + makhluk 4).
static func _leaf_mech(n: Node3D, id: String, room: String, poses: Dictionary, default: String, size: Vector3, sweep_c: Vector3, sweep_s: Vector3, keterangan: String, stat_mat := {}, bake := "") -> Node3D:
	var m := Kit.node3d(n, "MECH_" + id)
	var keys: Array = poses.keys()
	var st_arr: Array[String] = []
	for k in keys:
		st_arr.append(String(k))
	m.set_meta("states", st_arr)
	m.set_meta("default", default)
	m.set_meta("room", room)
	m.set_meta("keterangan", keterangan)
	if bake != "":
		m.set_meta("bake", bake)
	for k in keys:
		var s := Kit.node3d(m, "S_" + String(k))
		var c: Vector3 = poses[k]
		var b := Kit.begin_body(s, "Col")
		Kit.box(s, "Daun", c, size, Kit.mat("metal_dark"), true)
		Kit.end_body()
		var thin_x: bool = size.x < size.z
		var ov: Vector3 = size + (Vector3(0.012, -0.3, -0.3) if thin_x else Vector3(-0.3, -0.3, 0.012))
		Kit.box(s, "Reforco", c, ov, Kit.mat("metal_light"))
		var fz: Vector3 = Vector3(ov.x + 0.010, 0.3, ov.z) if thin_x else Vector3(ov.x, 0.3, ov.z + 0.010)
		Kit.box(s, "FaixaBahaya", c + Vector3(0, -size.y * 0.5 + 0.35, 0), fz, Kit.mat("hazard"))
		# troli penggantung dan rel penopang
		for sg in [-1.0, 1.0]:
			var off := Vector3(0, 0, 0)
			if size.x > size.z:
				off.x = sg * (size.x * 0.5 - 0.25)
			else:
				off.z = sg * (size.z * 0.5 - 0.25)
			Kit.box(s, "Troli", c + off + Vector3(0, size.y * 0.5 + 0.14, 0), Vector3(0.16 if size.x < size.z else 0.22, 0.28, 0.22 if size.x < size.z else 0.16), Kit.mat("yellow"))
		# lampu status per keadaan
		var lm: String = String(stat_mat.get(String(k), "led_g"))
		var lp := c + Vector3(0, 0.2, 0)
		if size.x > size.z:
			Kit.box(s, "Status", lp + Vector3(0, 0, size.z * 0.5 + 0.006) + Vector3(size.x * 0.5 - 0.3, 0, 0), Vector3(0.1, 0.1, 0.012), Kit.mat(lm))
		else:
			Kit.box(s, "Status", lp + Vector3(size.x * 0.5 + 0.006, 0, size.z * 0.5 - 0.3), Vector3(0.012, 0.1, 0.1), Kit.mat(lm))
		if String(k) != default:
			s.visible = false
			b.collision_layer = 0
	# volume sapuan
	var a := Area3D.new()
	a.name = "Sweep"
	a.collision_layer = 0
	a.collision_mask = 12
	a.monitorable = false
	m.add_child(a, true)
	a.owner = Kit.OWN
	var cs := CollisionShape3D.new()
	cs.name = "Bentuk"
	var bx := BoxShape3D.new()
	bx.size = sweep_s
	cs.shape = bx
	cs.position = sweep_c
	a.add_child(cs, true)
	cs.owner = Kit.OWN
	var states_arr: Array = []
	for k in keys:
		states_arr.append(String(k))
	MECHS.append({"id": id, "jenis": "daun_geser", "room": room, "states": states_arr, "default": default, "node": "MECH_" + id, "keterangan": keterangan, "sweep": [sweep_c.x, sweep_c.y, sweep_c.z, sweep_s.x, sweep_s.y, sweep_s.z]})
	return m


# ---------------------------------------------------------------- penanda
static func _mk(nm: String, pos: Vector3, room: String, stand: Vector3, look: Vector3, radius := 1.6, extra := {}) -> void:
	var meta := {"room": room, "stand": stand, "look": look, "radius": radius}
	meta.merge(extra, true)
	Rm.nv2_marker(nm, pos, meta)


static func _cp(nm: String, pos: Vector3, yaw: float, room: String) -> void:
	Rm.nv2_marker(nm, pos, {"room": room, "yaw": yaw, "tipe": "cp"})


static func _sp(id: String, pos: Vector3, room: String, patrol: Array, escape: Vector3, jenis: String, yaw := 0.0) -> void:
	Rm.nv2_marker("SP_" + id, pos, {"room": room, "patrol": patrol, "escape": escape, "jenis": jenis, "yaw": yaw})


static func _markers() -> void:
	# --- tempat pulih
	_cp("CP0", Vector3(-27, 0, 12), -90.0, "A01")
	_cp("CP1", Vector3(1, 0, 5.5), -90.0, "A04")
	# --- titik semantik interaksi_nv2.json (dek A)
	_mk("I_A02_POS", Vector3(-23.7, 1.3, 12.0), "A02", Vector3(-25.2, 0, 12.0), Vector3(-23.0, 1.4, 12.0), 2.0)
	_mk("I_A03_PILAR", Vector3(-4.2, 1.2, 17.5), "A03", Vector3(-6.2, 0, 15.0), Vector3(-4.2, 0.3, 15.9), 2.5)
	_mk("I_A04_KONTROL", Vector3(-2.2, 1.1, 6.7), "A04", Vector3(-2.2, 0, 7.9), Vector3(-2.2, 1.15, 6.7), 1.6)
	_mk("I_A04_KONTROL_ALT", Vector3(3.6, 1.15, 7.4), "A04", Vector3(2.3, 0, 7.4), Vector3(3.6, 1.15, 7.4), 1.6)
	# --- titik berdiri / penting
	_mk("ST_A01_VISOR_KEMBALI", Vector3(-32.5, 0, 12.0), "A01", Vector3(-32.5, 0, 12.0), Vector3(-34.3, 1.45, 12.0), 1.0)
	_mk("I_A02_BALAS", Vector3(-17.6, 1.2, 11.5), "A02", Vector3(-18.8, 0, 11.5), Vector3(-17.6, 1.2, 11.5), 1.3)
	_mk("I_A02_SURAT", Vector3(-20.0, 0.99, 9.55), "A02", Vector3(-20.0, 0, 11.0), Vector3(-20.0, 0.99, 9.55), 1.5)
	_mk("I_A03_SEKAT_JAUH", Vector3(-17.6, 1.15, 13.1), "A02", Vector3(-18.8, 0, 13.1), Vector3(-17.6, 1.15, 13.1), 1.3)
	_mk("I_A03_SEKAT", Vector3(-10.1, 1.15, 13.65), "A03a", Vector3(-10.1, 0, 14.9), Vector3(-10.1, 1.15, 13.56), 1.3)
	_mk("I_A03_SEKAT_ALT", Vector3(-7.35, 1.15, 13.85), "A03", Vector3(-7.35, 0, 15.1), Vector3(-7.35, 1.15, 13.85), 1.3)
	_mk("I_A04_SEKAT", Vector3(-6.85, 1.15, 11.35), "A04", Vector3(-6.85, 0, 10.2), Vector3(-6.85, 1.15, 11.35), 1.3)
	_mk("I_A04_SEKAT_ALT", Vector3(-6.0, 1.15, 12.06), "A03", Vector3(-6.0, 0, 13.3), Vector3(-6.0, 1.15, 12.06), 1.3)
	_mk("I_A03_KEMBALI", Vector3(-9.8, 0, 15.0), "A03a", Vector3(-9.8, 0, 15.0), Vector3(-6.2, 1.2, 15.0), 1.6, {"nilai": "zona SIMPANG_DITINGGALKAN sisi A03a"})
	_mk("I_A03_KEMBALI_ALT", Vector3(-9.8, 0, 20.1), "A03r", Vector3(-9.8, 0, 20.1), Vector3(-6.2, 1.2, 20.1), 1.6, {"nilai": "zona SIMPANG_DITINGGALKAN sisi A03r"})
	_mk("I_A05A_AMBANG", Vector3(16.2, 0, 5.5), "A05a", Vector3(16.2, 0, 5.5), Vector3(14.0, 1.4, 7.3), 1.5, {"nilai": "ujung timur akses ceruk A05 (CERUK_DILEWATI)"})
	_mk("ST_A05A_MASUK", Vector3(5.0, 0, 5.5), "A05a", Vector3(5.0, 0, 5.5), Vector3(20.0, 1.4, 5.5), 1.5, {"nilai": "sisi timur ambang A04 (LORONG_DIMASUKI)"})
	_mk("ST_A03_TRIGGER_SIMPANG", Vector3(-6.2, 0, 15.0), "A03", Vector3(-6.2, 0, 15.0), Vector3(-4.2, 0.3, 15.9), 2.0)
	_mk("ST_A03_TRIGGER_A03R", Vector3(-7.0, 0, 20.1), "A03", Vector3(-7.0, 0, 20.1), Vector3(-4.2, 0.5, 18.3), 1.8)
	_mk("ST_A03_TRIGGER_KONTROL", Vector3(-4.5, 0, 12.8), "A03", Vector3(-4.5, 0, 12.8), Vector3(-4.5, 1.2, 11.0), 1.8)
	_mk("ST_K2_A03R", Vector3(-28.5, 1.4, 20.1), "A03r", Vector3(-18.1, 0, 20.1), Vector3(-18.1, 1.15, 18.63), 1.5, {"tombol": Vector3(-18.1, 1.15, 18.63), "investigasi": Vector3(-26.6, 0, 20.1)})
	_mk("I_A03_UJI", Vector3(-18.1, 1.15, 18.63), "A03r", Vector3(-18.1, 0, 20.1), Vector3(-18.1, 1.15, 18.63), 1.4)
	_mk("ST_A03R_INVESTIGASI", Vector3(-26.6, 0, 20.1), "A03r", Vector3(-26.6, 0, 20.1), Vector3(-27.75, 1.4, 20.1), 1.2)
	_mk("I_A04_PERBAN", Vector3(2.0, 1.4, 11.3), "A04", Vector3(2.0, 0, 10.2), Vector3(2.0, 1.4, 11.3), 1.3)
	_mk("ST_A05_CERUK", Vector3(14.0, 0, 9.4), "A05", Vector3(14.0, 0, 9.4), Vector3(14.0, 1.4, 7.6), 1.5)
	_mk("ST_AB_PINTU_BARAT", Vector3(25.7, 0, 11.0), "A05b", Vector3(24.4, 0, 11.0), Vector3(26.0, 1.4, 11.0), 1.5)
	# --- slot kemunculan sektor A (spawn_nv2.json)
	_sp("A03-01", Vector3(1.7, 0, 17.5), "A03s", [Vector3(1.7, 0, 17.5), Vector3(-1.8, 0, 17.5), Vector3(-4.2, 0, 15.3), Vector3(-7.2, 0, 20.1), Vector3(-15.0, 0, 20.1)], Vector3(2.2, 0, 17.5), "Perayap", 90.0)
	_sp("A03-02", Vector3(-28.4, 0, 19.2), "A03r", [Vector3(-28.4, 0, 19.2), Vector3(-26.8, 0, 19.9), Vector3(-22.0, 0, 20.1), Vector3(-10.5, 0, 20.1)], Vector3(-28.4, 0, 19.05), "Perayap", -90.0)
	_sp("A03-03", Vector3(-4.2, 0, 19.3), "A03", [Vector3(-4.2, 0, 19.3), Vector3(-3.0, 0, 20.8), Vector3(-2.6, 0, 19.2)], Vector3(1.7, 0, 17.5), "Perayap", 0.0)
	_sp("A05a-01", Vector3(23.9, 0, 4.7), "A05a", [Vector3(23.9, 0, 4.7), Vector3(15.0, 0, 5.6), Vector3(23.4, 0, 6.9), Vector3(23.9, 0, 9.5)], Vector3(23.9, 0, 4.5), "Perayap", 90.0)
	_sp("A05a-02", Vector3(7.9, 0, 6.6), "A05a", [Vector3(7.9, 0, 6.6), Vector3(8.0, 0, 5.4), Vector3(14.0, 0, 5.4)], Vector3(11.0, 0, 6.5), "Perayap", 90.0)
	_sp("A05a-03", Vector3(23.9, 0, 15.3), "A05b", [Vector3(23.9, 0, 15.3), Vector3(23.9, 0, 13.2), Vector3(23.9, 0, 9.0)], Vector3(23.9, 0, 16.1), "Pendengar", 0.0)
	_sp("A05a-04", Vector3(12.7, 0, 6.5), "A05a", [Vector3(12.7, 0, 6.5), Vector3(12.5, 0, 5.5), Vector3(8.0, 0, 5.5), Vector3(6.0, 0, 5.5)], Vector3(12.7, 0, 6.55), "Perayap", -90.0)
	# marker lama V1 yang masih dipakai
	Rm.mark("Marker_SimpangSerangan", Vector3(-6.2, 0, 15.0), -90)
	Rm.mark("Marker_Monster_Biasa", Vector3(1.7, 0, 17.5), 90)
	Rm.mark("Marker_PanelKontrol", Vector3(2.3, 0, 7.4), -90)
	Rm.mark("Marker_TitikMulai", Vector3(-27.0, 0.0, 12.0), -90)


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
	# dua tanda kedalaman pada daun pintu luar (terlihat melalui visor dari A01)
	for i in 2:
		var lx: float = -0.55 + i * 1.1
		Kit.box(g, "TandaKedalamanPelat%d" % i, Vector3(lx, 2.3, 0.187), Vector3(0.62, 0.3, 0.03), Kit.mat("black"))
		Kit.label(g, "%d m" % (40 + i * 10), Vector3(lx, 2.3, 0.207), 0, 0.0036, Color(1.0, 0.75, 0.3), 56)
	Dress.pipes_ceiling(n, "A00", false)
	Dress.puddle(n, Vector3(-37.6, 0, 12), 3.0)
	# air (kondisi: tergenang mulai Setelah serangan)
	var w := Kit.node3d(n, "Kond_AirTransfer", Vector3(-37.6, 1.2, 12))
	Kit.kond(w, [Rm.K_SERANGAN, Rm.K_DAYA, Rm.K_ARSIP, Rm.K_INSPEKSI])
	Kit.box(w, "Air", Vector3.ZERO, Vector3(5.9, 2.4, 7.9), Kit.mat("water"))
	Kit.box(w, "Permukaan", Vector3(0, 1.1935, 0), Vector3(5.88, 0.02, 7.88), Kit.mat("water_surf"))   # nv2_: puncak 3,5 mm di atas air, tepi 1 cm ke dalam (tidak sebidang)
	# kondisi kering: lantai basah + genangan kecil
	var dry := Kit.node3d(n, "Kond_TransferKering", Vector3(-37.6, 0, 12))
	Kit.kond(dry, [Rm.K_KEDATANGAN])
	Kit.decal(dry, Vector3(0, 0.01, 0), Vector3.UP, Vector2(4.5, 6.0), "stain", 0.0, Color(0.35, 0.5, 0.6, 0.55))


# ---------------------------------------------------------------- A01 dok
## satu klem: pelat + baut + dudukan sebagai satu kelompok. Satu kelompok boleh dimiringkan di sekitar engsel luar.
static func _klem(n: Node3D, k: int, ang: float, tilt: float) -> void:
	var a: float = deg_to_rad(ang)
	var dir := Vector3(0, sin(a), cos(a))
	var hinge: Vector3 = RING_C + dir * (RING_R + 0.55) + Vector3(0.105, 0, 0)    # x = -33.745 -> muka pelat bertemu dinding
	hinge.x = -33.955
	var g := Kit.node3d(n, "Klem_%d" % k, hinge, Vector3(-ang + tilt, 0, 0))
	Kit.box(g, "Pelat", Vector3(0, 0, -0.2), Vector3(0.09, 0.3, 0.4), Kit.mat("metal_dark"))
	Kit.box(g, "DudukanEngsel", Vector3(0, 0, -0.02), Vector3(0.116, 0.2, 0.08), Kit.mat("yellow"))
	for j in 3:
		Kit.cyl(g, "Baut", Vector3(0.065, 0.0, -0.08 - j * 0.12), 0.026, 0.04, Kit.mat("metal"), false, Vector3(0, 0, 90), 8)
	Kit.box(g, "Bingkai", Vector3(0.048, 0, -0.2), Vector3(0.012, 0.34, 0.44), Kit.mat("black"))


static func _a01() -> void:
	var n := Rm.enter("A01")
	# cincin dok pada dinding barat (x = -34); radius garis tengah RING_R, penampang RING_r (tidak menyentuh lantai/plafon)
	var c: Vector3 = RING_C
	Kit.torus(n, "CincinDok", c, RING_R, RING_r, Kit.mat("metal_dark"), Vector3(0, 0, 90))
	Kit.torus(n, "SegelKaret", c + Vector3(0.05, 0, 0), RING_R - 0.2, 0.06, Kit.mat("black"), Vector3(0, 0, 90))
	Kit.torus(n, "CincinLuar", c + Vector3(0.12, 0, 0), RING_R + 0.18, 0.04, Kit.mat("yellow"), Vector3(0, 0, 90))
	var angs: Array[float] = [0.0, 45.0, 135.0, 180.0, 210.0, 330.0]
	for i in angs.size():
		_klem(n, i, angs[i], 14.0 if i == 2 else 0.0)
	# bibir segel yang terlepas: menempel pada muka cincin, tonjol ke dalam ruang
	var la: float = deg_to_rad(250.0)
	var lip_pos: Vector3 = c + Vector3(0.1, sin(la) * (RING_R - 0.1), cos(la) * (RING_R - 0.1))
	Kit.box(n, "BibirSegel", lip_pos, Vector3(0.1, 0.07, 0.5), Kit.mat("black"), false, Vector3(rad_to_deg(atan2(-cos(la), -sin(la))), 0, 0))
	Kit.decal(n, Vector3(-33.97, 0.8, 9.6), Vector3.RIGHT, Vector2(1.6, 2.0), "streak", 0.0, Color(0.6, 0.8, 0.95, 0.9))
	Kit.decal(n, Vector3(-33.97, 0.5, 15.3), Vector3.RIGHT, Vector2(1.6, 1.2), "stain", 30.0, Color(0.4, 0.6, 0.75, 0.9))
	# panel status dekat visor: RADIO, DOK, KAPAL INSPEKSI
	var sp := Kit.node3d(n, "PanelStatusDok", Vector3(-34.0, 1.5, 14.85), Vector3(0, 90, 0))
	Kit.box(sp, "Pelat", Vector3(0, 0, 0.03), Vector3(1.1, 0.9, 0.06), Kit.mat("black"))
	var lamp_names: Array[String] = ["RADIO", "DOK", "KAPAL INSPEKSI"]
	var lamp_mats: Array[String] = ["led_g", "led_g", "black"]
	for i in 3:
		var ly: float = 0.27 - i * 0.27
		Kit.box(sp, "Lampu_" + lamp_names[i].replace(" ", "_"), Vector3(-0.42, ly, 0.065), Vector3(0.1, 0.1, 0.02), Kit.mat(lamp_mats[i]))
		Kit.label(sp, lamp_names[i], Vector3(0.05, ly, 0.068), 0, 0.0028, Color(0.75, 0.9, 1.0), 40)
	var dg := Kit.label(sp, "DOK GAGAL", Vector3(0.05, -0.36, 0.068), 0, 0.0034, Color(1.0, 0.3, 0.2), 48)
	dg.name = "Label_DokGagal"
	dg.visible = false
	# marka lantai
	Rm.floor_patch("A01", -33.5, 8.8, -32.2, 15.2, "hazard", 0.014)
	Rm.floor_strip(n, Vector3(-31.6, 0, 12), Vector3(-24.2, 0, 12), 0.12, "stripe_a")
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
	# tembusan lama A01-A03r ditutup: panel servis seragam pada dinding selatan (dinding tetap solid)
	var ps := Kit.node3d(n, "PanelServisTertutup", Vector3(-26.5, 1.3, 18.0), Vector3(0, 180, 0))
	Kit.box(ps, "Pelat", Vector3(0, 0, 0.025), Vector3(1.9, 2.5, 0.05), Kit.mat("metal_light"))
	for sx in [-0.8, 0.8]:
		for sy in [-1.1, 1.1]:
			Kit.cyl(ps, "Baut", Vector3(sx, sy, 0.06), 0.03, 0.03, Kit.mat("metal"), false, Vector3(90, 0, 0), 8)
	Kit.box(ps, "Stensil", Vector3(0, 0, 0.055), Vector3(1.5, 0.22, 0.008), Kit.mat("black"))
	Kit.label(ps, "SERVIS DITUTUP", Vector3(0, 0, 0.062), 0, 0.0034, Color(1.0, 0.75, 0.3), 48)
	# tanda
	_plate(n, "A01  DOK TRANSFER", Vector3(-29.9, 2.55, 6.04), 0, 2.2, 0.4, Color(0.9, 0.95, 1), 0.005)
	_plate(n, "SEGEL LUAR:\nJANGAN DIBUKA", Vector3(-33.95, 2.0, 9.4), 90, 1.3, 0.42, Color(1, 0.35, 0.25), 0.0032)
	_plate(n, "KE KONTROL  ▸", Vector3(-24.06, 2.9, 14.6), -90, 1.4, 0.3, Color(0.7, 0.9, 1), 0.0035)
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


# ---------------------------------------------------------------- A02 pos jaga
static func _a02() -> void:
	var n := Rm.enter("A02")
	# meja X -22.9..-19.5, Z 8.7..9.8 (M01 §3.2)
	var mx := -21.2
	var mz := 9.25
	Kit.begin_body(n, "ColMeja")
	Kit.box(n, "MejaPapan", Vector3(mx, 0.96, mz), Vector3(3.4, 0.06, 1.1), Kit.mat("metal_dark"), true)
	Kit.box(n, "MejaDepan", Vector3(mx, 0.46, mz + 0.5), Vector3(3.4, 0.9, 0.06), Kit.mat("wall_dark"), true)
	Kit.box(n, "MejaSisiB", Vector3(mx - 1.67, 0.46, mz), Vector3(0.06, 0.9, 1.1), Kit.mat("wall_dark"), true)
	Kit.box(n, "MejaSisiT", Vector3(mx + 1.67, 0.46, mz), Vector3(0.06, 0.9, 1.1), Kit.mat("wall_dark"), true)
	Kit.end_body()
	Kit.box(n, "MejaBelakang", Vector3(mx, 0.46, mz - 0.52), Vector3(3.3, 0.9, 0.04), Kit.mat("black"))
	# barang di muka meja, bentuk berbeda: senter, denah, kunci pas (garis putih), surat P01
	var ty := 0.99
	var tz := 9.45
	Kit.cyl(n, "Senter", Vector3(-22.45, ty + 0.035, tz), 0.035, 0.26, Kit.mat("black"), false, Vector3(0, 0, 90), 12)
	Kit.cyl(n, "SenterKepala", Vector3(-22.3, ty + 0.035, tz), 0.05, 0.07, Kit.mat("yellow"), false, Vector3(0, 0, 90), 12)
	Kit.box(n, "DenahLipat", Vector3(-21.6, ty + 0.01, tz), Vector3(0.42, 0.012, 0.3), Kit.mat("paper"), false, Vector3(0, 8, 0))
	Kit.box(n, "DenahGaris", Vector3(-21.6, ty + 0.018, tz), Vector3(0.3, 0.004, 0.012), Kit.mat("metal_light"), false, Vector3(0, 8, 0))
	Kit.box(n, "KunciPas", Vector3(-20.75, ty + 0.012, tz), Vector3(0.3, 0.02, 0.05), Kit.mat("metal"), false, Vector3(0, -12, 0))
	Kit.box(n, "KunciPasGaris", Vector3(-20.75, ty + 0.024, tz), Vector3(0.1, 0.004, 0.052), Kit.mat("paper"), false, Vector3(0, -12, 0))
	Kit.box(n, "SuratP01", Vector3(-19.95, ty + 0.007, tz - 0.02), Vector3(0.2, 0.004, 0.14), Kit.mat("paper"), false, Vector3(0, 16, 0))
	Kit.label(n, "P01", Vector3(-19.95, ty + 0.012, tz - 0.02), 0, 0.0022, Color(0.05, 0.05, 0.05), 40).rotation_degrees = Vector3(-90, 16, 0)
	Rm.put("A02", "chair", Vector3(-21.3, 0, 10.5), 0)
	Rm.put("A02", "chair", Vector3(-18.6, 0, 9.4), 200)
	Rm.put("A02", "locker_row", Vector3(-23.15, 0, 9.5), 90)
	Rm.put("A02", "diving_suit", Vector3(-18.0, 0, 8.7), 0)
	Rm.put("A02", "radio_charger", Vector3(-17.43, 1.3, 9.0), -90)
	# denah evakuasi di dinding selatan (timur leher), menghadap utara; skala 0,88 agar muat di antara leher dan sudut timur
	var g := Kit.node3d(n, "DenahEvakuasi", Vector3(-18.43, 1.75, 15.96), Vector3(0, 180, 0))
	g.scale = Vector3(0.88, 0.88, 0.88)
	Kit.box(g, "Moldura", Vector3.ZERO, Vector3(2.1, 1.4, 0.05), Kit.mat("black"))
	Kit.box(g, "Papan", Vector3(0, 0, 0.03), Vector3(1.96, 1.26, 0.015), Kit.mat("paper"))
	for r in [[-0.5, 0.2, 0.55, 0.34], [0.35, 0.2, 0.7, 0.34], [-0.05, -0.2, 1.7, 0.1], [0.55, -0.35, 0.5, 0.32]]:
		Kit.box(g, "Ruang", Vector3(r[0], r[1], 0.045), Vector3(r[2], r[3], 0.01), Kit.mat("metal_light"))
	for i in 5:
		Kit.box(g, "Rute", Vector3(-0.75 + i * 0.32, -0.2, 0.055), Vector3(0.22, 0.03, 0.01), Kit.mat("lamp_red"))
	Kit.box(g, "AndaDiSini", Vector3(-0.75, -0.2, 0.06), Vector3(0.07, 0.07, 0.01), Kit.mat("led_r"))
	Kit.label(g, "DENAH EVAKUASI", Vector3(0, 0.55, 0.06), 0, 0.0034, Color(0.1, 0.1, 0.1), 56)
	Kit.label(g, "ANDA DI SINI", Vector3(-0.7, -0.33, 0.06), 0, 0.002, Color(0.7, 0.05, 0.05), 40)
	# pipa ketukan di dinding timur (-17.6, 11.5): ada bekas ketukan dan debu
	Kit.pipe(n, "PipaKetukan", Vector3(-17.58, 0.0, 11.5), Vector3(-17.58, 3.4, 11.5), 0.09, Kit.mat("metal_light"), false, false)
	Kit.cyl(n, "PipaKlemAtas", Vector3(-17.55, 2.6, 11.5), 0.125, 0.1, Kit.mat("metal_dark"), false, Vector3.ZERO, 14)
	Kit.cyl(n, "PipaKlemBawah", Vector3(-17.55, 0.5, 11.5), 0.125, 0.1, Kit.mat("metal_dark"), false, Vector3.ZERO, 14)
	Kit.cyl(n, "PipaBekasKetuk", Vector3(-17.58, 1.2, 11.5), 0.098, 0.16, Kit.mat("metal"), false, Vector3.ZERO, 14)
	Kit.decal(n, Vector3(-18.2, 0, 11.5), Vector3.UP, Vector2(0.8, 0.5), "dirt", 0.0, Color(0.7, 0.7, 0.7, 0.8))
	# sakelar sekat jarak jauh (-17.6, 13.1), di luar lubang pintu timur (Z 13.85..15.65)
	_wall_btn(n, "SakelarSekatJauh", Vector3(-17.4, 1.15, 13.1), -90.0, "led_a")
	_plate(n, "SEKAT SERVIS", Vector3(-17.43, 1.7, 13.1), -90, 0.9, 0.2, Color(1.0, 0.75, 0.3), 0.003)
	# gelembung di balik jendela utara
	Dress.bubbles(n, Vector3(-20.4, 0.4, 6.6), 6)
	# jejak air dari arah koridor
	for i in 6:
		Kit.decal(n, Vector3(-17.8 - i * 0.55, 0, 14.5 - i * 0.55), Vector3.UP, Vector2(0.5, 0.75), "stain", 40.0 + i * 9, Color(0.35, 0.5, 0.6, 0.8))
	Dress.puddle(n, Vector3(-18.6, 0, 14.6), 1.5)
	Rm.lamp("A02", -20.4, 10.8)
	Rm.lamp("A02", -20.4, 14.0)
	Dress.pipes_ceiling(n, "A02", true)
	_plate(n, "POS JAGA\nPERIKSA KARTU", Vector3(-22.6, 2.5, 8.04), 0, 1.4, 0.4, Color(0.9, 0.95, 1), 0.0035)
	# lambang perisai di pintu pos (sisi A02) dan petunjuk ke simpang
	var sh := Kit.node3d(n, "LambangPerisai", Vector3(-23.38, 2.95, 12.0), Vector3(0, 90, 0))
	Kit.box(sh, "Alas", Vector3(0, 0, 0.012), Vector3(0.5, 0.56, 0.024), Kit.mat("black"))
	Kit.box(sh, "PerisaiAtas", Vector3(0, 0.08, 0.03), Vector3(0.36, 0.3, 0.012), Kit.mat("yellow"))
	Kit.box(sh, "PerisaiBawah", Vector3(0, -0.15, 0.03), Vector3(0.2, 0.16, 0.012), Kit.mat("yellow"), false, Vector3(0, 0, 45))
	_plate(n, "LORONG DOK ▾", Vector3(-20.6, 2.95, 15.97), 180, 1.4, 0.26, Color(0.7, 0.9, 1.0), 0.003)


# ---------------------------------------------------------------- koridor
static func _corridors() -> void:
	# wilayah dinding yang dipakai benda berstatus: panel acak corridor_story menghindarinya (dress.gd nv2_keep)
	Rm.ROOMS["A03a"]["nv2_keep"] = [[-13.6, -12.0], [-10.8, -9.4]]
	Rm.ROOMS["A03r"]["nv2_keep"] = [[-19.0, -17.2], [-26.95, -24.2], [-12.8, -11.2]]
	Rm.ROOMS["A05a"]["nv2_keep"] = [[10.0, 11.0], [20.2, 21.8]]
	Rm.ROOMS["A05b"]["nv2_keep"] = [[10.5, 12.1], [14.3, 15.7]]
	Dress.corridor("A03a", true)
	Dress.corridor("A03r", true)
	Dress.corridor("A05a", true)
	Dress.corridor("A05b", false)
	var n := Rm.enter("A03a")
	_plate(n, "SIMPANG 12 m  ▸", Vector3(-12.8, 2.4, 13.54), 0, 1.5, 0.3, Color(1.0, 0.75, 0.3), 0.0035)
	Rm.put("A03a", "med_box", Vector3(-14.0, 1.4, 16.48), 180)
	Rm.put("A03a", "fire_ext", Vector3(-11.0, 0.7, 16.5), 180)
	# tombol sekat sisi koridor (barat), menghadap koridor
	_wall_btn(n, "TombolSekatBarat", Vector3(-10.1, 1.15, 13.5), 0.0, "led_a")
	_plate(n, "SEKAT SERVIS\nBISA DITUTUP", Vector3(-10.1, 1.78, 13.535), 0, 1.0, 0.3, Color(1.0, 0.75, 0.3), 0.0028)
	var r := Rm.enter("A03r")
	_plate(r, "KONTROL ▸  A03", Vector3(-12.0, 2.4, 18.64), 0, 1.5, 0.3, Color(0.7, 0.9, 1), 0.0035)
	_plate(r, "◂ DOK  (POS A02)", Vector3(-26.0, 2.4, 18.64), 0, 1.7, 0.3, Color(0.7, 0.9, 1), 0.0035)
	_plate(r, "◂ DOK  via POS A02", Vector3(-9.9, 2.4, 21.56), 180, 1.7, 0.3, Color(0.7, 0.9, 1), 0.0035)
	Rm.put("A03r", "crate_s", Vector3(-25.0, 0, 21.0), 20)
	Rm.put("A03r", "cart", Vector3(-11.6, 0, 21.15), 0)
	Rm.put("A03r", "fire_ext", Vector3(-15.5, 0.7, 18.9), 0)
	var s := Rm.enter("A05a")
	_plate(s, "TANGGA AB  ▸", Vector3(21.0, 2.4, 6.96), 180, 1.5, 0.3, Color(0.7, 0.9, 1), 0.0035)
	_plate(s, "BENGKEL ▼ B", Vector3(21.0, 2.0, 6.96), 180, 1.5, 0.3, Color(1.0, 0.75, 0.3), 0.0035)
	Rm.put("A05a", "fire_ext", Vector3(10.5, 0.7, 4.02), 0)
	# tanpa peti di x 18: lebar tersisa 1,75 m < pemain (1,0 m) + Perayap (0,8 m), koridor tertutup saat makhluk berdiri di sana
	# tempat sembunyi slot A05a (di sisi, jalur minimum Z 4.9..6.0 tetap bebas): partisi/dudukan pipa
	_partition(s, 6.8, 6.4, 7.0, 1.6)
	_partition(s, 12.0, 6.2, 7.0, 1.9)
	_partition(s, 23.1, 4.0, 4.8, 1.9)
	var b := Rm.enter("A05b")
	_plate(b, "TANGGA AB ▸", Vector3(22.44, 2.4, 11.3), 90, 1.5, 0.3, Color(0.7, 0.9, 1), 0.0035)
	_plate(b, "PINTU AB  ▸", Vector3(25.36, 2.4, 15.0), -90, 1.2, 0.3, Color(0.7, 0.9, 1), 0.0035)


# ---------------------------------------------------------------- leher A03r
static func _leher() -> void:
	var n := Rm.enter("A03n")
	_plate(Rm.ROOMS["A03r"].node, "POS A02 ▲", Vector3(-20.6, 2.98, 18.64), 0, 1.2, 0.22, Color(0.7, 0.9, 1.0), 0.003)
	Rm.cage("A03n", Vector3(-21.55, 2.4, 17.3), 90)
	Kit.decal(n, Vector3(-20.6, 0.0, 17.3), Vector3.UP, Vector2(1.4, 1.2), "stain", 20.0, Color(0.3, 0.45, 0.55, 0.7))


# ---------------------------------------------------------------- A03 simpang + sekat
static func _a03() -> void:
	var n := Rm.enter("A03")
	# pilar selebar 1,4 m berpusat (-4.2, 17.5), penghalang pandang ke ceruk
	var px := -4.2
	var pz := 17.5
	Kit.box(n, "Pilar", Vector3(px, 2.1, pz), Vector3(1.4, 4.2, 1.4), Kit.mat("concrete"), true)
	for y in [0.5, 2.1, 3.7]:
		Kit.box(n, "CincinPilar", Vector3(px, y, pz), Vector3(1.55, 0.14, 1.55), Kit.mat("wall_dark"))
	Kit.box(n, "FaixaPilar", Vector3(px, 1.0, pz - 0.71), Vector3(1.4, 0.5, 0.02), Kit.mat("hazard"))
	Kit.decal(n, Vector3(px, 1.6, pz - 0.71), Vector3(0, 0, -1), Vector2(1.2, 1.8), "streak", 0.0, Color(1, 1, 1, 0.9))
	# cakar di lantai sebelah utara pilar (terlihat dari sumbu Z 15)
	for i in 3:
		Kit.decal(n, Vector3(px - 0.35 + i * 0.35, 0.0, 15.85 - i * 0.05), Vector3.UP, Vector2(0.28, 0.9), "crack", -10.0 + i * 10.0, Color(0.1, 0.1, 0.12, 0.95))
	# rel sekat A03a di dinding barat simpang (sisi simpang), panjang menutup kedua pose
	Kit.box(n, "RelSekatA03a", Vector3(-8.22, 2.99, 16.25), Vector3(0.08, 0.08, 5.1), Kit.mat("metal"))
	# rel sekat kontrol di dinding selatan A04 dibuat pada _a04
	# detail simpang
	Rm.put("A03", "crate_m", Vector3(-0.95, 0, 21.2), 12)
	Rm.put("A03", "crate_s", Vector3(-0.9, 0, 19.9), -22)
	Rm.put("A03", "cabinet_power", Vector3(-7.0, 0, 12.28), 0)
	Rm.put("A03", "locker_row", Vector3(-1.7, 0, 12.28), 0)
	Rm.put("A03", "debris_pile", Vector3(-5.4, 0, 21.2), 30)
	Rm.put("A03", "shards", Vector3(-4.5, 0, 13.6), 0)
	Rm.put("A03", "fire_ext", Vector3(-0.5, 0.7, 14.0), -90)
	Rm.floor_patch("A03", -3.0, 15.4, -0.5, 19.6, "hazard", 0.014)
	# jejak gelap dari ceruk menuju kontrol
	for i in 6:
		Kit.decal(n, Vector3(-1.0 - i * 0.55, 0, 17.4 - i * 0.9), Vector3.UP, Vector2(0.8, 1.2), "stain", 15.0 * i, Color(0.55, 0.45, 0.4, 0.75))
	Dress.puddle(n, Vector3(-4.3, 0, 14.0), 2.0)
	_plate(n, "SIMPANG A03", Vector3(-4.5, 3.8, 12.04), 0, 1.6, 0.3, Color(0.9, 0.95, 1), 0.0035)
	Rm.lamp("A03", -5.5, 14.0)
	Rm.lamp("A03", -2.0, 14.0)
	Rm.lamp("A03", -5.5, 20.0)
	Rm.cage("A03", Vector3(-0.45, 3.5, 17.5), -90, true)
	Dress.pipes_ceiling(n, "A03", true)
	# tombol sisi simpang untuk sekat A03a: dudukan pendek (-7.35, 13.65), di luar sapuan daun
	var pb := _ped_btn(n, "DudukanSekatTimur", Vector3(-7.35, 0, 13.65), 0.0)
	pb.name = "TombolSekatTimur"
	# tombol sekat kontrol dari sisi simpang (di timur ambang), menghadap simpang
	_wall_btn(n, "TombolSekatKontrolA03", Vector3(-6.0, 1.15, 12.0), 0.0, "led_a")
	# ----- MECH_SEKAT_A03A: daun geser manual, dipasang di muka dinding barat simpang
	var poses := {"terbuka": Vector3(-8.22, 1.37, 17.5), "tertutup": Vector3(-8.22, 1.37, 15.0)}
	var m := _leaf_mech(n, "SEKAT_A03A", "A03", poses, "terbuka", Vector3(0.14, 2.7, 2.5), Vector3(-8.55, 1.4, 16.25), Vector3(0.9, 2.8, 5.1), "Sekat servis geser manual A03a-A03; tombol kedua sisi dan sakelar jauh di pos A02", {"terbuka": "led_g", "tertutup": "led_r"}, "terbuka")
	# jendela pantau di daun (kedua pose), roda tangan di sisi simpang
	for k in ["terbuka", "tertutup"]:
		var s := m.get_node("S_" + k) as Node3D
		var c: Vector3 = poses[k]
		Kit.box(s, "PantauBingkai", c + Vector3(0.05, 0.4, 0), Vector3(0.04, 0.42, 0.42), Kit.mat("black"))
		Kit.box(s, "PantauKaca", c + Vector3(0.075, 0.4, 0), Vector3(0.012, 0.34, 0.34), Kit.mat("glass_dirty"))
		Kit.cyl(s, "Cubo", c + Vector3(0.085, -0.2, 0), 0.04, 0.04, Kit.mat("metal"), false, Vector3(0, 0, 90), 10)
		Kit.torus(s, "Roda", c + Vector3(0.1, -0.2, 0), 0.2, 0.02, Kit.mat("yellow"), Vector3(0, 0, 90))
		Kit.box(s, "Gagang", c + Vector3(0.1, -0.2, 0), Vector3(0.025, 0.4, 0.025), Kit.mat("yellow"))
	# ----- ceruk servis A03s
	var sn := Rm.enter("A03s")
	Rm.put("A03s", "cabinet_power", Vector3(2.93, 0, 17.5), -90)
	Rm.put("A03s", "crate_s", Vector3(2.45, 0, 18.55), 20)
	Rm.put("A03s", "fire_ext", Vector3(1.3, 0.7, 16.02), 0)
	Rm.cage("A03s", Vector3(0.25, 3.0, 17.5), 90, false)
	Kit.decal(sn, Vector3(1.7, 0.01, 17.5), Vector3.UP, Vector2(2.4, 2.4), "stain", 0.0, Color(0.5, 0.4, 0.35, 0.8))


# ---------------------------------------------------------------- A03r: tes dinding dok, pemukul K-2, kisi
static func _a03r_k2() -> void:
	var n := Rm.enter("A03r")
	# tombol uji (-18.1, 18.75): menghadap selatan; berdiri di (-18.1, 20.1) menghadap utara
	_wall_btn(n, "TombolTesDinding", Vector3(-18.1, 1.15, 18.6), 0.0, "led_a")
	var lb := Kit.label(n, "TES DINDING DOK", Vector3(-18.1, 1.72, 18.62), 0, 0.0034, Color(1.0, 0.75, 0.3), 48)
	lb.name = "Label_TesDinding"
	# bilik pemukul: kisi di X -27.8, partisi pada Z 19.85 memisahkan relung Perayap (Z 18.6..19.85)
	Kit.begin_body(n, "ColKisiTetap")
	Kit.add_box_shape(n, Vector3(-27.8, 1.35, 20.725), Vector3(0.08, 2.7, 1.75))      # kolisi kisi tetap (tanpa mesh pelat: batang saja)
	Kit.box(n, "KisiAtas", Vector3(-27.8, 2.95, 20.1), Vector3(0.1, 0.5, 3.0), Kit.mat("metal_dark"), true)
	Kit.box(n, "Partisi", Vector3(-28.42, 1.6, 19.85), Vector3(1.16, 3.2, 0.1), Kit.mat("wall_dark"), true)
	Kit.end_body()
	# batang kisi tetap (visual): rel atas/bawah/tengah dan batang tiap 0,12 m; pemukul terlihat di baliknya
	_grille_visual(n, -27.8, 19.85, 21.6, "KisiTetap")
	# pemukul K-2 di balik kisi: kepala menyentuh pelat tumbuk di dinding barat
	Kit.box(n, "PelatTumbuk", Vector3(-28.96, 1.4, 20.1), Vector3(0.04, 0.5, 0.5), Kit.mat("metal_light"))
	Kit.cyl(n, "KepalaK2", Vector3(-28.84, 1.4, 20.1), 0.11, 0.2, Kit.mat("yellow"), false, Vector3(0, 0, 90), 14)
	Kit.pipe(n, "LenganK2", Vector3(-28.74, 1.4, 20.1), Vector3(-28.5, 1.4, 20.1), 0.035, Kit.mat("metal"))
	Kit.box(n, "RumahSolenoid", Vector3(-28.25, 1.4, 20.1), Vector3(0.5, 0.4, 0.4), Kit.mat("metal_dark"))
	Kit.box(n, "KakiSolenoid", Vector3(-28.25, 0.6, 20.1), Vector3(0.3, 1.2, 0.3), Kit.mat("metal_dark"))
	Kit.box(n, "AlasSolenoid", Vector3(-28.25, 0.03, 20.1), Vector3(0.5, 0.06, 0.5), Kit.mat("black"))
	# kabel dari tombol menuju pemukul, melalui dasar dinding utara lalu kisi
	var cy := 0.35
	Kit.pipe(n, "KabelK2A", Vector3(-18.1, 0.9, 18.64), Vector3(-18.1, cy, 18.64), 0.02, Kit.mat("black"))
	Kit.pipe(n, "KabelK2B", Vector3(-18.1, cy, 18.64), Vector3(-28.0, cy, 18.64), 0.02, Kit.mat("black"))
	Kit.pipe(n, "KabelK2C", Vector3(-28.0, cy, 18.64), Vector3(-28.0, cy, 20.1), 0.02, Kit.mat("black"))
	Kit.pipe(n, "KabelK2D", Vector3(-28.0, cy, 20.1), Vector3(-28.25, 0.6, 20.1), 0.02, Kit.mat("black"))
	# lampu K-2 berpasangan
	Rm.cage("A03r", Vector3(-26.2, 2.5, 18.65), 0, true)
	Rm.cage("A03r", Vector3(-24.6, 2.5, 18.65), 0, true)
	# ----- MECH_KISI_A03R: panel kisi di relung Perayap (melenting keluar)
	var m := Kit.node3d(n, "MECH_KISI_A03R")
	m.set_meta("states", ["tertutup", "terbuka"] as Array[String])
	m.set_meta("default", "tertutup")
	m.set_meta("room", "A03r")
	m.set_meta("keterangan", "Kisi relung Perayap A03-02: tertutup, melenting terbuka saat INSIDEN_SELESAI")
	var st := Kit.node3d(m, "S_tertutup")
	Kit.begin_body(st, "Col")
	Kit.add_box_shape(st, Vector3(-27.8, 1.35, 19.225), Vector3(0.08, 2.7, 1.25))
	Kit.end_body()
	_grille_visual(st, -27.8, 18.6, 19.85, "PanelKisi")
	var so := Kit.node3d(m, "S_terbuka")
	var bo := Kit.begin_body(so, "Col")
	Kit.add_box_shape(so, Vector3(-27.23, 1.35, 18.67), Vector3(1.25, 2.7, 0.08))
	Kit.end_body()
	# panel melenting: terengsel pada tepi utara, bersandar sejajar dinding utara
	var pg := Kit.node3d(so, "PanelKisiTerbuka", Vector3(-27.8, 0, 18.64), Vector3(0, 0, 0))
	_grille_visual(pg, 0.0, 0.0, 1.25, "PanelKisi", true)
	so.visible = false
	bo.collision_layer = 0
	var a := Area3D.new()
	a.name = "Sweep"
	a.collision_layer = 0
	a.collision_mask = 12
	a.monitorable = false
	m.add_child(a, true)
	a.owner = Kit.OWN
	var cs := CollisionShape3D.new()
	cs.name = "Bentuk"
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.4, 2.8, 1.4)
	cs.shape = bx
	cs.position = Vector3(-27.4, 1.4, 19.3)
	a.add_child(cs, true)
	cs.owner = Kit.OWN
	MECHS.append({"id": "KISI_A03R", "jenis": "kisi", "room": "A03r", "states": ["tertutup", "terbuka"], "default": "tertutup", "node": "MECH_KISI_A03R", "keterangan": "Kisi relung Perayap A03-02", "sweep": [-27.4, 1.4, 19.3, 1.4, 2.8, 1.4]})
	Kit.decal(n, Vector3(-26.6, 0.0, 20.1), Vector3.UP, Vector2(1.3, 1.1), "crack", 0.0, Color(0.1, 0.1, 0.12, 0.9))


# ---------------------------------------------------------------- A04 ruang kontrol
static func _a04() -> void:
	var n := Rm.enter("A04")
	var cx := -3.4      # tapal kuda X -6.4..-0.4 (M01 §3.6); stasiun status utama di X -2.2
	var px := -2.2
	var segs := [[0.0, 3.6, 0.0], [-1.3, 3.85, 22.0], [1.3, 3.85, -22.0], [-2.2, 4.65, 45.0], [2.2, 4.65, -45.0]]
	for sg in segs:
		Rm.put("A04", "console_seg", Vector3(cx + sg[0], 0, sg[1]), sg[2])
	# panel status dok di depan konsol (X -2.2, muka Z 6.7): sasaran I_A04_KONTROL
	Kit.begin_body(n, "ColPanelStatus")
	Kit.box(n, "PanelStatusBadan", Vector3(px, 0.55, 6.45), Vector3(0.9, 1.1, 0.5), Kit.mat("wall_dark"), true)
	Kit.end_body()
	Kit.box(n, "PanelStatusLayar", Vector3(px, 1.28, 6.5), Vector3(0.84, 0.46, 0.04), Kit.mat("black"), false, Vector3(-40, 0, 0))
	Kit.box(n, "PanelStatusKaca", Vector3(px, 1.2974, 6.5207), Vector3(0.76, 0.38, 0.012), Kit.mat("screen_b"), false, Vector3(-40, 0, 0))
	Kit.box(n, "PanelStatusDagu", Vector3(px, 1.12, 6.28), Vector3(0.7, 0.2, 0.1), Kit.mat("black"))
	Rm.put("A04", "chair", Vector3(-5.6, 0, 6.2), 190)
	Rm.put("A04", "chair", Vector3(-0.5, 0, 6.6), 170)
	# rak peralatan di dinding barat
	Rm.put("A04", "rack_equip", Vector3(-7.6, 0, 3.4), 90)
	Rm.put("A04", "rack_equip", Vector3(-7.6, 0, 4.4), 90)
	Rm.put("A04", "rack_equip", Vector3(-7.6, 0, 9.2), 90)
	Rm.put("A04", "cabinet_power", Vector3(-7.95, 0, 6.8), 90)
	# panel skema fisik tiga dek di dinding timur (Z 7.85..11.35, di luar daun pintu dan terminal)
	Dress.schema_panel(n, Vector3(3.72, 1.95, 9.6), -90)
	Rm.put("A04", "fire_ext", Vector3(-7.95, 0.7, 10.7), 90)
	Rm.put("A04", "chair", Vector3(1.5, 0, 9.4), 120)
	Rm.put("A04", "med_box", Vector3(2.0, 1.4, 11.36), 180)
	_plate(n, "A04  KONTROL", Vector3(-7.3, 3.3, 11.34), 180, 1.5, 0.36, Color(0.9, 0.95, 1), 0.0035)
	_plate(n, "BENGKEL ▼ B  ▸", Vector3(3.75, 3.84, 5.5), -90, 1.6, 0.22, Color(1.0, 0.75, 0.3), 0.003)
	_plate(n, "TANGGA AB  ▸", Vector3(3.75, 3.58, 5.5), -90, 1.6, 0.22, Color(0.7, 0.9, 1), 0.003)
	# terminal pintu timur (3.6, 7.4): akses kedua T03, di luar lebar daun pintu (Z 4.25..6.75)
	Kit.begin_body(n, "ColTerminalTimur")
	Kit.box(n, "TerminalBadan", Vector3(3.55, 0.55, 7.4), Vector3(0.5, 1.1, 0.7), Kit.mat("wall_dark"), true)
	Kit.end_body()
	Kit.box(n, "TerminalLayar", Vector3(3.45, 1.28, 7.4), Vector3(0.05, 0.46, 0.62), Kit.mat("black"), false, Vector3(0, 0, -40))
	Kit.box(n, "TerminalKaca", Vector3(3.4293, 1.2974, 7.4), Vector3(0.012, 0.38, 0.54), Kit.mat("screen_g"), false, Vector3(0, 0, -40))
	_plate(n, "PANEL DARURAT\nPINTU TIMUR", Vector3(3.70, 2.05, 7.4), -90, 0.9, 0.3, Color(1.0, 0.75, 0.3), 0.003)
	# tombol sekat kontrol dari sisi kontrol (barat ambang)
	_wall_btn(n, "TombolSekatKontrolA04", Vector3(-6.85, 1.15, 11.4), 180.0, "led_a")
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
	# ----- MECH_SEKAT_KONTROL: daun geser otomatis, sisi kontrol (pose terbuka di timur, X -3.25..-0.75)
	Kit.box(n, "RelSekatKontrol", Vector3(-3.25, 2.99, 11.22), Vector3(5.2, 0.08, 0.08), Kit.mat("metal"))
	var posesk := {"terbuka": Vector3(-2.0, 1.37, 11.22), "tertutup": Vector3(-4.5, 1.37, 11.22)}
	_leaf_mech(n, "SEKAT_KONTROL", "A04", posesk, "terbuka", Vector3(2.5, 2.7, 0.14), Vector3(-3.25, 1.4, 11.35), Vector3(5.2, 2.8, 1.3), "Sekat otomatis A03-A04; menunggu ambang kosong, tombol balik di kedua sisi", {"terbuka": "led_g", "tertutup": "led_r"}, "terbuka")
	# ----- MECH_PINTU_A04_TIMUR: terkunci sampai J03 tercatat, lalu terbuka dua arah (pose terbuka di utara)
	Kit.box(n, "RelPintuTimur", Vector3(3.62, 2.99, 4.25), Vector3(0.08, 0.08, 5.3), Kit.mat("metal"))
	var posesp := {"terkunci": Vector3(3.62, 1.37, 5.5), "terbuka": Vector3(3.62, 1.37, 3.0)}
	_leaf_mech(n, "PINTU_A04_TIMUR", "A04", posesp, "terkunci", Vector3(0.14, 2.7, 2.5), Vector3(3.9, 1.4, 4.25), Vector3(1.0, 2.8, 5.4), "Pintu timur A04-A05a; terkunci sampai J03, terminal di (3.6,7.4) dan konsol utama", {"terkunci": "led_r", "terbuka": "led_g"}, "terbuka")


# ---------------------------------------------------------------- A05 ceruk dan belokan
static func _a05() -> void:
	var n := Rm.enter("A05")
	Rm.lamp("A05", 14.0, 9.1, 0)
	# bangku pengamat menempel dinding selatan
	Kit.begin_body(n, "ColBangku")
	Kit.box(n, "Bangku", Vector3(14.0, 0.25, 10.3), Vector3(1.6, 0.5, 0.4), Kit.mat("metal_dark"), true)
	Kit.end_body()
	Kit.box(n, "BangkuAlas", Vector3(14.0, 0.52, 10.3), Vector3(1.7, 0.04, 0.46), Kit.mat("metal_light"))
	# panah kembali (barat ke kontrol, timur ke tangga AB)
	_plate(n, "◂ KONTROL A04", Vector3(12.04, 1.9, 8.3), 90, 1.1, 0.3, Color(0.7, 0.9, 1), 0.0034)
	_plate(n, "TANGGA AB ▸", Vector3(15.96, 1.9, 8.3), -90, 1.1, 0.3, Color(0.7, 0.9, 1), 0.0034)
	Kit.decal(n, Vector3(14.0, 0.01, 9.0), Vector3.UP, Vector2(2.0, 1.4), "stain", 10.0, Color(0.35, 0.5, 0.6, 0.6))
	Kit.decal(n, Vector3(15.0, 0.005, 10.1), Vector3.UP, Vector2(0.9, 1.1), "dirt", 90.0, Color(0.7, 0.7, 0.7, 0.8))


# ---------------------------------------------------------------- anggaran lampu (M05 §6: maks 8 lampu mengenai satu chunk)
## Lampu strip dikecilkan jangkauannya 5,0 -> 4,2 m dan lampu sangkar 4,6 -> 2,8 m pada dek A supaya tidak ada chunk statis
## yang terkena lebih dari 8 lampu (Mobile membatasi 8 OmniLight per mesh). Sumber cahaya tetap, hanya jangkauan berubah.
static func _trim_lights() -> void:
	for id in Rm.ROOMS:
		if not String(id).begins_with("A") or id == "AB":
			continue
		var n: Node = Rm.ROOMS[id].node
		for l in n.find_children("*", "OmniLight3D", true, false):
			var ol := l as OmniLight3D
			var pn := String(ol.get_parent().name)
			if pn.begins_with("lamp_cage"):
				ol.omni_range = 2.8
			elif pn.begins_with("lamp_strip"):
				ol.omni_range = minf(ol.omni_range, 4.2)


# ---------------------------------------------------------------- manifes (ditulis build_nadir setelah semua dek)
static func _vec(v: Vector3) -> Array:
	return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]


static func nv2_manifest() -> void:
	# nv2_ (INT-PETA): manifes dek A ditulis ke data/nv2 dengan struktur yang sama dengan dek B dan C
	var dir := "res://data/nv2/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var f := FileAccess.open(dir + "mech_a.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"versi": "2.2", "dek": "A", "mekanisme": MECHS}, "  "))
	f.close()
	var t := {}
	for m in Rm.MARKERS_NV2:
		var meta: Dictionary = m[3]
		var room: String = String(meta.get("room", ""))
		if not (room.begins_with("A")):
			continue
		var e := {"pos": _vec(m[1]), "yaw": m[2], "room": room}
		for k in ["stand", "look", "escape", "tombol", "investigasi"]:
			if meta.has(k):
				e[k] = _vec(meta[k])
		if meta.has("radius"):
			e["radius"] = meta["radius"]
		if meta.has("jenis"):
			e["jenis"] = meta["jenis"]
		if meta.has("patrol"):
			var pa: Array = []
			for p in meta["patrol"]:
				pa.append(_vec(p))
			e["patrol"] = pa
		t[m[0]] = e
	var f2 := FileAccess.open(dir + "titik_a.json", FileAccess.WRITE)
	f2.store_string(JSON.stringify({"versi": "2.2", "dek": "A", "titik": t}, "  "))
	f2.close()
	print("[nadir] manifes A: %d mekanisme, %d titik -> %s" % [MECHS.size(), t.size(), dir])
