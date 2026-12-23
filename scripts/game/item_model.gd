## Model item interaksi hasil Blender (tools/item_hd), dipakai generator V1/V2 dan skrip permainan.
## Satu GLB per item; mesh bernama <bagian>__<bahan>. Bahan "bake" = tekstur panggang item itu.
extends RefCounted

const DIR := "res://assets/nadir/models/item/"
const MATDIR_V1 := "res://assets/nadir/materials/"

static var _isi := {}


static func _bagian(item: String) -> Dictionary:
	if not _isi.has(item):
		var d := {}
		var src := (load(DIR + item + ".glb") as PackedScene).instantiate()
		for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
			var nm := String(mi.name).split("__")
			if not d.has(nm[0]):
				d[nm[0]] = []
			d[nm[0]].append([mi.mesh, nm[1]])
		src.free()
		_isi[item] = d
	return _isi[item]


## Menaruh satu bagian item sebagai MeshInstance3D di bawah `parent`.
## own = pemilik scene (generator); ganti = {bahan: bahan_pengganti}; mat = pembuat bahan Kit (default: bahan V1).
static func pasang(parent: Node, item: String, bagian := "utuh", pos := Vector3.ZERO, rot := Vector3.ZERO,
		own: Node = null, ganti := {}, mat := Callable(), skala := Vector3.ONE) -> Array[MeshInstance3D]:
	var hasil: Array[MeshInstance3D] = []
	var d := _bagian(item)
	if not d.has(bagian):
		push_error("item %s tidak punya bagian %s" % [item, bagian])
		return hasil
	for e: Array in d[bagian]:
		var n := MeshInstance3D.new()
		n.name = item + "_" + bagian
		n.mesh = e[0]
		var b: String = ganti.get(e[1], e[1])
		if b == "bake":
			n.material_override = load(DIR + item + "_bahan.tres")
		elif mat.is_valid():
			n.material_override = mat.call(b)
		else:
			n.material_override = load(MATDIR_V1 + b + ".tres")
		n.transform = Transform3D(Basis.from_euler(rot * (PI / 180.0)).scaled_local(skala), pos)
		n.set_meta("gabung", true)   # boleh digabung oleh Batch walau bukan PrimitiveMesh
		parent.add_child(n, true)
		if own != null:
			n.owner = own
		hasil.append(n)
	return hasil
