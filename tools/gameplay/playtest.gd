extends SceneTree
## Playthrough otomatis dari dok sampai ending, ditambah uji tempur dan AI.
##   godot --headless --path . --script res://tools/gameplay/playtest.gd -- [alur|tempur|semua]
## Pemain digerakkan lewat teleport dan pemanggilan interaksi yang sama dengan jalur nyata (do_activate).

var fails := 0
var G: Node
var lv
var pl


func check(c: bool, msg: String) -> void:
	if c:
		print("  ok    ", msg)
	else:
		fails += 1
		print("  GAGAL ", msg)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func secs(s: float) -> void:
	await frames(int(s * 60.0))


func tp(p: Vector3) -> void:
	pl.global_position = p
	pl.velocity = Vector3.ZERO


func feet(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y + 1.05, z)


func use(key: String, expect_ok := true) -> bool:
	var it = lv.interactables.get(key)
	if it == null or not is_instance_valid(it):
		check(false, "interaktif ada: " + key)
		return false
	var why: String = it.reason()
	if expect_ok:
		check(why == "", "%s dapat dipakai (%s)" % [key, why])
		if why != "":
			return false
	else:
		check(why != "", "%s terkunci: %s" % [key, why])
		return false
	it.do_activate(pl)
	return true


func fresh_scene() -> void:
	G.new_game()
	G.started = true
	G.opt_damage_scale = 1.0
	change_scene_to_file("res://scenes/main.tscn")
	await frames(30)
	lv = G.level
	pl = G.player
	await frames(10)


func _initialize() -> void:
	_run()


func _run() -> void:
	G = root.get_node("Game")
	var mode := "semua"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		mode = args[0]
	if mode == "alur" or mode == "semua":
		await alur()
	if mode == "tempur" or mode == "semua":
		await tempur()
	if mode == "jangkau" or mode == "semua":
		await jangkau()
	if mode == "semua":
		await respawn_test()
	print("== hasil playtest: ", "LULUS" if fails == 0 else "%d GAGAL" % fails)
	quit(1 if fails > 0 else 0)


# ------------------------------------------------------------------ alur lengkap
func alur() -> void:
	print("== ALUR LENGKAP ==")
	await fresh_scene()
	G.opt_damage_scale = 0.0
	check(G.kondisi == 0, "mulai di kondisi 0")
	# tahap 1
	tp(feet(-18.0, 0, 10.5))
	await frames(5)
	use("senter")
	use("peta")
	check(G.has_item("senter") and G.has_item("peta"), "senter dan peta diambil")
	use("catatan_jaga")
	G.save_checkpoint(0, pl.global_position, 0.0)
	# gerbang terkunci sebelum waktunya
	use("panel_daya", false)
	use("pompa", false)
	use("tuas", false)
	use("soket", false)
	use("brankas", false)
	# serangan simpang
	tp(feet(-12.0, 0, 15.0))
	await frames(10)
	tp(feet(-6.2, 0, 15.0))
	var t := 0.0
	while not G.flag("radio_pecah") and t < 12.0:
		await frames(6)
		t += 0.1
	check(G.flag("radio_pecah"), "serangan simpang memecahkan radio (%.1f dtk)" % t)
	var amb = lv.monsters.get("biasa_a03s")
	check(amb != null and amb.state != 11, "makhluk penyerang aktif")
	# lari ke sekat dan tutup
	tp(feet(-10.0, 0, 15.0))
	await frames(3)
	use("sekat_simpang")
	await secs(1.2)
	check(G.flag("sekat_a03a"), "sekat simpang tertutup")
	check(lv.interactables["sekat_simpang"].collision_layer & 1 == 1, "sekat memblokir gerak")
	await secs(9.0)
	check(amb.global_position.x > -8.3, "makhluk tertahan di sisi simpang (x=%.1f)" % amb.global_position.x)
	check(amb.state != 3 or amb.global_position.distance_to(pl.global_position) > 2.5, "makhluk tidak menembus sekat")
	# dok
	tp(feet(-30.0, 0, 12.0))
	await secs(1.0)
	check(G.kondisi == 1, "kembali ke dok: kondisi 1")
	use("panel_dok")
	check(G.flag("dok_gagal"), "dok gagal tercatat")
	lv.hud.close_note()
	# kontrol
	tp(feet(-2.0, 0, 6.0))
	await secs(1.0)
	check(G.checkpoint >= 1, "checkpoint 1 di ruang kontrol")
	use("panel_kontrol")
	check(G.flag("kontrol_dibaca"), "status kontrol dibaca")
	lv.hud.close_note()
	check(G.objective.find("daya") >= 0, "tujuan: pulihkan daya (%s)" % G.objective)
	# tahap 2
	tp(feet(24.0, -6, 12.0))
	await secs(1.0)
	check(G.checkpoint >= 2, "checkpoint 2 di bengkel")
	use("modul_daya")
	use("roda_katup")
	check(G.has_item("modul_daya") and G.has_item("roda_katup"), "modul daya dan roda katup diambil")
	tp(feet(3.5, -6, 12.8))
	await frames(5)
	use("panel_daya")
	check(G.kondisi == 2 and G.flag("modul_terpasang"), "daya pulih: kondisi 2")
	await secs(3.0)
	var pend_react := 0
	for id in ["pend_b01", "pend_b01b"]:
		var m = lv.monsters.get(id)
		if m and (m.state == 2 or m.state == 3):
			pend_react += 1
	check(pend_react >= 1, "Pendengar tertarik dengung panel (%d)" % pend_react)
	await secs(24.0)
	# tahap 3
	use("tuas_gudang")
	check(G.flag("gudang_manual"), "pintu gudang dibuka manual")
	var bar = lv.station.find_child("Barreira_B04_B05", true, false)
	check(bar != null and not bar.visible, "penghalang gudang tersembunyi")
	tp(feet(-2.0, -6, 9.0))
	await secs(1.0)
	check(G.flag("lab_masuk"), "masuk laboratorium")
	use("terminal")
	lv.hud.close_note()
	check(G.flag("rekaman_diputar"), "rekaman diputar")
	use("kartu")
	check(G.has_item("kartu"), "kartu akses diambil")
	tp(feet(-16.0, -6, 2.0))
	await frames(5)
	use("brankas")
	await secs(14.0)
	check(G.flag("brankas_terbuka") and G.kondisi == 3, "brankas terbuka: kondisi 3")
	use("koper")
	check(G.has_item("koper") and pl.carrying_case, "koper arsip dibawa")
	check(G.checkpoint >= 3, "checkpoint 3 setelah koper")
	tp(feet(-25.0, -6, 3.4))
	await frames(5)
	use("aktuator")
	check(G.has_item("aktuator"), "aktuator cadangan diambil")
	# tahap 4
	tp(feet(-12.0, -10, 3.0))
	await secs(1.0)
	check(G.checkpoint >= 4, "checkpoint 4 di catwalk")
	tp(feet(-8.0, -14, 14.0))
	await frames(5)
	use("pompa", false)
	use("katup")
	check(G.flag("roda_terpasang"), "roda katup terpasang")
	use("pompa")
	check(G.flag("pompa_hidup"), "pompa menyala")
	await secs(2.0)
	check(lv.monsters.has("cepat_c01") and lv.monsters.has("biasa_c01"), "makhluk muncul dari jalur inspeksi")
	await secs(38.0)
	check(G.kondisi == 4, "air surut: kondisi 4")
	# tahap 5
	tp(feet(20.0, -14, 12.0))
	await secs(1.0)
	check(G.flag("hanggar_masuk"), "masuk hanggar")
	use("tuas", false)
	tp(feet(37.0, -14, 9.0))
	await frames(5)
	use("soket")
	check(G.flag("aktuator_terpasang"), "aktuator terpasang")
	tp(feet(37.0, -14, 15.0))
	await frames(5)
	use("palka", false)
	use("tuas")
	check(G.flag("tuas") and G.checkpoint == 5, "tuas ditarik, checkpoint 5")
	await secs(8.0)
	var tank = lv.monsters.get("tank")
	check(tank != null and tank.state != 10, "Penghantam bangun dan mengejar (state %d)" % (tank.state if tank else -1))
	tp(feet(34.4, -14, 9.8))
	await frames(5)
	use("palka")
	await secs(1.5)
	check(lv._cabin_mode and lv.hud.cabin_active, "masuk kabin kapal selam")
	Input.action_press("isi_ulang")
	await secs(3.5)
	Input.action_release("isi_ulang")
	check(G.flag("koper_terkunci"), "koper terkunci di rak kargo")
	Input.action_press("interaksi")
	await secs(4.5)
	Input.action_release("interaksi")
	check(G.flag("palka_tertutup"), "palka tertutup")
	await secs(100.0)
	check(G.finished, "peluncuran selesai: ending")
	check(lv.hud._end.visible, "layar akhir tampil")
	print("  waktu bermain %s, gugur %d" % [G.fmt_time(G.play_time), G.deaths])


# ------------------------------------------------------------------ tempur dan AI
func spawn_at(kind: String, pos: Vector3, st := 0):
	var m = lv._spawn("t_" + kind + str(randi() % 9999), kind, pos, st)
	await frames(5)
	return m


func aim_at(target: Vector3) -> void:
	var from: Vector3 = pl.cam.global_position
	var d := target - from
	pl.rotation.y = atan2(-d.x, -d.z)
	pl.head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())


func tempur() -> void:
	print("== TEMPUR DAN AI ==")
	await fresh_scene()
	G.opt_damage_scale = 1.0
	for id in lv.monsters.keys():
		var mm = lv.monsters[id]
		mm.state = 10   # DORMANT agar tidak mengganggu uji
	# a) tembak: makhluk 6 m di depan di koridor timur A05a
	tp(feet(8.0, 0, 5.5))
	pl.rotation.y = -PI / 2.0
	await frames(5)
	var heard := [0]
	G.noise_made.connect(func(_p, _r, k): if k == "tembakan": heard[0] += 1)
	var m = await spawn_at("biasa", Vector3(14.0, 0, 5.5), 0)
	var mag0: int = G.mag
	var shots := 0
	while m.state != 9 and shots < 8:
		aim_at(m.global_position + Vector3(0, 1.0, 0))
		pl.shoot()
		shots += 1
		await secs(0.4)
	check(m.state == 9, "makhluk mati oleh tembakan (%d tembakan)" % shots)
	check(G.mag == mag0 - shots or G.reserve < 8, "amunisi berkurang (mag %d -> %d)" % [mag0, G.mag])
	check(heard[0] >= 1, "tembakan menimbulkan bunyi (%d)" % heard[0])
	check(G.dead.get(m.id, false), "kematian tercatat untuk checkpoint")
	# isi ulang
	var res0: int = G.reserve
	pl.start_reload()
	await secs(2.6)
	check(G.mag == 8 and G.reserve < res0 + 1, "isi ulang berfungsi (mag %d, cadangan %d)" % [G.mag, G.reserve])
	# b) makhluk menyerang pemain
	G.health = 100.0
	var b = await spawn_at("biasa", Vector3(14.0, 0, 5.5), 0)
	b.known_pos = pl.global_position
	b._last_perceived = Time.get_ticks_msec() / 1000.0
	b.set_state(3)
	var t := 0.0
	while G.health >= 100.0 and t < 12.0:
		await frames(6)
		t += 0.1
	check(G.health < 100.0, "Biasa mengejar lewat navmesh dan melukai (%.1f dtk, hp %.0f)" % [t, G.health])
	b.die()
	# c) pendengar dan bunyi
	G.health = 100.0
	tp(feet(10.0, 0, 5.5))
	var pd = await spawn_at("pendengar", Vector3(19.5, 0, 5.5), 1)
	G.emit_noise(Vector3(10.0, 0, 5.5), 6.0, "langkah")
	await frames(3)
	check(pd.state == 2, "Pendengar mendengar langkah 9,5 m (radius 6 x1,6) (state %d)" % pd.state)
	var bs = await spawn_at("biasa", Vector3(10.0, 0, 15.0), 1)
	bs.global_position = Vector3(19.5, 0.0, 5.5) + Vector3(0, 0, 0)
	bs.state = 1
	G.emit_noise(Vector3(10.0, 0, 5.5), 6.0, "langkah")
	await frames(3)
	check(bs.state == 1, "Biasa tidak mendengar langkah 9,5 m (state %d)" % bs.state)
	bs.die()
	pd.die()
	# d) pendengar tidak melihat pemain yang diam
	var p2 = await spawn_at("pendengar", Vector3(14.0, 0, 5.5), 1)
	p2.known_pos = p2.global_position
	pl.velocity = Vector3.ZERO
	tp(feet(11.5, 0, 5.5))
	await secs(4.0)
	check(p2.state != 3 and p2.state != 4 and G.health >= 100.0, "Pendengar mengabaikan pemain yang diam 2,5 m (state %d)" % p2.state)
	p2.die()
	# e) benda lempar menarik makhluk
	var b2 = await spawn_at("biasa", Vector3(20.0, 0, 5.5), 1)
	G.emit_noise(Vector3(16.0, 0, 5.5), 13.0, "benda")
	await frames(3)
	check(b2.state == 2, "benda lempar memancing Biasa (state %d)" % b2.state)
	b2.die()
	# f) cepat menyerang dua gigitan
	G.health = 100.0
	tp(feet(8.0, 0, 5.5))
	var c = await spawn_at("cepat", Vector3(15.0, 0, 5.5), 0)
	c.known_pos = pl.global_position
	c._last_perceived = Time.get_ticks_msec() / 1000.0
	c.set_state(3)
	t = 0.0
	while G.health >= 100.0 and t < 8.0:
		await frames(6)
		t += 0.1
	check(G.health < 100.0, "Cepat menerjang dan melukai (%.1f dtk)" % t)
	c.die()
	# g) tank menyerbu garis lurus dan terpukau di dinding
	G.health = 100.0
	pl.global_position = feet(29.5, -14, 12.0)
	var tk = await spawn_at("tank", Vector3(15.0, -14, 12.0), 0)
	tk.known_pos = pl.global_position
	tk._last_perceived = Time.get_ticks_msec() / 1000.0
	tk.set_state(3)
	var saw_charge := false
	var saw_stagger := false
	t = 0.0
	while t < 14.0 and G.health >= 100.0:
		await frames(6)
		t += 0.1
		if tk.state == 8:
			saw_charge = true
		if tk.state == 6:
			saw_stagger = true
	check(saw_charge or G.health < 100.0, "Tank menyerbu atau menjangkau pemain (charge=%s hp=%.0f)" % [saw_charge, G.health])
	tk.die()
	# h) perban
	G.health = 40.0
	G.bandages = 1
	pl.use_bandage()
	await secs(2.0)
	check(G.health > 75.0 and G.bandages == 0, "perban memulihkan (hp %.0f)" % G.health)
	# i) benda lempar dan pemancar getar
	var noises := [0]
	G.noise_made.connect(func(_p, _r, k): if k == "getar" or k == "benda": noises[0] += 1)
	pl.throw_item("benda")
	await secs(1.5)
	G.emitters = 1
	pl._throw_cd = 0.0
	pl.throw_item("getar")
	await secs(3.0)
	check(noises[0] >= 2, "benda lempar dan pemancar getar menimbulkan bunyi (%d)" % noises[0])
	# j) jongkok dan kebisingan
	var radii := {}
	G.noise_made.connect(func(_p, r, k): radii[k] = max(radii.get(k, 0.0), r))
	Input.action_press("jongkok")
	await secs(0.5)
	check(pl.crouching, "jongkok aktif")
	Input.action_release("jongkok")
	await secs(0.5)
	check(not pl.crouching, "berdiri kembali")


# ------------------------------------------------------------------ mati dan checkpoint
func respawn_test() -> void:
	print("== MATI DAN CHECKPOINT ==")
	await fresh_scene()
	G.opt_damage_scale = 1.0
	tp(feet(-18.0, 0, 10.5))
	await frames(5)
	use("senter")
	G.save_checkpoint(0, pl.global_position, 0.0)
	tp(feet(-2.0, 0, 6.0))
	G.set_flag("radio_pecah")
	G.set_flag("dok_gagal")
	await secs(1.0)
	check(G.checkpoint >= 1, "checkpoint 1 tersimpan")
	var cp_pos: Vector3 = G.cp_pos
	G.add_reserve(5)
	pl.hurt(500.0, pl.global_position + Vector3(1, 0, 0), "uji")
	check(not pl.alive, "pemain gugur")
	await secs(3.2)
	check(G.deaths == 1, "kematian tercatat")
	lv = G.level
	pl = G.player
	await frames(20)
	check(pl.alive, "pemain hidup kembali setelah muat ulang")
	check(pl.global_position.distance_to(cp_pos) < 0.5, "kembali ke checkpoint (%s)" % pl.global_position)
	check(G.flag("dok_gagal") and G.has_item("senter"), "flag dan barang dipulihkan")
	check(G.health >= 60.0, "kesehatan minimal 60 (%.0f)" % G.health)
	check(not G.input_locked, "input tidak terkunci")


# ------------------------------------------------------------------ keterjangkauan interaksi
func jangkau() -> void:
	print("== KETERJANGKAUAN INTERAKSI ==")
	await fresh_scene()
	var space = pl.get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = 0.5
	shape.height = 2.0
	var bad := 0
	for key in lv.interactables:
		var it = lv.interactables[key]
		if not is_instance_valid(it) or not it.enabled:
			continue
		var found := false
		var best := ""
		for r in [0.9, 1.3, 1.7, 2.1, 2.4]:
			for k in 24:
				var a := TAU * k / 24.0
				var base: Vector3 = it.global_position + Vector3(cos(a), 0, sin(a)) * r
				var fl = lv._floor_at(Vector3(base.x, it.global_position.y, base.z))
				if fl == null:
					continue
				if fl.y > it.global_position.y + 0.4 or fl.y < it.global_position.y - 2.2:
					continue
				var stand: Vector3 = fl + Vector3(0, 1.05, 0)
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = shape
				q.transform = Transform3D(Basis.IDENTITY, stand)
				q.collision_mask = 1
				if not space.intersect_shape(q, 1).is_empty():
					continue
				var eye: Vector3 = stand + Vector3(0, 0.6, 0)
				var tgt: Vector3 = it.global_position
				var dir: Vector3 = (tgt - eye)
				if dir.length() > 2.65:
					continue
				var rq := PhysicsRayQueryParameters3D.create(eye, eye + dir.normalized() * 2.7, 3)
				var hit = space.intersect_ray(rq)
				if not hit.is_empty() and hit.collider == it:
					found = true
					best = "%.1f m dari %s" % [dir.length(), stand]
					break
			if found:
				break
		if not found:
			bad += 1
		check(found, "interaktif %s dapat diarahkan pemain (%s) di %s" % [key, best, it.global_position])
	print("  tidak terjangkau: ", bad)
