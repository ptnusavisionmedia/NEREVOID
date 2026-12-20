extends RefCounted
## Peta navigasi KEDUA untuk Penghantam (agen berat r ~0,65; jaring nadir_v2_nav_<k>_berat.res yang dibake dengan agen r 0,8 / t 2,4).
## Mengapa peta terpisah: NavigationLink3D mengikatkan ujungnya ke poligon TERDEKAT di peta (tanpa melihat layer region), sehingga bila jaring
## biasa dan jaring berat berbagi satu peta, tautan layer-2 menempel pada poligon jaring biasa dan tak terpakai agen berat. Pada peta sendiri
## tautan layer-2 (anak MECH_* bernama NavLink_*_berat, meta `aktif`) menyambung poligon jaring berat (dibuktikan uji_nav_pintu.gd).
## Pemakaian (runtime atau uji):
##   var info = NavBerat.buat(station_root, kondisi)            # peta + region + cermin semua tautan layer 2
##   NavBerat.sinkron(info)                                      # panggil setiap kali keadaan MECH berubah (menyalin `enabled`)
##   var jalur: PackedVector3Array = NavBerat.jalur(info, dari, ke)
##   NavBerat.bebaskan(info)
## Peta berat memakai cell_size/cell_height jaring berat (0,1 / 0,1; sama dengan bake_nav.gd) -- hindari galat penggabungan tepi poligon.

const Paths = preload("res://tools/nadir_v2/paths.gd")


static func buat(station: Node, kondisi: int, nav_dir := "") -> Dictionary:
	var dir := nav_dir if nav_dir != "" else Paths.nav_dir()
	var nm := load(dir + "nadir_v2_nav_%d_berat.res" % kondisi) as NavigationMesh
	var map := NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(map, nm.cell_size)         # harus sama dengan sel bake (0,1 m)
	NavigationServer3D.map_set_cell_height(map, nm.cell_height)
	NavigationServer3D.map_set_active(map, true)
	var rg := NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(rg, map)
	NavigationServer3D.region_set_navigation_layers(rg, 2)
	NavigationServer3D.region_set_navigation_mesh(rg, nm)
	NavigationServer3D.region_set_enabled(rg, true)
	var links: Array = []
	for l in station.find_children("NavLink_*", "NavigationLink3D", true, false):
		var nl := l as NavigationLink3D
		if (nl.navigation_layers & 2) == 0:
			continue
		var rid := NavigationServer3D.link_create()
		NavigationServer3D.link_set_map(rid, map)
		NavigationServer3D.link_set_navigation_layers(rid, 2)
		NavigationServer3D.link_set_bidirectional(rid, nl.bidirectional)
		NavigationServer3D.link_set_enabled(rid, nl.enabled)
		var xf := nl.global_transform
		NavigationServer3D.link_set_start_position(rid, xf * nl.start_position)
		NavigationServer3D.link_set_end_position(rid, xf * nl.end_position)
		links.append([nl, rid])
	return {"map": map, "region": rg, "links": links}


static func sinkron(info: Dictionary) -> void:
	for e in info["links"]:
		NavigationServer3D.link_set_enabled(e[1], (e[0] as NavigationLink3D).enabled)


static func jalur(info: Dictionary, dari: Vector3, ke: Vector3) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(info["map"], dari, ke, true, 2)


static func bebaskan(info: Dictionary) -> void:
	for e in info["links"]:
		NavigationServer3D.free_rid(e[1])
	NavigationServer3D.free_rid(info["region"])
	NavigationServer3D.free_rid(info["map"])
