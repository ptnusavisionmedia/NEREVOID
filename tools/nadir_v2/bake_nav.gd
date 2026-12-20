extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
## Bake navmesh Stasiun Nadir untuk tiap kondisi map (0..4):
##   res://data/nav_v2/nadir_v2_nav_<k>.res          agen biasa (r 0,4 / t 1,8)           -> NavigationRegion3D layer 1
##   res://data/nav_v2/nadir_v2_nav_<k>_berat.res    Penghantam (r 0,8 >= 0,65 + 0,15 / t 2,4) -> NavigationRegion3D layer 2
##   godot --headless --path . --script res://tools/nadir_v2/bake_nav.gd        (NV2_WORK=<nama> untuk build pribadi)
## INT-PETA: pose bake = keadaan PEMBLOKIR tiap MECH (meta `bake`, ditulis nv2_int.gd; pintu/sekat/segel tertutup, rel maju). Navmesh
## karenanya terputus di pintu tertutup dan disambung kembali oleh NavigationLink3D (meta `aktif` = keadaan yang menyambung) saat
## runtime. Tautan memakai navigation_layers 3 (bit 1 + bit 2) sehingga berlaku untuk kedua jaring.

## berat: radius bake 0,95 (> 0,65 + margin; erosi 10 sel x 0,1 = 1,0 m), sel 0,1 m dan galat tepi kecil supaya sudut tidak terpotong
## (galat 1,3 pada jaring biasa memotong sudut sampai ~0,26 m: Penghantam akan macet). Peta berat memakai sel yang sama (NavBerat).
const AGEN := {
	"": {"r": 0.4, "t": 1.8, "cs": 0.2, "ch": 0.15, "err": 0.5},
	"_berat": {"r": 0.95, "t": 2.4, "cs": 0.1, "ch": 0.1, "err": 0.15},
}


func _initialize() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(Paths.nav_dir())
	var ps := load(Paths.station()) as PackedScene
	var st := ps.instantiate()
	root.add_child(st)
	for i in 10:
		await physics_frame
	pose_bake(st)
	for k in 5:
		st.set("kondisi", k)
		await physics_frame
		await physics_frame
		for sufiks in AGEN:
			var a: Dictionary = AGEN[sufiks]
			var nm := NavigationMesh.new()
			nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
			nm.geometry_collision_mask = 1
			nm.agent_radius = a["r"]
			nm.agent_height = a["t"]
			nm.agent_max_climb = 0.45
			nm.agent_max_slope = 46.0
			nm.cell_size = a["cs"]
			nm.cell_height = a["ch"]
			nm.region_min_size = 2.0 if sufiks == "" else 4.0
			nm.region_merge_size = 20.0
			nm.edge_max_length = 12.0
			nm.edge_max_error = a["err"]
			var src := NavigationMeshSourceGeometryData3D.new()
			NavigationServer3D.parse_source_geometry_data(nm, src, st)
			var t0 := Time.get_ticks_msec()
			NavigationServer3D.bake_from_source_geometry_data(nm, src)
			print("kondisi %d%s: poligon=%d vertex=%d (%d ms)" % [k, sufiks, nm.get_polygon_count(), nm.get_vertices().size(), Time.get_ticks_msec() - t0])
			var err := ResourceSaver.save(nm, Paths.nav_dir() + "nadir_v2_nav_%d%s.res" % [k, sufiks], ResourceSaver.FLAG_COMPRESS)
			if err != OK:
				print("GAGAL simpan: ", err)
	quit()


## tiap MECH_* bermeta "bake" (PackedStringArray atau String): hanya S_<keadaan> yang tercantum yang tampak dan berkolisi
static func pose_bake(st: Node) -> int:
	var n := 0
	for m in st.find_children("MECH_*", "Node3D", true, false):
		if not m.has_meta("bake"):
			continue
		var raw: Variant = m.get_meta("bake")
		var want: Array = []
		if raw is String or raw is StringName:
			want.append(String(raw))
		else:
			for x in raw:
				want.append(String(x))
		n += 1
		for s in m.get_children():
			if String(s.name).begins_with("S_"):
				var on: bool = String(s.name).substr(2) in want
				(s as Node3D).visible = on
				for b in s.find_children("*", "CollisionObject3D", true, false):
					(b as CollisionObject3D).collision_layer = 1 if on else 0
				if s is CollisionObject3D:
					(s as CollisionObject3D).collision_layer = 1 if on else 0
	return n
