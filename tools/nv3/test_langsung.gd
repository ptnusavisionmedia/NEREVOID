extends SceneTree
## Uji tombol Start: adegan utama proyek langsung masuk Kampanye penuh tanpa menimpa simpanan.
##   set NV2_SAVE_DIR=<folder sementara kosong>
##   godot --headless --path . --script res://tools/nv3/test_langsung.gd

var gagal := 0
var lulus := 0


func cek(b: bool, apa: String) -> void:
	if b:
		lulus += 1
	else:
		gagal += 1
		print("GAGAL ", apa)


func _initialize() -> void:
	_jalan()


func _buka() -> Node:
	var m: Node = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	m.tanpa_menu = true
	root.add_child(m)
	m._buat_sesi()
	m.main_langsung()
	for i in 20:
		await physics_frame
	return m


func _tutup(m: Node) -> void:
	m.queue_free()
	for i in 5:
		await process_frame


func _jalan() -> void:
	await process_frame                                # pohon adegan baru siap sesudah bingkai pertama
	if OS.get_environment("NV2_SAVE_DIR") == "":
		print("NV2_SAVE_DIR wajib diisi")
		quit(1)
		return
	for i in 3:                                        # folder uji harus kosong
		for g in ["a", "b"]:
			DirAccess.remove_absolute(NV2Simpan.path_gen(i, g))
	var s := NV2Session.new()                          # simpanan Rute singkat di slot 0
	root.add_child(s)
	s.baru(1, 0, false)
	var v2: String = s.trip_id
	s.queue_free()
	var m: Node = await _buka()
	cek(m.sedang_main and m.sesi.kampanye != null and m.dunia3 != null and m.menu == null, "langsung masuk kampanye tanpa menu")
	cek(m.sesi.slot_aktif == 1 and m.hud.slot_aktif == 1, "memakai slot kosong")
	cek(NV2Simpan.pilih_terbaik(0)["terbaik"]["data"]["trip_id"] == v2, "simpanan lama utuh")
	m.sesi.kampanye.terima("peluru_p9", 7)
	m.sesi.kampanye._simpan("ambil")
	var trip: String = m.sesi.trip_id
	await _tutup(m)
	m = await _buka()
	cek(m.sedang_main and m.sesi.trip_id == trip and m.sesi.slot_aktif == 1 and m.hud.slot_aktif == 1, "Start kedua melanjutkan kampanye")
	cek(m.sesi.kampanye.jumlah("peluru_p9") >= 7 and m.pemain != null, "barang tersimpan kembali")
	await _tutup(m)
	print("RINGKASAN test_langsung: LULUS=%d GAGAL=%d" % [lulus, gagal])
	quit(1 if gagal > 0 else 0)
