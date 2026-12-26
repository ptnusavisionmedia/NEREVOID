extends "res://tools/nv2/bot_v2.gd"
## Pemain otomatis kampanye V3: bot V2 ditambah tembak, isi ulang, obat, tas, peti, lift, teka-teki, dan bos.
## Bergerak dan menekan lewat masukan yang sama dengan pemain; panel diselesaikan dengan menekan tombolnya.

const D := preload("res://scripts/nv3/data_k3.gd")
const JARAK_LIHAT := 15.0

var d3: K3Dunia
var k: K3Kampanye
var tembakan := 0
var jalan_m := 0.0
var _pos_lalu := Vector3.INF
var _target: Node3D = null
var _cari := 0


func bangun(mode: int, opsi: Dictionary = {}) -> void:
	tree_ = get_tree()
	tree_.root.size = Vector2i(1280, 720)
	if main != null and is_instance_valid(main):
		main.queue_free()
		await frames(3)
	main = (load("res://scenes/nv2/main_v2.tscn") as PackedScene).instantiate()
	main.tanpa_menu = true
	main.tunda_pulih = 0.8
	tree_.root.add_child(main)
	tree_.current_scene = main
	main._buat_sesi()
	if bool(opsi.get("lanjut", false)):
		catat("lanjutkan: " + str(main.lanjutkan()))
	else:
		main.mulai_baru(mode, true)
	_ambil()
	await frames(20)


func _ambil() -> void:
	super()
	d3 = main.dunia3
	k = sesi.kampanye
	tekan_saja = true


func _pada_dimuat(i: Dictionary) -> void:
	super(i)
	k = sesi.kampanye


# ------------------------------------------------------------------ tempur
func _musuh() -> Array:
	var a: Array = d3.semua_musuh().filter(func(m: Node) -> bool: return m.hidup()) if d3 != null and is_instance_valid(d3) else []
	if d3 != null and is_instance_valid(d3):
		a += d3.sarang.values().filter(func(x: Variant) -> bool: return is_instance_valid(x) and x.hidup())
	for m in super.monster_dekat(JARAK_LIHAT):
		if not m.tak_terkalahkan:
			a.append(m)
	return a


## Makhluk yang bisa ditembak tidak ditunggu lewat: hanya Penghantam yang dihindari. Mengelak tetap terhadap semua.
var _elak_semua := false


func monster_dekat(radius: float) -> Array:
	return super(radius).filter(func(m: NV2Monster) -> bool: return _elak_semua or m.tak_terkalahkan)


func _bidikan(m: Node3D) -> Vector3:
	if m is NV2Monster:
		return m.global_position + Vector3(0, float(m.cfg["height"]) * 0.6, 0)
	return m.global_position + Vector3(0, float(m.c["tinggi"]) * (0.85 if float(m.c["tinggi"]) > 1.2 else 0.5), 0)


func _tampak(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(pemain.cam.global_position, p, 1)
	return pemain.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _tembak_ke(p: Vector3, jarak: float) -> void:
	hadap_ke(p, p)
	if pemain.reloading > 0.0 or pemain.cooldown > 0.0 or pemain.healing > 0.0:
		return
	var pilih := "pisau"
	for id: String in (["ar7", "sg4", "p9", "tb1"] if jarak < 6.0 else ["ar7", "p9", "tb1", "sg4"]):
		if k.punya_senjata(id) and int(k.s["mag"][id]) + k.jumlah(D.SENJATA[id]["peluru"]) > 0:
			pilih = id
			break
	if k.s["pakai"] != pilih:
		k.pegang(pilih)
		return
	if pilih != "pisau" and int(k.s["mag"][pilih]) == 0:
		pemain.start_reload()
		return
	if pilih != "pisau" or jarak < 2.2:
		tembakan += 1
		pemain.shoot()


func arah_elak() -> Vector3:
	_elak_semua = true
	var e: Vector3 = super()
	_elak_semua = false
	if e != Vector3.ZERO or d3 == null or not is_instance_valid(d3) or tree_.paused or pemain.kunci_gerak or not pemain.alive:
		return e
	var p: Vector3 = kaki()
	if d3.bos != null and is_instance_valid(d3.bos) and not d3.bos.mati:
		return _elak_bos(p)
	_cari -= 1
	if _cari <= 0 or _target == null or not is_instance_valid(_target) or not _target.hidup():
		_cari = 10
		_target = null
		var dekat := JARAK_LIHAT
		for m: Node3D in _musuh():
			var j: float = m.global_position.distance_to(p)
			if j < dekat and absf(m.global_position.y - p.y) < 2.5 and _tampak(_bidikan(m)):
				dekat = j
				_target = m
	if _target == null:
		if int(k.s["mag"][k.s["pakai"]] if k.s["pakai"] != "pisau" else 9) < 4 and pemain.reloading <= 0.0 and k.bisa_isi():
			pemain.start_reload()
		return Vector3.ZERO
	var rel: Vector3 = p - _target.global_position
	rel.y = 0.0
	_tembak_ke(_bidikan(_target), rel.length())
	var u: Vector3 = rel.normalized() if rel.length() > 0.05 else Vector3.BACK
	if k.s["pakai"] == "pisau" and rel.length() > 1.6:
		return -u
	if rel.length() < 4.5:                              # mundur sambil menembak; menyamping bila punggung tertutup
		for a: float in [0.0, 0.7, -0.7, 1.5, -1.5]:
			var v: Vector3 = u.rotated(Vector3.UP, a)
			if kapsul_bebas(p + v * 0.8):
				return v
	return u.cross(Vector3.UP) * 0.01


func _elak_bos(p: Vector3) -> Vector3:
	var b: Node3D = d3.bos
	if b.terbuka > 0.0 and b.tahap > 1:
		var inti: Vector3 = b.to_global(Vector3(0, 1.92, -1.1))
		if _tampak(inti):
			_tembak_ke(inti, p.distance_to(b.global_position))
	var s: Dictionary = b._serang
	if s.is_empty():
		return Vector3.ZERO
	if s["jenis"] == "hantam":
		var rel: Vector3 = p - s["pos"]
		rel.y = 0.0
		if rel.length() > b.JARI_HANTAM + 0.4:
			return Vector3.ZERO
		return _bebas(p, rel.normalized() if rel.length() > 0.1 else (p - b.global_position).normalized().cross(Vector3.UP))
	var r: Vector3 = p - b.global_position
	r.y = 0.0
	var lat: Vector3 = r - s["arah"] * r.dot(s["arah"])
	if lat.length() > b.LEBAR_SAPU / 2.0 + 0.6:
		return Vector3.ZERO
	return _bebas(p, lat.normalized() if lat.length() > 0.1 else (s["arah"] as Vector3).cross(Vector3.UP))


func _bebas(p: Vector3, u: Vector3) -> Vector3:
	for a: float in [0.0, 0.6, -0.6, 1.2, -1.2, 2.0, -2.0, PI]:
		var v: Vector3 = u.rotated(Vector3.UP, a)
		if kapsul_bebas(p + v * 0.9) and kapsul_bebas(p + v * 1.8):
			return v
	return u


var _diam_t := 0.0
var _diam_p := Vector3.INF


var _luka_dari := 100.0


func rawat_diri(dt: float) -> void:
	if sesi.hp < _luka_dari - 5.0:
		catat("    luka %d -> %d di %s dekat %s" % [int(_luka_dari), int(sesi.hp), d3.ruang, str(d3.semua_musuh().filter(func(m: Node3D) -> bool: return m.global_position.distance_to(kaki()) < 6.0).map(func(m: Node3D) -> String: return str(m.id))) + (" BOS%s" % str(d3.bos._serang.get("jenis", "-")) if d3.bos != null else "")])
	_luka_dari = sesi.hp
	_diam_t += dt
	if _diam_p == Vector3.INF or kaki().distance_to(_diam_p) > 3.0:
		_diam_p = kaki()
		_diam_t = 0.0
	elif _diam_t > 25.0:
		_diam_t = -60.0
		var mm: Array = []
		for x: Node3D in d3.semua_musuh():
			mm.append("%s st%d hp%d %.1fm" % [str(x.get("id")), int(x.get("st") if x.get("st") != null else x.get("state")), int(x.get("hp")), x.global_position.distance_to(kaki())])
		catat("    diam 25 dtk di %s %s: target=%s musuh=%s mag=%s tas=%s hp=%d" % [d3.ruang, str(kaki()), str(_target.get("id")) if _target != null and is_instance_valid(_target) else "-", str(mm), str(k.s["mag"]),
			str((k.s["tas"] as Array).map(func(y: Dictionary) -> String: return "%s:%d" % [y["id"], y["n"]])), int(sesi.hp)])
	_perban_t -= dt
	if _pos_lalu != Vector3.INF and kaki().distance_to(_pos_lalu) < 1.0:
		jalan_m += kaki().distance_to(_pos_lalu)
	_pos_lalu = kaki()
	if _perban_t <= 0.0 and sesi.hp < 55.0 and not mati_flag and k != null and (k.punya("perban") or k.punya("p3k")):
		_perban_t = 1.6
		jumlah_perban += 1
		pemain.use_bandage()


# ------------------------------------------------------------------ zona, panel, lift
func tombol(teks: String) -> bool:
	if hud._modal_root == null:
		return false
	for b: Button in hud._modal_root.find_children("*", "Button", true, false):
		if b.text == teks and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit()
			await tree_.process_frame
			return true
	catat("  tombol tidak ada: " + teks)
	return false


## Titik tujuan yang tidak bisa difokus dengan pandangan mendatar setinggi mata dan bidikan meleset: penyebab pemain mentok.
var buntu: Array = []
var dibidik := 0


func bidik_manusia(titik: String, z: Dictionary) -> void:
	if ida.titik_tujuan() != titik or mati_flag:
		return
	dibidik += 1
	var salah := 0
	for sudut: float in [-16.0, 0.0, 16.0]:
		var arah: Vector3 = ((z["look"] as Vector3) - kaki()) * Vector3(1, 0, 1)
		if arah.length() < 0.15:
			break
		hadap_ke(kaki() + arah.rotated(Vector3.UP, deg_to_rad(sudut)))
		await frames(3)
		if not fokus_ok(titik):
			salah += 1
	if salah > 1:
		buntu.append(titik)
		catat("BIDIKAN KASAR GAGAL %s: fokus=%s look=%s kaki=%s" % [titik, ida.fokus_titik(), str(z["look"]), str(kaki())])
	hadap_ke(z["look"], z["look"])
	await frames(4)


## Pintu terbuka sendiri: cukup berjalan ke depannya, di sisi yang bisa dicapai.
func ke_pintu(n: String) -> bool:
	for coba in 4:
		if mati_flag or k.pintu_terbuka(n):
			break
		if n != d3.BAWAH:
			await ke_sayap(K3Denah.sayap(_ruang_dari(n)))
		await jalan_ke(NavigationServer3D.map_get_closest_point(peta_nav(), d3.muka_pintu(n, k.terjangkau(d3._ruang_penuh(kaki())))), 0.6, {"batas": 240.0})
		await detik(0.6)
	return k.pintu_terbuka(n)


func pakai(n: String) -> bool:
	if n.begins_with("D_"):
		return not k.pintu_terbuka(n) and await ke_pintu(n)
	for coba in 6:
		if mati_flag or not ida.zona.has("K3:" + n):
			return false
		await ke_sayap(K3Denah.sayap(_ruang_dari(n)))
		if mati_flag or not ida.zona.has("K3:" + n):
			return false
		var r: Dictionary = await langkah("K3:" + n, "", {"batas": 240.0})
		if r["ok"]:
			await bertahan()
			return true
		if str(r.get("tahap", "")) == "selesai" and bool(r["hasil"].get("ok", false)):
			continue                                        # tekanan tidak masuk: tekan lagi seperti pemain
		if str(r.get("tahap", "")) == "selesai":
			return false
		var mm: Array = []
		for x: Node3D in _musuh():
			mm.append("%s st%d hp%d %.1fm" % [x.name if x.get("id") == null else str(x.get("id")), int(x.get("st") if x.get("st") != null else x.get("state")), int(x.get("hp")), x.global_position.distance_to(kaki())])
		catat("    keadaan: %s di %s %s target=%s musuh=%s tas=%s mag=%s hp=%d pintu=%s" % [n, d3.ruang, str(kaki()), str(_target.get("id")) if _target != null and is_instance_valid(_target) else "-", str(mm),
			str((k.s["tas"] as Array).map(func(y: Dictionary) -> String: return "%s:%d" % [y["id"], y["n"]])), str(k.s["mag"]), int(sesi.hp), str(d3.pintu.keys().filter(func(q: String) -> bool: return not k.pintu_terbuka(q)))])
		await detik(0.6)
	return false


## Mesin sedang berjalan: tetap di dekatnya dan bertarung sampai selesai.
func bertahan() -> void:
	while d3 != null and is_instance_valid(d3) and not d3.tahan.is_empty() and not mati_flag:
		var p: Vector3 = d3.penanda[d3.tahan["n"]].global_position
		if kaki().distance_to(p) > 9.0:
			await jalan_ke(NavigationServer3D.map_get_closest_point(peta_nav(), p), 2.5, {"batas": 6.0})
		await detik(0.5)


## Mendekati sarang tujuan sampai terlihat, lalu menembaknya.
func hancurkan(tid: String) -> void:
	await ke_sayap({"K18": "H", "K19": "R", "K20": "M"}[tid])
	var p: Vector3 = d3.sasaran(tid)
	if p == Vector3.INF or mati_flag:
		return
	for v: Vector3 in [Vector3.ZERO, Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 2), Vector3(0, 0, -2)]:      # mencari sisi yang tidak terhalang perabot
		await jalan_ke(NavigationServer3D.map_get_closest_point(peta_nav(), p + v), 1.9 if v == Vector3.ZERO else 0.6, {"batas": 60.0})
		await detik(2.5)
		if d3.sasaran(tid) != p or mati_flag:
			return
	catat("    sarang %s belum pecah: pemain %s sarang %s ada=%s" % [tid, str(kaki()), str(p), str(d3.sarang.keys())])


func _ruang_dari(n: String) -> String:
	var b := n.split("_")
	if n.begins_with("D_"):
		for x: String in [b[1], b[2]]:
			if K3Denah.sayap(x) != "":
				return x
	return b[1] if n[0] in ["P", "L", "S"] else b[2]


func ke_sayap(w: String) -> void:
	var l: Vector3 = d3.lewat_lift(w)
	if l == Vector3.INF:
		return
	if d3.jalur_bawah(w):
		await pakai(d3.BAWAH)
		return
	var asal := "LFH" if d3.sayap_pemain() in ["", "H"] else "LF" + str(d3.sayap_pemain())
	var tuju := "LFH" if w in ["", "H"] else "LF" + w
	if tuju == asal or not k.lantai_boleh(tuju) or not ida.zona.has("K3:K_LIFT_" + asal):
		return
	for i in 3:                                         # lift berputar bila pemain ingin ke lantai selain tujuan
		var di: String = d3.ruang if d3.ruang.begins_with("LF") else asal
		if di == tuju or mati_flag:
			return
		var r: Dictionary = await langkah("K3:K_LIFT_" + di, "", {"batas": 240.0})
		if not r["ok"]:
			return
		await detik(3.2)
		catat("  LIFT %s -> %s" % [di, d3.ruang])


func tutup() -> void:
	while hud.is_modal() and not mati_flag:
		hud.tutup_atas()
		await tree_.process_frame


## Isi ulang di ruang aman sayap ini bila persediaan menipis.
func ke_peti() -> void:
	if k.daya_tembak() > 260.0 and sesi.hp > 40.0:
		return
	var n: String = {"H": "K_PETI_H02", "R": "K_PETI_R05", "M": "K_PETI_M03"}.get(K3Denah.sayap(d3.ruang), "")
	if n != "" and k.terjangkau(d3.ruang).has(_ruang_dari(n)) and await pakai(n):
		await pakai(n.replace("PETI", "LOG"))


# ------------------------------------------------------------------ penyelesai kampanye
## Daftar yang bisa dikerjakan sekarang di sayap mana pun yang terjangkau, tanpa membuka jawaban tujuan lebih dulu.
func pekerjaan() -> Array:
	var r := {}
	for a: String in ["A02"] + ([d3.ruang] if d3.ruang != "" else []) + (["B05"] if d3.ruang.begins_with("R") or (sesi.S["barang"] as Dictionary)["koper"] == "B04_dudukan" else []):
		for q: String in k.terjangkau(a, true):
			if K3Denah.sayap(q) != "":
				r[q] = true
	var a: Array = []
	for z: String in ida.zona.keys() + d3.pintu.keys().map(func(x: String) -> String: return "K3:" + x):
		if not z.begins_with("K3:"):
			continue
		var n: String = z.substr(3)
		if n.begins_with("D_"):
			var p: Dictionary = D.PINTU[n]
			if k.pintu_terbuka(n) or p["cara"] == "fakta" or (p["cara"] == "kunci" and not k.punya(p["kunci"])):
				continue
			var sisi: Array = [p["a"], p["b"]].filter(func(x: String) -> bool: return p["cara"] != "palang" or k.sisi_palang(n, x))
			if not k.palang_bebas(n):
				continue
			if n == "D_M01_M06" and sesi.tujuan_id != "K15":
				continue
			if sisi.any(func(x: String) -> bool: return r.has(x)) and not n in _gagal:
				a.append(n)
		elif r.has(_ruang_dari(n)) and not n in _gagal:
			if n.begins_with("P_") or (n.begins_with("L_") and k.punya("kunci_kecil")):
				a.append(n)
			elif not d3.stasiun_selesai(n) and _siap(n):
				a.append(n)
	return a


var _gagal: Array = []


func _siap(n: String) -> bool:
	if n.begins_with("K_KATUP"):
		return k.sarang_beres("R")
	if n.begins_with("K_BEBAN") or n.begins_with("K_TAKARAN") or n.begins_with("K_KETUKAN") or n.begins_with("K_TEKANAN"):
		return true
	if n.begins_with("K_BRANKAS"):
		return k.sarang_beres("H")
	if n.begins_with("K_TURBIN"):
		return k.sarang_beres("M") and k.punya("sabuk") and k.punya("pelumas")
	return false


func kerjakan(n: String) -> bool:
	if n.begins_with("K_KATUP"):
		for x: String in ["K_KATUP3_R04", "K_KATUP1_R04", "K_KATUP2_R04"]:
			if not k.fakta("kolam_surut") and not await pakai(x):
				return false
		return k.fakta("kolam_surut")
	var ada := await pakai(n)
	if hud.is_modal():
		await detik_nyata_baca()
	await tutup()
	return ada


func detik_nyata_baca() -> void:
	for i in 4:
		await tree_.process_frame


func bos() -> bool:
	if not await pakai("D_M01_M06") and not k.pintu_terbuka("D_M01_M06"):
		return false
	var t0 := 0
	while not k.fakta("induk_mati") and not mati_flag and t0 < 400:
		t0 += 1
		if d3.bos == null:
			await jalan_ke(d3.penanda["K_UAP1_M06"].global_position, 1.0, {"batas": 40.0})
			continue
		if d3.bos.tahap == 1:
			for n: String in ["K_UAP1_M06", "K_UAP2_M06", "K_UAP3_M06"]:
				if ida.zona.has("K3:" + n) and not mati_flag:
					await pakai(n)
		else:
			var b: Node3D = d3.bos
			var depan: Vector3 = b.to_global(Vector3(0, 0, -7.0))
			if kaki().distance_to(depan) > 3.5 and b._serang.is_empty():
				await jalan_ke(NavigationServer3D.map_get_closest_point(peta_nav(), depan), 1.5, {"batas": 4.0})
			for m in d3.lepas.keys():
				if b._serang.is_empty():
					await jalan_ke(d3.lepas[m]["pos"], 1.0, {"batas": 8.0})
					break
			await detik(0.4)
	return k.fakta("induk_mati")
