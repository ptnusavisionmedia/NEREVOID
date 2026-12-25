extends SceneTree
## Tulis segitiga dunia tiap benda dek H/R/M (build NV2_NOOPT=1, nama asli) untuk audit_melayang.py.
##   NV2_WORK=<build v3 NOOPT> godot --headless --path . --script res://tools/nadir_v2/dump_benda_v3.gd -- <keluaran tanpa ekstensi>
const Paths = preload("res://tools/nadir_v2/paths.gd")
var _d := PackedVector3Array()
var _m: Array = []


func _initialize() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var st: Node = (load(Paths.station()) as PackedScene).instantiate()
	root.add_child(st)
	await process_frame
	for dek in ["DekH", "DekR", "DekM"]:
		for ruang in st.get_node(dek).get_children():
			_telusur(ruang, String(ruang.name), "", ruang)
	var f := FileAccess.open(out + ".bin", FileAccess.WRITE)
	f.store_buffer(_d.to_byte_array())
	f = FileAccess.open(out + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify(_m))
	print("benda %d, titik %d" % [_m.size(), _d.size()])
	quit()


func _telusur(n: Node, ruang: String, jalur: String, induk: Node) -> void:
	for c in n.get_children():
		if c is CollisionObject3D or c is Light3D or c is OccluderInstance3D:
			continue
		if c is Node3D and String(c.scene_file_path) != "":        # modul = satu benda
			var a := _d.size()
			for mi in c.find_children("*", "MeshInstance3D", true, false):
				_isi(mi)
			_m.append([ruang, String(c.scene_file_path).get_file().get_basename(), jalur, a, _d.size(), 1])
			continue
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var mt := (c as MeshInstance3D).material_override
			if not (mt != null and mt.resource_name == "decal"):
				var a2 := _d.size()
				_isi(c)
				_m.append([ruang, String(c.name), jalur, a2, _d.size(), 0])
		_telusur(c, ruang, jalur + "/" + String(c.name), induk)


func _isi(mi: MeshInstance3D) -> void:
	if mi.mesh != null and mi.is_visible_in_tree():
		_d.append_array(mi.global_transform * mi.mesh.get_faces())
