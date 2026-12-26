extends RefCounted
## Modul prop Stasiun Nadir. Setiap fungsi membangun satu scene modul di
## res://scenes/levels/nadir_v2/modules/. Depan modul = +Z. Origin = tengah alas di lantai.

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Paths = preload("res://tools/nadir_v2/paths.gd")


static func M(k: String) -> Material:
	return Kit.mat(k)


static func _new(nm: String, body := true) -> Node3D:
	var r := Node3D.new()
	r.name = nm
	Kit.OWN = r
	Kit.COL = null
	Kit._col_stack.clear()
	Kit.rng.seed = hash(nm)
	if body:
		Kit.begin_body(r, "Col")
	return r


## Kulit Blender: tampilan modul diganti mesh dari ASSET/PERABOT/nerevoid_perabot.blend (satu GLB per modul).
## Tabrakan, lampu, decal dan label dari kode modul tetap dipakai. Tanpa GLB, bentuk kotak lama tetap terpasang.
const KULIT := "res://assets/nadir_v2/models/perabot/"


## modul perabot yang juga item interaksi memakai model item
const ITEM_MODUL := {"valve_wheel": "roda_katup", "case_hard": "koper", "med_box": "kotak_p3k"}


## penyambung kecil di dalam modul Blender: bagian yang bercelah terhadap badannya. [pusat, ukuran, bahan, rotasi x/y]
const SAMBUNGAN := {
	"locker_row": [[Vector3(-0.09, 0.212, 0.045), Vector3(0.036, 0.016, 0.115), "black", Vector3(21.8, 0, 0)],
		[Vector3(0.09, 0.212, 0.045), Vector3(0.036, 0.016, 0.115), "black", Vector3(21.8, 0, 0)]],
	"workbench": [[Vector3(0.745, 1.42, -0.137), Vector3(0.03, 0.07, 0.03), "metal", Vector3.ZERO]],
	"ranjang_susun": [[Vector3(0, 0.349, 0), Vector3(1.92, 0.05, 0.805), "metal_dark", Vector3.ZERO],
		[Vector3(0, 1.249, 0), Vector3(1.92, 0.05, 0.805), "metal_dark", Vector3.ZERO]],
	"ranjang_klinik": [[Vector3(-0.99, 0.88, 0), Vector3(0.006, 0.03, 0.77), "metal", Vector3.ZERO], [Vector3(-0.99, 0.74, 0), Vector3(0.006, 0.03, 0.77), "metal", Vector3.ZERO],
		[Vector3(0.99, 0.72, 0), Vector3(0.006, 0.03, 0.77), "metal", Vector3.ZERO], [Vector3(0.99, 0.58, 0), Vector3(0.006, 0.03, 0.77), "metal", Vector3.ZERO],
		[Vector3(-0.845, 1.94, -0.44), Vector3(0.008, 0.03, 0.008), "metal", Vector3.ZERO]],
	"meja_lab": [[Vector3(0, 0.85, -0.02), Vector3(1.9, 0.024, 0.6), "metal_dark", Vector3.ZERO],
		[Vector3(-0.517, 1.03, -0.032), Vector3(0.03, 0.016, 0.05), "metal_dark", Vector3(0, 18, 0)]],
	"meja_otopsi": [[Vector3(0.94, 0.89, -0.3), Vector3(0.036, 0.024, 0.036), "metal", Vector3.ZERO]],
}


static func sambung(r: Node3D) -> void:
	for a: Array in SAMBUNGAN.get(String(r.name).to_lower(), []):
		Kit.box(r, "Sambungan", a[0], a[1], Kit.mat(a[2]), false, a[3])


static func _kulit(r: Node3D) -> void:
	var it: String = ITEM_MODUL.get(String(r.name).to_lower(), "")
	if it != "":
		_buang_mesh(r)
		for n: MeshInstance3D in preload("res://scripts/game/item_model.gd").pasang(r, it, "utuh", Vector3.ZERO, Vector3.ZERO, r, {}, Callable(M)):
			n.owner = r
		return
	var glb := KULIT + String(r.name).to_lower() + ".glb"
	if not ResourceLoader.exists(glb):
		return
	_buang_mesh(r)
	var src := (load(glb) as PackedScene).instantiate()
	for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		for bagian: Mesh in _potong(mi.mesh):
			var n := MeshInstance3D.new()
			n.name = mi.name
			n.mesh = bagian
			var bahan := String(mi.name).get_slice("__", 1)
			n.material_override = _bahan_panggang(String(r.name).to_lower()) if bahan == "bake" else M(bahan)
			n.transform = mi.transform
			n.set_meta("gabung", true)   # boleh digabung oleh Batch walau bukan PrimitiveMesh
			r.add_child(n, true)
			n.owner = r
	src.free()
	sambung(r)


## bahan hasil panggang dari Blender (albedo, ORM, normal) disimpan sekali sebagai .tres lalu dipakai bersama
static func _bahan_panggang(nama: String) -> StandardMaterial3D:
	var tex := "res://assets/nadir/textures/perabot/" + nama
	var path := KULIT + nama + "_bahan.tres"
	if Paths.work() != "" and ResourceLoader.exists(path):      # build pribadi hanya membaca bahan bersama
		return load(path)
	var m := StandardMaterial3D.new()
	m.resource_name = "p_" + nama
	m.albedo_texture = load(tex + "_a.jpg")
	var orm: Texture2D = load(tex + "_o.jpg")
	m.roughness = 1.0
	m.roughness_texture = orm
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 1.0
	m.metallic_texture = orm
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.normal_enabled = true
	m.normal_texture = load(tex + "_n.jpg")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ResourceSaver.save(m, path)
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)


## mesh panjang/lebar dipotong per sel 1,5 m supaya Batch bisa membagi chunk menurut batas 8 lampu per mesh
const SEL := 1.5


static func _potong(mesh: Mesh) -> Array:
	var bb := mesh.get_aabb()
	if maxf(bb.size.x, maxf(bb.size.y, bb.size.z)) <= SEL * 1.2:
		return [mesh.duplicate()]
	var arr := mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var sel := {}
	for t in ix.size() / 3:
		var c := (vs[ix[t * 3]] + vs[ix[t * 3 + 1]] + vs[ix[t * 3 + 2]]) / 3.0
		var k := Vector3i((c / SEL).floor())
		if not sel.has(k):
			sel[k] = []
		sel[k].append(t)
	var hasil: Array = []
	for k in sel:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t: int in sel[k]:
			for j in 3:
				var i := ix[t * 3 + j]
				st.set_normal(arr[Mesh.ARRAY_NORMAL][i])
				st.set_uv(arr[Mesh.ARRAY_TEX_UV][i])
				if arr[Mesh.ARRAY_COLOR] != null:
					st.set_color(arr[Mesh.ARRAY_COLOR][i])
				var g: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
				st.set_tangent(Plane(g[i * 4], g[i * 4 + 1], g[i * 4 + 2], g[i * 4 + 3]))
				st.add_vertex(vs[i])
		st.index()
		hasil.append(st.commit())
	return hasil


static func _buang_mesh(n: Node) -> void:
	for c in n.get_children():
		_buang_mesh(c)
		if c is MeshInstance3D and c.get_child_count() == 0:
			# termasuk decal kotor lama: kotor/aus sekarang sudah ada di tekstur dan warna vertex
			n.remove_child(c)
			c.free()


static func _save(r: Node3D) -> void:
	_kulit(r)
	var col := r.get_node_or_null("Col")
	if col != null and col.get_child_count() == 0:
		r.remove_child(col)
		col.free()
	Kit.save_scene(r, Paths.mod_dir() + String(r.name).to_lower() + ".tscn")
	r.free()


static func path(nm: String) -> String:
	return Paths.mod_dir() + nm + ".tscn"


static func build_all() -> void:
	for f in [lamp_strip, lamp_strip_warm, lamp_strip_cyan, lamp_strip_red, lamp_cage, lamp_cage_red, locker_row, diving_suit, desk_guard, radio_charger, chair, console_seg,
			crate_s, crate_m, crate_l, barrel, rack_equip, workbench, motor_block, valve_wheel, valve_stem,
			cabinet_power, terminal_rec, tank_s, tank_m, tank_l, tank_l_broken, pump_main, safe_body,
			safe_door_closed, safe_door_open, case_hard, sub_mini, shelf_unit, shards, debris_pile,
			bunk_stool, ladder_wall, fire_ext, med_box, cart, nv2_shards]:
		(f as Callable).call()


# ------------------------------------------------------------------ cahaya
static func _strip(nm: String, mk: String, col: Color, energy: float, rng_m: float) -> void:
	var r := _new(nm, false)
	Kit.box(r, "Carcasa", Vector3(0, -0.05, 0), Vector3(2.0, 0.1, 0.22), M("metal_dark"))
	Kit.box(r, "Diff", Vector3(0, -0.11, 0), Vector3(1.84, 0.025, 0.14), M(mk))
	Kit.box(r, "TutupA", Vector3(-1.0, -0.06, 0), Vector3(0.06, 0.14, 0.26), M("black"))
	Kit.box(r, "TutupB", Vector3(1.0, -0.06, 0), Vector3(0.06, 0.14, 0.26), M("black"))
	Kit.box(r, "BrakA", Vector3(-0.7, 0.046, 0), Vector3(0.08, 0.1, 0.08), M("metal"))
	Kit.box(r, "BrakB", Vector3(0.7, 0.046, 0), Vector3(0.08, 0.1, 0.08), M("metal"))
	Kit.omni(r, Vector3(0, -0.6, 0), col, energy, rng_m)
	_save(r)


static func lamp_strip() -> void:
	_strip("lamp_strip", "lamp_w", Color(0.85, 0.93, 1.0), 1.45, 5.0)


static func lamp_strip_warm() -> void:
	_strip("lamp_strip_warm", "lamp_warm", Color(1.0, 0.74, 0.42), 1.55, 5.0)


static func lamp_strip_cyan() -> void:
	_strip("lamp_strip_cyan", "lamp_cyan", Color(0.45, 0.95, 0.85), 1.45, 5.0)


static func lamp_strip_red() -> void:
	_strip("lamp_strip_red", "lamp_red", Color(1.0, 0.1, 0.06), 1.7, 4.6)


static func _cage(nm: String, mk: String, col: Color, energy: float) -> void:
	var r := _new(nm, false)
	Kit.box(r, "Placa", Vector3(0, 0, -0.02), Vector3(0.18, 0.18, 0.04), M("metal_dark"))
	Kit.cyl(r, "Brazo", Vector3(0, 0, 0.12), 0.02, 0.24, M("metal"), false, Vector3(90, 0, 0), 8)
	Kit.cyl(r, "Diff", Vector3(0, 0, 0.3), 0.09, 0.2, M(mk), false, Vector3(90, 0, 0), 12)
	for i in 4:
		var a := i * PI / 2.0 + PI / 4.0
		Kit.cyl(r, "Barra", Vector3(cos(a) * 0.12, sin(a) * 0.12, 0.3), 0.007, 0.26, M("metal"), false, Vector3(90, 0, 0), 6)
	Kit.torus(r, "AroA", Vector3(0, 0, 0.19), 0.13, 0.012, M("metal"), Vector3(90, 0, 0))
	Kit.torus(r, "AroB", Vector3(0, 0, 0.41), 0.13, 0.012, M("metal"), Vector3(90, 0, 0))
	Kit.omni(r, Vector3(0, 0, 0.7), col, energy * 1.1, 4.6)
	_save(r)


static func lamp_cage() -> void:
	_cage("lamp_cage", "lamp_warm", Color(1.0, 0.78, 0.45), 1.1)


static func lamp_cage_red() -> void:
	_cage("lamp_cage_red", "lamp_red", Color(1.0, 0.1, 0.06), 1.3)


# ------------------------------------------------------------------ perabot
static func locker_row() -> void:
	var r := _new("locker_row")
	Kit.box(r, "Cuerpo", Vector3(0, 0.95, 0), Vector3(1.5, 1.9, 0.5), M("metal_light"), true)
	Kit.box(r, "Atap", Vector3(0, 1.93, 0), Vector3(1.54, 0.06, 0.54), M("metal_dark"))
	for i in 3:
		var x := -0.5 + i * 0.5
		if i == 1:
			var h := Kit.node3d(r, "PintuTerbuka", Vector3(x - 0.23, 0.95, 0.27), Vector3(0, -74, 0))
			Kit.box(h, "Daun", Vector3(0.23, 0, 0), Vector3(0.46, 1.84, 0.03), M("metal_dark"))
			Kit.box(h, "Gagang", Vector3(0.4, 0, 0.03), Vector3(0.04, 0.18, 0.03), M("metal"))
			Kit.box(r, "Rongga", Vector3(x, 0.95, 0.2), Vector3(0.42, 1.8, 0.08), M("black"))
		else:
			Kit.box(r, "Pintu", Vector3(x, 0.95, 0.255), Vector3(0.46, 1.84, 0.03), M("metal_dark"))
			Kit.box(r, "Gagang", Vector3(x + 0.15, 0.95, 0.285), Vector3(0.04, 0.18, 0.03), M("metal"))
			for j in 4:
				Kit.box(r, "Ventil", Vector3(x, 1.62 + j * 0.06, 0.275), Vector3(0.3, 0.018, 0.01), M("black"))
			Kit.box(r, "Etiket", Vector3(x, 1.8, 0.275), Vector3(0.2, 0.07, 0.004), M("paper"))
	_save(r)


static func diving_suit() -> void:
	var r := _new("diving_suit", false)
	Kit.capsule(r, "Torso", Vector3(0, 1.15, 0), 0.22, 0.8, M("rubber_y"))
	Kit.capsule(r, "PernaA", Vector3(-0.1, 0.55, 0), 0.1, 0.8, M("rubber_y"))
	Kit.capsule(r, "PernaB", Vector3(0.1, 0.55, 0), 0.1, 0.8, M("rubber_y"))
	Kit.capsule(r, "LenganA", Vector3(-0.3, 1.15, 0), 0.07, 0.7, M("rubber_y"), Vector3(0, 0, 8))
	Kit.capsule(r, "LenganB", Vector3(0.3, 1.15, 0), 0.07, 0.7, M("rubber_y"), Vector3(0, 0, -8))
	Kit.sph(r, "Helm", Vector3(0, 1.75, 0), 0.2, M("rust"))
	Kit.sph(r, "Visor", Vector3(0, 1.75, 0.13), 0.1, M("glass_dirty"))
	Kit.torus(r, "Kerah", Vector3(0, 1.55, 0), 0.22, 0.03, M("metal"))
	Kit.box(r, "Tabung", Vector3(0, 1.2, -0.27), Vector3(0.3, 0.5, 0.14), M("metal_dark"))
	Kit.box(r, "SepatuA", Vector3(-0.1, 0.06, 0.05), Vector3(0.14, 0.12, 0.3), M("black"))
	Kit.box(r, "SepatuB", Vector3(0.1, 0.06, 0.05), Vector3(0.14, 0.12, 0.3), M("black"))
	Kit.pipe(r, "Selang", Vector3(0.1, 1.55, -0.2), Vector3(0.4, 0.5, -0.1), 0.025, M("black"))
	_save(r)


static func desk_guard() -> void:
	var r := _new("desk_guard")
	Kit.box(r, "Meja", Vector3(0, 0.96, 0), Vector3(2.2, 0.06, 0.8), M("metal_dark"), true)
	Kit.box(r, "Depan", Vector3(0, 0.46, 0.37), Vector3(2.2, 0.9, 0.06), M("wall_dark"), true)
	Kit.box(r, "SisiA", Vector3(-1.08, 0.46, 0), Vector3(0.06, 0.9, 0.78), M("wall_dark"), true)
	Kit.box(r, "Laci", Vector3(0.7, 0.46, -0.02), Vector3(0.7, 0.86, 0.7), M("metal_light"), true)
	for i in 3:
		Kit.box(r, "LaciMuka", Vector3(0.7, 0.2 + i * 0.26, 0.335), Vector3(0.62, 0.22, 0.02), M("metal_dark"))
		Kit.box(r, "Gagang", Vector3(0.7, 0.2 + i * 0.26, 0.355), Vector3(0.2, 0.025, 0.02), M("metal"))
	Kit.box(r, "Monitor", Vector3(-0.5, 1.2, -0.15), Vector3(0.56, 0.36, 0.04), M("black"), false, Vector3(-8, 0, 0))
	Kit.box(r, "Layar", Vector3(-0.5, 1.2, -0.125), Vector3(0.5, 0.3, 0.01), M("screen_g"), false, Vector3(-8, 0, 0))
	Kit.box(r, "Dudukan", Vector3(-0.5, 1.02, -0.15), Vector3(0.12, 0.06, 0.12), M("black"))
	Kit.box(r, "Papan", Vector3(-0.5, 0.995, 0.15), Vector3(0.5, 0.02, 0.16), M("black"))
	Kit.box(r, "Kertas", Vector3(0.2, 1.0, 0.05), Vector3(0.28, 0.03, 0.2), M("paper"), false, Vector3(0, 14, 0))
	Kit.box(r, "Kertas2", Vector3(0.28, 1.02, 0.08), Vector3(0.26, 0.012, 0.19), M("paper"), false, Vector3(0, -8, 0))
	Kit.cyl(r, "Gelas", Vector3(0.9, 1.03, 0.2), 0.04, 0.1, M("metal"))
	_save(r)


static func radio_charger() -> void:
	var r := _new("radio_charger", false)
	Kit.box(r, "Rak", Vector3(0, 0, 0.12), Vector3(1.3, 0.05, 0.26), M("metal_dark"))
	Kit.box(r, "Punggung", Vector3(0, 0.2, 0.01), Vector3(1.3, 0.4, 0.02), M("black"))
	for i in 5:
		var x := -0.5 + i * 0.25
		if i == 3:
			continue
		Kit.box(r, "Radio", Vector3(x, 0.14, 0.1), Vector3(0.09, 0.22, 0.06), M("black"))
		Kit.cyl(r, "Antena", Vector3(x + 0.03, 0.32, 0.1), 0.008, 0.18, M("black"), false, Vector3.ZERO, 6)
		Kit.box(r, "LED", Vector3(x, 0.2, 0.135), Vector3(0.02, 0.02, 0.005), M("led_g") if i != 1 else M("led_r"))
	Kit.box(r, "Steker", Vector3(0.5, 0.06, 0.12), Vector3(0.1, 0.06, 0.1), M("metal"))
	_save(r)


static func chair() -> void:
	var r := _new("chair", false)
	Kit.cyl(r, "Tiang", Vector3(0, 0.27, 0), 0.03, 0.46, M("metal"), false, Vector3.ZERO, 8)
	Kit.cyl(r, "Pegas", Vector3(0, 0.46, 0), 0.05, 0.12, M("black"), false, Vector3.ZERO, 8)
	for i in 5:
		var a := i * TAU / 5.0
		Kit.box(r, "Kaki", Vector3(cos(a) * 0.17, 0.07, sin(a) * 0.17), Vector3(0.34, 0.03, 0.045), M("black"), false, Vector3(0, -a * 180.0 / PI, 0))
		Kit.cyl(r, "Roda", Vector3(cos(a) * 0.32, 0.035, sin(a) * 0.32), 0.035, 0.04, M("black"), false, Vector3(0, 0, 90), 8)
	Kit.box(r, "Dudukan", Vector3(0, 0.55, 0), Vector3(0.46, 0.08, 0.44), M("cloth"))
	Kit.box(r, "BaseDudukan", Vector3(0, 0.505, 0), Vector3(0.38, 0.02, 0.36), M("black"))
	Kit.box(r, "Sandaran", Vector3(0, 0.88, -0.21), Vector3(0.44, 0.46, 0.07), M("cloth"), false, Vector3(-8, 0, 0))
	Kit.box(r, "SandaranRangka", Vector3(0, 0.62, -0.215), Vector3(0.06, 0.3, 0.04), M("black"), false, Vector3(-8, 0, 0))
	Kit.box(r, "Kepala", Vector3(0, 1.2, -0.24), Vector3(0.28, 0.14, 0.06), M("cloth"), false, Vector3(-8, 0, 0))
	for sx in [-1, 1]:
		Kit.box(r, "SandaranTangan", Vector3(sx * 0.25, 0.73, 0.0), Vector3(0.05, 0.03, 0.3), M("black"))
		Kit.box(r, "PenyanggaTangan", Vector3(sx * 0.25, 0.64, -0.12), Vector3(0.03, 0.18, 0.03), M("black"))
	_save(r)


static func bunk_stool() -> void:
	var r := _new("bunk_stool")
	Kit.cyl(r, "Dudukan", Vector3(0, 0.45, 0), 0.22, 0.06, M("metal_dark"), true, Vector3.ZERO, 12)
	for i in 3:
		var a := i * TAU / 3.0
		Kit.cyl(r, "Kaki", Vector3(cos(a) * 0.14, 0.22, sin(a) * 0.14), 0.02, 0.44, M("metal"), false, Vector3.ZERO, 6)
	_save(r)


static func console_seg() -> void:
	var r := _new("console_seg")
	Kit.box(r, "Dasar", Vector3(0, 0.4, 0), Vector3(1.6, 0.8, 0.8), M("wall_dark"), true)
	Kit.box(r, "Rodape", Vector3(0, 0.06, 0.02), Vector3(1.62, 0.12, 0.8), M("black"))
	for i in 4:
		Kit.box(r, "Sambungan", Vector3(-0.6 + i * 0.4, 0.4, 0.403), Vector3(0.012, 0.66, 0.006), M("black"))
	for i in 3:
		Kit.box(r, "Ventilasi", Vector3(0.55, 0.3 + i * 0.05, 0.404), Vector3(0.3, 0.014, 0.006), M("black"))
	Kit.box(r, "Panel", Vector3(0, 0.95, 0.12), Vector3(1.6, 0.05, 0.62), M("metal_dark"), false, Vector3(-18, 0, 0))
	Kit.box(r, "BordaPanel", Vector3(0, 0.82, 0.4), Vector3(1.62, 0.05, 0.04), M("metal"))
	for sx in [-0.4, 0.4]:
		Kit.box(r, "Pescoco", Vector3(sx, 1.03, -0.15), Vector3(0.06, 0.22, 0.05), M("black"), false, Vector3(-10, 0, 0))
		Kit.box(r, "BasePesc", Vector3(sx, 0.98, -0.12), Vector3(0.22, 0.03, 0.16), M("black"))
	Kit.box(r, "Layar1", Vector3(-0.4, 1.19, -0.15), Vector3(0.66, 0.38, 0.04), M("black"), false, Vector3(-70, 0, 0))
	Kit.box(r, "Layar1E", Vector3(-0.4, 1.19, -0.13), Vector3(0.58, 0.3, 0.01), M("screen_b"), false, Vector3(-70, 0, 0))
	Kit.box(r, "Layar2", Vector3(0.4, 1.19, -0.15), Vector3(0.66, 0.38, 0.04), M("black"), false, Vector3(-70, 0, 0))
	Kit.box(r, "Layar2E", Vector3(0.4, 1.19, -0.13), Vector3(0.58, 0.3, 0.01), M("screen_g"), false, Vector3(-70, 0, 0))
	for i in 12:
		var c: Material = [M("led_g"), M("led_a"), M("led_r")][Kit.rng.randi() % 3]
		Kit.box(r, "Botao", Vector3(-0.65 + i * 0.118, 0.93, 0.24), Vector3(0.05, 0.02, 0.05), c, false, Vector3(-18, 0, 0))
	for i in 4:
		Kit.box(r, "Alavanca", Vector3(-0.2 + i * 0.15, 0.96, 0.33), Vector3(0.025, 0.05, 0.08), M("metal"), false, Vector3(-18, 0, 0))
	Kit.box(r, "Teclado", Vector3(-0.55, 0.952, 0.05), Vector3(0.46, 0.025, 0.16), M("black"), false, Vector3(-18, 0, 0))
	for i in 3:
		Kit.box(r, "Teclas", Vector3(-0.55, 0.970, 0.0 + i * 0.045), Vector3(0.42, 0.012, 0.03), M("metal_light"), false, Vector3(-18, 0, 0))
	Kit.pipe(r, "CaboT1", Vector3(0.3, 0.9, -0.3), Vector3(0.38, 0.0, -0.46), 0.02, M("black"))
	Kit.pipe(r, "CaboT2", Vector3(-0.2, 0.9, -0.3), Vector3(-0.12, 0.0, -0.5), 0.02, M("black"))
	_save(r)


static func _crate(nm: String, size: Vector3, matkey: String) -> void:
	var r := _new(nm)
	var s := size
	Kit.box(r, "Corpo", Vector3(0, s.y / 2, 0), s, M(matkey), true)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			Kit.box(r, "Pilar", Vector3(sx * (s.x / 2 - 0.04), s.y / 2, sz * (s.z / 2 - 0.04)), Vector3(0.09, s.y + 0.03, 0.09), M("metal_dark"))
	Kit.box(r, "FitaA", Vector3(0, s.y + 0.01, 0), Vector3(s.x + 0.02, 0.03, 0.14), M("metal_dark"))
	Kit.box(r, "FitaB", Vector3(0, s.y * 0.5, s.z / 2 + 0.008), Vector3(0.18, s.y * 0.9, 0.012), M("metal_dark"))
	Kit.box(r, "Etiket", Vector3(s.x * 0.22, s.y * 0.65, s.z / 2 + 0.012), Vector3(0.28, 0.16, 0.006), M("paper"))
	Kit.decal(r, Vector3(0, s.y * 0.3, s.z / 2), Vector3(0, 0, 1), Vector2(s.x * 0.9, s.y * 0.6), "streak", 0.0, Color(1, 1, 1, 0.8))
	_save(r)


static func crate_s() -> void:
	_crate("crate_s", Vector3(1.0, 1.0, 1.0), "yellow")


static func crate_m() -> void:
	_crate("crate_m", Vector3(1.6, 1.2, 1.2), "rust")


static func crate_l() -> void:
	_crate("crate_l", Vector3(2.4, 1.6, 1.6), "metal_light")


static func barrel() -> void:
	var r := _new("barrel")
	Kit.cyl(r, "Corpo", Vector3(0, 0.45, 0), 0.3, 0.9, M("yellow"), true, Vector3.ZERO, 16)
	for y in [0.15, 0.45, 0.75]:
		Kit.cyl(r, "Aro", Vector3(0, y, 0), 0.31, 0.035, M("metal_dark"), false, Vector3.ZERO, 16)
	Kit.cyl(r, "Tampa", Vector3(0, 0.91, 0), 0.26, 0.03, M("black"), false, Vector3.ZERO, 16)
	Kit.cyl(r, "Sumbat", Vector3(0.1, 0.94, 0.05), 0.05, 0.04, M("metal"), false, Vector3.ZERO, 8)
	_save(r)


static func rack_equip() -> void:
	var r := _new("rack_equip")
	Kit.box(r, "Corpo", Vector3(0, 1.05, 0), Vector3(0.7, 2.1, 0.9), M("metal_dark"), true)
	Kit.box(r, "Muka", Vector3(0, 1.05, 0.455), Vector3(0.64, 2.0, 0.02), M("black"))
	for i in 12:
		Kit.box(r, "Unit", Vector3(0, 0.22 + i * 0.16, 0.47), Vector3(0.58, 0.12, 0.012), M("metal_light"))
		var lm: Material = M("led_g") if Kit.rng.randf() > 0.25 else M("led_a")
		if i == 7:
			lm = M("led_r")
		Kit.box(r, "LED", Vector3(0.22, 0.22 + i * 0.16, 0.48), Vector3(0.025, 0.025, 0.008), lm)
		Kit.box(r, "Ventil", Vector3(-0.1, 0.22 + i * 0.16, 0.48), Vector3(0.3, 0.02, 0.006), M("black"))
	for i in 4:
		Kit.pipe(r, "Cabo", Vector3(-0.2 + i * 0.1, 2.1, 0.3), Vector3(-0.2 + i * 0.1, 2.5, 0.3), 0.025, M("black"))
	_save(r)


static func workbench() -> void:
	var r := _new("workbench")
	Kit.box(r, "Tampo", Vector3(0, 0.92, 0), Vector3(2.2, 0.08, 0.8), M("metal_dark"), true)
	Kit.box(r, "Alas", Vector3(0, 0.18, 0), Vector3(2.1, 0.04, 0.7), M("metal_light"), true)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			Kit.box(r, "Pe", Vector3(sx * 1.02, 0.45, sz * 0.34), Vector3(0.07, 0.9, 0.07), M("yellow"), true)
	Kit.box(r, "Papan", Vector3(0, 1.75, -0.4), Vector3(2.2, 1.0, 0.03), M("metal_light"))
	for i in 9:
		var h := 0.15 + Kit.rng.randf() * 0.35
		Kit.box(r, "Alat", Vector3(-0.95 + i * 0.24, 1.75 + Kit.rng.randf_range(-0.2, 0.2), -0.37), Vector3(0.04, h, 0.02), M("black"), false, Vector3(0, 0, Kit.rng.randf_range(-15, 15)))
	Kit.box(r, "Catok", Vector3(0.75, 1.04, 0.15), Vector3(0.18, 0.16, 0.14), M("metal"))
	Kit.box(r, "Kunci", Vector3(-0.3, 0.97, 0.1), Vector3(0.45, 0.02, 0.05), M("metal"), false, Vector3(0, 20, 0))
	Kit.cyl(r, "Kaleng", Vector3(-0.8, 1.0, 0.2), 0.05, 0.12, M("rust"), false, Vector3.ZERO, 8)
	Kit.box(r, "Kotak", Vector3(0.1, 0.3, 0), Vector3(0.5, 0.22, 0.4), M("yellow"))
	_save(r)


static func motor_block() -> void:
	var r := _new("motor_block")
	var m := M("metal_dark")
	Kit.box(r, "Trilho", Vector3(0, 3.2, 0), Vector3(5.2, 0.2, 0.22), M("metal"))
	Kit.box(r, "Troli", Vector3(0, 3.0, 0), Vector3(0.6, 0.22, 0.5), M("yellow"))
	Kit.cyl(r, "Rante", Vector3(0, 2.4, 0), 0.03, 1.0, M("black"), false, Vector3.ZERO, 6)
	Kit.cyl(r, "Rante2", Vector3(0.2, 2.4, 0), 0.03, 1.0, M("black"), false, Vector3.ZERO, 6)
	Kit.cyl(r, "Corpo", Vector3(0, 1.45, 0), 0.55, 1.6, M("wall_c"), true, Vector3(0, 0, 90), 24)
	for i in 9:
		Kit.cyl(r, "Sirip", Vector3(-0.64 + i * 0.16, 1.45, 0), 0.6, 0.04, m, false, Vector3(0, 0, 90), 24)
	Kit.cyl(r, "TutupA", Vector3(-0.9, 1.45, 0), 0.45, 0.25, m, false, Vector3(0, 0, 90), 20)
	Kit.cyl(r, "Poros", Vector3(1.05, 1.45, 0), 0.12, 0.6, M("metal"), false, Vector3(0, 0, 90), 12)
	Kit.box(r, "Caixa", Vector3(0, 2.0, 0), Vector3(0.5, 0.25, 0.4), M("black"))
	Kit.box(r, "Placa", Vector3(0, 0.82, 0), Vector3(1.4, 0.06, 0.9), m)
	Kit.cyl(r, "Pe1", Vector3(-0.5, 1.12, 0.3), 0.04, 0.6, M("metal"), false, Vector3.ZERO, 6)
	Kit.cyl(r, "Pe2", Vector3(0.5, 1.12, -0.3), 0.04, 0.6, M("metal"), false, Vector3.ZERO, 6)
	Kit.box(r, "Etiket", Vector3(0, 1.45, 0.57), Vector3(0.3, 0.14, 0.01), M("yellow"), false, Vector3(0, 0, 0))
	Kit.decal(r, Vector3(0.2, 1.0, 0.55), Vector3(0, 0, 1), Vector2(1.0, 0.6), "stain", 10.0)
	_save(r)


static func valve_wheel() -> void:
	var r := _new("valve_wheel", false)
	Kit.torus(r, "Aro", Vector3.ZERO, 0.3, 0.028, M("yellow"), Vector3(90, 0, 0))
	Kit.cyl(r, "Cubo", Vector3.ZERO, 0.06, 0.1, M("metal"), false, Vector3(90, 0, 0), 10)
	for i in 4:
		Kit.box(r, "Raio", Vector3.ZERO, Vector3(0.58, 0.024, 0.024), M("yellow"), false, Vector3(0, 0, i * 45))
	_save(r)


static func valve_stem() -> void:
	var r := _new("valve_stem")
	Kit.cyl(r, "Base", Vector3(0, 0.05, 0), 0.3, 0.1, M("metal_dark"), true, Vector3.ZERO, 14)
	Kit.cyl(r, "Corpo", Vector3(0, 0.55, 0), 0.16, 1.0, M("wall_c"), true, Vector3.ZERO, 14)
	Kit.cyl(r, "Flange", Vector3(0, 1.05, 0), 0.22, 0.08, M("metal_dark"), false, Vector3.ZERO, 14)
	Kit.box(r, "Haste", Vector3(0, 1.3, 0), Vector3(0.07, 0.4, 0.07), M("metal"))
	Kit.cyl(r, "Manometro", Vector3(0, 0.75, 0.17), 0.1, 0.05, M("metal_light"), false, Vector3(90, 0, 0), 14)
	Kit.cyl(r, "MostradorM", Vector3(0, 0.75, 0.2), 0.085, 0.01, M("screen_a"), false, Vector3(90, 0, 0), 14)
	_save(r)


static func cabinet_power() -> void:
	var r := _new("cabinet_power")
	Kit.box(r, "Corpo", Vector3(0, 1.0, 0), Vector3(1.0, 2.0, 0.5), M("metal_light"), true)
	Kit.box(r, "PortaA", Vector3(-0.24, 1.0, 0.255), Vector3(0.46, 1.9, 0.02), M("metal_dark"))
	Kit.box(r, "PortaB", Vector3(0.24, 1.0, 0.255), Vector3(0.46, 1.9, 0.02), M("metal_dark"))
	Kit.box(r, "Alca", Vector3(0.05, 1.0, 0.27), Vector3(0.03, 0.14, 0.03), M("metal"))
	Kit.box(r, "Perigo", Vector3(-0.24, 1.55, 0.268), Vector3(0.3, 0.3, 0.006), M("hazard"))
	for i in 5:
		var lm: Material = M("led_g") if i != 3 else M("led_r")
		Kit.box(r, "LED", Vector3(0.1 + i * 0.07, 1.78, 0.27), Vector3(0.025, 0.025, 0.008), lm)
	Kit.box(r, "Etiket", Vector3(0.24, 1.55, 0.268), Vector3(0.3, 0.12, 0.006), M("paper"))
	for i in 3:
		Kit.cyl(r, "Conduite", Vector3(-0.3 + i * 0.3, 2.3, -0.1), 0.035, 0.6, M("metal_dark"), false, Vector3.ZERO, 8)
	_save(r)


static func terminal_rec() -> void:
	var r := _new("terminal_rec")
	Kit.box(r, "Pedestal", Vector3(0, 0.5, 0), Vector3(0.7, 1.0, 0.5), M("wall_dark"), true)
	Kit.box(r, "Tampo", Vector3(0, 1.04, 0.05), Vector3(0.76, 0.06, 0.56), M("metal_dark"), false, Vector3(-12, 0, 0))
	Kit.box(r, "Tela", Vector3(0, 1.45, -0.12), Vector3(0.7, 0.45, 0.05), M("black"), false, Vector3(-14, 0, 0))
	Kit.box(r, "TelaE", Vector3(0, 1.45, -0.09), Vector3(0.62, 0.37, 0.01), M("screen_g"), false, Vector3(-14, 0, 0))
	Kit.box(r, "Leitor", Vector3(0.22, 1.1, 0.2), Vector3(0.14, 0.04, 0.1), M("black"), false, Vector3(-12, 0, 0))
	Kit.box(r, "LeitorLED", Vector3(0.22, 1.125, 0.2), Vector3(0.02, 0.01, 0.02), M("led_a"))
	Kit.box(r, "Teclado", Vector3(-0.1, 1.1, 0.22), Vector3(0.36, 0.02, 0.14), M("black"), false, Vector3(-12, 0, 0))
	_save(r)


static func _tank(nm: String, rad: float, h: float) -> void:
	var r := _new(nm)
	Kit.cyl(r, "Base", Vector3(0, 0.15, 0), rad + 0.25, 0.3, M("metal_dark"), true, Vector3.ZERO, 24)
	for i in 8:
		var a := i * TAU / 8.0
		Kit.cyl(r, "Parafuso", Vector3(cos(a) * (rad + 0.14), 0.33, sin(a) * (rad + 0.14)), 0.035, 0.08, M("metal"), false, Vector3.ZERO, 6)
	Kit.cyl(r, "Liquido", Vector3(0, 0.3 + h * 0.46, 0), rad - 0.03, h * 0.9, M("liquid"), false, Vector3.ZERO, 40)
	Kit.cyl(r, "Vidro", Vector3(0, 0.3 + h * 0.5, 0), rad, h, M("glass"), true, Vector3.ZERO, 40)
	Kit.cyl(r, "Tampa", Vector3(0, 0.3 + h + 0.1, 0), rad + 0.15, 0.2, M("metal_dark"), false, Vector3.ZERO, 24)
	for t in 3:
		Kit.torus(r, "Aro", Vector3(0, 0.55 + (h - 0.4) * t / 2.0, 0), rad + 0.03, 0.025, M("metal"))
	for i in 3:
		var a2 := i * TAU / 3.0 + 0.5
		Kit.pipe(r, "Cano", Vector3(cos(a2) * rad * 0.5, 0.3 + h + 0.2, sin(a2) * rad * 0.5), Vector3(cos(a2) * rad * 0.5, 4.6, sin(a2) * rad * 0.5), 0.07, M("metal_dark"))
	Kit.box(r, "Caixa", Vector3(0, 0.45, rad + 0.28), Vector3(0.4, 0.3, 0.12), M("black"))
	Kit.box(r, "CaixaLED", Vector3(0.1, 0.5, rad + 0.35), Vector3(0.04, 0.04, 0.01), M("led_g"))
	Kit.omni(r, Vector3(0, 0.3 + h * 0.5, 0), Color(0.3, 1.0, 0.8), 0.9, rad * 2.4 + 2.0)
	_save(r)


static func tank_s() -> void:
	_tank("tank_s", 0.8, 2.2)


static func tank_m() -> void:
	_tank("tank_m", 1.3, 3.2)


static func tank_l() -> void:
	_tank("tank_l", 2.0, 3.9)


## tangki besar terlepas dari fondasi: pondasi tersisa + badan miring, kaca pecah
static func tank_l_broken() -> void:
	var r := _new("tank_l_broken")
	var rad := 2.0
	Kit.cyl(r, "Base", Vector3(0, 0.15, 0), rad + 0.25, 0.3, M("metal_dark"), true, Vector3.ZERO, 24)
	for i in 8:
		var a := i * TAU / 8.0
		var ang := Vector3(Kit.rng.randf_range(-25, 25), 0, Kit.rng.randf_range(-35, 35))
		Kit.cyl(r, "ParafusoTarik", Vector3(cos(a) * (rad + 0.14), 0.45, sin(a) * (rad + 0.14)), 0.04, 0.35, M("metal"), false, ang, 6)
	var t := Kit.node3d(r, "Badan", Vector3(1.1, 0.84, 0.3), Vector3(0, 0, -17))
	Kit.cyl(t, "Tampa", Vector3(0, 4.05, 0), rad + 0.15, 0.2, M("metal_dark"), true, Vector3.ZERO, 24)
	Kit.cyl(t, "Dasar", Vector3(0, 0.05, 0), rad + 0.15, 0.2, M("metal_dark"), false, Vector3.ZERO, 24)
	# kaca: potongan panel melengkung (pecah, sebagian)
	var np := 22
	for i in np:
		var a := i * TAU / float(np)
		if i >= 5 and i <= 8:
			continue  # lubang pecahan
		var hh := 3.7 if i % 4 != 0 else Kit.rng.randf_range(1.6, 3.2)
		Kit.box(t, "Panel", Vector3(cos(a) * rad, 0.15 + hh / 2.0, sin(a) * rad), Vector3(0.05, hh, rad * TAU / float(np) * 1.02), M("glass_dirty"), false, Vector3(0, -a * 180.0 / PI, 0))
	for t2 in 3:
		Kit.torus(t, "Aro", Vector3(0, 0.6 + t2 * 1.6, 0), rad + 0.03, 0.03, M("metal"))
	Kit.cyl(t, "Isi", Vector3(0, 0.1 + 1.3, 0), rad * 0.55, 2.6, M("metal_dark"), true, Vector3.ZERO, 16)
	for i in 3:
		var a2 := i * TAU / 3.0 + 0.7
		Kit.pipe(t, "CanoRompido", Vector3(cos(a2) * 1.0, 4.2, sin(a2) * 1.0), Vector3(cos(a2) * 1.2 + 0.5, 5.2, sin(a2) * 1.2 - 0.3), 0.07, M("metal_dark"))
	Kit.omni(r, Vector3(0.5, 2.0, 0.3), Color(1.0, 0.1, 0.05), 1.4, 7.0)
	_save(r)


static func pump_main() -> void:
	var r := _new("pump_main")
	Kit.cyl(r, "Plinto", Vector3(0, 0.3, 0), 2.7, 0.6, M("concrete"), true, Vector3.ZERO, 28)
	Kit.cyl(r, "Corpo", Vector3(0, 2.8, 0), 1.8, 4.4, M("wall_c"), true, Vector3.ZERO, 28)
	for y in [1.0, 2.4, 3.8, 5.0]:
		Kit.cyl(r, "Flange", Vector3(0, y, 0), 1.95, 0.16, M("metal_dark"), false, Vector3.ZERO, 28)
		for i in 12:
			var a := i * TAU / 12.0
			Kit.cyl(r, "Bolt", Vector3(cos(a) * 1.85, y + 0.1, sin(a) * 1.85), 0.05, 0.08, M("metal"), false, Vector3.ZERO, 6)
	Kit.cyl(r, "Motor", Vector3(0, 5.8, 0), 1.2, 1.6, M("yellow"), true, Vector3.ZERO, 24)
	for i in 8:
		Kit.cyl(r, "SiripM", Vector3(0, 5.15 + i * 0.2, 0), 1.26, 0.04, M("metal_dark"), false, Vector3.ZERO, 24)
	Kit.cyl(r, "Topo", Vector3(0, 6.7, 0), 0.7, 0.25, M("metal"), false, Vector3.ZERO, 20)
	# tabrakan tetap sama seperti bentuk lama (mesh bantu langsung dibuang, shape-nya tertinggal)
	for sx in [-1, 1]:
		Kit.cyl(r, "Kol", Vector3(sx * 3.3, 1.6, 0), 0.65, 3.0, M("metal_light"), true, Vector3(0, 0, 90), 20).free()
		Kit.cyl(r, "Kol", Vector3(sx * 4.75, 0.8, 0), 0.65, 1.6, M("metal_light"), true, Vector3.ZERO, 20).free()
		Kit.pipe_path(r, "Entrada", [Vector3(sx * 1.7, 1.6, 0), Vector3(sx * 4.75, 1.6, 0), Vector3(sx * 4.75, 0.0, 0)], 0.65, M("metal_light"), false, 1.7)
		Kit.flange(r, Vector3(sx * 1.84, 1.6, 0), Vector3.RIGHT, 0.65)
		Kit.flange(r, Vector3(sx * 4.75, 0.09, 0), Vector3.UP, 0.7)
	Kit.cyl(r, "Kol", Vector3(0, 1.6, 3.0), 0.5, 2.4, M("metal_light"), true, Vector3(90, 0, 0), 20).free()
	Kit.cyl(r, "Kol", Vector3(0, 0.8, 4.2), 0.5, 1.6, M("metal_light"), true, Vector3.ZERO, 20).free()
	Kit.pipe_path(r, "Saida", [Vector3(0, 1.6, 1.7), Vector3(0, 1.6, 4.2), Vector3(0, 0.0, 4.2)], 0.5, M("metal_light"), false, 1.8)
	Kit.flange(r, Vector3(0, 1.6, 1.86), Vector3.BACK, 0.5)
	Kit.flange(r, Vector3(0, 0.09, 4.2), Vector3.UP, 0.55)
	for i in 3:
		Kit.cyl(r, "Manometro", Vector3(-1.0 + i * 1.0, 3.3, 1.83), 0.17, 0.06, M("metal_light"), false, Vector3(90, 0, 0), 16)
		Kit.cyl(r, "MostradorM", Vector3(-1.0 + i * 1.0, 3.3, 1.87), 0.145, 0.01, M("screen_a") if i != 1 else M("screen_r"), false, Vector3(90, 0, 0), 16)
	Kit.box(r, "Placa", Vector3(0, 2.0, 1.82), Vector3(0.9, 0.4, 0.04), M("paper"))
	Kit.decal(r, Vector3(-1.2, 2.0, 1.8), Vector3(0, 0, 1), Vector2(1.6, 3.0), "streak", 0.0)
	_save(r)


static func safe_body() -> void:
	var r := _new("safe_body")
	Kit.box(r, "Topo", Vector3(0, 2.15, 0), Vector3(2.0, 0.1, 0.9), M("metal_dark"), true)
	Kit.box(r, "Base", Vector3(0, 0.05, 0), Vector3(2.0, 0.1, 0.9), M("metal_dark"), true)
	Kit.box(r, "LadoA", Vector3(-0.95, 1.1, 0), Vector3(0.1, 2.0, 0.9), M("metal_dark"), true)
	Kit.box(r, "LadoB", Vector3(0.95, 1.1, 0), Vector3(0.1, 2.0, 0.9), M("metal_dark"), true)
	Kit.box(r, "Fundo", Vector3(0, 1.1, -0.4), Vector3(1.8, 2.0, 0.1), M("metal_light"), true)
	Kit.box(r, "LampuDalam", Vector3(0, 2.05, -0.1), Vector3(1.6, 0.04, 0.12), M("lamp_warm"))
	Kit.omni(r, Vector3(0, 1.9, 0.2), Color(1.0, 0.85, 0.6), 0.9, 3.2)
	Kit.box(r, "Prateleira", Vector3(0, 1.1, -0.05), Vector3(1.8, 0.04, 0.7), M("metal"))
	Kit.box(r, "MolduraTopo", Vector3(0, 2.14, 0.43), Vector3(2.0, 0.12, 0.08), M("metal"))
	Kit.box(r, "MolduraBase", Vector3(0, 0.06, 0.43), Vector3(2.0, 0.12, 0.08), M("metal"))
	Kit.box(r, "MolduraE", Vector3(-0.96, 1.1, 0.43), Vector3(0.12, 2.2, 0.08), M("metal"))
	Kit.box(r, "MolduraD", Vector3(0.96, 1.1, 0.43), Vector3(0.12, 2.2, 0.08), M("metal"))
	Kit.box(r, "Etiket", Vector3(0.6, 2.2, 0.47), Vector3(0.4, 0.06, 0.006), M("paper"))
	_save(r)


static func _safe_door(nm: String, open: bool) -> void:
	var r := _new(nm, not open)
	var g := Kit.node3d(r, "Porta", Vector3(-0.95, 1.1, 0.46), Vector3(0, -104 if open else 0, 0)) if open else r
	var off := Vector3(0.95, 0, 0) if open else Vector3(0, 1.1, 0.5)
	if open:
		Kit.box(g, "Folha", off, Vector3(1.8, 2.0, 0.14), M("metal_dark"))
		Kit.torus(g, "Roda", off + Vector3(0, 0, 0.1), 0.26, 0.025, M("metal"), Vector3(90, 0, 0))
		Kit.box(g, "Leitor", off + Vector3(0.6, 0.5, 0.08), Vector3(0.16, 0.22, 0.03), M("black"))
		Kit.box(g, "LeitorLED", off + Vector3(0.6, 0.58, 0.1), Vector3(0.04, 0.04, 0.01), M("led_g"))
	else:
		Kit.box(g, "Folha", off, Vector3(1.8, 2.0, 0.14), M("metal_dark"), true)
		Kit.torus(g, "Roda", off + Vector3(0, 0, 0.1), 0.26, 0.025, M("metal"), Vector3(90, 0, 0))
		Kit.cyl(g, "Cubo", off + Vector3(0, 0, 0.1), 0.07, 0.1, M("metal"), false, Vector3(90, 0, 0), 12)
		for i in 3:
			Kit.box(g, "Raio", off + Vector3(0, 0, 0.1), Vector3(0.52, 0.025, 0.025), M("metal"), false, Vector3(0, 0, i * 60))
		Kit.box(g, "Leitor", off + Vector3(0.6, 0.5, 0.08), Vector3(0.16, 0.22, 0.03), M("black"))
		Kit.box(g, "LeitorLED", off + Vector3(0.6, 0.58, 0.1), Vector3(0.04, 0.04, 0.01), M("led_r"))
		for i in 4:
			Kit.cyl(g, "Pino", off + Vector3(-0.9, -0.7 + i * 0.5, 0.08), 0.045, 0.1, M("metal"), false, Vector3(0, 0, 90), 8)
	_save(r)


static func safe_door_closed() -> void:
	_safe_door("safe_door_closed", false)


static func safe_door_open() -> void:
	_safe_door("safe_door_open", true)


static func case_hard() -> void:
	var r := _new("case_hard")
	Kit.box(r, "Corpo", Vector3(0, 0.14, 0), Vector3(0.62, 0.28, 0.42), M("case"), true)
	Kit.box(r, "Canto", Vector3(0, 0.14, 0), Vector3(0.64, 0.04, 0.44), M("metal"))
	for sx in [-1, 1]:
		Kit.box(r, "Trava", Vector3(sx * 0.18, 0.18, 0.215), Vector3(0.07, 0.06, 0.02), M("metal"))
	Kit.box(r, "Alca", Vector3(0, 0.3, 0), Vector3(0.22, 0.03, 0.05), M("black"))
	Kit.box(r, "Etiket", Vector3(0.2, 0.2, 0.22), Vector3(0.12, 0.06, 0.004), M("yellow"))
	_save(r)


const SUB_GLB := "res://assets/nadir/models/sub_mini.glb"


## Kapal selam NADIR-2: model dibuat di Blender (ASSET/KAPAL SELAM/nadir2_kapal_selam.blend),
## diekspor sebagai GLB. Modul ini menambah kolisi, noda cat, dan lampu kerja.
static func sub_mini() -> void:
	for k in ["sub_cat", "sub_karat", "sub_baja", "sub_logam"]:
		M(k)   # pastikan material .tres ada sebelum impor GLB memakainya
	var r := _new("sub_mini")
	Kit.add_box_shape(r, Vector3(0, 1.95, 0), Vector3(6.9, 2.1, 2.1))
	Kit.inst(r, SUB_GLB, Vector3.ZERO, Vector3.ZERO, "ModelBlender")
	Kit.omni(r, Vector3(1.4, 2.35, 0), Color(1.0, 0.62, 0.28), 1.3, 3.0)   # cahaya interior kokpit (terlihat lewat kaca)
	Kit.decal(r, Vector3(0.0, 1.9, 1.08), Vector3(0, 0, 1), Vector2(3.5, 1.5), "streak", 0.0, Color(1, 1, 1, 0.9))
	Kit.decal(r, Vector3(-1.5, 1.7, -1.08), Vector3(0, 0, -1), Vector2(2.5, 1.3), "stain", 20.0, Color(1, 1, 1, 0.7))
	Kit.omni(r, Vector3(1.0, 4.4, 2.0), Color(0.95, 0.93, 0.85), 1.4, 7.0)
	_save(r)


static func shelf_unit() -> void:
	var r := _new("shelf_unit")
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			Kit.box(r, "Pe", Vector3(sx * 0.98, 1.1, sz * 0.28), Vector3(0.05, 2.2, 0.05), M("metal_dark"), false)
	Kit.add_box_shape(r, Vector3(0, 1.1, 0), Vector3(2.0, 2.2, 0.6))
	for i in 4:
		Kit.box(r, "Nivel", Vector3(0, 0.2 + i * 0.6, 0), Vector3(2.0, 0.04, 0.6), M("metal_light"))
		var x := -0.8
		while x < 0.8:
			var w := Kit.rng.randf_range(0.3, 0.6)
			var h := Kit.rng.randf_range(0.2, 0.46)
			var mk: String = ["paper", "rust", "yellow", "metal_light", "black"][Kit.rng.randi() % 5]
			Kit.box(r, "Caixa", Vector3(x + w / 2, 0.22 + i * 0.6 + h / 2, Kit.rng.randf_range(-0.05, 0.05)), Vector3(w, h, Kit.rng.randf_range(0.3, 0.5)), M(mk), false, Vector3(0, Kit.rng.randf_range(-8, 8), 0))
			x += w + Kit.rng.randf_range(0.02, 0.18)
	_save(r)


static func shards() -> void:
	var r := _new("shards", false)
	for i in 22:
		var s := Kit.rng.randf_range(0.08, 0.34)
		Kit.box(r, "Estilhaco", Vector3(Kit.rng.randf_range(-0.9, 0.9), 0.012 + Kit.rng.randf() * 0.01, Kit.rng.randf_range(-0.9, 0.9)), Vector3(s, 0.008, s * Kit.rng.randf_range(0.4, 1.0)), M("glass_dirty"), false, Vector3(Kit.rng.randf_range(-6, 6), Kit.rng.randf_range(0, 180), Kit.rng.randf_range(-6, 6)))
	_save(r)


static func debris_pile() -> void:
	var r := _new("debris_pile")
	Kit.add_box_shape(r, Vector3(0, 0.3, 0), Vector3(1.4, 0.6, 1.0))
	for i in 9:
		var s := Vector3(Kit.rng.randf_range(0.3, 0.9), Kit.rng.randf_range(0.05, 0.2), Kit.rng.randf_range(0.25, 0.6))
		var mk: String = ["rust", "metal_dark", "metal_light", "yellow"][Kit.rng.randi() % 4]
		Kit.box(r, "Peca", Vector3(Kit.rng.randf_range(-0.5, 0.5), 0.06 + i * 0.055, Kit.rng.randf_range(-0.3, 0.3)), s, M(mk), false, Vector3(Kit.rng.randf_range(-22, 22), Kit.rng.randf_range(0, 180), Kit.rng.randf_range(-22, 22)))
	Kit.pipe(r, "Cano", Vector3(-0.5, 0.2, -0.2), Vector3(0.6, 0.55, 0.3), 0.07, M("yellow"))
	_save(r)


static func ladder_wall() -> void:
	var r := _new("ladder_wall", false)
	for sx in [-1, 1]:
		Kit.box(r, "Trilho", Vector3(sx * 0.22, 1.0, 0), Vector3(0.05, 2.0, 0.05), M("metal"))
	for i in 7:
		Kit.cyl(r, "Degrau", Vector3(0, 0.15 + i * 0.3, 0), 0.015, 0.44, M("metal"), false, Vector3(0, 0, 90), 6)
	_save(r)


static func fire_ext() -> void:
	var r := _new("fire_ext", false)
	Kit.cyl(r, "Corpo", Vector3(0, 0.3, 0.1), 0.08, 0.5, M("lamp_red"), false, Vector3.ZERO, 12)
	Kit.cyl(r, "Valvula", Vector3(0, 0.6, 0.1), 0.03, 0.08, M("metal"), false, Vector3.ZERO, 8)
	Kit.box(r, "Suporte", Vector3(0, 0.3, 0.0), Vector3(0.2, 0.5, 0.03), M("metal_dark"))
	_save(r)


static func med_box() -> void:
	var r := _new("med_box", false)
	Kit.box(r, "Caixa", Vector3(0, 0, 0.05), Vector3(0.4, 0.3, 0.12), M("paper"))
	Kit.box(r, "CruzA", Vector3(0, 0, 0.115), Vector3(0.18, 0.05, 0.01), M("lamp_red"))
	Kit.box(r, "CruzB", Vector3(0, 0, 0.115), Vector3(0.05, 0.18, 0.01), M("lamp_red"))
	_save(r)


static func cart() -> void:
	var r := _new("cart")
	Kit.box(r, "Plataforma", Vector3(0, 0.3, 0), Vector3(1.2, 0.05, 0.7), M("metal_dark"), true)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			Kit.cyl(r, "Roda", Vector3(sx * 0.5, 0.1, sz * 0.28), 0.1, 0.06, M("black"), false, Vector3(90, 0, 0), 12)
	Kit.box(r, "Alca", Vector3(-0.58, 0.85, 0), Vector3(0.04, 0.9, 0.6), M("metal"))
	Kit.box(r, "Caixa", Vector3(0.1, 0.52, 0), Vector3(0.6, 0.4, 0.5), M("yellow"))
	_save(r)


## nv2_: serpihan kaca tanpa tumpang tindih (sel 0,36 m, jitter kecil), sudut lebih landai agar tidak berebut kedalaman
static func nv2_shards() -> void:
	var r := _new("nv2_shards", false)
	var k := 0
	for gx in 5:
		for gz in 5:
			if (gx * 5 + gz) % 4 == 3:
				continue
			var s := Kit.rng.randf_range(0.08, 0.2)
			var cx := (gx - 2) * 0.36 + Kit.rng.randf_range(-0.02, 0.02)
			var cz := (gz - 2) * 0.36 + Kit.rng.randf_range(-0.02, 0.02)
			Kit.box(r, "Estilhaco", Vector3(cx, 0.012 + 0.0004 * k, cz), Vector3(s, 0.008, s * Kit.rng.randf_range(0.5, 1.0)), M("glass_dirty"), false, Vector3(Kit.rng.randf_range(-3, 3), Kit.rng.randf_range(0, 180), Kit.rng.randf_range(-3, 3)))
			k += 1
	_save(r)
