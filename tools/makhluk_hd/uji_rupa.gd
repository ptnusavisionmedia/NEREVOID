# Uji rupa makhluk berangka. godot --headless --path . --script res://tools/makhluk_hd/uji_rupa.gd  (keluar 1 bila ada yang gagal)
extends SceneTree

const Rupa := preload("res://scripts/nv3/rupa_makhluk.gd")
const DASAR := ["diam", "jalan", "lari", "serang", "serang2", "limbung", "mati", "teriak"]
const TERJANG := ["ancang", "terjang"]
const INDUK := ["diam", "hantam", "sapu", "limbung", "teriak", "mati"]
const TINGGI := {"perayap": 1.8, "pendengar": 1.9, "penyelam": 1.0, "penghantam": 2.3, "awak_a": 1.75, "awak_b": 1.75, "awak_c": 1.75, "selam_berat": 2.0, "anakan": 0.5, "pemburu": 2.35, "induk": 4.5}
const LAJU := {"perayap": [1.8, 4.2], "pendengar": [1.4, 2.6], "penyelam": [2.5, 4.0], "penghantam": [2.4, 3.2], "awak_a": [0.8, 2.1], "awak_b": [0.8, 2.1], "awak_c": [0.8, 2.1], "selam_berat": [0.7, 1.6], "anakan": [1.6, 4.1], "pemburu": [1.8, 3.5]}
var n := 0
var gagal := 0


func cek(nama: String, ok: bool, ket := "") -> void:
	n += 1
	if not ok:
		gagal += 1
		print("GAGAL ", nama, " ", ket)


## [y terendah, y tertinggi] kulit pada pose sekarang, dihitung di CPU
func rentang(r: Node3D) -> Vector2:
	var mi: MeshInstance3D = r.kulit
	var sk: Skeleton3D = r.sk
	var X: Array[Transform3D] = []
	for i in mi.skin.get_bind_count():
		var b := sk.find_bone(mi.skin.get_bind_name(i)) if mi.skin.get_bind_name(i) != &"" else mi.skin.get_bind_bone(i)
		X.append(sk.get_bone_global_pose(b) * mi.skin.get_bind_pose(i))
	var o := Vector2(INF, -INF)
	for s in mi.mesh.get_surface_count():
		var a: Array = mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var k := bo.size() / v.size()
		for i in v.size():
			var y := 0.0
			for j in k:
				var w := we[i * k + j]
				if w > 0.0:
					y += (X[bo[i * k + j]] * v[i]).y * w
			o.x = minf(o.x, y)
			o.y = maxf(o.y, y)
	return o


func _initialize() -> void:
	_jalan()


func _jalan() -> void:
	await process_frame
	var pilih := OS.get_cmdline_user_args()          # kosong = semua
	for nama: String in TINGGI:
		if not pilih.is_empty() and not nama in pilih[0].split(","):
			continue
		var r: Node3D = Rupa.buat(nama)
		cek(nama + " termuat", r != null)
		if r == null:
			continue
		root.add_child(r)
		r.selalu = true
		cek(nama + " Skeleton3D", r.sk != null and r.sk.get_bone_count() <= 45, str(r.sk.get_bone_count()))
		cek(nama + " skin", r.kulit.skin != null)
		cek(nama + " permukaan", r.kulit.mesh.get_surface_count() <= 2)
		for s in r.kulit.mesh.get_surface_count():
			var b: Material = r.kulit.mesh.surface_get_material(s)
			cek(nama + " bahan bersama %d" % s, b != null and b.resource_path.ends_with(".tres"), str(b))
		var tri := 0
		for s in r.kulit.mesh.get_surface_count():
			tri += r.kulit.mesh.surface_get_array_index_len(s) / 3
		cek(nama + " segitiga", tri <= (21000 if nama == "induk" else 12500) and tri > 4000, str(tri))
		var perlu: Array = INDUK if nama == "induk" else DASAR + (TERJANG if nama in ["perayap", "penyelam", "penghantam"] else [])
		for k: String in perlu:
			cek("%s klip %s" % [nama, k], r.punya(k))
			if not r.punya(k):
				continue
			var an: Animation = r.ap.get_animation(k)
			cek("%s ulang %s" % [nama, k], (an.loop_mode == Animation.LOOP_LINEAR) == (k in ["diam", "jalan", "lari", "terjang"]))
			cek("%s lama %s" % [nama, k], absf(an.length - float(Rupa.TABEL.KLIP[nama][k][0])) < 0.04, "%.3f" % an.length)
			if k in ["serang", "serang2", "hantam", "sapu"]:
				cek("%s kena %s" % [nama, k], r.detik_kena(k) > 0.1)
		if LAJU.has(nama):
			for i in 2:
				cek(nama + " laju klip", is_equal_approx(Rupa.TABEL.KLIP[nama][["jalan", "lari"][i]][2], LAJU[nama][i]))
		# tinggi dan telapak
		r.mainkan("diam", 1.0, 0.0)
		r.ap.seek(0.0, true)
		var y := rentang(r)
		cek(nama + " tinggi", absf(y.y - TINGGI[nama]) <= TINGGI[nama] * 0.1, "%.3f" % y.y)
		cek(nama + " telapak diam", absf(y.x) < 0.03, "%.3f" % y.x)
		var tr := Vector2(INF, -INF)
		if nama != "induk":
			for k: String in ["jalan", "lari"]:
				r.mainkan(k, 1.0, 0.0)
				for i in 6:
					r.ap.seek(r.lama(k) * i / 6.0, true)
					var q := rentang(r)
					tr = Vector2(minf(tr.x, q.x), maxf(tr.y, q.x))
			cek(nama + " telapak jalan/lari", tr.x > -0.03 and tr.y < 0.12, str(tr))
		# pukulan mendarat tepat waktu
		var ks := "hantam" if nama == "induk" else "serang"
		for d: float in [0.45, 0.8, 1.9]:
			r.serang_dalam(d, ks)
			for i in roundi(d * 60.0):
				r._process(1.0 / 60.0)
			var pos: float = r.ap.current_animation_position
			cek("%s pukulan %.2f dtk" % [nama, d], r.ap.current_animation == ks and absf(pos - r.detik_kena(ks)) < 0.05, "%.3f vs %.3f" % [pos, r.detik_kena(ks)])
		r.kilat()
		cek(nama + " kilat", r.kulit.material_overlay != null)
		for i in 8:
			r._process(1.0 / 60.0)
		cek(nama + " kilat padam", r.kulit.material_overlay == null)
		r.mata_nyala = 1.75
		r.mati()
		for i in 240:
			r._process(1.0 / 60.0)
		var m := rentang(r)
		cek(nama + " mati rebah", (m.y < TINGGI[nama] * 0.62 or nama in ["induk", "anakan", "penyelam"]) and (nama == "induk" or absf(m.x) < 0.08) and not r.is_processing(), str(m))
		print("UJI %-12s tri %5d tulang %2d tinggi %.2f telapak %.3f gerak %s rebah %s" % [nama, tri, r.sk.get_bone_count(), y.y, y.x, tr, m])
		r.free()
	print("UJI RUPA %d/%d lulus" % [n - gagal, n])
	quit(1 if gagal else 0)
