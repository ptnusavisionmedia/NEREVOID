extends SceneTree
## Uji dunia kampanye V3 dengan pemain, fisika, dan interaksi nyata. Bawaan: peta V3 asli; `kotak` = peta kotak sementara.
##   NV2_SAVE_DIR=<folder> godot --headless --path . --script res://tools/nv3/test_dunia3.gd -- [kotak] [bagian=benda,musuh,bos,...]
const D := preload("res://scripts/nv3/data_k3.gd")
const PetaUji := preload("res://tools/nv3/peta_uji.gd")
const SEMUA := ["benda", "pintu", "panel", "musuh", "pemburu", "lift", "bos", "gugur", "jaring", "ambang", "bekal"]
var lulus := 0
var gagal := 0
var m: Node
var d: K3Dunia
var k: K3Kampanye
var kotak := false


func cek(ok: bool, nama: String) -> void:
	if ok:
		lulus += 1
	else:
		gagal += 1
		print("GAGAL ", nama)


func _initialize() -> void:
	_run.call_deferred()


func tik(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	seed(7)
	Engine.max_fps = 0
	var bagian: Array = SEMUA
	for a in OS.get_cmdline_user_args():
		if a == "kotak":
			kotak = true
		elif a.begins_with("bagian="):
			bagian = Array(a.substr(7).split(","))
	for b: String in bagian:
		await mulai()
		await call("u_" + b)
		cek(bool(m.sesi.terakhir_simpan["ok"]), "simpanan sah sesudah %s: %s" % [b, str(m.sesi.terakhir_simpan.get("sebab", ""))])
		m.queue_free()
		await tik(3)
	print("RINGKASAN test_dunia3 (%s): LULUS=%d GAGAL=%d" % [",".join(PackedStringArray(bagian)), lulus, gagal])
	quit(1 if gagal > 0 else 0)


func mulai() -> void:
	m = (load("res://scenes/nv2/main_v2.tscn") as PackedScene).instantiate()
	m.tanpa_menu = true
	m.tunda_pulih = 0.0
	if kotak:
		var p: Node3D = PetaUji.buat()
		root.add_child(p)
		m.nav_override = PetaUji.navmesh(p)
		root.remove_child(p)
		m.peta_instans = p
	root.add_child(m)
	current_scene = m
	m.mulai_baru(1, true)
	d = m.dunia3
	k = m.sesi.kampanye
	m.sesi.S["insiden"] = true
	m.sesi._tambah_jurnal("J02")
	m.pemain._semua_input = false
	m.ida.pakai_input_nyata = false
	await tik(5)
	cek(d != null and not d.penanda.is_empty(), "dunia kampanye terbentuk")


func ke(n: String) -> void:
	var mk: Marker3D = d.penanda[n]
	var st: Vector3 = d._v3(mk, "stand", mk.global_position)
	m.pemain.taruh_di_kaki(st, 0.0)
	hadap(mk.global_position + Vector3(0, 0.1, 0))


func hadap(p: Vector3) -> void:
	var v: Vector3 = p - m.pemain.cam.global_position
	if Vector2(v.x, v.z).length() > 0.05:
		m.pemain.rotation.y = atan2(-v.x, -v.z)
	m.pemain.head.rotation.x = clampf(atan2(v.y, Vector2(v.x, v.z).length()), -1.4, 1.4)


## Tekan lewat jalur interaksi yang sama dengan pemain.
func pakai(n: String) -> Dictionary:
	ke(n)
	await tik(25)
	hadap(d.ida.zona.get("K3:" + n, {"look": d.penanda[n].global_position})["look"])
	await tik(2)
	var f: String = m.ida.fokus_titik()
	if f != "K3:" + n:
		return {"ok": false, "alasan": "fokus " + f}
	return m.ida.tekan_sekali()


func tanpa_musuh() -> void:
	for n: String in D.MUSUH:
		k.musuh_mati(n)


func u_benda() -> void:
	tanpa_musuh()
	k.s["kap"] = 99
	for f in ["kolam_surut", "tekanan"]:
		k._set_fakta(f)
	d.segarkan()
	for n: String in D.TARUH:
		if not d.penanda.has(n):
			cek(kotak and K3Denah.sayap(n.split("_")[1]) == "", "penanda ada " + n)
			continue
		k.s["kap"] = 99
		var r: Dictionary = await pakai(n)
		cek(r["ok"] and n in k.s["diambil"], "ambil %s: %s" % [n, str(r.get("alasan", ""))])
		if m.hud.is_modal():
			cek(m.hud.panel_atas() == "k3_catatan", "pembaca catatan")
			m.hud.tutup_atas()
			await tik(1)
	cek(k.punya("sg4") and k.punya("tb1") and k.s["pakai"] == "tb1", "senjata didapat")
	for id in ["pisau", "p9", "sg4", "tb1"]:
		k.pegang(id)
		await tik(3)
		cek(m.pemain._pegang == id, "memegang " + id)
	m.hud.buka_buku("catatan")
	cek(m.hud._daftar_jurnal().size() > 20, "catatan masuk buku")
	m.hud.tutup_semua()
	# barang jatuhan saat tas hampir penuh: sisanya tetap di lantai, saat penuh ditolak
	k.s["tas"] = [{"id": "peluru_p9", "n": 38}]
	k.s["kap"] = 1
	d.jatuhkan(m.pemain.kaki(), "peluru_p9", 6)
	var j: String = d.lepas.keys()[-1]
	cek(d.aktifkan("K3:" + j)["ok"] and k.jumlah("peluru_p9") == 40 and int(d.lepas[j]["n"]) == 4, "sisa jatuhan tertinggal")
	cek(not d.aktifkan("K3:" + j)["ok"] and d.lepas.has(j), "tas penuh ditolak")
	k.s["kap"] = 2
	cek(d.aktifkan("K3:" + j)["ok"] and not d.lepas.has(j) and k.jumlah("peluru_p9") == 44, "sisa jatuhan terambil")


func u_pintu() -> void:
	tanpa_musuh()
	d.muat_ulang()
	for n: String in d.pintu:
		var p: Dictionary = D.PINTU[n]
		var r: Dictionary = d.pintu[n]
		var a: Vector3 = r["asal"] + r["normal"] * 0.95
		var b: Vector3 = r["asal"] - r["normal"] * 0.95
		if d._sisi_ruang(p, a) != p["a"]:
			var c := a
			a = b
			b = c
		cek(d._sisi_ruang(p, a) == p["a"] and d._sisi_ruang(p, b) == p["b"], "sisi pintu " + n)
		var tutup: bool = not k.pintu_terbuka(n)
		var asal := a
		if p["cara"] == "palang":
			asal = a if p["sisi"] == p["a"] else b
			m.pemain.taruh_di_kaki(b if asal == a else a)
			await tik(20)
			hadap(r["asal"] + Vector3(0, 1.25, 0))
			await tik(2)
			var h: Dictionary = m.ida.tekan_sekali()
			cek(not h["ok"] and not k.pintu_terbuka(n), "palang menolak dari sisi lain " + n)
			await tik(20)
			if p.has("mesin"):
				cek(not k.palang_bebas(n) and k.coba_pintu(n, p["sisi"])["alasan"] == p["pesan"] and not k.pintu_terbuka(n), "palang tertahan sebelum jalurnya terbuka " + n)
				k.s["pintu"].append(n)
				k.hubungkan()
				cek(not k.pintu_terbuka(n), "simpanan lama dirapikan " + n)
				m.sesi.S["barang"]["aktuator"] = "tas"
				k.s["pintu"].append(n)
				k.hubungkan()
				cek(k.pintu_terbuka(n), "jalan pintas yang sah dipertahankan " + n)
				k.s["pintu"].erase(n)
		m.pemain.taruh_di_kaki(asal)
		await tik(30)
		hadap(r["asal"] + Vector3(0, 1.25, 0))
		await tik(2)
		if tutup:
			cek(r["buka"] == 0.0, "terkunci tetap tertutup " + n)
			if p["cara"] == "kunci":
				cek(not m.ida.tekan_sekali()["ok"], "tanpa kunci ditolak " + n)
				k.terima(p["kunci"], 1)
				await tik(20)
			elif p["cara"] == "fakta":
				if p["fakta"] == "daya_lift":
					m.sesi.autosimpan = false
					m.sesi.S["daya_dialirkan"] = true
				k._set_fakta(p["fakta"])
				d._pada_berubah("teka")
			if p["cara"] != "fakta":
				var h2: Dictionary = m.ida.tekan_sekali()
				cek(h2["ok"], "membuka %s: %s" % [n, str(h2)])
		await tik(45)
		cek(r["buka"] == 1.0 and not d.ida.zona.has("K3:" + n), "daun terbuka " + n)
		if K3Denah.sayap(p["a"]) != "" and K3Denah.sayap(p["b"]) != "" or not kotak:
			var arah: Vector3 = (r["asal"] - asal).normalized()
			m.pemain.rotation.y = atan2(-arah.x, -arah.z)
			m.pemain.gerak_uji = Vector2(0, -1)
			await tik(55)
			m.pemain.gerak_uji = Vector2.ZERO
			cek((m.pemain.kaki() - r["asal"]).dot(arah) > 0.4, "berjalan menembus ambang " + n)


func tombol(teks: String) -> bool:
	for b: Button in m.hud._modal_root.find_children("*", "Button", true, false):
		if b.text == teks and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit()
			await process_frame
			return true
	cek(false, "tombol tidak ada: " + teks)
	return false


func u_panel() -> void:
	tanpa_musuh()
	k.s["kap"] = 12
	k.terima("mesiu", 2)
	m.ui3.buka_tas()
	await process_frame
	cek(paused and m.hud.panel_atas() == "k3_tas", "tas menjeda permainan")
	m.ui3._tekan_sel(3)
	await tombol("Gabung")
	m.ui3._tekan_sel(3)
	cek(k.jumlah("mesiu") == 0 and k.jumlah("peluru_p9") == 20, "gabung di panel")
	m.hud.tutup_atas()
	cek(not paused, "tas ditutup")
	cek((await pakai("K_PETI_H02"))["ok"] and m.hud.panel_atas() == "k3_peti", "peti terbuka")
	m.hud.tutup_semua()
	for u: Array in [["K_BEBAN_H04", ["mati"], "daya_klinik"], ["K_BRANKAS_H06", ["1", "4", "0", "8", "Buka"], "brankas"],
			["K_TAKARAN_R03", [], "pelarut_jadi"], ["K_KETUKAN_H07", ["Panjang", "Pendek", "Pendek", "Panjang", "Pendek"], "ketukan"],
			["K_TEKANAN_M05", ["Tuas 1", "Tuas 1", "Tuas 2", "Tuas 2", "Tuas 2", "Tuas 3", "Tuas 3", "Tuas 3", "Tuas 3"], "tekanan"]]:
		var r: Dictionary = await pakai(u[0])
		cek(r["ok"] and m.hud.panel_atas() == "k3_teka", "panel %s: %s" % [u[0], str(r)])
		if u[0] == "K_BEBAN_H04":
			for i in [0, 1, 2, 4]:
				k.tekan_sakelar(i)
			m.ui3._isi_beban()
			await tombol("Kunci pemutus")
		elif u[0] == "K_TAKARAN_R03":
			for g in [[0, 1], [1, 2], [2, 0], [1, 2], [0, 1], [1, 2]]:
				k.tuang(g[0], g[1])
			await tombol("Ambil takaran")
		else:
			for t: String in u[1]:
				await tombol(t)
		cek(k.fakta(u[2]) and not m.hud.is_modal(), "selesai " + u[0])
		m.hud.tutup_semua()
	for n: String in ["K_KATUP3_R04", "K_KATUP1_R04", "K_KATUP2_R04"]:
		cek((await pakai(n))["ok"], "katup " + n)
	cek(k.fakta("kolam_surut"), "kolam surut lewat dunia")
	k.terima("sabuk", 1)
	k.terima("pelumas", 1)
	for i in 3:
		await pakai("K_TURBIN_M02")
		await tik(20)
	cek(k.fakta("turbin") and k.punya("segel_teknik"), "turbin lewat dunia")
	cek((await pakai("K_LOG_M03"))["ok"] and k.s["aman"] == "M03", "log menyimpan")
	for w in ["H", "R", "M"]:
		m.hud._deck_peta = w
		m.hud.buka_buku("peta")
		await process_frame
		m.hud.tutup_semua()


func satu_musuh(n: String, jarak: float) -> K3Makhluk:
	m.pemain.taruh_di_kaki(d.penanda[n].global_position + Vector3(0, 0, jarak))
	d.ruang = K3Denah.ruang_di(m.pemain.kaki())
	return d._munculkan(n, D.MUSUH[n][0], d.penanda[n].global_position)


func u_musuh() -> void:
	tanpa_musuh()
	d.muat_ulang()
	for n: String in ["S_H03_1", "S_R04_1", "S_R04_2"]:
		var x: K3Makhluk = satu_musuh(n, 3.5)
		x.pos_tahu = m.pemain.kaki()
		x._ganti(K3Makhluk.S.KEJAR)
		var hp: float = m.sesi.hp
		var ancang := false
		for i in 600:
			await physics_frame
			ancang = ancang or x.st == K3Makhluk.S.ANCANG
			if m.sesi.hp < hp:
				break
		cek(ancang and m.sesi.hp < hp, "%s mengejar, memberi ancang-ancang, lalu melukai (hp %.0f)" % [x.jenis, m.sesi.hp])
		m.sesi.hp = 100.0
		for id in ["p9"]:
			k.pegang(id)
		await tik(30)
		var tembak := 0
		while is_instance_valid(x) and x.hidup() and tembak < 60:
			m.pemain.cooldown = 0.0
			k.s["mag"]["p9"] = 10
			hadap(x.global_position + Vector3(0, float(x.c["tinggi"]) * 0.6, 0))
			await physics_frame
			m.pemain.shoot()
			m.sesi.hp = 100.0
			tembak += 1
			await tik(3)
		cek(not x.hidup() and n in k.s["mati"], "%s mati setelah %d tembakan" % [x.jenis, tembak])
		await tik(80)
	# selam berat: punggung jauh lebih lemah daripada depan
	var s: K3Makhluk = satu_musuh("S_M01_1", 4.0)
	var maju: Vector3 = -s.global_transform.basis.z
	cek(s.pengali(s.global_position + Vector3(0, 1.2, 0), maju, 1.0) > 4.0 * s.pengali(s.global_position + Vector3(0, 1.2, 0), -maju, 1.0), "titik lemah punggung")
	s.queue_free()
	d.musuh.clear()
	await tik(3)
	# ruang aman menghentikan pengejaran
	var y: K3Makhluk = satu_musuh("S_H01_1", 3.0)
	y._ganti(K3Makhluk.S.KEJAR)
	m.pemain.taruh_di_kaki(d.penanda["T_H02"].global_position)
	await tik(400)
	cek(not y.mengejar() and K3Denah.ruang_di(y.global_position) != "H02", "ruang aman bebas musuh")
	# semua musuh wajib dapat dimunculkan tanpa terlihat dan tidak di ruang aman
	k.s["mati"] = []
	d.muat_ulang()
	m.pemain.taruh_di_kaki(d.penanda["T_H02"].global_position)
	await tik(60)
	cek(d.musuh.size() > 0 and d.musuh.size() <= d.MAKS_MUSUH, "musuh sekitar muncul: %d" % d.musuh.size())


func u_pemburu() -> void:
	tanpa_musuh()
	d.muat_ulang()
	k._set_fakta("sekering")
	m.pemain.taruh_di_kaki(d.pintu["D_H01_H02"]["asal"] + Vector3(-1.5, 0, 0))
	for i in 900:
		await physics_frame
		m.sesi.hp = 100.0
		if d.pemburu != null:
			break
	cek(d.pemburu != null, "Pemburu datang")
	if d.pemburu == null:
		return
	var p: K3Makhluk = d.pemburu
	p.hit(p.global_position + Vector3(0, 1, 0), 9999.0, m.pemain)
	cek(p.st == K3Makhluk.S.MUNDUR and d.lepas.size() == 2, "terluka: mundur dan menjatuhkan dua benda")
	m.pemain.taruh_di_kaki(d.penanda["T_H02"].global_position)
	for i in 1200:
		await physics_frame
		if d.pemburu == null:
			break
	cek(d.pemburu == null and "h1" in k.s["pemburu"], "Pemburu pergi dan tidak mengulang kemunculan yang sama")


func u_lift() -> void:
	tanpa_musuh()
	m.pemain.taruh_di_kaki(d.penanda["T_LFH"].global_position)
	d.naik_lift("LFR")
	await tik(10)
	cek(not d._naik, "lift tanpa daya ditolak")
	m.sesi.autosimpan = false
	m.sesi.S["daya_dialirkan"] = true
	cek((await pakai("K_LIFT_LFH"))["ok"] and m.hud.panel_atas() == "k3_lift", "panel lift")
	m.hud.tutup_semua()
	d.naik_lift("LFM")
	cek(not d._naik, "Dek Mesin perlu kunci")
	k._set_fakta("kunci_lift")
	for l in ["LFR", "LFM", "LFH"]:
		d.naik_lift(l)
		await tik(200)
		cek(K3Denah.ruang_di(m.pemain.kaki()) == l and not m.pemain.kunci_gerak, "tiba di " + l)
	d.naik_lift("LFR")
	await tik(20)
	m.sesi.muat(0)
	await tik(200)
	cek(not m.pemain.kunci_gerak, "muat di tengah lift tidak mengunci pemain")


func u_bos() -> void:
	tanpa_musuh()
	d.muat_ulang()
	k.terima("kunci_aki", 1)
	k.s["pintu"].append("D_M01_M06")
	d._pada_berubah("pintu")
	m.pemain.taruh_di_kaki(d.pintu["D_M01_M06"]["asal"] + Vector3(-5.0, 0, 0))
	await tik(40)
	cek(d.bos != null and d.pintu["D_M01_M06"]["paksa"], "Induk bangun, pintu menutup")
	cek(not k.akumulator()["ok"], "akumulator terkunci selama Induk hidup")
	var b: Node3D = d.bos
	b.kena(b.global_position, 500.0, true)
	cek(b.hp == b.hp_maks, "cangkang menahan peluru")
	var hp: float = m.sesi.hp
	for i in 900:
		await physics_frame
		if m.sesi.hp < hp:
			break
	cek(m.sesi.hp < hp, "serangan Induk mengenai pemain yang diam")
	hp = 100.0
	m.sesi.hp = hp
	var kena := 0
	for i in 1500:                                 # pemain yang bergerak keluar tanda tidak terluka
		var s: Dictionary = b._serang
		if not s.is_empty() and s["t"] < 0.1:
			var kaki: Vector3 = m.pemain.kaki()
			for a in 16:
				var u: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * a / 16.0) * 3.0
				var q: Vector3 = NavigationServer3D.map_get_closest_point(m.pemain.get_world_3d().navigation_map, kaki + u)
				m.pemain.taruh_di_kaki(q)
				if not b._terkena(s) and K3Denah.ruang_di(q) == "M06":
					break
		await physics_frame
		if m.sesi.hp < hp:
			kena += 1
			m.sesi.hp = hp
	cek(kena == 0, "menghindar selalu mungkin (kena %d)" % kena)
	for n in ["K_UAP1_M06", "K_UAP2_M06", "K_UAP3_M06"]:
		m.sesi.hp = 100.0
		var r: Dictionary = await pakai(n)
		cek(r["ok"], "katup uap %s: %s" % [n, str(r)])
		await tik(20)
	cek(b.tahap == 2, "tahap 2 sesudah tiga katup")
	k.s["mag"]["p9"] = 0
	k.kurangi("peluru_p9", k.jumlah("peluru_p9"))
	d._pasok = 0.0
	await tik(30)
	cek(d.lepas.size() > 0, "persediaan darurat muncul saat peluru habis")
	var t := 0
	while is_instance_valid(b) and not b.mati and t < 9000:
		m.sesi.hp = 100.0
		if b.terbuka > 0.0:
			m.pemain.cooldown = 0.0
			k.pegang("p9")
			k.s["mag"]["p9"] = 10
			var inti: Vector3 = b.to_global(Vector3(0, 1.92, -1.1))
			m.pemain.taruh_di_kaki(NavigationServer3D.map_get_closest_point(m.pemain.get_world_3d().navigation_map, b.to_global(Vector3(0, 0, -7.0))))
			await physics_frame
			hadap(inti)
			await physics_frame
			m.pemain.shoot()
			t += 1
		await tik(4)
		t += 4
	cek(not is_instance_valid(b) or b.mati, "Induk kalah")
	await tik(180)
	cek(k.fakta("induk_mati") and d.bos == null and not d.pintu["D_M01_M06"]["paksa"], "pintu terbuka kembali")
	var h: Dictionary = await pakai("K_AKUMULATOR_M06")
	cek(h["ok"] and k.fakta("akumulator"), "akumulator hidup: " + str(h))


func u_gugur() -> void:
	tanpa_musuh()
	k.s["mati"] = []
	d.muat_ulang()
	cek((await pakai("K_LOG_H02"))["ok"], "simpan di H02")
	m.pemain.taruh_di_kaki(d.pintu["D_H01_H03"]["asal"] + Vector3(-1.5, 0, 0))
	await tik(60)
	for i in 3:
		m.sesi.terima_kerusakan(999.0, "uji", "g%d" % i)
		await tik(12)
		cek(m.pemain.alive and K3Denah.ruang_di(m.pemain.kaki()) == "H02", "bangkit di ruang aman ke-%d (%s)" % [i, K3Denah.ruang_di(m.pemain.kaki())])
		cek(m.sesi.hp >= 60.0 and d.k == m.sesi.kampanye and d.k.s == m.sesi.S["k3"], "status utuh sesudah gugur")
		m.pemain.taruh_di_kaki(d.pintu["D_H01_H03"]["asal"] + Vector3(-1.5, 0, 0))
		await tik(110)
	cek(d.titik_bangkit() != null, "titik bangkit ruang aman aktif")
	m.sesi.cp = "CP2"
	cek(d.titik_bangkit() == null, "titik aman V2 yang lebih baru didahulukan")


## Jaring jalan harus sama dengan keadaan pintu: ruang yang terjangkau di data tersambung, yang terkunci terputus.
func u_jaring() -> void:
	tanpa_musuh()
	d.set_physics_process(false)
	var tutup: Array = [[]]
	for n: String in D.PINTU:
		tutup.append([n])
	tutup.append(D.PINTU.keys())
	m.sesi.S["daya_dialirkan"] = true
	for tt: Array in tutup:
		for n: String in D.PINTU:
			var p: Dictionary = D.PINTU[n]
			d.pintu[n]["paksa"] = n in tt
			if p["cara"] == "fakta":
				if not p["fakta"] in k.s["fakta"]:
					k.s["fakta"].append(p["fakta"])
			elif p["cara"] != "terbuka" and not n in k.s["pintu"]:
				k.s["pintu"].append(n)
		d.runtime.susun_navigasi()
		var peta: RID = m.pemain.get_world_3d().navigation_map
		var it: int = NavigationServer3D.map_get_iteration_id(peta)
		var t0 := Time.get_ticks_msec()              # penggabungan peta berjalan di utas lain: tunggu waktu nyata
		while Time.get_ticks_msec() - t0 < 700 or (NavigationServer3D.map_get_iteration_id(peta) == it and Time.get_ticks_msec() - t0 < 3000):
			await physics_frame
		var dalam := {}                              # ruang -> titik di dalam tiap pintunya
		for n: String in D.PINTU:
			var pt: Dictionary = d.pintu[n]
			var ab: Array = [pt["asal"] + pt["normal"] * 1.1, pt["asal"] - pt["normal"] * 1.1]
			if d._sisi_ruang(D.PINTU[n], ab[0]) != D.PINTU[n]["a"]:
				ab.reverse()
			var j: float = _jalur(peta, ab[0], ab[1])
			cek((j < 5.0) != (n in tt), "pintu %s, tertutup %s: jalur %.1f" % [n, str(tt) if tt.size() < 3 else "semua", j])
			for q: Array in [[D.PINTU[n]["a"], ab[0]], [D.PINTU[n]["b"], ab[1]]]:
				if not dalam.has(q[0]):
					dalam[q[0]] = []
				dalam[q[0]].append(q[1])
		for r: String in dalam:                      # menutup pintu tidak boleh memutus lantai di dalam ruang
			if K3Denah.sayap(r) == "":
				continue
			for q: Vector3 in dalam[r]:
				cek(_jalur(peta, dalam[r][0], q) < 40.0, "lantai %s utuh, tertutup %s" % [r, str(tt) if tt.size() < 3 else "semua"])

	m.sesi.S["daya_dialirkan"] = false             # hanya untuk membuka pintu lift di uji ini
	m.sesi.simpan()                                # simpanan otomatis selama keadaan buatan tadi memang ditolak

## Panjang jalur kaki antara dua titik, 999 bila terputus.
func _jalur(peta: RID, a: Vector3, b: Vector3) -> float:
	var p := NavigationServer3D.map_get_path(peta, a, b, true)
	if p.size() < 1 or Vector2(p[-1].x - b.x, p[-1].z - b.z).length() > 0.45:
		return 999.0
	var l := 0.0
	for i in p.size() - 1:
		l += p[i].distance_to(p[i + 1])
	return l


## Makhluk V2 di ambang pintu ruang aman: hasil ruang tidak bergantung urutan tanya, serangan tidak dibatalkan berulang.
func u_ambang() -> void:
	tanpa_musuh()
	var a: NV2Threat = m.ancaman
	a._ruang_cache.clear()
	a.ruang_di(Vector3(-3.9, 0, 11.1))                # dulu: titik A04 ini mengisi petak yang juga memuat ambang pintu
	var x: String = a.ruang_di(Vector3(-3.9, 0, 11.7))
	a._ruang_cache.clear()
	cek(x == a.ruang_di(Vector3(-3.9, 0, 11.7)), "ruang di ambang A03/A04 tidak bergantung urutan tanya (%s)" % x)
	a._ruang_cache.clear()
	a.ruang_di(Vector3(-3.9, 0, 11.1))
	m.pemain.taruh_di_kaki(Vector3(-6.4, 0, 13.1))
	m.sesi.hp = 100.0
	a._pasang_node("A03-01", Vector3(-3.9, 0, 11.7))
	var mk: NV2Monster = a.slots["A03-01"]["node"]
	mk.look_at(Vector3(-6.4, mk.global_position.y, 13.1))
	mk.set_state(NV2Monster.S.CHASE)
	var batal := 0
	var serang := false
	for f in 60 * 8:
		await physics_frame
		serang = serang or mk.state == NV2Monster.S.PULIH_SERANG
	for j: Dictionary in mk.jejak:
		if str(j["aksi"]).contains("sektor_aman"):
			batal += 1
	cek(serang and batal <= 1, "makhluk di ambang menuntaskan serangannya (batal %d kali)" % batal)
	# benar-benar di dalam A04: harus berjalan keluar, bukan bergetar di tempat
	m.sesi.hp = 100.0
	m.pemain.taruh_di_kaki(Vector3(-2.0, 0, 4.0))
	mk.global_position = Vector3(-3.0, 0.05, 9.0)
	mk.velocity = Vector3.ZERO
	mk.set_state(NV2Monster.S.CHASE)
	var keluar := false
	for f in 60 * 12:
		await physics_frame
		m.sesi.hp = 100.0
		if a._ruang_pasti(mk.global_position) != "A04":
			keluar = true
			break
	cek(keluar, "makhluk yang masuk ruang aman berjalan keluar (akhir %s)" % str(mk.global_position))


## Mati dengan simpanan tanpa peluru: harus ada bekal yang bisa diambil di dekat tempat bangkit, dan tidak menumpuk saat persediaan cukup.
func u_bekal() -> void:
	tanpa_musuh()
	var lapar := func() -> void:
		k.s["tas"] = (k.s["tas"] as Array).filter(func(x: Dictionary) -> bool: return not k.D.BARANG[x["id"]]["jenis"] in ["peluru", "obat"])
		for id: String in k.s["mag"]:
			k.s["mag"][id] = 0
	if not k.punya("p9"):
		k.terima("p9", 1)
	for mode in 3:
		m.sesi.mode = mode
		m.sesi.hp = 100.0
		lapar.call()
		k.simpan_di("M03")
		cek(k.daya_tembak() == 0.0, "simpanan tanpa peluru")
		m.sesi.matikan("uji")
		await tik(200)
		cek(not m.sesi.sedang_mati(), "bangkit mode %d" % mode)
		var isi := {}
		for n: String in d.lepas:
			isi[d.lepas[n]["id"]] = int(d.lepas[n]["n"])
			var st: Vector3 = m.ida.zona["K3:" + n]["stand"]
			cek(st.distance_to(d.kaki_pemain()) < 3.0, "bekal dekat: %s %.1f m" % [n, st.distance_to(d.kaki_pemain())])
		cek(isi.has("peluru_p9") and isi.get("perban", 0) == 1, "bekal lengkap mode %d: %s" % [mode, isi])
		for n: String in d.lepas.keys():
			d.aktifkan("K3:" + n)
		cek(k.daya_tembak() >= 360.0 and k.punya("perban"), "bekal terambil, daya %.0f" % k.daya_tembak())
		k.terima("peluru_p9", 10)
		k.simpan_di("M03")
		m.sesi.matikan("uji")
		await tik(200)
		cek(d.lepas.is_empty(), "tidak ada bekal saat persediaan cukup")
	# gudang B05 yang dimasuki dari Karantina: petunjuk harus kembali ke lift, bukan ke pintu gudang yang terkunci
	m.sesi.autosimpan = false
	m.sesi.S["daya_dialirkan"] = true
	k._set_fakta("daya_lift")
	if not "D_R05_B05" in k.s["pintu"]:
		k.s["pintu"].append("D_R05_B05")
	m.sesi.S["barang"]["koper"] = "B04_dudukan"
	m.pemain.taruh_di_kaki(Vector3(-25.5, -6, 4.0))
	await tik(30)
	cek(m.ancaman.ruang_di(d.kaki_pemain()) == "B05" and d.sayap_pemain() == "R", "B05 terkunci dihitung Karantina")
	var lift: Vector3 = d._v3(d.penanda["K_LIFT_LFR"], "stand", Vector3.INF)
	cek(d.lewat_lift("") == lift and d.lewat_lift("M") == lift and d.lewat_lift("R") == Vector3.INF, "petunjuk dari B05 menuju lift Karantina")
	m.sesi.S["barang"]["koper"] = "tas"
	cek(d.sayap_pemain() == "" and d.lewat_lift("") == Vector3.INF, "gudang terbuka: petunjuk biasa")
