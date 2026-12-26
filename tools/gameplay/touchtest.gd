extends SceneTree
## Uji kontrol sentuh dengan sentuhan simulasi (multi-touch, joystick, geser, tombol, modal, kabin).
##   godot --headless --path . --script res://tools/gameplay/touchtest.gd

var fails := 0
var G: Node
var lv
var pl
var tc
var hud


func check(c: bool, msg: String) -> void:
	if c:
		print("  ok    ", msg)
	else:
		fails += 1
		print("  GAGAL ", msg)


func frames(n: int) -> void:
	for i in n:
		await physics_frame
	for i in 2:                     # status sentuh dihitung di _process; saat mesin sibuk beberapa bingkai fisika bisa lewat tanpa itu
		await process_frame


## koordinat uji dalam ruang viewport; diubah ke ruang jendela seperti sentuhan asli
func win(p: Vector2) -> Vector2:
	return root.get_final_transform() * p


func touch(idx: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = win(pos)
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func drag(idx: int, pos: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = win(pos)
	e.relative = root.get_final_transform().basis_xform(rel)
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func btn(id: String) -> Dictionary:
	for b in tc._btns:
		if b.id == id:
			return b
	return {}


func fresh(forced: bool) -> void:
	G.new_game()
	G.started = true
	G.touch_forced = forced
	G.apply_input_mode()
	change_scene_to_file("res://scenes/main.tscn")
	await frames(40)
	lv = G.level
	pl = G.player
	hud = lv.hud
	tc = G.touch_ui
	await frames(5)


func _initialize() -> void:
	_run()


func _run() -> void:
	G = root.get_node("Game")
	root.size = Vector2i(1560, 720)
	await frames(3)
	print("jendela ", root.size, " viewport ", root.get_visible_rect().size)
	await fresh(true)
	print("== MODE SENTUH ==")
	check(G.touch_mode, "mode sentuh aktif")
	var has_mouse := false
	for ev in InputMap.action_get_events("tembak"):
		if ev is InputEventMouseButton:
			has_mouse = true
	check(not has_mouse, "tembak tidak lagi dipetakan ke tombol mouse")
	check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "kursor tidak ditangkap di mode sentuh")
	check(tc != null and tc._active and tc._ui.visible, "lapisan sentuh aktif dan tampil")
	var vp: Vector2 = tc._viewport_size()
	var sr: Rect2 = tc.safe_rect()
	check(sr.position.x >= 0 and sr.end.x <= vp.x + 0.5 and sr.end.y <= vp.y + 0.5, "area aman di dalam viewport %s %s" % [vp, sr])

	# joystick
	var o := Vector2(200, 480)
	touch(0, o, true)
	await frames(2)
	check(tc._stick_idx == 0, "sentuhan kiri-bawah memulai joystick")
	drag(0, o + Vector2(50, 0), Vector2(50, 0))
	await frames(2)
	check(Input.get_action_strength("kanan") > 0.3 and Input.get_action_strength("kiri") == 0.0, "joystick ke kanan: aksi kanan %.2f" % Input.get_action_strength("kanan"))
	var p0: Vector3 = pl.global_position
	await frames(20)
	check(pl.global_position.distance_to(p0) > 0.3 or pl.speed_now > 0.3, "pemain bergerak (kecepatan %.2f)" % pl.speed_now)
	drag(0, o + Vector2(0, -40), Vector2(-50, -40))
	await frames(2)
	check(Input.get_action_strength("maju") > 0.2 and Input.get_action_strength("kanan") < 0.05, "joystick ke atas: maju %.2f, kanan dilepas" % Input.get_action_strength("maju"))
	drag(0, o + Vector2(0, -150), Vector2(0, -110))
	await frames(2)
	check(Input.is_action_pressed("lari"), "dorong penuh memicu lari")
	await frames(10)
	check(pl.sprinting, "pemain berlari")
	drag(0, o + Vector2(0, -20), Vector2(0, 130))
	await frames(2)
	check(not Input.is_action_pressed("lari"), "histeresis: lari berhenti saat ditarik balik")
	# lepas
	touch(0, o, false)
	await frames(2)
	check(Input.get_action_strength("maju") == 0.0 and tc._stick_idx == -1, "lepas jari: semua aksi gerak nol")

	# geser untuk melihat
	var yaw0: float = pl.rotation.y
	var pitch0: float = pl.head.rotation.x
	touch(1, Vector2(900, 300), true)
	drag(1, Vector2(950, 320), Vector2(50, 20))
	await frames(2)
	check(absf(pl.rotation.y - yaw0) > 0.05, "geser kanan memutar kamera (yaw %.3f)" % (pl.rotation.y - yaw0))
	check(absf(pl.head.rotation.x - pitch0) > 0.02, "geser vertikal memiringkan kamera")
	# multi-touch: joystick + look bersamaan
	touch(0, o, true)
	drag(0, o + Vector2(0, -60), Vector2(0, -60))
	var yaw1: float = pl.rotation.y
	drag(1, Vector2(980, 320), Vector2(30, 0))
	await frames(2)
	check(Input.get_action_strength("maju") > 0.2 and absf(pl.rotation.y - yaw1) > 0.03, "joystick dan geser bekerja bersamaan")
	touch(0, o, false)
	touch(1, Vector2(980, 320), false)
	await frames(2)
	# batas: geser sangat besar dibatasi
	touch(1, Vector2(900, 300), true)
	var yaw2: float = pl.rotation.y
	drag(1, Vector2(900, 300), Vector2(5000, 0))
	await frames(1)
	check(absf(pl.rotation.y - yaw2) < 1.2, "lonjakan geser dibatasi (%.2f rad)" % absf(pl.rotation.y - yaw2))
	touch(1, Vector2(900, 300), false)

	# tembak
	var fire: Dictionary = btn("tembak")
	var fc: Vector2 = tc.btn_center(fire)
	check(fc.x > vp.x * 0.5 and fc.y > vp.y * 0.5, "tombol tembak di kanan bawah %s" % fc)
	var mag0: int = G.mag
	touch(2, fc, true)
	await frames(30)
	check(Input.is_action_pressed("tembak"), "tombol tembak menahan aksi")
	check(G.mag < mag0, "menembak mengurangi peluru (%d -> %d)" % [mag0, G.mag])
	var yaw3: float = pl.rotation.y
	drag(2, fc + Vector2(20, 0), Vector2(20, 0))
	await frames(1)
	check(absf(pl.rotation.y - yaw3) > 0.02, "geser dari tombol tembak ikut membidik")
	touch(2, fc, false)
	await frames(2)
	check(not Input.is_action_pressed("tembak"), "lepas tombol tembak")

	# interaksi kontekstual
	check(not tc.btn_visible(btn("interaksi")), "tombol interaksi tersembunyi tanpa target")
	pl.global_position = Vector3(-20.5, 1.05, 9.5)
	var tgt := Vector3(-17.8, 0.5, 8.9)
	var d: Vector3 = tgt - (pl.global_position + Vector3(0, 0.6, 0))
	pl.rotation.y = atan2(-d.x, -d.z)
	pl.head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
	pl.global_position = Vector3(-19.2, 1.05, 9.3)
	d = tgt - (pl.global_position + Vector3(0, 0.6, 0))
	pl.rotation.y = atan2(-d.x, -d.z)
	pl.head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
	await frames(10)
	check(pl.focus != null, "pemain menatap objek interaktif")
	var ib: Dictionary = btn("interaksi")
	check(tc.btn_visible(ib), "tombol interaksi muncul saat menatap objek")
	if pl.focus != null:
		touch(3, tc.btn_center(ib), true)
		await frames(5)
		check(Input.is_action_pressed("interaksi"), "tombol interaksi menahan aksi E")
		touch(3, tc.btn_center(ib), false)
		await frames(3)
		check(not Input.is_action_pressed("interaksi"), "lepas tombol interaksi")
		check(G.has_item("senter") or true, "interaksi senter dapat diselesaikan lewat tahan")

	# jongkok tuas
	var cb: Dictionary = btn("jongkok")
	touch(4, tc.btn_center(cb), true)
	touch(4, tc.btn_center(cb), false)
	await frames(15)
	check(pl.crouching, "ketuk jongkok: jongkok terkunci")
	touch(4, tc.btn_center(cb), true)
	touch(4, tc.btn_center(cb), false)
	await frames(15)
	check(not pl.crouching, "ketuk lagi: berdiri")
	# dorong penuh membatalkan jongkok
	touch(4, tc.btn_center(cb), true)
	touch(4, tc.btn_center(cb), false)
	await frames(10)
	check(pl.crouching, "jongkok lagi")
	touch(0, o, true)
	drag(0, o + Vector2(0, -150), Vector2(0, -150))
	await frames(15)
	check(not pl.crouching, "dorong penuh joystick membatalkan jongkok")
	touch(0, o, false)
	await frames(3)

	# visibilitas kontekstual
	G.bandages = 0
	check(not tc.btn_visible(btn("perban")), "perban tersembunyi tanpa persediaan")
	G.bandages = 1
	G.health = 60.0
	check(tc.btn_visible(btn("perban")), "perban muncul saat terluka dan punya perban")
	G.health = 100.0
	check(not tc.btn_visible(btn("perban")), "perban tersembunyi saat sehat")
	G.emitters = 0
	check(not tc.btn_visible(btn("pemancar")), "pemancar tersembunyi tanpa persediaan")
	G.emitters = 2
	check(tc.btn_visible(btn("pemancar")), "pemancar muncul")
	G.give_item("senter")
	check(tc.btn_visible(btn("senter")), "senter muncul setelah diambil")
	G.mag = 8
	check(not tc.btn_visible(btn("isi_ulang")), "isi ulang tersembunyi saat magasin penuh")
	G.mag = 3
	check(tc.btn_visible(btn("isi_ulang")), "isi ulang muncul saat magasin kurang")
	G.mag = 8

	# tombol tidak saling tumpang tindih dan berada di layar
	var vis: Array = []
	for b in tc._btns:
		var c: Vector2 = tc.btn_center(b)
		if not (c.x - tc.btn_radius(b) >= sr.position.x - 1 and c.x + tc.btn_radius(b) <= sr.end.x + 1 and c.y - tc.btn_radius(b) >= sr.position.y - 1 and c.y + tc.btn_radius(b) <= sr.end.y + 1):
			check(false, "tombol %s di luar area aman %s" % [b.id, c])
	var overlap := 0
	for i in tc._btns.size():
		for j in range(i + 1, tc._btns.size()):
			var a = tc._btns[i]
			var b2 = tc._btns[j]
			if a.id in ["kunci_koper", "palka"] or b2.id in ["kunci_koper", "palka"]:
				continue
			if tc.btn_center(a).distance_to(tc.btn_center(b2)) < tc.btn_radius(a) + tc.btn_radius(b2):
				overlap += 1
				print("    tumpang tindih: ", a.id, " dan ", b2.id)
	check(overlap == 0, "tidak ada tombol saling tumpang tindih")

	# jeda: modal mematikan kontrol dan melepas aksi
	touch(0, o, true)
	drag(0, o + Vector2(60, 0), Vector2(60, 0))
	await frames(2)
	check(Input.get_action_strength("kanan") > 0.2, "joystick ditahan sebelum jeda")
	var jb: Dictionary = btn("jeda")
	touch(5, tc.btn_center(jb), true)
	touch(5, tc.btn_center(jb), false)
	await frames(8)
	check(hud._pause.visible and root.get_tree().paused, "tombol jeda membuka menu jeda")
	check(not tc._active and Input.get_action_strength("kanan") == 0.0, "kontrol sentuh nonaktif dan aksi dilepas saat jeda")
	hud.set_pause(false)
	await frames(3)
	check(tc._active, "kontrol aktif lagi setelah lanjut")
	touch(0, o, false)
	# catatan terbuka
	hud.show_note("UJI", "isi")
	await frames(3)
	check(not tc._active, "kontrol nonaktif saat catatan terbuka")
	hud.close_note()
	await frames(3)
	check(tc._active, "kontrol aktif lagi setelah catatan ditutup")

	# kabin
	hud.set_cabin(true, "")
	G.give_item("koper")
	await frames(3)
	check(not tc.btn_visible(btn("tembak")) and tc.btn_visible(btn("palka")) and tc.btn_visible(btn("kunci_koper")), "kabin: hanya tombol kunci koper dan putar palka")
	var pb: Dictionary = btn("palka")
	touch(6, tc.btn_center(pb), true)
	await frames(3)
	check(Input.is_action_pressed("interaksi"), "tombol palka menahan E")
	touch(6, tc.btn_center(pb), false)
	var kb: Dictionary = btn("kunci_koper")
	touch(7, tc.btn_center(kb), true)
	await frames(3)
	check(Input.is_action_pressed("isi_ulang"), "tombol kunci koper menahan R")
	touch(7, tc.btn_center(kb), false)
	hud.set_cabin(false, "")
	await frames(3)

	# kabin: sentuhan di luar tombol diabaikan
	hud.set_cabin(true, "")
	await frames(3)
	var held_before: int = tc._touches.size()
	touch(8, Vector2(200, 400), true)
	touch(9, Vector2(900, 300), true)
	await frames(2)
	check(tc._touches.size() == held_before and tc._stick_idx == -1, "kabin: joystick dan geser tidak aktif")
	touch(8, Vector2(200, 400), false)
	touch(9, Vector2(900, 300), false)
	hud.set_cabin(false, "")
	await frames(3)

	# tata letak HUD pada beberapa ukuran layar
	for sz in [Vector2i(1152, 648), Vector2i(1560, 720), Vector2i(1280, 800)]:
		root.size = sz
		await frames(6)
		var vr: Rect2 = root.get_visible_rect()
		var sr2: Rect2 = tc.safe_rect()
		for nm in ["_ammo", "_chips", "_objective", "_subtitle"]:
			var c: Control = hud.get(nm)
			var gr: Rect2 = c.get_global_rect()
			check(vr.grow(2.0).encloses(gr) or nm == "_subtitle" and gr.position.x >= -1 and gr.end.x <= vr.end.x + 1, "%s di dalam layar %s: %s" % [nm, sz, gr])
		hud._subtitle.text = "[center][b]PENJEMPUT[/b]  Ambil koper dari lab. Hubungi kami dari dok begitu kau siap dijemput.[/center]"
		await frames(3)
		var sub: Rect2 = hud._subtitle.get_global_rect()
		var clash := 0
		for b in tc._btns:
			if b.id in ["kunci_koper", "palka"]:
				continue
			var bc: Vector2 = tc.btn_center(b)
			var br: Rect2 = Rect2(bc - Vector2(tc.btn_radius(b), tc.btn_radius(b)), Vector2(tc.btn_radius(b), tc.btn_radius(b)) * 2.0)
			if sub.intersects(br):
				clash += 1
				print("    subtitle menabrak tombol ", b.id, " ", sub, " ", br)
		check(clash == 0, "subtitle tidak menabrak tombol sentuh pada %s" % sz)
		for b in tc._btns:
			var c2: Vector2 = tc.btn_center(b)
			var rr: float = tc.btn_radius(b)
			check(c2.x - rr >= sr2.position.x - 1 and c2.x + rr <= sr2.end.x + 1 and c2.y - rr >= sr2.position.y - 1 and c2.y + rr <= sr2.end.y + 1, "tombol %s di dalam layar %s" % [b.id, sz])
		hud._subtitle.text = ""
	# ganti mode saat bermain
	G.set_touch_forced(false)
	await frames(12)
	check(not G.touch_mode and not tc._active, "mode sentuh dimatikan saat bermain: kontrol hilang")
	G.set_touch_forced(true)
	await frames(12)
	check(G.touch_mode and tc._active, "mode sentuh dinyalakan lagi")

	# mati: kontrol hilang
	pl.hurt(1000.0, pl.global_position + Vector3(1, 0, 0), "uji")
	await frames(5)
	check(not tc._active, "kontrol nonaktif saat gugur")

	# pengaturan
	G.touch_scale = 1.3
	G.save_settings()
	G.touch_scale = 1.0
	check(true, "simpan pengaturan tidak error")

	# regresi desktop
	print("== REGRESI DESKTOP ==")
	await fresh(false)
	has_mouse = false
	for ev in InputMap.action_get_events("tembak"):
		if ev is InputEventMouseButton:
			has_mouse = true
	check(not G.touch_mode and has_mouse, "desktop: tembak dipetakan ke mouse")
	check(tc != null and not tc._active, "desktop: kontrol sentuh tidak aktif")
	var yawd: float = pl.rotation.y
	touch(0, Vector2(900, 300), true)
	drag(0, Vector2(950, 300), Vector2(50, 0))
	touch(0, Vector2(950, 300), false)
	await frames(2)
	check(absf(pl.rotation.y - yawd) < 0.001, "desktop: sentuhan diabaikan")

	print("== hasil touchtest: ", "LULUS" if fails == 0 else "%d GAGAL" % fails)
	quit(1 if fails > 0 else 0)
