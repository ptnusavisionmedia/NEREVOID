extends RefCounted
## Peta navigasi KEDUA untuk Penghantam (agen berat r ~0,65). Salinan logika tools/nadir_v2/nav_berat.gd (permintaan INT-PETA P3).
## Jaring berat tidak boleh berbagi peta dengan jaring biasa: NavigationLink3D terikat ke poligon TERDEKAT tanpa melihat layer.
## Tautan layer 2 (anak MECH_* bernama NavLink_*_berat, meta `aktif`) dicerminkan ke peta ini; `sinkron` menyalin `enabled`.

const NAV_BERAT := "res://data/nav_v2/nadir_v2_nav_%d_berat.res"


static func buat(station: Node, kondisi: int, jaring := "") -> Dictionary:
	var pola: String = NAV_BERAT if jaring == "" else jaring.replace("%d.res", "%d_berat.res")
	var path: String = pola % clampi(kondisi, 0, 4)
	if not ResourceLoader.exists(path):
		return {}
	var nm: NavigationMesh = load(path) as NavigationMesh
	if nm == null:
		return {}
	var map: RID = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(map, nm.cell_size)
	NavigationServer3D.map_set_cell_height(map, nm.cell_height)
	NavigationServer3D.map_set_active(map, true)
	var rg: RID = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(rg, map)
	NavigationServer3D.region_set_navigation_layers(rg, 2)
	NavigationServer3D.region_set_navigation_mesh(rg, nm)
	NavigationServer3D.region_set_enabled(rg, true)
	var links: Array = []
	for l in station.find_children("NavLink_*", "NavigationLink3D", true, false):
		var nl := l as NavigationLink3D
		if (nl.navigation_layers & 2) == 0:
			continue
		var rid: RID = NavigationServer3D.link_create()
		NavigationServer3D.link_set_map(rid, map)
		NavigationServer3D.link_set_navigation_layers(rid, 2)
		NavigationServer3D.link_set_bidirectional(rid, nl.bidirectional)
		NavigationServer3D.link_set_enabled(rid, nl.enabled)
		var xf: Transform3D = nl.global_transform
		NavigationServer3D.link_set_start_position(rid, xf * nl.start_position)
		NavigationServer3D.link_set_end_position(rid, xf * nl.end_position)
		links.append([nl, rid])
	return {"map": map, "region": rg, "links": links, "kondisi": kondisi, "pola": pola}


static func ganti_kondisi(info: Dictionary, kondisi: int) -> void:
	if info.is_empty() or int(info["kondisi"]) == kondisi:
		return
	var path: String = str(info.get("pola", NAV_BERAT)) % clampi(kondisi, 0, 4)
	if ResourceLoader.exists(path):
		NavigationServer3D.region_set_navigation_mesh(info["region"], load(path) as NavigationMesh)
		info["kondisi"] = kondisi


static func sinkron(info: Dictionary) -> void:
	if info.is_empty():
		return
	for e in info["links"]:
		if is_instance_valid(e[0]):
			NavigationServer3D.link_set_enabled(e[1], (e[0] as NavigationLink3D).enabled)


static func jalur(info: Dictionary, dari: Vector3, ke: Vector3) -> PackedVector3Array:
	if info.is_empty():
		return PackedVector3Array()
	return NavigationServer3D.map_get_path(info["map"], dari, ke, true, 2)


static func bebaskan(info: Dictionary) -> void:
	if info.is_empty():
		return
	for e in info["links"]:
		NavigationServer3D.free_rid(e[1])
	NavigationServer3D.free_rid(info["region"])
	NavigationServer3D.free_rid(info["map"])
