extends RefCounted
## Jalur keluaran generator V2. Kosong (bawaan) = jalur kanonik. NV2_WORK=<nama> mengarahkan SEMUA keluaran
## (scene, modul, material, navmesh) ke subfolder pribadi supaya beberapa build bisa jalan bersamaan tanpa bentrok.

static func work() -> String:
	return OS.get_environment("NV2_WORK")


## peta V3 (dek H, R, M dan sambungannya di A02, B05, C01) hanya ada bila nama kerja diawali "v3"
static func v3() -> bool:
	return work().begins_with("v3")


## manifes mekanisme/titik; build pribadi (V3 dan uji) menulis ke foldernya sendiri supaya data/nv2 tidak tersentuh
static func data_dir() -> String:
	return out_dir() + "data/" if work() != "" else "res://data/nv2/"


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
