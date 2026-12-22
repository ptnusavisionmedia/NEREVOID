extends SceneTree
func _init() -> void:
	for t in ["nadir", "nadir_v2"]:
		var n_beda := 0
		for d in ["dek_a", "dek_b", "dek_c", "poros_tangga"]:
			var a := _baca("res://_tmp_lamp/%s__%s.scn" % [t, d])
			var b := _baca("res://scenes/levels/%s/%s.scn" % [t, d])
			for k in a:
				if not b.has(k): print(t, " hilang ", k); continue
				if (a[k] as Vector3).distance_to(b[k]) > 0.02:
					n_beda += 1
					print(t, " ", k, " ", a[k], " -> ", b[k])
		print(t, " lampu bergeser: ", n_beda)
	quit()
func _baca(p: String) -> Dictionary:
	var out := {}
	var r: Node = (load(p) as PackedScene).instantiate()
	var st := [[r, Transform3D()]]
	while st.size() > 0:
		var it: Array = st.pop_back()
		var n: Node = it[0]
		var x: Transform3D = it[1]
		if n is Node3D: x = x * (n as Node3D).transform
		if String(n.name).begins_with("lamp_"):
			out[str(r.get_path_to(n)) if n != r else "."] = x.origin
			continue
		for c in n.get_children(): st.append([c, x])
	r.free()
	return out
