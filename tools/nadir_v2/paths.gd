extends RefCounted
## Jalur keluaran generator V2. Kosong (bawaan) = jalur kanonik. NV2_WORK=<nama> mengarahkan SEMUA keluaran
## (scene, modul, material, navmesh) ke subfolder pribadi supaya beberapa build bisa jalan bersamaan tanpa bentrok.

static func work() -> String:
	return OS.get_environment("NV2_WORK")


static func out_dir() -> String:
	var w := work()
	return "res://scenes/levels/nadir_v2/" + (w + "/" if w != "" else "")


static func mod_dir() -> String:
	return out_dir() + "modules/"


static func mat_dir() -> String:
	var w := work()
	return "res://assets/nadir_v2/materials" + ("_" + w if w != "" else "") + "/"


static func nav_dir() -> String:
	var w := work()
	return "res://data/nav_v2/" + (w + "/" if w != "" else "")


static func station() -> String:
	return out_dir() + "stasiun_nadir.tscn"
