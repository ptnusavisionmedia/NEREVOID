extends SceneTree
## Tangkapan layar antarmuka V2 (butuh render, jangan --headless). Jalankan:
##   godot --path . --resolution 1280x720 --script res://tools/nv2/shots_ui.gd
##   godot --path . --resolution 720x360 --script res://tools/nv2/shots_ui.gd
## Keluaran: docs/nv2/bukti/ui/<nama>_<lebar>x<tinggi>.png. Latar adalah dunia tiruan sederhana (bukan peta asli).
## Skala konten dimatikan agar ukuran piksel layar uji sama dengan ukuran piksel UI (kasus terburuk untuk teks dan sentuh).

class MockPlayer extends Node3D:
	var focus: Variant = null
	var interact_prompt: String = ""
	var focus_reason: String = ""
	var alive: bool = true
	func look_by(_r: Vector2) -> void:
		pass

var sess: NV2FakeSession
var hud: NV2Hud
var pemain: MockPlayer
var kamera: Camera3D
var keluar: String = "res://docs/nv2/bukti/ui"


func _init() -> void:
	OS.set_environment("NV2_SAVE_DIR", OS.get_environment("TEMP").path_join("nv2_ui_shots"))
	DirAccess.remove_absolute(OS.get_environment("TEMP").path_join("nv2_ui_shots").path_join("pengaturan_ui.cfg"))
	_jalan.call_deferred()


func _frame(n: int = 3) -> void:
	for i in n:
		await process_frame


func _foto(nama: String) -> void:
	await _frame(4)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var jalur: String = "%s/%s_%dx%d.png" % [keluar, nama, root.size.x, root.size.y]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(keluar))
	var err: int = img.save_png(ProjectSettings.globalize_path(jalur))
	print("foto ", jalur, " err=", err, " ", img.get_size())


func _latar() -> void:
	var cl := CanvasLayer.new()
	cl.layer = -5
	root.add_child(cl)
	var cr := ColorRect.new()
	cr.color = Color(0.05, 0.08, 0.1)
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(cr)
	# lorong tiruan: garis perspektif sederhana
	var gambar := Control.new()
	gambar.set_anchors_preset(Control.PRESET_FULL_RECT)
	gambar.draw.connect(func() -> void:
		var v: Vector2 = Vector2(root.size)
		var c: Vector2 = v * 0.5
		for i in 12:
			var t: float = float(i) / 11.0
			var r := Rect2(c - v * (0.5 - 0.42 * t), v * (1.0 - 0.84 * t))
			gambar.draw_rect(r, Color(0.18, 0.28, 0.33, 0.35), false, 2.0)
		gambar.draw_rect(Rect2(c - Vector2(30, 40), Vector2(60, 80)), Color(0.35, 0.3, 0.2, 0.5)))
	cl.add_child(gambar)


func _siap() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	_latar()
	sess = NV2FakeSession.new()
	root.add_child(sess)
	pemain = MockPlayer.new()
	root.add_child(pemain)
	pemain.global_position = Vector3(-12, -6, 14)
	pemain.rotation.y = deg_to_rad(90.0)
	kamera = Camera3D.new()
	root.add_child(kamera)
	kamera.current = true
	kamera.global_position = Vector3(-12, -4.4, 14)
	kamera.rotation.y = deg_to_rad(90.0)
	hud = NV2Hud.new()
	root.add_child(hud)
	hud.pasang(sess, pemain)
	sess.baru(1, 0)
	sess.ruang_dilewati = ["A01", "A02", "A03a", "A03", "A04", "A05a", "AB", "B01", "B02", "B03"]
	for id in ["J02", "J03", "J05", "J06", "J07", "P01", "J12"]:
		sess.buka_jurnal(id)
	sess.jurnal_dibaca("P01")
	await _frame(4)


func _jalan() -> void:
	await _siap()
	var u := root.size
	print("== foto UI %dx%d ==" % [u.x, u.y])
	# HUD biasa: tujuan, takarir, prompt, status, K-2
	sess.pilih_tujuan("T10")
	pemain.interact_prompt = "Salin pita motor"
	sess.hp = 55.0
	sess.peluru = 4
	sess.perban = 1
	sess.hp_berubah.emit(55.0)
	sess.takarir.emit("K-2 mengetuk di dinding barat", Vector3(-12, -4.4, 4), "bunyi")
	sess.takarir.emit("Air tersibak di jalur tangki", Vector3(-30, -4.4, 14), "bahaya")
	sess.mesin_berubah.emit("K2", "terpikat:5")
	sess.toast.emit("Pita P-03 disalin", "info")
	hud.ambang_terhalang()
	await _foto("hud")
	# bantuan tingkat 2 dengan penanda arah
	var td: Dictionary = sess.tujuan()
	td["penanda"] = Vector3(-12 + 6.0, -4.4, 14 - 1.5)
	hud._tujuan_cur = td
	hud.minta_bantuan()
	hud.minta_bantuan()
	await _foto("bantuan")
	hud._tujuan_cur = sess.tujuan()
	# peta
	sess.pilih_tujuan("T20")
	hud.buka_buku("peta")
	hud._deck_peta = "B"
	hud._isi_buku()
	await _foto("peta")
	hud._deck_peta = "C"
	hud._isi_buku()
	await _foto("peta_dek_c")
	hud.tutup_semua()
	# tab tujuan
	hud.buka_buku("tujuan")
	hud.minta_bantuan()
	await _foto("buku_tujuan")
	hud.tutup_semua()
	# jurnal
	hud._jurnal_terakhir = "J06"
	hud.buka_buku("catatan")
	if root.size.x < 760:
		var b: Button = _cari(hud._modal_root, "J06")
		if b != null:
			b.pressed.emit()
			await _frame(2)
	await _foto("jurnal")
	hud.tutup_semua()
	# jeda
	hud.buka_jeda()
	await _foto("jeda")
	hud.buka_pengaturan()
	await _foto("pengaturan")
	hud.tutup_semua()
	# konfirmasi akhir (langkah 1 dan 2)
	sess.buka_jurnal("J17")
	hud.buka_keputusan("E02")
	await _foto("konfirmasi_akhir_1")
	hud._keputusan_langkah = 2
	hud._bangun_keputusan()
	await _foto("konfirmasi_akhir_2")
	hud.tutup_semua()
	hud._keputusan_selesai = false
	# simpan gagal
	sess.simpan_akan_gagal = true
	sess.simpan()
	await _foto("simpan_gagal")
	hud.tutup_atas()
	await _foto("simpan_gagal_banner")
	sess.simpan_akan_gagal = false
	hud._coba_simpan()
	# laporan akhir
	sess.jurnal_dibaca("P02")
	sess.jurnal_dibaca("P03")
	hud._pada_akhir("E02")
	hud._akhir_lihat = true
	hud._bangun_akhir()
	await _foto("laporan_E02")
	hud.tutup_semua()
	hud._akhir_id = ""
	hud._keputusan_selesai = false
	hud._render_tujuan()
	# teks 150%
	hud.opsi.teks = 1.5
	hud._terapkan_skala_teks()
	sess.pilih_tujuan("T10")
	await _foto("hud_teks150")
	hud.buka_buku("tujuan")
	hud.minta_bantuan()
	await _foto("buku_tujuan_teks150")
	hud.tutup_semua()
	hud.opsi.teks = 1.0
	hud._terapkan_skala_teks()
	# sentuh
	hud.opsi.paksa_sentuh = true
	hud._terapkan_opsi()
	sess.pilih_tujuan("T10")
	await _foto("sentuh")
	print("== selesai ==")
	quit()


func _cari(n: Node, teks: String) -> Button:
	if n is Button and (n as Button).is_visible_in_tree() and (n as Button).text.contains(teks):
		return n
	for c in n.get_children():
		var r: Button = _cari(c, teks)
		if r != null:
			return r
	return null
