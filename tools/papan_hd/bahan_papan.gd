extends SceneTree
## Membuat satu bahan untuk semua papan dari atlas cetak.py.

const T := "res://assets/nadir/textures/papan/"
const D := "res://assets/nadir/models/papan/"


func _init() -> void:
	var m := StandardMaterial3D.new()
	m.resource_name = "papan"
	m.albedo_texture = load(T + "cetak_a.png")
	m.roughness = 1.0
	m.roughness_texture = load(T + "cetak_o.png")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 0.0
	m.metallic_specular = 0.45
	m.emission_enabled = true
	m.emission = Color.BLACK                         # operator tambah: hitam + tekstur
	m.emission_texture = load(T + "cetak_e.png")
	m.emission_energy_multiplier = 1.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var e := ResourceSaver.save(m, D + "bahan_papan.tres")
	print("BAHAN PAPAN ", "selesai" if e == OK else "GAGAL")
	quit(0 if e == OK else 1)
