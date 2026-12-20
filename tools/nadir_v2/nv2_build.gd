extends RefCounted
## Pembangun bantu Dek C V2: kotak dari sudut, tangga 23 kenaikan, pagar, pelat berbaut, teks status, dll.

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Rm = preload("res://tools/nadir_v2/rooms.gd")


## kotak dari dua sudut dunia (x0,y0,z0)-(x1,y1,z1)
static func bx(parent: Node3D, nm: String, a: Vector3, b: Vector3, m: Material, solid := false, rot := Vector3.ZERO) -> MeshInstance3D:
	var lo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
	return Kit.box(parent, nm, (lo + hi) / 2.0, hi - lo, m, solid, rot)


## pelat baja berbaut (tegak) dengan rangka dan pita bahaya di kaki: sumbu panjang di X bila along_x
static func plate(parent: Node3D, nm: String, cx: float, cz: float, length: float, thick: float, y0: float, h: float, along_x: bool, m: Material = null) -> void:
	var mm: Material = m if m != null else Kit.mat("metal_dark")
	var size := Vector3(length, h, thick) if along_x else Vector3(thick, h, length)
	Kit.box(parent, nm, Vector3(cx, y0 + h / 2.0, cz), size, mm, true)
	# pita bahaya pendek pada kaki, sedikit lebih tebal (tidak sebidang)
	var hz := Vector3(length * 0.98, 0.28, thick + 0.012) if along_x else Vector3(thick + 0.012, 0.28, length * 0.98)
	Kit.box(parent, nm + "_Pita", Vector3(cx, y0 + 0.22, cz), hz, Kit.mat("hazard"))
	# alas berbaut di kaki
	var n := maxi(2, int(length / 1.1))
	for i in n:
		var t := (i + 0.5) / n - 0.5
		var p := Vector3(cx + (t * length if along_x else 0.0), y0 + 0.04, cz + (0.0 if along_x else t * length))
		var bs2 := Vector3(0.34, 0.06, thick + 0.26) if along_x else Vector3(thick + 0.26, 0.06, 0.34)
		Kit.box(parent, nm + "_Alas", p, bs2, Kit.mat("metal"))
		Kit.cyl(parent, nm + "_Baut", p + Vector3(0, 0.05, 0), 0.03, 0.04, Kit.mat("metal_light"), false, Vector3.ZERO, 6)


## tangga lurus dengan n kenaikan seragam dan (n-1) injakan; turun dari (u0,y0) ke (u1,y1); lebar [v0,v1].
## along_x=false: u adalah Z (lebar di X). Mengembalikan panjang horizontal (run).
static func stair(parent: Node3D, along_x: bool, u0: float, u1: float, v0: float, v1: float, y0: float, y1: float, n: int) -> float:
	var dy := y1 - y0
	var rise := dy / n
	var run := absf(u1 - u0)
	var tread := run / (n - 1)
	var s: float = 1.0 if u1 > u0 else -1.0
	var wv := v1 - v0
	var vc := (v0 + v1) / 2.0
	var tm := Kit.mat("metal_light")
	var ym := Kit.mat("yellow")
	for i in range(1, n):
		var uc := u0 + s * tread * (i - 0.5)
		var ytop := y0 + rise * i
		var pos := Vector3(vc, ytop - absf(rise) * 0.7, uc) if not along_x else Vector3(uc, ytop - absf(rise) * 0.7, vc)
		var size := Vector3(wv, absf(rise) * 1.4, tread) if not along_x else Vector3(tread, absf(rise) * 1.4, wv)
		Kit.box(parent, "Degrau", pos, size, tm)
		var npos := Vector3(vc, ytop + 0.005, u0 + s * tread * (i - 0.12)) if not along_x else Vector3(u0 + s * tread * (i - 0.12), ytop + 0.005, vc)
		var nsz := Vector3(wv, 0.012, 0.06) if not along_x else Vector3(0.06, 0.012, wv)
		Kit.box(parent, "Nariz", npos, nsz, ym)
	var l := sqrt(run * run + dy * dy)
	var mid_u := (u0 + u1) / 2.0
	var mid_y := (y0 + y1) / 2.0
	if not along_x:
		var phi := atan2(-dy, run * s)
		var ny := Vector3(0, cos(phi), sin(phi))
		if ny.y < 0:
			ny = -ny
		var ang := rad_to_deg(phi)
		Kit.add_box_shape(parent, Vector3(vc, mid_y, mid_u) - ny * 0.1, Vector3(wv, 0.2, l), Vector3(ang, 0, 0))
		for sv in [v0 + 0.027, v1 - 0.027]:
			Kit.box(parent, "Longarina", Vector3(sv, mid_y - 0.2, mid_u), Vector3(0.06, 0.3, l), Kit.mat("metal_dark"), false, Vector3(ang, 0, 0))
	else:
		var psi := atan2(dy, run * s)
		var ny2 := Vector3(-sin(psi), cos(psi), 0)
		if ny2.y < 0:
			ny2 = -ny2
		var angz := rad_to_deg(psi)
		Kit.add_box_shape(parent, Vector3(mid_u, mid_y, vc) - ny2 * 0.1, Vector3(l, 0.2, wv), Vector3(0, 0, angz))
		for sv in [v0 + 0.027, v1 - 0.027]:
			Kit.box(parent, "Longarina", Vector3(mid_u, mid_y - 0.2, sv), Vector3(l, 0.3, 0.06), Kit.mat("metal_dark"), false, Vector3(0, 0, angz))
	return run


## tinggi permukaan tangga pada u (antara u0 dan u1)
static func stair_y(u0: float, u1: float, y0: float, y1: float, u: float) -> float:
	return lerpf(y0, y1, clampf((u - u0) / (u1 - u0), 0.0, 1.0))


## kisi berbingkai di sisi bawah tangga mengikuti garis ramp (potongan bertangga; tinggi dibatasi ujung rendahnya)
static func stair_skirt(parent: Node3D, u0: float, u1: float, v: float, y0: float, y1: float, floor_y: float, segs: int, solid := true) -> void:
	for i in segs:
		var ua := lerpf(u0, u1, float(i) / segs)
		var ub := lerpf(u0, u1, float(i + 1) / segs)
		var top := stair_y(u0, u1, y0, y1, ub) - 0.34
		var hgt := top - floor_y
		if hgt < 0.05:
			continue
		var uc := (ua + ub) / 2.0
		Kit.box(parent, "KisiBawahTangga", Vector3(v, floor_y + hgt / 2.0, uc), Vector3(0.05, hgt, absf(ub - ua) - 0.02), Kit.mat("grate"), solid)
		Kit.box(parent, "BingkaiKisi", Vector3(v, floor_y + 0.06, uc), Vector3(0.08, 0.12, absf(ub - ua)), Kit.mat("yellow"))
	# tiang bingkai
	var ytop0 := stair_y(u0, u1, y0, y1, u0) - 0.34
	Kit.box(parent, "TiangKisi", Vector3(v, floor_y + (ytop0 - floor_y) / 2.0, u0 + 0.02), Vector3(0.08, ytop0 - floor_y, 0.06), Kit.mat("yellow"))


## pegangan miring pada satu sisi tangga (visual) + satu pagar tepi atas
static func handrail(parent: Node3D, along_x: bool, u0: float, u1: float, v: float, y0: float, y1: float) -> void:
	var a := Vector3(v, y0, u0) if not along_x else Vector3(u0, y0, v)
	var b := Vector3(v, y1, u1) if not along_x else Vector3(u1, y1, v)
	Rm.hand_slope(parent, a, b)


## label teks status pada keadaan (Label3D yang dapat diganti runtime)
static func status_text(parent: Node3D, nm: String, text: String, pos: Vector3, yaw: float, px: float, col: Color) -> Label3D:
	var l := Kit.label(parent, text, pos, yaw, px, col, 56)
	l.name = nm
	return l


## lampu status kecil: kotak emisi pada pelat
static func lamp_box(parent: Node3D, nm: String, pos: Vector3, yaw: float, key: String, sz := 0.07) -> MeshInstance3D:
	return Kit.box(parent, nm, pos, Vector3(sz, sz, 0.02), Kit.mat(key), false, Vector3(0, yaw, 0))


## label yang lebarnya dipaskan ke w meter (huruf ~0,58 em per karakter; em = size * px)
static func label_fit(parent: Node3D, text: String, pos: Vector3, yaw: float, w: float, col: Color, size := 44) -> Label3D:
	var maxlen := 1
	for ln in text.split("\n"):
		maxlen = maxi(maxlen, ln.length())
	var px := clampf(w / (maxlen * 0.58 * size), 0.0008, 0.02)
	return Kit.label(parent, text, pos, yaw, px, col, size)


## pipa lurus dipecah menjadi ruas <= seg m (batas jumlah lampu per mesh pada renderer Mobile); klem di tiap sambungan
static func pipe_run(parent: Node3D, nm: String, a: Vector3, b: Vector3, r: float, m: Material, seg := 4.0) -> void:
	var n := maxi(1, ceili(a.distance_to(b) / seg))
	for i in n:
		var p0 := a.lerp(b, float(i) / n)
		var p1 := a.lerp(b, float(i + 1) / n)
		Kit.pipe(parent, nm, p0, p1, r, m, false, false)
		if i > 0:
			var d := (b - a).normalized()
			var q := Quaternion(Vector3.UP, d) if absf(d.dot(Vector3.UP)) < 0.9999 else Quaternion()
			Kit.cyl(parent, nm + "_Klem", p0, r + 0.035, 0.08, Kit.mat("metal_dark"), false, Basis(q).get_euler() * (180.0 / PI), 14)


## dua pipa plafon + rak kabel sejajar sisi terpanjang, dipecah ruas (salinan Dress.pipes_ceiling dengan ruas pendek)
static func ceiling_pipes(n: Node3D, id: String, cable := true, seg := 4.3) -> void:
	var R: Dictionary = Rm.ROOMS[id]
	var w: float = R.x1 - R.x0
	var d: float = R.z1 - R.z0
	var y: float = R.y + R.h - 0.32
	var along_x := w >= d
	var mm := Kit.mat("metal_light")
	var ym := Kit.mat("metal_dark")
	if along_x:
		var a := Vector3(R.x0 + 0.1, y, R.z0 + 0.35)
		var b := Vector3(R.x1 - 0.1, y, R.z0 + 0.35)
		pipe_run(n, "PipaPlafon", a, b, 0.08, mm, seg)
		pipe_run(n, "PipaPlafon", a + Vector3(0, 0.2, 0.22), b + Vector3(0, 0.2, 0.22), 0.055, ym, seg)
		if cable:
			tray_run(n, Vector3(R.x0 + 0.1, y + 0.02, R.z1 - 0.4), Vector3(R.x1 - 0.1, y + 0.02, R.z1 - 0.4), 0.36, seg)
	else:
		var a2 := Vector3(R.x0 + 0.35, y, R.z0 + 0.1)
		var b2 := Vector3(R.x0 + 0.35, y, R.z1 - 0.1)
		pipe_run(n, "PipaPlafon", a2, b2, 0.08, mm, seg)
		pipe_run(n, "PipaPlafon", a2 + Vector3(0.22, 0.2, 0), b2 + Vector3(0.22, 0.2, 0), 0.055, ym, seg)
		if cable:
			tray_run(n, Vector3(R.x1 - 0.4, y + 0.02, R.z0 + 0.1), Vector3(R.x1 - 0.4, y + 0.02, R.z1 - 0.1), 0.36, seg)


static func tray_run(parent: Node3D, a: Vector3, b: Vector3, w: float, seg := 4.3) -> void:
	var n := maxi(1, ceili(a.distance_to(b) / seg))
	for i in n:
		Rm.cable_tray(parent, a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), w)


static func duct_run(parent: Node3D, a: Vector3, b: Vector3, w: float, h: float, seg := 4.3) -> void:
	var n := maxi(1, ceili(a.distance_to(b) / seg))
	for i in n:
		Rm.duct(parent, a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), w, h, "metal_light", i > 0)


## jalur P-03 lurus panjang: dipecah menjadi beberapa Rm.p03 (tanpa siku antar ruas)
static func p03_run(parent: Node3D, a: Vector3, b: Vector3, seg := 4.3) -> void:
	var n := maxi(1, ceili(a.distance_to(b) / seg))
	for i in n:
		Rm.p03(parent, [a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n)])
