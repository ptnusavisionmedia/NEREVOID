extends RefCounted
## Optimasi render ala pipeline produksi, dijalankan oleh generator sebelum scene disimpan:
##  1. Ratakan instance prop menjadi node biasa (sumber modular tetap ada di modules/).
##  2. Gabung semua mesh statis opak (dan decal) per material per chunk ruang, sehingga
##     ribuan draw call menjadi ratusan. Mesh bersyarat (kondisi map) dan transparan tidak digabung.
##  3. Chunk sadar-lampu: renderer Mobile hanya menerapkan 8 OmniLight + 8 SpotLight per mesh,
##     jadi chunk yang terkena lebih dari 8 lampu dibagi dua lagi sampai batas minimum.
##  4. Statistik: mesh sebelum/sesudah, grup, jumlah lampu maksimum per chunk.

const CELL := 6.0
const MIN_CELL := 1.0
const DECAL_CELL := 8.0   # decal tipis tanpa bayangan: chunk lebih besar, lebih sedikit draw call
const DECAL_MIN_CELL := 4.0
const MAX_LIGHTS := 8
const MAX_TILE := 3.2   # kotak lebih besar dipecah jadi ubin agar culling & batas lampu bekerja


static func optimize(deck: Node3D) -> Dictionary:
	var st := {"meshes_before": 0, "chunks": 0, "max_lights": 0, "over_limit": 0, "flattened": 0, "lights": 0}
	st.flattened = _flatten(deck, deck)
	var lights: Array = []
	_collect_lights(deck, Transform3D.IDENTITY, lights)
	st.lights = lights.size()
	var items: Array = []
	var originals: Array = []
	_collect_meshes(deck, Transform3D.IDENTITY, items, originals)
	st.meshes_before = originals.size()
	var by_mat := {}
	for it in items:
		var mid: int = (it.mat as Material).get_instance_id()
		if not by_mat.has(mid):
			by_mat[mid] = []
		by_mat[mid].append(it)
	var serial := 0
	for mid in by_mat:
		var list: Array = by_mat[mid]
		var mat: BaseMaterial3D = list[0].mat
		var is_decal: bool = mat.resource_name == "decal"
		var chunks := _chunk(list, DECAL_CELL if is_decal else CELL, lights, DECAL_MIN_CELL if is_decal else MIN_CELL)
		for g in chunks:
			var bb := _union(g)
			var lc := _light_count(bb, lights)
			st.max_lights = maxi(st.max_lights, lc)
			if lc > MAX_LIGHTS:
				st.over_limit += 1
			var sf := SurfaceTool.new()
			sf.begin(Mesh.PRIMITIVE_TRIANGLES)
			for it in g:
				sf.append_from(it.mesh as Mesh, 0, it.xf)
			var am := sf.commit()
			var mi := MeshInstance3D.new()
			var label := String(mat.resource_name) if mat.resource_name != "" else String(mat.resource_path.get_file().get_basename())
			serial += 1
			mi.name = "Fusao_%s_%d" % [label if label != "" else "mat", serial]
			mi.mesh = am
			mi.material_override = mat
			if mat.resource_name == "decal":
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			deck.add_child(mi, true)
			mi.owner = deck
			st.chunks += 1
	for n in originals:
		(n as Node).get_parent().remove_child(n)
		(n as Node).free()
	return st


# ---------------------------------------------------------------- ratakan instance
static func _flatten(node: Node, deck: Node) -> int:
	var count := 0
	for child in node.get_children():
		if child is Node3D and child.scene_file_path != "":
			var c3 := child as Node3D
			var nm := String(c3.name)
			var holder := Node3D.new()
			holder.transform = c3.transform
			for mk in c3.get_meta_list():
				holder.set_meta(mk, c3.get_meta(mk))
			var groups := c3.get_groups()
			var idx := c3.get_index()
			var kids := c3.get_children()
			for gc in kids:
				c3.remove_child(gc)
			node.remove_child(c3)
			c3.free()
			holder.name = nm
			node.add_child(holder, true)
			node.move_child(holder, idx)
			holder.owner = deck
			for g in groups:
				if not String(g).begins_with("_"):
					holder.add_to_group(g, true)
			for gc in kids:
				holder.add_child(gc)
				_own_rec(gc, deck)
			count += 1
		else:
			count += _flatten(child, deck)
	return count


static func _own_rec(n: Node, deck: Node) -> void:
	n.owner = deck
	if n.scene_file_path != "":
		return   # instance bersarang (mis. GLB): isinya tetap milik scene aslinya
	for c in n.get_children():
		_own_rec(c, deck)


# ---------------------------------------------------------------- koleksi
static func _eligible(mi: MeshInstance3D) -> bool:
	if not mi.visible or mi.mesh == null or not (mi.mesh is PrimitiveMesh or mi.has_meta("gabung")):
		return false
	var m := mi.material_override
	if m == null or not (m is BaseMaterial3D):
		return false
	var bm := m as BaseMaterial3D
	if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and bm.resource_name != "decal":
		return false
	return true


static var _tile_meshes := {}


static func _tile_mesh(size: Vector3) -> BoxMesh:
	var k := "%.3f,%.3f,%.3f" % [size.x, size.y, size.z]
	if not _tile_meshes.has(k):
		var m := BoxMesh.new()
		m.size = size
		_tile_meshes[k] = m
	return _tile_meshes[k]


static func _collect_meshes(node: Node, xf: Transform3D, out: Array, originals: Array) -> void:
	for c in node.get_children():
		if not (c is Node3D):
			continue
		var c3 := c as Node3D
		if c3.has_meta("kond"):
			continue
		var cx := xf * c3.transform
		if c3 is MeshInstance3D and _eligible(c3 as MeshInstance3D):
			var mi := c3 as MeshInstance3D
			originals.append(mi)
			if mi.mesh is BoxMesh and ((mi.mesh as BoxMesh).size.x > MAX_TILE or (mi.mesh as BoxMesh).size.y > MAX_TILE or (mi.mesh as BoxMesh).size.z > MAX_TILE):
				var s := (mi.mesh as BoxMesh).size
				var n := Vector3i(maxi(1, ceili(s.x / MAX_TILE)), maxi(1, ceili(s.y / MAX_TILE)), maxi(1, ceili(s.z / MAX_TILE)))
				var sub := Vector3(s.x / n.x, s.y / n.y, s.z / n.z)
				var tm := _tile_mesh(sub)
				for ix in n.x:
					for iy in n.y:
						for iz in n.z:
							var off := Vector3(-s.x / 2.0 + (ix + 0.5) * sub.x, -s.y / 2.0 + (iy + 0.5) * sub.y, -s.z / 2.0 + (iz + 0.5) * sub.z)
							var tx := cx * Transform3D(Basis.IDENTITY, off)
							out.append({"mesh": tm, "xf": tx, "mat": mi.material_override, "aabb": tx * tm.get_aabb()})
			else:
				out.append({"mesh": mi.mesh, "xf": cx, "mat": mi.material_override, "aabb": cx * mi.mesh.get_aabb()})
		elif not (c3 is CollisionObject3D) and not (c3 is OccluderInstance3D):
			_collect_meshes(c3, cx, out, originals)


static func _collect_lights(node: Node, xf: Transform3D, out: Array) -> void:
	for c in node.get_children():
		if not (c is Node3D):
			continue
		var c3 := c as Node3D
		var cx := xf * c3.transform
		if c3 is OmniLight3D:
			out.append([cx.origin, (c3 as OmniLight3D).omni_range])
		elif c3 is SpotLight3D:
			out.append([cx.origin, (c3 as SpotLight3D).spot_range])
		_collect_lights(c3, cx, out)


# ---------------------------------------------------------------- chunk sadar-lampu
static func _union(g: Array) -> AABB:
	var bb: AABB = g[0].aabb
	for i in range(1, g.size()):
		bb = bb.merge(g[i].aabb)
	return bb


static func _light_count(bb: AABB, lights: Array) -> int:
	var n := 0
	for l in lights:
		var p: Vector3 = l[0]
		var q := p.clamp(bb.position, bb.end)
		if p.distance_to(q) <= float(l[1]):
			n += 1
	return n


static func _chunk(items: Array, size: float, lights: Array, min_cell := MIN_CELL) -> Array:
	var cells := {}
	for it in items:
		var c: Vector3 = (it.aabb as AABB).get_center()
		var k := Vector3i(floori(c.x / size), floori(c.y / size), floori(c.z / size))
		if not cells.has(k):
			cells[k] = []
		cells[k].append(it)
	var out: Array = []
	for k in cells:
		var g: Array = cells[k]
		if g.size() > 1 and size > min_cell and _light_count(_union(g), lights) > MAX_LIGHTS:
			out.append_array(_chunk(g, size * 0.5, lights, min_cell))
		else:
			out.append(g)
	return out
