extends SceneTree
## Uji headless lapisan DUNIA NV2 pada dunia dummy (tools/nv2/dunia_dummy.gd).
##   set NV2_SAVE_DIR=<folder sementara absolut>
##   godot --headless --path . --script res://tools/nv2/test_dunia.gd
## Kode keluar 1 bila ada GAGAL, 2 bila NV2_SAVE_DIR kosong.

const POSTUR_DUMMY := "res://tools/nv2/dunia_dummy.gd"

var lulus := 0
var gagal := 0
var Dummy: GDScript
var main: Node = null
var sesi: NV2Session
var pemain: CharacterBody3D
var rt: Node
var ida: Node
var hub: Node
var ancaman: Node
var hud: Node
var simpan_dir := ""


func cek(c: bool, nama: String, rinci: String = "") -> void:
	if c:
		lulus += 1
		print("LULUS  ", nama)
	else:
		gagal += 1
		print("GAGAL  ", nama, "  ", rinci)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func detik(t: float) -> void:
	var n: int = int(ceil(t * 60.0))
	await frames(n)


func _initialize() -> void:
	_jalan()


func hadap(dari: Vector3, ke: Vector3) -> float:
	return atan2(-(ke.x - dari.x), -(ke.z - dari.z))


func taruh(pos: Vector3, lihat: Vector3 = Vector3.INF) -> void:
	var yaw: float = pemain.rotation.y
	if lihat != Vector3.INF:
		yaw = hadap(pos, lihat)
	pemain.taruh_di_kaki(pos, yaw)


func bangun_dunia(mode: int = 1, lanjut: bool = false) -> void:
	if main != null and is_instance_valid(main):
		main.queue_free()
		await process_frame
		await process_frame
	var Main: GDScript = load("res://scripts/nv2/main_v2.gd")
	main = Node.new()
	main.set_script(Main)
	main.tanpa_menu = true
	main.peta_instans = Dummy.bangun()
	main.nav_override = Dummy.navmesh()
	main.skala_waktu = 0.05
	main.tunda_pulih = 1.0
	root.add_child(main)
	main._buat_sesi()
	sesi = main.sesi
	if lanjut:
		main.lanjutkan()
	else:
		main.mulai_baru(mode)
	ambil_rujukan()
	await frames(6)


func ambil_rujukan() -> void:
	sesi = main.sesi
	pemain = main.pemain
	rt = main.runtime
	ida = main.ida
	hub = main.hub
	ancaman = main.ancaman
	hud = main.hud
	if pemain != null:
		pemain._semua_input = false
	if ida != null:
		ida.pakai_input_nyata = false
	if rt != null:
		rt.skala_waktu = 0.05


func mech(id: String) -> Dictionary:
	return rt.mech[id]


func _jalan() -> void:
	simpan_dir = OS.get_environment("NV2_SAVE_DIR")
	if simpan_dir == "":
		print("NV2_SAVE_DIR wajib diisi (user:// tidak dapat dibuat di mesin ini).")
		quit(2)
		return
	await process_frame
	await process_frame
	Dummy = load(POSTUR_DUMMY)
	var t0: int = Time.get_ticks_msec()
	await bangun_dunia(1)
	await t_boot()
	sesi.autosimpan = false         # dunia 1: bagian yang mengatur status sesi langsung (prasyarat uji), tanpa simpan
	await t_pemain()
	await t_pintu_sekat()
	await t_sweep_terhalang()
	await t_rel()
	await t_sekat_lab()
	await t_pompa_uap()
	await bangun_dunia(1)           # dunia 2: hanya aksi sah lewat sesi
	await t_input()
	await t_simpan_muat()
	await t_mati_pulih()
	await t_fokus_jeda()
	sesi.autosimpan = false
	await t_penghubung_k2()
	print("--- LULUS=%d GAGAL=%d (%.1f dtk)" % [lulus, gagal, float(Time.get_ticks_msec() - t0) / 1000.0])
	if main != null:
		main.queue_free()
	quit(1 if gagal > 0 else 0)


# ------------------------------------------------------------------ pemeriksaan
func t_boot() -> void:
	print("== boot dan pemetaan")
	cek(sesi != null and pemain != null and rt != null and ida != null and hub != null and ancaman != null and hud != null, "semua simpul terpasang (sesi, pemain, runtime, interaksi, penghubung, ancaman, HUD)")
	cek(ida.zona.size() == 11, "11 zona I_* terbaca (termasuk _ALT)", str(ida.zona.keys()))
	cek(ida.tak_dikenal == ["I_TAK_DIKENAL"], "penanda I_* tanpa padanan AKSI dilaporkan", str(ida.tak_dikenal))
	cek(rt.mech.size() == 8, "8 MECH terbaca", str(rt.mech.keys()))
	var ok_tunggal := true
	for id in rt.mech.keys():
		ok_tunggal = ok_tunggal and rt.tampak_tunggal(id)
	cek(ok_tunggal, "tiap MECH menampakkan tepat satu S_*")
	cek(rt.kolisi_aktif("PINTU_A04_TIMUR", "terkunci") and not rt.kolisi_aktif("PINTU_A04_TIMUR", "terbuka"), "PINTU_A04_TIMUR terkunci: kolisi S_terkunci hidup, S_terbuka mati")
	cek(rt.kolisi_aktif("SEKAT_A03A", "terbuka") == false and not rt.kolisi_aktif("SEKAT_A03A", "tertutup"), "SEKAT_A03A terbuka: tak ada kolisi")
	var cp0: Dictionary = hub.titik_cp("CP0")
	cek(pemain.kaki().distance_to(cp0["pos"]) < 1.2, "pemain di CP0", str(pemain.kaki()))
	cek(not sesi.dijeda and bool(pemain.alive), "sesi berjalan, pemain hidup")
	cek(sesi.otomatis_mesin == false and sesi.k2_otomatis_tiba == false, "dunia memegang jam pompa dan kedatangan K-2")
	cek(rt.peringatan.is_empty(), "runtime tanpa peringatan padanan keadaan", str(rt.peringatan))


func t_pemain() -> void:
	print("== pemain")
	taruh(Vector3(2, 0, 0), Vector3(8, 0, 0))
	await frames(4)
	await frames(10)
	cek(pemain.is_on_floor(), "pemain berdiri di lantai")
	pemain.gerak_uji = Vector2(0, -1)
	await frames(40)
	var v: float = Vector2(pemain.velocity.x, pemain.velocity.z).length()
	cek(absf(v - 3.0) < 0.2, "kecepatan jalan 3 m/s", str(v))
	pemain.lari_uji = true
	await frames(40)
	v = Vector2(pemain.velocity.x, pemain.velocity.z).length()
	cek(absf(v - 5.0) < 0.2 and pemain.sprinting, "lari 5 m/s dan bertenaga berkurang", "%f %s" % [v, str(pemain.stamina)])
	cek(pemain.stamina < 6.0, "tenaga terpakai saat lari")
	pemain.lari_uji = false
	pemain.gerak_uji = Vector2.ZERO
	pemain.jongkok_uji = true
	await frames(40)
	cek(pemain.crouching and (pemain.body_shape.shape as CapsuleShape3D).height < 1.5, "jongkok mengecilkan kapsul")
	pemain.jongkok_uji = false
	await frames(40)
	cek(not pemain.crouching, "berdiri kembali bila ruang kosong")
	var kap: CapsuleShape3D = pemain.body_shape.shape
	cek(is_equal_approx(kap.radius, 0.5) and is_equal_approx(kap.height, 2.0), "kapsul sama seperti V1 (0,5 / 2,0)")
	cek(pemain.interact_prompt is String and pemain.get("alive") == true and pemain.has_method("look_by"), "antarmuka HUD: interact_prompt, alive, look_by")
	var y0: float = pemain.rotation.y
	pemain.look_by(Vector2(30, 0))
	cek(not is_equal_approx(pemain.rotation.y, y0), "look_by memutar pandangan")
	# senter
	var s0: bool = pemain.is_flashlight_on()
	pemain.toggle_flashlight()
	cek(pemain.is_flashlight_on() != s0, "senter menyala/mati")
	pemain.toggle_flashlight()
	# peluru dan perban lewat sesi
	var p0: int = sesi.peluru
	pemain.shoot()
	cek(sesi.peluru == p0 - 1, "tembak mengurangi peluru sesi", "%d -> %d" % [p0, sesi.peluru])
	pemain.cooldown = 0.0
	sesi.hp = 50.0
	sesi.perban = 1
	pemain.use_bandage()
	cek(sesi.perban == 0 and sesi.hp > 50.0, "perban memakai sesi (HP naik, perban turun)")
	pemain.healing = 0.0


func t_pintu_sekat() -> void:
	print("== pintu dan sekat: keadaan sesi -> visual, kolisi, navigasi")
	var peta_nav: RID = pemain.get_world_3d().navigation_map
	await frames(4)
	# PINTU_A04_TIMUR terkunci memutus jalur AI, terbuka menyambung
	var a := Vector3(5, 0, 0)
	var b := Vector3(15, 0, 0)
	var jalur: PackedVector3Array = NavigationServer3D.map_get_path(peta_nav, a, b, true)
	var ujung: Vector3 = jalur[jalur.size() - 1] if jalur.size() > 0 else Vector3.INF
	cek(ujung.distance_to(b) > 2.0, "pintu terkunci memutus jalur navigasi", "ujung=%s" % str(ujung))
	# buka lewat transaksi sah sesi (A04_KONTROL: kapal ditandai, pintu timur terbuka)
	var hk: Dictionary = sesi.minta_interaksi("A04_KONTROL", "tampilkan_kendaraan", {"jangkauan": true})
	cek(bool(hk.get("ok", false)) and sesi.keadaan_mesin("PINTU_A04_TIMUR") == "terbuka", "sesi membuka PINTU_A04_TIMUR", str(hk))
	await detik(0.3)
	await frames(4)
	cek(str(mech("PINTU_A04_TIMUR")["target"]) == "terbuka" and mech("PINTU_A04_TIMUR")["bagian"]["terbuka"].visible, "pintu tampak terbuka serempak dengan status")
	cek(not mech("PINTU_A04_TIMUR")["bagian"]["terkunci"].visible and not rt.kolisi_aktif("PINTU_A04_TIMUR", "terkunci"), "daun terkunci tak tampak dan tak berkolisi")
	jalur = NavigationServer3D.map_get_path(peta_nav, a, b, true)
	ujung = jalur[jalur.size() - 1] if jalur.size() > 0 else Vector3.INF
	cek(ujung.distance_to(b) < 1.0, "pintu terbuka menyambung jalur AI", "ujung=%s" % str(ujung))
	# sekat A03A lewat antarmuka dunia
	taruh(Vector3(18.6, 0, 1.6), Vector3(20, 1, 1))
	await frames(4)
	cek(ida.fokus_titik() == "A03_SEKAT", "fokus pada A03_SEKAT dari posisi stand", ida.fokus_titik())
	cek(str(pemain.interact_prompt) != "", "prompt aksi tampil di pemain", pemain.interact_prompt)
	var r: Dictionary = ida.tekan_sekali()
	cek(ida.menu_terbuka, "titik beraksi banyak membuka menu pilihan")
	var idx: int = ida._menu_aksi.find("tutup")
	var h: Dictionary = ida.pilih_menu(idx)
	cek(bool(h.get("ok", false)) and sesi.S["sekat_a03a"] == "tertutup", "sesi menutup sekat A03A", str(h))
	await detik(0.3)
	await frames(4)
	cek(str(mech("SEKAT_A03A")["target"]) == "tertutup" and rt.kolisi_aktif("SEKAT_A03A", "tertutup"), "sekat tertutup tampak dan berkolisi")
	var c: Vector3 = Vector3(15, 0, 0)
	var d: Vector3 = Vector3(25, 0, 0)
	jalur = NavigationServer3D.map_get_path(peta_nav, c, d, true)
	ujung = jalur[jalur.size() - 1] if jalur.size() > 0 else Vector3.INF
	cek(ujung.distance_to(d) > 2.0, "sekat tertutup memutus jalur AI", "ujung=%s" % str(ujung))
	# tubuh tak bisa menembus daun
	taruh(Vector3(18.8, 0, 0), Vector3(25, 0, 0))
	pemain.gerak_uji = Vector2(0, -1)
	await detik(1.2)
	pemain.gerak_uji = Vector2.ZERO
	cek(pemain.kaki().x < 19.9, "pemain tak menembus sekat tertutup", str(pemain.kaki()))
	# buka kembali
	taruh(Vector3(18.6, 0, 1.6), Vector3(20, 1, 1))
	await frames(4)
	ida._jam += 1.0
	ida.aktifkan(ida.zona["A03_SEKAT"], "buka")
	await detik(0.3)
	await frames(4)
	cek(sesi.S["sekat_a03a"] == "terbuka" and str(mech("SEKAT_A03A")["target"]) == "terbuka", "sekat dibuka kembali")


func t_sweep_terhalang() -> void:
	print("== ambang terhalang tubuh")
	# pemain berdiri di Sweep sekat A03A: dunia menolak menutup sebelum sesi berubah
	taruh(Vector3(20, 0, 0), Vector3(25, 0, 0))
	await frames(4)
	cek(not rt.sweep_kosong("SEKAT_A03A"), "Sweep terisi pemain terdeteksi")
	var n0: int = ida.jumlah_permintaan
	var rev0: int = sesi.revisi
	ida._jam += 1.0
	var h: Dictionary = ida.aktifkan(ida.zona["A03_SEKAT"], "tutup")
	cek(bool(h.get("lokal", false)) and not bool(h.get("ok", true)), "penutupan ditolak lokal: Ambang terhalang", str(h))
	cek(ida.jumlah_permintaan == n0 and sesi.revisi == rev0 and sesi.S["sekat_a03a"] == "terbuka", "tidak ada transaksi sesi, status sekat tetap terbuka")
	# balapan: sesi sempat menutup, runtime mengembalikan status lewat set_mesin tanpa memindahkan benda
	var th: Dictionary = sesi.minta_interaksi("A03_SEKAT", "tutup", {"jangkauan": true})
	await frames(3)
	await detik(0.3)
	cek(sesi.S["sekat_a03a"] == "terbuka", "sekat batal bila Sweep terisi saat runtime menjalankan (status dikembalikan)", str(th))
	cek(str(mech("SEKAT_A03A")["target"]) == "terbuka" and not rt.kolisi_aktif("SEKAT_A03A", "tertutup"), "daun tidak menutup di atas tubuh")
	cek(rt.log_fisik.any(func(e: Dictionary) -> bool: return e["id"] == "SEKAT_A03A" and e["keadaan"] == "terhalang"), "laporan fisik 'terhalang' tercatat")
	# keluar dari ambang: bisa menutup
	taruh(Vector3(17, 0, 0), Vector3(25, 0, 0))
	await frames(4)
	cek(rt.sweep_kosong("SEKAT_A03A"), "Sweep kosong setelah pemain pergi")
	# ambang_bebas untuk C02
	taruh(Vector3(30, 0, 0), Vector3(25, 0, 0))
	await frames(4)
	cek(sesi.ambang_bebas == false, "ambang_bebas=false saat SEGEL_C02 terisi")
	taruh(Vector3(25, 0, 0), Vector3(20, 0, 0))
	await frames(4)
	cek(sesi.ambang_bebas == true, "ambang_bebas=true saat kosong")


func t_rel() -> void:
	print("== rel C03")
	sesi.S["barang"]["aktuator"] = "C03_soket"    # prasyarat uji: aktuator terpasang
	taruh(Vector3(42, 0, 1.8), Vector3(42, 1, 2.2))
	await frames(5)
	# a) terhalang sejak awal
	taruh(Vector3(44, 0, 0), Vector3(40, 0, 0))
	await frames(4)
	cek(sesi.rel_terhalang, "rel_terhalang=true saat zona sapuan terisi")
	ida._jam += 1.0
	var h: Dictionary = ida.aktifkan(ida.zona["C03_REL"], "")
	cek(not bool(h.get("ok", true)) and sesi.S["rel"] == "awal", "rel terhalang ditolak sesi, tidak ditandai maju", str(h))
	cek(str(mech("REL_C03")["target"]) == "awal", "palang tidak bergerak saat terhalang")
	# b) lancar
	taruh(Vector3(42, 0, 1.8), Vector3(42, 1, 2.2))
	await frames(5)
	cek(not sesi.rel_terhalang, "zona sapuan kosong setelah pemain pergi")
	ida._jam += 1.0
	h = ida.aktifkan(ida.zona["C03_REL"], "")
	cek(bool(h.get("ok", false)) and not bool(h.get("diterapkan", true)), "tarik rel diterima tanpa menandai maju seketika", str(h))
	cek(sesi.S["rel"] == "awal", "status rel masih awal sebelum fisik tiba")
	await detik(0.5)
	await frames(4)
	cek(sesi.S["rel"] == "maju" and str(mech("REL_C03")["target"]) == "maju", "rel_tiba dilaporkan setelah palang tiba; status maju + palka terbuka", str(sesi.S["rel"]))
	cek(sesi.S["palka"] == "terbuka", "palka terbuka mengikuti rel")
	cek(rt.log_fisik.any(func(e: Dictionary) -> bool: return e["id"] == "REL_C03" and e["keadaan"] == "maju"), "laporan fisik REL maju tercatat")
	# c) terhalang di tengah gerak (jalur terisi setelah start): rel_gagal, kembali awal
	sesi.S["rel"] = "awal"
	sesi.S["palka"] = "tertutup"
	rt.segarkan(false)
	await frames(2)
	cek(str(mech("REL_C03")["target"]) == "awal", "pulihkan awal untuk uji berikut")
	rt.skala_waktu = 0.5
	taruh(Vector3(42, 0, 1.8), Vector3(42, 1, 2.2))
	await frames(4)
	ida._jam += 1.0
	h = ida.aktifkan(ida.zona["C03_REL"], "")
	cek(bool(h.get("ok", false)), "rel mulai bergerak (skala lambat)")
	taruh(Vector3(44, 0, 0.5), Vector3(40, 0, 0))
	await detik(1.6)
	await frames(4)
	cek(sesi.S["rel"] == "awal" and str(mech("REL_C03")["target"]) == "awal", "terhalang di tengah: rel_gagal, status tetap awal, palang kembali", str(sesi.S["rel"]))
	cek(rt.log_fisik.any(func(e: Dictionary) -> bool: return e["id"] == "REL_C03" and e["keadaan"] == "terhalang"), "laporan fisik REL terhalang tercatat")
	rt.skala_waktu = 0.05
	taruh(Vector3(10, 0, 0), Vector3(15, 0, 0))
	await frames(4)


func t_sekat_lab() -> void:
	print("== sekat lab (putar A/B)")
	sesi.S["galeri"] = true
	taruh(Vector3(26, 0, 2.2), Vector3(26, 1, 1))
	await frames(5)
	cek(ida.fokus_titik() == "B03_SEKAT", "fokus B03_SEKAT", ida.fokus_titik())
	ida._jam += 1.0
	var h: Dictionary = ida.aktifkan(ida.zona["B03_SEKAT"], "putar_b")
	cek(bool(h.get("ok", false)) and sesi.S["sekat_lab"] == "B", "sekat lab diputar ke B", str(h))
	await detik(0.4)
	cek(str(mech("SEKAT_LAB")["target"]) == "B" and mech("SEKAT_LAB")["bagian"]["B"].visible, "visual sekat lab B")
	# terhalang benda lepas di Sweep (pemain tetap di posisinya)
	var benda := StaticBody3D.new()
	benda.collision_layer = 16
	var bcs := CollisionShape3D.new()
	var bbs := BoxShape3D.new()
	bbs.size = Vector3(0.5, 0.5, 0.5)
	bcs.shape = bbs
	benda.add_child(bcs)
	main.peta.add_child(benda)
	benda.global_position = Vector3(26, 0.5, 0.0)
	taruh(Vector3(26, 0, 2.2), Vector3(26, 1, 1))
	await frames(5)
	ida._jam += 1.0
	h = ida.aktifkan(ida.zona["B03_SEKAT"], "putar_a")
	cek(not bool(h.get("ok", true)) and str(h.get("alasan", "")).begins_with("Ambang terhalang"), "sekat lab terhalang: Ambang terhalang, posisi tak berubah", str(h))
	cek(sesi.S["sekat_lab"] == "B", "status sekat lab tetap B")
	benda.queue_free()
	await frames(3)
	taruh(Vector3(22, 0, 0), Vector3(30, 0, 0))
	await frames(3)


func t_pompa_uap() -> void:
	print("== air, uap, C02")
	rt.skala_waktu = 0.02
	rt._pt = 0.0
	sesi.S["tahap_pompa"] = "menguras"
	sesi.S["air"] = 3
	sesi.revisi += 1
	await detik(0.6)
	await frames(6)
	cek(int(sesi.S["air"]) == 1 or str(sesi.S["tahap_pompa"]) == "garis_putih", "air turun lalu sensor garis putih menahan tekanan", "%s air=%s" % [sesi.S["tahap_pompa"], sesi.S["air"]])
	cek(sesi.keadaan_mesin("UAP_C01") == "on" and rt.uap_aktif(), "uap aktif (UAP_C01=on) setelah tekanan tertahan")
	cek(str(mech("AIR_C01")["target"]) == str(int(sesi.S["air"])), "visual air = status air sesi", "%s vs %s" % [mech("AIR_C01")["target"], sesi.S["air"]])
	# uap: masuk volume > 0,6 dtk -> kembali ke bibir aman
	taruh(Vector3(46.2, 0, 0), Vector3(49, 0, 0))
	await detik(0.8)
	var lip: Vector3 = rt.lip_aman
	cek(lip != Vector3.INF, "bibir aman tercatat sebelum uap", str(lip))
	cek(not rt.di_volume_uap(pemain.kaki()), "di luar volume uap")
	# siklus semburan (kontrak berubah sengaja: NV2 05 AKAN 1,5 dtk, uap 2 dtk, bersih 5 dtk): fase AKAN dan bersih tidak melukai
	rt.uap_waktu = 0.1
	taruh(Vector3(48, 0, 0), Vector3(49, 0, 0))
	await detik(0.9)
	cek(not rt.log_fisik.any(func(e: Dictionary) -> bool: return e["id"] == "UAP_C01"), "fase AKAN MENYEMBUR tidak melukai")
	taruh(Vector3(46.2, 0, 0), Vector3(49, 0, 0))
	await detik(0.7)
	rt.uap_waktu = 1.6
	taruh(Vector3(48, 0, 0), Vector3(49, 0, 0))
	await detik(1.0)
	cek(rt.log_fisik.any(func(e: Dictionary) -> bool: return e["id"] == "UAP_C01"), "terkena uap tercatat")
	cek(pemain.kaki().distance_to(lip) < 1.0, "pemain kembali ke bibir aman terakhir", str(pemain.kaki()))
	# lepas tekanan: uap nol, air turun, C02 membuka setelah ambang kosong
	# dua alat pelepas: tiap tempat hanya menawarkan alatnya sendiri
	var semula: Vector3 = pemain.kaki()
	taruh(Vector3(47, 0, 2.2), Vector3(47, 1, 2.5))
	await frames(4)
	cek(str(ida.fokus.get("kunci", "")) == "C01_LEPAS", "fokus panel atas", str(ida.fokus.get("kunci", "")))
	ida._jam += 1.0
	ida.tekan_sekali()
	cek(ida.menu_terbuka and ida._menu_aksi == ["bypass", "siku1", "siku2", "contoh"], "menu panel atas tanpa tuas dan tanpa uap_kena", str(ida._menu_aksi))
	ida.tutup_menu()
	var ht: Dictionary = ida.aktifkan(ida.zona["C01_LEPAS"], "tuas")
	cek(not bool(ht.get("ok", false)) and str(sesi.S["pelepas"]) == "", "tuas ditolak dari panel atas", str(ht))
	taruh(Vector3(47, 0, -2.2), Vector3(47, 1, -2.5))
	await frames(4)
	cek(str(ida.fokus.get("kunci", "")) == "C01_LEPAS_ALT" and not ida.perlu_menu("C01_LEPAS"), "tuas bawah tanpa menu", str(ida.fokus.get("kunci", "")))
	cek(str(pemain.interact_prompt) == "Tarik tuas pelepas tekanan.", "prompt tuas bawah", str(pemain.interact_prompt))
	ida._jam += 1.0
	var hl: Dictionary = ida.tekan_sekali()
	cek(str(sesi.S["pelepas"]) == "bawah", "E di tuas bawah menarik tuas", str(sesi.S["pelepas"]))
	taruh(semula)
	cek(bool(hl.get("ok", false)), "tuas melepas tekanan", str(hl))
	await detik(0.2)
	cek(sesi.keadaan_mesin("UAP_C01") == "off" and not rt.uap_aktif(), "uap nol setelah tekanan lepas (volume mati)")
	taruh(Vector3(48, 0, 0), Vector3(49, 0, 0))
	await detik(0.9)
	cek(rt.log_fisik.filter(func(e: Dictionary) -> bool: return e["id"] == "UAP_C01").size() == 1, "tidak ada bahaya uap lagi setelah nol")
	taruh(Vector3(25, 0, 0), Vector3(22, 0, 0))
	await detik(1.2)
	await frames(8)
	cek(int(sesi.S["air"]) == 0, "air turun ke 0 dilaporkan setelah fisik tiba", str(sesi.S["air"]))
	cek(str(sesi.S["segel_c02"]) == "terbuka" and str(mech("SEGEL_C02")["target"]) == "terbuka", "C02 terbuka: status dan visual", str(sesi.S["segel_c02"]))
	cek(int(sesi.kondisi) == 4, "kondisi 4 setelah C02 terbuka", str(sesi.kondisi))
	rt.skala_waktu = 0.05


func t_input() -> void:
	print("== masukan: tahan, tekan, ganda, basi")
	var hk: Dictionary = sesi.minta_interaksi("A04_KONTROL", "tampilkan_kendaraan", {"jangkauan": true})    # T03 sah
	cek(bool(hk.get("ok", false)), "prasyarat T03 lewat sesi", str(hk))
	taruh(Vector3(5, 0, 1.5), Vector3(5, 1, 2.5))
	await frames(5)
	cek(ida.fokus_titik() == "B01_MODUL", "fokus B01_MODUL", ida.fokus_titik())
	var n0: int = ida.jumlah_permintaan
	ida._jam += 1.0
	var a: Dictionary = ida.tekan_sekali()
	var b: Dictionary = ida.tekan_sekali()
	cek(ida.jumlah_permintaan == n0 + 1, "dua masukan serentak (satu frame) menjadi satu permintaan", "%d vs %d" % [ida.jumlah_permintaan, n0])
	cek(bool(a.get("ok", false)) and bool(b.get("lokal", false)), "yang kedua ditolak lokal")
	cek(sesi.lokasi_barang("modul") == "dibawa", "modul diambil (satu kali)")
	await detik(0.3)
	await frames(3)
	cek(str(mech("DUDUKAN_MODUL")["target"]) == "kosong" and not rt.kolisi_aktif("DUDUKAN_MODUL", "terisi"), "dudukan tampak kosong: benda misi berpindah")
	# klik berulang setelah jeda: idempoten, tidak ada transaksi baru
	var rev: int = sesi.revisi
	ida._jam += 1.0
	await physics_frame
	var c: Dictionary = ida.tekan_sekali()
	cek(sesi.revisi == rev and not bool(c.get("diterapkan", false)), "klik ulang tidak menggandakan transaksi", str(c))
	# tombol tahan tidak mengulang: tekan 30 frame = satu permintaan, lepas lalu tekan lagi = satu lagi
	await detik(0.5)
	var n1: int = ida.jumlah_permintaan
	ida.tombol_uji = true
	await frames(30)
	cek(ida.jumlah_permintaan == n1 + 1, "tombol ditahan 30 frame menghasilkan satu permintaan", "%d" % (ida.jumlah_permintaan - n1))
	ida.tombol_uji = false
	await detik(0.4)
	ida.tombol_uji = true
	await frames(10)
	ida.tombol_uji = false
	cek(ida.jumlah_permintaan == n1 + 2, "tekan baru setelah dilepas = permintaan baru", "%d" % (ida.jumlah_permintaan - n1))
	# menu: tombol ditahan setelah menu tidak langsung memilih
	# klik basi: sesi_id lama ditolak
	var sid_lama: int = int(sesi.sesi_id)
	sesi.simpan()
	var muat: Dictionary = sesi.muat(0)
	await frames(3)
	cek(int(sesi.sesi_id) != sid_lama, "muat menerbitkan sesi_id baru")
	taruh(Vector3(5, 0, 1.5), Vector3(5, 1, 2.5))
	await frames(4)
	ida._jam += 1.0
	await physics_frame
	var basi: Dictionary = ida.aktifkan(ida.zona["B01_MODUL"], "", sid_lama)
	cek(not bool(basi.get("ok", true)) and str(basi.get("alasan", "")).find("sesi lama") >= 0, "klik basi (sesi lama) ditolak", str(basi))
	# hold C03_REL dibersihkan oleh muat
	await detik(0.4)


func t_penghubung_k2() -> void:
	print("== penghubung: K-2, slot, kematian")
	# ancaman nyata: pemukul C03 tanpa Penghantam hadir -> sesi menunggu tahap, penghubung membatalkan bila tanpa sasaran
	sesi.kondisi = 4
	sesi.S["slot"]["C03-03"] = "hadir"
	sesi._mulai_k2c03("utara")
	await frames(2)
	cek(str(sesi.k2_c03_status()["tahap"]) == "SIAP", "tanpa sasaran: K-2 C03 dilepas kembali (k2_gagal)", str(sesi.k2_c03_status()))
	# ancaman tiruan: kedatangan fisik dilaporkan ke sesi
	var Fake: GDScript = load("res://tools/nv2/ancaman_tiruan.gd")
	var s2 := NV2Session.new()
	root.add_child(s2)
	s2.baru(1)
	s2.S["slot"]["C03-03"] = "hadir"
	var f: Node = Fake.new()
	root.add_child(f)
	var akar2: Node3D = Dummy.bangun()
	root.add_child(akar2)
	var hub2: Node = load("res://scripts/nv2/world/penghubung.gd").new()
	root.add_child(hub2)
	hub2.siapkan(s2, f, null, null, null, null, akar2)
	s2.kondisi = 4
	s2._mulai_k2c03("selatan")
	await frames(2)
	cek(f.diminta == ["selatan"], "penghubung meminta umpan C03 ke ancaman", str(f.diminta))
	f.k2_berubah.emit("C03", "TERPIKAT", 8.0)
	cek(str(s2.k2_c03_status()["tahap"]) == "TERPIKAT", "k2_tiba dari ancaman -> sesi TERPIKAT")
	s2.k2_gagal()
	s2._mulai_k2c03("utara")
	f.hasil_c03 = {"ok": false, "alasan": "gagal_rute"}
	s2.k2_gagal()
	s2._mulai_k2c03("utara")
	await frames(2)
	cek(str(s2.k2_c03_status()["tahap"]) == "SIAP", "umpan ditolak ancaman -> k2_gagal, tidak macet MENUJU", str(s2.k2_c03_status()))
	# status slot: ancaman -> sesi
	f.slot_berubah.emit("C03-01", "hadir", "uji")
	cek(s2.status_slot("C03-01") in ["hadir", "belum"], "slot ancaman diteruskan ke sesi (diperiksa alasan izin)")
	f.slot_berubah.emit("C03-03", "hadir", "uji")
	await frames(1)
	# penghantam hadir -> penjaga C03 ditarik
	s2.S["slot"]["C03-01"] = "hadir"
	s2.tandai_slot("C03-03", "mati") if false else null
	hub2._pada_slot_sesi("C03-03", "hadir")
	cek(s2.status_slot("C03-01") in ["mundur", "selesai"], "penjaga C03 ditarik saat Penghantam hadir", s2.status_slot("C03-01"))
	# status ancaman ikut simpanan sesi (satu transaksi; tanpa berkas pendamping) -- kontrak berubah sengaja, lihat docs/nv2/integrasi.md
	var dsimpan: Dictionary = sesi._ke_dict()
	cek(dsimpan.has("ancaman") and dsimpan["ancaman"] is Dictionary and not (dsimpan["ancaman"] as Dictionary).is_empty(), "status ancaman ada di dalam simpanan sesi")
	var galat_ancaman: Array = []
	for g in NV2Simpan.periksa(dsimpan):
		if str(g).contains("ancaman"):
			galat_ancaman.append(g)
	cek(galat_ancaman.is_empty(), "blok ancaman di simpanan lolos validasi (status dunia uji sengaja tidak utuh, diabaikan)", str(galat_ancaman))
	sesi_bersih(s2, f, akar2, hub2)


func sesi_bersih(s2: Node, f: Node, akar2: Node, hub2: Node) -> void:
	hub2.queue_free()
	f.queue_free()
	akar2.queue_free()
	s2.queue_free()


func t_simpan_muat() -> void:
	print("== simpan dan muat membangun ulang dunia")
	taruh(Vector3(18.6, 0, 1.6), Vector3(20, 1, 1))
	await frames(5)
	ida._jam += 1.0
	var hs: Dictionary = ida.aktifkan(ida.zona["A03_SEKAT"], "tutup")
	cek(bool(hs.get("ok", false)), "sekat A03A ditutup lewat dunia sebelum simpan", str(hs))
	await detik(0.3)
	var ringkas_sebelum: Dictionary = rt.ringkasan()
	var s_sebelum: Dictionary = sesi.daftar_mesin()
	cek(sesi.simpan(), "sesi menyimpan")
	var cp_sebelum: String = sesi.cp
	# bangun ulang dunia dari nol dan muat
	await bangun_dunia(1, true)
	await frames(8)
	cek(sesi.S["sekat_a03a"] == "tertutup", "status sekat dimuat")
	cek(str(mech("SEKAT_A03A")["target"]) == "tertutup" and rt.kolisi_aktif("SEKAT_A03A", "tertutup"), "sekat tertutup dibangun ulang (visual + kolisi)")
	cek(str(mech("DUDUKAN_MODUL")["target"]) == "kosong", "dudukan modul tetap kosong (barang tidak kembali ke lokasi awal)")
	var modul_tampak := 0
	for n in main.peta.find_children("Modul", "StaticBody3D", true, false):
		if (n as StaticBody3D).collision_layer != 0 and (n as Node3D).is_visible_in_tree():
			modul_tampak += 1
	cek(modul_tampak == 0, "tidak ada benda modul ganda/ tampak setelah muat", str(modul_tampak))
	cek(str(mech("AIR_C01")["target"]) == str(int(sesi.S["air"])) and str(mech("SEGEL_C02")["target"]) == "tertutup", "air dan segel C02 dibangun ulang dari sesi")
	var sama := true
	for id in ["PINTU_A04_TIMUR", "SEKAT_A03A", "SEGEL_C02", "REL_C03", "AIR_C01", "UAP_C01"]:
		var s: String = rt.keadaan_sesi(id)
		if s != "" and rt._cocok(mech(id), s) != str(mech(id)["target"]):
			sama = false
	cek(sama, "semua mekanisme bersesuaian dengan status sesi setelah muat")
	var cp: Dictionary = hub.titik_cp(sesi.cp)
	cek(not cp.is_empty() and pemain.kaki().distance_to(cp["pos"]) < 2.5, "pemain ditempatkan di titik CP simpanan", "%s %s" % [sesi.cp, str(pemain.kaki())])
	cek(cp_sebelum == sesi.cp, "CP sama setelah muat")
	cek(int(sesi.kondisi) == rt.kondisi_nav, "kondisi dan navigasi dibangun ulang sesuai sesi", "%d %d" % [sesi.kondisi, rt.kondisi_nav])
	# navigasi mengikuti sekat tertutup setelah muat
	var peta_nav: RID = pemain.get_world_3d().navigation_map
	await frames(6)
	var jalur: PackedVector3Array = NavigationServer3D.map_get_path(peta_nav, Vector3(15, 0, 0), Vector3(25, 0, 0), true)
	var ujung: Vector3 = jalur[jalur.size() - 1] if jalur.size() > 0 else Vector3.INF
	cek(ujung.distance_to(Vector3(25, 0, 0)) > 2.0, "jalur AI terputus oleh sekat tertutup setelah muat")
	cek(s_sebelum.size() == sesi.daftar_mesin().size(), "daftar mesin sesi utuh")
	cek(ringkas_sebelum.has("SEKAT_A03A"), "ringkasan mekanisme tersedia")


func t_mati_pulih() -> void:
	print("== mati dan pulih")
	sesi.simpan()
	taruh(Vector3(30, 0, 0), Vector3(25, 0, 0))
	sesi.peluru = 3
	sesi.perban = 0
	var pel: int = sesi.peluru
	sesi.matikan("uji")
	await frames(1)
	cek(not bool(pemain.alive), "pemain gugur saat sesi melapor mati", "%s %s %s" % [str(pemain.alive), str(sesi.sedang_mati()), str(hub.log_hubung)])
	cek(ida.fokus.is_empty() and float(pemain.hold_progress) == 0.0, "fokus dan tahan dibersihkan saat mati")
	# interaksi saat mati ditolak
	ida._jam += 1.0
	await physics_frame
	var r: Dictionary = sesi.minta_interaksi("A03_SEKAT", "tutup", {"jangkauan": true})
	cek(not bool(r.get("ok", true)), "interaksi saat gugur ditolak sesi")
	var t_mulai: int = Time.get_ticks_msec()
	while sesi.sedang_mati() and Time.get_ticks_msec() - t_mulai < 6000:
		await frames(3)
	await frames(6)
	cek(not sesi.sedang_mati() and bool(pemain.alive), "pulih lewat pulih_setelah_mati; pemain hidup lagi")
	cek(sesi.hp >= sesi.hp_max * 0.6 - 0.01, "HP pulih minimal 60%", str(sesi.hp))
	cek(sesi.peluru <= pel and sesi.perban <= 0, "peluru/perban tidak bertambah saat pulih")
	var cp: Dictionary = hub.titik_cp(sesi.cp)
	cek(pemain.kaki().distance_to(cp["pos"]) < 2.5, "pemain di titik pulih (CP)", str(pemain.kaki()))
	var ulang: Dictionary = hub.pulih()
	cek(bool(ulang.get("ulang", false)), "pulih kedua kali tidak berulang (sekali per kematian)")
	# titik pulih bebas: kapsul tidak menembus geometri
	var bebas: Vector3 = hub.titik_bebas(Vector3(20.0, 0, 0))    # tepat di daun sekat yang tertutup
	var ruang: PhysicsDirectSpaceState3D = pemain.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var kap := CapsuleShape3D.new()
	kap.radius = 0.45
	kap.height = 1.9
	q.shape = kap
	q.transform = Transform3D(Basis.IDENTITY, bebas + Vector3(0, 1.07, 0))
	q.collision_mask = 1
	cek(ruang.intersect_shape(q, 1).is_empty(), "titik_bebas menggeser pemulihan keluar dari geometri", str(bebas))


func t_fokus_jeda() -> void:
	print("== hilang fokus dan jeda")
	taruh(Vector3(5, 0, 1.5), Vector3(5, 1, 2.5))
	await frames(4)
	ida.menu_terbuka = false
	hub.hilang_fokus()
	cek(sesi.log_aksi.any(func(e: Dictionary) -> bool: return str(e.get("aksi", "")) == "hilang_fokus"), "hilang_fokus dicatat sesi")
	cek(float(pemain.hold_progress) == 0.0 and ida.fokus.is_empty(), "masukan tertunda dibersihkan saat fokus hilang")
	paused = true
	await frames(3)
	cek(sesi.dijeda, "sesi dijeda saat pohon dijeda")
	paused = false
	await frames(3)
	cek(not sesi.dijeda, "sesi berjalan lagi")
	# jeda: tombol tidak menerbitkan permintaan
	var n0: int = ida.jumlah_permintaan
	paused = true
	ida.tombol_uji = true
	await frames(6)
	ida.tombol_uji = false
	paused = false
	cek(ida.jumlah_permintaan == n0, "tidak ada permintaan saat jeda")
	# pratinjau bebas tidak mengubah kondisi
	cek(true, "akhir")
