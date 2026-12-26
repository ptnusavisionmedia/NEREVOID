extends RefCounted

const Papan = preload("res://tools/papan_hd/papan.gd")
## Kit geometri generator Stasiun Nadir. Semua fungsi statis; dipakai oleh tools/nadir/*.gd.
## Konvensi: 1 unit = 1 m, +Y atas, +X timur, -Z utara.

const TEX := "res://assets/nadir/textures/"
const TEX3 := "res://assets/nadir_v2/textures_v3/"
const Paths = preload("res://tools/nadir_v2/paths.gd")

static var OWN: Node                # pemilik node untuk scene yang sedang dibangun
static var COL: StaticBody3D        # body collision aktif (ruang lokalnya = ruang parent mesh)
static var _col_stack: Array = []
static var _mats := {}
static var _meshes := {}
static var _shapes := {}
static var rng := RandomNumberGenerator.new()

# nama: [tekstur, tint, roughness, metallic, skala uv (1/m), kekuatan normal]
const TEXMATS := {
	"wall_a": ["panel", Color(0.74, 0.84, 0.95), 0.62, 0.15, 0.5, 0.8],
	"wall_b": ["panel", Color(0.92, 0.74, 0.48), 0.62, 0.15, 0.5, 0.8],
	"wall_c": ["panel", Color(0.50, 0.78, 0.70), 0.62, 0.15, 0.5, 0.8],
	"wall_dark": ["panel", Color(0.36, 0.40, 0.45), 0.55, 0.3, 0.5, 0.8],
	"hull": ["panel", Color(0.42, 0.50, 0.56), 0.5, 0.4, 0.4, 0.9],
	"floor_a": ["plate", Color(1.5, 1.62, 1.75), 0.45, 0.3, 0.5, 0.8],
	"floor_b": ["plate", Color(1.8, 1.55, 1.2), 0.45, 0.3, 0.5, 0.8],
	"floor_c": ["plate", Color(1.3, 1.75, 1.6), 0.4, 0.3, 0.5, 0.8],
	"floor_wet": ["plate", Color(0.55, 0.65, 0.70), 0.12, 0.5, 0.5, 1.0],
	"rubber": ["rubber", Color(2.4, 2.4, 2.4), 0.85, 0.0, 0.5, 1.0],
	"grate": ["grate", Color(1, 1, 1), 0.5, 0.7, 0.5, 1.0],
	"concrete": ["concrete", Color(0.95, 0.97, 1.0), 0.9, 0.0, 0.5, 1.0],
	"ceil": ["ceiling", Color(0.78, 0.82, 0.86), 0.8, 0.05, 0.5, 0.8],
	"metal": ["metal", Color(1, 1, 1), 0.45, 0.8, 0.5, 0.8],
	"metal_dark": ["panel", Color(0.34, 0.36, 0.40), 0.5, 0.6, 0.5, 0.8],
	"metal_light": ["panel", Color(0.55, 0.60, 0.66), 0.4, 0.6, 0.5, 0.8],
	"yellow": ["yellow", Color(1, 1, 1), 0.55, 0.3, 0.5, 1.0],
	"rust": ["rust", Color(1, 1, 1), 0.85, 0.35, 0.5, 1.0],
	"hazard": ["hazard", Color(1, 1, 1), 0.7, 0.1, 0.5, 0.5],
	"black": ["panel", Color(0.14, 0.14, 0.16), 0.6, 0.4, 0.5, 0.5],
	# kapal selam: warna vertex (kotoran, karat, alga) dikali tekstur; elemen ke-7 = pakai warna vertex
	# perabot Blender: warna datang dari warna vertex (termasuk bayangan sudut); elemen ke-8 = peta roughness
	"p_cat": ["p_cat", Color(1, 1, 1), 1.0, 0.25, 0.9, 0.7, true, true],
	"p_baja": ["p_baja", Color(1, 1, 1), 1.0, 0.75, 1.1, 0.6, true, true],
	"p_karat": ["p_karat", Color(1, 1, 1), 1.0, 0.3, 1.2, 0.9, true, true],
	"p_kayu": ["p_kayu", Color(1, 1, 1), 1.0, 0.0, 1.0, 0.8, true, true],
	"p_lunak": ["p_lunak", Color(1, 1, 1), 1.0, 0.0, 1.5, 0.7, true, true],
	"sub_cat": ["yellow", Color(0.92, 0.88, 0.8), 0.7, 0.05, 0.5, 1.0, true],
	"sub_karat": ["rust", Color(1, 1, 1), 0.88, 0.45, 0.5, 1.0, true],
	"sub_baja": ["panel", Color(0.34, 0.36, 0.40), 0.58, 0.8, 0.5, 0.8, true],
	# peta V3 (hunian, karantina, dek mesin, sarang); tekstur dari tools/nadir_v2/tekstur_v3.py
	"wall_h": ["panel", Color(0.90, 0.86, 0.72), 0.7, 0.1, 0.5, 0.7],
	"wall_r": [TEX3 + "ubin", Color(0.80, 0.90, 0.88), 0.38, 0.0, 0.5, 0.7],
	"wall_m": ["panel", Color(0.70, 0.60, 0.50), 0.62, 0.3, 0.5, 0.9],
	"wall_s": ["panel", Color(0.46, 0.36, 0.34), 0.5, 0.3, 0.5, 1.0],
	"floor_h": [TEX3 + "lino", Color(1.05, 1.02, 0.95), 0.6, 0.0, 0.5, 0.6],
	"floor_r": [TEX3 + "ubin_lantai", Color(0.95, 1.0, 1.0), 0.32, 0.0, 0.5, 0.7],
	"floor_m": ["plate", Color(1.35, 1.2, 1.05), 0.5, 0.4, 0.5, 0.9],
	"daging": [TEX3 + "daging", Color(1, 1, 1), 0.36, 0.0, 0.5, 1.4],
	"sub_logam": ["panel", Color(0.62, 0.64, 0.68), 0.46, 1.0, 0.5, 0.8, true],
}

# bahan sederhana: nama: [albedo, roughness, metallic, emisi(Color atau null), energi, alpha]
const FLATMATS := {
	"stripe_h": [Color(0.56, 0.25, 0.17), 0.5, 0.1, null, 0.0, 1.0],
	"stripe_r": [Color(0.20, 0.52, 0.62), 0.45, 0.1, null, 0.0, 1.0],
	"stripe_m": [Color(0.80, 0.42, 0.10), 0.5, 0.1, null, 0.0, 1.0],
	"tirai": [Color(0.70, 0.80, 0.78, 0.38), 0.22, 0.0, null, 0.0, 0.38],
	"air_kolam": [Color(0.035, 0.17, 0.15, 0.80), 0.04, 0.1, Color(0.02, 0.16, 0.13), 0.35, 0.80],
	"k3_biru": [Color(0.08, 0.20, 0.62), 0.45, 0.3, null, 0.0, 1.0],
	"kain_h": [Color(0.20, 0.25, 0.27), 0.95, 0.0, null, 0.0, 1.0],
	"lamp_w": [Color(0.9, 0.95, 1.0), 0.3, 0.0, Color(0.85, 0.93, 1.0), 3.0, 1.0],
	"lamp_warm": [Color(1.0, 0.75, 0.4), 0.3, 0.0, Color(1.0, 0.7, 0.35), 3.0, 1.0],
	"lamp_cyan": [Color(0.5, 0.95, 0.85), 0.3, 0.0, Color(0.4, 0.95, 0.8), 3.0, 1.0],
	"lamp_red": [Color(1.0, 0.1, 0.05), 0.3, 0.0, Color(1.0, 0.08, 0.03), 4.0, 1.0],
	"screen_g": [Color(0.1, 0.3, 0.15), 0.3, 0.0, Color(0.2, 1.0, 0.45), 1.6, 1.0],
	"screen_b": [Color(0.05, 0.15, 0.3), 0.3, 0.0, Color(0.25, 0.6, 1.0), 1.6, 1.0],
	"screen_a": [Color(0.3, 0.2, 0.05), 0.3, 0.0, Color(1.0, 0.65, 0.2), 1.6, 1.0],
	"screen_r": [Color(0.3, 0.05, 0.05), 0.3, 0.0, Color(1.0, 0.15, 0.1), 1.8, 1.0],
	"led_g": [Color(0.1, 0.8, 0.2), 0.3, 0.0, Color(0.2, 1.0, 0.3), 3.0, 1.0],
	"led_r": [Color(0.9, 0.1, 0.1), 0.3, 0.0, Color(1.0, 0.1, 0.1), 3.0, 1.0],
	"led_a": [Color(0.9, 0.6, 0.1), 0.3, 0.0, Color(1.0, 0.6, 0.1), 3.0, 1.0],
	"glass": [Color(0.55, 0.75, 0.82, 0.16), 0.04, 0.0, null, 0.0, 0.16],
	"glass_dirty": [Color(0.45, 0.58, 0.60, 0.30), 0.15, 0.0, null, 0.0, 0.30],
	"water": [Color(0.02, 0.13, 0.17, 0.78), 0.05, 0.2, null, 0.0, 0.78],
	"liquid": [Color(0.15, 0.55, 0.45, 0.55), 0.1, 0.0, Color(0.1, 0.5, 0.4), 0.7, 0.55],
	"cloth": [Color(0.15, 0.17, 0.12), 0.95, 0.0, null, 0.0, 1.0],
	"rubber_y": [Color(0.75, 0.6, 0.08), 0.8, 0.0, null, 0.0, 1.0],
	"paper": [Color(0.75, 0.72, 0.62), 0.95, 0.0, null, 0.0, 1.0],
	"case": [Color(0.10, 0.11, 0.12), 0.5, 0.6, null, 0.0, 1.0],
	"sea": [Color(0.004, 0.02, 0.03), 1.0, 0.0, null, 0.0, 1.0],
	"stripe_a": [Color(0.62, 0.80, 0.98), 0.5, 0.1, null, 0.0, 1.0],
	"stripe_b": [Color(0.88, 0.58, 0.16), 0.5, 0.1, null, 0.0, 1.0],
	"stripe_c": [Color(0.16, 0.66, 0.50), 0.5, 0.1, null, 0.0, 1.0],
	"water_surf": [Color(0.10, 0.32, 0.38, 0.35), 0.05, 0.3, Color(0.05, 0.2, 0.25), 0.4, 0.35],
	"bubble": [Color(0.7, 0.9, 1.0, 0.22), 0.1, 0.0, Color(0.5, 0.8, 1.0), 0.4, 0.22],
	"pipe_p03": [Color(0.92, 0.72, 0.06), 0.45, 0.35, null, 0.0, 1.0],
	"wood": [Color(0.22, 0.15, 0.10), 0.85, 0.0, null, 0.0, 1.0],
	# nv2_c: cat merah panah/penahan, putih garis air dan pegangan peti, kaca pelindung uap
	"nv2_merah": [Color(0.55, 0.07, 0.05), 0.7, 0.1, null, 0.0, 1.0],
	"nv2_putih": [Color(0.88, 0.91, 0.92), 0.55, 0.1, null, 0.0, 1.0],
	"nv2_layar": [Color(0.03, 0.10, 0.16), 0.3, 0.0, Color(0.12, 0.42, 0.55), 0.55, 1.0],
	"nv2_air": [Color(0.012, 0.07, 0.095, 0.86), 0.05, 0.0, null, 0.0, 0.86],
	"nv2_uap": [Color(0.8, 0.88, 0.9, 0.35), 0.4, 0.0, null, 0.0, 0.35],
}


## model item interaksi (tools/item_hd) sebagai mesh milik scene yang sedang dibangun
static func item(parent: Node, nama: String, bagian := "utuh", pos := Vector3.ZERO, rot := Vector3.ZERO, ganti := {}, skala := Vector3.ONE) -> void:
	preload("res://scripts/game/item_model.gd").pasang(parent, nama, bagian, pos, rot, OWN, ganti, Callable(mat_item), skala)


static func mat_item(key: String) -> Material:
	return mat(key)


static func mat(key: String) -> Material:
	if _mats.has(key):
		return _mats[key]
	var m: StandardMaterial3D = StandardMaterial3D.new()
	if TEXMATS.has(key):
		var d: Array = TEXMATS[key]
		var asal: String = d[0] if String(d[0]).begins_with("res://") else TEX + d[0]
		m.albedo_texture = load(asal + "_a.png")
		m.albedo_color = d[1]
		m.roughness = d[2]
		m.metallic = d[3]
		var s: float = d[4]
		m.uv1_scale = Vector3(s, s, s)
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		var nt = load(asal + "_n.png")
		if nt != null:
			m.normal_enabled = true
			m.normal_texture = nt
			m.normal_scale = d[5]
		if d.size() > 7 and d[7]:
			m.roughness_texture = load(TEX + d[0] + "_r.png")
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		if d.size() > 6 and d[6]:
			m.vertex_color_use_as_albedo = true
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	elif FLATMATS.has(key):
		var f: Array = FLATMATS[key]
		m.albedo_color = f[0]
		m.roughness = f[1]
		m.metallic = f[2]
		if f[3] != null:
			m.emission_enabled = true
			m.emission = f[3]
			m.emission_energy_multiplier = f[4]
		if key in ["screen_g", "screen_b"]:                # layar konsol menampilkan grafik dan tabel, bukan bidang polos
			m.albedo_color = Color(0.015, 0.02, 0.025)
			m.emission_texture = load("res://assets/nadir/textures/papan/layar_pola.png")
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_triplanar_sharpness = 12.0
			m.uv1_scale = Vector3.ONE * 1.6
		if f[5] < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
			m.cull_mode = BaseMaterial3D.CULL_DISABLED if key.begins_with("glass") or key == "tirai" else BaseMaterial3D.CULL_BACK
		if key == "nv2_air":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED   # air C02 tidak menambah beban lampu pada mesh panjang
		if key == "sea":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.cull_mode = BaseMaterial3D.CULL_FRONT
	elif key in ["stain", "streak", "dirt", "crack", "peel", "rustpatch"]:
		m.albedo_texture = load(TEX + key + "_a.png")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.4
		m.metallic_specular = 0.8
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	else:
		push_error("material tidak dikenal: " + key)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Paths.mat_dir()))
	var path := Paths.mat_dir() + key + ".tres"
	ResourceSaver.save(m, path)
	var out = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)
	_mats[key] = out
	return out


# ---------------------------------------------------------------- dasar node
static func bs(rot_deg: Vector3) -> Basis:
	return Basis.from_euler(rot_deg * (PI / 180.0))


static func _own(n: Node, parent: Node) -> void:
	parent.add_child(n, true)
	n.owner = OWN


static func node3d(parent: Node, nm: String, pos := Vector3.ZERO, rot := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.name = nm
	n.transform = Transform3D(bs(rot), pos)
	_own(n, parent)
	return n


static func begin_body(parent: Node, nm: String) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = nm
	_own(b, parent)
	_col_stack.push_back(COL)
	COL = b
	return b


static func end_body() -> void:
	COL = _col_stack.pop_back()


static func _xf_in_col(parent: Node, local: Transform3D) -> Transform3D:
	var x := local
	var p := parent
	var top := COL.get_parent()
	while p != null and p != top:
		if p is Node3D:
			x = (p as Node3D).transform * x
		p = p.get_parent()
	return x


static func _shape_box(size: Vector3) -> BoxShape3D:
	var k := "b%.3f,%.3f,%.3f" % [size.x, size.y, size.z]
	if not _shapes.has(k):
		var s := BoxShape3D.new()
		s.size = size
		_shapes[k] = s
	return _shapes[k]


static func add_box_shape(parent: Node, pos: Vector3, size: Vector3, rot := Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = _shape_box(size)
	cs.transform = _xf_in_col(parent, Transform3D(bs(rot), pos))
	COL.add_child(cs, true)
	cs.owner = OWN


static func _mesh_box(size: Vector3) -> BoxMesh:
	var k := "b%.3f,%.3f,%.3f" % [size.x, size.y, size.z]
	if not _meshes.has(k):
		var m := BoxMesh.new()
		m.size = size
		_meshes[k] = m
	return _meshes[k]


# ---------------------------------------------------------------- primitif
static func box(parent: Node, nm: String, pos: Vector3, size: Vector3, m: Material, solid := false, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = _mesh_box(size)
	mi.material_override = m
	mi.transform = Transform3D(bs(rot), pos)
	_own(mi, parent)
	if solid:
		var tag := nv2_tag(m)
		if tag != "":
			nv2_tagged_shape(parent, pos, size, rot, tag)
		else:
			add_box_shape(parent, pos, size, rot)
	return mi


## nv2_: kolisi padat berbahan kaca atau kisi masuk ke badan terpisah bermeta (kaca / permukaan=kisi) di sebelah badan aktif,
## supaya ancaman (threat.md §4) dapat membedakan kaca dan permukaan langkah tanpa menandai seluruh badan ruang.
static func nv2_tag(m: Material) -> String:
	if m == null or COL == null:
		return ""
	if m == _mats.get("glass") or m == _mats.get("glass_dirty"):
		return "kaca"
	if m == _mats.get("grate"):
		return "kisi"
	return ""


static var _nv2_tagbody := {}


static func nv2_tag_body(tag: String) -> StaticBody3D:
	var key := "%d|%s" % [COL.get_instance_id(), tag]
	var body: StaticBody3D = _nv2_tagbody.get(key)
	if body == null or not is_instance_valid(body):
		body = StaticBody3D.new()
		body.name = String(COL.name) + "_" + tag
		body.transform = COL.transform
		if tag == "kaca":
			body.set_meta("kaca", true)
		else:
			body.set_meta("permukaan", tag)
		COL.get_parent().add_child(body, true)
		body.owner = OWN
		_nv2_tagbody[key] = body
	return body


static func nv2_tagged_shape(parent: Node, pos: Vector3, size: Vector3, rot: Vector3, tag: String) -> void:
	var body := nv2_tag_body(tag)
	var cs := CollisionShape3D.new()
	cs.shape = _shape_box(size)
	cs.transform = _xf_in_col(parent, Transform3D(bs(rot), pos))
	body.add_child(cs, true)
	cs.owner = OWN


static func cyl(parent: Node, nm: String, pos: Vector3, radius: float, height: float, m: Material, solid := false, rot := Vector3.ZERO, segs := 20) -> MeshInstance3D:
	var k := "c%.3f,%.3f,%d" % [radius, height, segs]
	if not _meshes.has(k):
		var cm := CylinderMesh.new()
		cm.top_radius = radius
		cm.bottom_radius = radius
		cm.height = height
		cm.radial_segments = segs
		cm.rings = 1
		_meshes[k] = cm
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = _meshes[k]
	mi.material_override = m
	mi.transform = Transform3D(bs(rot), pos)
	_own(mi, parent)
	if solid:
		var kk := "cs%.3f,%.3f" % [radius, height]
		if not _shapes.has(kk):
			var cs := CylinderShape3D.new()
			cs.radius = radius
			cs.height = height
			_shapes[kk] = cs
		var sh := CollisionShape3D.new()
		sh.shape = _shapes[kk]
		sh.transform = _xf_in_col(parent, Transform3D(bs(rot), pos))
		var tag := nv2_tag(m)
		if tag == "":
			COL.add_child(sh, true)
		else:
			sh.transform = _xf_in_col(parent, Transform3D(bs(rot), pos))
			nv2_tag_body(tag).add_child(sh, true)
		sh.owner = OWN
	return mi


static func sph(parent: Node, nm: String, pos: Vector3, radius: float, m: Material, scale_v := Vector3.ONE) -> MeshInstance3D:
	var k := "s%.3f" % radius
	if not _meshes.has(k):
		var sm := SphereMesh.new()
		sm.radius = radius
		sm.height = radius * 2.0
		sm.radial_segments = 20
		sm.rings = 10
		_meshes[k] = sm
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = _meshes[k]
	mi.material_override = m
	mi.transform = Transform3D(Basis.from_scale(scale_v), pos)
	_own(mi, parent)
	return mi


static func capsule(parent: Node, nm: String, pos: Vector3, radius: float, height: float, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var k := "k%.3f,%.3f" % [radius, height]
	if not _meshes.has(k):
		var cm := CapsuleMesh.new()
		cm.radius = radius
		cm.height = height
		cm.radial_segments = 24
		cm.rings = 8
		_meshes[k] = cm
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = _meshes[k]
	mi.material_override = m
	mi.transform = Transform3D(bs(rot), pos)
	_own(mi, parent)
	return mi


static func torus(parent: Node, nm: String, pos: Vector3, outer: float, inner: float, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var k := "t%.3f,%.3f" % [outer, inner]
	if not _meshes.has(k):
		var tm := TorusMesh.new()
		tm.outer_radius = outer + inner      # outer = jari-jari cincin, inner = jari-jari tabung
		tm.inner_radius = outer - inner
		tm.rings = 32
		tm.ring_segments = 10
		_meshes[k] = tm
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = _meshes[k]
	mi.material_override = m
	mi.transform = Transform3D(bs(rot), pos)
	_own(mi, parent)
	return mi


## pipa/silinder dari a ke b (sumbu Y lokal diarahkan a->b)
static func pipe(parent: Node, nm: String, a: Vector3, b: Vector3, r: float, m: Material, solid := false, clamps := false) -> MeshInstance3D:
	var d := b - a
	var l := d.length()
	var q := Quaternion(Vector3.UP, d.normalized()) if absf(d.normalized().dot(Vector3.UP)) < 0.9999 else (Quaternion() if d.y > 0 else Quaternion(Vector3.RIGHT, PI))
	var eul := Basis(q).get_euler() * (180.0 / PI)
	var mi := cyl(parent, nm, (a + b) * 0.5, r, l, m, solid, eul, 14)
	if clamps and l > 1.5:
		var n := int(l / 1.8)
		for i in n:
			var p := a + d * ((i + 0.5) / n)
			var ring := cyl(parent, nm + "_cl", p, r + 0.035, 0.08, mat("metal_dark"), false, eul, 14)
	return mi


## pipa bersiku halus: ruas lurus dipotong di tiap belokan lalu disambung busur (bukan bola), dengan flensa di kedua ujung siku
static func pipe_path(parent: Node, nm: String, pts: Array, r: float, m: Material, clamps := false, kb := 2.2) -> void:
	var t_masuk: Array = []
	var t_keluar: Array = []
	for i in pts.size():
		t_masuk.append(0.0)
		t_keluar.append(0.0)
	for i in range(1, pts.size() - 1):
		var u: Vector3 = (pts[i] - pts[i - 1]).normalized()
		var v: Vector3 = (pts[i + 1] - pts[i]).normalized()
		var sudut := u.angle_to(v)
		if sudut < 0.02:
			continue
		var l1: float = pts[i].distance_to(pts[i - 1]) * (0.9 if i == 1 else 0.48)
		var l2: float = pts[i].distance_to(pts[i + 1]) * (0.9 if i == pts.size() - 2 else 0.48)
		var tg := tan(sudut * 0.5)
		var rb := minf(maxf(r * kb, 0.12), minf(l1, l2) / tg)
		t_masuk[i] = rb * tg
		t_keluar[i] = rb * tg
		_siku(parent, nm, pts[i], u, v, r, rb, sudut, m)
	for i in pts.size() - 1:
		var d: Vector3 = (pts[i + 1] - pts[i]).normalized()
		var a: Vector3 = pts[i] + d * float(t_keluar[i])
		var b: Vector3 = pts[i + 1] - d * float(t_masuk[i + 1])
		if a.distance_to(b) > 0.01:
			var q := Quaternion(Vector3.UP, d) if absf(d.y) < 0.9999 else Quaternion()
			var eul := Basis(q).get_euler() * (180.0 / PI)
			cyl(parent, nm, (a + b) * 0.5, r, a.distance_to(b), m, false, eul, 28 if r > 0.4 else 20)
			if clamps and a.distance_to(b) > 2.4:
				var n := int(a.distance_to(b) / 2.4)
				for k in n:
					flange(parent, a.lerp(b, (k + 0.5) / n), d, r)


static func flange(parent: Node, at: Vector3, arah: Vector3, r: float) -> void:
	var d := arah.normalized()
	var q := Quaternion(Vector3.UP, d) if absf(d.y) < 0.9999 else Quaternion()
	var eul := Basis(q).get_euler() * (180.0 / PI)
	var tebal := clampf(r * 0.28, 0.03, 0.14)
	var rf := r + clampf(r * 0.2, 0.014, 0.12)
	cyl(parent, "FlensaPipa", at, rf, tebal, mat("metal_dark"), false, eul, 28)
	if r < 0.25:
		return
	# baut di kedua muka flensa untuk pipa besar
	var basis := Basis(q)
	for i in 10:
		var f := TAU * i / 10.0
		var pos := at + basis * Vector3(cos(f), 0.0, sin(f)) * (r + (rf - r) * 0.5)
		cyl(parent, "BautFlensa", pos, clampf(r * 0.055, 0.018, 0.04), tebal + 0.04, mat("metal"), false, eul, 6)


static func _siku(parent: Node, nm: String, p: Vector3, u: Vector3, v: Vector3, r: float, rb: float, sudut: float, m: Material) -> void:
	const RUAS := 10
	var SISI := 28 if r > 0.4 else 20
	var t := rb * tan(sudut * 0.5)
	var n := (v - u * u.dot(v)).normalized()
	var bi := u.cross(n)
	var pusat := p - u * t + n * rb
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RUAS + 1:
		var a := sudut * float(i) / RUAS
		var luar := -n * cos(a) + u * sin(a)
		for j in SISI + 1:
			var f := TAU * float(j) / SISI
			var nor := luar * cos(f) + bi * sin(f)
			st.set_normal(nor)
			st.set_uv(Vector2(float(j) / SISI, rb * a))
			st.add_vertex(luar * rb + nor * r)
	for i in RUAS:
		for j in SISI:
			var k := i * (SISI + 1) + j
			var k2 := k + SISI + 1
			for idx in [k, k2 + 1, k2, k, k + 1, k2 + 1]:
				st.add_index(idx)
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = nm + "_siku"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.position = pusat
	_own(mi, parent)
	flange(parent, p - u * t, u, r)
	flange(parent, p + v * t, v, r)


## pelat rambu Blender (tools/papan_hd); `plate` dan `px` tersisa dari versi lama, ukuran huruf kini dihitung saat mencetak
## Peta V3: papan nama ruang dan penunjuk arah lama (sudah digantikan K3Papan di atas setiap pintu) serta papan kode
## teka-teki lama tidak dipasang lagi. Peta V2 tetap memakainya.
const PAPAN_LAMA_V3 := ["B01  BENGKEL", "PANEL DAYA  ◂", "TANGGA AB  ▸  A", "HANGGAR  C", "LAB  ◂", "B03  LABORATORIUM OBSERVASI", "ARSIP ▲",
	"B04  ARSIP  -  AREA KERING", "GUDANG ◂", "B05  GUDANG AKTUATOR", "TANGGA BC  ▼  C", "C01  RUANG POMPA", "C02  LORONG DRAINASE", "HANGGAR ▸",
	"◂ C02  GERBANG DRAINASE", "C04  RUANG PELUNCURAN", "KELUAR • KE C03", "C03  HANGGAR",
	"PANEL BEBAN  •  PINTU LAB 2  K-2 1  LAMPU 1", "J05  LABEL RAK\n▣ MODUL → B02     ◯ RODA → C01",
	"JEJAK 0/3\n▣ PITA MOTOR   ◍ TANGKI   ▭ KACA B06 ◂ BARAT"]


static func sign_plate(parent: Node, text: String, pos: Vector3, yaw_deg: float, w := 0.9, h := 0.28, col := Color(0.9, 0.95, 1.0), _plate := "black", _px := 0.0035, gaya := "") -> Node3D:
	if Paths.v3() and text in PAPAN_LAMA_V3:
		return null
	return Papan.pelat(load("res://tools/nadir_v2/kit.gd"), parent, text, pos, yaw_deg, w, h, col, gaya)


static func label(parent: Node, text: String, pos: Vector3, yaw_deg: float, px := 0.004, col := Color(0.9, 0.95, 1.0), size := 64, gaya := "", lebar := 0.0) -> Node3D:
	return Papan.label(load("res://tools/nadir_v2/kit.gd"), parent, text, pos, yaw_deg, px, col, size, gaya, lebar)


static func omni(parent: Node, pos: Vector3, col: Color, energy: float, rng_m: float, shadow := false, nm := "Luz") -> OmniLight3D:
	var o := OmniLight3D.new()
	o.name = nm
	o.light_color = col
	o.light_energy = energy
	o.omni_range = rng_m
	o.omni_attenuation = 1.3
	o.light_specular = 0.6
	o.shadow_enabled = shadow
	o.distance_fade_enabled = true
	o.distance_fade_begin = 26.0
	o.distance_fade_length = 8.0
	o.distance_fade_shadow = 14.0
	o.position = pos
	_own(o, parent)
	return o


static func spot(parent: Node, pos: Vector3, target: Vector3, col: Color, energy: float, rng_m: float, angle := 45.0, shadow := false) -> SpotLight3D:
	var s := SpotLight3D.new()
	s.name = "Sorot"
	s.light_color = col
	s.light_energy = energy
	s.spot_range = rng_m
	s.spot_angle = angle
	s.spot_attenuation = 1.2
	s.shadow_enabled = shadow
	s.distance_fade_enabled = true
	s.distance_fade_begin = 30.0
	s.distance_fade_length = 8.0
	s.distance_fade_shadow = 16.0
	_own(s, parent)
	var dir := (target - pos).normalized()
	var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT
	s.transform = Transform3D(Basis.looking_at(dir, up), pos)
	return s


static func marker(parent: Node, nm: String, pos: Vector3, yaw_deg := 0.0) -> Marker3D:
	var m := Marker3D.new()
	m.name = nm
	m.transform = Transform3D(bs(Vector3(0, yaw_deg, 0)), pos)
	_own(m, parent)
	return m


## noda/jejak pada permukaan: normal = arah hadap quad. Material di-cache per (jenis, tint, roughness)
## sehingga ratusan decal dapat digabung menjadi beberapa mesh.
static var _decal_mats := {}


static func decal(parent: Node, pos: Vector3, normal: Vector3, size: Vector2, key := "stain", roll_deg := 0.0, tint := Color(1, 1, 1, 1), rough := -1.0) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	var mi := MeshInstance3D.new()
	mi.name = "Noda"
	mi.mesh = q
	var ck := "%s|%s|%.2f" % [key, tint.to_html(true), rough]
	if not _decal_mats.has(ck):
		var m: StandardMaterial3D = (mat(key) as StandardMaterial3D).duplicate()
		m.albedo_color = tint
		if rough >= 0.0:
			m.roughness = rough
			m.metallic = 0.3
			m.metallic_specular = 1.0
		m.resource_name = "decal"
		_decal_mats[ck] = m
	mi.material_override = _decal_mats[ck]
	var n := normal.normalized()
	var b := Basis.looking_at(-n, Vector3.UP if absf(n.y) < 0.99 else Vector3.RIGHT)
	b = b * Basis(Vector3(0, 0, 1), roll_deg * PI / 180.0)
	mi.transform = Transform3D(b, pos + n * _nv2_decal_lift(parent, pos, n, size))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(mi, parent)
	return mi

## nv2_: daftar decal yang sudah dibuat (ruang dunia) agar dua decal sebidang tidak saling menutupi pada kedalaman sama.
## Decal baru yang bertumpang dengan decal lain pada bidang yang sama (selisih < 2,5 mm) dinaikkan 3 mm per lapis (maks 6 lapis).
static var _nv2_decals: Array = []


static func _nv2_decal_lift(parent: Node, pos: Vector3, n_local: Vector3, size: Vector2) -> float:
	var xf := Transform3D.IDENTITY
	var p := parent
	while p != null and p is Node3D and p != OWN:
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	var n: Vector3 = (xf.basis * n_local).normalized()
	var r: float = 0.5 * sqrt(size.x * size.x + size.y * size.y)
	for k in 8:
		var lift: float = 0.004 + 0.005 * k       # INT-PETA: 5 mm per lapis (selisih bidang dasar 1-2 mm tetap > 2,5 mm)
		var pw: Vector3 = xf * (pos + n_local * lift)
		var d: float = n.dot(pw)
		var clash := false
		for e in _nv2_decals:
			if (e[0] as Vector3).dot(n) < 0.98:
				continue
			if absf(float(e[1]) - d) > 0.0035:    # INT-PETA: selisih <= 3,5 mm dianggap satu lapis (audit G02: < 2,5 mm = sebidang)
				continue
			if (e[2] as Vector3).distance_to(pw) < (float(e[3]) + r) * 1.0:
				clash = true
				break
		if not clash:
			_nv2_decals.append([n, d, pw, r])
			return lift
	var pl: Vector3 = xf * (pos + n_local * 0.044)
	_nv2_decals.append([n, n.dot(pl), pl, r])
	return 0.044


static func inst(parent: Node, path: String, pos := Vector3.ZERO, rot := Vector3.ZERO, nm := "") -> Node3D:
	var ps = ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_REUSE)
	var n := (ps as PackedScene).instantiate() as Node3D
	if nm != "":
		n.name = nm
	n.transform = Transform3D(bs(rot), pos)
	parent.add_child(n, true)
	n.owner = OWN
	return n


static func save_scene(root: Node, path: String) -> int:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err != OK:
		push_error("pack gagal: " + path)
		return err
	for i in 20:                                       # editor yang sedang memindai bisa mengunci berkas sejenak
		err = ResourceSaver.save(ps, path)
		if err == OK:
			break
		OS.delay_msec(250)
	ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_REPLACE)
	return err


## tandai node sebagai bagian dari kondisi map (aktif pada daftar indeks kondisi)
static func kond(n: Node, active_states: Array) -> void:
	n.set_meta("kond", PackedInt32Array(active_states))
	n.add_to_group("nadir_kond", true)


static func reset() -> void:
	_nv2_tagbody.clear()
	_nv2_decals.clear()
	_decal_mats.clear()
	_meshes.clear()
	_shapes.clear()
	_col_stack.clear()
	COL = null
