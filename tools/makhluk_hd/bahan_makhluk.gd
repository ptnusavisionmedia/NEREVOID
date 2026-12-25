# Membuat bahan .tres makhluk dari tekstur panggang.
# godot --headless --path . --script res://tools/makhluk_hd/bahan_makhluk.gd
extends SceneTree

const DIR := "res://assets/nadir/models/makhluk/"
const TEX := "res://assets/nadir/textures/makhluk/"
## bahan kedua untuk bagian menyala: [nama bagian, kuat pendar]
const MENYALA := {"selam_berat": ["lampu", 0.8], "induk": ["inti", 2.2]}


func _init() -> void:
	var n := 0
	for f in DirAccess.get_files_at(TEX):
		if not f.ends_with("_a.jpg"):
			continue
		var nama := f.trim_suffix("_a.jpg")
		n += _simpan(nama, nama + "_bahan", 1.4)
		if MENYALA.has(nama):
			n += _simpan(nama, "%s_%s_bahan" % [nama, MENYALA[nama][0]], MENYALA[nama][1])
	print("BAHAN MAKHLUK ", n)
	quit()


func _simpan(nama: String, berkas: String, pendar: float) -> int:
	var m := StandardMaterial3D.new()
	m.resource_name = berkas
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
	m.emission_enabled = true
	m.emission = Color.BLACK
	m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	m.emission_texture = load(TEX + nama + "_e.jpg")
	m.emission_energy_multiplier = pendar
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return 1 if ResourceSaver.save(m, DIR + berkas + ".tres") == OK else 0
