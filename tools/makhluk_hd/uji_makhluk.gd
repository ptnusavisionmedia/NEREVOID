# Uji model makhluk V3: nama node, induk-anak, tinggi, arah wajah, segitiga, bahan.
# godot --headless --path . --script res://tools/makhluk_hd/uji_makhluk.gd   (kode keluar 1 bila gagal)
extends SceneTree

const DIR := "res://assets/nadir/models/makhluk/"
const MANUSIA := {"pinggul": "", "badan": "pinggul", "kepala": "badan", "lenganL": "badan", "lenganR": "badan", "hastaL": "lenganL", "hastaR": "lenganR",
	"pahaL": "pinggul", "pahaR": "pinggul", "betisL": "pahaL", "betisR": "pahaR"}
const ANAKAN := {"badan": "", "kepala": "badan", "kaki1": "badan", "kaki2": "badan", "kaki3": "badan", "kaki4": "badan", "kaki5": "badan", "kaki6": "badan"}
const INDUK := {"badan": "", "kepala": "badan", "cangkangL": "badan", "cangkangR": "badan", "inti": "badan", "lenganL": "badan", "lenganR": "badan",
	"hastaL": "lenganL", "hastaR": "lenganR", "tentakel1": "badan", "tentakel2": "badan", "tentakel3": "badan", "tentakel4": "badan", "tentakel5": "badan", "tentakel6": "badan"}
# nama: [hierarki, tinggi, batas segitiga, node tambahan]
const DAFTAR := {
	"awak_a": [MANUSIA, 1.75, 6000, {}], "awak_b": [MANUSIA, 1.75, 6000, {}], "awak_c": [MANUSIA, 1.75, 6000, {}],
	"selam_berat": [MANUSIA, 2.0, 9000, {"lampu": "kepala"}], "pemburu": [MANUSIA, 2.35, 9000, {}],
	"anakan": [ANAKAN, 0.5, 2500, {}], "induk": [INDUK, 4.5, 20000, {}]}

var gagal := 0


func cek(ok: bool, pesan: String) -> void:
	if not ok:
		gagal += 1
		print("GAGAL ", pesan)


func _init() -> void:
	for nama: String in DAFTAR:
		_uji(nama, DAFTAR[nama])
	print("UJI MAKHLUK ", "LULUS" if gagal == 0 else "GAGAL %d" % gagal)
	quit(1 if gagal > 0 else 0)


func _uji(nama: String, d: Array) -> void:
	var ps := load(DIR + nama + ".glb") as PackedScene
	cek(ps != null, nama + " tidak termuat")
	if ps == null:
		return
	var akar := ps.instantiate() as Node3D
	var h: Dictionary = (d[0] as Dictionary).merged(d[3])
	var tri := 0
	var kotak := AABB()
	var pertama := true
	var semua := akar.find_children("*", "Node3D", true, false)
	cek(semua.size() == h.size(), "%s: %d node, seharusnya %d" % [nama, semua.size(), h.size()])
	for bg: String in h:
		var n := akar.find_child(bg, true, false) as MeshInstance3D
		cek(n != null, "%s: node %s tidak ada" % [nama, bg])
		if n == null:
			continue
		var induk: String = h[bg]
		cek(n.get_parent() == akar if induk == "" else String(n.get_parent().name) == induk, "%s: induk %s = %s" % [nama, bg, n.get_parent().name])
		cek(n.basis.is_equal_approx(Basis.IDENTITY), "%s: %s berputar/berskala saat diam" % [nama, bg])
		cek(n.mesh.get_surface_count() == 1, "%s: %s punya %d permukaan" % [nama, bg, n.mesh.get_surface_count()])
		var mat := n.mesh.surface_get_material(0) as StandardMaterial3D
		var harap := nama + ("_lampu_bahan" if bg == "lampu" else ("_inti_bahan" if bg == "inti" else "_bahan"))
		cek(mat != null and mat.resource_path == DIR + harap + ".tres", "%s: bahan %s bukan %s" % [nama, bg, harap])
		if mat != null:
			cek(mat.albedo_texture != null and mat.normal_texture != null and mat.roughness_texture != null and mat.emission_texture != null, "%s: tekstur kurang" % harap)
		var t := Transform3D.IDENTITY
		var p: Node = n
		while p != akar:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		var ar := n.mesh.surface_get_arrays(0)
		tri += (ar[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		var k := AABB()
		var awal := true
		for v: Vector3 in ar[Mesh.ARRAY_VERTEX]:
			var g := t * v
			if awal:
				k = AABB(g, Vector3.ZERO)
				awal = false
			k = k.expand(g)
		# sendi harus berada di dalam atau tepat di tepi bagiannya
		if bg != "badan" or nama != "induk":
			cek(k.grow(0.06 * float(d[1]) / 2.0).has_point(t.origin), "%s: sendi %s di luar bagiannya" % [nama, bg])
		kotak = k if pertama else kotak.merge(k)
		pertama = false
	cek(absf(kotak.position.y) < 0.01, "%s: kaki di y %.3f" % [nama, kotak.position.y])
	cek(absf(kotak.size.y - float(d[1])) < 0.02, "%s: tinggi %.3f" % [nama, kotak.size.y])
	cek(tri <= int(d[2]), "%s: segitiga %d > %d" % [nama, tri, d[2]])
	var kp := akar.find_child("kepala", true, false) as Node3D
	if kp != null:
		var bk := (kp as MeshInstance3D).get_aabb()
		cek(bk.get_center().z < 0.0, "%s: wajah tidak ke -Z" % nama)
	if nama == "induk":
		var l := akar.find_child("cangkangL", true, false) as Node3D
		cek(l.position.x < 0.0, "induk: cangkangL bukan di -X")
	var tk: Texture2D = (load(DIR + nama + "_bahan.tres") as StandardMaterial3D).albedo_texture
	cek(tk.get_width() <= 2048, nama + ": tekstur terlalu besar")
	print("  %-12s tinggi %.3f  kotak %.2f x %.2f  segitiga %5d/%d  node %d  tekstur %d" % [nama, kotak.size.y, kotak.size.x, kotak.size.z, tri, d[2], semua.size(), tk.get_width()])
	akar.free()
