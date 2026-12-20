extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
## Diagnostik: untuk tiap titik di dump, cetak mesh (build NOOPT) yang punya segitiga dengan bidang melalui titik itu (<= 2 mm) dan memuat titik.
func _initialize() -> void:
	_run()
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var lines := FileAccess.get_file_as_string(args[0]).split("\n", false)
	var st := (load(Paths.station()) as PackedScene).instantiate()
	root.add_child(st)
	for i in 8:
		await physics_frame
	var meshes: Array = []
	for m in st.find_children("*", "MeshInstance3D", true, false):
		if (m as MeshInstance3D).mesh != null:
			meshes.append(m)
	for ln in lines:
		var f := ln.split("|")
		print("== ", f[0], " ", f[1], " ~ ", f[2], " n=", f[5])
		for k in [6, 7]:
			var t := f[k].split(" ")
			var tri: Array = []
			for q in 3:
				tri.append(Vector3(float(t[q * 3]), float(t[q * 3 + 1]), float(t[q * 3 + 2])))
			for m in meshes:
				var mi := m as MeshInstance3D
				var gt := mi.global_transform
				var bb := AABB(tri[0], Vector3.ZERO).expand(tri[1]).expand(tri[2]).grow(0.005)
				if not (gt * mi.mesh.get_aabb()).grow(0.01).encloses(bb):
					continue
				for s in mi.mesh.get_surface_count():
					var arr := mi.mesh.surface_get_arrays(s)
					var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
					var ix = arr[Mesh.ARRAY_INDEX]
					var cnt: int = (ix as PackedInt32Array).size() if ix != null else vs.size()
					for tt in range(0, cnt - 2, 3):
						var ps: Array = [gt * vs[ix[tt] if ix != null else tt], gt * vs[ix[tt + 1] if ix != null else tt + 1], gt * vs[ix[tt + 2] if ix != null else tt + 2]]
						var all := true
						for v in tri:
							var one := false
							for pp in ps:
								if (pp as Vector3).distance_to(v) < 0.002:
									one = true
							if not one:
								all = false
						if all:
							print("   ", "A" if k == 6 else "B", ": ", st.get_path_to(mi), " | ", (mi.material_override.resource_path.get_file() if mi.material_override != null else "-"))
	quit()
