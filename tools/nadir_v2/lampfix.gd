extends RefCounted
## Audit dan perapat lampu: setiap lampu harus menempel pada permukaan padat (plafon / dinding / tiang).
## Lampu strip menempel ke atas (+Y); lampu cage menempel ke belakang pelat (-Z lokal).
## Lampu gantung (meta "hung") digantung rantai, jadi hanya dicek rantainya.

const Kit = preload("res://tools/nadir_v2/kit.gd")
const MAX_SNAP := 0.8
const SEARCH := 1.5

static var report: Array = []


static func _xf(n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur is Node3D:
		t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


static func _under_lamp(n: Node) -> bool:
	var cur: Node = n
	while cur != null:
		var sp: String = cur.scene_file_path
		if sp != "" and sp.find("lamp_") >= 0:
			return true
		cur = cur.get_parent()
	return false


static func _collect(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null and not (mi.mesh is QuadMesh) and not _under_lamp(mi):
			var nm := String(mi.name)
			if not (nm.begins_with("Rantai") or nm.begins_with("Cabo") or nm.begins_with("Kabel") or nm.begins_with("Bunga")):
				var xf := _xf(mi)
				var bb: AABB = xf * mi.get_aabb()
				if bb.size.x > 0.04 and bb.size.y > 0.04 and bb.size.z > 0.04 or (bb.get_longest_axis_size() > 0.5 and bb.get_shortest_axis_size() > 0.02):
					out.append({"bb": bb.grow(0.002), "mesh": mi.mesh, "xf": xf, "inv": xf.affine_inverse(), "tm": null})
	for c in n.get_children():
		_collect(c, out)


static func _find(n: Node, out: Array) -> void:
	var sp: String = n.scene_file_path
	if sp != "" and (sp.find("lamp_cage") >= 0 or sp.find("lamp_strip") >= 0):
		out.append(n)
		return
	for c in n.get_children():
		_find(c, out)


const MISS := -99.0


## Jarak p ke permukaan padat searah d (sinar dipotong per segitiga mesh, jadi silinder/bola akurat).
## Positif = ada celah; negatif = pelat tertanam sedalam itu; MISS = tidak ada permukaan dalam jangkauan.
static func _gap(boxes: Array, p: Vector3, d: Vector3, reach := SEARCH) -> float:
	var best := INF
	var o := p - d * 0.6
	var p0 := p - d * 0.05   # sinar mulai 5 cm di belakang pelat agar permukaan tepat di pelat tidak meleset
	for e: Dictionary in boxes:
		var g: AABB = e.bb
		var t0 := -INF
		var t1 := INF
		var ok := true
		for ax in 3:
			var oo: float = o[ax]
			var dd: float = d[ax]
			var lo: float = g.position[ax]
			var hi: float = g.end[ax]
			if absf(dd) < 1e-6:
				if oo < lo or oo > hi:
					ok = false
					break
			else:
				var ta := (lo - oo) / dd
				var tb := (hi - oo) / dd
				t0 = maxf(t0, minf(ta, tb))
				t1 = minf(t1, maxf(ta, tb))
		if not ok or t0 > t1 or t1 < 0.0 or t0 > reach + 0.6:
			continue
		if e.tm == null:
			e.tm = (e.mesh as Mesh).generate_triangle_mesh()
		var tm: TriangleMesh = e.tm
		if tm == null:
			continue
		var inv: Transform3D = e.inv
		var xf: Transform3D = e.xf
		var lp: Vector3 = inv * p0
		var ld: Vector3 = (inv.basis * d).normalized()
		var r: Dictionary = tm.intersect_ray(lp, ld)
		if r.is_empty():
			continue
		var wp: Vector3 = xf * (r.position as Vector3)
		var tf := (wp - p0).dot(d) - 0.05
		var nw: Vector3 = (xf.basis * (r.normal as Vector3)).normalized()
		var cand := INF
		if nw.dot(d) < 0.0:
			cand = tf
		else:
			var r2: Dictionary = tm.intersect_ray(lp, -ld)
			if not r2.is_empty():
				var wp2: Vector3 = xf * (r2.position as Vector3)
				cand = -((p0 - wp2).length() + 0.05)
		if cand < best and cand <= reach:
			best = cand
	return MISS if best == INF else best


## titik tumpu lokal: strip = 5 titik sepanjang rangka, cage = 4 sudut pelat + pusat
static func _pts(strip: bool) -> Array:
	if strip:
		return [Vector3(-0.95, 0, 0), Vector3(-0.7, 0, 0), Vector3(0, 0, 0), Vector3(0.7, 0, 0), Vector3(0.95, 0, 0), Vector3(0, 0, 0.1), Vector3(0, 0, -0.1)]
	return [Vector3(0, 0, 0), Vector3(0.08, 0.08, 0), Vector3(-0.08, 0.08, 0), Vector3(0.08, -0.08, 0), Vector3(-0.08, -0.08, 0)]


## kembalikan [gap_rata, titik_tak_kena, selisih_maks_min]
static func _support(boxes: Array, t: Transform3D, dir: Vector3, strip: bool) -> Array:
	var sum := 0.0
	var n := 0
	var lo := INF
	var hi := -INF
	var miss := 0
	for lp: Vector3 in _pts(strip):
		var g := _gap(boxes, t * lp, dir)
		if g <= MISS + 1.0:
			miss += 1
		else:
			sum += g
			n += 1
			lo = minf(lo, g)
			hi = maxf(hi, g)
	return [sum / maxf(n, 1), miss, (hi - lo) if n > 0 else 0.0]


static func fix(roots: Dictionary) -> Dictionary:
	report.clear()
	var all_boxes: Array = []
	var lamps: Array = []
	var owner_of: Node = null
	for d in roots:
		_collect(roots[d], all_boxes)
		_find(roots[d], lamps)
	var ok := 0
	var snapped := 0
	var lost: Array = []
	for l: Node3D in lamps:
		owner_of = l.owner
		var sp: String = l.scene_file_path
		var strip := sp.find("lamp_strip") >= 0
		var t := _xf(l)
		var rr := 14.0 if l.has_meta("hung") else 6.0
		var zone := AABB(t.origin - Vector3(rr, rr, rr), Vector3(rr, rr, rr) * 2.0)
		var cb: Array = []
		for e: Dictionary in all_boxes:
			if zone.intersects(e.bb):
				cb.append(e)
		var boxes := cb
		var dir := Vector3.UP if strip else (t.basis * Vector3(0, 0, -1)).normalized()
		var nm := "%s/%s" % [String(l.get_parent().name), String(l.name)]
		if l.has_meta("hung"):
			var top: float = float(l.get_meta("hung"))
			var best := Vector3.ZERO
			var best_c := INF
			for dx in range(-8, 9):
				for dz in range(-8, 9):
					var off := Vector3(dx * 0.25, 0, dz * 0.25)
					var clear := true
					for sg in [-1.0, 1.0]:
						var cp: Vector3 = t * Vector3(0.7 * sg, 0.05, 0) + off
						var g := _gap(boxes, cp, Vector3.UP, 12.0)
						if g <= MISS + 1.0 or absf(g - (top - cp.y)) > 0.03:
							clear = false
					if clear and off.length() < best_c:
						best_c = off.length()
						best = off
			if best_c == INF:
				lost.append(nm + " [gantung: tidak ada jalur rantai] @ " + str(t.origin.snapped(Vector3(0.01, 0.01, 0.01))))
				continue
			if best_c > 0.0:
				l.position += best
				snapped += 1
				report.append("%s: lampu gantung digeser %.2f m agar rantai bebas" % [nm, best_c])
			else:
				ok += 1
			var t2 := _xf(l)
			Kit.OWN = owner_of
			for sg in [-1.0, 1.0]:
				var cp2: Vector3 = t2 * Vector3(0.7 * sg, 0.05, 0)
				Kit.pipe(l.get_parent(), "BatangGantung", Vector3(cp2.x, top, cp2.z), cp2, 0.03, Kit.mat("metal_dark"))
				Kit.box(l.get_parent(), "FlangePlafon", Vector3(cp2.x, top - 0.02, cp2.z), Vector3(0.18, 0.04, 0.18), Kit.mat("metal"))
				Kit.box(l.get_parent(), "KlemLampu", cp2 + Vector3(0, 0.02, 0), Vector3(0.1, 0.05, 0.1), Kit.mat("metal"))
			continue
		if l.has_meta("fixed"):
			ok += 1
			continue
		var sup := _support(boxes, t, dir, strip)
		if sup[1] == 0 and sup[2] <= 0.06 and absf(sup[0] + 0.01) <= 0.03:
			ok += 1
		elif sup[1] == 0 and sup[2] <= 0.12 and absf(sup[0]) <= MAX_SNAP:
			l.position += dir * (sup[0] + 0.01)
			snapped += 1
			report.append("%s: %s %.2f m -> dirapatkan" % [nm, "melayang" if sup[0] > 0 else "tertanam", absf(sup[0])])
		elif not strip and _remount(l, t, boxes):
			snapped += 1
			report.append("%s: dipindah ke dinding terdekat -> %s yaw %.0f" % [nm, str(l.position.snapped(Vector3(0.01,0.01,0.01))), rad_to_deg(l.rotation.y)])
		else:
			lost.append("%s [tumpuan parsial: %d titik kosong, gap %.2f] @ %s" % [nm, sup[1], sup[0], str(t.origin.snapped(Vector3(0.01, 0.01, 0.01)))])
	var env := OS.get_environment("NADIR_LAMPS")
	if env != "":
		var rows: Array = []
		for l: Node3D in lamps:
			var t3 := _xf(l)
			var st := l.scene_file_path.find("lamp_strip") >= 0
			var dv := Vector3.UP if st else (t3.basis * Vector3(0, 0, -1)).normalized()
			rows.append({"n": String(l.get_parent().name) + "/" + String(l.name), "p": [t3.origin.x, t3.origin.y, t3.origin.z], "d": [dv.x, dv.y, dv.z], "strip": st, "hung": l.has_meta("hung")})
		var f := FileAccess.open(env, FileAccess.WRITE)
		f.store_string(JSON.stringify(rows))
		f.close()
	return {"lamps": lamps.size(), "ok": ok, "snapped": snapped, "lost": lost}


## cage tanpa tumpuan penuh: cari titik terdekat (geser sepanjang dinding + 8 arah) dengan pelat menempel penuh
static func _remount(l: Node3D, t: Transform3D, boxes: Array) -> bool:
	var best_cost := INF
	var best_pos := Vector3.ZERO
	var best_yaw := 0.0
	var offs := []
	for k in range(-8, 9):
		offs.append(k * 0.25)
	for i in 8:
		var a := i * PI / 4.0
		var d := Vector3(sin(a), 0, cos(a))
		var tang := Vector3(d.z, 0, -d.x)
		var yaw := atan2(-d.x, -d.z)
		for o in offs:
			for v in [-0.6, -0.4, -0.2, 0.0, 0.2, 0.4, 0.6]:
				var org: Vector3 = t.origin + tang * o + Vector3(0, v, 0)
				var tt := Transform3D(Basis(Vector3.UP, yaw), org)
				var sp := _support(boxes, tt, d, false)
				if sp[1] == 0 and sp[2] <= 0.1 and sp[0] >= -0.05 and sp[0] <= 2.5:
					var cost: float = absf(o) + absf(v) * 1.5 + sp[0] * 0.6
					if cost < best_cost:
						best_cost = cost
						best_pos = org + d * (sp[0] + 0.01)
						best_yaw = yaw
	if best_cost == INF:
		return false
	l.position = best_pos
	l.rotation = Vector3(0, best_yaw, 0)
	return true
