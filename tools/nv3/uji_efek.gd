extends "res://tools/nv3/test_dunia3.gd"
## Uji efek visual kampanye; dengan jendela juga memotret tiap efek.
##   NV2_SAVE_DIR=<folder> godot --headless --path . --script res://tools/nv3/uji_efek.gd
##   NV2_SAVE_DIR=<folder> godot --path . --resolution 1280x720 --script res://tools/nv3/uji_efek.gd -- foto=<folder>
var folder := ""
var e: K3Efek


func _run() -> void:
	seed(7)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("foto="):
			folder = a.substr(5)
	await mulai()
	e = d.efek
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if folder != "":
		process_frame.connect(func() -> void:          # jendela uji yang kehilangan fokus tidak boleh menjeda permainan
			while is_instance_valid(m) and m.hud.panel_atas() != "":
				m.hud.tutup_atas())
	await tik(40)
	cek(e != null, "K3Efek terpasang")
	cek(e.get_child_count() > 8, "kumpulan partikel terbentuk")
	for n: String in ["efek_asap", "efek_nyala", "efek_bekas", "efek_bekas_n", "efek_urat"]:
		cek(ResourceLoader.exists(K3Efek.DIR + n + ".png"), "lembar " + n)
	cek(e._jaring().size() == 3, "tiga jaring benda jatuh")
	tanpa_musuh()
	for m_: Node in d.semua_musuh():
		m_.queue_free()
	await tik(3)
	var simpul: int = e.get_child_count()
	var anak_dunia: int = d.get_child_count()
	await u_senjata()
	cek(e.get_child_count() == simpul, "tidak ada simpul efek baru saat menembak")
	await u_makhluk()
	await u_suasana()
	await u_mesin()
	await u_bos_efek()
	cek(e.get_child_count() == simpul, "jumlah simpul efek tetap")
	await u_alur()
	cek(e.get_child_count() == simpul, "jumlah simpul efek tetap sesudah alur permainan")
	m.hud.opsi["kilat_kurang"] = true
	await tik(20)
	cek(e.kurangi_kilat, "opsi kurangi kilatan diteruskan")
	m.hud.opsi["kilat_kurang"] = false
	e.bersihkan()
	await tik(2)
	cek((e.keadaan()["hidup"] as Array).is_empty() and e.keadaan()["pancar"] == 0 and e.keadaan()["tanda"] == 0, "bersihkan menghapus efek sesaat")
	print("RINGKASAN uji_efek: LULUS=%d GAGAL=%d (simpul efek %d, slot %d, anak dunia %d)" % [lulus, gagal, simpul, e.keadaan()["slot"], anak_dunia])
	quit(1 if gagal > 0 else 0)


func foto(n: String) -> void:
	if folder == "":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(folder + "/" + n + ".jpg", 0.9)


func jeda(dtk: float) -> void:
	await create_timer(dtk, false).timeout


func hidup_(grup: String) -> bool:
	return grup in (e.keadaan()["hidup"] as Array)


## Berdiri di ruang `r`, menghadap dinding terdekat dari tengah ruang pada jarak `jarak`.
func ke_dinding(r: String, jarak: float, turun := 0.0) -> Vector3:
	var kotak_: AABB = K3Efek.kotak_ruang(r)
	var p := kotak_.get_center()
	p.y = kotak_.position.y + 1.3
	var ruang_: PhysicsDirectSpaceState3D = m.pemain.get_world_3d().direct_space_state
	var terbaik := {}
	for i in 8:
		var a := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
		var h: Dictionary = ruang_.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + a * 30.0, 1))
		if not h.is_empty() and absf(h.normal.y) < 0.2 and (terbaik.is_empty() or p.distance_to(h.position) > p.distance_to(terbaik.position)):
			terbaik = h
	if terbaik.is_empty():
		return Vector3.ZERO
	var kaki: Vector3 = terbaik.position + terbaik.normal * jarak
	kaki.y = kotak_.position.y
	m.pemain.taruh_di_kaki(kaki, 0.0)
	await tik(20)
	hadap(terbaik.position - Vector3(0, turun, 0))
	await tik(10)
	return terbaik.position


func senjata(id: String) -> void:
	if id != "pisau":
		k.terima(id, 1)
		k.s["mag"][id] = k.mag_maks(id)
	k.s["pakai"] = id
	k.berubah.emit("senjata")
	await jeda(0.9)


func tembak() -> void:
	m.pemain.cooldown = 0.0
	m.pemain.healing = 0.0
	m.pemain.shoot()


func u_senjata() -> void:
	await ke_dinding("H02", 3.0)
	for id: String in ["p9", "sg4", "ar7", "tb1"]:
		await senjata(id)
		e.bersihkan()
		await tik(2)
		e.set_process(folder == "")                     # potret pada jam efek 20 dan 80 milidetik sesudah tembakan
		tembak()
		if folder == "":
			await process_frame
		if id != "tb1":
			cek(e.keadaan()["kilat"], "kilat laras " + id)
		if folder != "":
			e._process(0.02)
		await foto("tembak_%s_0" % id)
		if folder == "":
			await jeda(0.06)
		else:
			e._process(0.06)
		await foto("tembak_%s_1" % id)
		e.set_process(true)
		await jeda(0.06)
		if id in ["p9", "ar7"]:
			cek(hidup_("selongsong"), "selongsong " + id)
		if id != "tb1":
			cek(hidup_("bekas"), "bekas peluru " + id)
		else:
			cek(hidup_("asap"), "gas tombak")
		await jeda(0.5)
		if id == "sg4":
			cek(hidup_("selongsong"), "selongsong sg4 sesudah pompa")
		await foto("tembak_%s_2" % id)
	await senjata("p9")
	e.bersihkan()
	for i in 6:
		m.pemain.rotation.y += 0.05
		tembak()
		await jeda(0.3)
	m.pemain.rotation.y -= 0.15
	await jeda(1.2)
	await foto("bekas_peluru")
	for x: String in ["beton", "karang", "kaca", "air"]:
		e.bersihkan()
		var h: Vector3 = await ke_dinding("H02", 2.2)
		var n: Vector3 = (m.pemain.cam.global_position - h) * Vector3(1, 0, 1)
		var pos := h
		if x == "air":
			pos = m.pemain.kaki() - m.pemain.global_basis.z * 1.6 + Vector3(0, 0.01, 0)
			hadap(pos)
			n = Vector3.UP
		e.peluru_kena(pos, n.normalized(), x)
		await jeda(0.12)
		cek(hidup_("asap"), "kena " + x)
		await foto("kena_" + x)
	await senjata("pisau")
	e.bersihkan()
	await ke_dinding("H02", 0.8)
	tembak()
	await jeda(0.1)
	cek(hidup_("bekas"), "goresan pisau")
	await foto("kena_pisau")


func u_makhluk() -> void:
	await ke_dinding("H02", 5.0, 0.3)
	await senjata("p9")
	var depan: Vector3 = m.pemain.kaki() - m.pemain.global_basis.z * 2.6
	var x: K3Makhluk = d._munculkan("G_H02_901", "awak", depan)
	x.set_physics_process(false)
	await tik(10)
	hadap(x.global_position + Vector3(0, 1.1, 0))
	await tik(3)
	e.bersihkan()
	tembak()
	await jeda(0.08)
	cek(hidup_("asap"), "darah makhluk")
	await foto("darah_0")
	await jeda(0.35)
	await foto("darah_1")
	x.hit(x.global_position + Vector3(0, 1.0, 0), 9999.0, m.pemain)
	await jeda(0.15)
	cek(hidup_("daging"), "potongan saat mati")
	await foto("mati_0")
	await jeda(1.6)
	hadap(x.global_position + Vector3(0, 0.3, 0))
	await tik(3)
	await foto("mati_1")
	e.bersihkan()
	d.lukai(x, 5.0)
	hadap(m.pemain.kaki() - m.pemain.global_basis.z * 0.8)
	await jeda(0.9)
	cek(hidup_("bekas"), "noda darah pemain")
	await foto("luka_pemain")
	x.queue_free()
	# sarang
	var s := K3Sarang.new()
	s.id = "N_H01_1"
	s.dunia = d
	await ke_dinding("H02", 5.0, 0.6)
	d.add_child(s)
	s.global_position = m.pemain.kaki() - m.pemain.global_basis.z * 2.8
	s.set_physics_process(false)
	await jeda(0.8)
	s._model.scale = Vector3.ONE
	hadap(s.global_position + Vector3(0, 0.5, 0))
	await tik(3)
	e.bersihkan()
	s.hit(s.global_position + Vector3(0, 0.5, 0), 1.0, m.pemain)
	await jeda(0.1)
	await foto("sarang_kena")
	s.hit(s.global_position + Vector3(0, 0.5, 0), 9999.0, m.pemain)
	await jeda(0.12)
	cek(hidup_("daging"), "sarang pecah")
	await foto("sarang_pecah_0")
	await jeda(0.6)
	await foto("sarang_pecah_1")
	s.queue_free()
	await senjata("p9")


func u_suasana() -> void:
	for r: String in ["M01", "R01", "H01", "C01"]:
		e.bersihkan()
		e.hapus_suasana()
		await ke_dinding(r, 4.0)
		await jeda(1.6)
		cek(d.efek.ruang == r, "suasana " + r + " (dapat '%s')" % d.efek.ruang)
		await foto("suasana_" + r)
		for i in mini(2, (e._titik_uap.get(r, []) as Array).size()):
			var x: Array = e._titik_uap[r][i]
			var kt: AABB = K3Efek.kotak_ruang(r).grow(-0.5)
			var panjang := Vector3.RIGHT if kt.size.x > kt.size.z else Vector3.BACK
			var ke: Vector3 = x[0] + (x[1] as Vector3) * 0.9 + panjang * (2.2 if (x[0] as Vector3).dot(panjang) < kt.get_center().dot(panjang) else -2.2)
			ke = Vector3(clampf(ke.x, kt.position.x, kt.end.x), K3Efek.kotak_ruang(r).position.y, clampf(ke.z, kt.position.z, kt.end.z))
			m.pemain.taruh_di_kaki(ke, 0.0)
			await tik(10)
			hadap(x[0])
			await jeda(1.0)
			await foto("uap_%s_%d" % [r, i])
		for x: Array in e._titik_uap.get(r, []):
			var q: Vector3 = (x[0] as Vector3) + (x[1] as Vector3) * 0.1
			cek(e._sinar(Vector3(q.x, K3Efek.kotak_ruang(r).position.y + 1.5, q.z), q).is_empty(), "bocoran %s terlihat dari ruang" % r)
		print("uap ", r, " ", (e._titik_uap.get(r, []) as Array).size(), " ", e._titik_uap.get(r, []))


func u_mesin() -> void:
	e.bersihkan()
	for x: Array in [["listrik", "K_BEBAN"], ["mesin", "K_TURBIN"], ["uap_katup", "K_KATUP"], ["ambil", "P_"]]:
		var n := ""
		for p: String in d.penanda:
			if p.begins_with(x[1]):
				n = p
				break
		if n == "":
			continue
		var mk: Marker3D = d.penanda[n]
		var st: Vector3 = d._v3(mk, "stand", mk.global_position)
		var mundur: Vector3 = st + (st - mk.global_position) * Vector3(1, 0, 1) * 0.5
		m.pemain.taruh_di_kaki(mundur, 0.0)
		await tik(20)
		hadap(mk.global_position)
		await tik(5)
		e.set_process(folder == "")                     # jam efek dibekukan supaya potretnya tidak bergantung laju bingkai
		e.bersihkan()
		match x[0]:
			"listrik": e.percik_listrik(d._muka(n, 0.12))
			"mesin": e.mesin_hidup(d._muka(n, 0.2))
			"uap_katup": e.uap(d._muka(n, 0.12), Vector3(0, 0.35, 0) + d._arah_muka(n), 1.1)
			"ambil": e.ambil(mk.global_position + Vector3(0, 0.1, 0), d._warna_ambil("p9"))
		if folder == "":
			await jeda(0.1 if x[0] in ["listrik", "ambil"] else 0.45)
		else:
			e._process(0.04 if x[0] == "listrik" else (0.2 if x[0] == "ambil" else 0.45))
		cek(not (e.keadaan()["hidup"] as Array).is_empty(), x[0])
		await foto(x[0])
		e.set_process(true)
	e.bersihkan()
	await ke_dinding("H02", 4.0, 0.5)
	var p: Vector3 = m.pemain.kaki() - m.pemain.global_basis.z * 2.4
	e.karang_runtuh(p + Vector3(0, 1.2, 0))
	await jeda(0.2)
	await foto("karang_runtuh")
	e.bersihkan()
	e.debu(p + Vector3(0, 2.4, 0))
	await jeda(0.4)
	await foto("debu")


func u_bos_efek() -> void:
	tanpa_musuh()
	d.muat_ulang()
	k.terima("kunci_aki", 1)
	k.s["pintu"].append("D_M01_M06")
	d._pada_berubah("pintu")
	m.pemain.taruh_di_kaki(d.pintu["D_M01_M06"]["asal"] + Vector3(-5.0, 0, 0))
	await tik(40)
	var b: Node3D = d.bos
	cek(b != null, "Induk bangun")
	if b == null:
		return
	hadap(b.global_position + Vector3(0, 1.0, 0))
	for i in 600:
		await physics_frame
		if not b._serang.is_empty() and b._serang["t"] > float(b._serang["lama"]) * 0.75:
			break
	cek(e.keadaan()["tanda"] > 0, "tanda serangan di lantai")
	await foto("bos_tanda")
	var kepala_x: float = m.pemain.head.rotation.x
	m.pemain.head.rotation.x = -1.05
	await tik(2)
	await foto("bos_tanda_bawah")
	m.pemain.head.rotation.x = kepala_x
	for i in 200:
		await physics_frame
		if b._serang.is_empty():
			break
	m.sesi.hp = 100.0
	await jeda(0.15)
	await foto("bos_hantam")
	m.pemain.head.rotation.x = -0.7
	await jeda(0.1)
	await foto("bos_hantam_bawah")
	b._mulai("sapu")
	await jeda(float(b._serang["lama"]) * 0.7)
	await foto("bos_tanda_sapu")
	b.kena_uap(d.penanda[d.penanda.keys().filter(func(n: String) -> bool: return n.begins_with("K_UAP"))[0]].global_position)
	await jeda(0.5)
	cek(e.keadaan()["pancar"] > 0, "inti berpijar")
	hadap(b.global_position + Vector3(0, 1.7, 0))
	await tik(3)
	await foto("bos_inti")
	b.tahap = 2
	b.terbuka = 3.0
	b.kena(b.global_position + Vector3(0, 1.9, 0), 10.0, true)
	await jeda(0.1)
	await foto("bos_kena_inti")
	b.kena(b.global_position + Vector3(0, 1.9, 0), 99999.0, true)
	await jeda(0.3)
	await foto("bos_mati_0")
	await jeda(0.5)
	cek(e.keadaan()["tanda"] == 0, "tanda hilang saat Induk mati")
	await foto("bos_mati")


## Efek yang dipicu jalur permainan sebenarnya (interaksi, pintu, kerusakan, tembakan), bukan dengan memanggil K3Efek.
func u_alur() -> void:
	m.sesi.autosimpan = false
	m.hud.tutup_semua()
	m.pemain.taruh_di_kaki(d.penanda["T_H02"].global_position)   # keluar dari M06 supaya Induk tidak bangun lagi
	await tik(10)
	d.muat_ulang()
	tanpa_musuh()
	m.sesi.hp = 100.0
	k.s["kap"] = 99
	await tik(10)
	# ambil benda dan loker
	for awalan: String in ["P_H", "L_"]:
		var n := ""
		for p: String in d.penanda:
			if p.begins_with(awalan) and d.ida.zona.has("K3:" + p):
				n = p
				break
		if n == "":
			print("lewati ", awalan)
			continue
		if awalan == "L_":
			k.terima("kunci_kecil", 1)
		await coba(n, "nyala", awalan)
		m.hud.tutup_semua()
	e.bersihkan()
	d.jatuhkan(m.pemain.kaki() + Vector3(1.2, 0, 0), "peluru_p9", 3)
	await jeda(0.55)
	cek(hidup_("nyala"), "kilap jatuhan yang ditarik")
	# stasiun
	k.s["tas"] = (k.s["tas"] as Array).filter(func(x: Dictionary) -> bool: return x["id"] != "peluru_p9")
	await coba("K_PETI", "nyala", "peti")
	await coba("K_LOG", "nyala", "catat simpanan")
	k._set_fakta("daya_klinik")
	d.segarkan()
	k.terima("sekering", 1)
	await coba("K_SEKERING", "nyala", "sekering")
	k._set_fakta("induk_mati")
	d.segarkan()
	await coba("K_AKUMULATOR", "nyala", "akumulator")
	k._set_fakta("pelarut_jadi")
	d.segarkan()
	await coba("K_KATUP", "asap", "katup")
	k.s["fakta"].erase("daya_klinik")
	d.segarkan()
	await coba("K_BEBAN", "", "bertahan mulai")
	e.bersihkan()
	var berpercik := false
	for i in 240:                                   # percik hanya hidup sesaat, tiap 1,6 sampai 2,8 detik
		await physics_frame
		berpercik = berpercik or hidup_("nyala")
	cek(berpercik, "percik selama bertahan")
	e.bersihkan()
	await tuntaskan()
	await tik(2)
	cek(hidup_("nyala"), "percik saat mesin menyala")
	d._antre_serbu.clear()
	for x: Node in d.semua_musuh():
		x.queue_free()
	m.sesi.hp = 100.0
	# pintu karang dan palang
	for x: Array in [["D_R01_R04", "a", "daging"], ["D_H05_H06", "sisi", "asap"]]:
		var p: Dictionary = D.PINTU[x[0]]
		var r: Dictionary = d.pintu[x[0]]
		var mau: String = p[x[1]]
		var titik: Vector3 = r["asal"] + r["normal"] * 0.95
		if d._sisi_ruang(p, titik) != mau:
			titik = r["asal"] - r["normal"] * 0.95
		if p["cara"] == "kunci":
			k.terima(p["kunci"], 1)
		e.bersihkan()
		m.pemain.taruh_di_kaki(titik)
		await jeda(0.45)
		cek(k.pintu_terbuka(x[0]) and hidup_(x[2]), "pintu " + x[0])
	# pintu berat
	k.terima("kunci_aki", 1)
	k.s["pintu"].append("D_M01_M06")
	d._pada_berubah("pintu")
	var rb: Dictionary = d.pintu["D_M01_M06"]
	rb["buka"] = 0.0
	var sisi: Vector3 = rb["asal"] + rb["normal"] * 1.2
	if d._sisi_ruang(D.PINTU["D_M01_M06"], sisi) != "M01":
		sisi = rb["asal"] - rb["normal"] * 1.2
	e.bersihkan()
	m.pemain.taruh_di_kaki(sisi)
	await jeda(0.45)
	cek(hidup_("asap"), "debu pintu berat")
	# kerusakan dari sumber mana pun
	await ke_dinding("H02", 3.0)
	m.sesi.hp = 100.0
	d._hp_lalu = 100.0
	e.bersihkan()
	m.sesi._lindung = 0.0
	cek(m.sesi.terima_kerusakan(10.0, "uji"), "kerusakan diterima")
	await tik(3)
	cek(hidup_("asap"), "darah pemain dari kerusakan sesi")
	m.sesi.hp = 100.0
	d._hp_lalu = 100.0
	# makhluk dek lama
	var lama: Array = []
	await ke_dinding("H02", 5.0, 0.3)
	for sid: String in m.ancaman.slots:
		m.ancaman._pasang_node(sid, m.pemain.kaki() - m.pemain.global_basis.z * 2.2)
		lama = [m.ancaman.slots[sid].node]
		break
	cek(not lama.is_empty() and lama[0] != null, "monster dek lama dimunculkan")
	for mv: Node3D in lama:
		await ke_dinding("H02", 5.0, 0.3)
		mv.set_physics_process(false)                  # mematikan proses simpul akan membuang kolisinya juga
		mv.set_process(false)
		mv.global_position = m.pemain.kaki() - m.pemain.global_basis.z * 2.2
		mv.visible = true
		await tik(5)
		hadap(mv.global_position + Vector3(0, 0.9, 0))
		await tik(3)
		await senjata("p9")
		var q := PhysicsRayQueryParameters3D.create(m.pemain.cam.global_position, m.pemain.cam.global_position - m.pemain.cam.global_basis.z * 8.0, 5)
		q.exclude = [m.pemain.get_rid()]
		var kena: Dictionary = m.pemain.get_world_3d().direct_space_state.intersect_ray(q)
		if kena.get("collider") != mv:
			cek(false, "sinar mengenai monster dek lama, bukan %s" % str(kena.get("collider")))
			continue
		e.bersihkan()
		tembak()
		await tik(2)
		cek(hidup_("nyala" if mv.tak_terkalahkan else "asap"), "kena monster dek lama (%s)" % mv.kind)
		await foto("darah_dek_lama")
		mv.tak_terkalahkan = true
		e.bersihkan()
		tembak()
		await tik(2)
		cek(hidup_("nyala"), "monster kebal memantulkan peluru")
		mv.tak_terkalahkan = false
		e.bersihkan()
		mv.die()
		await tik(5)
		cek(hidup_("daging"), "potongan saat monster dek lama mati")
	# zirah Penyelam Berat dari depan
	await ke_dinding("H02", 5.0, 0.3)
	await senjata("p9")
	var z: K3Makhluk = d._munculkan("G_H02_902", "selam_berat", m.pemain.kaki() - m.pemain.global_basis.z * 2.6)
	z.set_physics_process(false)
	await tik(10)
	var ke: Vector3 = m.pemain.global_position - z.global_position
	z.rotation.y = atan2(-ke.x, -ke.z)
	hadap(z.global_position + Vector3(0, 1.2, 0))
	await tik(3)
	e.set_process(folder == "")
	e.bersihkan()
	tembak()
	if folder == "":
		await jeda(0.05)
	else:
		e._process(0.04)
	cek(hidup_("nyala"), "percik zirah Penyelam Berat")
	await foto("zirah")
	e.set_process(true)
	z.queue_free()
	# uap bahaya C01
	if runtime_uap():
		e.bersihkan()
		var celah: Array = m.runtime._uap_sweeps()
		var p: Vector3 = (celah[0] as Node3D).global_position
		m.pemain.taruh_di_kaki(Vector3(p.x + 4.0, K3Efek.kotak_ruang("C01").position.y + 2.0, p.z))
		var ada := false
		for i in 900:
			await physics_frame
			if m.runtime.uap_fase(0)["fase"] == "semburan":
				ada = true
				break
		e.bersihkan()
		await jeda(0.5)
		cek(ada and hidup_("asap"), "semburan uap C01 (%d celah)" % celah.size())
		if ada:
			hadap(p)
			await tik(3)
			await foto("uap_c01")
		m.runtime.mech["UAP_C01"]["target"] = "off"
	# muat ulang membersihkan
	e.peluru_kena(m.pemain.kaki(), Vector3.UP, "logam")
	d.muat_ulang()
	await tik(2)
	cek((e.keadaan()["hidup"] as Array).is_empty(), "muat ulang membersihkan efek sesaat")


func runtime_uap() -> bool:
	if not m.runtime.mech.has("UAP_C01"):
		print("lewati uap C01: mekanisme tidak ada")
		return false
	m.runtime.mech["UAP_C01"]["target"] = "on"
	return m.runtime.uap_aktif() and not (m.runtime._uap_sweeps() as Array).is_empty()


## Tekan stasiun lewat interaksi asli lalu periksa kelompok partikelnya.
func coba(awalan: String, grup: String, nama: String) -> void:
	var n := awalan
	if not d.penanda.has(n):
		for p: String in d.penanda:
			if p.begins_with(awalan) and d.ida.zona.has("K3:" + p):
				n = p
				break
	if not d.penanda.has(n):
		print("lewati ", nama, ": penanda tidak ada")
		return
	for x: Node in d.semua_musuh():
		x.queue_free()
	ke(n)
	await tik(25)
	hadap(d.ida.zona.get("K3:" + n, {"look": d.penanda[n].global_position})["look"])
	await tik(2)
	e.bersihkan()
	var r: Dictionary = m.ida.tekan_sekali() if m.ida.fokus_titik() == "K3:" + n else {"ok": false, "alasan": "fokus " + m.ida.fokus_titik()}
	cek(r["ok"], "interaksi %s (%s): %s" % [nama, n, str(r.get("alasan", ""))])
	await tik(2)
	if grup != "":
		cek(hidup_(grup), "efek " + nama)
