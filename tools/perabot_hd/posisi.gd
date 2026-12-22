extends SceneTree
# dump isi tiap ruangan tanpa menyimpan apa pun. argumen: nadir|nadir_v2 keluaran.json
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var t: String = a[0]
	var Kit = load("res://tools/%s/kit.gd" % t)
	var Rm = load("res://tools/%s/rooms.gd" % t)
	Kit.reset(); Rm.reset()
	var roots := {}; var scripts := {}
	for d in ["a","b","c","poros"]:
		scripts[d] = load("res://tools/%s/deck_%s.gd" % [t, d])
		roots[d] = Node3D.new(); roots[d].name = "Dek" + d
	for d in scripts: scripts[d].define()
	for id in Rm.ROOMS:
		var d: String = "poros" if id == "AB" or id == "BC" else id.substr(0,1).to_lower()
		Rm.build(id, roots[d], roots[d])
	Rm.build_links()
	for d in scripts: scripts[d].dress()
	if t == "nadir_v2":
		var Int = load("res://tools/nadir_v2/nv2_int.gd")
		Int.markers(); Int.mech_post(roots)
	var out := {"rooms": {}, "links": [], "markers": []}
	for id in Rm.ROOMS:
		var R: Dictionary = Rm.ROOMS[id]
		var e := {"title": R.title, "x0": R.x0, "z0": R.z0, "x1": R.x1, "z1": R.z1, "y": R.y, "h": R.h, "modul": {}, "teks": [], "bagian": {}, "lampu": 0, "posisi": []}
		_walk(R.node, e, Transform3D())
		out.rooms[id] = e
	for L in Rm.LINKS:
		out.links.append({"a": L.get("a",""), "b": L.get("b",""), "w": L.get("w",0), "h": L.get("h",0), "y0": L.get("y0",0), "c": L.get("c",0), "kind": L.get("kind",""), "plane": L.get("plane",""), "ext": L.get("ext","")})
	for m in Rm.MARKERS:
		out.markers.append({"n": m[0], "p": [m[1].x, m[1].y, m[1].z]})
	if t == "nadir_v2":
		for m in Rm.MARKERS_NV2:
			out.markers.append({"n": m[0], "p": [m[1].x, m[1].y, m[1].z]})
	var f := FileAccess.open(a[1], FileAccess.WRITE)
	f.store_string(JSON.stringify(out)); f.close()
	for d in roots: roots[d].free()
	print("dump ok ", out.rooms.size())
	quit()

func _walk(n: Node, e: Dictionary, x: Transform3D) -> void:
	for c in n.get_children():
		if c is Label3D:
			var s: String = c.text.replace("\n", " · ")
			if not e.teks.has(s): e.teks.append(s)
			continue
		if c is Light3D:
			e.lampu += 1
		if c.scene_file_path != "":
			var k: String = c.scene_file_path.get_file().get_basename()
			e.modul[k] = e.modul.get(k, 0) + 1
			var t3: Transform3D = x * (c as Node3D).transform
			var b := t3.basis
			e.posisi.append([k, t3.origin.x, t3.origin.y, t3.origin.z, b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z])
			if k.begins_with("lamp_"): e.lampu += 1
			continue
		if c is Node3D and not (c is CollisionShape3D):
			var k2: String = str(c.name).rstrip("0123456789").trim_prefix("@")
			e.bagian[k2] = e.bagian.get(k2, 0) + 1
		_walk(c, e, x * (c as Node3D).transform if c is Node3D else x)
