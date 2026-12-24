extends SceneTree
## Membuat bahan pipa (.tres) dari tekstur hasil tekstur.py.

const T := "res://assets/nadir/textures/pipa/"
const D := "res://assets/nadir/models/pipa/"


func _init() -> void:
	for nm: String in ["kuning", "abu", "galvanis", "besi", "karat"]:
		var m := StandardMaterial3D.new()
		m.resource_name = "pipa_" + nm
		m.albedo_texture = load(T + nm + "_a.jpg")
		var orm: Texture2D = load(T + nm + "_o.jpg")
		m.roughness = 1.0
		m.roughness_texture = orm
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic = 1.0
		m.metallic_texture = orm
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		m.normal_enabled = true
		m.normal_texture = load(T + nm + "_n.jpg")
		_simpan(m, nm)
	var h := StandardMaterial3D.new()
	h.resource_name = "pipa_hitam"
	h.albedo_color = Color(0.03, 0.03, 0.032)
	h.roughness = 0.7
	_simpan(h, "hitam")
	var t := StandardMaterial3D.new()
	t.resource_name = "pipa_tetes"
	t.albedo_color = Color(0.12, 0.5, 0.44)
	t.roughness = 0.08
	_simpan(t, "tetes")
	print("BAHAN PIPA selesai")
	quit()


func _simpan(m: StandardMaterial3D, nm: String) -> void:
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var e := ResourceSaver.save(m, D + "bahan_" + nm + ".tres")
	if e != OK:
		push_error("gagal menyimpan bahan " + nm)
