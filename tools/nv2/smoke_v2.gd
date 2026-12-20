extends SceneTree
## Uji asap V2 pada PETA SUNGGUHAN lewat scenes/nv2/main_v2.tscn.
##   set NV2_SAVE_DIR=<folder sementara absolut>
##   [set NV2_PETA=res://scenes/levels/nadir_v2/<build pribadi>/stasiun_nadir.tscn]   (bawaan: peta kanonik)
##   godot --headless --path . --script res://tools/nv2/smoke_v2.gd
## Memeriksa: 34 penanda I_<titik> ada dan terjangkau dari `stand` dengan kapsul (fokus jatuh pada titik itu), semua MECH_* di
## manifes data/nv2/mech_*.json ada dan bergerak antar keadaan, semua CP dapat ditempati, 26 SP_ ada.
## Butir yang peta belum sediakan dicetak sebagai TERHALANG (bukan GAGAL palsu, bukan LULUS palsu).

const MANIFES := ["res://data/nv2/mech_a.json", "res://data/nv2/mech_b.json", "res://data/nv2/mech_c.json"]
const CP_ID := ["CP0", "CP1", "CP2", "CP3", "CP4", "CP5", "CP5B", "CP6", "CP7", "CP8"]

var lulus := 0
var gagal := 0
var terhalang := 0
var main: Node
var peta_path := ""


func cek(c: bool, nama: String, rinci: String = "") -> void:
	if c:
		lulus += 1
		print("LULUS  ", nama)
	else:
		gagal += 1
		print("GAGAL  ", nama, "  ", rinci)


func halang(nama: String, sebab: String) -> void:
	terhalang += 1
	print("TERHALANG  ", nama, "  (", sebab, ")")


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	_jalan()


func _jalan() -> void:
	if OS.get_environment("NV2_SAVE_DIR") == "":
		print("NV2_SAVE_DIR wajib diisi")
		quit(2)
		return
	await process_frame
	await process_frame
	var t0: int = Time.get_ticks_msec()
	peta_path = OS.get_environment("NV2_PETA")
	if peta_path == "":
		peta_path = "res://scenes/levels/nadir_v2/stasiun_nadir.tscn"
	print("peta: ", peta_path)
	var ps: PackedScene = load("res://scenes/nv2/main_v2.tscn")
	main = ps.instantiate()
	main.tanpa_menu = true
	main.peta_path = peta_path
	main.skala_waktu = 0.05
	root.add_child(main)
	main._buat_sesi()
	main.mulai_baru(1)
	await frames(10)
	if main.peta == null:
		print("GAGAL  peta tidak termuat")
		quit(1)
		return
	var sesi: NV2Session = main.sesi
	var rt: Node = main.runtime
	var ida: Node = main.ida
	var hub: Node = main.hub
	var pemain: CharacterBody3D = main.pemain
	pemain._semua_input = false
	ida.pakai_input_nyata = false
	print("== struktur peta")
	var nv2: Node = main.peta.get_node_or_null("Marcadores/NV2")
	if nv2 == null or rt.mech.is_empty():
		halang("seluruh smoke V2", "peta ini belum berisi Marcadores/NV2 dan MECH_* (peta V2 final belum terbit). Belum diuji (menunggu peta).")
		print("--- LULUS=%d GAGAL=%d TERHALANG=%d" % [lulus, gagal, terhalang])
		quit(3)
		return
	cek(nv2 != null, "Marcadores/NV2 ada")
	cek(rt.mech.size() > 0, "ada simpul MECH_*", str(rt.mech.size()))
	print("MECH terbaca: ", rt.mech.size(), "  zona I_: ", ida.zona.size(), "  marker: ", hub.markers.size())
	if not rt.peringatan.is_empty():
		print("peringatan runtime: ", rt.peringatan)

	print("== 34 penanda I_<titik>")
	var data: Dictionary = NV2Data.muat()
	var titik_semantik: Array = []
	for it in data["interaksi"]:
		titik_semantik.append(str(it["titik"]))
	cek(titik_semantik.size() == 34, "34 titik semantik di data", str(titik_semantik.size()))
	var ada := 0
	var hilang: Array = []
	for t in titik_semantik:
		if ida.zona.has(t):
			ada += 1
		else:
			hilang.append(t)
	if hilang.is_empty():
		cek(true, "semua 34 I_<titik> ada")
	else:
		halang("I_<titik> yang belum ada di peta: %d dari 34" % hilang.size(), "menunggu peta; hilang=" + str(hilang))
	print("I_ tak dikenal sesi: ", ida.tak_dikenal)
	cek(ida.tak_dikenal.is_empty(), "tiap I_<titik> di peta punya padanan di NV2Session.AKSI", str(ida.tak_dikenal))
	print("zona turunan (peta belum punya I_<titik>, lihat KONFLIK 'Permintaan INT-GAME' P2): ", ida.zona_turunan)
	# keterjangkauan dengan kapsul
	var tak_terjangkau: Array = []
	var diuji := 0
	var ruang_fisika: PhysicsDirectSpaceState3D = pemain.get_world_3d().direct_space_state
	var kap := CapsuleShape3D.new()
	kap.radius = 0.5
	kap.height = 2.0
	var nav_map: RID = pemain.get_world_3d().navigation_map
	for k in ida.zona.keys():
		var z: Dictionary = ida.zona[k]
		var st: Vector3 = z["stand"]
		diuji += 1
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = kap
		q.transform = Transform3D(Basis.IDENTITY, st + Vector3(0, 1.07, 0))
		q.collision_mask = 1
		var bebas: bool = ruang_fisika.intersect_shape(q, 1).is_empty()
		pemain.taruh_di_kaki(st, atan2(-(z["look"].x - st.x), -(z["look"].z - st.z)))
		var dm: Vector3 = (z["look"] as Vector3) - (st + Vector3(0, 1.65, 0))
		pemain.head.rotation.x = clampf(atan2(dm.y, Vector2(dm.x, dm.z).length()), -1.3, 1.3)
		await frames(3)
		var f: String = ida.fokus_titik()
		var ok_fokus: bool = ida.dalam_zona(z) if str(z["titik"]) in ida.OTOMATIS else (f == str(z["titik"]))
		if not bebas or not ok_fokus:
			tak_terjangkau.append("%s(bebas=%s,fokus=%s)" % [k, str(bebas), f])
	cek(tak_terjangkau.is_empty(), "tiap I_ terjangkau dari stand dengan kapsul dan menjadi fokus (%d/%d)" % [diuji - tak_terjangkau.size(), diuji], str(tak_terjangkau))

	print("== mekanisme (manifes)")
	var id_manifes: Dictionary = {}
	for m in MANIFES:
		if not FileAccess.file_exists(m):
			halang("manifes " + m, "belum ada")
			continue
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(m))
		var arr: Array = []
		if v is Array:
			arr = v
		elif v is Dictionary and (v as Dictionary).has("mekanisme"):
			arr = v["mekanisme"]
		for e in arr:
			id_manifes[str(e["id"])] = e
	var tidak_ada: Array = []
	for id in id_manifes.keys():
		if not rt.mech.has(id):
			tidak_ada.append(id)
	cek(tidak_ada.is_empty(), "semua MECH di manifes ada di peta (%d)" % id_manifes.size(), str(tidak_ada))
	var tidak_gerak: Array = []
	for id in rt.mech.keys():
		var rec: Dictionary = rt.mech[id]
		var states: Array = rec["states"]
		for st in states:
			if not (rec["bagian"] as Dictionary).has(st):
				tidak_gerak.append("%s:%s tanpa S_" % [id, st])
				continue
			rt.tampil(rec, st)
			if not rt.tampak_tunggal(id):
				tidak_gerak.append("%s:%s tak tunggal" % [id, st])
		# uji gerak animasi antar keadaan pertama dan terakhir
		if states.size() >= 2:
			rt.tampil(rec, str(states[0]))
			rt.ke(rec, str(states[states.size() - 1]), true)
			var t_tunggu: int = Time.get_ticks_msec()
			while bool(rec["lokal"]) and Time.get_ticks_msec() - t_tunggu < 3000:
				await frames(2)
			if str(rec["target"]) != str(states[states.size() - 1]) or bool(rec["lokal"]):
				tidak_gerak.append("%s tak tiba" % id)
		rt.tampil(rec, rt.diinginkan(rec))
	cek(tidak_gerak.is_empty(), "tiap MECH bergerak antar keadaan dan menampakkan satu S_* (%d MECH)" % rt.mech.size(), str(tidak_gerak))
	var tanpa_sweep: Array = []
	for id in ["SEKAT_A03A", "SEKAT_KONTROL", "SEKAT_LAB", "REL_C03", "SEGEL_C02"]:
		if not rt.punya_sweep(id):
			tanpa_sweep.append(id)
	if tanpa_sweep.is_empty():
		cek(true, "mekanisme bergerak penting punya Sweep")
	else:
		halang("Sweep untuk " + str(tanpa_sweep), "peta belum menyediakan")
	# padanan keadaan sesi -> keadaan peta
	cek(rt.peringatan.is_empty(), "keadaan sesi punya padanan di peta", str(rt.peringatan))

	print("== CP dan SP_")
	var cp_buruk: Array = []
	var cp_tak_ada: Array = []
	for cp in CP_ID:
		var t: Dictionary = hub.titik_cp(cp)
		if t.is_empty():
			cp_tak_ada.append(cp)
			continue
		var pos: Vector3 = hub.titik_bebas(t["pos"])
		pemain.taruh_di_kaki(pos, t["yaw"])
		await frames(8)
		var q2 := PhysicsShapeQueryParameters3D.new()
		q2.shape = kap
		q2.transform = Transform3D(Basis.IDENTITY, pos + Vector3(0, 1.07, 0))
		q2.collision_mask = 1
		var ok_bebas: bool = ruang_fisika.intersect_shape(q2, 1).is_empty()
		var di_lantai: bool = pemain.is_on_floor()
		if not ok_bebas or not di_lantai:
			cp_buruk.append("%s(bebas=%s,lantai=%s)" % [cp, str(ok_bebas), str(di_lantai)])
	if cp_tak_ada.is_empty():
		cek(cp_buruk.is_empty(), "semua 10 CP dapat ditempati (kapsul bebas, berdiri di lantai)", str(cp_buruk))
	else:
		halang("CP belum ada: " + str(cp_tak_ada), "menunggu peta")
		cek(cp_buruk.is_empty(), "CP yang ada dapat ditempati", str(cp_buruk))
	var sp_ada := 0
	var sp_hilang: Array = []
	for sl in NV2Data.semua_slot():
		var nama: String = "SP_" + str(sl["id"])
		if hub.markers.has(nama) or hub.markers.has(nama.replace("-", "_")):
			sp_ada += 1
		else:
			sp_hilang.append(nama)
	if sp_hilang.is_empty():
		cek(sp_ada == 26, "26 penanda SP_ ada", str(sp_ada))
	else:
		halang("SP_ hilang %d dari 26" % sp_hilang.size(), "menunggu peta; hilang=" + str(sp_hilang))
	var lap: Dictionary = main.ancaman.laporan_marker()
	print("laporan marker ancaman: hilang=", lap["hilang"], " ruang=", lap["ruang"])
	# navmesh kondisi
	var nav_ok := true
	for k in 5:
		nav_ok = nav_ok and ResourceLoader.exists("res://data/nav_v2/nadir_v2_nav_%d.res" % k)
	cek(nav_ok, "5 navmesh kondisi ada")
	print("--- LULUS=%d GAGAL=%d TERHALANG=%d (%.1f dtk)" % [lulus, gagal, terhalang, float(Time.get_ticks_msec() - t0) / 1000.0])
	quit(1 if gagal > 0 else 0)
