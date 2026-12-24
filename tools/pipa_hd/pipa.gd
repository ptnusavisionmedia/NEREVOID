extends RefCounted
## Memasang model pipa hasil Blender (tools/pipa_hd/bangun.py) ke peta V1/V2 saat generator berjalan.
## Kit diberikan pemanggil karena V1 dan V2 punya Kit masing-masing (pemilik scene dan badan kolisinya berbeda).

const DIR := "res://assets/nadir/models/pipa/"

static var _isi := {}
static var _man := {}


static func manifes() -> Dictionary:
	if _man.is_empty():
		_man = JSON.parse_string(FileAccess.get_file_as_string(DIR + "manifes.json"))
	return _man


static func _berkas(nama: String) -> Array:
	if not _isi.has(nama):
		var d: Array = []
		var src := (load(DIR + nama + ".glb") as PackedScene).instantiate()
		for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
			var p := String(mi.name).split("__")
			d.append([p[0], mi.mesh, load(DIR + "bahan_" + p[1] + ".tres")])
		src.free()
		_isi[nama] = d
	return _isi[nama]


static func _taruh(kit: GDScript, parent: Node, nama: String, mesh: Mesh, bahan: Material, xf: Transform3D) -> void:
	var n := MeshInstance3D.new()
	n.name = "Pipa_" + nama
	n.mesh = mesh
	n.material_override = bahan
	n.transform = xf
	n.set_meta("gabung", true)      # boleh digabung oleh Batch walau bukan PrimitiveMesh
	parent.add_child(n, true)
	n.owner = kit.OWN


## seluruh pipa dan saluran udara satu ruangan (koordinat dunia) beserta tulisan P-03. versi = "v1" | "v2"
static func ruang(kit: GDScript, n: Node3D, versi: String, id: String) -> void:
	var m := manifes()
	for e: Array in _berkas(m.berkas[versi + "_" + id]):
		_taruh(kit, n, e[0], e[1], e[2], Transform3D.IDENTITY)
	for q: Dictionary in m.ruas:
		if q.v != versi or q.ruang != id:
			continue
		for l: Dictionary in q.label:
			var nr := Vector3(l.n[0], l.n[1], l.n[2])
			kit.label(n, "P-03", Vector3(l.p[0], l.p[1], l.p[2]), rad_to_deg(atan2(nr.x, nr.z)), 0.0036, Color(0.05, 0.05, 0.05), 48)


## modul kecil berasal di muka dinding/lantai: "tegak32", "kotak34", "konduit", "partisi19", "robek0"
static func modul(kit: GDScript, parent: Node, nama: String, pos := Vector3.ZERO, rot := Vector3.ZERO) -> void:
	var ada := false
	for e: Array in _berkas("modul"):
		if String(e[0]).get_slice("_", 0) == nama:
			ada = true
			_taruh(kit, parent, e[0], e[1], e[2], Transform3D(Basis.from_euler(rot * (PI / 180.0)), pos))
	if not ada:
		push_error("modul pipa %s tidak ada" % nama)


static func per_tinggi(nama: String, h: float) -> String:
	return nama + str(roundi(h * 10.0))


## hanya kolisi silinder (bentuk terlihat datang dari model)
static func kolisi(kit: GDScript, n: Node3D, pos: Vector3, r: float, h: float, rot := Vector3.ZERO) -> void:
	var c: MeshInstance3D = kit.cyl(n, "KolisiPipa", pos, r, h, kit.mat("black"), true, rot, 12)
	c.get_parent().remove_child(c)
	c.free()
