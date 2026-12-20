extends SceneTree
## Uji antarmuka V2 (tanpa render). Jalankan:
##   godot --headless --path . --script res://tools/nv2/test_ui.gd
## Memakai NV2FakeSession (data nyata dari data/nv2/*.json) dan pemain tiruan. Tidak menyentuh V1.

class MockPlayer extends Node3D:
	var focus: Variant = null
	var interact_prompt: String = ""
	var focus_reason: String = ""
	var alive: bool = true
	var mouse_sensitivity: float = 0.003
	var looks: Array = []
	func look_by(r: Vector2) -> void:
		looks.append(r)

var gagal: Array[String] = []
var jumlah: int = 0
var sess: NV2FakeSession
var hud: NV2Hud
var pemain: MockPlayer
var kamera: Camera3D


func cek(kondisi: bool, nama: String, rinci: String = "") -> void:
	jumlah += 1
	if kondisi:
		print("LULUS  ", nama)
	else:
		gagal.append(nama)
		print("GAGAL  ", nama, "  ", rinci)


func _init() -> void:
	var dir_uji: String = OS.get_environment("TEMP").path_join("nv2_ui_test")
	OS.set_environment("NV2_SAVE_DIR", dir_uji)
	DirAccess.remove_absolute(dir_uji.path_join("pengaturan_ui.cfg"))
	_utama.call_deferred()


func _frame(n: int = 2) -> void:
	for i in n:
		await process_frame


func _atur_layar(w: int, h: int) -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(w, h)


func _bangun() -> void:
	if hud != null:
		hud.queue_free()
		sess.queue_free()
		pemain.queue_free()
		kamera.queue_free()
		await _frame()
	paused = false
	sess = NV2FakeSession.new()
	root.add_child(sess)
	pemain = MockPlayer.new()
	root.add_child(pemain)
	kamera = Camera3D.new()
	root.add_child(kamera)
	kamera.current = true
	hud = NV2Hud.new()
	root.add_child(hud)
	hud.opsi.paksa_sentuh = false
	hud.pasang(sess, pemain)
	sess.baru(1, 0)
	await _frame()


func _semua(n: Node, hasil: Array) -> Array:
	hasil.append(n)
	for c in n.get_children():
		_semua(c, hasil)
	return hasil


func _teks_terlihat(n: Node) -> String:
	var s := ""
	for x in _semua(n, []):
		if x is Control and (x as Control).is_visible_in_tree():
			if x is Label:
				s += (x as Label).text + "\n"
			elif x is RichTextLabel:
				s += (x as RichTextLabel).text + "\n"
			elif x is Button:
				s += (x as Button).text + "\n"
	return s


func _cari_tombol(n: Node, teks: String) -> Button:
	for x in _semua(n, []):
		if x is Button and (x as Button).is_visible_in_tree() and (x as Button).text.contains(teks):
			return x
	return null


func _klik(b: Button) -> void:
	b.button_down.emit()
	b.pressed.emit()


func _di_dalam_scroll(c: Control) -> bool:
	var p: Node = c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


## Semua simpul kontrol berarti (label, tombol, ...) yang terlihat harus berada di dalam layar.
func _periksa_batas(akar: Node, label: String) -> void:
	var v: Vector2 = Vector2(root.size)
	var layar := Rect2(Vector2(-1, -1), v + Vector2(2, 2))
	var buruk: Array[String] = []
	var dihitung := 0
	for x in _semua(akar, []):
		if not (x is Control):
			continue
		var c: Control = x
		if not c.is_visible_in_tree() or _di_dalam_scroll(c):
			continue
		if not (c is Label or c is Button or c is RichTextLabel or c is Range or c is NV2Denah):
			continue
		if c is Label and (c as Label).text == "":
			continue
		dihitung += 1
		var r: Rect2 = c.get_global_rect()
		if not layar.encloses(r):
			buruk.append("%s %s %s '%s' <%s>" % [c.get_class(), c.name, str(r), (c.get("text") if c.get("text") != null else ""), c.get_parent().name])
	cek(buruk.is_empty() and dihitung > 0, "batas layar %s (%dx%d, %d simpul)" % [label, int(v.x), int(v.y), dihitung], str(buruk))


func _utama() -> void:
	print("== uji UI NV2 ==")
	var ukuran: Array = [Vector2i(1280, 720), Vector2i(720, 360)]
	for u in ukuran:
		_atur_layar(u.x, u.y)
		await _frame()
		await _bangun()
		await _uji_tujuan_bantuan()
		await _uji_panel_dan_jeda()
		await _uji_jurnal()
		await _uji_takarir_dan_status()
		await _uji_keputusan_dan_akhir()
		await _uji_simpan_gagal()
		await _uji_batas()
		await _uji_sentuh()
	if gagal.is_empty():
		print("== HASIL: LULUS (%d pemeriksaan) ==" % jumlah)
	else:
		print("== HASIL: GAGAL %d dari %d: %s ==" % [gagal.size(), jumlah, ", ".join(gagal)])
	quit(0 if gagal.is_empty() else 1)


# ---------------------------------------------------------------- tujuan dan bantuan
func _uji_tujuan_bantuan() -> void:
	var t: Dictionary = sess.tujuan()
	cek(hud.tujuan_teks() == String(t.tujuan), "satu tujuan tampil (T01)", hud.tujuan_teks())
	var n := 0
	for x in _semua(hud, []):
		if x is Label and (x as Label).has_meta("tujuan") and (x as Label).is_visible_in_tree():
			n += 1
	cek(n == 1, "tepat satu label tujuan terlihat", str(n))
	cek(hud._kode_lbl.text == "A02", "kode ruang tampil", hud._kode_lbl.text)
	cek(not hud._bantuan_lbl.visible and hud.bantuan_tingkat == 0, "bantuan tidak otomatis")
	var b: Array = t.bantuan
	for i in range(1, 4):
		hud.minta_bantuan()
		var judul: String = ["Ingat alasan", "Cari patokan", "Lihat caranya"][i - 1]
		cek(hud.bantuan_tingkat == i and hud._bantuan_lbl.text == "Petunjuk %d · %s: %s" % [i, judul, b[i - 1]], "bantuan tingkat %d berurutan" % i, hud._bantuan_lbl.text)
	var sebelum: int = sess.bantuan_tingkat
	hud.minta_bantuan()
	cek(hud.bantuan_tingkat == 3 and sess.bantuan_tingkat == sebelum, "tingkat 4 tidak ada")
	sess.pilih_tujuan("T05")
	await _frame()
	cek(hud.bantuan_tingkat == 0 and hud.tujuan_teks() == String(sess.tujuan().tujuan), "bantuan di-reset per tujuan baru")
	# petunjuk 90 detik: hanya ikon buku sekali, tidak membuka jawaban
	hud._tanpa_perubahan = 91.0
	await _frame()
	cek(hud._ikon_buku_sudah and hud.bantuan_tingkat == 0, "90 detik: ikon buku muncul, jawaban tidak terbuka")
	hud._ikon_buku_t = 0.0
	hud._tanpa_perubahan = 200.0
	await _frame()
	cek(hud._ikon_buku_t == 0.0, "ikon buku hanya sekali per tujuan")
	hud.lapor_gagal("c01"); hud.lapor_gagal("c01")
	# penanda arah mengikuti tingkat bantuan
	var td: Dictionary = sess.tujuan()
	td["penanda"] = Vector3(0, 0, -8)
	hud._tujuan_cur = td
	hud.bantuan_tingkat = 1
	cek(hud.penanda_dunia() == null, "penanda arah tersembunyi pada tingkat 1")
	hud.bantuan_tingkat = 2
	cek(hud.penanda_dunia() == Vector3(0, 0, -8), "penanda arah muncul sesudah tingkat 2")
	hud.bantuan_tingkat = 0
	sess.pilih_tujuan("T01")
	await _frame()


# ---------------------------------------------------------------- panel dan jeda
func _uji_panel_dan_jeda() -> void:
	cek(not paused and not hud.is_modal(), "awal: dunia berjalan")
	for nama in ["tujuan", "peta", "catatan"]:
		hud.buka_buku(nama)
		await _frame()
		cek(hud.ada_panel("buku") and paused, "buku/%s terbuka dan dunia dibekukan" % nama)
		hud.tutup_atas()
		await _frame()
		cek(not hud.is_modal() and not paused, "buku/%s tertutup dan dunia lanjut" % nama)
	hud.buka_jeda()
	await _frame()
	cek(hud.ada_panel("jeda") and paused, "jeda terbuka")
	hud.buka_pengaturan()
	hud.buka_buku("peta")
	await _frame()
	cek(hud.panel_atas() == "buku" and paused, "tumpukan jeda > pengaturan > buku")
	hud.tutup_atas()
	cek(hud.panel_atas() == "pengaturan", "menutup satu lapisan kembali ke layar sebelumnya")
	hud.tutup_atas()
	cek(hud.panel_atas() == "jeda" and paused, "kembali ke jeda, dunia tetap beku")
	hud.tutup_atas()
	cek(not paused, "semua tertutup: dunia lanjut")
	# Esc/aksi lewat InputEvent
	var ev := InputEventAction.new()
	ev.action = "nv2_jeda"
	ev.pressed = true
	hud._input(ev)
	cek(hud.ada_panel("jeda"), "aksi nv2_jeda membuka jeda")
	hud._input(ev)
	cek(not hud.is_modal(), "aksi nv2_jeda kedua menutup lapisan")
	var evp := InputEventAction.new()
	evp.action = "nv2_peta"
	evp.pressed = true
	hud._input(evp)
	cek(hud.panel_atas() == "buku" and hud._buku_tab == "peta", "aksi nv2_peta membuka peta")
	hud._input(evp)
	cek(not hud.is_modal(), "nv2_peta kedua menutup")
	# pemetaan lama dihormati: V1 'peta' (M) memicu peta
	var evk := InputEventAction.new()
	evk.action = "peta"
	evk.pressed = true
	hud._input(evk)
	cek(hud.panel_atas() == "buku", "aksi V1 'peta' tetap dihormati")
	hud.tutup_semua()
	# pengaturan: ukuran teks dan pemetaan ulang
	hud.buka_pengaturan()
	var sebelum_font: int = hud._tujuan_lbl.get_theme_font_size("font_size")
	hud.opsi.teks = 1.5
	hud._terapkan_skala_teks()
	cek(hud._tujuan_lbl.get_theme_font_size("font_size") > sebelum_font, "ukuran teks 150% diterapkan")
	hud.opsi.teks = 1.0
	hud._terapkan_skala_teks()
	var lama: String = hud._nama_tombol("lempar")
	hud._remap_aksi = "lempar"
	var ek := InputEventKey.new()
	ek.physical_keycode = KEY_X
	ek.pressed = true
	hud._input(ek)
	cek(hud._nama_tombol("lempar") == "X" and lama == "G", "pemetaan ulang Lempar G -> X (nama tombol mengikuti)", lama + "->" + hud._nama_tombol("lempar"))
	hud._remap_aksi = "interaksi"
	var ek2 := InputEventKey.new()
	ek2.physical_keycode = KEY_X
	ek2.pressed = true
	hud._input(ek2)
	cek(hud._nama_tombol("interaksi") == "E", "benturan tombol ditolak")
	# kembalikan
	hud._ganti_tombol("lempar", KEY_G)
	hud._simpan_opsi()
	hud.tutup_semua()
	# menutup panel membatalkan permintaan lama
	hud.buka_pengaturan()
	hud._remap_aksi = "senter"
	hud.tutup_atas()
	cek(hud._remap_aksi == "", "menutup panel membatalkan pemetaan tertunda")
	# kehilangan fokus aplikasi membuka jeda (Lanjutkan)
	hud.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frame()
	cek(hud.ada_panel("jeda") and paused, "kehilangan fokus: jeda dengan Lanjutkan")
	cek(_cari_tombol(hud._modal_root, "Lanjutkan") != null, "tombol Lanjutkan ada")
	hud.tutup_semua()


# ---------------------------------------------------------------- jurnal
func _uji_jurnal() -> void:
	hud.buka_buku("catatan")
	await _frame()
	var teks: String = _teks_terlihat(hud._modal_root)
	var bocor: Array[String] = []
	for id in hud._jurnal_db:
		var e: Dictionary = hud._jurnal_db[id]
		if id == "J01":
			continue
		if teks.contains(String(e.judul)):
			bocor.append(id)
	cek(bocor.is_empty(), "jurnal tidak membocorkan judul yang belum ditemukan", str(bocor))
	cek(teks.contains("Perintah turun"), "entri terbuka J01 tampil")
	hud.tutup_semua()
	sess.buka_jurnal("J12")
	sess.buka_jurnal("P01")
	sess.buka_jurnal("P02")
	sess.buka_jurnal("P03")
	hud.buka_buku("catatan")
	await _frame()
	teks = _teks_terlihat(hud._modal_root)
	cek(teks.contains("Enam gelang") and teks.contains("Dua garis di gagang") and teks.contains("(belum dibaca)"), "J12 dan surat P01 terlihat, P belum dibaca")
	cek(not teks.contains("Dua kait tertutup"), "epilog E01 tidak tampil sebelum akhir")
	var b: Button = _cari_tombol(hud._modal_root, "P01")
	_klik(b)
	await _frame()
	cek(bool(sess._dibaca.get("P01", false)), "P01 ditandai dibaca lewat jurnal_dibaca")
	teks = _teks_terlihat(hud._modal_root)
	cek(teks.contains("Siapa pun yang meminjam kunci ini") and teks.contains("Jati"), "teks persis P01 tampil")
	if _cari_tombol(hud._modal_root, "Daftar catatan") != null:
		_klik(_cari_tombol(hud._modal_root, "Daftar catatan"))
		await _frame()
	cek(_teks_terlihat(hud._modal_root).contains("P01 · Dua garis di gagang  (dibaca)"), "P01 bertanda dibaca di daftar")
	_klik(_cari_tombol(hud._modal_root, "J12"))
	await _frame()
	cek(_teks_terlihat(hud._modal_root).contains("Daftar Evakuasi".to_lower()) or _teks_terlihat(hud._modal_root).contains("daftar evakuasi") or _teks_terlihat(hud._modal_root).contains("Daftar evakuasi"), "sumber dan lokasi J12 tampil")
	hud.tutup_semua()
	hud.buka_buku("catatan")
	await _frame()
	cek(_cari_tombol(hud._modal_root, "Bacaan terakhir") != null, "tombol Bacaan terakhir tersedia setelah dibuka ulang")
	# rekaman: J07 punya label REKAMAN
	sess.buka_jurnal("J07")
	hud.tutup_semua()
	hud.buka_buku("catatan")
	await _frame()
	_klik(_cari_tombol(hud._modal_root, "J07"))
	await _frame()
	cek(_teks_terlihat(hud._modal_root).contains("REKAMAN"), "label REKAMAN pada suara lokal")
	hud.tutup_semua()
	hud._jurnal_terakhir = ""


# ---------------------------------------------------------------- takarir, toast, status
func _uji_takarir_dan_status() -> void:
	kamera.global_transform = Transform3D(Basis(), Vector3.ZERO)
	sess.takarir.emit("Dua ketukan di balik dinding", Vector3(-10, 0, 0), "bunyi")
	sess.takarir.emit("Air tersibak di jalur tangki", Vector3(0, 0, -10), "bunyi")
	sess.takarir.emit("Benturan di belakang", Vector3(0, 0, 10), "bunyi")
	await _frame(4)
	var t: String = _teks_terlihat(hud._takarir_box)
	cek(t.contains("<< Dua ketukan di balik dinding"), "takarir sumber kiri bertanda arah", t)
	cek(t.contains("\nAir tersibak") or t.begins_with("Air tersibak") or t.contains("Air tersibak") and not t.contains(">> Air"), "takarir sumber di depan tanpa penanda arah")
	await _frame(4)
	cek(hud._takarir_aktif.size() <= 3, "takarir maksimum 3")
	hud.opsi.takarir = false
	var n0: int = hud._takarir_box.get_child_count()
	sess.takarir.emit("Tidak tampil", Vector3.ZERO, "bunyi")
	await _frame(2)
	cek(not _teks_terlihat(hud._takarir_box).contains("Tidak tampil"), "takarir dapat dimatikan")
	hud.opsi.takarir = true
	hud.opsi.volume = 0.0
	hud._terapkan_opsi()
	sess.takarir.emit("Air tersibak", Vector3(10, 0, 0), "bahaya")
	await _frame(2)
	cek(float(hud._tepi_t[1]) > 0.0, "suara mati: peringatan bahaya visual di sisi sumber")
	hud.opsi.volume = 1.0
	hud._terapkan_opsi()
	# antre saat dunia dibekukan
	hud.buka_jeda()
	sess.takarir.emit("Antre saat jeda", Vector3.ZERO, "bunyi")
	await _frame(3)
	cek(not _teks_terlihat(hud._takarir_box).contains("Antre saat jeda"), "peristiwa saat panel terbuka menunggu")
	hud.tutup_semua()
	await _frame(4)
	cek(_teks_terlihat(hud._takarir_box).contains("Antre saat jeda"), "peristiwa tampil sesudah kembali bergerak")
	# toast
	sess.toast.emit("Tertunda bahaya", "info")
	await _frame(2)
	cek(hud._bahaya_t > 0.0 and not _teks_terlihat(hud._toast_box).contains("Tertunda bahaya"), "toast biasa ditunda saat bahaya dekat")
	hud._bahaya_t = 0.0
	await _frame(3)
	sess.toast.emit("Kunci pas diambil", "info")
	await _frame(2)
	cek(_teks_terlihat(hud._toast_box).contains("Kunci pas diambil"), "toast tampil")
	# K-2 dan mesin
	sess.mesin_berubah.emit("K2", "terpikat:5")
	await _frame(2)
	cek(hud._k2_lbl.visible and hud._k2_lbl.text.contains("TERPIKAT"), "indikator K-2 TERPIKAT", hud._k2_lbl.text)
	for pair in [["menuju", "MENUJU"], ["pulih", "PULIH"], ["siap", "SIAP"], ["menunggu", "Menunggu lintasan bebas"], ["aman", "Jalur aman"]]:
		sess.mesin_berubah.emit("K2", pair[0])
		await _frame(2)
		cek(hud._k2_lbl.text.contains(pair[1]), "indikator K-2 " + pair[1], hud._k2_lbl.text)
	sess.pilih_tujuan("T22")
	sess.set_mesin("AIR_C01", "2")
	sess.set_mesin("TEKANAN_C01", "nol")
	await _frame(20)
	hud._refresh_mesin()
	cek(hud._mesin_lbl.visible and hud._mesin_lbl.text.contains("Tekanan: NOL") and hud._mesin_lbl.text.contains("Air: 2/3"), "indikator mesin lokal C01", hud._mesin_lbl.text)
	sess.pilih_tujuan("T01")
	# pesan khusus
	hud.ambang_terhalang()
	await _frame(2)
	cek(hud._pesan_lbl.visible and hud._pesan_lbl.text == "Ambang terhalang", "pesan Ambang terhalang")
	hud.peluru_memantul()
	await _frame(2)
	cek(hud._pesan_lbl.text == "Peluru memantul • Cari perlindungan", "pesan Peluru memantul")
	# status
	sess.peluru = 3
	sess.perban = 2
	sess.hp = 40.0
	sess.hp_berubah.emit(40.0)
	await _frame(2)
	cek(hud._status_lbl.text.contains("HP 40/100") and hud._status_lbl.text.contains("Peluru 3") and hud._status_lbl.text.contains("Perban 2"), "status HP/peluru/perban", hud._status_lbl.text)
	sess.hp = 100.0
	sess.peluru = 0
	sess.perban = 0
	sess.hp_berubah.emit(100.0)
	await _frame(2)
	cek(not hud._status_lbl.visible, "status disembunyikan bila tidak relevan")
	# prompt interaksi
	pemain.interact_prompt = "Ambil roda"
	await _frame(2)
	cek(hud._prompt_lbl.visible and hud._prompt_lbl.text == "[E] Ambil roda", "prompt interaksi memakai nama tombol", hud._prompt_lbl.text)
	pemain.interact_prompt = ""


# ---------------------------------------------------------------- keputusan akhir dan laporan
func _uji_keputusan_dan_akhir() -> void:
	sess.buka_jurnal("J17")
	hud._keputusan_selesai = false
	hud.buka_keputusan("E02")
	await _frame(2)
	cek(hud.panel_atas() == "keputusan" and paused, "keputusan E02 membekukan dunia")
	var fok: Control = hud.get_viewport().gui_get_focus_owner()
	cek(fok != null and fok.name == "batal", "fokus awal pada Batal", str(fok))
	cek(_teks_terlihat(hud._modal_root).contains("Koper belum terkunci"), "J17 ditampilkan")
	var lanjut: Button = hud._modal_root.find_child("lanjut", true, false)
	lanjut.pressed.emit()     # klik basi tanpa tekan baru
	cek(hud._keputusan_langkah == 1 and sess.akhir_terjadi == "", "klik basi tidak melanjutkan")
	lanjut.button_down.emit()
	lanjut.pressed.emit()     # terlalu cepat
	cek(hud._keputusan_langkah == 1, "klik terlalu cepat sesudah panel muncul ditolak")
	await create_timer(0.6, true, false, true).timeout
	lanjut.button_down.emit()
	lanjut.pressed.emit()
	await _frame(2)
	cek(hud._keputusan_langkah == 2 and sess.akhir_terjadi == "" and bool(sess._dibaca.get("J17", false)), "langkah 1 selesai: J17 ditinjau, belum ada akhir")
	var ok: Button = hud._modal_root.find_child("ok", true, false)
	ok.pressed.emit()
	cek(sess.akhir_terjadi == "", "klik kedua dari aksi lama tidak menyetujui")
	hud._input(_aksi_esc())
	await _frame(2)
	cek(not hud.is_modal() and sess.akhir_terjadi == "", "Esc membatalkan tanpa peluncuran")
	var ada_batal := false
	for l in sess.log_aksi:
		if l.get("aksi") == "interaksi" and l.get("sub") == "batal":
			ada_batal = true
	cek(ada_batal, "pembatalan dikirim ke sesi")
	# kehilangan fokus
	hud.buka_keputusan("E02")
	await _frame(2)
	hud.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frame(2)
	cek(not hud.ada_panel("keputusan") and sess.akhir_terjadi == "", "kehilangan fokus membatalkan keputusan")
	# jalur lengkap
	hud.buka_keputusan("E02")
	await _frame(2)
	await create_timer(0.6, true, false, true).timeout
	lanjut = hud._modal_root.find_child("lanjut", true, false)
	lanjut.button_down.emit()
	lanjut.pressed.emit()
	await _frame(2)
	await create_timer(0.6, true, false, true).timeout
	ok = hud._modal_root.find_child("ok", true, false)
	ok.button_down.emit()
	ok.pressed.emit()
	await _frame(3)
	cek(sess.akhir_terjadi == "E02" and hud.panel_atas() == "akhir", "E02 hanya setelah dua langkah")
	hud.buka_keputusan("E02")
	cek(hud.panel_atas() == "akhir", "keputusan kedua tidak membuka lagi setelah akhir")
	# layar laporan: tiga tombol terpisah
	var t: String = _teks_terlihat(hud._modal_root)
	cek(t.contains("Lihat laporan") and t.contains("Muat sebelum berangkat") and t.contains("Permainan baru"), "tiga pilihan terpisah di layar akhir")
	_klik(_cari_tombol(hud._modal_root, "Lihat laporan"))
	await _frame(2)
	t = _teks_terlihat(hud._modal_root)
	cek(t.contains("Sudut koper remuk") and t.contains("Ratih, Jati, Mirna, Luki, Hana, Seno"), "laporan E02 dan enam nama")
	cek(_cari_tombol(hud._modal_root, "Untuk Nisa") == null, "E03 tidak ada bila P01-P03 belum dibaca semua")
	sess.jurnal_dibaca("P01"); sess.jurnal_dibaca("P02"); sess.jurnal_dibaca("P03")
	hud._bangun_akhir()
	await _frame(2)
	cek(_cari_tombol(hud._modal_root, "Untuk Nisa") != null, "E03 menyusul bila P01-P03 lengkap")
	var muat := _cari_tombol(hud._modal_root, "Muat sebelum berangkat")
	_klik(muat)
	await _frame(2)
	cek(hud.panel_atas() == "konfirmasi", "Muat sebelum berangkat meminta konfirmasi")
	_klik(_cari_tombol(hud._modal_root, "Batal"))
	cek(hud.panel_atas() == "akhir", "batal kembali ke layar akhir")
	_klik(_cari_tombol(hud._modal_root, "Permainan baru"))
	await _frame(2)
	cek(hud.panel_atas() == "baru", "dialog permainan baru (mode dan slot)")
	_klik(_cari_tombol(hud._modal_root, "Mulai"))
	await _frame(2)
	cek(hud.panel_atas() == "konfirmasi" and _teks_terlihat(hud._modal_root).contains("Ganti slot"), "konfirmasi penggantian slot")
	await create_timer(0.6, true, false, true).timeout
	var mb: Button = _cari_tombol(hud._modal_root, "Mulai baru")
	mb.button_down.emit()
	mb.pressed.emit()
	await _frame(3)
	var baru_ok := false
	for l in sess.log_aksi:
		if l.get("aksi") == "baru":
			baru_ok = true
	cek(baru_ok and not hud.is_modal() and hud._akhir_id == "", "permainan baru dimulai, layar akhir tertutup")
	cek(hud.tujuan_teks() != "", "tujuan tampil lagi sesudah permainan baru")
	# E01: satu langkah
	hud.buka_keputusan("E01")
	await _frame(2)
	await create_timer(0.6, true, false, true).timeout
	ok = hud._modal_root.find_child("ok", true, false)
	ok.button_down.emit()
	ok.pressed.emit()
	await _frame(3)
	cek(sess.akhir_terjadi == "E01", "E01 saat koper terkunci")
	hud.tutup_semua()
	hud._akhir_id = ""
	hud._keputusan_selesai = false
	sess.akhir_terjadi = ""
	# kematian
	sess.mati.emit()
	await _frame(2)
	cek(hud.panel_atas() == "mati" and paused, "layar mati menawarkan muat titik pulih")
	_klik(_cari_tombol(hud._modal_root, "Muat titik pulih"))
	await _frame(2)
	cek(not hud.is_modal(), "muat dari layar mati menutup panel")


func _aksi_esc() -> InputEventAction:
	var e := InputEventAction.new()
	e.action = "nv2_jeda"
	e.pressed = true
	return e


# ---------------------------------------------------------------- simpan gagal
func _uji_simpan_gagal() -> void:
	sess.simpan_akan_gagal = true
	sess.simpan()
	await _frame(2)
	cek(hud._banner.visible and hud._banner_lbl.text == "Progres belum tersimpan. Coba lagi sebelum keluar.", "pesan simpan gagal persis", hud._banner_lbl.text)
	cek(hud.panel_atas() == "simpan_gagal" and _cari_tombol(hud._modal_root, "Coba lagi") != null, "tombol Coba lagi")
	_klik(_cari_tombol(hud._modal_root, "Coba lagi"))
	await _frame(2)
	cek(hud._banner.visible and hud.simpan_gagal_aktif, "gagal lagi: pesan tetap, tidak ada pelaporan sukses")
	sess.simpan_akan_gagal = false
	var btn: Button = _cari_tombol(hud._modal_root, "Coba lagi")
	if btn != null:
		_klik(btn)
	else:
		hud._coba_simpan()
	await _frame(2)
	cek(not hud._banner.visible and not hud.simpan_gagal_aktif and not hud.is_modal(), "Coba lagi berhasil menutup pesan")


# ---------------------------------------------------------------- batas layar
func _uji_batas() -> void:
	var u := "%dx%d" % [root.size.x, root.size.y]
	await _frame(2)
	_periksa_batas(hud._hud, "HUD " + u)
	for skala in [1.0, 1.5]:
		hud.opsi.teks = skala
		hud._terapkan_skala_teks()
		await _frame(2)
		var daftar: Array = [["buku tujuan", func() -> void: hud.buka_buku("tujuan")], ["buku peta", func() -> void: hud.buka_buku("peta")],
			["buku catatan", func() -> void: hud.buka_buku("catatan")], ["jeda", func() -> void: hud.buka_jeda()],
			["pengaturan", func() -> void: hud.buka_pengaturan()], ["keputusan E01", func() -> void: hud._keputusan_selesai = false; hud.buka_keputusan("E01")],
			["keputusan E02", func() -> void: hud._keputusan_selesai = false; hud.buka_keputusan("E02")]]
		for d in daftar:
			hud.tutup_semua()
			d[1].call()
			await _frame(3)
			_periksa_batas(hud._modal_root, "%s teks %d%% %s" % [d[0], int(skala * 100), u])
			hud.tutup_semua()
		# layar akhir dan dialog
		hud._akhir_id = "E01"
		hud._akhir_lihat = true
		hud._bangun_akhir()
		await _frame(3)
		_periksa_batas(hud._modal_root, "layar akhir teks %d%% %s" % [int(skala * 100), u])
		hud.tutup_semua()
		hud._akhir_id = ""
		hud._akhir_lihat = false
		hud._keputusan_selesai = false
		sess.simpan_akan_gagal = true
		sess.simpan()
		await _frame(2)
		_periksa_batas(hud._modal_root, "simpan gagal teks %d%% %s" % [int(skala * 100), u])
		_periksa_batas(hud._banner, "banner simpan gagal teks %d%% %s" % [int(skala * 100), u])
		hud.tutup_semua()
		sess.simpan_akan_gagal = false
		hud._coba_simpan()
		await _frame(2)
	hud.opsi.teks = 1.0
	hud._terapkan_skala_teks()
	await _frame(2)


# ---------------------------------------------------------------- sentuh
func _st(idx: int, pos: Vector2, tekan: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = pos
	e.pressed = tekan
	hud.touch._input(e)


func _dr(idx: int, pos: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = pos
	e.relative = rel
	hud.touch._input(e)


func _uji_sentuh() -> void:
	var v: Vector2 = Vector2(root.size)
	var u := "%dx%d" % [root.size.x, root.size.y]
	hud.opsi.paksa_sentuh = true
	hud._terapkan_opsi()
	sess.peluru = 6
	sess.perban = 1
	sess.hp = 50.0
	sess._barang["senter"] = "dibawa"
	pemain.interact_prompt = "Ambil roda"
	pemain.looks.clear()
	await _frame(3)
	var tc: NV2Touch = hud.touch
	cek(tc.sedang_aktif(), "sentuh aktif saat dunia berjalan " + u)
	# ukuran sasaran dan sela
	var terlihat: Array[Dictionary] = tc.tombol_terlihat()
	var kecil: Array[String] = []
	var tumpang: Array[String] = []
	var luar: Array[String] = []
	for i in terlihat.size():
		var b: Dictionary = terlihat[i]
		var r: float = tc.btn_radius(b)
		var c: Vector2 = tc.btn_center(b)
		if r * 2.0 < 48.0:
			kecil.append(String(b.id))
		if c.x - r < 0.0 or c.y - r < 0.0 or c.x + r > v.x or c.y + r > v.y:
			luar.append(String(b.id))
		for j in range(i + 1, terlihat.size()):
			var b2: Dictionary = terlihat[j]
			var gap: float = c.distance_to(tc.btn_center(b2)) - r - tc.btn_radius(b2)
			if gap < 8.0:
				tumpang.append("%s~%s(%.1f)" % [b.id, b2.id, gap])
	cek(terlihat.size() >= 8, "semua tombol kontekstual terlihat (%d) %s" % [terlihat.size(), u])
	cek(kecil.is_empty(), "sasaran sentuh >= 48 " + u, str(kecil))
	cek(tumpang.is_empty(), "sela antartombol >= 8 " + u, str(tumpang))
	cek(luar.is_empty(), "tombol di dalam layar " + u, str(luar))
	# multi-sentuh: stik + pandang + interaksi bersamaan
	_st(0, Vector2(100, v.y * 0.7), true)
	_dr(0, Vector2(100, v.y * 0.7 - 60), Vector2(0, -60))
	cek(Input.is_action_pressed("maju"), "stik kiri menggerakkan maju " + u)
	_st(1, Vector2(v.x * 0.62, v.y * 0.45), true)
	_dr(1, Vector2(v.x * 0.62 + 30, v.y * 0.45 + 10), Vector2(30, 10))
	cek(pemain.looks.size() == 1, "geser kanan memutar pandangan " + u)
	var ib: Dictionary = {}
	for b3 in terlihat:
		if String(b3.id) == "interaksi":
			ib = b3
	_st(2, tc.btn_center(ib), true)
	await _frame()
	cek(Input.is_action_pressed("interaksi") and Input.is_action_pressed("maju"), "interaksi bersamaan dengan gerak " + u)
	_dr(1, Vector2(v.x * 0.62 + 50, v.y * 0.45 + 12), Vector2(20, 2))
	cek(pemain.looks.size() == 2, "pandang tetap berjalan saat jari lain menekan")
	_st(2, tc.btn_center(ib), false)
	await _frame()
	cek(not Input.is_action_pressed("interaksi"), "interaksi dilepas")
	# jari pandang melintasi tombol tembak tidak menembak
	var tb: Dictionary = {}
	for b4 in terlihat:
		if String(b4.id) == "tembak":
			tb = b4
	_st(3, Vector2(v.x * 0.55, v.y * 0.3), true)
	_dr(3, tc.btn_center(tb), Vector2(10, 10))
	await _frame()
	cek(not Input.is_action_pressed("tembak"), "jari kamera melintasi tombol tembak tidak menembak " + u)
	_st(3, tc.btn_center(tb), false)
	# tombol tembak ditekan langsung
	_st(4, tc.btn_center(tb), true)
	await _frame()
	cek(Input.is_action_pressed("tembak"), "tombol tembak menembak bila ditekan")
	_st(4, tc.btn_center(tb), false)
	await _frame()
	# tombol pintasan antarmuka mengirim aksi V2
	var bantu: Dictionary = {}
	for b5 in terlihat:
		if String(b5.id) == "bantuan":
			bantu = b5
	var dilihat: Array = []
	var cb := func(e: InputEvent) -> void:
		if e is InputEventAction and (e as InputEventAction).pressed and (e as InputEventAction).action == "nv2_bantuan":
			dilihat.append(1)
	hud.get_viewport().gui_focus_changed.connect(func(_n: Node) -> void: pass)
	var tingkat0: int = hud.bantuan_tingkat
	Input.action_release("nv2_bantuan")
	_st(5, tc.btn_center(bantu), true)
	_st(5, tc.btn_center(bantu), false)
	await _frame(2)
	cek(hud.bantuan_tingkat == tingkat0 + 1 or tingkat0 == 3, "tombol Bantu sentuh menaikkan satu tingkat saja " + u, str(hud.bantuan_tingkat))
	hud.bantuan_tingkat = 0
	# lepas semua
	_st(0, Vector2(100, v.y * 0.7 - 60), false)
	_st(1, Vector2(v.x * 0.62, v.y * 0.45), false)
	await _frame()
	cek(not Input.is_action_pressed("maju") and tc.jumlah_sentuhan() == 0, "semua jari dilepas membersihkan masukan " + u)
	# fokus aplikasi hilang saat menahan
	_st(0, Vector2(100, v.y * 0.7), true)
	_dr(0, Vector2(100, v.y * 0.7 - 60), Vector2(0, -60))
	_st(2, tc.btn_center(ib), true)
	await _frame()
	cek(Input.is_action_pressed("maju") and Input.is_action_pressed("interaksi"), "praperiksa: dua masukan tertahan")
	tc.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frame()
	cek(not Input.is_action_pressed("maju") and not Input.is_action_pressed("interaksi") and tc.jumlah_sentuhan() == 0, "fokus aplikasi hilang: semua masukan tertahan dibersihkan " + u)
	# membuka panel melepas masukan dan menonaktifkan sentuh
	_st(0, Vector2(100, v.y * 0.7), true)
	_dr(0, Vector2(100, v.y * 0.7 - 60), Vector2(0, -60))
	hud.buka_buku("catatan")
	await _frame(3)
	cek(not tc.sedang_aktif() and not Input.is_action_pressed("maju"), "membuka panel: sentuhan dilepas dan overlay mati " + u)
	hud.tutup_semua()
	await _frame(3)
	cek(tc.sedang_aktif(), "menutup panel: sentuh aktif lagi, tanpa aksi liar")
	cek(not Input.is_action_pressed("interaksi") and not Input.is_action_pressed("tembak"), "tidak ada tindakan terpicu ketika layar ditutup")
	_periksa_batas(hud._hud, "HUD sentuh " + u)
	hud.opsi.paksa_sentuh = false
	hud._terapkan_opsi()
	pemain.interact_prompt = ""
	sess.hp = 100.0
	sess.peluru = 6
	await _frame(2)
