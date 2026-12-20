extends RefCounted
## Kerangka ruangan Stasiun Nadir: ruang persegi dengan dinding berlubang (pintu/jendela),
## bingkai pintu, tangga, pagar, jalur pipa, dan penempatan lampu.
## Dua ruangan bersebelahan dipisah GAP = 0,6 m (dua dinding 0,3 m).

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Props = preload("res://tools/nadir_v2/props.gd")

const T := 0.3
const GAP := 0.6

# indeks kondisi map
const K_KEDATANGAN := 0
const K_SERANGAN := 1
const K_DAYA := 2
const K_ARSIP := 3
const K_INSPEKSI := 4

static var ROOMS := {}
static var LINKS: Array = []
static var MARKERS: Array = []   # [nama, posisi, yaw]
static var MARKERS_NV2: Array = []   # [nama, posisi, yaw, meta] -> Marcadores/NV2 (KONTRAK §3)


static func reset() -> void:
	ROOMS.clear()
	LINKS.clear()
	MARKERS.clear()
	MARKERS_NV2.clear()


## Penanda NV2 (I_*, CP*, SP_*, ST_*). pos = posisi dunia; meta boleh memuat "yaw" (derajat) untuk rotasi Y marker.
static func nv2_marker(nama: String, pos: Vector3, meta: Dictionary) -> void:
	for m in MARKERS_NV2:
		if m[0] == nama:
			push_error("nv2_marker: nama ganda " + nama)
			return
	MARKERS_NV2.append([nama, pos, float(meta.get("yaw", 0.0)), meta])


# ---------------------------------------------------------------- definisi
static func room(id: String, title: String, x0: float, z0: float, w: float, d: float, y: float, h: float, st: Dictionary) -> Dictionary:
	var r := {"id": id, "title": title, "x0": x0, "z0": z0, "x1": x0 + w, "z1": z0 + d, "y": y, "h": h, "st": st,
		"open": {"N": [], "S": [], "W": [], "E": []}, "node": null, "col": null, "deck": null, "code": id, "occ": []}
	ROOMS[id] = r
	return r


## hubungkan dua ruangan bersebelahan lewat bukaan (pintu/jendela/…)
static func link(a: String, b: String, c := NAN, w := 1.8, hgt := 2.6, y0 := NAN, kind := "door", opts := {}) -> Dictionary:
	var A: Dictionary = ROOMS[a]
	var B: Dictionary = ROOMS[b]
	var sa := ""
	var sb := ""
	var lo := 0.0
	var hi := 0.0
	var plane := "z"
	var gx := 0.0
	var gz := 0.0
	if absf(A.x1 + GAP - B.x0) < 0.02:
		sa = "E"
		sb = "W"
		plane = "x"
		lo = maxf(A.z0, B.z0)
		hi = minf(A.z1, B.z1)
		gx = (A.x1 + B.x0) / 2.0
	elif absf(B.x1 + GAP - A.x0) < 0.02:
		sa = "W"
		sb = "E"
		plane = "x"
		lo = maxf(A.z0, B.z0)
		hi = minf(A.z1, B.z1)
		gx = (B.x1 + A.x0) / 2.0
	elif absf(A.z1 + GAP - B.z0) < 0.02:
		sa = "S"
		sb = "N"
		lo = maxf(A.x0, B.x0)
		hi = minf(A.x1, B.x1)
		gz = (A.z1 + B.z0) / 2.0
	elif absf(B.z1 + GAP - A.z0) < 0.02:
		sa = "N"
		sb = "S"
		lo = maxf(A.x0, B.x0)
		hi = minf(A.x1, B.x1)
		gz = (B.z1 + A.z0) / 2.0
	else:
		push_error("link %s-%s: ruangan tidak bersebelahan" % [a, b])
		return {}
	if is_nan(c):
		c = (lo + hi) / 2.0
	if c - w / 2.0 < lo - 0.01 or c + w / 2.0 > hi + 0.01:
		push_error("link %s-%s: bukaan di luar irisan (%.2f..%.2f) c=%.2f w=%.2f" % [a, b, lo, hi, c, w])
	if is_nan(y0):
		y0 = maxf(A.y, B.y)
	var L := {"a": a, "b": b, "c": c, "w": w, "h": hgt, "y0": y0, "kind": kind, "plane": plane, "gx": gx, "gz": gz, "opts": opts}
	A.open[sa].append(L)
	B.open[sb].append(L)
	LINKS.append(L)
	return L


## jendela ke laut (hanya satu ruangan)
static func window(id: String, side: String, c: float, w: float, sill := 1.0, hh := 1.4) -> Dictionary:
	var R: Dictionary = ROOMS[id]
	var L := {"a": id, "b": "", "c": c, "w": w, "h": hh, "y0": R.y + sill, "kind": "window", "plane": "x" if side in ["E", "W"] else "z",
		"ext": side, "opts": {}}
	R.open[side].append(L)
	LINKS.append(L)
	return L


static func mark(nm: String, pos: Vector3, yaw := 0.0) -> void:
	MARKERS.append([nm, pos, yaw])


static func enter(id: String) -> Node3D:
	var R: Dictionary = ROOMS[id]
	Kit.COL = R.col
	Kit.OWN = R.deck
	return R.node


# ---------------------------------------------------------------- bangun ruangan
static func build(id: String, parent: Node3D, deck_root: Node) -> Node3D:
	var R: Dictionary = ROOMS[id]
	var st: Dictionary = R.st
	R.deck = deck_root
	Kit.OWN = deck_root
	var n := Kit.node3d(parent, id + "_" + String(R.title).replace(" ", "_"))
	R.node = n
	R.col = Kit.begin_body(n, "Col")
	R.col.set_meta("permukaan", "pelat")    # nv2_: lantai ruang = pelat (kisi/karet punya badan sendiri bermeta)
	var w: float = R.x1 - R.x0
	var d: float = R.z1 - R.z0
	var cx: float = (R.x0 + R.x1) / 2.0
	var cz: float = (R.z0 + R.z1) / 2.0
	if not st.get("nofloor", false):
		Kit.box(n, "Piso", Vector3(cx, R.y - 0.15, cz), Vector3(w + 2 * T, 0.3, d + 2 * T), Kit.mat(st.floor), true)
		R.occ.append([Vector3(cx, R.y - 0.15, cz), Vector3(w + 2 * T, 0.3, d + 2 * T)])
	if not st.get("noceil", false):
		Kit.box(n, "Teto", Vector3(cx, R.y + R.h + 0.15, cz), Vector3(w + 2 * T, 0.3, d + 2 * T), Kit.mat(st.get("ceil", "ceil")), true)
		R.occ.append([Vector3(cx, R.y + R.h + 0.15, cz), Vector3(w + 2 * T, 0.3, d + 2 * T)])
	for side in ["N", "S", "W", "E"]:
		_wall(n, R, side)
	return n


static func _wall(n: Node3D, R: Dictionary, side: String) -> void:
	var st: Dictionary = R.st
	var m := Kit.mat(st.wall)
	var ybot: float = R.y - 0.3
	var ytop: float = R.y + R.h + 0.3
	var along_x := side == "N" or side == "S"
	var a0: float
	var a1: float
	var fixed: float
	var inward: float
	var ilo: float
	var ihi: float
	match side:
		"N":
			a0 = R.x0 - T
			a1 = R.x1 + T
			fixed = R.z0 - T / 2.0
			inward = 1.0
			ilo = R.x0
			ihi = R.x1
		"S":
			a0 = R.x0 - T
			a1 = R.x1 + T
			fixed = R.z1 + T / 2.0
			inward = -1.0
			ilo = R.x0
			ihi = R.x1
		"W":
			a0 = R.z0
			a1 = R.z1
			fixed = R.x0 - T / 2.0
			inward = 1.0
			ilo = R.z0
			ihi = R.z1
		_:
			a0 = R.z0
			a1 = R.z1
			fixed = R.x1 + T / 2.0
			inward = -1.0
			ilo = R.z0
			ihi = R.z1
	var ops: Array = (R.open[side] as Array).duplicate()
	ops.sort_custom(func(p, q): return p.c < q.c or (is_equal_approx(p.c, q.c) and p.y0 < q.y0))
	# kelompokkan bukaan yang berada pada interval sama (bertumpuk vertikal)
	var groups: Array = []
	for op in ops:
		if groups.size() > 0 and is_equal_approx(groups[-1][0].c, op.c) and is_equal_approx(groups[-1][0].w, op.w):
			groups[-1].append(op)
		else:
			groups.append([op])
	var cur := a0
	var gaps: Array = []
	var cur_bw := 0.0     # nv2_: lebar bingkai bukaan di tepi kiri segmen (trim berhenti sebelum bingkai, tidak tumpang tindih)
	for grp in groups:
		var s: float = grp[0].c - grp[0].w / 2.0
		var e: float = grp[0].c + grp[0].w / 2.0
		var bw := 0.0
		for op in grp:
			bw = maxf(bw, _frame_w(op))
		if s > cur + 0.001:
			_seg(n, R, along_x, cur, s, fixed, ybot, ytop, m, inward, ilo, ihi, true, cur_bw, bw)
		var cy := ybot
		for op in grp:
			if op.y0 > cy + 0.001 and op.y0 > R.y + 0.011:   # nv2_: tanpa lempeng di bawah pintu setingkat lantai (Piso sudah menutup; puncaknya sebidang)
				_seg(n, R, along_x, s, e, fixed, cy, op.y0, m, inward, ilo, ihi, false)
			cy = op.y0 + op.h
		if cy < ytop - 0.001:
			_seg(n, R, along_x, s, e, fixed, cy, ytop, m, inward, ilo, ihi, false)
		gaps.append([s, e])
		cur = e
		cur_bw = bw
	if a1 > cur + 0.001:
		_seg(n, R, along_x, cur, a1, fixed, ybot, ytop, m, inward, ilo, ihi, true, cur_bw, 0.0)
	# rusuk dinding (cincin penguat) pada dinding panjang
	if ihi - ilo > 6.0 and R.h >= 3.0 and not R.st.get("noribs", false):
		var p := ilo + 2.0
		while p < ihi - 1.0:
			var clear := true
			for g in gaps:
				if p > g[0] - 0.6 and p < g[1] + 0.6:
					clear = false
			if clear:
				var face: float = fixed + inward * (T / 2.0 + 0.02)    # nv2_: punggung rusuk tertanam 4 cm di dinding (bidang belakang unik)
				var size := Vector3(0.28, R.h - 0.1, 0.12) if along_x else Vector3(0.12, R.h - 0.1, 0.28)
				var pos := Vector3(p, R.y + R.h / 2.0, face) if along_x else Vector3(face, R.y + R.h / 2.0, p)
				Kit.box(n, "Rusuk", pos, size, Kit.mat("wall_dark"))
			p += 4.0


static func _seg(n: Node3D, R: Dictionary, along_x: bool, s: float, e: float, fixed: float, yb: float, yt: float, m: Material, inward: float, ilo: float, ihi: float, trim: bool, bl := 0.0, br := 0.0) -> void:
	var ln := e - s
	var c := (s + e) / 2.0
	var yc := (yb + yt) / 2.0
	var pos := Vector3(c, yc, fixed) if along_x else Vector3(fixed, yc, c)
	var size := Vector3(ln, yt - yb, T) if along_x else Vector3(T, yt - yb, ln)
	Kit.box(n, "Dinding", pos, size, m, true)
	R.occ.append([pos, size])
	if not trim:
		return
	var face: float = fixed + inward * (T / 2.0)
	var st: Dictionary = R.st
	# rodape, faixa warna deck, sambungan atas. nv2_: tiap lis tertanam di dinding dengan kedalaman berbeda (bidang belakang
	# tidak sebidang antar lis dan rusuk), berhenti di bingkai bukaan (bl/br) dan, pada dinding W/E, di muka lis dinding N/S.
	var defs := [[R.y + 0.1, 0.2, 0.05, Kit.mat("metal_dark"), 0.010], [R.y + 1.12, 0.1, 0.035, Kit.mat(st.get("stripe", "stripe_a")), 0.020],
		[R.y + R.h - 0.07, 0.14, 0.07, Kit.mat("metal_dark"), 0.030]]
	for df in defs:
		var th: float = df[2]
		var ts := maxf(s + bl, ilo)
		var te := minf(e - br, ihi)
		if not along_x:
			if s <= ilo + 0.001:
				ts = maxf(ts, ilo + th)
			if e >= ihi - 0.001:
				te = minf(te, ihi - th)
		if te - ts < 0.3:
			continue
		_trim(n, along_x, (ts + te) / 2.0, te - ts, face, inward, df[0], df[1], th, df[3], df[4])


static func _trim(n: Node3D, along_x: bool, c: float, ln: float, face: float, inward: float, y: float, hh: float, th: float, m: Material, emb := 0.0) -> void:
	var nc := face + inward * (th - emb) / 2.0
	var pos := Vector3(c, y, nc) if along_x else Vector3(nc, y, c)
	var size := Vector3(ln, hh, th + emb) if along_x else Vector3(th + emb, hh, ln)
	Kit.box(n, "Friso", pos, size, m)


## satu OccluderInstance3D per ruangan dari kotak lantai/plafon/dinding (bukaan tetap terbuka)
static func build_occluders() -> void:
	for id in ROOMS:
		var R: Dictionary = ROOMS[id]
		if R.occ.is_empty():
			continue
		var verts := PackedVector3Array()
		var idx := PackedInt32Array()
		for b in R.occ:
			var c: Vector3 = b[0]
			var h: Vector3 = (b[1] as Vector3) / 2.0
			var base := verts.size()
			for sx in [-1, 1]:
				for sy in [-1, 1]:
					for sz in [-1, 1]:
						verts.append(c + Vector3(sx * h.x, sy * h.y, sz * h.z))
			# 12 segitiga untuk indeks sudut (x,y,z) -> bit 4,2,1 dengan -1->0, +1->1
			for t in [[0, 2, 3], [0, 3, 1], [4, 5, 7], [4, 7, 6], [0, 1, 5], [0, 5, 4], [2, 6, 7], [2, 7, 3], [0, 4, 6], [0, 6, 2], [1, 3, 7], [1, 7, 5]]:
				idx.append(base + t[0])
				idx.append(base + t[1])
				idx.append(base + t[2])
		var occ := ArrayOccluder3D.new()
		occ.set_arrays(verts, idx)
		Kit.OWN = R.deck
		var oi := OccluderInstance3D.new()
		oi.name = "Oclusor"
		oi.occluder = occ
		R.node.add_child(oi, true)
		oi.owner = R.deck


# ---------------------------------------------------------------- bingkai pintu / jendela
static func build_links() -> void:
	for L in LINKS:
		_frame(L)


## nv2_: lebar bingkai di samping bukaan (batente / moldura), dipakai untuk menghentikan lis dinding sebelum bingkai
static func _frame_w(L: Dictionary) -> float:
	if String(L.kind) == "window":
		return 0.18
	if String(L.kind) in ["hatch", "gate"]:
		return 0.22
	return 0.14


static func _title(id: String) -> String:
	if id == "" or not ROOMS.has(id):
		return ""
	var R: Dictionary = ROOMS[id]
	return String(R.get("code", id)) + "\n" + String(R.title)


static func _frame(L: Dictionary) -> void:
	var A: Dictionary = ROOMS[L.a]
	var parent: Node3D = A.node
	Kit.OWN = A.deck
	var w: float = L.w
	var h: float = L.h
	var plane: String = L.plane
	var P: Vector3
	var yaw := 0.0
	if L.has("ext"):
		# jendela luar: di tengah dinding (tebal T)
		var side: String = L.ext
		match side:
			"N":
				P = Vector3(L.c, L.y0, A.z0 - T / 2.0)
			"S":
				P = Vector3(L.c, L.y0, A.z1 + T / 2.0)
			"W":
				P = Vector3(A.x0 - T / 2.0, L.y0, L.c)
			_:
				P = Vector3(A.x1 + T / 2.0, L.y0, L.c)
		yaw = -90.0 if plane == "x" else 0.0
		_window_node(parent, L, P, yaw, T)
		return
	if plane == "z":
		P = Vector3(L.c, L.y0, L.gz)
	else:
		P = Vector3(L.gx, L.y0, L.c)
		yaw = -90.0
	if L.kind == "window":
		_window_node(parent, L, P, yaw, GAP)
		return
	var g := Kit.node3d(parent, "Porta_%s_%s" % [L.a, L.b], P, Vector3(0, yaw, 0))
	var dm := Kit.mat("metal_dark")
	var ml := Kit.mat("metal_light")
	var heavy: bool = L.kind in ["hatch", "gate"]
	var bar: float = 0.22 if heavy else 0.14
	for s in [-1, 1]:
		var z: float = s * (GAP / 2.0 + 0.025)
		Kit.box(g, "BatenteE", Vector3(-(w / 2.0 + bar / 2.0), h / 2.0, z), Vector3(bar, h, 0.05), dm)    # nv2_: setinggi h, sudut atas ditutup verga
		Kit.box(g, "BatenteD", Vector3(w / 2.0 + bar / 2.0, h / 2.0, z), Vector3(bar, h, 0.05), dm)
		Kit.box(g, "Verga", Vector3(0, h + bar / 2.0, z), Vector3(w + 2 * bar, bar, 0.05), dm)
		if heavy:
			Kit.box(g, "Faixa", Vector3(0, h - 0.06, z + s * 0.004), Vector3(w, 0.1, 0.052), Kit.mat("hazard"))
	# forro do vão
	Kit.box(g, "ForroTopo", Vector3(0, h - 0.02, 0), Vector3(w - 0.08, 0.04, GAP - 0.012), ml)   # nv2_: 6 mm di dalam muka dinding (tidak sebidang)
	Kit.box(g, "ForroE", Vector3(-(w / 2.0 - 0.02), h / 2.0, 0), Vector3(0.04, h, GAP - 0.012), ml)
	Kit.box(g, "ForroD", Vector3(w / 2.0 - 0.02, h / 2.0, 0), Vector3(0.04, h, GAP - 0.012), ml)
	Kit.box(g, "Soleira", Vector3(0, -0.034, 0), Vector3(w, 0.06, GAP - 0.012), Kit.mat("metal"))   # nv2_: puncak 4 mm di bawah lantai (tidak sebidang)
	if L.kind != "arch":
		_signals(g, L, w, h)
	var opts: Dictionary = L.opts
	if L.kind in ["sealed", "gate"] or opts.has("barrier"):
		var holder := g
		var closed_node: Node3D = null
		if opts.has("barrier"):
			closed_node = Kit.node3d(parent, "Barreira_%s_%s" % [L.a, L.b])
			Kit.kond(closed_node, opts.barrier)
			Kit.begin_body(closed_node, "Col")
			holder = Kit.node3d(closed_node, "Folha", P, Vector3(0, yaw, 0))
		else:
			Kit.begin_body(g, "Col")
		_leaf(holder, w, h, L.kind, opts.has("barrier") or L.kind == "sealed", opts.get("window", true))
		Kit.end_body()
	elif L.kind == "door":
		# alojamento da folha retratada acima do vão
		Kit.box(g, "Alojamento", Vector3(0, h + bar + 0.12, 0), Vector3(w + 0.5, 0.24, GAP + 0.1), dm)
		Kit.box(g, "Trilho", Vector3(0, h + bar + 0.27, 0), Vector3(w + 1.2, 0.06, 0.12), Kit.mat("metal"))
		Kit.box(g, "Motor", Vector3(w / 2.0 + 0.45, h + bar + 0.12, 0), Vector3(0.3, 0.26, 0.3), Kit.mat("yellow"))


static func _leaf(g: Node3D, w: float, h: float, kind: String, closed: bool, win: bool) -> void:
	var dm := Kit.mat("metal_dark")
	var big: bool = kind in ["gate", "hatch"]
	var th := 0.3 if big else 0.2
	Kit.box(g, "Folha", Vector3(0, h / 2.0, 0), Vector3(w + 0.02, h, th), dm, true)
	Kit.box(g, "Reforco", Vector3(0, h / 2.0, 0), Vector3(w - 0.3, h - 0.3, th + 0.05), Kit.mat("metal_light"))
	for s in [-1, 1]:
		var z: float = s * (th / 2.0 + 0.035)
		Kit.torus(g, "Roda", Vector3(0, h * 0.5, z), 0.27, 0.025, Kit.mat("yellow"), Vector3(90, 0, 0))
		Kit.cyl(g, "Cubo", Vector3(0, h * 0.5, z), 0.06, 0.1, Kit.mat("metal"), false, Vector3(90, 0, 0), 10)
		for i in 3:
			Kit.box(g, "Raio", Vector3(0, h * 0.5, z), Vector3(0.52, 0.024, 0.024), Kit.mat("yellow"), false, Vector3(0, 0, i * 60))
		if win and not big:
			Kit.box(g, "Visor", Vector3(0, h * 0.78, z), Vector3(0.36, 0.36, 0.05), Kit.mat("glass_dirty"))
			Kit.box(g, "VisorQ", Vector3(0, h * 0.78, z + s * 0.0), Vector3(0.42, 0.42, 0.04), dm)
		for i in 4:
			Kit.cyl(g, "Pino", Vector3(-w / 2.0 + 0.1, h * (0.15 + i * 0.23), z), 0.03, 0.06, Kit.mat("metal"), false, Vector3(90, 0, 0), 8)
		Kit.box(g, "Lampada", Vector3(w / 2.0 - 0.25, h * 0.5, z), Vector3(0.1, 0.1, 0.03), Kit.mat("led_r"))
		if big:
			Kit.box(g, "FaixaH", Vector3(0, h * 0.18, z), Vector3(w - 0.2, 0.4, 0.03), Kit.mat("hazard"))
	if closed:
		Kit.decal(g, Vector3(0, h * 0.4, th / 2.0 + 0.04), Vector3(0, 0, 1), Vector2(w * 0.9, h * 0.6), "streak", 0.0, Color(1, 1, 1, 0.8))


static func _signals(g: Node3D, L: Dictionary, w: float, h: float) -> void:
	var A: Dictionary = ROOMS[L.a]
	var B: Dictionary = ROOMS[L.b]
	# ruangan yang ada di sisi +Z lokal
	var plus: Dictionary
	var minus: Dictionary
	if L.plane == "z":
		plus = A if A.z0 > B.z0 else B
		minus = B if plus == A else A
	else:
		plus = A if A.x1 < B.x0 else B   # +Z lokal -> -X dunia (barat)
		minus = B if plus == A else A
	var barrier: bool = L.opts.has("barrier")
	var lm := Kit.mat("led_r") if barrier else Kit.mat("led_g")
	for s in [-1, 1]:
		var z: float = s * (GAP / 2.0 + 0.045)
		Kit.box(g, "StatusPlaca", Vector3(w / 2.0 + 0.4, h - 0.05, z), Vector3(0.14, 0.26, 0.04), Kit.mat("black"))
		Kit.box(g, "StatusLED", Vector3(w / 2.0 + 0.4, h + 0.02, z + s * 0.025), Vector3(0.07, 0.07, 0.015), lm)
		Kit.box(g, "StatusLED2", Vector3(w / 2.0 + 0.4, h - 0.12, z + s * 0.025), Vector3(0.07, 0.07, 0.015), Kit.mat("led_a") if barrier else Kit.mat("black"))
	var dest_plus: String = _title(minus.id)   # terlihat dari sisi +Z -> tujuan di -Z
	var dest_minus: String = _title(plus.id)
	if not L.opts.get("nosign", false):
		var sc: Color = L.opts.get("signcol", Color(0.92, 0.95, 1.0))
		Kit.sign_plate(g, dest_plus, Vector3(0, h + 0.5, GAP / 2.0 + 0.05), 0, 1.1, 0.34, sc, "black", 0.0032)
		Kit.sign_plate(g, dest_minus, Vector3(0, h + 0.5, -GAP / 2.0 - 0.05), 180, 1.1, 0.34, sc, "black", 0.0032)


static func _window_node(parent: Node3D, L: Dictionary, P: Vector3, yaw: float, th: float) -> void:
	var w: float = L.w
	var h: float = L.h
	var g := Kit.node3d(parent, "Janela_%s_%s" % [L.a, L.b], P, Vector3(0, yaw, 0))
	var dm := Kit.mat("metal_dark")
	Kit.begin_body(g, "Col")
	Kit.box(g, "Vidro", Vector3(0, h / 2.0, 0), Vector3(w, h, 0.08), Kit.mat("glass"), true)
	Kit.end_body()
	for s in [-1, 1]:
		var z: float = s * (th / 2.0 + 0.03)
		Kit.box(g, "MolduraE", Vector3(-(w / 2.0 + 0.09), h / 2.0, z), Vector3(0.18, h, 0.06), dm)    # nv2_: setinggi h; sudut ditutup moldura atas/bawah
		Kit.box(g, "MolduraD", Vector3(w / 2.0 + 0.09, h / 2.0, z), Vector3(0.18, h, 0.06), dm)
		Kit.box(g, "MolduraT", Vector3(0, h + 0.09, z), Vector3(w + 0.36, 0.18, 0.06), dm)
		Kit.box(g, "MolduraB", Vector3(0, -0.09, z), Vector3(w + 0.36, 0.18, 0.06), dm)
		var n := int(w / 1.6)
		for i in range(1, n + 1):
			Kit.box(g, "Montante", Vector3(-w / 2.0 + w * i / (n + 1.0), h / 2.0, z * 0.7), Vector3(0.08, h - 0.06, 0.07), dm)
	# forro do vao
	# nv2_: liner atas/bawah berada DI DALAM bukaan (bukan sebidang dengan potongan dinding) dan diapit liner samping
	Kit.box(g, "ForroTopo", Vector3(0, h - 0.02, 0), Vector3(w - 0.08, 0.04, th - 0.012), Kit.mat("metal_light"))
	Kit.box(g, "ForroBase", Vector3(0, 0.02, 0), Vector3(w - 0.08, 0.04, th - 0.012), Kit.mat("metal_light"))
	Kit.box(g, "ForroE", Vector3(-w / 2.0 + 0.02, h / 2.0, 0), Vector3(0.04, h, th - 0.012), Kit.mat("metal_light"))
	Kit.box(g, "ForroD", Vector3(w / 2.0 - 0.02, h / 2.0, 0), Vector3(0.04, h, th - 0.012), Kit.mat("metal_light"))


# ---------------------------------------------------------------- lampu
## variant: "" putih, "warm", "cyan", "red"; mounted di plafon ruangan
static func lamp(id: String, x: float, z: float, yaw := 0.0, variant := "") -> void:
	var R: Dictionary = ROOMS[id]
	var nm := "lamp_strip" + ("_" + variant if variant != "" else "")
	Kit.inst(R.node, Props.path(nm), Vector3(x, R.y + R.h, z), Vector3(0, yaw, 0))


static func lamps_line(id: String, a: Vector2, b: Vector2, count: int, yaw := 0.0, variant := "") -> void:
	for i in count:
		var t := (i + 0.5) / count
		var p := a.lerp(b, t)
		lamp(id, p.x, p.y, yaw, variant)


static func cage(id: String, pos: Vector3, yaw: float, red := false) -> void:
	var R: Dictionary = ROOMS[id]
	Kit.inst(R.node, Props.path("lamp_cage_red" if red else "lamp_cage"), pos, Vector3(0, yaw, 0))


static func put(id: String, module: String, pos: Vector3, yaw := 0.0, tilt := Vector3.ZERO) -> Node3D:
	var R: Dictionary = ROOMS[id]
	return Kit.inst(R.node, Props.path(module), pos, Vector3(tilt.x, yaw, tilt.z))


# ---------------------------------------------------------------- struktur bantu
## pagar dengan kolisi (horizontal), dari a ke b pada ketinggian lantai a.y
static func rail(parent: Node3D, a: Vector3, b: Vector3, h := 1.05, solid := true, posts := true) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.05:
		return
	var yaw := atan2(-d.z, d.x) * 180.0 / PI   # local +X -> arah a->b
	var mid := (a + b) / 2.0
	var m := Kit.mat("yellow")
	Kit.pipe(parent, "TrilhoA", a + Vector3(0, h, 0), b + Vector3(0, h, 0), 0.03, m)
	Kit.pipe(parent, "TrilhoB", a + Vector3(0, h * 0.5, 0), b + Vector3(0, h * 0.5, 0), 0.022, m)
	if posts:
		var n := maxi(1, int(round(l / 1.5)))
		for i in n + 1:
			var p := a + d * (float(i) / n)
			Kit.cyl(parent, "Poste", p + Vector3(0, h / 2.0, 0), 0.025, h, m, false, Vector3.ZERO, 8)
	Kit.box(parent, "Rodape", mid + Vector3(0, 0.05, 0), Vector3(l, 0.1, 0.03), Kit.mat("metal_dark"), false, Vector3(0, yaw, 0))
	if solid:
		Kit.add_box_shape(parent, mid + Vector3(0, h / 2.0, 0), Vector3(l, h, 0.08), Vector3(0, yaw, 0))


## lance de escada ao longo de Z ou X. Desce de (u0, y0) para (u1, y1); lebar [v0, v1].
## n anak tangga = round(|dy|/0.18); tapak 0,27.
static func flight(parent: Node3D, along_x: bool, u0: float, u1: float, v0: float, v1: float, y0: float, y1: float) -> void:
	var dy := y1 - y0
	var n := maxi(2, int(round(absf(dy) / 0.18)))
	var rise := dy / n
	var tread := 0.27
	var s: float = 1.0 if u1 > u0 else -1.0
	var wv := v1 - v0
	var vc := (v0 + v1) / 2.0
	var tm := Kit.mat("metal_light")
	var ym := Kit.mat("yellow")
	for i in range(1, n):
		var uc := u0 + s * tread * (i - 0.5)
		var ytop := y0 + rise * i
		var pos := Vector3(vc, ytop - absf(rise) * 0.7, uc) if not along_x else Vector3(uc, ytop - absf(rise) * 0.7, vc)
		var size := Vector3(wv, absf(rise) * 1.4, tread) if not along_x else Vector3(tread, absf(rise) * 1.4, wv)   # nv2_: tanpa tumpang tindih antar injakan
		Kit.box(parent, "Degrau", pos, size, tm)
		var npos := Vector3(vc, ytop + 0.005, u0 + s * tread * (i - 0.1)) if not along_x else Vector3(u0 + s * tread * (i - 0.1), ytop + 0.005, vc)
		var nsz := Vector3(wv, 0.012, 0.06) if not along_x else Vector3(0.06, 0.012, wv)
		Kit.box(parent, "Nariz", npos, nsz, ym)
	# rampa de colisao (linha pelos narizes), estendida um degrau alem
	var ur := u0 + s * tread * n
	var run := absf(ur - u0)
	var l := sqrt(run * run + dy * dy)
	var mid_u := (u0 + ur) / 2.0
	var mid_y := (y0 + y1) / 2.0
	if not along_x:
		var phi := atan2(-dy, run * s)          # rotasi sumbu X; Z lokal -> arah lance
		var ny := Vector3(0, cos(phi), sin(phi))
		if ny.y < 0:
			ny = -ny
		var ang := rad_to_deg(phi)
		Kit.add_box_shape(parent, Vector3(vc, mid_y, mid_u) - ny * 0.1, Vector3(wv, 0.2, l), Vector3(ang, 0, 0))
		for sv in [v0 + 0.027, v1 - 0.027]:
			Kit.box(parent, "Longarina", Vector3(sv, mid_y - 0.2, mid_u), Vector3(0.06, 0.3, l), Kit.mat("metal_dark"), false, Vector3(ang, 0, 0))
	else:
		var psi := atan2(dy, run * s)           # rotasi sumbu Z; X lokal -> arah lance
		var ny2 := Vector3(-sin(psi), cos(psi), 0)
		if ny2.y < 0:
			ny2 = -ny2
		var angz := rad_to_deg(psi)
		Kit.add_box_shape(parent, Vector3(mid_u, mid_y, vc) - ny2 * 0.1, Vector3(l, 0.2, wv), Vector3(0, 0, angz))
		for sv in [v0 + 0.027, v1 - 0.027]:
			Kit.box(parent, "Longarina", Vector3(mid_u, mid_y - 0.2, sv), Vector3(l, 0.3, 0.06), Kit.mat("metal_dark"), false, Vector3(0, 0, angz))


## panjang horizontal lance sampai awal pendaratan bawah
static func flight_len(dy: float) -> float:
	var n := maxi(2, int(round(absf(dy) / 0.18)))
	return (n - 1) * 0.27


## corrimao inclinado ao lado de um lance (visual)
static func hand_slope(parent: Node3D, a: Vector3, b: Vector3) -> void:
	var up := Vector3(0, 0.95, 0)
	Kit.pipe(parent, "CorrimaoRampa", a + up, b + up, 0.03, Kit.mat("yellow"))
	Kit.cyl(parent, "PosteA", a + Vector3(0, 0.5, 0), 0.025, 1.0, Kit.mat("yellow"), false, Vector3.ZERO, 8)
	Kit.cyl(parent, "PosteB", b + Vector3(0, 0.5, 0), 0.025, 1.0, Kit.mat("yellow"), false, Vector3.ZERO, 8)
	var m := (a + b) / 2.0
	Kit.cyl(parent, "PosteM", m + Vector3(0, 0.5, 0), 0.025, 1.0, Kit.mat("yellow"), false, Vector3.ZERO, 8)


## pipa P-03: amarela com dois aneis pretos e codigo; pts = lista de Vector3
static func p03(parent: Node3D, pts: Array, r := 0.12) -> void:
	var ym := Kit.mat("pipe_p03")
	var bm := Kit.mat("black")
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		Kit.pipe(parent, "P03", a, b, r - (0.004 if i % 2 == 1 else 0.0), ym)    # nv2_: ruas bergantian 4 mm lebih tipis (sambungan siku sama-radius tidak sebidang)
		var d := b - a
		var l := d.length()
		var q := Quaternion(Vector3.UP, d.normalized()) if absf(d.normalized().dot(Vector3.UP)) < 0.9999 else Quaternion()
		var eul := Basis(q).get_euler() * (180.0 / PI)
		var cnt := maxi(1, int(l / 2.6))
		for k in cnt:
			var t := (k + 0.5) / cnt
			var p := a + d * t
			Kit.cyl(parent, "AnelP03", p - d.normalized() * 0.1, r + 0.02, 0.07, bm, false, eul, 14)
			Kit.cyl(parent, "AnelP03", p + d.normalized() * 0.1, r + 0.02, 0.07, bm, false, eul, 14)
			if k % 2 == 0:
				var perp := d.normalized().cross(Vector3.UP)
				if perp.length() < 0.1:
					perp = Vector3.RIGHT
				perp = perp.normalized()
				Kit.label(parent, "P-03", p + perp * (r + 0.02) + Vector3(0, 0, 0), rad_to_deg(atan2(perp.x, perp.z)), 0.0045, Color(0.05, 0.05, 0.05), 48)
	for i in range(1, pts.size() - 1):
		Kit.sph(parent, "CotoveloP03", pts[i], r * 1.15, ym)


static func duct(parent: Node3D, a: Vector3, b: Vector3, w: float, h: float, matkey := "metal_light", skip_start := false) -> void:
	var d := b - a
	var yaw := atan2(-d.z, d.x) * 180.0 / PI
	var l := d.length()
	Kit.box(parent, "Duto", (a + b) / 2.0, Vector3(l, h, w), Kit.mat(matkey), false, Vector3(0, yaw, 0))
	var n := maxi(1, int(l / 2.0))
	for i in n + 1:
		if i == 0 and skip_start:
			continue       # nv2_: flensa sambungan antar ruas hanya sekali
		var p := a + d * (float(i) / n)
		Kit.box(parent, "FlangeDuto", p, Vector3(0.06, h + 0.08, w + 0.08), Kit.mat("metal_dark"), false, Vector3(0, yaw, 0))


static func cable_tray(parent: Node3D, a: Vector3, b: Vector3, w := 0.4) -> void:
	var d := b - a
	var yaw := atan2(-d.z, d.x) * 180.0 / PI
	var l := d.length()
	Kit.box(parent, "Calha", (a + b) / 2.0, Vector3(l, 0.05, w), Kit.mat("metal_dark"), false, Vector3(0, yaw, 0))
	Kit.box(parent, "CalhaB", (a + b) / 2.0 + Vector3(0, 0.075, 0), Vector3(l, 0.1, w), Kit.mat("black"), false, Vector3(0, yaw, 0))


## faixa de piso colorida (marcacao)
static func floor_strip(parent: Node3D, a: Vector3, b: Vector3, w: float, matkey: String) -> void:
	var d := b - a
	var yaw := atan2(-d.z, d.x) * 180.0 / PI
	Kit.box(parent, "Faixa", (a + b) / 2.0 + Vector3(0, 0.006, 0), Vector3(d.length(), 0.012, w), Kit.mat(matkey), false, Vector3(0, yaw, 0))


## remendo de piso (material diferente) sobre o piso da sala
static func floor_patch(id: String, x0: float, z0: float, x1: float, z1: float, matkey: String, dy := 0.012) -> void:
	var R: Dictionary = ROOMS[id]
	Kit.box(R.node, "Remendo", Vector3((x0 + x1) / 2.0, R.y + dy / 2.0, (z0 + z1) / 2.0), Vector3(x1 - x0, dy, z1 - z0), Kit.mat(matkey))


static func stain(parent: Node3D, pos: Vector3, normal: Vector3, size: Vector2, key := "stain", roll := 0.0, tint := Color(1, 1, 1, 1)) -> void:
	Kit.decal(parent, pos, normal, size, key, roll, tint)


## plataforma/catwalk de grade: retangulo x0..x1, z0..z1, topo em y
static func catwalk(parent: Node3D, x0: float, z0: float, x1: float, z1: float, y: float) -> void:
	var c := Vector3((x0 + x1) / 2.0, y - 0.06, (z0 + z1) / 2.0)
	Kit.box(parent, "Grade", c, Vector3(x1 - x0, 0.12, z1 - z0), Kit.mat("grate"), true)
	Kit.box(parent, "Viga1", Vector3((x0 + x1) / 2.0, y - 0.22, z0 + 0.1), Vector3(x1 - x0, 0.2, 0.08), Kit.mat("metal_dark"))
	Kit.box(parent, "Viga2", Vector3((x0 + x1) / 2.0, y - 0.22, z1 - 0.1), Vector3(x1 - x0, 0.2, 0.08), Kit.mat("metal_dark"))
