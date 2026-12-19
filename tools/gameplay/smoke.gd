extends SceneTree
## Uji asap: muat main.tscn, periksa penempatan objek, makhluk, dan navigasi.
##   godot --headless --path . --script res://tools/gameplay/smoke.gd

var fails := 0
var Game: Node

func check(c: bool, msg: String) -> void:
	if c:
		print("  ok   ", msg)
	else:
		fails += 1
		print("  GAGAL ", msg)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func _initialize() -> void:
	_run()

func _run() -> void:
	Game = root.get_node("Game")
	Game.started = true
	change_scene_to_file("res://scenes/main.tscn")
	await frames(20)
	var lv = Game.level
	check(lv != null, "level terpasang")
	check(Game.player != null, "pemain terdaftar")
	print("marker: ", lv.markers.size(), "  interaktif: ", lv.interactables.size(), "  makhluk: ", lv.monsters.size())
	check(lv.markers.size() >= 29, "29 marker terbaca")
	var need := ["sekat_simpang", "sekat_kontrol", "panel_dok", "panel_kontrol", "panel_daya", "terminal", "brankas", "tuas_gudang", "katup", "pompa", "soket", "tuas", "palka"]
	for k in need:
		check(lv.interactables.has(k), "interaktif " + k)
	# semua interaktif berada di dalam batas stasiun
	for k in lv.interactables:
		var it = lv.interactables[k]
		var p: Vector3 = it.global_position
		if p.x < -45 or p.x > 45 or p.z < -10 or p.z > 30 or p.y < -17 or p.y > 5:
			check(false, "interaktif di luar batas: %s %s" % [k, p])
	# makhluk berdiri di lantai dan berada pada navmesh
	await frames(10)
	var map: RID = lv.nav_region.get_navigation_map()
	for id in lv.monsters:
		var m = lv.monsters[id]
		var cp := NavigationServer3D.map_get_closest_point(map, m.global_position)
		var d := cp.distance_to(m.global_position)
		check(d < 1.2, "%s dekat navmesh (%.2f m) di %s" % [id, d, m.global_position])
	# jalur navigasi dari beberapa titik penting
	var a: Vector3 = lv.markers["TitikMulai"]
	var targets := ["SimpangSerangan", "PanelKontrol", "ModulDaya", "PanelDaya"]
	for t in targets:
		var path := NavigationServer3D.map_get_path(map, a, lv.markers[t], true)
		check(path.size() > 1, "jalur navmesh TitikMulai -> " + t + " (%d titik)" % path.size())
	# jalur navmesh antar-dek per kondisi
	for k in [3, 4]:
		lv.set_kondisi(k, false)
		await frames(6)
		for t in ["TuasPeluncuran", "SoketAktuator", "Palka", "KapalSelam", "Pompa"]:
			var path := NavigationServer3D.map_get_path(map, a, lv.markers[t], true)
			var ok: bool = path.size() > 1 and path[path.size() - 1].distance_to(lv.markers[t]) < 1.8
			if k == 3 and t != "Pompa":
				ok = not ok   # drainase terisolasi pada kondisi 3: hanggar memang tak terjangkau
			check(ok, "kond %d: jalur TitikMulai -> %s (%d titik, akhir %.1f m dari target)" % [k, t, path.size(), path[path.size() - 1].distance_to(lv.markers[t]) if path.size() > 0 else -1.0])
	lv.set_kondisi(3, false)
	await frames(6)
	var pth := NavigationServer3D.map_get_path(map, lv.markers["KisiInspeksi"], lv.markers["Pompa"], true)
	check(pth.size() > 1, "jalur Kisi inspeksi -> Pompa")
	lv.set_kondisi(4, false)
	await frames(6)
	var pt2 := NavigationServer3D.map_get_path(map, lv.markers["Monster_Tank_Jalur"], lv.markers["Palka"], true)
	check(pt2.size() > 1, "jalur Tank_Jalur -> Palka hanggar")
	print("== hasil: ", "LULUS" if fails == 0 else "%d GAGAL" % fails)
	quit(1 if fails > 0 else 0)
