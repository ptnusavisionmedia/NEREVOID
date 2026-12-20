extends SceneTree
const Paths = preload("res://tools/nadir_v2/paths.gd")
## Audit penanda dan mekanisme PETA GABUNGAN (INT-PETA): memeriksa stasiun_nadir.tscn (bukan per dek) terhadap
## data/nv2/*.json (interaksi, spawn, tujuan, mech_*, titik_*) dan kontrak KONTRAK §3/§4, threat.md §4, world.md.
##   godot --headless --path . --script res://tools/nadir_v2/audit_penanda.gd        (NV2_WORK=<nama> untuk build pribadi)
## Mencetak LULUS/GAGAL per butir dan ringkasan; kode keluar 1 bila ada GAGAL. Hasil kosong = GAGAL (cakupan).

const DAFTAR_MESIN := ["SEKAT_A03A", "SEKAT_KONTROL", "PINTU_A04_TIMUR", "PINTU_LAB", "SEKAT_LAB", "PINTU_B04", "PINTU_GUDANG", "PINTU_BC",
	"RODA_C01", "POMPA_C01", "AIR_C01", "UAP_C01", "SEGEL_C02", "REL_C03", "KAIT_PETI2", "PALKA_C04", "RAK_KABIN", "PINTU_C05"]
## id sesi -> simpul MECH_<..> yang mewakilinya di peta (turunan sesi, lihat world.md "Pemetaan")
const PETA_MESIN := {"RODA_C01": "RODA_POROS", "POMPA_C01": "INDIKATOR_C01"}
const PEMICU_RUANG := ["POS_DILEWATI", "SIMPANG_DITINGGALKAN", "LORONG_DIMASUKI", "CERUK_DILEWATI", "BENGKEL_TERLIHAT", "GALERI_AMAN",
	"LAB_DILALUI", "GUDANG_DIMASUKI", "PINTU_BERAT"]
const KODE_RUANG := ["A00", "A01", "A02", "A03a", "A03r", "A03", "A04", "A05a", "A05", "A05b", "AB", "B01", "B02", "B03", "B04", "B05", "B06", "BC",
	"C01", "C02", "C03", "C04", "C05"]
const CP_WAJIB := ["CP0", "CP1", "CP2", "CP3", "CP4", "CP5", "CP5B", "CP6", "CP7", "CP8"]
const K2_WAJIB := ["ST_K2_A03R", "ST_K2_B01", "ST_K2_B03_TRANSDUSER", "ST_K2_C03_UTARA", "ST_K2_C03_SELATAN"]
const TAMBAHAN_WAJIB := ["I_A03_SEKAT_JAUH", "I_C04_AMBANG", "ST_PINTU_LAB"]

var _lulus := 0
var _gagal := 0
var _mk := {}
var _st: Node


func _initialize() -> void:
	_run()


func _ok(nama: String, kondisi: bool, rinci := "") -> void:
	if kondisi:
		_lulus += 1
		print("[LULUS] %s %s" % [nama, rinci])
	else:
		_gagal += 1
		print("[GAGAL] %s %s" % [nama, rinci])


func _json(p: String) -> Variant:
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return null
	var v: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return v


func _run() -> void:
	var ps := load(Paths.station()) as PackedScene
	_st = ps.instantiate()
	root.add_child(_st)
	for i in 6:
		await physics_frame
	var nv: Node = _st.find_child("NV2", true, false)
	_ok("Marcadores/NV2 ada", nv != null)
	if nv == null:
		quit(1)
		return
	for m in nv.get_children():
		if _mk.has(String(m.name)):
			_ok("ID penanda unik: " + String(m.name), false)
		_mk[String(m.name)] = m
	print("== penanda: %d ==" % _mk.size())
	_titik_semantik()
	_cp()
	_sp()
	_st_khusus()
	_ruang()
	_pemicu()
	_perlindungan()
	_lantai_kaca_sekat()
	_kamera()
	_mesin()
	_manifes()
	print("== RINGKASAN audit_penanda: LULUS=%d GAGAL=%d ==" % [_lulus, _gagal])
	quit(1 if _gagal > 0 else 0)


func _meta_v3(m: Node, k: String) -> bool:
	return m.has_meta(k) and m.get_meta(k) is Vector3


func _titik_semantik() -> void:
	var d: Variant = _json("res://data/nv2/interaksi_nv2.json")
	var titik: Array = []
	for it in (d["interaksi"] as Array):
		titik.append(String(it["titik"]))
	_ok("interaksi_nv2.json: 34 titik", titik.size() == 34, str(titik.size()))
	var salah := 0
	var alt := 0
	for t in titik:
		var m: Node = _mk.get("I_" + t)
		if m == null:
			salah += 1
			print("   hilang I_" + t)
			continue
		var cacat: Array = []
		for k in ["stand", "look"]:
			if not _meta_v3(m, k):
				cacat.append(k)
		if not m.has_meta("room") or String(m.get_meta("room")) == "":
			cacat.append("room")
		if not m.has_meta("radius") or float(m.get_meta("radius", 0.0)) <= 0.0:
			cacat.append("radius")
		if not cacat.is_empty():
			salah += 1
			print("   I_%s meta kurang: %s" % [t, str(cacat)])
		if _mk.has("I_" + t + "_ALT"):
			alt += 1
	_ok("34 penanda I_<titik> ada dengan stand/look/room/radius", salah == 0, "salah=%d, punya _ALT=%d" % [salah, alt])
	var alt_salah := 0
	for k in _mk:
		if String(k).begins_with("I_") and String(k).ends_with("_ALT"):
			var m2: Node = _mk[k]
			for kk in ["stand", "look"]:
				if not _meta_v3(m2, kk):
					alt_salah += 1
			if not _mk.has(String(k).trim_suffix("_ALT")):
				alt_salah += 1
	_ok("semua I_*_ALT bermeta lengkap dan punya penanda utama", alt_salah == 0, "salah=%d" % alt_salah)


func _cp() -> void:
	var s := 0
	for c in CP_WAJIB:
		var m: Node = _mk.get(c)
		if m == null or not m.has_meta("room"):
			s += 1
			print("   CP kurang: " + c)
	_ok("CP0..CP8 + CP5B ada dengan meta room", s == 0, "salah=%d" % s)


func _sp() -> void:
	var d: Variant = _json("res://data/nv2/spawn_nv2.json")
	var slots: Array = d["slot"]
	_ok("spawn_nv2.json: 26 slot", slots.size() == 26, str(slots.size()))
	var s := 0
	for sl in slots:
		var m: Node = _mk.get("SP_" + String(sl["id"]))
		if m == null:
			s += 1
			print("   hilang SP_" + String(sl["id"]))
			continue
		var pat: Variant = m.get_meta("patrol", null)
		var psz := 0
		if pat is Array or pat is PackedVector3Array:
			psz = (pat as Array).size() if pat is Array else (pat as PackedVector3Array).size()
		var esc_ok := _meta_v3(m, "escape")
		var room_ok := m.has_meta("room") and String(m.get_meta("room")) != ""
		var p0_ok := true
		if psz >= 2:
			var p1: Vector3 = pat[1]     # threat.gd memakai patrol[1] sebagai tujuan pertama; patrol[0] = titik awal
			p0_ok = p1.distance_to((m as Node3D).global_position) > 0.3
		if psz < 2 or not esc_ok or not room_ok or not p0_ok:
			s += 1
			print("   SP_%s cacat: patrol=%d escape=%s room=%s patrol0_bukan_awal=%s" % [sl["id"], psz, esc_ok, room_ok, p0_ok])
	_ok("26 SP_<slot> dengan room, patrol>=2 (tujuan pertama patrol[1] bukan titik awal), escape", s == 0, "salah=%d" % s)


func _st_khusus() -> void:
	var s := 0
	for n in K2_WAJIB + TAMBAHAN_WAJIB:
		if not _mk.has(n):
			s += 1
			print("   hilang " + n)
	_ok("penanda K-2 (5) + I_A03_SEKAT_JAUH + I_C04_AMBANG + ST_PINTU_LAB", s == 0, "salah=%d" % s)
	var m: Node = _mk.get("ST_PINTU_LAB")
	_ok("ST_PINTU_LAB bermeta radius", m != null and m.has_meta("radius") and float(m.get_meta("radius")) > 0.0)
	var sj: Node = _mk.get("I_A03_SEKAT_JAUH")
	_ok("I_A03_SEKAT_JAUH bermeta stand/look/room/radius", sj != null and _meta_v3(sj, "stand") and _meta_v3(sj, "look") and sj.has_meta("room") and sj.has_meta("radius"))
	var ca: Node = _mk.get("I_C04_AMBANG")
	_ok("I_C04_AMBANG bermeta stand/look/room/radius", ca != null and _meta_v3(ca, "stand") and _meta_v3(ca, "look") and ca.has_meta("room") and ca.has_meta("radius"))


func _ruang() -> void:
	var s := 0
	var aabbs := {}
	for k in KODE_RUANG:
		var m: Node = _mk.get("ST_RUANG_" + k)
		if m == null or not _meta_v3(m, "min") or not _meta_v3(m, "max"):
			s += 1
			print("   ST_RUANG_%s kurang (min/max)" % k)
			continue
		var mn: Vector3 = m.get_meta("min")
		var mx: Vector3 = m.get_meta("max")
		if mx.x <= mn.x or mx.y <= mn.y or mx.z <= mn.z:
			s += 1
			print("   ST_RUANG_%s AABB tak sah" % k)
		aabbs[k] = AABB(mn, mx - mn)
	_ok("ST_RUANG_<kode> untuk %d ruang (min/max AABB dunia sah)" % KODE_RUANG.size(), s == 0, "salah=%d" % s)
	# setiap titik berdiri/CP/SP berada di dalam AABB ruang yang dinamainya (meta room)
	var luar := 0
	var n := 0
	for k in _mk:
		var ks: String = k
		if not (ks.begins_with("CP") or ks.begins_with("SP_") or ks.begins_with("I_")):
			continue
		var m2: Node = _mk[k]
		if not m2.has_meta("room"):
			continue
		var kode := String(m2.get_meta("room"))
		var pos: Vector3 = (m2 as Node3D).global_position    # I_*: kode room = ruang SASARAN; posisi benda (bukan tempat berdiri)
		if not aabbs.has(kode):
			continue
		n += 1
		if not (aabbs[kode] as AABB).grow(0.6).has_point(pos + Vector3(0, 0.5, 0)):
			luar += 1
			if luar <= 12:
				print("   %s (room=%s) di luar AABB ruang: %s" % [ks, kode, str(pos.snapped(Vector3.ONE * 0.1))])
	_ok("kode ruang meta CP/SP/I_ konsisten dengan AABB ST_RUANG (margin 0,6 m)", luar == 0 and n > 50, "diperiksa=%d luar=%d" % [n, luar])


func _pemicu() -> void:
	var s := 0
	for p in PEMICU_RUANG:
		var ada := false
		for k in _mk:
			var ks: String = k
			if ks == "ST_TRIG_" + p or ks.begins_with("ST_TRIG_" + p + "_"):
				ada = true
				if not _mk[k].has_meta("radius"):
					s += 1
					print("   %s tanpa radius" % ks)
		if not ada:
			s += 1
			print("   tidak ada ST_TRIG_" + p)
	_ok("ST_TRIG_<pemicu ruang> (9) ada dengan meta radius", s == 0, "salah=%d" % s)
	# pemicu dari data: semua nilai 'pemicu' di spawn_nv2 dikenal
	var d: Variant = _json("res://data/nv2/spawn_nv2.json")
	var tdk := 0
	var dari_peta := PEMICU_RUANG
	var dari_sesi := ["INSIDEN_SELESAI", "KAPAL_DITANDAI", "BARANG_PERTAMA", "MODUL_TERPASANG", "DAYA_AKTIF", "JEJAK_SATU", "JEJAK_DUA", "JEJAK_TIGA",
		"KOPER_DIAMBIL", "AKTUATOR_DIAMBIL", "KAMERA_MUAT"]
	for sl in d["slot"]:
		var p: String = sl["pemicu"]
		if not (p in dari_peta or p in dari_sesi):
			tdk += 1
			print("   pemicu tak terpetakan: " + p)
	_ok("tiap pemicu slot dipetakan ke zona peta atau peristiwa sesi", tdk == 0)


func _perlindungan() -> void:
	var c := 0
	var l := 0
	for k in _mk:
		var ks: String = k
		if ks.begins_with("ST_CERUK"):
			c += 1
		if ks.begins_with("ST_LINDUNG"):
			l += 1
	_ok("tempat berlindung ST_CERUK* (>=3) dan ST_LINDUNG* (>=3)", c >= 3 and l >= 3, "CERUK=%d LINDUNG=%d" % [c, l])
	# tiap sektor berancaman punya perlindungan (kode ruang meta) -- A03, A05, B01, B03, B04, B05, C03
	var per := {}
	for k in _mk:
		var ks2: String = k
		if ks2.begins_with("ST_CERUK") or ks2.begins_with("ST_LINDUNG"):
			var r := String(_mk[k].get_meta("room", ""))
			per[r] = int(per.get(r, 0)) + 1
	var perlu := ["A03", "A05", "B01", "B03", "B05", "C03"]
	var kurang: Array = []
	for r in perlu:
		if not per.has(r):
			kurang.append(r)
	_ok("perlindungan ada di sektor %s" % str(perlu), kurang.is_empty(), "kurang=%s ada=%s" % [str(kurang), str(per)])


func _tubuh_induk(n: Node, kunci: String) -> bool:
	var p: Node = n
	for i in 3:
		if p == null:
			return false
		if p.has_meta(kunci):
			return true
		p = p.get_parent()
	return false


func _lantai_kaca_sekat() -> void:
	var perm := {"karet": 0, "kisi": 0, "pelat": 0, "lain": 0}
	var kaca := 0
	var bodies: Array = _st.find_children("*", "StaticBody3D", true, false)
	for b in bodies:
		if b.has_meta("permukaan"):
			var v := String(b.get_meta("permukaan"))
			if perm.has(v):
				perm[v] += 1
			else:
				perm["lain"] += 1
		if b.has_meta("kaca"):
			kaca += 1
	_ok("meta permukaan hanya karet|kisi|pelat", perm["lain"] == 0)
	_ok("lantai karet, kisi dan pelat sama-sama ada (meta permukaan)", perm["karet"] > 0 and perm["kisi"] > 0 and perm["pelat"] > 0, str(perm))
	_ok("badan kaca bermeta kaca", kaca >= 5, "jumlah=%d" % kaca)
	# kaca: setiap bahan 'glass' pada kolisi di Vidro harus bermeta (Vidro -> StaticBody3D)
	var tanpa := 0
	for v in _st.find_children("Vidro*", "MeshInstance3D", true, false):
		var p: Node = v.get_parent()
		var ada := false
		for c in p.get_children():
			if c is StaticBody3D and c.has_meta("kaca"):
				ada = true
		if p is StaticBody3D and p.has_meta("kaca"):
			ada = true
		if not ada:
			tanpa += 1
	_ok("setiap kaca Vidro* punya badan bermeta kaca", tanpa == 0, "tanpa=%d" % tanpa)
	# pintu/sekat dalam grup sekat
	var daun := 0
	var tanpa_g := 0
	for m in _st.find_children("MECH_*", "Node3D", true, false):
		var id := String(m.name).substr(5)
		if not (id.begins_with("PINTU_") or id.begins_with("SEKAT_") or id.begins_with("SEGEL_") or id == "KISI_A03R" or id == "PALKA_C04" or id == "REL_C03"):
			continue
		daun += 1
		var ada_g := false
		for b in m.find_children("*", "StaticBody3D", true, false):
			if b.is_in_group("sekat") or b.has_meta("pintu"):
				ada_g = true
		if m.is_in_group("sekat") or m.has_meta("pintu"):
			ada_g = true
		if not ada_g:
			tanpa_g += 1
			print("   MECH_%s tanpa grup sekat/meta pintu" % id)
	_ok("MECH pintu/sekat/segel/rel/palka masuk grup 'sekat' (atau meta pintu)", daun > 0 and tanpa_g == 0, "diperiksa=%d tanpa=%d" % [daun, tanpa_g])


func _kamera() -> void:
	var k := get_nodes_in_group("nv2_kamera_muat")
	var ada := 0
	for n in k:
		if n is Camera3D:
			ada += 1
	_ok("grup nv2_kamera_muat berisi Camera3D", ada >= 1, "jumlah=%d" % ada)


func _mesin() -> void:
	var nm := {}
	for m in _st.find_children("MECH_*", "Node3D", true, false):
		nm[String(m.name).substr(5)] = m
	var s := 0
	for id in DAFTAR_MESIN:
		var nid: String = String(PETA_MESIN.get(id, id))
		if not nm.has(nid):
			s += 1
			print("   MECH untuk %s (simpul MECH_%s) tidak ada" % [id, nid])
	_ok("18 ID NV2Session.daftar_mesin() punya simpul MECH di peta", s == 0, "salah=%d" % s)
	var bad := 0
	for id in nm:
		var m: Node = nm[id]
		var states: Array = []
		for x in m.get_meta("states", []):
			states.append(String(x))
		var d := String(m.get_meta("default", ""))
		if states.is_empty() or not (d in states):
			bad += 1
			print("   MECH_%s states/default tak sah" % id)
			continue
		var tampak := 0
		var kol_hidup := 0
		for st in states:
			var sn: Node = m.get_node_or_null("S_" + st)
			if sn == null:
				bad += 1
				print("   MECH_%s: S_%s tidak ada" % [id, st])
				continue
			if (sn as Node3D).visible:
				tampak += 1
				if st != d:
					bad += 1
					print("   MECH_%s: S_%s tampak padahal bukan default" % [id, st])
			for b in sn.find_children("*", "CollisionObject3D", true, false):
				if (b as CollisionObject3D).collision_layer != 0 and st != d:
					kol_hidup += 1
		if tampak != 1 or kol_hidup > 0:
			bad += 1
			print("   MECH_%s: tampak=%d kolisi_keadaan_lain=%d" % [id, tampak, kol_hidup])
		if not m.has_meta("room"):
			bad += 1
	_ok("tiap MECH: states/default sah, S_<keadaan> ada, tepat satu tampak (default), kolisi lain mati, meta room", bad == 0, "MECH=%d salah=%d" % [nm.size(), bad])
	# Sweep untuk semua yang bergerak / bisa terhalang
	for id in ["SEKAT_A03A", "SEKAT_KONTROL", "SEKAT_LAB", "PINTU_LAB", "PINTU_B04", "PINTU_GUDANG", "PINTU_BC", "PINTU_A04_TIMUR", "REL_C03", "SEGEL_C02", "PINTU_C05"]:
		var m2: Node = nm.get(id)
		var ada := false
		if m2 != null:
			for c in m2.get_children():
				if c is Area3D and String(c.name).begins_with("Sweep"):
					ada = true
		_ok("MECH_%s punya Sweep (Area3D)" % id, ada)
	# SEGEL_C02: tepat 'Sweep' (nama yang dicari runtime)
	var sg: Node = nm.get("SEGEL_C02")
	_ok("MECH_SEGEL_C02 punya simpul bernama persis 'Sweep'", sg != null and sg.get_node_or_null("Sweep") is Area3D)


func _manifes() -> void:
	# manifes mech_*.json / titik_*.json (data/nv2) terhadap scene
	var nm := {}
	for m in _st.find_children("MECH_*", "Node3D", true, false):
		nm[String(m.name)] = m
	var tot := 0
	var s := 0
	var ids := {}
	for dek in ["a", "b", "c"]:
		var d: Variant = _json("res://data/nv2/mech_%s.json" % dek)
		if d == null:
			s += 1
			print("   mech_%s.json tidak ada" % dek)
			continue
		for r in d["mekanisme"]:
			tot += 1
			var nid := String(r["node"])
			if ids.has(nid):
				s += 1
				print("   manifes: ID ganda " + nid)
			ids[nid] = true
			if not nm.has(nid):
				s += 1
				print("   manifes menyebut %s yang tidak ada di scene" % nid)
				continue
			var st_s: Array = []
			for x in nm[nid].get_meta("states", []):
				st_s.append(String(x))
			var st_m: Array = []
			for x in r["states"]:
				st_m.append(String(x))
			if st_s != st_m or String(nm[nid].get_meta("default", "")) != String(r["default"]):
				s += 1
				print("   manifes %s beda dengan scene (states/default)" % nid)
	for nid in nm:
		if not ids.has(nid):
			s += 1
			print("   scene memuat %s yang tidak ada di manifes" % nid)
	_ok("manifes mech_a/b/c.json cocok dua arah dengan MECH_* di scene", s == 0 and tot > 0, "entri=%d salah=%d" % [tot, s])
	var t := 0
	var tb := 0
	for dek in ["a", "b", "c", "int"]:
		var d2: Variant = _json("res://data/nv2/titik_%s.json" % dek)
		if d2 == null:
			tb += 1
			continue
		for n in d2["titik"]:
			t += 1
			if not _mk.has(String(n)):
				tb += 1
				print("   titik_%s.json: %s tidak ada di scene" % [dek, n])
	var tanpa_manifes := 0
	var di_manifes := {}
	for dek in ["a", "b", "c", "int"]:
		var d3: Variant = _json("res://data/nv2/titik_%s.json" % dek)
		if d3 != null:
			for n in d3["titik"]:
				di_manifes[String(n)] = true
	for k in _mk:
		if not di_manifes.has(String(k)):
			tanpa_manifes += 1
			if tanpa_manifes <= 10:
				print("   penanda %s tidak ada di titik_*.json" % k)
	_ok("titik_*.json cocok dua arah dengan penanda scene", tb == 0 and tanpa_manifes == 0 and t > 0, "entri=%d salah=%d tanpa_manifes=%d" % [t, tb, tanpa_manifes])
