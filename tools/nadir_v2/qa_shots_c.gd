extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
const Nm = preload("res://tools/nadir_v2/nv2_mech.gd")
## QA visual Dek C (salinan qa_shots.gd + penerapan keadaan MECH lewat kunci "mech": {"AIR_C01":"2", ...}). QA visual Stasiun Nadir. Memuat map, menaruh kamera di titik-titik pandang, menyimpan PNG.
##   godot --path . --resolution 1280x720 --script res://tools/nadir_v2/qa_shots.gd -- views.json out_dir
## views.json: [{"name":"a1","pos":[x,y,z],"look":[x,y,z],"fov":75,"kond":4,
##               "hide":["Teto","DekA"],"ortho":40}]  ("hide" = bagian nama node yang disembunyikan)

var _views: Array = []
var _out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("argumen: views.json out_dir")
		quit(1)
		return
	_views = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	_out = args[1]
	DirAccess.make_dir_recursive_absolute(_out)
	_run()


func _run() -> void:
	var ps := load(Paths.station()) as PackedScene
	var st := ps.instantiate()
	root.add_child(st)
	var cam := Camera3D.new()
	cam.far = 400.0
	root.add_child(cam)
	cam.current = true
	for i in 6:
		await process_frame
	for v in _views:
		var we := st.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if we != null:
			we.environment.ambient_light_energy = float(v.get("amb", 0.55))
			we.environment.fog_enabled = not v.has("nofog")
		if v.has("kond"):
			st.set("kondisi", int(v["kond"]))
		for mk in v.get("mech", {}):
			if not Nm.set_state(st, String(mk), String(v["mech"][mk])):
				print("[qa] MECH tidak ditemukan: ", mk, "=", v["mech"][mk])
		var hidden: Array = []
		for hname in v.get("hide", []):
			for n in st.find_children("*" + String(hname) + "*", "Node3D", true, false):
				if n.visible:
					n.visible = false
					hidden.append(n)
		var p: Array = v["pos"]
		var l: Array = v["look"]
		cam.fov = float(v.get("fov", 75))
		cam.near = float(v.get("near", 0.05))
		root.use_occlusion_culling = not v.has("occ_off")
		if v.has("ortho"):
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = float(v["ortho"])
		else:
			cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.global_position = Vector3(p[0], p[1], p[2])
		var up := Vector3.UP
		if absf(Vector3(l[0] - p[0], l[1] - p[1], l[2] - p[2]).normalized().y) > 0.98:
			up = Vector3(0, 0, -1)
		cam.look_at(Vector3(l[0], l[1], l[2]), up)
		for k in 5:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(_out + "/" + String(v["name"]) + ".png")
		print("[qa] ", v["name"])
		for n in hidden:
			n.visible = true
	quit()
