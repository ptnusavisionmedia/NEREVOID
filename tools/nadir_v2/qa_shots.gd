extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
## QA visual Stasiun Nadir. Memuat map, menaruh kamera di titik-titik pandang, menyimpan PNG.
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
	if OS.get_environment("NV2_KOLISI") != "":
		debug_collisions_hint = true      # INT-PETA: tampilkan kolisi (cacat "kolisi tak terlihat")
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
		# nv2_: "mech": {"SEKAT_A03A": "tertutup"} menyetel keadaan MECH_* sebelum memotret
		var mech_d: Dictionary = v.get("mech", {})
		for mid in mech_d:
			var mn := st.find_child("MECH_" + String(mid), true, false)
			if mn == null:
				print("[qa] MECH_%s tidak ada" % mid)
				continue
			for ms in mn.get_children():
				if String(ms.name).begins_with("S_"):
					var on: bool = String(ms.name) == "S_" + String(mech_d[mid])
					(ms as Node3D).visible = on
					for mb in ms.find_children("*", "CollisionObject3D", true, false):
						(mb as CollisionObject3D).collision_layer = 1 if on else 0
		var hidden: Array = []
		for hname in v.get("hide", []):
			for n in st.find_children("*" + String(hname) + "*", "Node3D", true, false):
				if n.visible:
					n.visible = false
					hidden.append(n)
		var p: Array = v["pos"]
		var l: Array = v["look"]
		cam.fov = float(v.get("fov", 75))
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
