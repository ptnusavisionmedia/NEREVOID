extends RefCounted
## Peta kotak sementara untuk uji: peta V2 kanonik + ruang V3 dari K3Denah berupa lantai, dinding berlubang pintu, dan penanda.

const D := preload("res://scripts/nv3/data_k3.gd")
const V2R := {"A02": [-23.4, 8.0, 6.0, 8.0, 0.0], "B05": [-32.4, -2.6, 10.0, 8.0, -6.0], "C01": [-25.6, 2.0, 22.0, 18.0, -12.0]}


static func _r(kode: String) -> Array:
	if V2R.has(kode):
		return V2R[kode]
	var w: String = K3Denah.sayap(kode)
	for r: Array in K3Denah.SAYAP[w]:
		if r[0] == kode:
			return [r[2], r[3], r[4], r[5], K3Denah.Y[w]]
	return []


static func _kotak(induk: Node, p: Vector3, u: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = u
	c.shape = s
	b.add_child(c)
	b.position = p
	induk.add_child(b)


static func _penanda(induk: Node, n: String, p: Vector3, room: String, stand: Vector3, meta := {}) -> void:
	var m := Marker3D.new()
	m.name = n
	m.position = p
	m.set_meta("room", room)
	m.set_meta("stand", stand)
	for x in meta:
		m.set_meta(x, meta[x])
	induk.add_child(m)


static func buat() -> Node3D:
	var akar: Node3D = (load("res://scenes/levels/nadir_v2/stasiun_nadir.tscn") as PackedScene).instantiate()
	var geo := Node3D.new()
	geo.name = "UjiV3"
	akar.add_child(geo)
	var nv3 := Node3D.new()
	nv3.name = "NV3"
	akar.get_node("Marcadores").add_child(nv3)
	var bukaan := {}
	for d: String in D.PINTU:
		var a: Array = _r(D.PINTU[d]["a"])
		var b: Array = _r(D.PINTU[d]["b"])
		var x0: float = maxf(a[0], b[0])
		var x1: float = minf(a[0] + a[2], b[0] + b[2])
		var z0: float = maxf(a[1], b[1])
		var z1: float = minf(a[1] + a[3], b[1] + b[3])
		var y: float = b[4] if V2R.has(D.PINTU[d]["a"]) else a[4]
		var sx: bool = x1 - x0 > z1 - z0
		var p := Vector3((x0 + x1) / 2.0, y, (z0 + z1) / 2.0)
		_penanda(nv3, d, p, "", p, {"lebar": 1.8, "tinggi": 2.6, "sumbu": "x" if sx else "z"})
		_kotak(geo, p + Vector3(0, -0.1, 0), Vector3(1.8, 0.2, 0.7) if sx else Vector3(0.7, 0.2, 1.8))
		for q: String in [D.PINTU[d]["a"], D.PINTU[d]["b"]]:
			bukaan[q] = bukaan.get(q, []) + [p]
	for w: String in K3Denah.SAYAP:
		for r: Array in K3Denah.SAYAP[w]:
			var y: float = K3Denah.Y[w]
			_kotak(geo, Vector3(r[2] + r[4] / 2.0, y - 0.1, r[3] + r[5] / 2.0), Vector3(r[4], 0.2, r[5]))
			for sisi in 4:
				var sx: bool = sisi < 2
				var tetap: float = [r[3] - 0.15, r[3] + r[5] + 0.15, r[2] - 0.15, r[2] + r[4] + 0.15][sisi]
				var dari: float = r[2] if sx else r[3]
				var ke: float = r[2] + r[4] if sx else r[3] + r[5]
				var potong: Array = [dari]
				var lubang: Array = []
				for p: Vector3 in bukaan.get(r[0], []):
					if absf((p.z if sx else p.x) - tetap) < 0.4:
						lubang.append(p.x if sx else p.z)
				lubang.sort()
				for l: float in lubang:
					potong.append_array([l - 0.9, l + 0.9])
				potong.append(ke)
				for i in range(0, potong.size(), 2):
					var pj: float = potong[i + 1] - potong[i]
					if pj > 0.02:
						var t: float = (potong[i] + potong[i + 1]) / 2.0
						_kotak(geo, Vector3(t if sx else tetap, y + 1.6, tetap if sx else t), Vector3(pj, 3.2, 0.3) if sx else Vector3(0.3, 3.2, pj))
	var urut := {}
	var semua: Array = D.TARUH.keys() + D.MUSUH.keys() + D.LOKER.keys() + D.WARNA_KATUP.keys() + ["K_PETI_H02", "K_LOG_H02", "K_PETI_R05", "K_LOG_R05",
		"K_PETI_M03", "K_LOG_M03", "K_BEBAN_H04", "K_BRANKAS_H06", "K_TAKARAN_R03", "K_KETUKAN_H07", "K_TEKANAN_M05", "K_TURBIN_M02", "K_AKUMULATOR_M06",
		"K_UAP1_M06", "K_UAP2_M06", "K_UAP3_M06", "K_LIFT_LFH", "K_LIFT_LFR", "K_LIFT_LFM"] + range(1, 9).map(func(i: int) -> String: return "S_M06_%d" % i)
	for n: String in semua:
		var room: String = n.split("_")[1] if n[0] in ["P", "S", "L"] else n.split("_")[2]
		if K3Denah.sayap(room) == "":
			continue
		var r: Array = _r(room)
		var i: int = urut.get(room, 0)
		urut[room] = i + 1
		var kol: int = maxi(1, int((r[2] - 1.2) / 1.6) + 1)
		var bar: int = maxi(1, int((r[3] - 1.2) / 1.6) + 1)
		var p := Vector3(r[0] + 0.6 + (i % kol) * 1.6, r[4], r[1] + 0.6 + ((i / kol) % bar) * 1.6)
		_penanda(nv3, n, p, room, p)
	for r: String in ["H02", "R05", "M03", "LFH", "LFR", "LFM"]:
		var q: Array = _r(r)
		_penanda(nv3, "T_" + r, Vector3(q[0] + q[2] / 2.0, q[4], q[1] + q[3] / 2.0), r, Vector3.ZERO)
	_penanda(nv3, "T_INDUK", Vector3(-38, -14, -24), "M06", Vector3.ZERO)
	(nv3.get_node("T_INDUK") as Node3D).rotation.y = -PI / 2.0
	return akar


static func navmesh(akar: Node3D) -> NavigationMesh:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.1
	nm.cell_height = 0.1
	nm.agent_radius = 0.4
	nm.agent_height = 1.8
	nm.agent_max_climb = 0.3
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, akar.get_node("UjiV3"))
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	return nm
