extends RefCounted
## Menggambar denah satu dek sebagai cetakan teknis di atas kertas: dinding, bukaan pintu, kisi, skala, arah utara, posisi pemain.
## Dipakai peta V1 dan V2. Data ruang: [kode, nama, x, z, lebar, dalam, dibatasi?].

const Gaya = preload("res://scripts/ui/gaya_ui.gd")
const DINDING := Color(0.13, 0.14, 0.16)
const KISI := Color(0.24, 0.36, 0.48, 0.16)


## o: tampak(Callable kode, dibatasi) -> bool; lewat(Callable kode) -> bool; target; waktu; skala teks; pemain {pos, yaw} atau {}
static func lukis(ci: CanvasItem, area: Rect2, ruang: Array, pintu: Array, batas: Rect2, o: Dictionary) -> int:
	var s: float = minf(area.size.x / batas.size.x, area.size.y / batas.size.y)
	var pj := batas.size * s
	var asal := area.position + (area.size - pj) * 0.5
	var P := func(x: float, z: float) -> Vector2: return asal + (Vector2(x, z) - batas.position) * s
	var bingkai := Rect2(asal, pj)
	var fs: int = clampi(int(round(13.0 * float(o.get("skala", 1.0)))), 10, 30)
	var f := Gaya.fon(620)
	var fk := Gaya.fon(500)
	ci.draw_rect(bingkai, Color(0.98, 0.97, 0.92, 0.35))
	var g := ceilf(batas.position.x / 5.0) * 5.0
	while g <= batas.end.x:
		ci.draw_line(P.call(g, batas.position.y), P.call(g, batas.end.y), KISI, 1.6 if is_zero_approx(fposmod(g, 10.0)) else 0.7)
		g += 5.0
	g = ceilf(batas.position.y / 5.0) * 5.0
	while g <= batas.end.y:
		ci.draw_line(P.call(batas.position.x, g), P.call(batas.end.x, g), KISI, 1.6 if is_zero_approx(fposmod(g, 10.0)) else 0.7)
		g += 5.0
	ci.draw_rect(bingkai, Color(DINDING, 0.75), false, 1.5)
	ci.draw_rect(bingkai.grow(-3.0), Color(DINDING, 0.35), false, 1.0)
	var tb := maxf(2.0, s * 0.34)
	var jumlah := 0
	var terlihat := {}
	for r: Array in ruang:
		var dibatasi: bool = r.size() > 6 and bool(r[6])
		if not (o.tampak as Callable).call(String(r[0]), dibatasi):
			continue
		jumlah += 1
		var lewat: bool = (o.lewat as Callable).call(String(r[0]))
		terlihat[String(r[0])] = lewat
		var rc := Rect2(P.call(float(r[2]), float(r[3])), Vector2(float(r[4]), float(r[5])) * s)
		ci.draw_rect(rc, Color(0.99, 0.98, 0.94, 0.95) if lewat else Color(0.80, 0.77, 0.68, 0.55))
		if dibatasi:                                          # arsir merah: dilarang masuk
			var k := 0.0
			while k < rc.size.x + rc.size.y:
				ci.draw_line(rc.position + Vector2(minf(k, rc.size.x), maxf(0.0, k - rc.size.x)), rc.position + Vector2(maxf(0.0, k - rc.size.y), minf(k, rc.size.y)), Color(Gaya.TINTA_MERAH, 0.42), 1.0)
				k += 7.0
		if String(r[0]) in ["AB", "BC"]:                      # anak tangga
			var n := int(rc.size.y / maxf(3.5, s * 0.6))
			for i in range(1, n):
				var y := rc.position.y + rc.size.y * i / n
				ci.draw_line(Vector2(rc.position.x + tb, y), Vector2(rc.end.x - tb, y), Color(DINDING, 0.35), 1.0)
		if lewat or dibatasi:
			ci.draw_rect(rc, Gaya.TINTA_MERAH if dibatasi else DINDING, false, tb)
		else:                                                 # belum dimasuki: garis putus-putus
			var tt := [rc.position, Vector2(rc.end.x, rc.position.y), rc.end, Vector2(rc.position.x, rc.end.y)]
			for i in 4:
				ci.draw_dashed_line(tt[i], tt[(i + 1) % 4], Color(DINDING, 0.7), maxf(1.5, tb * 0.7), 6.0)
	for p: Array in pintu:
		if not (bool(terlihat.get(p[0], false)) or bool(terlihat.get(p[1], false))):
			continue
		var c: Vector2 = P.call(float(p[2]), float(p[3]))
		var l := float(p[5]) * s * 0.5
		var d := maxf(s * 0.36, tb * 0.5) + tb * 0.5
		var u := Vector2(l, d) if String(p[4]) == "x" else Vector2(d, l)
		ci.draw_rect(Rect2(c - u, u * 2.0), Color(0.99, 0.98, 0.94))
		for sg in [-1.0, 1.0]:                                # kusen
			var a := c + (Vector2(sg * l, -d) if String(p[4]) == "x" else Vector2(-d, sg * l))
			var b := c + (Vector2(sg * l, d) if String(p[4]) == "x" else Vector2(d, sg * l))
			ci.draw_line(a, b, DINDING, maxf(1.2, tb * 0.6))
	var target := String(o.get("target", ""))
	var sorot := Rect2()
	for r: Array in ruang:
		var kode := String(r[0])
		if not terlihat.has(kode):
			continue
		var rc := Rect2(P.call(float(r[2]), float(r[3])), Vector2(float(r[4]), float(r[5])) * s)
		if kode == target:
			sorot = rc
		var label := kode + (" ?" if not terlihat[kode] and kode == target else "")
		var ls := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var nama := String(r[1])
		var besar := rc.size.x > ls.x + 12.0 and rc.size.y > ls.y * 1.9
		var lp: Vector2
		if besar:
			lp = rc.position + Vector2(7.0 + tb * 0.5, ls.y + tb * 0.5)
		elif rc.size.x >= ls.x + 4.0:
			lp = rc.position + rc.size * 0.5 + Vector2(-ls.x * 0.5, ls.y * 0.32)
		else:
			lp = rc.position + Vector2(rc.size.x + tb + 2.0, ls.y * 0.9)
		lp.x = clampf(lp.x, bingkai.position.x + 3.0, bingkai.end.x - ls.x - 3.0)
		if not besar:
			ci.draw_rect(Rect2(lp - Vector2(2.0, ls.y * 0.78), Vector2(ls.x + 4.0, ls.y)), Color(0.98, 0.97, 0.92, 0.72))
		ci.draw_string(f, lp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Gaya.TINTA)
		var pj0: Dictionary = o.get("pemain", {})             # nama ruang mengalah pada penanda pemain
		var ada_pemain: bool = not pj0.is_empty() and rc.size.y < 110.0 and rc.has_point(P.call(float(pj0.pos.x), float(pj0.pos.z)))
		if terlihat[kode] and nama != "" and not ada_pemain and besar and rc.size.y > ls.y * 2.6 and fk.get_string_size(nama, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2).x < rc.size.x - 14.0:
			ci.draw_string(fk, lp + Vector2(0.0, ls.y), nama, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2, Gaya.TINTA_PUDAR)
	if sorot.has_area():                                      # tujuan dilingkari pensil merah, berdenyut pelan
		var a := 0.72 + 0.28 * sin(float(o.get("waktu", 0.0)) * 4.0)
		var q := PackedVector2Array()
		var rr := sorot.size * 0.5 * 1.18 + Vector2(7, 7)
		for i in 45:
			var t := TAU * 1.12 * i / 44.0 - 0.6
			var w := 1.0 + 0.035 * sin(t * 2.3 + 1.0) + 0.0022 * i
			q.append((sorot.get_center() + Vector2(cos(t), sin(t)) * rr * w).clamp(bingkai.position + Vector2(2, 2), bingkai.end - Vector2(2, 2)))
		ci.draw_polyline(q, Color(0.78, 0.12, 0.06, a), 3.0, true)
	# arah utara dan skala 10 m
	var r0 := clampf(pj.y * 0.05, 10.0, 17.0)
	var u0 := Vector2(bingkai.end.x - r0 - 10.0, bingkai.position.y + r0 + 10.0 + fs)
	ci.draw_arc(u0, r0, 0, TAU, 28, DINDING, 1.4, true)
	ci.draw_colored_polygon(PackedVector2Array([u0 + Vector2(0, -r0 * 0.9), u0 + Vector2(r0 * 0.4, r0 * 0.5), u0 + Vector2(0, r0 * 0.2), u0 + Vector2(-r0 * 0.4, r0 * 0.5)]), DINDING)
	var us := f.get_string_size("U", HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	ci.draw_string(f, u0 + Vector2(-us.x * 0.5, -r0 - 3.0), "U", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, DINDING)
	var sk := bingkai.end - Vector2(12.0, 10.0)
	for i in 2:
		ci.draw_rect(Rect2(sk - Vector2(5.0 * s * (i + 1), 4.0), Vector2(5.0 * s, 4.0)), DINDING, i == 0, -1.0 if i == 0 else 1.0)
	var ts := fk.get_string_size("10 m", HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(10, fs - 2))
	ci.draw_string(fk, sk - Vector2(10.0 * s + ts.x + 5.0, -1.0), "10 m", HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(10, fs - 2), DINDING)
	var pm: Dictionary = o.get("pemain", {})
	if not pm.is_empty():
		var c: Vector2 = P.call(float(pm.pos.x), float(pm.pos.z))
		var m := Vector2(-sin(float(pm.yaw)), -cos(float(pm.yaw)))
		var n := Vector2(-m.y, m.x)
		ci.draw_circle(c, 11.0, Color(1, 1, 1, 0.75))
		ci.draw_arc(c, 11.0, 0, TAU, 24, Gaya.TINTA_BIRU, 1.6, true)
		ci.draw_colored_polygon(PackedVector2Array([c + m * 10.0, c - m * 6.0 + n * 6.5, c - m * 2.5, c - m * 6.0 - n * 6.5]), Gaya.TINTA_BIRU)
		var kt := "Kamu"
		var ks := f.get_string_size(kt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var kp := Vector2(clampf(c.x - ks.x * 0.5, bingkai.position.x + 4.0, bingkai.end.x - ks.x - 4.0), c.y + 12.0 + fs)
		ci.draw_string_outline(f, kp, kt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.98, 0.97, 0.92, 0.9))
		ci.draw_string(f, kp, kt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Gaya.TINTA_BIRU)
	return jumlah
