extends SceneTree
## Screenshot UI sentuh:  godot --path . --resolution 1560x720 --script res://tools/gameplay/shots_touch.gd -- out_dir
var G: Node
var lv
var pl
var tc
var out := ""

func frames(n: int) -> void:
	for i in n:
		await process_frame

func shot(name: String) -> void:
	await frames(8)
	root.get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("shot ", name)

func win(p: Vector2) -> Vector2:
	return root.get_final_transform() * p

func touch(idx: int, p: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = win(p)
	e.pressed = pressed
	Input.parse_input_event(e)

func drag(idx: int, p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = win(p)
	e.relative = rel
	Input.parse_input_event(e)

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else "shots"
	DirAccess.make_dir_recursive_absolute(out)
	_run()

func _run() -> void:
	G = root.get_node("Game")
	G.touch_forced = true
	G.apply_input_mode()
	G.started = false
	change_scene_to_file("res://scenes/main.tscn")
	await frames(40)
	lv = G.level
	pl = G.player
	tc = G.touch_ui
	await shot("t01_judul")
	G.started = true
	G.input_locked = false
	lv.hud.hide_title()
	G.set_objective("Ambil koper arsip dari laboratorium.")
	G.give_item("senter")
	G.give_item("peta")
	G.say("PENJEMPUT", "Ambil koper dari lab. Hubungi kami dari dok.", 60.0)
	G.add_bandage(1)
	G.health = 60.0
	G.add_emitter(1)
	pl.global_position = Vector3(-19.2, 1.05, 9.3)
	var d: Vector3 = Vector3(-17.8, 0.5, 8.9) - (pl.global_position + Vector3(0, 0.6, 0))
	pl.rotation.y = atan2(-d.x, -d.z)
	pl.head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
	await frames(20)
	await shot("t02_diam")
	var vp := root.get_visible_rect().size
	var o := Vector2(220, vp.y - 170)
	touch(0, o, true)
	drag(0, o + Vector2(40, -60), Vector2(40, -60))
	await frames(4)
	await shot("t03_joystick")
	drag(0, o + Vector2(10, -180), Vector2(-30, -120))
	await shot("t04_lari")
	touch(0, o, false)
	lv.hud.set_cabin(true, "")
	G.give_item("koper")
	lv.hud.set_cabin_text("Palka terbuka. Di luar: suara cakar pada lambung.", 0.3)
	await shot("t05_kabin")
	lv.hud.set_cabin(false, "")
	lv.hud.set_pause(true)
	lv.hud._pause_main.visible = false
	lv.hud._pause_opts.visible = true
	await shot("t06_opsi")
	lv.hud.set_pause(false)
	lv.hud.show_note("CATATAN", "Contoh teks catatan yang bisa ditutup dengan tombol.")
	await shot("t07_catatan")
	quit()
