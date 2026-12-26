# Foto makhluk dek lama lewat NV2Monster asli, lalu ukur beban 8 makhluk di layar.
# godot --path . --resolution 1280x720 --script res://tools/makhluk_hd/foto_nv2.gd -- <folder>
extends SceneTree

const Mon := preload("res://scripts/nv2/monster_v2.gd")
const JENIS := ["perayap", "pendengar", "penyelam", "penghantam"]
var w: Node3D


class Kelola:            # pengelola tiruan secukupnya untuk die()
	func sfx(_a = null, _b = null, _c = null, _d = null) -> void:
		pass


var kam: Camera3D


func _initialize() -> void:
	_run()


func _lahir(k: String, p: Vector3) -> Node:
	var m: Node = Mon.new()
	m.kind = k
	w.add_child(m)
	m.set_physics_process(false)
	m.global_position = p
	m.rotation.y = PI
	return m


func _foto(n: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0] + "/" + n + ".jpg", 0.9)


func _run() -> void:
	await process_frame
	w = Node3D.new()
	root.add_child(w)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.01, 0.015, 0.02)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.2, 0.28, 0.33)
	e.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	w.add_child(e)
	var l := MeshInstance3D.new()
	l.mesh = PlaneMesh.new()
	(l.mesh as PlaneMesh).size = Vector2(40, 40)
	w.add_child(l)
	var b := StandardMaterial3D.new()
	b.albedo_color = Color(0.16, 0.17, 0.17)
	l.material_override = b
	kam = Camera3D.new()
	kam.position = Vector3(0, 1.65, 4.6)
	kam.fov = 72.0
	w.add_child(kam)
	kam.make_current()
	var s := SpotLight3D.new()
	s.light_energy = 14.0
	s.spot_range = 20.0
	s.spot_angle = 42.0
	s.shadow_enabled = true
	kam.add_child(s)
	var a: Array[Node] = []
	for i in 4:
		a.append(_lahir(JENIS[i], Vector3(-3.0 + i * 2.0, 0, 0)))
	for x: Array in [["diam", Mon.S.IDLE, 0.0, 30], ["kejar", Mon.S.CHASE, 3.0, 40], ["ancang", Mon.S.ANCANG, 0.0, 30], ["terjang", Mon.S.TERJANG, 6.0, 10], ["mati", -1, 0.0, 170]]:
		for m in a:
			if x[1] == -1:
				m.mgr = Kelola.new()
				m.die()
				continue
			m._melee = false
			m.set_state(x[1])
			m.velocity = Vector3(0, 0, x[2])
		for i in x[3]:
			for m in a:
				if x[1] != -1:
					m._animate(1.0 / 60.0)
			await process_frame
		await _foto("lama_" + x[0])
	for m in a:
		m.free()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for n in [0, 8]:
		var h: Array[Node] = []
		for i in n:
			h.append(_lahir(JENIS[i % 4], Vector3(-3.5 + (i % 4) * 2.3, 0, -2.0 * (i / 4))))
			h[-1].set_state(Mon.S.CHASE)
			h[-1].velocity = Vector3(0, 0, 3)
			h[-1]._animate(0.016)
		for i in 60:
			await process_frame
		var t := Time.get_ticks_usec()
		for i in 300:
			await process_frame
		print("BEBAN %d makhluk: %.2f ms/bingkai, panggilan gambar %d" % [n, (Time.get_ticks_usec() - t) / 300000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		for m in h:
			m.free()
	print("GPU ", RenderingServer.get_video_adapter_name())
	quit()
