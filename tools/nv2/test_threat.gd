extends SceneTree
## Uji sistem ancaman V2 pada lantai uji sintetis (peta V2 asli dibangun pekerja lain).
##   godot --headless --path . --script res://tools/nv2/test_threat.gd -- [bagian ...]
## Bagian: data total aktif kontak spawn tanda penyelam penghantam c03 k2b03 pulih pendengar sektor
##         mode lacak jeda rute (tanpa argumen = semua). Keluaran: LULUS/GAGAL per pemeriksaan.
## Tidak melemahkan pemeriksaan: setiap GAGAL menandai kode keluar 1.

const Lantai := preload("res://tools/nv2/lantai_uji_threat.gd")
const SesiS := preload("res://tools/nv2/sesi_uji_threat.gd")
const PemainS := preload("res://tools/nv2/pemain_uji.gd")
const ThreatS := preload("res://scripts/nv2/threat.gd")
const MonS := preload("res://scripts/nv2/monster_v2.gd")

var gagal := 0
var lulus := 0
var terhalang_n := 0
var baris: Array = []
var dunia: Node3D
var L
var ses
var pl
var th


func cek(kode: String, nama: String, ok: bool, detail := "") -> void:
	var s := "%s  %s  %s %s" % ["LULUS" if ok else "GAGAL", kode, nama, ("— " + detail) if detail != "" else ""]
	print(s)
	baris.append(s)
	if ok:
		lulus += 1
	else:
		gagal += 1


func terhalang(kode: String, nama: String, detail := "") -> void:
	var s := "TERHALANG  %s  %s %s" % [kode, nama, ("— " + detail) if detail != "" else ""]
	print(s)
	baris.append(s)
	terhalang_n += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func detik(s: float) -> void:
	if paused:
		await frames(int(round(s * 15.0)))
		return
	## menunggu s detik WAKTU PERMAINAN (th.waktu); waktu nyata lebih singkat karena Engine.time_scale
	if th == null or not is_instance_valid(th):
		await frames(int(round(s * 60.0)))
		return
	var w0: float = th.waktu
	while th.waktu - w0 < s:
		await physics_frame


func dunia_baru(mode := 1, data_override: Dictionary = {}) -> void:
	if dunia != null:
		dunia.queue_free()
		await process_frame
		await process_frame
	paused = false
	dunia = Node3D.new()
	dunia.name = "Dunia"
	root.add_child(dunia)
	L = Lantai.new()
	L.bangun(dunia)
	ses = SesiS.new()
	ses.mode = mode
	dunia.add_child(ses)
	pl = PemainS.new()
	dunia.add_child(pl)
	pl.global_position = Vector3(0, 1.05, 8)
	pl.hadap(Vector3(0, 0, 1))        # menghadap selatan: ruang di utara tidak terlihat
	th = ThreatS.new()
	if not data_override.is_empty():
		th.data_override = data_override
	dunia.add_child(th)
	await frames(4)
	th.siapkan(ses, L.akar, pl)
	await frames(2)


func tp(kaki: Vector3) -> void:
	pl.global_position = kaki + Vector3(0, 1.05, 0)
	pl.velocity = Vector3.ZERO
	pl.kecepatan_cmd = Vector3.ZERO


func kaki() -> Vector3:
	return pl.global_position - Vector3(0, 1.05, 0)


func jalan_ke(target: Vector3, kecepatan := 3.0, tol := 0.35, maks := 40.0) -> bool:
	var w0: float = th.waktu
	while th.waktu - w0 < maks:
		var d := target - kaki()
		d.y = 0.0
		if d.length() <= tol:
			pl.kecepatan_cmd = Vector3.ZERO
			return true
		pl.kecepatan_cmd = d.normalized() * kecepatan
		await physics_frame
	pl.kecepatan_cmd = Vector3.ZERO
	return false


func spawn_paksa(sid: String, abaikan_cek := false):
	var s: Dictionary = th.slots[sid]
	if s.status == "belum":
		th._set_status(sid, "menunggu", "uji")
	if abaikan_cek:
		th._pasang_node(sid, th.marker_pos("SP_" + sid))
	else:
		th._coba_spawn(sid)
	return s.node


func tunggu(fn: Callable, maks: float) -> bool:
	var w0: float = th.waktu
	while th.waktu - w0 < maks:
		if fn.call():
			return true
		await physics_frame
	return fn.call()


func hadap_semua() -> void:
	for m in get_nodes_in_group("monster_v2"):
		if is_instance_valid(m) and m.state != MonS.S.DEAD:
			m._hadap_langsung(kaki() - m.global_position)


func _pp(a: Array) -> Array[Vector3]:
	var r: Array[Vector3] = []
	for v in a:
		r.append(v)
	return r


func hitung_grup() -> int:
	var n := 0
	for m in get_nodes_in_group("monster_v2"):
		if is_instance_valid(m):
			n += 1
	return n


func _initialize() -> void:
	# percepat waktu nyata: langkah fisika tetap 1/60 dtk permainan (semua pengukuran memakai waktu permainan)
	var es := OS.get_environment("NV2_ESKALA")
	var skala: float = float(es) if es != "" else 4.0
	Engine.physics_ticks_per_second = int(60.0 * skala)      # delta tetap 1/60 dtk permainan
	Engine.time_scale = skala
	Engine.max_physics_steps_per_frame = 64
	_jalankan.call_deferred()


func _jalankan() -> void:
	var args := OS.get_cmdline_user_args()
	var semua := ["data", "total", "aktif", "kontak", "spawn", "tanda", "penyelam", "penghantam", "c03", "k2b03",
		"k2lain", "pulih", "pendengar", "sektor", "mode", "lacak", "jeda", "rute", "marker", "buntu", "kaleng", "b03_7", "muat", "c03b", "perf"]
	var bagian: Array = semua if args.is_empty() else Array(args)
	var mulai := Time.get_ticks_msec()
	for b in bagian:
		print("=== bagian: ", b)
		match b:
			"data": await t_data()
			"total": await t_total()
			"aktif": await t_aktif()
			"kontak": await t_kontak()
			"spawn": await t_spawn()
			"tanda": await t_tanda()
			"penyelam": await t_penyelam()
			"penghantam": await t_penghantam()
			"c03": await t_c03()
			"k2b03": await t_k2b03()
			"k2lain": await t_k2lain()
			"pulih": await t_pulih()
			"pendengar": await t_pendengar()
			"sektor": await t_sektor()
			"mode": await t_mode()
			"lacak": await t_lacak()
			"jeda": await t_jeda()
			"rute": await t_rute()
			"marker": await t_marker()
			"buntu": await t_buntu()
			"kaleng": await t_kaleng()
			"b03_7": await t_b03_7()
			"muat": await t_muat()
			"c03b": await t_c03b()
			"perf": await t_perf()
	print("=== RINGKASAN: LULUS=%d GAGAL=%d TERHALANG=%d (%.1f dtk nyata)" % [lulus, gagal, terhalang_n, (Time.get_ticks_msec() - mulai) / 1000.0])
	quit(1 if gagal > 0 else 0)


# ====================================================================== bagian-bagian
func t_data() -> void:
	await dunia_baru(1)
	var f := FileAccess.open("res://data/nv2/spawn_nv2.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	var ids := {}
	var peng := 0
	for s in d.slot:
		ids[s.id] = true
		if s.jenis == "Penghantam":
			peng += 1
	cek("D1", "26 ID unik di spawn_nv2.json", ids.size() == 26 and d.slot.size() == 26, "unik=%d" % ids.size())
	cek("D2", "tepat satu Penghantam (ID tunggal C03-03)", peng == 1)
	for md in [[0, 12], [1, 20], [2, 26]]:
		await dunia_baru(md[0])
		cek("D3", "mode %d memuat %d slot" % [md[0], md[1]], th.slots.size() == md[1], "slot=%d" % th.slots.size())
		cek("D3b", "mode %d: batas total dari data = %d" % [md[0], md[1]], int(th.mode_def.total) == md[1])


const PEMICU_RUANG := {"POS_DILEWATI": "A03", "INSIDEN_SELESAI": "A03", "SIMPANG_DITINGGALKAN": "A03",
	"KAPAL_DITANDAI": "A05a", "LORONG_DIMASUKI": "A05a", "CERUK_DILEWATI": "A05a", "BENGKEL_TERLIHAT": "B01",
	"BARANG_PERTAMA": "B01", "MODUL_TERPASANG": "B01", "DAYA_AKTIF": "B01", "GALERI_AMAN": "B03", "LAB_DILALUI": "B03",
	"JEJAK_SATU": "B03", "JEJAK_DUA": "B03", "JEJAK_TIGA": "B03", "KOPER_DIAMBIL": "B05", "GUDANG_DIMASUKI": "B05",
	"AKTUATOR_DIAMBIL": "B05", "KAMERA_MUAT": "C03", "PINTU_BERAT": "C03"}


func ke_koridor(ruang: String) -> void:
	tp(Vector3(float(L.pusat[ruang]), 0, 8.0))
	pl.hadap(Vector3(0, 0, 1))


func fire_semua(kill := true, maks_detik := 90.0) -> void:
	## menembakkan seluruh pemicu perjalanan menurut progres; pemain berdiri di koridor depan ruang terkait;
	## makhluk disingkirkan agar batas aktif tidak menahan hitungan total
	var urut := ["POS_DILEWATI", "INSIDEN_SELESAI", "SIMPANG_DITINGGALKAN", "KAPAL_DITANDAI", "LORONG_DIMASUKI",
		"CERUK_DILEWATI", "BENGKEL_TERLIHAT", "BARANG_PERTAMA", "MODUL_TERPASANG", "DAYA_AKTIF", "GALERI_AMAN",
		"LAB_DILALUI", "JEJAK_SATU", "JEJAK_DUA", "JEJAK_TIGA", "KOPER_DIAMBIL", "GUDANG_DIMASUKI", "AKTUATOR_DIAMBIL",
		"KAMERA_MUAT"]
	for p in urut:
		ke_koridor(PEMICU_RUANG[p])
		th.pemicu(p)
		await detik(1.6)
		if kill:
			_singkirkan_semua()
		await detik(0.8)
		if kill:
			_singkirkan_semua()
		await detik(0.6)
		if kill:
			_singkirkan_semua()
	ke_koridor("C03")
	th.pemicu("PINTU_BERAT")
	for i in 60:
		await detik(0.5)
		if kill:
			_singkirkan_semua()


func _singkirkan_semua() -> void:
	for sid in th.slots:
		var m = th.slots[sid].node
		if m != null and is_instance_valid(m) and m.state != MonS.S.DEAD and m.state != MonS.S.DORMANT:
			if m.kind == "penghantam":
				if th.slots[sid].status == "hadir" and m.global_position.distance_to(th.marker_pos("SP_C03-03")) > 7.0:
					th._pensiunkan(sid, "selesai_uji")
			else:
				m.die()


func t_total() -> void:
	var yang_benar := {0: 12, 1: 20, 2: 26}
	for md in [0, 1, 2]:
		await dunia_baru(md)
		ses.hp_max = 1e9
		ses.hp = 1e9
		await fire_semua(true)
		var hadir: int = th.total_dimunculkan()
		cek("T1", "mode %d: total individu unik sepanjang perjalanan = %d" % [md, yang_benar[md]], hadir == yang_benar[md],
			"hadir=%d" % hadir)
		var ganda := 0
		var seen := {}
		for m in get_nodes_in_group("monster_v2"):
			if seen.has(m.id):
				ganda += 1
			seen[m.id] = true
		cek("T1b", "mode %d: tak ada ID ganda di dunia" % md, ganda == 0)
		var tdk_dlm_mode := 0
		for sid in th.slot_luar_mode:
			if th.slots.has(sid):
				tdk_dlm_mode += 1
		cek("T1c", "mode %d: %d slot luar mode tak pernah muncul" % [md, th.slot_luar_mode.size()], tdk_dlm_mode == 0)
	# batas total ditegakkan walau data memuat slot berlebih (12 pada Cerita)
	var f := FileAccess.open("res://data/nv2/spawn_nv2.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	for i in 6:
		d.slot.append({"id": "X%02d" % i, "sektor": "B05", "mulai": "Cerita", "jenis": "Perayap", "asal": "uji",
			"pemicu": "KOPER_DIAMBIL", "tanda": "uji", "patroli": "", "respons": ""})
	await dunia_baru(0, d)
	for i in 6:
		L.marker("SP_X%02d" % i, Vector3(L.pusat["B05"] - 5.0 + i * 2.0, 0, -12), {"room": "B05",
			"patrol": [Vector3(L.pusat["B05"] - 5.0 + i * 2.0, 0, -12), Vector3(L.pusat["B05"], 0, -6)], "escape": Vector3(L.pusat["B05"], 0, -13)})
	th._kumpulkan_marker()
	ses.hp_max = 1e9
	ses.hp = 1e9
	await fire_semua(true)
	cek("T1d", "batas total Cerita = 12 walau data berisi 18 slot", th.total_dimunculkan() <= 12 and th.total_dimunculkan() > 0,
		"hadir=%d slot=%d" % [th.total_dimunculkan(), th.slots.size()])
	var alasan_total := 0
	for e in th.log_peristiwa:
		if e.alasan == "batas_total":
			alasan_total += 1
	cek("T1e", "penundaan karena batas_total tercatat", alasan_total > 0, "n=%d" % alasan_total)


func t_aktif() -> void:
	for md in [[0, 2, 1], [1, 3, 2], [2, 4, 3]]:
		await dunia_baru(md[0])
		ses.hp_max = 1e9
		ses.hp = 1e9
		# semua pemicu sekaligus, tanpa menyingkirkan: batas aktif harus menahan sisanya
		for p in ThreatS.PEMICU_DIKENAL:
			if p != "PINTU_BERAT":
				th.pemicu(p)
		await detik(8.0)
		var st: Dictionary = th.statistik()
		cek("A1", "mode %d: aktif di sekitar pemain tidak melebihi %d" % [md[0], md[1]], int(st.maks_aktif) <= md[1],
			"maks=%d" % int(st.maks_aktif))
		var tunda := 0
		for e in th.log_peristiwa:
			if e.alasan == "batas_aktif":
				tunda += 1
		cek("A2", "mode %d: penundaan batas_aktif tercatat (kandidat menunggu, tidak muncul)" % md[0], tunda > 0, "n=%d" % tunda)
	# batas pengejar: paksa banyak makhluk mengejar sekaligus
	for md in [[0, 1], [1, 2], [2, 3]]:
		await dunia_baru(md[0])
		ses.hp_max = 1e9
		ses.hp = 1e9
		var ms: Array = []
		for i in 5:
			var sid: String = ["A03-01", "A03-02", "A03-03", "A05a-01", "A05a-02"][i]
			if th.slots.has(sid):
				var m = spawn_paksa(sid, true)
				ms.append(m)
		await detik(2.0)
		tp(Vector3(L.pusat["A03"], 0, -6))
		pl.hadap(Vector3(0, 0, 1))
		for m in ms:
			m.global_position = Vector3(L.pusat["A03"] + randf_range(-4, 4), 0, -9)
			m._mulai_chase()
		var maks := 0
		var diag := ""
		for i in 120:
			await physics_frame
			var n: int = th._jumlah_mengejar()
			if n > maks and n > md[1]:
				diag = ""
				for m in ms:
					diag += "%s:%s " % [m.id, MonS.S.keys()[m.state]]
			maks = maxi(maks, n)
		if diag != "":
			print("  diag: ", diag)
		cek("A3", "mode %d: pengejar bersamaan tidak melebihi %d" % [md[0], md[1]], maks <= md[1], "maks=%d" % maks)
		var bukan_pengejar := 0
		var ok_bukan := true
		for m in ms:
			if not m.hitung_mengejar():
				bukan_pengejar += 1
				if not (m.state in [MonS.S.MENGAMATI, MonS.S.SELIDIK, MonS.S.PATROL, MonS.S.SEARCH, MonS.S.IDLE, MonS.S.PULIH_SERANG, MonS.S.ANCANG, MonS.S.KEDATANGAN]):
					ok_bukan = false
		cek("A4", "mode %d: batas pengejar dipakai penuh (%d) dan sisanya mengamati/menyelidik/berpatroli" % [md[0], md[1]], maks == md[1] and ok_bukan and bukan_pengejar >= ms.size() - md[1], "maks=%d bukan=%d" % [maks, bukan_pengejar])


func t_kontak() -> void:
	await dunia_baru(2)
	ses.hp_max = 100000.0
	ses.hp = 100000.0
	var ms: Array = []
	for sid in ["A03-01", "A03-02", "A03-03"]:
		ms.append(spawn_paksa(sid, true))
	tp(Vector3(L.pusat["A03"], 0, -7))
	pl.hadap(Vector3(0, 0, -1))
	await detik(2.0)
	var p0 := kaki()
	for i in ms.size():
		var m = ms[i]
		var ang := TAU * float(i) / 3.0
		m.global_position = p0 + Vector3(cos(ang), 0, sin(ang)) * 1.3
		m.global_position.y = 0.0
		m._arr_t = 2.0
		m.set_state(MonS.S.PATROL)
	var maks_kontak := 0
	var fc := 0
	var hits := []
	var _w1: float = th.waktu
	while th.waktu - _w1 < 25:
		await physics_frame
		var k := 0
		for m in ms:
			if m.dalam_kontak():
				k += 1
		maks_kontak = maxi(maks_kontak, k)
		fc += 1
		if fc % 100 == 0:
			for m in ms:
				if m.state != MonS.S.ANCANG and m.state != MonS.S.TERJANG and m.state != MonS.S.PULIH_SERANG:
					m.global_position = kaki() + Vector3(1.2, 0, 0) + Vector3(0, 0.0, 0)
	cek("K1", "satu hak serang: tak pernah >1 penyerang dalam fase kontak", maks_kontak <= 1 and int(th.stat.pelanggaran_kontak) == 0,
		"maks_kontak=%d pelanggaran=%d" % [maks_kontak, int(th.stat.pelanggaran_kontak)])
	var kl: Array = th.kerusakan_log
	cek("K2", "serangan benar-benar terjadi pada uji kontak (>=2 cedera)", kl.size() >= 2, "cedera=%d" % kl.size())
	var jarak_ok := true
	var min_gap := 99.0
	for i in range(1, kl.size()):
		var g: float = kl[i].t - kl[i - 1].t
		min_gap = minf(min_gap, g)
		if g < 1.49:
			jarak_ok = false
	cek("K3", "kerusakan beruntun dibatasi >=1,5 dtk (2 dtk setelah insiden pembuka)", jarak_ok, "gap_min=%.2f" % min_gap)
	var kunci := {}
	var ganda := false
	for e in kl:
		if kunci.has(e.atk):
			ganda = true
		kunci[e.atk] = true
	cek("K4", "satu pasangan serangan-korban kena sekali (ID serangan unik)", not ganda)
	if kl.size() >= 2:
		cek("K5", "cedera pertama A03 (insiden pembuka) memberi perlindungan 2 dtk; berikutnya 1,5 dtk",
			is_equal_approx(float(kl[0].grace), 2.0) and bool(kl[0].pembuka) and is_equal_approx(float(kl[1].grace), 1.5) and not bool(kl[1].pembuka),
			"grace0=%s grace1=%s" % [str(kl[0].grace), str(kl[1].grace)])
	cek("K6", "cedera persen HP maks via session.terima_kerusakan", ses.kerusakan.size() == kl.size() and ses.kerusakan.size() > 0)
	if ses.kerusakan.size() > 0:
		var j: float = ses.kerusakan[0].jumlah
		cek("K7", "Perayap melukai 20% HP maks", absf(j - 20.0 / 100.0 * 100000.0) < 1.0 or absf(j - 0.2 * 100000.0) < 1.0, "jumlah=%.0f" % j)


func t_spawn() -> void:
	# a) kamera
	await dunia_baru(1)
	var cx: float = L.pusat["A03"]
	var sp := th.markers["SP_A03_01"] as Marker3D
	sp.global_position = Vector3(cx, 0, -10)
	tp(Vector3(cx, 0, 9))
	pl.hadap(Vector3(0, 0, -1))
	await frames(3)
	th._set_status("A03-01", "menunggu", "uji")
	cek("S1", "tidak muncul di kamera utama (garis pandang terbuka lewat pintu)", th.cek_spawn("A03-01") == "di_kamera", th.cek_spawn("A03-01"))
	await detik(1.2)
	cek("S1b", "slot menunggu, tidak ada tubuh saat terlihat", th.slots["A03-01"].status == "menunggu" and th.slots["A03-01"].node == null)
	pl.hadap(Vector3(0, 0, 1))
	var ok := await tunggu(func(): return th.slots["A03-01"].status == "hadir", 3.0)
	cek("S1c", "setelah kamera berpaling, slot yang tertunda muncul (periksa ulang berkala)", ok, th.slots["A03-01"].alasan)
	# b) titik pulih
	await dunia_baru(1)
	var sp2 := th.markers["SP_A05a_01"] as Marker3D
	L.marker("CPX", sp2.global_position + Vector3(1.5, 0, 0), {"room": "A05a"})
	th._kumpulkan_marker()
	th.cp_sekarang = "CPX"
	th._set_status("A05a-01", "menunggu", "uji")
	cek("S2", "tidak muncul di titik pulih (<3 m)", th.cek_spawn("A05a-01") == "dekat_titik_pulih", th.cek_spawn("A05a-01"))
	th.cp_sekarang = "CP0"
	cek("S2b", "jauh dari titik pulih: boleh", th.cek_spawn("A05a-01") == "", th.cek_spawn("A05a-01"))
	# c) interaksi wajib
	await dunia_baru(1)
	var sp3 := th.markers["SP_B05_01"] as Marker3D
	L.marker("I_UJI", sp3.global_position + Vector3(1.0, 0, 1.0), {"room": "B05", "stand": Vector3.ZERO, "look": Vector3.ZERO, "radius": 1.6})
	th._kumpulkan_marker()
	th._set_status("B05-01", "menunggu", "uji")
	cek("S3", "tidak muncul di atas interaksi wajib (<3 m)", th.cek_spawn("B05-01") == "dekat_interaksi", th.cek_spawn("B05-01"))
	# d) pintu keluar satu-satunya
	await dunia_baru(1)
	var cx4: float = L.pusat["A03"]
	tp(Vector3(cx4, 0, -13))
	pl.hadap(Vector3(0, 0, -1))
	var sp4 := th.markers["SP_A03_01"] as Marker3D
	sp4.global_position = Vector3(cx4 + 0.3, 0, -3.0)
	await frames(3)
	th._set_status("A03-01", "menunggu", "uji")
	var r4: String = th.cek_spawn("A03-01")
	cek("S4", "tidak muncul di jalur keluar (pintu) pemain", r4 == "di_pintu_keluar", r4)
	# e) mengapit
	await dunia_baru(2)
	ses.hp_max = 1e9
	ses.hp = 1e9
	var a = spawn_paksa("A03-01", true)
	a.global_position = Vector3(cx4 - 6, 0, -9)
	tp(Vector3(cx4, 0, -9))
	pl.hadap(Vector3(0, 0, -1))
	th.markers["SP_A03_02"].global_position = Vector3(cx4 + 6.5, 0, -9)
	th._set_status("A03-02", "menunggu", "uji")
	await detik(0.5)
	th.grace_sisa = 0.0
	cek("S5", "tidak mengapit pemain dari dua sisi dalam lorong (alasan harus 'mengapit')", th.cek_spawn("A03-02") == "mengapit", th.cek_spawn("A03-02"))
	# f) jarak min 6 m
	await dunia_baru(1)
	tp(Vector3(L.pusat["B03"], 0, -12))
	th._set_status("B03-01", "menunggu", "uji")
	th.markers["SP_B03_01"].global_position = Vector3(L.pusat["B03"] + 3.0, 0, -12)
	cek("S6", "jarak awal minimal 6 m dari pemain", th.cek_spawn("B03-01") == "terlalu_dekat_pemain", th.cek_spawn("B03-01"))
	# g) pensiun kandidat yang terlewat
	await dunia_baru(1)
	th._set_status("B05-01", "menunggu", "uji")
	tp(Vector3(L.pusat["B05"], 0, -6))
	th.markers["SP_B05_01"].global_position = Vector3(L.pusat["B05"] - 6.5, 0, -12.5)
	L.marker("I_BLOK", Vector3(L.pusat["B05"] - 6.5, 0, -12.0), {"room": "B05"})
	th._kumpulkan_marker()
	await detik(1.0)
	cek("S7a", "kandidat tertunda selama pemain masih di sektor", th.slots["B05-01"].status == "menunggu", th.slots["B05-01"].alasan)
	tp(Vector3(0, 0, 8))
	await detik(8.0)
	cek("S7b", "setelah pemain melewati sektor, kandidat dipensiunkan (tidak disusulkan)", th.slots["B05-01"].status == "selesai" and th.slots["B05-01"].alasan == "dilewati",
		"%s/%s" % [th.slots["B05-01"].status, th.slots["B05-01"].alasan])
	# h) sektor aman
	await dunia_baru(1)
	L.marker("SP_UJI_AMAN", Vector3(0, 0, 4), {"room": "AB", "patrol": [Vector3(0, 0, 4), Vector3(3, 0, 4)], "escape": Vector3(0, 0, 4)})
	th._kumpulkan_marker()
	th.slots["A03-01"].def["asal"] = "uji"
	th.markers["SP_A03_01"].set_meta("room", "A01")
	th._set_status("A03-01", "menunggu", "uji")
	cek("S8", "slot berpenanda di sektor aman (A01) tak pernah muncul", th.cek_spawn("A03-01") == "sektor_aman", th.cek_spawn("A03-01"))
	# i) kapsul bebas
	await dunia_baru(1)
	th.markers["SP_B03_01"].global_position = Vector3(L.pusat["B03"] - 14.1, 0, -8)   # menembus dinding barat B03
	th._set_status("B03-01", "menunggu", "uji")
	cek("S9", "kapsul harus bebas dari dinding", th.cek_spawn("B03-01") == "kapsul_terhalang", th.cek_spawn("B03-01"))
	# k) sesi menolak (ancaman_diizinkan) dan perlindungan pembuka
	await dunia_baru(1)
	ke_koridor("A03")
	ses.tolak_ancaman = ["A03-01"]
	th._set_status("A03-01", "menunggu", "uji")
	cek("S11", "session.ancaman_diizinkan(id)=false menunda slot", th.cek_spawn("A03-01") == "sesi_menolak", th.cek_spawn("A03-01"))
	th._set_status("A03-02", "menunggu", "uji")
	th.grace_sisa = 1.0
	cek("S12", "A03-02 menunggu perlindungan pembuka habis", th.cek_spawn("A03-02") == "perlindungan_pembuka", th.cek_spawn("A03-02"))
	th.grace_sisa = 0.0
	cek("S12b", "perlindungan pembuka habis: A03-02 boleh", th.cek_spawn("A03-02") == "", th.cek_spawn("A03-02"))
	# j) penanda hilang
	await dunia_baru(1)
	th.markers.erase("SP_A03_01")
	th._set_status("A03-01", "menunggu", "uji")
	cek("S10", "penanda SP hilang: tidak muncul, alasan jelas (Terhalang oleh peta)", th.cek_spawn("A03-01") == "marker_tidak_ada")


func t_tanda() -> void:
	# tiap jenis: tanda (bunyi + takarir + visual) sebelum bahaya, ancang >= nilai NV2 10
	var uji := [["perayap", "A03-01", 0.6], ["pendengar", "B01-01", 0.5], ["penyelam", "B03-01", 1.2], ["penghantam", "C03-03", 1.8]]
	for u in uji:
		await dunia_baru(1)
		ses.hp_max = 1000.0
		ses.hp = 1000.0
		var sid: String = u[1]
		var m = spawn_paksa(sid, true)
		var cx: float = L.pusat[th.slots[sid].def.sektor]
		m.patrol_points = _pp([m.global_position, m.global_position])
		m._arr_t = 2.0
		m.set_state(MonS.S.IDLE)
		if u[0] == "pendengar":
			tp(m.global_position + Vector3(1.0, 0, 1.0))
		else:
			tp(m.global_position + Vector3(0, 0, 5.0 if u[0] != "perayap" else 2.6))
		pl.hadap(Vector3(0, 0, -1))
		hadap_semua()
		await detik(14.0)
		var kl: Array = th.kerusakan_log
		var ok_tanda := true
		var min_ancang := 99.0
		var min_melee := 99.0
		var detail := ""
		for e in kl:
			var atk: String = e.atk
			var t_ancang := -1.0
			var jenis_anc := ""
			for tt in th.tanda_log:
				if tt.atk == atk and (tt.jenis == "ancang" or tt.jenis == "ancang_melee") and t_ancang < 0.0:
					t_ancang = tt.t
					jenis_anc = tt.jenis
			if t_ancang < 0.0 or e.t - t_ancang < 0.0:
				ok_tanda = false
				detail = "tanpa tanda sebelum cedera " + atk
			elif jenis_anc == "ancang":
				min_ancang = minf(min_ancang, e.t - t_ancang)
			else:
				min_melee = minf(min_melee, e.t - t_ancang)
		cek("N1", "%s: ada serangan terjadi pada uji" % u[0], kl.size() > 0, "cedera=%d" % kl.size())
		cek("N2", "%s: setiap cedera didahului tanda ancang (ID serangan sama)" % u[0], ok_tanda, detail)
		var punya_bunyi := false
		for s in th.sfx_log:
			if s.nama in ["gesek", "klik_pendengar", "cakar", "dentum", "geram"]:
				punya_bunyi = true
		cek("N3", "%s: tanda bunyi dan takarir dari peristiwa yang sama" % u[0], punya_bunyi and ses.takarirs.size() > 0,
			"sfx=%d takarir=%d" % [th.sfx_log.size(), ses.takarirs.size()])
		if min_ancang < 90.0:
			cek("N4", "%s: jeda ancang terjangan >= %.1f dtk" % [u[0], u[2]], min_ancang >= float(u[2]) - 0.05, "min=%.2f" % min_ancang)
		if min_melee < 90.0:
			cek("N5", "%s: jeda ancang pukulan kontak >= %.2f dtk" % [u[0], float(MonS.CFG[u[0]].melee_windup)], min_melee >= float(MonS.CFG[u[0]].melee_windup) - 0.05, "min=%.2f" % min_melee)


func t_penyelam() -> void:
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	var c3: float = L.pusat["B03"]
	var m = spawn_paksa("B03-01", true)
	m.global_position = Vector3(c3 - 12.0, 0, -11.5)
	m.patrol_points = _pp([m.global_position, m.global_position])
	m._arr_t = 2.0
	m.set_state(MonS.S.IDLE)
	tp(Vector3(c3 + 2.0, 0, -11.5))
	pl.hadap(Vector3(-1, 0, 0))
	hadap_semua()
	var pos_terjang: Array = []
	var arah_awal := Vector3.ZERO
	var t_ancang := -1.0
	var t_terjang := -1.0
	var t_akhir := -1.0
	var t_waktu := 0.0
	var _ts_t_waktu: float = th.waktu
	var geser_mulai := false
	var kena := 0
	var sebelum: int = ses.kerusakan.size()
	var _w2: float = th.waktu
	while th.waktu - _w2 < 14:
		await physics_frame
		t_waktu = th.waktu - _ts_t_waktu
		if m.state == MonS.S.ANCANG and t_ancang < 0.0:
			t_ancang = t_waktu
			arah_awal = m._dir
			geser_mulai = true
		if geser_mulai and m.state == MonS.S.ANCANG:
			pl.kecepatan_cmd = Vector3(0, 0, 3.0)      # mengelak menyamping selama ancang
		if m.state == MonS.S.TERJANG:
			if t_terjang < 0.0:
				t_terjang = t_waktu
				pl.kecepatan_cmd = Vector3.ZERO
			pos_terjang.append(m.global_position)
		if t_terjang > 0.0 and m.state == MonS.S.PULIH_SERANG and t_akhir < 0.0:
			t_akhir = t_waktu
			break
	pl.kecepatan_cmd = Vector3.ZERO
	cek("P1", "Penyelam: ancang terlihat dahulu (tanda) sebelum terjang", t_ancang > 0.0 and t_terjang > t_ancang)
	cek("P2", "Penyelam: ancang 1,2 dtk (mode Normal)", absf((t_terjang - t_ancang) - 1.2) < 0.08, "ancang=%.2f" % (t_terjang - t_ancang))
	var dev := 0.0
	if pos_terjang.size() > 2:
		var a: Vector3 = pos_terjang[0]
		for p in pos_terjang:
			var v: Vector3 = (p - a)
			v.y = 0.0
			var perp := v - arah_awal * v.dot(arah_awal)
			dev = maxf(dev, perp.length())
	cek("P3", "Penyelam menerjang LURUS (simpangan maks %.3f m dari arah terkunci)" % dev, pos_terjang.size() > 5 and dev < 0.06)
	cek("P4b", "Penyelam: langkah fisika maks %.3f m/langkah (tanpa teleport)" % m.maks_langkah, m.maks_langkah < 0.25)
	cek("P4", "Penyelam tidak berbelok walau pemain bergeser menyamping", ses.kerusakan.size() == sebelum, "cedera=%d" % (ses.kerusakan.size() - sebelum))
	# berhenti di pelindung/ujung, lalu jeda 2,5 dtk sebelum ancang baru
	var t0 := t_waktu
	var t_ancang2 := -1.0
	var tt := 0.0
	var _ts_tt: float = th.waktu
	var _w3: float = th.waktu
	while th.waktu - _w3 < 8:
		await physics_frame
		tt = th.waktu - _ts_tt
		if m.state == MonS.S.ANCANG:
			t_ancang2 = tt
			break
	cek("P5", "jeda setelah terjangan >= 2,5 dtk sebelum ancang berikutnya", t_ancang2 < 0.0 or t_ancang2 >= 2.4, "jeda=%.2f" % t_ancang2)
	# berhenti di pelindung solid: pemain berdiri di depan alat B03a; ia mengelak, makhluk menerjang lurus dan membentur alat
	var m2 = th.slots["B03-01"].node
	m2.global_position = Vector3(c3 - 12.0, 0, -8.0)
	m2.velocity = Vector3.ZERO
	m2.set_state(MonS.S.IDLE)
	m2._cd = 0.0
	tp(Vector3(c3 - 7.0, 0, -8.0))      # alat B03a: sisi barat di x = c3 - 5,0
	hadap_semua()
	var masuk_terjang := false
	var berhenti_x := -1000.0
	var w6: float = th.waktu
	while th.waktu - w6 < 12.0:
		await physics_frame
		if m2.state == MonS.S.ANCANG:
			pl.kecepatan_cmd = Vector3(0, 0, 3.0)
		if m2.state == MonS.S.TERJANG:
			pl.kecepatan_cmd = Vector3.ZERO
			masuk_terjang = true
		if masuk_terjang and m2.state == MonS.S.PULIH_SERANG:
			berhenti_x = m2.global_position.x
			break
	pl.kecepatan_cmd = Vector3.ZERO
	cek("P6", "Penyelam berhenti saat membentur pelindung solid (tidak menembus alat; berhenti x=%.2f, muka alat x=%.2f)" % [berhenti_x, c3 - 5.0],
		masuk_terjang and berhenti_x <= c3 - 5.0 - 0.3 and berhenti_x > c3 - 9.0)


func t_penghantam() -> void:
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	var m = spawn_paksa("C03-03", true)
	m._arr_t = 2.0
	m.set_state(MonS.S.IDLE)
	var hp0: float = m.hp
	for i in 100:
		m.hit(m.global_position + Vector3(0, 1.4, 0), 20.0, null)
		m.hit(m.global_position + Vector3(0, 2.2, 0), 20.0, null)
	cek("H1", "Penghantam tak mati oleh 200 peluru (kepala/tubuh)", m.state != MonS.S.DEAD and is_equal_approx(m.hp, hp0) and th.penghantam_aktif())
	cek("H2", "peluru memantul: teks 'Peluru memantul • Cari perlindungan'", ses.ada_toast("Peluru memantul • Cari perlindungan"))
	var kali := 0
	for t in ses.toasts:
		if t.teks == "Peluru memantul • Cari perlindungan":
			kali += 1
	cek("H3", "teks pantulan tidak membanjiri (dibatasi per 6 dtk)", kali <= 2, "n=%d" % kali)
	# jeda terjangan: ancang 1,8 dtk dan jeda 3 dtk, berhenti di kolom
	var c3: float = L.pusat["C03"]
	m.global_position = Vector3(c3 + 14.0, 0, -8.0)
	m.velocity = Vector3.ZERO
	m.patrol_points = _pp([m.global_position, m.global_position])
	m.set_state(MonS.S.IDLE)
	tp(Vector3(c3 + 7.0, 0, -8.0))
	pl.hadap(Vector3(1, 0, 0))
	hadap_semua()
	var t := 0.0
	var _ts_t: float = th.waktu
	var t_anc := -1.0
	var t_ter := -1.0
	var t_pul := -1.0
	var dev := 0.0
	var arah := Vector3.ZERO
	var awal := Vector3.ZERO
	var serbuk := false
	var _w5: float = th.waktu
	while th.waktu - _w5 < 14:
		await physics_frame
		t = th.waktu - _ts_t
		if m.state == MonS.S.ANCANG and t_anc < 0.0:
			t_anc = t
			arah = m._dir
			serbuk = m._debu != null
			pl.kecepatan_cmd = Vector3(0, 0, 3.0)
		if m.state == MonS.S.TERJANG:
			if t_ter < 0.0:
				t_ter = t
				awal = m.global_position
				pl.kecepatan_cmd = Vector3.ZERO
			var v: Vector3 = m.global_position - awal
			v.y = 0.0
			dev = maxf(dev, (v - arah * v.dot(arah)).length())
		if t_ter > 0.0 and m.state == MonS.S.PULIH_SERANG and t_pul < 0.0:
			t_pul = t
			break
	pl.kecepatan_cmd = Vector3.ZERO
	cek("H4", "Penghantam: ancang 1,8 dtk dengan serbuk pertanda", absf((t_ter - t_anc) - 1.8) < 0.08 and serbuk, "ancang=%.2f" % (t_ter - t_anc))
	cek("H5", "Penghantam menerjang lurus (simpangan %.3f m)" % dev, dev < 0.06)
	# jeda 3 dtk sebelum bisa ancang lagi
	var jeda := 0.0
	var _ts_jeda: float = th.waktu
	var ancang_lagi := false
	var _w6: float = th.waktu
	while th.waktu - _w6 < 6:
		await physics_frame
		jeda = th.waktu - _ts_jeda
		if m.state == MonS.S.ANCANG:
			ancang_lagi = true
			break
	cek("H6", "Penghantam: jeda >= 3 dtk setelah benturan", not ancang_lagi or jeda >= 2.9, "jeda=%.2f" % jeda)


func t_c03() -> void:
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	# penjaga C03 ditarik sebelum Penghantam aktif
	ke_koridor("C03")
	th.pemicu("KAMERA_MUAT")
	await detik(2.5)
	var g1: bool = th.slots["C03-01"].status == "hadir"
	cek("C1", "KAMERA_MUAT: penjaga C03-01 hadir (Normal tanpa C03-02)", g1 and not th.slots.has("C03-02"), th.slots["C03-01"].alasan)
	var gm = th.slots["C03-01"].node
	var t0: float = th.waktu
	th.pemicu("PINTU_BERAT")
	var tank_muncul := -1.0
	var aktif_saat_tank := 99
	var guard_tak_menyerang := true
	var guard_mundur_dulu := false
	var _w7: float = th.waktu
	while th.waktu - _w7 < 40:
		await physics_frame
		if th.slots["C03-01"].status == "mundur":
			guard_mundur_dulu = true
		if gm != null and is_instance_valid(gm) and gm.state == MonS.S.ANCANG:
			guard_tak_menyerang = false
		if th.slots["C03-03"].status == "hadir" and tank_muncul < 0.0:
			tank_muncul = th.waktu - t0
			aktif_saat_tank = th.aktif_sekitar().size()
			break
	cek("C2", "penjaga ditarik (mundur) sebelum Penghantam aktif", guard_mundur_dulu, "tank_muncul=%.1f dtk" % tank_muncul)
	cek("C3", "Penghantam tidak aktif sebelum penjaga dinonaktifkan; saat aktif hanya 1 aktif", tank_muncul > 0.0 and aktif_saat_tank == 1 and th.slots["C03-01"].status in ["selesai", "mundur", "mati"], "aktif=%d status=%s" % [aktif_saat_tank, th.slots["C03-01"].status])
	cek("C4", "penjaga yang ditarik tidak menyerang selama mundur", guard_tak_menyerang)
	cek("C5", "maks satu Penghantam; tahap = galeri (3); pintu C05 dibuka lewat sesi (mesin PINTU_C05=terbuka)", th.penghantam_tahap == 3 and ses.mesin_log.size() >= 1 and ses.mesin_log[0] == ["PINTU_C05", "terbuka"])
	var sudah_tutup := await tunggu(func(): return ses.keadaan_mesin("PINTU_C05") == "tertutup", 60.0)
	cek("C5b", "setelah tubuh melewati ambang, akses C05 ditutup lagi (khusus makhluk)", sudah_tutup, str(ses.mesin_log))
	# variasi: penjaga mati => tidak dihidupkan, Penghantam lanjut
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	th.pemicu("KAMERA_MUAT")
	await detik(2.5)
	th.slots["C03-01"].node.die()
	th.pemicu("PINTU_BERAT")
	var ok := await tunggu(func(): return th.slots["C03-03"].status == "hadir", 30.0)
	cek("C6", "penjaga mati tidak wajib: Penghantam tetap muncul, penjaga mati tidak hidup lagi", ok and th.slots["C03-01"].status == "mati")
	# tidak ada penjaga kedua setelah Penghantam
	cek("C7", "tanpa penjaga kecil baru setelah PINTU_BERAT", th.cek_spawn("C03-01") != "")
	# siklus K-2: waktu tepat
	await tunggu(func(): return th.penghantam_node().state == MonS.S.PATROL, 12.0)
	var tank = th.penghantam_node()
	tp(Vector3(L.pusat["C03"] - 14.0, 0, 8.0))
	pl.hadap(Vector3(0, 0, 1))
	tank.global_position = Vector3(L.pusat["C03"] + 14.0, 0, -8.0)
	tank.set_state(MonS.S.IDLE)
	tank._cd = 5.0
	var r1: Dictionary = th.umpan_c03("utara")
	cek("C8", "pemukul utara menjalankan siklus (MENUJU)", bool(r1.ok) and th.c03_fase == "MENUJU", str(r1))
	cek("C8b", "tampil MENUJU", ses.ada_toast("MENUJU"))
	var r2: Dictionary = th.umpan_c03("selatan")
	cek("C9", "kedua pemukul berbagi satu siklus (selatan ditolak saat MENUJU)", not bool(r2.ok) and th.c03_fase == "MENUJU", str(r2))
	var t_tiba := -1.0
	var t_pulih := -1.0
	var t_siap := -1.0
	var ada_terpikat := false
	var _w8: float = th.waktu
	while th.waktu - _w8 < 40:
		await physics_frame
		if th.c03_fase == "TERPIKAT" and t_tiba < 0.0:
			t_tiba = th.waktu
			ada_terpikat = true
		if th.c03_fase == "PULIH" and t_pulih < 0.0:
			t_pulih = th.waktu
		if th.c03_fase == "SIAP" and t_siap < 0.0 and t_pulih > 0.0:
			t_siap = th.waktu
			break
	var tl := -1.0
	var tp_ := -1.0
	var ts_ := -1.0
	for e in th.k2_log:
		if e.fase == "TERPIKAT" and tl < 0.0:
			tl = e.t
		elif e.fase == "PULIH" and tp_ < 0.0 and tl > 0.0:
			tp_ = e.t
		elif e.fase == "SIAP" and ts_ < 0.0 and tp_ > 0.0:
			ts_ = e.t
	cek("C10", "TERPIKAT tepat 8,0 dtk sejak tiba (log waktu permainan)", tl > 0.0 and tp_ > 0.0 and absf((tp_ - tl) - 8.0) < 0.02, "terpikat=%.3f" % (tp_ - tl))
	cek("C11", "PULIH 2,0 dtk lalu SIAP", ts_ > 0.0 and absf((ts_ - tp_) - 2.0) < 0.02, "pulih=%.3f" % (ts_ - tp_))
	cek("C12", "teks PULIH dan SIAP tampil", ses.ada_toast("PULIH") and ses.ada_toast("SIAP") and ses.ada_toast("TERPIKAT"))
	cek("C13", "Penghantam benar-benar mendatangi pemukul (jarak <2 m saat tiba)", tank.global_position.distance_to(th.marker_pos("ST_K2_C03_UTARA")) < 2.5, "jarak=%.2f" % tank.global_position.distance_to(th.marker_pos("ST_K2_C03_UTARA")))
	# diulang tanpa batas, kali ini selatan; jeda mempertahankan sisa waktu
	var r3: Dictionary = th.umpan_c03("selatan")
	cek("C14", "boleh diulang tanpa batas (siklus kedua, sisi selatan)", bool(r3.ok) and th.c03_fase == "MENUJU", str(r3))
	await tunggu(func(): return th.c03_fase == "TERPIKAT", 30.0)
	await detik(3.0)
	var sisa_sebelum: float = th.c03_sisa
	var pos_sebelum: Vector3 = tank.global_position
	paused = true
	await frames(120)
	paused = false
	cek("C15", "jeda mempertahankan sisa waktu TERPIKAT (%.3f → %.3f)" % [sisa_sebelum, th.c03_sisa], absf(th.c03_sisa - sisa_sebelum) < 0.05)
	await frames(3)
	cek("C15b", "setelah jeda ditutup, perlindungan serangan singkat (tanpa serangan gratis)", th.grace_sisa > 0.2)
	await tunggu(func(): return th.c03_fase == "SIAP", 30.0)
	# kegagalan rute: sumber tak terjangkau
	var gagal0: int = th.c03_gagal.size()
	var mk: Marker3D = th.markers["ST_K2_C03_UTARA"]
	var asal: Vector3 = mk.global_position
	mk.global_position = Vector3(0, 0, 50)
	var r4: Dictionary = th.umpan_c03("utara")
	cek("C16", "gagal rute: lepas kunci, siklus tetap SIAP, kegagalan dicatat (tanpa sibuk palsu)", not bool(r4.ok) and th.c03_fase == "SIAP" and th.c03_gagal.size() == gagal0 + 1 and ses.log_aksi.any(func(e): return e.aksi == "k2_c03_gagal_rute"), str(r4))
	mk.global_position = asal
	var r5: Dictionary = th.umpan_c03("utara")
	cek("C17", "setelah gagal rute, kendali boleh dicoba lagi", bool(r5.ok) and th.c03_fase == "MENUJU")
	# tubuh Penghantam tetap melukai pemain yang menghalangi jalannya saat bergerak ke pemukul
	await tunggu(func(): return th.c03_fase == "SIAP", 40.0)
	var cedera_pra: int = ses.kerusakan.size()
	var r_h: Dictionary = th.umpan_c03("selatan")
	await tunggu(func(): return th.c03_fase == "TERPIKAT", 40.0)
	tp(tank.global_position + Vector3(-1.2, 0, 0.0))
	hadap_semua()
	tank._cd = 0.0
	await detik(3.0)
	var ada_ancang_melee: bool = th.tanda_log.any(func(e): return e.id == tank.id and e.jenis == "ancang_melee")
	cek("C20", "saat TERPIKAT tubuhnya tetap melukai pemain yang menghalangi (didahului tanda ancang_melee, cedera 40%)", ada_ancang_melee and ses.kerusakan.size() >= cedera_pra + 1 and absf(float(ses.kerusakan[cedera_pra].jumlah) - 0.4 * ses.hp_max) < 0.5, str(ses.kerusakan.slice(cedera_pra)))
	cek("C20b", "siklus K-2 tetap berjalan setelah pukulan kontak (TERPIKAT/PULIH)", th.c03_fase in ["TERPIKAT", "PULIH", "SIAP"] and tank.state in [MonS.S.K2_TERPIKAT, MonS.S.K2_PULIH, MonS.S.SEARCH, MonS.S.PATROL, MonS.S.IDLE])
	tp(Vector3(L.pusat["C03"] - 14.0, 0, 8.0))
	# mati saat siklus aktif membersihkan siklus
	await tunggu(func(): return th.c03_fase == "SIAP", 40.0)
	th.umpan_c03("utara")
	await tunggu(func(): return th.c03_fase == "TERPIKAT", 40.0)
	ses.mati.emit()
	await frames(3)
	cek("C21", "mati saat TERPIKAT: siklus kembali SIAP, Penghantam dilepas dari K-2, antrean kosong", th.c03_fase == "SIAP" and not tank.k2_aktif() and th.c03_antre == "")
	# antrean saat terjangan
	ses.hp = ses.hp_max
	await tunggu(func(): return th.c03_fase == "SIAP", 40.0)
	tank.set_state(MonS.S.IDLE)
	tp(Vector3(tank.global_position.x - 6.0, 0, tank.global_position.z))
	pl.hadap(Vector3(1, 0, 0))
	hadap_semua()
	tank._cd = 0.0
	tank._punya_hak = false
	var sempat := await tunggu(func(): return tank.state == MonS.S.ANCANG, 10.0)
	if sempat:
		var q1: Dictionary = th.umpan_c03("utara")
		var q2: Dictionary = th.umpan_c03("selatan")
		cek("C18", "saat terjangan: satu perintah antre ('Menunggu lintasan bebas'), kedua ditolak", str(q1.get("alasan")) == "menunggu" and str(q2.get("alasan")) == "antre_penuh" and ses.ada_toast("Menunggu lintasan bebas"), str(q1) + str(q2))
		var sisi_awal: String = th.c03_antre
		await tunggu(func(): return tank.state != MonS.S.TERJANG and tank.state != MonS.S.ANCANG, 10.0)
		await detik(0.6)
		cek("C19", "perintah antre berjalan setelah terjangan (sisi tidak berganti diam-diam)", th.c03_fase != "SIAP" and th.c03_sisi == sisi_awal, "fase=%s sisi=%s antre=%s tank=%s waktu=%.2f log=%s" % [th.c03_fase, th.c03_sisi, th.c03_antre, MonS.S.keys()[tank.state], th.waktu, str(th.k2_log.slice(-3))])
	else:
		cek("C18", "saat terjangan: antre", false, "Penghantam tidak sempat mengancang")


func t_k2b03() -> void:
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	# jalur aman saat belum ada Penyelam
	var r0: Dictionary = th.umpan_b03()
	cek("B1", "tanpa Penyelam aktif: 'Jalur aman', perintah diabaikan, jatah tidak terpakai", str(r0.get("alasan")) == "jalur_aman" and ses.ada_toast("Jalur aman") and not th.jatah_b03_terpakai)
	th.pemicu("GALERI_AMAN")
	await detik(2.0)
	var p = th.slots["B03-01"].node
	cek("B2", "GALERI_AMAN memunculkan Penyelam B03-01", p != null)
	p._arr_t = 2.0
	var c3: float = L.pusat["B03"]
	p.global_position = Vector3(c3 - 10.0, 0, -9.0)
	tp(Vector3(0, 0, 8))
	p.set_state(MonS.S.PATROL)
	var r1: Dictionary = th.umpan_b03()
	var tr: Vector3 = th.marker_pos("ST_K2_B03_TRANSDUSER")
	cek("B3", "umpan B03 berjalan sekali: jatah terpakai saat sumber aktif", bool(r1.ok) and th.jatah_b03_terpakai and p.state == MonS.S.K2_MENUJU, str(r1))
	var r2: Dictionary = th.umpan_b03()
	cek("B4", "penekanan ganda ditolak (jatah habis)", not bool(r2.ok) and str(r2.alasan) in ["jatah_habis", "sedang_berjalan"], str(r2))
	var min_ke_pintu := 99.0
	var pintu: Vector3 = th.marker_pos("ST_PINTU_LAB")
	var _w9: float = th.waktu
	while th.waktu - _w9 < 20:
		await physics_frame
		min_ke_pintu = minf(min_ke_pintu, Vector2(p.global_position.x - pintu.x, p.global_position.z - pintu.z).length())
		if p.state == MonS.S.K2_TERPIKAT:
			break
	cek("B5", "Penyelam menuju transduser (jarak %.1f m) tanpa melewati pintu (min %.1f m)" % [p.global_position.distance_to(tr), min_ke_pintu], p.global_position.distance_to(tr) < 2.5 and min_ke_pintu > 1.6)
	cek("B6", "B03 sekali pakai: setelah dipakai, perintah baru ditolak selamanya", not bool(th.umpan_b03().ok))
	# K-2 C03 / B01 / A03r tidak memakai jatah B03 dan sebaliknya (jatah tidak bocor)
	cek("B7", "jatah B03 terpakai tidak mengunci siklus C03 (status C03 tetap SIAP)", th.c03_fase == "SIAP")
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	# terjangan sedang berlangsung -> antre -> jalan sesudahnya
	th.pemicu("GALERI_AMAN")
	await detik(2.0)
	var p2 = th.slots["B03-01"].node
	p2._arr_t = 2.0
	var cb: float = L.pusat["B03"]
	p2.global_position = Vector3(cb - 12.0, 0, -11.5)
	p2.patrol_points = _pp([p2.global_position, p2.global_position])
	p2.set_state(MonS.S.IDLE)
	tp(Vector3(cb + 2.0, 0, -11.5))
	pl.hadap(Vector3(-1, 0, 0))
	hadap_semua()
	var ok := await tunggu(func(): return p2.state == MonS.S.ANCANG, 10.0)
	cek("B8", "Penyelam sempat mengancang", ok)
	var q1: Dictionary = th.umpan_b03()
	var q2: Dictionary = th.umpan_b03()
	cek("B9", "saat terjangan: 'Menunggu lintasan bebas', antrean paling banyak satu, penekanan ganda ditolak", str(q1.get("alasan")) == "menunggu" and not bool(q2.ok) and ses.ada_toast("Menunggu lintasan bebas") and not th.jatah_b03_terpakai, str(q1) + str(q2))
	var arah0: Vector3 = p2._dir
	var simpang := 0.0
	var posa: Vector3 = p2.global_position
	var _w10: float = th.waktu
	while th.waktu - _w10 < 6:
		await physics_frame
		if p2.state == MonS.S.TERJANG:
			var v: Vector3 = p2.global_position - posa
			v.y = 0
			simpang = maxf(simpang, (v - arah0 * v.dot(arah0)).length())
	cek("B10", "terjangan tidak berbelok oleh perintah tertunda (simpangan %.3f)" % simpang, simpang < 0.08)
	await tunggu(func(): return th.jatah_b03_terpakai, 12.0)
	cek("B11", "antrean dijalankan sesudah terjangan; jatah terpakai saat sumber aktif", th.jatah_b03_terpakai and not th.b03_antre)
	# Penyelam mati sebelum bunyi dipicu
	await dunia_baru(1)
	th.pemicu("GALERI_AMAN")
	await detik(2.0)
	var p3 = th.slots["B03-01"].node
	p3._arr_t = 2.0
	p3.global_position = Vector3(L.pusat["B03"] - 12.0, 0, -11.5)
	p3.set_state(MonS.S.IDLE)
	tp(Vector3(L.pusat["B03"] + 2.0, 0, -11.5))
	pl.hadap(Vector3(-1, 0, 0))
	hadap_semua()
	await tunggu(func(): return p3.state == MonS.S.ANCANG, 10.0)
	var q3: Dictionary = th.umpan_b03()
	p3.die()
	await detik(1.0)
	cek("B12", "Penyelam mati sebelum bunyi: 'Jalur aman', jatah TIDAK terpakai, antrean kosong", not th.jatah_b03_terpakai and not th.b03_antre and ses.ada_toast("Jalur aman"), str(q3))
	# rute lewat pintu ditolak
	await dunia_baru(1)
	th.pemicu("GALERI_AMAN")
	await detik(2.0)
	var p4 = th.slots["B03-01"].node
	p4._arr_t = 2.0
	var mk: Marker3D = th.markers["ST_K2_B03_TRANSDUSER"]
	mk.global_position = Vector3(L.pusat["B03"], 0, 4.0)       # di koridor: harus lewat pintu lab
	var rr: Dictionary = th.umpan_b03()
	cek("B13", "transduser yang menuntut melewati pintu ditolak, jatah tidak terpakai", not bool(rr.ok) and not th.jatah_b03_terpakai, str(rr))
	# B01 tidak memakai jatah B03
	await dunia_baru(1)
	th.pemicu("BENGKEL_TERLIHAT")
	await detik(2.5)
	var r01: Dictionary = th.umpan_b01()
	cek("B14", "uji K-2 B01 tidak memakai jatah B03", bool(r01.ok) and not th.jatah_b03_terpakai)


func t_k2lain() -> void:
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	th.pemicu("BENGKEL_TERLIHAT")
	await detik(2.5)
	var pa = th.slots["B01-01"].node
	var pb = th.slots["B01-02"].node
	cek("L1", "BENGKEL_TERLIHAT menempatkan dua Pendengar", pa != null and pb != null)
	for m in [pa, pb]:
		m._arr_t = 2.0
	var r: Dictionary = th.umpan_b01()
	cek("L2", "uji K-2 B01: Pendengar menerima sinyal dan berbalik ke barat", bool(r.ok) and int(r.get("penerima", 0)) == 2, str(r))
	await detik(0.2)
	var r_ganda: Dictionary = th.umpan_b01()
	cek("L3", "dua penekanan beruntun: yang kedua ditolak selama jendela 6 dtk", not bool(r_ganda.ok))
	var tiba := -1.0
	var _w11: float = th.waktu
	while th.waktu - _w11 < 20:
		await physics_frame
		if pa.state == MonS.S.K2_TERPIKAT and tiba < 0.0:
			tiba = th.waktu
		if tiba > 0.0 and pa.state != MonS.S.K2_TERPIKAT:
			break
	var akhir_jendela: float = th.b01_hingga
	cek("L4", "Pendengar tertahan sampai akhir jendela 6 dtk sejak aktivasi", absf(th.waktu - akhir_jendela) < 0.3 or th.waktu >= akhir_jendela - 0.05, "waktu=%.2f akhir=%.2f" % [th.waktu, akhir_jendela])
	cek("L5", "teks 'K-2 mengetuk di dinding barat' dan 'Sumber berpindah • Bengkel'", ses.ada_toast("Sumber berpindah • Bengkel") and ses.takarirs.any(func(e): return e.teks == "K-2 mengetuk di dinding barat"))
	# DAYA_AKTIF dengan K-2 menunda B01-05/06 selama jendela
	await dunia_baru(2)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	th.pemicu("BENGKEL_TERLIHAT")
	await detik(2.0)
	th.pemicu("DAYA_AKTIF", {"bantuan": "K-2"})
	await detik(0.6)
	var tunda := false
	for e in th.log_peristiwa:
		if e.alasan == "jendela_k2":
			tunda = true
	cek("L6", "DAYA_AKTIF (K-2): ancaman tambahan ditunda selama enam detik bantuan", tunda or th.slots["B01-05"].status == "menunggu")
	cek("L6b", "B01-05/B01-06 tidak muncul di dalam jendela", th.slots["B01-05"].node == null and th.slots["B01-06"].node == null)
	await detik(7.0)
	cek("L6c", "sesudah jendela, penjaga yang ditunda boleh muncul", th.slots["B01-05"].status in ["hadir", "menunggu"])
	# A03r
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	ke_koridor("A03")
	th.pemicu("POS_DILEWATI")
	await detik(2.0)
	var pr = th.slots["A03-01"].node
	pr._arr_t = 2.0
	var ra: Dictionary = th.umpan_a03r()
	cek("L7", "uji A03r: Perayap menyelidiki kisi sisi dok", bool(ra.ok) and int(ra.get("penerima", 0)) == 1 and pr.state == MonS.S.K2_MENUJU, str(ra))
	await tunggu(func(): return pr.state != MonS.S.K2_MENUJU and pr.state != MonS.S.K2_TERPIKAT, 25.0)
	var ra2: Dictionary = th.umpan_a03r()
	cek("L8", "pengulangan mesin tidak mengunci patroli: bisa dipanggil lagi, tidak memakai jatah B03", bool(ra2.ok) and not th.jatah_b03_terpakai)
	# kaleng
	var hasil_k: Array = []
	tp(Vector3(L.pusat["B05"], 0, -6))
	pl.hadap(Vector3(0, 0, -1))
	await detik(0.5)
	var j: Dictionary = th.lempar_kaleng(Vector3(L.pusat["B05"], 1.5, -5), Vector3(0, -0.2, -1), 10.0)
	cek("L9", "lempar kaleng: perkiraan titik jatuh pada permukaan terlihat", bool(j.ok) and j.has("jatuh"))
	var j2: Dictionary = th.lempar_kaleng(Vector3(L.pusat["B05"], 1.5, -5), Vector3(0, -0.2, -1), 10.0)
	cek("L10", "kaleng siap lagi setelah 3 dtk (langsung ditolak)", not bool(j2.ok) and str(j2.alasan) == "belum_siap")
	await detik(3.2)
	var j3: Dictionary = th.lempar_kaleng(Vector3(300.0, 1.5, 300.0), Vector3(0, 0, -1), 10.0)     # di luar lantai: tak ada permukaan
	cek("L11", "tanpa sasaran sah (tak ada permukaan terjangkau): batal tanpa biaya", not bool(j3.ok) and str(j3.alasan) == "tanpa_sasaran" and th.kaleng_cd <= 0.0)


func t_pulih() -> void:
	await dunia_baru(2)
	ses.hp_max = 100000.0
	ses.hp = 100000.0
	th.pemicu("CERUK_DILEWATI")
	th.pemicu("BENGKEL_TERLIHAT")
	th.pemicu("GALERI_AMAN")
	await detik(5.0)
	var sebelum := {}
	for sid in th.slots:
		if th.slots[sid].status == "hadir":
			sebelum[sid] = true
	var unik := hitung_grup()
	cek("R0", "ada makhluk untuk uji pemulihan", unik >= 2, "n=%d" % unik)
	# serang lalu mati di tengah
	var m = null
	for sid in sebelum:
		m = th.slots[sid].node
		break
	m._arr_t = 2.0
	tp(m.global_position + Vector3(0, 0, 3.0))
	pl.hadap(Vector3(0, 0, -1))
	await tunggu(func(): return m.state == MonS.S.ANCANG or m.state == MonS.S.TERJANG, 10.0)
	th.umpan_b03()
	var epoch0: int = th.epoch
	ses.mati.emit()
	await frames(2)
	cek("R1", "kematian: epoch naik, serangan dibatalkan, hak serang kosong", th.epoch == epoch0 + 1 and m.state != MonS.S.ANCANG and m.state != MonS.S.TERJANG and th._hak == null)
	cek("R2", "kematian: antrean umpan dan siklus C03 dikosongkan", not th.b03_antre and th.c03_antre == "" and th.c03_fase == "SIAP" and th.b01_hingga < 0.0)
	var cp: Vector3 = th.marker_pos("CP0")
	var terlihat := false
	for sid in sebelum:
		var mm = th.slots[sid].node
		if mm != null and is_instance_valid(mm) and mm.state != MonS.S.DEAD:
			if th._garis_bebas(cp + Vector3(0, 1.6, 0), mm.global_position + Vector3(0, 1.0, 0)) and mm.global_position.distance_to(cp) < 8.0:
				terlihat = true
	tp(cp)
	await frames(2)
	cek("R3", "makhluk hidup dipindah ke posisi patroli aman di luar pandangan titik pulih", not terlihat)
	for i in 5:
		th.pulih_setelah_muat()
		await frames(1)
	var unik2 := hitung_grup()
	cek("R4", "pulih/muat berulang 5x tidak menggandakan makhluk (%d → %d)" % [unik, unik2], unik2 == unik)
	var ids := {}
	var ganda := false
	for mm in get_nodes_in_group("monster_v2"):
		if ids.has(mm.id):
			ganda = true
		ids[mm.id] = true
	cek("R5", "ID tetap unik di dunia", not ganda)
	# makhluk mati tetap mati lewat ekspor/impor
	var mati_id := ""
	for sid in sebelum:
		if th.slots[sid].node != null and mati_id == "":
			mati_id = sid
			th.slots[sid].node.die()
	await frames(2)
	th.jatah_b03_terpakai = true
	th.pemicu("KAPAL_DITANDAI")
	var ex: Dictionary = th.ekspor_status()
	var js := JSON.stringify(ex)
	var ex2: Dictionary = JSON.parse_string(js)
	cek("R6", "ekspor status dapat diserialisasi JSON", js.length() > 50 and ex2.has("slot"))
	var statuses_ex := {}
	for sid in ex2.slot:
		statuses_ex[sid] = ex2.slot[sid].status
	await dunia_baru(2)
	ses.hp_max = 100000.0
	ses.hp = 100000.0
	var ok_imp: bool = th.impor_status(ex2)
	tp(Vector3(0, 0, 8))
	await detik(4.0)
	cek("R7", "impor status berhasil", ok_imp)
	cek("R8", "makhluk yang mati tetap mati setelah muat; tidak dibangkitkan", mati_id == "" or th.slots[mati_id].status == "mati" and th.slots[mati_id].node == null)
	cek("R9", "jatah B03 yang terpakai tidak pulih setelah muat", th.jatah_b03_terpakai)
	var n_ids := {}
	var dup := false
	for mm in get_nodes_in_group("monster_v2"):
		if n_ids.has(mm.id):
			dup = true
		n_ids[mm.id] = true
	var hidup_ex := 0
	var salah_bangkit := false
	for sid in statuses_ex:
		if statuses_ex[sid] in ["hadir", "mundur", "menunggu"]:
			hidup_ex += 1
	for k in n_ids:
		if statuses_ex.get(k, "") in ["mati", "selesai", "belum"]:
			salah_bangkit = true
	cek("R10", "muat membangun ulang satu tubuh per ID (kandidat hidup/menunggu=%d, tubuh=%d), tak ada yang mati/selesai dibangkitkan" % [hidup_ex, n_ids.size()], not dup and not salah_bangkit and n_ids.size() <= hidup_ex)
	var kocok: int = th.total_dimunculkan()
	cek("R11", "total individu unik tidak bertambah karena muat (<= jumlah ID pernah hadir + menunggu)", kocok <= int(ex2.slot.values().filter(func(e): return e.pernah_hadir).size()) + hidup_ex, "total=%d" % kocok)
	cek("R12", "tanpa tombol/serangan tertinggal: hak serang kosong setelah muat", th._hak == null)
	# status rusak ditolak
	var bad: bool = th.impor_status({"versi": 99})
	cek("R13", "data rusak/versi asing ditolak tanpa mengubah status", not bad)


func t_pendengar() -> void:
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	th.pemicu("BENGKEL_TERLIHAT")
	await detik(2.0)
	var m = th.slots["B01-01"].node
	var cb: float = L.pusat["B01"]
	var lain = th.slots["B01-02"].node
	lain.die()
	m.global_position = Vector3(cb + 4.5, 0, -8.0)      # sisi kisi
	m.patrol_points = _pp([m.global_position, m.global_position])
	m.home = m.global_position
	m._arr_t = 2.0
	m.set_state(MonS.S.IDLE)
	m._wait_t = 0.0
	var skenario := [
		["diam di kisi, 3 m", Vector3(cb + 1.5, 0, -8.0), 0.0, false],
		["jalan di karet, 3,5 m (r=1)", Vector3(cb - 1.0, 0, -8.0), 3.0, false],
		["jalan di karet, 5 m", Vector3(cb - 0.5, 0, -8.0), 3.0, false],
	]
	# jalan karet: pemain di setengah barat (karet): radius 1 m
	tp(Vector3(cb - 1.0, 0, -8.0))
	await detik(0.3)
	var reaksi_karet := false
	pl.kecepatan_cmd = Vector3(-3.0, 0, 0)
	var _w12: float = th.waktu
	while th.waktu - _w12 < 2:
		await physics_frame
		if m.state == MonS.S.SELIDIK:
			reaksi_karet = true
	pl.kecepatan_cmd = Vector3.ZERO
	cek("E1", "berjalan di karet 3,5-5 m dari Pendengar: tak ada reaksi (radius 1 m)", not reaksi_karet)
	# diam di kisi dekat: tidak memicu
	m.set_state(MonS.S.IDLE)
	tp(Vector3(cb + 1.6, 0, -8.0))
	await detik(4.0)
	cek("E2", "diam (3 m) tidak memicu langkah", m.state != MonS.S.SELIDIK and m.state != MonS.S.CHASE)
	# jalan di kisi 4 m: radius 5 m -> bereaksi
	tp(Vector3(cb + 0.5, 0, -8.0))
	m.set_state(MonS.S.IDLE)
	var reaksi_kisi := false
	tp(Vector3(cb + 0.5, 0, -4.5))
	pl.kecepatan_cmd = Vector3(0, 0, -3.0)      # berjalan di kisi melewati jarak 4 m dari Pendengar
	var _w13: float = th.waktu
	while th.waktu - _w13 < 3:
		await physics_frame
		if m.state == MonS.S.SELIDIK:
			reaksi_kisi = true
	pl.kecepatan_cmd = Vector3.ZERO
	cek("E3", "berjalan di kisi dalam 5 m: Pendengar menyelidik", reaksi_kisi)
	# kepala miring sebelum bergerak
	var ada_menoleh := false
	for t in th.tanda_log:
		if t.id == m.id and t.jenis == "menoleh":
			ada_menoleh = true
	cek("E4", "kepala miring/menoleh sebelum bergerak (tanda 'menoleh')", ada_menoleh)
	# lari kisi 12 m
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	th.pemicu("BENGKEL_TERLIHAT")
	await detik(2.0)
	var m2 = th.slots["B01-01"].node
	th.slots["B01-02"].node.die()
	m2.global_position = Vector3(cb + 7.0, 0, -12.5)
	m2.patrol_points = _pp([m2.global_position, m2.global_position])
	m2.home = m2.global_position
	m2._arr_t = 2.0
	m2.set_state(MonS.S.IDLE)
	# pemain di kisi (x>cb) berlari pada 10 m, lalu jalan pada 10 m
	var reaksi_jalan := false
	tp(Vector3(cb + 0.5, 0, -3.0))
	pl.kecepatan_cmd = Vector3(0, 0, -3.0)
	var _w14: float = th.waktu
	while th.waktu - _w14 < 2:
		await physics_frame
		if m2.state == MonS.S.SELIDIK:
			reaksi_jalan = true
	pl.kecepatan_cmd = Vector3.ZERO
	m2.set_state(MonS.S.IDLE)
	await detik(3.0)
	var reaksi_lari := false
	tp(Vector3(cb + 0.5, 0, -3.0))
	pl.kecepatan_cmd = Vector3(0, 0, -5.0)      # lari 5 m/s
	var _w15: float = th.waktu
	while th.waktu - _w15 < 2:
		await physics_frame
		if m2.state == MonS.S.SELIDIK:
			reaksi_lari = true
	pl.kecepatan_cmd = Vector3.ZERO
	cek("E5", "jalan di kisi pada ~9-10 m: tak bereaksi (>5 m)", not reaksi_jalan)
	cek("E6", "lari di kisi pada ~9-10 m: bereaksi (radius 12 m)", reaksi_lari)
	# buta: tidak melihat pemain yang diam di depan wajah pada jarak 2 m
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	th.pemicu("BENGKEL_TERLIHAT")
	await detik(2.0)
	var m3 = th.slots["B01-01"].node
	th.slots["B01-02"].node.die()
	m3.global_position = Vector3(cb + 4.0, 0, -8.0)
	m3.patrol_points = _pp([m3.global_position, m3.global_position])
	m3.home = m3.global_position
	m3._arr_t = 2.0
	m3.set_state(MonS.S.IDLE)
	m3.rotation.y = 0.0
	tp(Vector3(cb + 4.0, 0, -9.7))
	pl.hadap(Vector3(0, 0, 1))
	await detik(6.0)
	cek("E7", "Pendengar buta: pemain diam 1,7 m di depannya tak terlihat (hanya sentuhan berbahaya)", m3.state != MonS.S.CHASE and m3.state != MonS.S.ANCANG and ses.kerusakan.size() == 0, str(MonS.S.keys()[m3.state]))
	tp(Vector3(cb + 4.0, 0, -8.8))
	await detik(3.0)
	cek("E8", "menyentuh tubuh Pendengar tetap berbahaya (ancang_melee lalu cedera 25%)", ses.kerusakan.size() >= 1 and absf(float(ses.kerusakan[0].jumlah) - 25.0 / 100.0 * ses.hp_max) < 1.0, str(ses.kerusakan))


func t_sektor() -> void:
	await dunia_baru(2)
	ses.hp_max = 100000.0
	ses.hp = 100000.0
	ke_koridor("A03")
	th.pemicu("POS_DILEWATI")
	th.pemicu("SIMPANG_DITINGGALKAN")
	await detik(2.0)
	var cx: float = L.pusat["A03"]
	var m = th.slots["A03-01"].node
	m._arr_t = 2.0
	m.global_position = Vector3(cx, 0, -4.0)
	m.set_state(MonS.S.IDLE)
	# pemain berdiri di koridor AB (sektor aman) tepat di depan pintu, terlihat lewat celah
	tp(Vector3(cx, 0, 3.0))
	pl.hadap(Vector3(0, 0, -1))
	var maks_z := -99.0
	var ada_terlihat := false
	var _w16: float = th.waktu
	while th.waktu - _w16 < 14:
		await physics_frame
		for mm in th.daftar_aktif():
			maks_z = maxf(maks_z, mm.global_position.z)
	cek("X1", "monster tidak pernah memasuki koridor AB (sektor aman); z maks = %.2f" % maks_z, maks_z < -1.0)
	var salah := 0
	for e in th.log_peristiwa:
		if e.aksi == "paksa_keluar_sektor_aman":
			salah += 1
	cek("X2", "sektor aman bebas musuh: pemain di AB tidak pernah diserang", ses.kerusakan.size() == 0, "cedera=%d paksa=%d" % [ses.kerusakan.size(), salah])
	# tak ada slot yang berasal dari sektor aman di data
	var f := FileAccess.open("res://data/nv2/spawn_nv2.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	var bocor := 0
	for s in d.slot:
		if s.sektor in d.pengecualian.aman:
			bocor += 1
	cek("X3", "tidak ada slot di sektor aman (A00 A01 A02 A04 A05 AB B04 BC C01 C02 C04)", bocor == 0)


func t_mode() -> void:
	# Cerita: ancang 50% lebih lama, cedera separuh. Sulit: pencarian 6 dtk
	await dunia_baru(0)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	var m = spawn_paksa("A03-01", true)
	m.patrol_points = _pp([m.global_position, m.global_position])
	m._arr_t = 2.0
	m.set_state(MonS.S.IDLE)
	tp(m.global_position + Vector3(0, 0, 2.4))
	pl.hadap(Vector3(0, 0, -1))
	hadap_semua()
	var t_anc := -1.0
	var t_ter := -1.0
	var t := 0.0
	var _ts_t: float = th.waktu
	var _w17: float = th.waktu
	while th.waktu - _w17 < 10:
		await physics_frame
		t = th.waktu - _ts_t
		if m.state == MonS.S.ANCANG and t_anc < 0.0:
			t_anc = t
		if m.state == MonS.S.TERJANG and t_ter < 0.0:
			t_ter = t
			break
	cek("M1", "Cerita: ancang Perayap 0,9 dtk (0,6 × 1,5)", t_ter > 0.0 and absf((t_ter - t_anc) - 0.9) < 0.08, "ancang=%.2f" % (t_ter - t_anc))
	await detik(4.0)
	if ses.kerusakan.size() > 0:
		cek("M2", "Cerita: cedera separuh (10% HP maks, bukan 20%)", absf(float(ses.kerusakan[0].jumlah) - 100.0) < 1.0, str(ses.kerusakan[0].jumlah))
	else:
		cek("M2", "Cerita: cedera separuh", false, "tidak ada cedera pada uji")
	await dunia_baru(2)
	var ms = spawn_paksa("A03-01", true)
	cek("M3", "Sulit: pencarian lokal 6 dtk", is_equal_approx(ms.mode_search, 6.0))
	await dunia_baru(1)
	var mn = spawn_paksa("A03-01", true)
	cek("M4", "Normal: ancang 1,0x dan pencarian 4 dtk", is_equal_approx(mn.mode_search, 4.0) and is_equal_approx(mn.mode_ancang, 1.0))
	# Sulit: radius langkah di kisi +20%
	await dunia_baru(2)
	tp(Vector3(L.pusat["B01"] + 3.0, 0, -8.0))
	pl.kecepatan_cmd = Vector3(0, 0, -3.0)
	await detik(1.2)
	pl.kecepatan_cmd = Vector3.ZERO
	var r_kisi := 0.0
	for b in th.bunyi_log:
		if b.jenis == "langkah":
			r_kisi = b.r
	cek("M5", "Sulit: radius dengar langkah di kisi 6 m (5 × 1,2)", absf(r_kisi - 6.0) < 0.01, "r=%.2f" % r_kisi)


func t_lacak() -> void:
	for md in [1, 2]:
		await _lacak_mode(md)


func _lacak_mode(md: int) -> void:
	await dunia_baru(md)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	var c3: float = L.pusat["C03"]
	var m = spawn_paksa("C03-01", true)        # tanpa Penghantam: penjaga biasa untuk uji lacak
	m._arr_t = 2.0
	m.global_position = Vector3(c3 - 14.0, 0, -11.0)
	m.patrol_points = _pp([m.global_position, Vector3(c3 - 14.0, 0, -10.0)])
	m.set_state(MonS.S.IDLE)
	tp(Vector3(c3 - 8.0, 0, -11.0))
	pl.hadap(Vector3(-1, 0, 0))
	hadap_semua()
	var ok_chase := await tunggu(func(): return m.state == MonS.S.CHASE or m.state == MonS.S.ANCANG or m.state == MonS.S.TERJANG, 8.0)
	cek("Z1", "mode %d: melihat pemain: mengejar" % md, ok_chase)
	# pemutus pandangan: kolom di c3-8 dan -1; pemain bergeser ke balik dinding timur (keluar ruang)
	m.global_position = Vector3(c3 - 12.0, 0, -11.0)
	m.set_state(MonS.S.CHASE)
	m._last_seen = m._clock
	await frames(2)
	m.maks_langkah = 0.0              # penempatan uji di atas bukan gerak makhluk
	tp(Vector3(c3 - 12.0, 0, 8.0))       # di koridor AB (aman) di balik dinding: tak terlihat
	pl.hadap(Vector3(0, 0, 1))
	var t := 0.0
	var _ts_t: float = th.waktu
	var t_cari0 := -1.0
	var t_patrol := -1.0
	var dist_min := 99.0
	var prev: Vector3 = m.global_position
	var maks_langkah := 0.0
	var _w18: float = th.waktu
	while th.waktu - _w18 < 25:
		await physics_frame
		t = th.waktu - _ts_t
		maks_langkah = maxf(maks_langkah, m.global_position.distance_to(prev))
		prev = m.global_position
		dist_min = minf(dist_min, Vector2(m.global_position.x - kaki().x, m.global_position.z - kaki().z).length())
		if m.state == MonS.S.SEARCH and t_cari0 < 0.0:
			t_cari0 = t
		if t_cari0 > 0.0 and m.state == MonS.S.PATROL and t_patrol < 0.0:
			t_patrol = t
			break
	cek("Z2", "mode %d: hilang kontak: pencarian lalu kembali berpatroli" % md, t_cari0 > 0.0 and t_patrol > 0.0, "cari=%.1f patroli=%.1f" % [t_cari0, t_patrol])
	cek("Z3", "mode %d: pencarian setempat %.0f dtk sebelum patroli" % [md, 6.0 if md == 2 else 4.0], t_patrol > 0.0 and absf((t_patrol - t_cari0) - (6.0 if md == 2 else 4.0)) < 0.3, "durasi=%.2f" % (t_patrol - t_cari0))
	cek("Z4", "tak mengikuti pemain di balik dinding (jarak min %.1f m, pemain 19 m di balik dinding)" % dist_min, dist_min > 8.0)
	cek("Z5", "mode %d: tak ada teleport: langkah fisika maks %.3f m (batas 0,25)" % [md, m.maks_langkah], m.maks_langkah < 0.25)


func t_jeda() -> void:
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	var m = spawn_paksa("A03-01", true)
	m.patrol_points = _pp([m.global_position, m.global_position + Vector3(3, 0, 0)])
	m._arr_t = 2.0
	await detik(1.0)
	var t_sebelum: float = m._t
	var clock0: float = m._clock
	var wkt0: float = th.waktu
	paused = true
	await frames(90)
	var beku: bool = is_equal_approx(m._clock, clock0) and is_equal_approx(th.waktu, wkt0)
	paused = false
	cek("J1", "jeda dunia: AI, penghitung waktu dan pengelola beku (process_mode pausable)", beku, "dClock=%.3f dWaktu=%.3f" % [m._clock - clock0, th.waktu - wkt0])
	await frames(2)
	cek("J2", "setelah jeda ditutup: serangan baru ditahan 0,5 dtk (tanpa serangan gratis)", th.grace_sisa > 0.0)
	# Penghantam sibuk: sisa waktu terjaga (ditutup di c03 C15). Di sini cek ancaman dimatikan
	await dunia_baru(1)
	th.ancaman_aktif = false
	th.pemicu("POS_DILEWATI")
	await detik(3.0)
	cek("J3", "pengaturan uji 'tanpa AI': tidak ada makhluk muncul", th.total_dimunculkan() == 0)


func t_rute() -> void:
	# Rute selesai tanpa membunuh dan tanpa tembakan di lantai sintetis: tiap jenis punya cara lolos
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	var cx: float = L.pusat["A03"]
	# 1. Perayap: mengelak menyamping saat bahu turun
	var m = spawn_paksa("A03-01", true)
	m.patrol_points = _pp([m.global_position, m.global_position])
	m._arr_t = 2.0
	m.set_state(MonS.S.IDLE)
	tp(m.global_position + Vector3(0, 0, 3.4))
	pl.hadap(Vector3(0, 0, -1))
	hadap_semua()
	var kerusakan0: int = ses.kerusakan.size()
	var ancang := false
	var _w19: float = th.waktu
	while th.waktu - _w19 < 8:
		await physics_frame
		if m.state == MonS.S.ANCANG and not ancang:
			ancang = true
			pl.kecepatan_cmd = Vector3(3.0, 0, 0)
		if ancang and m.state == MonS.S.TERJANG:
			pl.kecepatan_cmd = Vector3(3.0, 0, 0)
		if ancang and m.state == MonS.S.PULIH_SERANG:
			break
	pl.kecepatan_cmd = Vector3.ZERO
	cek("W1", "Perayap: mengelak menyamping saat bahu turun → lompatan meleset tanpa cedera", ancang and ses.kerusakan.size() == kerusakan0, "cedera=%d" % (ses.kerusakan.size() - kerusakan0))
	var tersangkut: bool = th.tanda_log.any(func(e): return e.jenis == "tersangkut")
	cek("W2", "lompatan meleset: cakar tersangkut sesaat (tanda dan pemulihan 1,4 dtk)", tersangkut and m._recover_time >= 1.3)
	# 2. Penghantam: umpan K-2 lalu lintasi tepi saat TERPIKAT
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	th.pemicu("KAMERA_MUAT")
	await detik(2.5)
	th.slots["C03-01"].node.die()
	th.pemicu("PINTU_BERAT")
	await tunggu(func(): return th.slots["C03-03"].status == "hadir", 30.0)
	var tank = th.penghantam_node()
	tank.patrol_points = _pp([tank.global_position, tank.global_position])
	var c3: float = L.pusat["C03"]
	tp(Vector3(c3 - 14.0, 0, -12.0))
	pl.hadap(Vector3(1, 0, 0))
	await detik(2.0)
	var terjadi_cedera: int = ses.kerusakan.size()
	var r: Dictionary = th.umpan_c03("utara")
	await tunggu(func(): return th.c03_fase == "TERPIKAT", 40.0)
	var sisa0: float = th.c03_sisa
	# jalur tepi selatan ke palka barat daya (x terbesar)
	var tiba := await jalan_ke(Vector3(c3 + 6.0, 0, -3.8), 3.0, 0.5, 8.0)
	cek("W3", "Penghantam: dengan satu siklus K-2 pemain melintasi sisi lawan (tepi selatan) dalam jendela %.1f dtk" % sisa0, tiba and th.c03_fase in ["TERPIKAT", "PULIH"], "fase=%s sisa=%.2f tiba=%s" % [th.c03_fase, th.c03_sisa, str(tiba)])
	cek("W4", "rute Penghantam selesai tanpa membunuh/tembak dan tanpa cedera", ses.kerusakan.size() == terjadi_cedera and th.penghantam_aktif())
	terhalang("W6", "rute nyata CP0→C04 dengan peta V2 (A03r, kedua rute B01, kaca B06, jalur tepi C03, hanggar saat ramai)", "peta V2 final belum menyediakan penanda SP_/ST_; lihat docs/nv2/threat.md")


func t_marker() -> void:
	await dunia_baru(1)
	var lap: Dictionary = th.laporan_marker()
	cek("MK1", "fixture sintetis lengkap: tak ada penanda SP_/ST_K2 yang hilang", lap.hilang.is_empty(), str(lap.hilang))
	# peta V2 asli (jika sudah ada)
	var jalur := "res://scenes/levels/nadir_v2/nadir_v2.tscn"
	if ResourceLoader.exists(jalur):
		var ps: PackedScene = load(jalur)
		var inst: Node = ps.instantiate()
		root.add_child(inst)
		var ada := 0
		for n in inst.find_children("SP_*", "Marker3D", true, false):
			ada += 1
		cek("MK2", "peta V2 nyata memuat penanda SP_* untuk slot (26 diharapkan)", ada >= 26, "ditemukan=%d" % ada)
		inst.queue_free()
	else:
		terhalang("MK2", "scene peta V2 kanonik (%s) belum ada: rute nyata tak dapat diuji" % jalur)


func t_buntu() -> void:
	## makhluk yang buntu mencari jalan memutar sah lalu mundur ke patroli; tidak menembus dinding dan tidak teleport
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	ke_koridor("B05")
	var cx: float = L.pusat["B05"]
	var m = spawn_paksa("B05-01", true)
	m._arr_t = 2.0
	m.global_position = Vector3(cx - 5.0, 0, -9.0)
	# dinding yang tidak diketahui navmesh memisahkan makhluk dari titik patroli
	var tembok := Lantai.kotak(L.akar, "tembok_uji", Vector3(cx - 2.0, 1.5, -9.0), Vector3(0.4, 3, 8.0))
	m.patrol_points = _pp([Vector3(cx + 4.0, 0, -9.0), Vector3(cx + 4.0, 0, -9.0)])
	m.set_state(MonS.S.IDLE)
	await detik(0.2)
	m._pilih_patroli(false)
	var x_maks := -1000.0
	var w0: float = th.waktu
	while th.waktu - w0 < 22.0:
		await physics_frame
		x_maks = maxf(x_maks, m.global_position.x)
	var catat_buntu := 0
	for e in m.jejak:
		if str(e.aksi).begins_with("buntu"):
			catat_buntu += 1
	cek("U1", "makhluk yang terhalang memantau kemajuan dan menyatakan buntu (%d kali)" % catat_buntu, catat_buntu >= 1)
	cek("U2", "tidak menembus dinding (x maks %.2f < sisi dinding %.2f)" % [x_maks, cx - 2.2], x_maks < cx - 2.2 + 0.05)
	cek("U3", "tidak teleport saat buntu (langkah fisika maks %.3f m)" % m.maks_langkah, m.maks_langkah < 0.25)
	cek("U4", "tetap berfungsi (tidak diam permanen): tidak berstatus mati/dormant", m.state != MonS.S.DEAD and m.state != MonS.S.DORMANT)


func t_kaleng() -> void:
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	ke_koridor("B05")
	th.pemicu("KOPER_DIAMBIL")
	await detik(2.0)
	var m = th.slots["B05-01"].node
	m._arr_t = 2.0
	var cx: float = L.pusat["B05"]
	m.global_position = Vector3(cx + 3.0, 0, -9.0)
	m.patrol_points = _pp([m.global_position, m.global_position])
	m.home = m.global_position
	m.set_state(MonS.S.IDLE)
	var n0: int = th.bunyi_log.size()
	tp(Vector3(cx - 5.0, 0, -9.0))
	hadap_semua()
	m.rotation.y = PI * 0.5      # membelakangi pemain (menghadap barat? bukan: menjauh)
	m.rotation.y = -PI * 0.5
	await detik(0.2)
	m.set_state(MonS.S.IDLE)
	# lempar kaleng sungguhan ke lantai antara pemain dan makhluk
	var j: Dictionary = th.lempar_kaleng(Vector3(cx - 5.0, 1.5, -9.0), Vector3(1, -0.3, 0), 8.0)
	cek("Q1", "lempar kaleng sungguhan: perkiraan titik jatuh ada", bool(j.ok))
	await detik(3.0)
	var benda := 0
	for b in th.bunyi_log:
		if b.jenis == "benda":
			benda += 1
	cek("Q2", "hanya benturan pertama menjadi umpan (bunyi 'benda' = %d walau kaleng memantul)" % benda, benda == 1)
	var menoleh := false
	for e in th.tanda_log:
		if e.id == m.id and e.jenis == "menoleh":
			menoleh = true
	cek("Q3", "umpan kaleng 14 m: makhluk dalam sektor menoleh dan menyelidik sumber", menoleh and th.bunyi_log.any(func(b): return b.jenis == "benda" and absf(b.r - 14.0) < 0.01))
	# kaleng tidak membatalkan terjangan dan tidak mengalahkan K-2 aktif
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	ke_koridor("A03")
	th.pemicu("POS_DILEWATI")
	await detik(2.0)
	var pr = th.slots["A03-01"].node
	pr._arr_t = 2.0
	pr.global_position = Vector3(L.pusat["A03"], 0, -10.0)
	pr.patrol_points = _pp([pr.global_position, pr.global_position])
	pr.set_state(MonS.S.IDLE)
	tp(Vector3(L.pusat["A03"], 0, -6.5))
	pl.hadap(Vector3(0, 0, -1))
	hadap_semua()
	await tunggu(func(): return pr.state == MonS.S.ANCANG, 8.0)
	var sebelum_state: int = pr.state
	th.bunyi(Vector3(L.pusat["A03"] + 4.0, 0, -12.0), 14.0, "benda")
	th.bunyi(Vector3(L.pusat["A03"] + 4.0, 0, -12.0), 22.0, "tembakan")
	cek("Q4", "kaleng/tembakan tidak membatalkan ancang/terjangan yang sudah dimulai", pr.state == sebelum_state or pr.state == MonS.S.TERJANG)
	await detik(6.0)
	pr.set_state(MonS.S.IDLE)
	var rk: Dictionary = th.umpan_a03r()
	await detik(0.5)
	var ks: int = pr.state
	var knock_pos: Vector3 = pr.known_pos
	th.bunyi(Vector3(L.pusat["A03"] - 6.0, 0, -12.0), 14.0, "benda")
	cek("Q5", "kaleng tidak mengalahkan K-2 aktif (sasaran tetap kisi A03r)", pr.state == ks and pr.known_pos.distance_to(knock_pos) < 0.01, str(rk))
	# musik/suara latar/menu tidak menggerakkan AI: pemanggilan sfx tidak mengubah apa pun
	pr.set_state(MonS.S.IDLE)
	th.sfx("geram", pr.global_position, 0.0, 40.0)
	th.sfx("dentum", pr.global_position, 5.0, 60.0)
	await frames(2)
	cek("Q6", "suara latar/efek tidak menggerakkan AI (hanya bunyi() dari titik fisik)", pr.state == MonS.S.IDLE)


func t_b03_7() -> void:
	await dunia_baru(2)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	ke_koridor("B03")
	th.pemicu("GALERI_AMAN")
	await detik(2.0)
	var p1 = th.slots["B03-01"].node
	th.pemicu("JEJAK_DUA")
	th.pemicu("JEJAK_SATU")
	await detik(3.0)
	var tunda_lintasan: bool = th.slots["B03-07"].status == "menunggu" and th.slots["B03-07"].node == null
	cek("V1", "Sulit: B03-07 tidak muncul selama Penyelam utama masih menguasai lintasan", tunda_lintasan, th.slots["B03-07"].alasan)
	var semua_penyelam := 0
	for mm in get_nodes_in_group("monster_v2"):
		if mm.kind == "penyelam" and mm.state != MonS.S.DEAD:
			semua_penyelam += 1
	cek("V2", "hanya satu Penyelam hidup di lintasan", semua_penyelam == 1)
	p1.die()
	var ok := await tunggu(func(): return th.slots["B03-07"].status == "hadir", 6.0)
	cek("V3", "setelah Penyelam utama mati, B03-07 menggantikan (satu Penyelam)", ok)
	var jml := 0
	for mm in get_nodes_in_group("monster_v2"):
		if mm.kind == "penyelam" and mm.state != MonS.S.DEAD:
			jml += 1
	cek("V4", "tetap tepat satu Penyelam hidup", jml == 1)


func t_muat() -> void:
	## simpan/muat di tengah pertemuan C03 dan B01: satu tubuh per ID, di luar pandangan titik pulih, tanpa penjaga baru
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	ke_koridor("C03")
	th.pemicu("KAMERA_MUAT")
	await detik(2.5)
	th.slots["C03-01"].node.die()
	th.pemicu("PINTU_BERAT")
	await tunggu(func(): return th.slots["C03-03"].status == "hadir", 30.0)
	await detik(6.0)
	var ex: Dictionary = JSON.parse_string(JSON.stringify(th.ekspor_status()))
	var mesin_n0: int = ses.mesin_log.size()
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	L.marker("CP7", Vector3(L.pusat["C03"] + 14.0, 0, 8.0), {"room": "AB"})
	th._kumpulkan_marker()
	th.cp_sekarang = "CP7"
	ke_koridor("C03")
	tp(th.marker_pos("CP7"))
	var ok_imp: bool = th.impor_status(ex)
	th.pulih_setelah_muat()
	await detik(8.0)
	cek("M7a", "muat di tengah pertemuan C03: impor berhasil, tahap Penghantam tersimpan (3)", ok_imp and th.penghantam_tahap == 3)
	var tank = th.penghantam_node()
	cek("M7b", "Penghantam dibangun ulang tepat satu, hidup, tanpa membuka lagi pintu C05", tank != null and is_instance_valid(tank) and tank.state != MonS.S.DEAD and hitung_grup() == 1 and ses.mesin_log.filter(func(e): return e == ["PINTU_C05", "terbuka"]).is_empty(), "tubuh=%d mesin=%s" % [hitung_grup(), str(ses.mesin_log)])
	var cp: Vector3 = th.marker_pos("CP7")
	var tampak: bool = tank != null and th._garis_bebas(cp + Vector3(0, 1.6, 0), tank.global_position + Vector3(0, 1.0, 0)) and tank.global_position.distance_to(cp) < 20.0
	cek("M7c", "posisi sesudah muat: aman (tak terlihat dari titik pulih atau >= 8 m)", tank != null and tank.global_position.distance_to(cp) >= 8.0)
	cek("M7d", "penjaga C03 tidak dibangun ulang (mati tetap mati / ditarik tetap selesai)", th.slots["C03-01"].status in ["mati", "selesai"] and th.slots["C03-01"].node == null)
	cek("M7e", "muat tidak mengaktifkan K-2: siklus SIAP, tanpa antrean, hak serang kosong", th.c03_fase == "SIAP" and th.c03_antre == "" and th._hak == null)
	cek("M7f", "total individu unik tetap (2: penjaga mati + Penghantam)", th.total_dimunculkan() == 2, "total=%d" % th.total_dimunculkan())


func t_c03b() -> void:
	## penjaga C03 yang jalur mundurnya terlihat/macet: hak serang dicabut, tetap tak menyerang, Penghantam tetap boleh maju
	await dunia_baru(1)
	ses.hp_max = 1000.0
	ses.hp = 1000.0
	var c3: float = L.pusat["C03"]
	tp(Vector3(c3, 0, 8.0))
	pl.hadap(Vector3(0, 0, 1))           # membelakangi pintu C03 saat penjaga ditempatkan
	th.markers["SP_C03_01"].set_meta("escape", Vector3(c3, 0, -9.0))
	th.markers["SP_C03_01"].global_position = Vector3(c3, 0, -11.0)
	th.markers["SP_C03_01"].set_meta("patrol", [Vector3(c3, 0, -11.0), Vector3(c3, 0, -10.0)])
	th.pemicu("KAMERA_MUAT")
	await tunggu(func(): return th.slots["C03-01"].status == "hadir", 20.0)
	var g = th.slots["C03-01"].node
	cek("Y0", "penjaga ditempatkan saat tak terlihat (kamera membelakangi pintu)", g != null, th.slots["C03-01"].alasan)
	if g == null:
		return
	g._arr_t = 2.0
	pl.hadap(Vector3(0, 0, -1))          # kini pemain menghadap pintu: penjaga terlihat di celah
	await detik(0.5)
	cek("Y0b", "penjaga kini terlihat kamera (jalur mundur tak dapat tertutup pandangan)", th.terlihat_kamera(g.global_position, 1.8))
	var t0: float = th.waktu
	th.pemicu("PINTU_BERAT")
	var ancang_setelah := false
	var tank_t := -1.0
	var w0: float = th.waktu
	while th.waktu - w0 < 45.0:
		await physics_frame
		if g.state == MonS.S.ANCANG or g.state == MonS.S.TERJANG:
			ancang_setelah = true
		if th.slots["C03-03"].status == "hadir" and tank_t < 0.0:
			tank_t = th.waktu - t0
			break
	cek("Y1", "penjaga yang ditarik tidak pernah menyerang setelah PINTU_BERAT", not ancang_setelah and th._cabut.has("C03-01"))
	cek("Y2", "jalur mundur terlihat/macet: Penghantam tetap aktif setelah penjaga dinonaktifkan secara fungsi (%.1f dtk)" % tank_t, tank_t > 0.0 and tank_t < 40.0, "alasan=%s guard=%s/%s mundur_t=%s" % [th.slots["C03-03"].alasan, th.slots["C03-01"].status, MonS.S.keys()[g.state], str(th.slots["C03-01"].get("mundur_t", "-"))])
	cek("Y3", "penjaga tetap ada dan diam (tidak teleport, tidak mati paksa)", g != null and is_instance_valid(g) and g.state != MonS.S.DEAD and g.maks_langkah < 0.25)
	cek("Y4", "hanya Penghantam yang boleh mengejar pada fase ini", th._jumlah_mengejar() <= 1)


func t_perf() -> void:
	## biaya skrip ancaman per langkah fisika dengan 4 makhluk aktif (Sulit). Mesin/OS dapat ikut dibebani proses lain.
	await dunia_baru(2)
	ses.hp_max = 1e9
	ses.hp = 1e9
	ke_koridor("B01")
	th.pemicu("BENGKEL_TERLIHAT")
	th.pemicu("BARANG_PERTAMA")
	th.pemicu("MODUL_TERPASANG")
	th.pemicu("DAYA_AKTIF")
	await detik(4.0)
	tp(Vector3(L.pusat["B01"], 0, -8.0))
	pl.hadap(Vector3(0, 0, -1))
	var aktif: int = th.aktif_sekitar().size()
	th.prof_mgr_total = 0
	th.prof_mgr_puncak = 0
	th.prof_mon_total = 0
	th.prof_mon_puncak = 0
	th.prof_langkah = 0
	var puncak_motor := 0.0
	var jumlah_motor := 0.0
	var n := 0
	var w0: float = th.waktu
	while th.waktu - w0 < 20.0:
		await physics_frame
		var v: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		jumlah_motor += v
		puncak_motor = maxf(puncak_motor, v)
		n += 1
	var pf: Dictionary = th.profil()
	var rata_skrip_ms: float = (float(pf.mgr_rata_us) + float(pf.mon_rata_us)) / 1000.0
	print("  info perf: aktif=%d langkah=%d | skrip ancaman rata/langkah: pengelola %.0f us + makhluk %.0f us = %.3f ms; puncak pengelola %d us, puncak 1 makhluk %d us" % [aktif, int(pf.langkah), float(pf.mgr_rata_us), float(pf.mon_rata_us), rata_skrip_ms, int(pf.mgr_puncak_us), int(pf.mon_puncak_langkah_us)])
	print("  info perf (informasi, mesin+OS bersama proses lain): TIME_PHYSICS_PROCESS rata=%.2f ms puncak=%.2f ms memori statis=%.1f MB objek=%d" % [jumlah_motor / maxf(n, 1), puncak_motor, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, int(Performance.get_monitor(Performance.OBJECT_COUNT))])
	cek("F1", "biaya rata-rata skrip ancaman %.3f ms/langkah (4 aktif) < 1,5 ms (9%% anggaran 16,6 ms)" % rata_skrip_ms, rata_skrip_ms < 1.5 and aktif >= 1)
	cek("F2", "puncak langkah pengelola %.2f ms < 8 ms" % (float(pf.mgr_puncak_us) / 1000.0), float(pf.mgr_puncak_us) < 8000.0)
	cek("F3", "puncak satu makhluk %.2f ms < 4 ms" % (float(pf.mon_puncak_langkah_us) / 1000.0), float(pf.mon_puncak_langkah_us) < 4000.0)
