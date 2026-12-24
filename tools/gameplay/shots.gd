extends SceneTree
## Screenshot QA gameplay (butuh jendela, bukan headless):
##   godot --path . --resolution 1280x720 --script res://tools/gameplay/shots.gd -- out_dir
var G: Node
var lv
var pl
var out := ""

func frames(n: int) -> void:
	for i in n:
		await process_frame

func shot(name: String) -> void:
	if lv != null and paused and not name.contains("jeda"):      # jendela kehilangan fokus membuka jeda sendiri
		lv.hud.set_pause(false)
	await frames(6)
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out + "/" + name + ".png")
	print("shot ", name)

func look(pos: Vector3, target: Vector3) -> void:
	pl.global_position = pos + Vector3(0, 1.05, 0)
	pl.velocity = Vector3.ZERO
	var d := target - (pos + Vector3(0, 1.6, 0))
	pl.rotation.y = atan2(-d.x, -d.z)
	pl.head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else "shots"
	DirAccess.make_dir_recursive_absolute(out)
	_run()

func _run() -> void:
	G = root.get_node("Game")
	G.started = false
	change_scene_to_file("res://scenes/main.tscn")
	await frames(40)
	lv = G.level
	pl = G.player
	await shot("01_judul")
	G.started = true
	G.input_locked = false
	lv.hud.hide_title()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	G.set_objective("Ambil koper arsip dari laboratorium.")
	G.give_item("senter")
	G.give_item("peta")
	G.say("PENJEMPUT", "Ambil koper dari lab. Hubungi kami dari dok begitu kau siap dijemput.", 30.0)
	# prompt pada senter
	look(Vector3(-20.5, 0, 9.5), Vector3(-17.8, 0.5, 8.9))
	await frames(20)
	await shot("02_prompt_senter")
	# catatan
	lv.hud.show_note("CATATAN JAGA, POS DOK", "Jangan menyalakan pompa saat uji. Mereka bereaksi pada getaran.\n\nJika terdengar gesekan di kisi, jangan lari.")
	await shot("03_catatan")
	lv.hud.close_note()
	lv.hud.toggle_map(true)
	await shot("04_peta_dek_a")
	lv.hud.toggle_map(false)
	# makhluk berjajar di hanggar C03, menghadap kamera
	for id in lv.monsters.keys():
		lv.monsters[id].global_position = Vector3(0, -40, 0)
	var zs := {"biasa": 8.5, "pendengar": 10.5, "cepat": 12.5, "tank": 15.0}
	var made := []
	for k in zs:
		var m = lv._spawn("v_" + k, k, Vector3(22.0, -14, zs[k]), 10)
		m.rotation.y = PI / 2.0
		m.set_physics_process(false)
		made.append(m)
	await frames(10)
	look(Vector3(14.0, -14, 11.5), Vector3(22.0, -13.0, 11.7))
	await shot("05_makhluk_depan")
	for m in made:
		m.rotation.y = -PI / 2.0
	look(Vector3(30.0, -14, 11.5), Vector3(22.0, -13.0, 11.7))
	await shot("06_makhluk_lagi")
	for m in made:
		m.queue_free()
	# bengkel: barang misi
	for id in lv.monsters.keys():
		if is_instance_valid(lv.monsters[id]):
			lv.monsters[id].global_position = Vector3(0, -40, 0)
	look(Vector3(21.0, -6, 15.2), Vector3(22.8, -5.0, 17.6))
	await frames(20)
	await shot("07_modul_daya")
	look(Vector3(18.0, -6, 16.8), Vector3(19.4, -4.75, 19.2))
	await frames(20)
	await shot("08_roda_katup")
	# vinyet kerusakan
	G.health = 18.0
	pl.damaged.emit()
	await shot("09_darah_rendah")
	G.health = 100.0
	# kabin
	lv.hud.set_cabin(true, "")
	lv.hud.set_cabin_text("[Tahan R] Kunci koper di rak kargo\n[Tahan E] Putar roda palka\nDi luar: suara cakar pada lambung.", 0.4)
	await shot("10_kabin")
	lv.hud.set_cabin(false, "")
	lv.hud.set_pause(true)
	await shot("11_jeda")
	lv.hud.set_pause(false)
	# pistol dan senter di lorong
	look(Vector3(-26.5, 0, 12), Vector3(-18, 1.4, 12))
	pl.toggle_flashlight()
	await frames(10)
	await shot("12_senter_pistol")
	quit()
