extends SceneTree
## Bake navmesh Stasiun Nadir untuk tiap kondisi map (0..4) ke res://data/nav/nadir_nav_<k>.res
##   godot --headless --path . --script res://tools/nadir/bake_nav.gd

func _initialize() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://data/nav")
	var ps := load("res://scenes/levels/nadir/stasiun_nadir.tscn") as PackedScene
	var st := ps.instantiate()
	root.add_child(st)
	for i in 10:
		await physics_frame
	for k in 5:
		st.set("kondisi", k)
		await physics_frame
		await physics_frame
		var nm := NavigationMesh.new()
		nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
		nm.geometry_collision_mask = 1
		nm.agent_radius = 0.4
		nm.agent_height = 1.8
		nm.agent_max_climb = 0.45
		nm.agent_max_slope = 46.0
		nm.cell_size = 0.2
		nm.cell_height = 0.15
		nm.region_min_size = 2.0
		nm.region_merge_size = 20.0
		nm.edge_max_length = 12.0
		nm.edge_max_error = 1.3
		var src := NavigationMeshSourceGeometryData3D.new()
		NavigationServer3D.parse_source_geometry_data(nm, src, st)
		var t0 := Time.get_ticks_msec()
		NavigationServer3D.bake_from_source_geometry_data(nm, src)
		print("kondisi %d: poligon=%d vertex=%d (%d ms)" % [k, nm.get_polygon_count(), nm.get_vertices().size(), Time.get_ticks_msec() - t0])
		var err := ResourceSaver.save(nm, "res://data/nav/nadir_nav_%d.res" % k, ResourceSaver.FLAG_COMPRESS)
		if err != OK:
			print("GAGAL simpan: ", err)
	quit()
