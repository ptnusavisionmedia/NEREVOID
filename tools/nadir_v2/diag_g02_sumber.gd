extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
## Diagnostik: peta posisi pasangan sebidang (dump audit_int) ke simpul sumber pada build TANPA optimasi (NV2_WORK=intnoopt NV2_NOOPT=1).
##   NV2_WORK=intnoopt godot --headless --script res://tools/nadir_v2/diag_g02_sumber.gd -- <dump.txt>
func _initialize() -> void:
	_run()
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var lines := FileAccess.get_file_as_string(args[0]).split("\n", false)
	var st := (load(Paths.station()) as PackedScene).instantiate()
	root.add_child(st)
	for i in 8:
		await physics_frame
	var boxes: Array = []
	for m in st.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var skip := false
		var p: Node = mi.get_parent()
		while p != null and p != st:
			if p is Node3D and not (p as Node3D).visible:
				skip = true
			p = p.get_parent()
		if skip:
			continue
		boxes.append([mi, mi.global_transform * mi.mesh.get_aabb()])
	var rank := {}
	var ex := {}
	for ln in lines:
		var f := ln.split("|")
		var c := f[0].split(" ")
		var pos := Vector3(float(c[0]), float(c[1]), float(c[2]))
		var hit: Array = []
		for b in boxes:
			if (b[1] as AABB).grow(0.006).has_point(pos):
				hit.append(b[0])
		var names: Array = []
		for h in hit:
			var n := String(h.name)
			var pp: Node = h.get_parent()
			# nama + induk (tanpa angka)
			var key := n.rstrip("0123456789")
			var par := String(pp.name).rstrip("0123456789")
			names.append(par + "/" + key)
		names.sort()
		var key2 := " | ".join(names.slice(0, 6))
		rank[key2] = int(rank.get(key2, 0)) + 1
		if not ex.has(key2):
			ex[key2] = "%s %s" % [f[0], f[3]]
	var ks := rank.keys()
	ks.sort_custom(func(a, b): return rank[a] > rank[b])
	for k in ks.slice(0, 60):
		print("%4d  %s   @%s" % [rank[k], k, ex[k]])
	quit()
