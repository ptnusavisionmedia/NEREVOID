extends RefCounted
## Optimasi render ala pipeline produksi, dijalankan oleh generator sebelum scene disimpan:
##  1. Ratakan instance prop menjadi node biasa (sumber modular tetap ada di modules/).
##  2. Gabung semua mesh statis opak (dan decal) per material per chunk ruang, sehingga
##     ribuan draw call menjadi ratusan. Mesh bersyarat (kondisi map) dan transparan tidak digabung.
##  3. Chunk sadar-lampu: renderer Mobile hanya menerapkan 8 OmniLight + 8 SpotLight per mesh,
##     jadi chunk yang terkena lebih dari 8 lampu dibagi dua lagi sampai batas minimum.
##  4. Statistik: mesh sebelum/sesudah, grup, jumlah lampu maksimum per chunk.

const Kulit = preload("res://tools/nadir_v2/kulit.gd")
const CELL := 6.0
const MIN_CELL := 1.0
const DECAL_CELL := 8.0   # decal tipis tanpa bayangan: chunk lebih besar, lebih sedikit draw call
const DECAL_MIN_CELL := 4.0
const MAX_LIGHTS := 8
const HIDE_FACES := true   # nv2_: buang muka yang menempel pada permukaan benda padat dan menghadap ke dalamnya (tak pernah terlihat)
const MAX_TILE := 3.2   # kotak lebih besar dipecah jadi ubin agar culling & batas lampu bekerja


static func nv2_reset() -> void:
	_sep_reg = {}


static func optimize(deck: Node3D) -> Dictionary:
	var st := {"meshes_before": 0, "chunks": 0, "max_lights": 0, "over_limit": 0, "flattened": 0, "lights": 0}
	st.flattened = _flatten(deck, deck)
	st["kulit"] = Kulit.terapkan(deck, deck)
	var lights: Array = []
	_collect_lights(deck, Transform3D.IDENTITY, lights)
	st.lights = lights.size()
	var items: Array = []
	var originals: Array = []
	_collect_meshes(deck, Transform3D.IDENTITY, items, originals)
	st.meshes_before = originals.size()
	var mech_items: Array = []
	_collect_mech_boxes(deck, Transform3D.IDENTITY, false, mech_items)
	st["muka_diangkat"] = _pisahkan_sebidang(items + mech_items)
	for mi_it in mech_items:
		if bool(mi_it.get("diubah", false)):
			var nd: MeshInstance3D = mi_it.node
			nd.mesh = mi_it.mesh
			nd.transform = (mi_it.pxf as Transform3D).affine_inverse() * (mi_it.xf as Transform3D)
	items = _potong_kulit(items)
	var by_mat := {}
	for it in items:
		var mid: int = (it.mat as Material).get_instance_id()
		if not by_mat.has(mid):
			by_mat[mid] = []
		by_mat[mid].append(it)
	var serial := 0
	var baru: Array = []
	# nv2_ (INT-PETA): muka tersembunyi (menempel pada permukaan benda padat dan menghadap ke dalamnya) dibuang saat penggabungan
	var solids := _collect_solids(deck)
	var idx := _index_solids(solids)
	st["muka_dibuang"] = 0
	st["muka_total"] = 0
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
				print("   [batch] chunk %s > %d lampu (%d) di %s" % [str(mat.resource_path.get_file()), MAX_LIGHTS, lc, str(bb)])
			var sf := SurfaceTool.new()
			sf.begin(Mesh.PRIMITIVE_TRIANGLES)
			for it in g:
				sf.append_from(it.mesh as Mesh, 0, it.xf)
			sf.index()
			var am := sf.commit()
			if HIDE_FACES and not is_decal and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				var r: Array = _strip_hidden(am, solids, idx)
				am = r[0]
				st["muka_dibuang"] += r[1]
				st["muka_total"] += r[2]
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
			if not is_decal:
				baru.append(mi)
	st["segitiga_dibersihkan"] = _bersihkan(baru)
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
		if String(c3.name).begins_with("MECH_"):
			continue   # nv2_: mekanisme bergerak/berstatus tidak digabung ke mesh statis (KONTRAK §4)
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
				var it := {"mesh": mi.mesh, "xf": cx, "mat": mi.material_override, "aabb": cx * mi.mesh.get_aabb()}
				if mi.has_meta("kulit_ukuran"):
					it["sz"] = mi.get_meta("kulit_ukuran")
				if mi.has_meta("kulit"):
					it["kulit"] = true
				out.append(it)
		elif not (c3 is CollisionObject3D) and not (c3 is OccluderInstance3D):
			_collect_meshes(c3, cx, out, originals)


## model kulit yang panjang dipotong per sel supaya batas lampu per chunk tetap berlaku
static func _potong_kulit(items: Array) -> Array:
	var out: Array = []
	for it: Dictionary in items:
		var s: Vector3 = (it.mesh as Mesh).get_aabb().size
		if not it.has("kulit") or maxf(s.x, maxf(s.y, s.z)) <= MAX_TILE:
			out.append(it)
			continue
		for m: Mesh in _belah(it.mesh):
			out.append({"mesh": m, "xf": it.xf, "mat": it.mat, "aabb": (it.xf as Transform3D) * m.get_aabb()})
	return out


static func _belah(mesh: Mesh) -> Array:
	var arr := mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var tg: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var sel := {}
	for t in ix.size() / 3:
		var k := Vector3i(((vs[ix[t * 3]] + vs[ix[t * 3 + 1]] + vs[ix[t * 3 + 2]]) / 4.5).floor())
		if not sel.has(k):
			sel[k] = []
		sel[k].append(t)
	var hasil: Array = []
	for k in sel:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t: int in sel[k]:
			for j in 3:
				var i := ix[t * 3 + j]      # atribut lengkap: digabung Batch bersama mesh yang punya UV dan tangen
				st.set_normal(ns[i])
				st.set_uv(uv[i])
				st.set_tangent(Plane(tg[i * 4], tg[i * 4 + 1], tg[i * 4 + 2], tg[i * 4 + 3]))
				st.add_vertex(vs[i])
		st.index()
		hasil.append(st.commit())
	return hasil


static func _collect_lights(node: Node, xf: Transform3D, out: Array) -> void:
	for c in node.get_children():
		if not (c is Node3D):
			continue
		var c3 := c as Node3D
		if not c3.visible:
			continue   # nv2_: lampu pada keadaan mekanisme tidak aktif (S_*) tidak dihitung; audit_b memeriksa kasus terburuk terpisah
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


# ---------------------------------------------------------------- nv2_: pembuangan muka tersembunyi
## kotak padat (kolisi BoxShape3D) dalam ruang dek: {c: pusat, b: basis, h: setengah ukuran, aabb}. MECH_*, badan 'kaca', dan kotak
## tipis (< 8 cm: pagar/penutup tak terlihat) dikecualikan.
static func _collect_solids(deck: Node3D) -> Array:
	var out: Array = []
	_solids_rec(deck, Transform3D.IDENTITY, out)
	return out


static func _solids_rec(node: Node, xf: Transform3D, out: Array) -> void:
	for c in node.get_children():
		if not (c is Node3D):
			continue
		var c3 := c as Node3D
		if String(c3.name).begins_with("MECH_") or c3.has_meta("kond") or c3.has_meta("kaca"):
			continue
		var cx := xf * c3.transform
		if c3 is CollisionShape3D:
			var sh: Shape3D = (c3 as CollisionShape3D).shape
			if sh is BoxShape3D and not (c3.get_parent() is Area3D):
				var sz: Vector3 = (sh as BoxShape3D).size
				if minf(sz.x, minf(sz.y, sz.z)) >= 0.08 and absf(cx.basis.x.length() - 1.0) < 0.01:
					var b := cx.basis.orthonormalized()
					var h := sz / 2.0
					var lo := Vector3(INF, INF, INF)
					var hi := Vector3(-INF, -INF, -INF)
					for i in 8:
						var corner := Vector3(h.x * (1 if i & 1 else -1), h.y * (1 if i & 2 else -1), h.z * (1 if i & 4 else -1))
						var w := cx.origin + b * corner
						lo = lo.min(w)
						hi = hi.max(w)
					out.append({"c": cx.origin, "b": b, "h": h, "aabb": AABB(lo, hi - lo)})
		elif c3 is Area3D:
			continue
		else:
			_solids_rec(c3, cx, out)


const IDX_CELL := 2.0


static func _index_solids(solids: Array) -> Dictionary:
	var idx := {}
	for i in solids.size():
		var bb: AABB = (solids[i].aabb as AABB).grow(0.01)
		var a := Vector3i(floori(bb.position.x / IDX_CELL), floori(bb.position.y / IDX_CELL), floori(bb.position.z / IDX_CELL))
		var z := Vector3i(floori(bb.end.x / IDX_CELL), floori(bb.end.y / IDX_CELL), floori(bb.end.z / IDX_CELL))
		for x in range(a.x, z.x + 1):
			for y in range(a.y, z.y + 1):
				for w in range(a.z, z.z + 1):
					var k := Vector3i(x, y, w)
					if not idx.has(k):
						idx[k] = []
					idx[k].append(i)
	return idx


## true bila titik c (pusat segitiga) menempel (<= 3 mm) pada salah satu muka kotak padat dan normal luar n menghadap ke dalam kotak
## DAN ketiga titik sudutnya juga di dalam muka itu (bila hanya sebagian tertutup, sisanya terlihat dan membuat dinding bolong)
static func _tersembunyi(c: Vector3, n: Vector3, solids: Array, idx: Dictionary, sudut: Array) -> bool:
	var k := Vector3i(floori(c.x / IDX_CELL), floori(c.y / IDX_CELL), floori(c.z / IDX_CELL))
	var lst: Array = idx.get(k, [])
	for i in lst:
		var s: Dictionary = solids[i]
		if not (s.aabb as AABB).grow(0.004).has_point(c):
			continue
		var b: Basis = s.b
		var h: Vector3 = s.h
		var l: Vector3 = b.transposed() * (c - (s.c as Vector3))
		var la := [l.x, l.y, l.z]
		var ha := [h.x, h.y, h.z]
		var ax := [b.x, b.y, b.z]
		for a in 3:
			if absf(absf(la[a]) - ha[a]) > 0.003:
				continue
			var ok := true
			for o in 3:
				if o != a and absf(la[o]) > ha[o] + 0.001:
					ok = false
			if not ok:
				continue
			for v in sudut:
				var lv: Vector3 = b.transposed() * ((v as Vector3) - (s.c as Vector3))
				for o in 3:
					if o != a and absf(lv[o]) > ha[o] + 0.003:
						ok = false
			if not ok:
				continue
			var m: Vector3 = (ax[a] as Vector3) * (1.0 if la[a] > 0.0 else -1.0)
			if n.dot(m) < -0.99:
				return true
	return false


static func _strip_hidden(am: ArrayMesh, solids: Array, idx: Dictionary) -> Array:
	if am.get_surface_count() == 0:
		return [am, 0, 0]
	var arr := am.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	var drop := 0
	var total := ix.size() / 3
	for t in total:
		var i0 := ix[t * 3]
		var i1 := ix[t * 3 + 1]
		var i2 := ix[t * 3 + 2]
		var c := (vs[i0] + vs[i1] + vs[i2]) / 3.0
		var n := (ns[i0] + ns[i1] + ns[i2]).normalized()
		if _tersembunyi(c, n, solids, idx, [vs[i0], vs[i1], vs[i2]]):
			drop += 1
		else:
			keep.append(i0)
			keep.append(i1)
			keep.append(i2)
	if drop == 0:
		return [am, 0, total]
	arr[Mesh.ARRAY_INDEX] = keep
	var nm := ArrayMesh.new()
	nm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return [nm, drop, total]


# ---------------------------------------------------------------- nv2_: pemisahan muka sebidang searah antar kotak
static var _sep_reg := {}
const SEP_TOL := 0.0025      # = TOL_PLANE audit G02
const SEP_LIFT := 0.0035     # muka kotak yang lebih kecil diangkat 3,5 mm ke arah luar muka itu
const SEP_MIN_AREA := 0.0001
const SEP_ANG := 0.5         # derajat per ember sudut normal muka vertikal


## Dua kotak (BoxMesh; sumbu vertikal tegak dan tiap putaran terhadap Y bebas) yang punya muka SEARAH, sebidang (<= 2,5 mm) dan
## beririsan akan berebut kedalaman (berkedip). Kotak diproses dari yang terbesar ke terkecil; muka kotak yang lebih kecil diangkat
## 3,5 mm keluar (kotak tumbuh sepanjang sumbu itu) sampai tidak ada muka terdaftar yang sebidang; karena kotak membesar, muka
## tegak lurusnya diperiksa ulang (iterasi). Hanya mengubah ukuran/posisi kotak (tanpa memecah simpul), sama seperti Kit.decal
## yang menaikkan dekal 3 mm per lapis. Kotak miring (bukan putaran Y) dilewati. Mengembalikan jumlah muka yang diangkat.
static func _pisahkan_sebidang(items: Array) -> int:
	var cand: Array = []
	for i in items.size():
		var it: Dictionary = items[i]
		if not (it.mesh is BoxMesh or it.has("sz")):
			continue
		var m: Material = it.mat
		if m is BaseMaterial3D and ((m as BaseMaterial3D).resource_name == "decal" or (m as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED):
			continue
		var xf: Transform3D = it.xf
		var cols := [xf.basis.x, xf.basis.y, xf.basis.z]
		var ok := true
		for c in 3:
			var col: Vector3 = cols[c]
			if absf(col.length() - 1.0) > 0.001:
				ok = false
		if absf((cols[0] as Vector3).dot(cols[1])) > 0.001 or absf((cols[0] as Vector3).dot(cols[2])) > 0.001 or absf((cols[1] as Vector3).dot(cols[2])) > 0.001:
			ok = false
		if not ok:
			continue
		var sz: Vector3 = it.sz if it.has("sz") else (it.mesh as BoxMesh).size
		cand.append({"i": i, "cols": cols, "sz": sz, "c": xf.origin, "vol": sz.x * sz.y * sz.z})
	cand.sort_custom(func(a, b): return a.vol > b.vol or (a.vol == b.vol and a.i < b.i))
	var reg := _sep_reg      # nv2_: daftar muka bertahan lintas dek (A, B, C, poros diproses berurutan; sambungan antar-dek ikut dipisahkan)
	var total := 0
	for cd in cand:
		var cols: Array = cd.cols
		var sz: Vector3 = cd.sz
		var c0: Vector3 = cd.c
		var lift := {}
		for iter in 8:
			var changed := false
			for a in 3:
				for s in [-1, 1]:
					var f: Dictionary = _muka(c0, cols, sz, lift, a, s)
					if _bentrok(reg, f):
						var kk2 := "%d,%d" % [a, s]
						lift[kk2] = float(lift.get(kk2, 0.0)) + SEP_LIFT
						total += 1
						changed = true
			if not changed:
				break
		for a in 3:
			for s in [-1, 1]:
				_daftar(reg, _muka(c0, cols, sz, lift, a, s))
		if lift.is_empty():
			continue
		var it2: Dictionary = items[cd.i]
		var xf2: Transform3D = it2.xf
		var nsz := sz
		var nc := c0
		for a in 3:
			var lo: float = float(lift.get("%d,-1" % a, 0.0))
			var hi: float = float(lift.get("%d,1" % a, 0.0))
			nsz[a] = sz[a] + lo + hi
			nc += (cols[a] as Vector3) * ((hi - lo) / 2.0)
		xf2.origin = nc
		if it2.has("sz"):     # kulit Blender: modelnya diregang sebesar angkatan kotak
			xf2.basis = Basis(xf2.basis.x * (nsz.x / sz.x), xf2.basis.y * (nsz.y / sz.y), xf2.basis.z * (nsz.z / sz.z))
		else:
			it2.mesh = _tile_mesh(nsz)
		it2.xf = xf2
		it2.aabb = xf2 * (it2.mesh as Mesh).get_aabb()
		it2["diubah"] = true
		items[cd.i] = it2
	return total


## muka (a, s) sebuah kotak dengan angkatan `lift`: {n, d, poly (4 titik 2D bidang), kind, ang}
static func _muka(c0: Vector3, cols: Array, sz: Vector3, lift: Dictionary, a: int, s: int) -> Dictionary:
	var u := (a + 1) % 3
	var v := (a + 2) % 3
	var lo := [0.0, 0.0, 0.0]
	var hi := [0.0, 0.0, 0.0]
	for k in 3:
		lo[k] = -sz[k] / 2.0 - float(lift.get("%d,-1" % k, 0.0))
		hi[k] = sz[k] / 2.0 + float(lift.get("%d,1" % k, 0.0))
	var n: Vector3 = (cols[a] as Vector3) * float(s)
	var pa: float = hi[a] if s > 0 else lo[a]
	var base: Vector3 = c0 + (cols[a] as Vector3) * pa
	var e1: Vector3
	var e2: Vector3
	var kind := 2
	var ang := 0
	var qn := Vector3i.ZERO
	if absf(n.y) > 0.9999:
		e1 = Vector3(1, 0, 0)
		e2 = Vector3(0, 0, 1)
		kind = 0 if n.y > 0.0 else 1
	elif absf(n.y) < 0.0005:
		e1 = Vector3.UP
		e2 = Vector3(-n.z, 0, n.x)
		ang = int(floor(rad_to_deg(atan2(n.z, n.x)) / SEP_ANG))
	else:
		kind = 3                      # muka miring (kotak dimiringkan): kunci dari normal terkuantisasi
		e1 = n.cross(Vector3.UP).normalized()
		e2 = n.cross(e1)
		qn = Vector3i(int(round(n.x * 50.0)), int(round(n.y * 50.0)), int(round(n.z * 50.0)))
	var pts := PackedVector2Array()
	for q in [[lo[u], lo[v]], [hi[u], lo[v]], [hi[u], hi[v]], [lo[u], hi[v]]]:
		var w: Vector3 = base + (cols[u] as Vector3) * float(q[0]) + (cols[v] as Vector3) * float(q[1])
		pts.append(Vector2(w.dot(e1), w.dot(e2)))
	return {"n": n, "d": n.dot(base), "poly": pts, "kind": kind, "ang": ang, "qn": qn}


static func _bentrok(reg: Dictionary, f: Dictionary) -> bool:
	var db := int(floor(float(f.d) / 0.005))
	var keys: Array = []
	if int(f.kind) == 3:
		var q: Vector3i = f.qn
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					for dd in [-1, 0, 1]:
						keys.append(Vector4i(q.x + dx, q.y + dy, q.z + dz, db + dd))
	else:
		for da in ([-1, 0, 1] if int(f.kind) == 2 else [0]):
			for dd in [-1, 0, 1]:
				keys.append(Vector3i(int(f.kind), int(f.ang) + da, db + dd))
	for key in keys:
		if not reg.has(key):
			continue
		for r in reg[key]:
			if absf(float(r.d) - float(f.d)) < SEP_TOL and (r.n as Vector3).dot(f.n) > 0.9998:
				if _luas_irisan(f.poly, r.poly) > SEP_MIN_AREA:
					return true
	return false


static func _daftar(reg: Dictionary, f: Dictionary) -> void:
	var db := int(floor(float(f.d) / 0.005))
	var key: Variant
	if int(f.kind) == 3:
		var q: Vector3i = f.qn
		key = Vector4i(q.x, q.y, q.z, db)
	else:
		key = Vector3i(int(f.kind), int(f.ang), db)
	if not reg.has(key):
		reg[key] = []
	reg[key].append(f)


## luas irisan dua segi empat cembung (Sutherland-Hodgman); urutan titik boleh searah atau berlawanan jarum jam
static func _luas_irisan(pa: PackedVector2Array, pb: PackedVector2Array) -> float:
	var a := pa
	var b := pb
	if _luas2(a) < 0.0:
		a = _balik(a)
	if _luas2(b) < 0.0:
		b = _balik(b)
	var out: PackedVector2Array = a
	for i in b.size():
		var p1 := b[i]
		var p2 := b[(i + 1) % b.size()]
		var inp := out
		out = PackedVector2Array()
		if inp.is_empty():
			break
		var st: Vector2 = inp[inp.size() - 1]
		for e in inp:
			var ein := _sisi(p1, p2, e) >= 0.0
			var sin_ := _sisi(p1, p2, st) >= 0.0
			if ein:
				if not sin_:
					out.append(_potong(st, e, p1, p2))
				out.append(e)
			elif sin_:
				out.append(_potong(st, e, p1, p2))
			st = e
	if out.size() < 3:
		return 0.0
	return absf(_luas2(out)) * 0.5


static func _luas2(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		var q := p[i]
		var r := p[(i + 1) % p.size()]
		s += q.x * r.y - r.x * q.y
	return s


static func _balik(p: PackedVector2Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in range(p.size() - 1, -1, -1):
		o.append(p[i])
	return o


static func _sisi(a: Vector2, b: Vector2, p: Vector2) -> float:
	return (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)


static func _potong(s: Vector2, e: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var d1 := e - s
	var d2 := b - a
	var den := d1.x * d2.y - d1.y * d2.x
	if absf(den) < 1e-12:
		return e
	var t := ((a.x - s.x) * d2.y - (a.y - s.y) * d2.x) / den
	return s + d1 * t


## kotak (BoxMesh opak) di dalam simpul MECH_* (semua keadaan S_*): ikut dipisahkan dari kotak statis, tetapi tidak digabung
static func _collect_mech_boxes(node: Node, xf: Transform3D, in_mech: bool, out: Array) -> void:
	for c in node.get_children():
		if not (c is Node3D):
			continue
		var c3 := c as Node3D
		var cx := xf * c3.transform
		var im := in_mech or String(c3.name).begins_with("MECH_")
		if im and c3 is MeshInstance3D:
			var mi := c3 as MeshInstance3D
			var mat: Material = mi.material_override
			if mi.mesh is BoxMesh and mat is BaseMaterial3D and (mat as BaseMaterial3D).resource_name != "decal" and (mat as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				out.append({"mesh": mi.mesh, "xf": cx, "mat": mat, "aabb": cx * mi.mesh.get_aabb(), "node": mi, "pxf": xf})
		elif not (c3 is CollisionObject3D) and not (c3 is OccluderInstance3D):
			_collect_mech_boxes(c3, cx, im, out)


# ---------------------------------------------------------------- buang segitiga cacat dari mesh gabungan
## Membuang segitiga tanpa luas (dua titik berimpit pada ketelitian 1 mm, atau segaris) dan muka kembar: segitiga yang sama
## persis searah disisakan satu; yang berlawanan arah (muka kontak dua benda padat, tak pernah terlihat) dibuang keduanya.
## Sumbernya terutama mesh impor Blender (perabot dan item). Ketelitian sama dengan audit_a/audit_b G02.
static func _bersihkan(daftar: Array) -> int:
	var lihat := {}      # kunci -> [normal, indeks mesh, indeks segitiga]
	var buang: Array = []
	var arrs: Array = []
	for m in daftar.size():
		var arr := ((daftar[m] as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)
		arrs.append(arr)
		buang.append({})
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for t in ix.size() / 3:
			var a := vs[ix[t * 3]]
			var b := vs[ix[t * 3 + 1]]
			var c := vs[ix[t * 3 + 2]]
			var n := (b - a).cross(c - a)
			var q := [_kunci(a), _kunci(b), _kunci(c)]
			q.sort()
			if n.length() < 1e-6 or q[0] == q[1] or q[1] == q[2]:
				buang[m][t] = true
				continue
			var k := "%s|%s|%s" % q
			if not lihat.has(k):
				lihat[k] = [n, m, t]
				continue
			buang[m][t] = true
			if (lihat[k][0] as Vector3).dot(n) < 0.0:
				buang[lihat[k][1]][lihat[k][2]] = true
	var total := 0
	for m in daftar.size():
		if (buang[m] as Dictionary).is_empty():
			continue
		var arr: Array = arrs[m]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var sisa := PackedInt32Array()
		for t in ix.size() / 3:
			if not buang[m].has(t):
				sisa.append(ix[t * 3])
				sisa.append(ix[t * 3 + 1])
				sisa.append(ix[t * 3 + 2])
		total += (ix.size() - sisa.size()) / 3
		if sisa.is_empty():
			continue
		arr[Mesh.ARRAY_INDEX] = sisa
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		(daftar[m] as MeshInstance3D).mesh = am
	return total


static func _kunci(v: Vector3) -> String:
	return "%d,%d,%d" % [roundi(v.x * 1000.0), roundi(v.y * 1000.0), roundi(v.z * 1000.0)]
