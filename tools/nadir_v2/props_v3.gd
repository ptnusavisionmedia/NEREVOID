extends RefCounted
## Modul perabot peta V3: mesh Blender (tools/perabot_hd/m_v3.py) + kotak kolisi. Depan = +Z, asal = tengah alas di lantai
## (modul dinding: z 0 = muka dinding). Ditulis ke folder modul build V3 yang sama dengan modul lain, jadi Rm.put bisa memakainya.

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Props = preload("res://tools/nadir_v2/props.gd")
const D := "res://assets/nadir_v2/models/perabot_v3/"

## nama: [[pusat, ukuran], ...]
const KOLISI := {
	"ranjang_susun": [[Vector3(0, 0.88, 0), Vector3(2.1, 1.76, 0.92)]],
	"nakas": [[Vector3(0, 0.3, 0), Vector3(0.5, 0.6, 0.44)]],
	"meja_makan": [[Vector3(0, 0.38, 0), Vector3(1.8, 0.761, 0.8)]],
	"meja_polos": [[Vector3(0, 0.381, 0), Vector3(1.5, 0.7625, 0.68)]],
	"rak_dinding": [[Vector3(0, -0.012, 0.15), Vector3(1.2, 0.024, 0.28)], [Vector3(0, 0.408, 0.15), Vector3(1.2, 0.024, 0.28)]],
	"bangku": [[Vector3(0, 0.2275, 0), Vector3(1.8, 0.455, 0.32)]],
	"dapur_kompor": [[Vector3(0, 0.456, 0), Vector3(1.22, 0.912, 0.76)]],
	"dapur_bak": [[Vector3(0, 0.456, 0), Vector3(1.78, 0.912, 0.7)]],
	"kulkas": [[Vector3(0, 0.975, 0), Vector3(0.86, 1.95, 0.76)]],
	"ranjang_klinik": [[Vector3(0, 0.32, 0), Vector3(2.02, 0.64, 0.84)], [Vector3(-0.98, 0.7, 0), Vector3(0.06, 0.6, 0.84)]],
	"lemari_obat": [[Vector3(0, 0.98, 0), Vector3(1.02, 1.96, 0.44)]],
	"wastafel": [[Vector3(0, 0.76, 0.23), Vector3(0.56, 0.22, 0.46)]],
	"meja_lab": [[Vector3(0, 0.455, 0), Vector3(2.0, 0.91, 0.76)]],
	"lemari_asam": [[Vector3(0, 1.15, 0), Vector3(1.52, 2.3, 0.8)]],
	"tabung_sampel": [[Vector3(0, 1.4, 0), Vector3(1.2, 2.8, 1.2)]],
	"laci_jenazah": [[Vector3(0, 1.05, 0), Vector3(2.4, 2.1, 0.94)]],
	"laci_jenazah_buka": [[Vector3(0, 1.05, 0), Vector3(2.4, 2.1, 0.94)], [Vector3(0, 0.67, 0.95), Vector3(0.7, 1.34, 1.0)]],
	"meja_otopsi": [[Vector3(0, 0.44, 0), Vector3(2.1, 0.881, 0.78)]],
	"rak_senjata": [[Vector3(0, 1.0, 0), Vector3(1.62, 2.0, 0.4)]],
	"turbin": [[Vector3(0, 0.14, 0), Vector3(4.6, 0.28, 1.9)], [Vector3(0.1, 1.1, 0), Vector3(4.2, 1.75, 1.65)]],
	"papan_ukur": [[Vector3(0, 1.05, -0.08), Vector3(2.4, 2.1, 0.2)]],
	"sarang_gumpal": [[Vector3(0, 0.28, 0), Vector3(1.3, 0.56, 1.05)]],
	"sarang_telur": [[Vector3(0, 0.31, 0), Vector3(0.95, 0.62, 0.8)]],      # > max_climb 0,45: navmesh memutar, tidak lewat atasnya
	"sarang_dinding": [],
	"sarang_pilar": [],
	"sarang_kantong": [],
}


static func bahan(nama: String) -> StandardMaterial3D:
	var path := D + nama + "_bahan.tres"
	if ResourceLoader.exists(path):
		return load(path)
	var t := D + "tekstur/" + nama
	var m := StandardMaterial3D.new()
	m.resource_name = "p3_" + nama
	m.albedo_texture = load(t + "_a.jpg")
	var orm: Texture2D = load(t + "_o.jpg")
	m.roughness = 1.0
	m.roughness_texture = orm
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 1.0
	m.metallic_texture = orm
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.normal_enabled = true
	m.normal_texture = load(t + "_n.jpg")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ResourceSaver.save(m, path)
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)


static func build_all() -> void:
	for nama: String in KOLISI:
		var r := Props._new(nama, not (KOLISI[nama] as Array).is_empty())
		for k: Array in KOLISI[nama]:
			Kit.add_box_shape(r, k[0], k[1])
		var glb := D + nama + ".glb"
		if ResourceLoader.exists(glb):
			var src := (load(glb) as PackedScene).instantiate()
			for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
				var jenis := String(mi.name).get_slice("__", 1)
				for bagian: Mesh in Props._potong(mi.mesh):
					var n := MeshInstance3D.new()
					n.name = mi.name
					n.mesh = bagian
					n.material_override = bahan(nama) if jenis == "bake" else Kit.mat(jenis)
					n.transform = mi.transform
					n.set_meta("gabung", true)
					r.add_child(n, true)
					n.owner = r
			src.free()
			Props.sambung(r)
		else:
			push_error("props_v3: model belum ada " + glb)
		Kit.save_scene(r, Props.path(nama))
		r.free()
