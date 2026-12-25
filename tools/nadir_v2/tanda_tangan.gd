extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
## Tanda tangan struktural stasiun_nadir.tscn (G08 gabungan): daftar semua simpul (jalur, kelas, transformasi 1e-4, tampak, mesh: jumlah
## permukaan/titik/segitiga/AABB, bahan), penanda NV2 + meta, MECH + meta + anak, NavigationLink3D, serta isi navmesh 0..4 (+ _berat)
## (jumlah poligon, hash titik) dan berkas manifes data/nv2/mech_*.json titik_*.json nav_int.json. Dua build berturut-turut harus identik.
##   godot --headless --path . --script res://tools/nadir_v2/tanda_tangan.gd -- <keluaran.txt>        (NV2_WORK=<nama> untuk build pribadi)

var _lines: Array = []


func _initialize() -> void:
	_run()


func _f(x: float) -> String:
	return "%.4f" % snappedf(x, 0.0001)


func _v(v: Vector3) -> String:
	return "(%s,%s,%s)" % [_f(v.x), _f(v.y), _f(v.z)]


func _meta(n: Node) -> String:
	var keys := Array(n.get_meta_list()).map(func(k): return String(k))     # StringName terurut menurut alamat, bukan abjad
	keys.sort()
	var parts: Array = []
	for k in keys:
		var v: Variant = n.get_meta(k)
		var s := ""
		if v is Vector3:
			s = _v(v)
		elif v is Array or v is PackedStringArray or v is PackedInt32Array or v is PackedVector3Array:
			var a: Array = []
			for e in v:
				a.append(_v(e) if e is Vector3 else str(e))
			s = "[" + ",".join(a) + "]"
		elif v is float:
			s = _f(v)
		else:
			s = str(v)
		parts.append("%s=%s" % [k, s])
	return ";".join(parts)


func _walk(n: Node, path: String) -> void:
	for c in n.get_children():
		var p := path + "/" + String(c.name)
		var line := "%s|%s" % [p, c.get_class()]
		if c is Node3D:
			var t := (c as Node3D).transform
			line += "|%s|%s|%s|%s|%s|v=%d" % [_v(t.origin), _v(t.basis.x), _v(t.basis.y), _v(t.basis.z), "", 1 if (c as Node3D).visible else 0]
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var m := (c as MeshInstance3D).mesh
			var tri := 0
			var vcount := 0
			for s in m.get_surface_count():
				var arr := m.surface_get_arrays(s)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				vcount += vs.size()
				var ix = arr[Mesh.ARRAY_INDEX]
				tri += (ix.size() if ix != null else vs.size()) / 3
			var mat: Material = (c as MeshInstance3D).material_override
			var mn := ""
			if mat != null:
				mn = mat.resource_name if mat.resource_name != "" else mat.resource_path.get_file()
			var bb := m.get_aabb()
			line += "|mesh s=%d v=%d t=%d aabb=%s,%s|mat=%s" % [m.get_surface_count(), vcount, tri, _v(bb.position), _v(bb.size), mn]
		if c is Light3D:
			line += "|lampu e=%s" % _f((c as Light3D).light_energy)
		if c is NavigationLink3D:
			line += "|nav s=%s e=%s en=%s ly=%d" % [_v((c as NavigationLink3D).start_position), _v((c as NavigationLink3D).end_position), str((c as NavigationLink3D).enabled), (c as NavigationLink3D).navigation_layers]
		if c is CollisionShape3D and (c as CollisionShape3D).shape != null:
			var sh := (c as CollisionShape3D).shape
			if sh is BoxShape3D:
				line += "|box %s" % _v((sh as BoxShape3D).size)
			else:
				line += "|" + sh.get_class()
		if c.get_meta_list().size() > 0:
			line += "|meta " + _meta(c)
		_lines.append(line)
		_walk(c, p)


func _run() -> void:
	var out := OS.get_cmdline_user_args()
	var ps := load(Paths.station()) as PackedScene
	var st := ps.instantiate()
	root.add_child(st)
	await physics_frame
	_walk(st, "")
	_lines.sort()
	for k in 5:
		for suf in ["", "_berat"]:
			var nm := load(Paths.nav_dir() + "nadir_v2_nav_%d%s.res" % [k, suf]) as NavigationMesh
			if nm == null:
				_lines.append("nav %d%s HILANG" % [k, suf])
				continue
			var vs := nm.get_vertices()
			var hs := 0
			for v in vs:
				hs = (hs * 31 + int(round(v.x * 100.0)) * 7 + int(round(v.y * 100.0)) * 13 + int(round(v.z * 100.0))) & 0x7fffffff
			_lines.append("nav %d%s poligon=%d vertex=%d hash=%d" % [k, suf, nm.get_polygon_count(), vs.size(), hs])
	for f in ["mech_a", "mech_b", "mech_c", "titik_a", "titik_b", "titik_c", "titik_int", "nav_int"]:
		var txt := FileAccess.get_file_as_string(Paths.data_dir() + "%s.json" % f)
		_lines.append("json %s len=%d md5=%s" % [f, txt.length(), txt.md5_text()])
	var all := "\n".join(_lines)
	var sig := all.sha256_text()
	print("tanda tangan: %d baris, sha256=%s" % [_lines.size(), sig])
	if out.size() > 0:
		var fh := FileAccess.open(out[0], FileAccess.WRITE)
		fh.store_string(all + "\n")
		fh.close()
	quit()
