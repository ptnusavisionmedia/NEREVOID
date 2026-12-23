# Membuat bahan .tres tiap item dari tekstur panggang. godot --headless --path . --script res://tools/item_hd/bahan_item.gd
extends SceneTree

const DIR := "res://assets/nadir/models/item/"
# Daun pintu besar digambar lebih dulu supaya ruangan di baliknya tidak ikut dihitung (palka C04: 5,0 -> 2,3 ms).
const DULUAN := ["palka", "daun_sekat", "daun_lab", "segel_barat", "segel_timur", "pintu_balik", "pintu_brankas", "gerbang_uap"]
const TEX := "res://assets/nadir/textures/item/"


func _init() -> void:
	var n := 0
	for f in DirAccess.get_files_at(TEX):
		if not f.ends_with("_a.jpg"):
			continue
		var nama := f.trim_suffix("_a.jpg")
		var m := StandardMaterial3D.new()
		m.resource_name = "i_" + nama
		m.albedo_texture = load(TEX + nama + "_a.jpg")
		var orm: Texture2D = load(TEX + nama + "_o.jpg")
		m.roughness = 1.0
		m.roughness_texture = orm
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic = 1.0
		m.metallic_texture = orm
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		m.normal_enabled = true
		m.normal_texture = load(TEX + nama + "_n.jpg")
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if nama in DULUAN:
			m.render_priority = -100
		ResourceSaver.save(m, DIR + nama + "_bahan.tres")
		n += 1
	print("BAHAN ITEM ", n)
	quit()
