extends RefCounted
## Memuat model V3 dengan letak bagian aslinya, sehingga bagian bergerak berputar pada porosnya sendiri.

const DIR := "res://assets/nadir/models/item/"
const MATDIR := "res://assets/nadir/materials/"
static var _paket := {}


## Balikan: {nama bagian: Node3D}. Kosong bila model tidak ada.
static func pasang(induk: Node3D, nama: String, hanya: Array = []) -> Dictionary:
	if not _paket.has(nama):
		_paket[nama] = load(DIR + nama + ".glb") if ResourceLoader.exists(DIR + nama + ".glb") else null
	if _paket[nama] == null:
		push_warning("K3: model belum ada: " + nama)
		return {}
	var hasil := {}
	var g: Node3D = (_paket[nama] as PackedScene).instantiate()
	for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name).split("__")
		if not hanya.is_empty() and not (nm[0] in hanya):
			continue
		var tf := Transform3D.IDENTITY
		var n: Node = mi
		while n != g and n is Node3D:
			tf = (n as Node3D).transform * tf
			n = n.get_parent()
		if not hasil.has(nm[0]):
			var poros := Node3D.new()
			poros.name = nm[0]
			poros.transform = tf
			induk.add_child(poros)
			hasil[nm[0]] = poros
		var m := MeshInstance3D.new()
		m.mesh = mi.mesh
		var b: String = nm[1] if nm.size() > 1 else "bake"
		var jalur: String = DIR + nama + "_bahan.tres" if b == "bake" else MATDIR + b + ".tres"
		if ResourceLoader.exists(jalur):
			m.material_override = load(jalur)
		m.transform = (hasil[nm[0]] as Node3D).transform.affine_inverse() * tf
		(hasil[nm[0]] as Node3D).add_child(m)
	g.free()
	return hasil
