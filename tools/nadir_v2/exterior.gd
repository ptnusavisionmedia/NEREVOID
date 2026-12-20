extends RefCounted
## Eksterior: air laut gelap, dinding lambung sayap yang mengapit celah laut (utara), kabel tambat,
## lampu inspeksi pada ketinggian berbeda, siluet fasilitas jauh. Semua hanya visual (tanpa collider).

const Kit = preload("res://tools/nadir_v2/kit.gd")


static func build(root: Node3D) -> void:
	Kit.OWN = root
	Kit.COL = null
	Kit.rng.seed = 7731
	var ex := Kit.node3d(root, "Eksterior")
	# dinding laut: kotak besar dengan sisi dalam terlihat
	var sea := MeshInstance3D.new()
	sea.name = "Laut"
	var bm := BoxMesh.new()
	bm.size = Vector3(600, 400, 600)
	sea.mesh = bm
	sea.material_override = Kit.mat("sea")
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ex.add_child(sea, true)
	sea.owner = root
	# dasar laut jauh di bawah
	Kit.box(ex, "DasarLaut", Vector3(0, -55, -20), Vector3(400, 2, 400), Kit.mat("concrete"))
	# dinding lambung sayap di kedua sisi celah laut (x = +-8.6), z dari -24 sampai 1.4
	for sx in [-1, 1]:
		var x: float = sx * 8.7
		var g := Kit.node3d(ex, "LambungSayap_" + ("Timur" if sx > 0 else "Barat"), Vector3(x, 0, 0))
		Kit.box(g, "Lambung", Vector3(0, -6, -11.5), Vector3(0.8, 26, 26), Kit.mat("hull"))
		var face: float = -sx * 0.43     # sisi yang menghadap celah
		for k in 9:
			var z := -22.5 + k * 2.8
			Kit.box(g, "Rusuk", Vector3(face, -6, z), Vector3(0.18, 26, 0.5), Kit.mat("wall_dark"))
		for yy in [3.0, -3.0, -9.0, -15.0]:
			Kit.box(g, "Gelang", Vector3(face, yy, -11.5), Vector3(0.12, 0.36, 26), Kit.mat("metal_dark"))
		# lubang intip bercahaya samar
		for i in 18:
			var yy2 := Kit.rng.randf_range(-16.0, 3.5)
			var zz := Kit.rng.randf_range(-23.0, 0.8)
			var mk := "lamp_warm" if Kit.rng.randf() > 0.4 else "lamp_cyan"
			Kit.box(g, "Intip", Vector3(face - sx * 0.01, yy2, zz), Vector3(0.05, 0.5, 0.9), Kit.mat(mk))
		Kit.decal(g, Vector3(face, -4.0, -8.0), Vector3(-sx, 0, 0), Vector2(14.0, 18.0), "streak", 90.0, Color(0.5, 0.7, 0.6, 0.55))
		Kit.decal(g, Vector3(face, -10.0, -16.0), Vector3(-sx, 0, 0), Vector2(12.0, 10.0), "stain", 0.0, Color(0.1, 0.25, 0.2, 0.7))
	# kabel tambat melintang celah (turun ke gelap)
	var cm := Kit.mat("black")
	var heights := [3.6, -2.8, -10.8, -16.2]
	for i in heights.size():
		var z := -4.0 - i * 4.5
		var y: float = heights[i]
		Kit.pipe(ex, "KabelTambat", Vector3(-8.3, y, z), Vector3(8.3, y - 0.9, z - 1.5), 0.09, cm)
		Kit.pipe(ex, "KabelTambat2", Vector3(-8.3, y - 0.5, z + 0.4), Vector3(8.3, y - 1.6, z - 1.0), 0.06, cm)
	for i in 5:
		var xx := Kit.rng.randf_range(-6.5, 6.5)
		Kit.pipe(ex, "KabelTurun", Vector3(xx, 6.0, -10.0 - i * 2.6), Vector3(xx + Kit.rng.randf_range(-1, 1), -40.0, -10.0 - i * 2.6), 0.07, cm)
	# lampu inspeksi yang sama pada ketinggian berbeda: acuan posisi saat turun dek
	var rigs := [[8.4, 2.3, -9.0, -1], [-8.4, -4.0, -9.0, 1], [8.4, -11.5, -9.0, -1]]
	for r in rigs:
		var rg := Kit.node3d(ex, "LampuInspeksi", Vector3(r[0], r[1], r[2]))
		var sx2: float = r[3]
		Kit.box(rg, "Lengan", Vector3(sx2 * 0.5, 0.0, 0), Vector3(1.0, 0.12, 0.12), Kit.mat("yellow"))
		Kit.box(rg, "Kepala", Vector3(sx2 * 1.05, -0.05, 0), Vector3(0.5, 0.4, 0.5), Kit.mat("yellow"))
		Kit.box(rg, "Lensa", Vector3(sx2 * 1.32, -0.05, 0), Vector3(0.06, 0.32, 0.32), Kit.mat("lamp_w"))
		Kit.spot(rg, Vector3(sx2 * 1.4, -0.05, 0), Vector3(sx2 * 12.0, -2.0, -2.0), Color(0.8, 0.95, 1.0), 6.0, 24.0, 40.0, false)
		Kit.omni(rg, Vector3(sx2 * 1.8, -0.05, 0), Color(0.7, 0.9, 1.0), 1.0, 5.0)
	# partikel halus (marine snow): bola kecil jarang
	var pm := Kit.mat("bubble")
	for i in 70:
		Kit.sph(ex, "Partikel", Vector3(Kit.rng.randf_range(-7, 7), Kit.rng.randf_range(-18, 6), Kit.rng.randf_range(-24, 2)), Kit.rng.randf_range(0.02, 0.05), pm)
	# siluet fasilitas jauh
	for i in 6:
		var px := Kit.rng.randf_range(-70.0, 70.0)
		var pz := -90.0 - Kit.rng.randf() * 30.0
		var hh := Kit.rng.randf_range(10.0, 30.0)
		Kit.box(ex, "SiluetJauh", Vector3(px, hh / 2.0 - 20.0, pz), Vector3(Kit.rng.randf_range(6, 14), hh, Kit.rng.randf_range(6, 12)), Kit.mat("hull"))
		Kit.box(ex, "LampuJauh", Vector3(px, hh - 22.0, pz + 6.0), Vector3(0.6, 0.6, 0.2), Kit.mat("lamp_warm"))
