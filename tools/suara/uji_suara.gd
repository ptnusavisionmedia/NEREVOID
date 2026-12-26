extends SceneTree
## Uji pustaka suara: nama -> berkas, putaran, nama lama, silang-pudar latar, kolam tidak bocor.
##   NV2_SAVE_DIR=<folder> godot --headless --path . --script res://tools/suara/uji_suara.gd
const LAMA := ["tembak", "klik", "isi_ulang", "langkah", "langkah_kisi", "langkah_karet", "dentum", "benda", "gesek", "klik_pendengar", "cakar", "geram",
	"serang", "sakit", "detak", "dengung", "motor", "pompa", "drone", "tetes", "derit", "pintu", "ambil", "bip", "alarm", "statis", "percik", "ledakan", "naik"]
const BARU := ["langkah_besi", "langkah_air", "langkah_lantai", "lari_napas", "detak_jantung", "kena_1stperson", "perban", "senter", "mati_pemain",
	"tembak_p9", "tembak_sg4", "tembak_tb1", "pompa_sg4", "isi_p9", "isi_sg4", "isi_tb1", "kosong", "pisau_ayun", "pisau_kena", "peluru_daging", "peluru_besi", "kena_kepala", "bunuh",
	"ambil_peluru", "ambil_obat", "ambil_kunci", "ambil_dokumen", "ambil_senjata", "ambil_pita", "magnet", "tujuan_baru", "bab_baru", "simpan",
	"pintu_geser", "pintu_berat", "pintu_kunci", "buka_kunci", "palang", "tuas", "sakelar", "katup", "brankas", "lift_jalan", "lift_tiba", "turbin", "turbin_nyala",
	"listrik_nyala", "percik_listrik", "uap", "air_kuras", "cairan", "segel", "rel_gerak", "kait_lepas", "palka_kapal", "mesin_kapal", "luncur", "ketukan", "retakan_lambung"]
const LATAR := ["latar_dok", "latar_hunian", "latar_karantina", "latar_mesin", "latar_bengkel", "latar_hanggar", "latar_aman", "tempur", "bos", "akhir"]
const PUTAR := ["lari_napas", "detak_jantung", "lift_jalan", "turbin", "uap", "air_kuras", "alarm", "mesin_kapal", "dengung", "motor", "pompa", "drone", "naik"]
const MAKHLUK := ["awak", "selam_berat", "anakan", "pemburu", "induk", "perayap", "pendengar", "penyelam", "penghantam"]
const AKSI := ["diam", "lihat", "serang", "sakit", "mati", "langkah"]

var lulus := 0
var gagal := 0


func cek(ok: bool, nama: String) -> void:
	if ok:
		lulus += 1
	else:
		gagal += 1
		print("GAGAL ", nama)


func _initialize() -> void:
	_run.call_deferred()


func tunggu(d: float) -> void:
	await create_timer(d, true, false, true).timeout


func _run() -> void:
	await process_frame
	var s: Node = root.get_node_or_null("Sfx")
	cek(s != null, "autoload Sfx")
	if s == null:
		quit(1)
		return
	var semua: Array = LAMA + BARU + LATAR
	for m: String in MAKHLUK:
		for a: String in AKSI:
			semua.append(m + "_" + a)
	for n: String in semua:
		var x: AudioStream = s.get_stream(n)
		cek(x is AudioStreamOggVorbis and x.resource_path.begins_with("res://assets/nadir/suara/"), "berkas " + n)
		if x == null:
			continue
		var harus := n in PUTAR or n in LATAR
		cek(x is AudioStreamOggVorbis and x.loop == harus, "putaran " + n)
		cek(x.get_length() > 0.04, "panjang " + n)
		if n in LATAR:
			cek(x.get_length() >= 38.0 and x.get_length() <= 62.0, "panjang latar " + n)
	# setiap nama yang dipanggil skrip permainan punya berkas
	var re := RegEx.create_from_string("\\b(?:sfx|_bunyi|play_ui|play_at|get_stream|loop_on|ulang)\\((?:\\w+, )?\"([a-z0-9_]+)\"")
	for folder: String in ["res://scripts/", "res://scripts/game/", "res://scripts/nv2/", "res://scripts/nv3/"]:
		for f in DirAccess.get_files_at(folder):
			if f.ends_with(".gd") and f != "sfx.gd":
				for h in re.search_all(FileAccess.get_file_as_string(folder + f)):
					if h.get_string(1).ends_with("_"):
						continue                          # awalan yang disambung saat jalan ("tembak_" + id)
					cek(s.punya(h.get_string(1)), "%s memanggil %s" % [f, h.get_string(1)])
	# varian tidak berulang langsung
	for n: String in ["langkah_besi", "tembak_p9", "awak_diam", "pisau_ayun"]:
		var lalu: AudioStream = null
		var beda := {}
		var sama := 0
		for i in 60:
			var x: AudioStream = s.get_stream(n)
			sama += int(x == lalu)
			lalu = x
			beda[x] = true
		cek(sama == 0 and beda.size() >= 3, "varian acak " + n)
	# cadangan sintesis tetap hidup untuk nama tanpa berkas
	cek(s.get_stream("tidak_ada") is AudioStreamWAV, "cadangan sintesis")
	cek(s._make("geram") is AudioStreamWAV, "sintesis lama")
	# kolam
	await process_frame
	var awal: int = s.get_child_count() + s._wadah.get_child_count()
	for i in 300:
		var p: AudioStreamPlayer3D = s.play_at(["langkah_besi", "tembak", "motor", "geram"][i % 4], Vector3(i % 7, 0, 0), -30.0)
		cek(p != null and p.playing, "play_at main") if i % 50 == 0 else null
		if p != null and p.stream is AudioStreamOggVorbis and p.stream.loop:
			cek(false, "play_at menahan aliran berulang")
		s.play_ui("klik", -30.0)
	await tunggu(0.2)
	cek(s.get_child_count() + s._wadah.get_child_count() == awal, "kolam tidak tumbuh")
	cek(s._kolam.size() == 24, "kolam 24")
	var hapus: AudioStreamPlayer3D = s.play_at("klik", Vector3.ZERO)
	hapus.queue_free()
	await tunggu(0.1)
	for i in 30:
		cek(s.play_at("klik", Vector3.ZERO, -30.0) != null, "kolam pulih setelah pemutar dihapus")
	# berulang yang dipanggil sekali: tepi dipudarkan, volume kembali untuk bunyi berikutnya
	var a1: AudioStreamPlayer3D = s.play_at("uap", Vector3.ZERO, -5.0)
	cek(a1.volume_db < -30.0, "tepi berulang mulai pelan")
	await tunggu(0.3)
	cek(absf(a1.volume_db + 5.0) < 0.6, "tepi berulang naik")
	# selesai sendiri
	for p: AudioStreamPlayer3D in s._kolam:
		p.stop()
	var q: AudioStreamPlayer3D = s.play_at("klik", Vector3.ZERO, -30.0)
	await tunggu(1.2)
	cek(not q.playing, "pemutar kolam selesai sendiri")
	# loop_on
	var n3 := Node3D.new()
	root.add_child(n3)
	var l: AudioStreamPlayer3D = s.loop_on(n3, "turbin", -20.0)
	cek(l.playing and l.stream.loop and l.get_parent() == n3, "loop_on")
	n3.queue_free()
	# latar
	s.latar("dok", -14.0, 0.3)
	await tunggu(0.6)
	var d: AudioStreamPlayer = s._lapis["latar_dok"]["p"]
	cek(d.playing and absf(d.volume_db + 14.0) < 0.5, "latar naik")
	s.latar("latar_mesin", -12.0, 0.6)
	await tunggu(0.3)
	cek(s._lapis.size() == 2 and d.volume_db < -14.5, "silang-pudar berjalan")
	var e: AudioStreamPlayer = s._lapis["latar_mesin"]["p"]
	var daya := pow(d.volume_linear / db_to_linear(-14.0), 2) + pow(e.volume_linear / db_to_linear(-12.0), 2)
	cek(absf(daya - 1.0) < 0.2, "daya silang-pudar tetap (%.2f)" % daya)
	await tunggu(0.7)
	cek(s._lapis.size() == 1 and not is_instance_valid(d) and absf(e.volume_db + 12.0) < 0.5, "latar lama dibuang")
	for i in 12:                                      # pintu antar ruang dibuka-tutup cepat
		s.latar(["dok", "mesin", "aman"][i % 3], -14.0, 0.2)
		await process_frame
	await tunggu(0.6)
	cek(s._lapis.size() == 1, "ganti cepat tidak menumpuk")
	s.latar_tempur(true)
	s.latar_tempur(true)
	await tunggu(0.2)
	cek(s._lapis.has("tempur") and s._lapis.size() == 2, "lapisan tempur")
	s.latar_tempur(true, "bos")
	await tunggu(0.2)
	cek(s._lapis.has("bos") and s._lapis["tempur"]["henti"], "ganti ke bos")
	s.latar("bos", -14.0, 0.2)
	s.latar_tempur(true)
	cek(s._tempur == "", "lapisan tempur diam saat latar bos")
	for i in 4:
		s.play_ui("detak_jantung", -30.0)
	cek(s._ui_pool.filter(func(p: AudioStreamPlayer) -> bool: return p.playing and p.stream.resource_path == "" and p.stream.get_length() > 4.0).size() == 1, "detak jantung tidak menumpuk")
	s.ulang("detak_jantung", true)
	s.ulang("detak_jantung", true)
	cek(s._lapis.has("detak_jantung"), "ulang nyala")
	s.ulang("detak_jantung", false, -8.0, 0.1)
	s.latar_tempur(false)
	s.hentikan_latar(0.2)
	for i in 60:                                      # mesin sibuk: tween boleh terlambat, tetapi harus selesai
		await tunggu(0.25)
		if s._lapis.is_empty():
			break
	await process_frame
	cek(s._lapis.is_empty(), "semua lapisan berhenti")
	cek(s.get_child_count() + s._wadah.get_child_count() == awal, "tidak ada pemutar tersisa")
	cek(AudioServer.get_bus_send(AudioServer.get_bus_index("Ruang")) == &"Suara" and AudioServer.get_bus_send(AudioServer.get_bus_index("Suara")) == &"Master", "rute bus")
	print("RINGKASAN uji_suara: LULUS=%d GAGAL=%d, %d nama" % [lulus, gagal, semua.size()])
	quit(1 if gagal > 0 else 0)
