class_name NV2Threat
extends Node
## Pengelola ancaman NEREVOID V2.2: 26 individu unik (spawn_nv2.json), batas total/aktif/pengejar menurut mode,
## satu hak serang bersama, aturan kemunculan adil (NV2 15), K-2 (A03r, B01, B03, C03), kaleng, bunyi,
## urutan Penghantam + penarikan penjaga C03, pemulihan setelah mati/muat dan ekspor/impor status.
## Tidak memakai Game/Player V1 kecuali membaca sinyal Game.noise_made bila ada. Sesi dibaca lewat duck-typing.
## Antarmuka: siapkan(session, station_root, player). Dokumen: docs/nv2/threat.md.

signal makhluk_tewas(m)                 # kampanye menjatuhkan hadiah

const MonsterScript := preload("res://scripts/nv2/monster_v2.gd")
const KalengScript := preload("res://scripts/nv2/kaleng_v2.gd")
const DATA_PATH := "res://data/nv2/spawn_nv2.json"

signal slot_berubah(id: String, status: String, alasan: String)
signal penghantam_tahap_berubah(tahap: int)
signal k2_berubah(nama: String, fase: String, sisa: float)
signal denyut_lampu(posisi: Vector3, jumlah: int)

# ---- angka yang dapat disetel (NV2 10/15; semua "usulan penyeimbangan") ----
const URUTAN_CP: Array[String] = ["CP0", "CP1", "CP2", "CP3", "CP4", "CP5", "CP5B", "CP6", "CP7", "CP8"]
const PLAYER_KAKI_OFF := 1.05
const AKTIF_RADIUS := 45.0            # "di sekitar pemain" (ukuran statistik)
const GERBANG_RADIUS := 55.0          # radius gerbang batas aktif saat kemunculan (lebih lebar dari ukuran)
const PENSIUN_JAUH := 55.0            # makhluk yang ditinggalkan lebih jauh ini selama PENSIUN_DETIK dipensiunkan
const PENSIUN_DETIK := 8.0
const JARAK_SPAWN_MIN := 6.0          # rute awal dari pemain
const JARAK_CP_MIN := 3.0
const JARAK_INTERAKSI_MIN := 3.0
const BACA_KEDATANGAN := 1.5
const GRACE_CEDERA := 1.5
const GRACE_PEMBUKA := 2.0
const GRACE_BUKA_ANTARMUKA := 0.5
const K2_C03_TERPIKAT := 8.0
const K2_C03_PULIH := 2.0
const K2_B01_JENDELA := 6.0
const K2_A03R_TAHAN := 3.0
const KALENG_RADIUS := 14.0
const TEMBAKAN_RADIUS := 22.0
const KALENG_ULANG := 3.0
const HAK_BASI := 12.0
# radius dengar langkah (m): jalan karet 1 / kisi 5 / lari kisi 12 (NV2 10); nilai lain adalah interpolasi yang dapat disetel
const RADIUS_LANGKAH := {
	"karet": {"jalan": 1.0, "lari": 3.0},
	"pelat": {"jalan": 3.0, "lari": 8.0},
	"kisi": {"jalan": 5.0, "lari": 12.0},
}
const PEMICU_DIKENAL: Array[String] = ["POS_DILEWATI", "INSIDEN_SELESAI", "SIMPANG_DITINGGALKAN", "KAPAL_DITANDAI",
	"LORONG_DIMASUKI", "CERUK_DILEWATI", "BENGKEL_TERLIHAT", "BARANG_PERTAMA", "MODUL_TERPASANG", "DAYA_AKTIF",
	"GALERI_AMAN", "LAB_DILALUI", "JEJAK_SATU", "JEJAK_DUA", "JEJAK_TIGA", "KOPER_DIAMBIL", "GUDANG_DIMASUKI",
	"AKTUATOR_DIAMBIL", "KAMERA_MUAT", "PINTU_BERAT"]
const PREFIX_PERLINDUNGAN: Array[String] = ["ST_CERUK", "ST_LINDUNG", "ST_PERLINDUNGAN", "ST_KELUAR", "ST_AMAN"]

# ---- keadaan ----
var data_override: Dictionary = {}      # hanya uji: menggantikan isi spawn_nv2.json
var session = null
var station_root: Node = null
var player = null
var mode := 1
var peta_berat := RID()                   # peta navigasi kedua untuk Penghantam (diisi main_v2 dari runtime; INT-PETA P3)
var ancaman_aktif := true               # pengaturan pengujian "tanpa AI" (NV2 18 §1.4)
var slots: Dictionary = {}              # id -> {def, status, alasan, node, riwayat, ...}
var urutan: Array[String] = []
var slot_luar_mode: Array[String] = []
var mode_def: Dictionary = {}
var aman: Array[String] = []
var maks_penghantam := 1
var aktif_saat_penghantam := 1
var markers: Dictionary = {}            # nama ternormalisasi -> Marker3D
var ruang_list: Array = []              # [{kode, aabb}]
var waktu := 0.0
var epoch := 0
var grace_sisa := 0.0
var pembuka_terpakai := false
var pemicu_tercatat: Dictionary = {}
var jej_ids: Dictionary = {}
var cp_sekarang := "CP0"
var jatah_b03_terpakai := false
var b03_antre := false
var b03_jalan := false
var c03_fase := "SIAP"
var c03_sisa := 0.0
var c03_sisi := ""
var c03_antre := ""
var c03_gagal: Array = []
var k2_log: Array = []                  # [{t, nama, fase}] bukti waktu siklus K-2
var b01_hingga := -1.0
var penghantam_tahap := 0
var c05_pernah_dibuka := false
var kaleng_cd := 0.0
var log_peristiwa: Array = []
var tanda_log: Array = []
var kerusakan_log: Array = []
var bunyi_log: Array = []
var sfx_log: Array = []
var stat := {"maks_aktif": 0, "maks_kejar": 0, "maks_kontak": 0, "pelanggaran_kontak": 0}

var _hak = null
var _hak_t := 0.0
var _kena: Dictionary = {}
var _cabut: Dictionary = {}
var _tick_t := 0.0
var _spawn_t := 0.0
var _akum_langkah := 0.0
var _ruang_pemain := ""
var _urutan_ph_t := 0.0
var _baru_dibuka := false
var _game = null
var _antrean_pemicu: Array = []
var _sinyal_terhubung := false
var _pemicu_ruang_dicek := {}
var _penutupan_c05 := false
var _tutup_c05_t := 0.0


# ================================================================== persiapan
func siapkan(sesi, akar_stasiun: Node, pemain) -> void:
	session = sesi
	station_root = akar_stasiun
	player = pemain
	mode = int(_sesi_get("mode", 1))
	_muat_data()
	_kumpulkan_marker()
	_hubungkan_sesi()
	var g := get_node_or_null("/root/Game")
	if g != null and g.has_signal("noise_made") and not g.noise_made.is_connected(_on_game_noise):
		g.noise_made.connect(_on_game_noise)
		_game = g
	cp_sekarang = str(_sesi_get("cp", "CP0"))
	_catat_peristiwa("siap", "", "mode=%d slot=%d" % [mode, slots.size()])


func _muat_data() -> void:
	var d: Dictionary = data_override
	if d.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		if f != null:
			var v: Variant = JSON.parse_string(f.get_as_text())
			if v is Dictionary:
				d = v
	if d.is_empty():
		push_error("NV2Threat: spawn_nv2.json tidak terbaca")
		return
	var modes: Array = d.get("mode", [])
	mode = clampi(mode, 0, 2)
	if mode < modes.size():
		mode_def = modes[mode]
	else:
		mode_def = {"total": [12, 20, 26][mode], "aktif": [2, 3, 4][mode], "mengejar": [1, 2, 3][mode], "kontak": 1}
	var pg: Dictionary = d.get("pengecualian", {})
	aman.clear()
	for a in pg.get("aman", []):
		aman.append(str(a))
	maks_penghantam = int(pg.get("maks_penghantam", 1))
	aktif_saat_penghantam = int(pg.get("aktif_saat_penghantam", 1))
	slots.clear()
	urutan.clear()
	slot_luar_mode.clear()
	var rank := {"Cerita": 0, "Normal": 1, "Sulit": 2}
	for s in d.get("slot", []):
		var sd: Dictionary = s
		var sid := str(sd.get("id", ""))
		if sid == "" or slots.has(sid) or slot_luar_mode.has(sid):
			push_error("NV2Threat: ID slot ganda/kosong: " + sid)
			continue
		if int(rank.get(str(sd.get("mulai", "Cerita")), 0)) > mode:
			slot_luar_mode.append(sid)
			continue
		slots[sid] = {"def": sd, "status": "belum", "alasan": "", "node": null, "riwayat": [], "pernah_hadir": false,
			"pernah_di_sektor": false, "jauh_t": 0.0, "muat": false, "hp": -1.0, "pos": null}
		urutan.append(sid)


func _kumpulkan_marker() -> void:
	markers.clear()
	ruang_list.clear()
	_ruang_cache.clear()
	if station_root == null:
		return
	var stack: Array = [station_root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Marker3D:
			markers[_norm(n.name)] = n
			if n.name.begins_with("ST_RUANG_"):
				var mn: Variant = n.get_meta("min", null)
				var mx: Variant = n.get_meta("max", null)
				if mn is Vector3 and mx is Vector3:
					ruang_list.append({"kode": n.name.substr(9), "aabb": AABB(mn, mx - mn).abs()})
		for c in n.get_children():
			stack.append(c)
	# nama penanda peta (INT-PETA) -> nama yang dipakai pengelola
	for k in ALIAS_MARKER.keys():
		if not markers.has(k) and markers.has(ALIAS_MARKER[k]):
			markers[k] = markers[ALIAS_MARKER[k]]


const ALIAS_MARKER := {"ST_K2_B03_TRANSDUSER": "ST_B03_TRANSDUSER"}


static func _norm(nama: String) -> String:
	return nama.replace("-", "_")


func marker_ada(nama: String) -> bool:
	return markers.has(_norm(nama))


func marker_pos(nama: String) -> Vector3:
	var m: Marker3D = markers.get(_norm(nama))
	return m.global_position if m != null else Vector3.INF


func marker_meta(nama: String, kunci: String, bawaan: Variant = null) -> Variant:
	var m: Marker3D = markers.get(_norm(nama))
	if m == null or not m.has_meta(kunci):
		return bawaan
	return m.get_meta(kunci)


func laporan_marker() -> Dictionary:
	## daftar penanda yang diharapkan tetapi tidak ada (bukti "Terhalang" bila peta V2 belum lengkap)
	var hilang: Array = []
	for sid in urutan:
		if not marker_ada("SP_" + sid):
			hilang.append("SP_" + sid)
	for n in ["ST_K2_A03R", "ST_K2_B01", "ST_K2_B03_TRANSDUSER", "ST_K2_C03_UTARA", "ST_K2_C03_SELATAN"]:
		if not marker_ada(n):
			hilang.append(n)
	return {"hilang": hilang, "ruang": ruang_list.size(), "marker": markers.size()}


func _hubungkan_sesi() -> void:
	if session == null or _sinyal_terhubung:
		return
	_sinyal_terhubung = true
	if session.has_signal("jurnal_bertambah"):
		session.jurnal_bertambah.connect(_on_jurnal)
	if session.has_signal("barang_berubah"):
		session.barang_berubah.connect(_on_barang)
	if session.has_signal("mesin_berubah"):
		session.mesin_berubah.connect(_on_mesin)
	if session.has_signal("kondisi_berubah"):
		session.kondisi_berubah.connect(_on_kondisi)
	if session.has_signal("cp_tersimpan"):
		session.cp_tersimpan.connect(_on_cp)
	if session.has_signal("mati"):
		session.mati.connect(pulih_setelah_mati)
	if session.has_signal("pemicu_ancaman"):
		session.pemicu_ancaman.connect(_on_pemicu_sesi)


func _sesi_get(kunci: String, bawaan: Variant) -> Variant:
	if session == null:
		return bawaan
	var v: Variant = session.get(kunci)
	return bawaan if v == null else v


# ================================================================== pembantu pemain dan dunia
func _pemain_ok() -> bool:
	return player != null and is_instance_valid(player)


func kaki_pemain() -> Vector3:
	if not _pemain_ok():
		return Vector3(1e6, 1e6, 1e6)
	return (player.global_position as Vector3) - Vector3(0, PLAYER_KAKI_OFF, 0)


func dada_pemain() -> Vector3:
	return (player.global_position as Vector3) if _pemain_ok() else Vector3(1e6, 1e6, 1e6)


func mata_pemain() -> Vector3:
	if _pemain_ok():
		var c: Variant = player.get("cam")
		if c is Camera3D:
			return (c as Camera3D).global_position
		return (player.global_position as Vector3) + Vector3(0, 0.6, 0)
	return Vector3(1e6, 1e6, 1e6)


func pemain_hidup() -> bool:
	if not _pemain_ok():
		return false
	var a: Variant = player.get("alive")
	if a != null and not bool(a):
		return false
	if session != null:
		var hp: Variant = session.get("hp")
		if hp != null and float(hp) <= 0.0:
			return false
	return true


func pemain_jongkok() -> bool:
	if not _pemain_ok():
		return false
	var c: Variant = player.get("crouching")
	return c != null and bool(c)


func pemain_senter() -> bool:
	if _pemain_ok() and player.has_method("is_flashlight_on"):
		return bool(player.is_flashlight_on())
	return false


func _kecepatan_pemain() -> Vector3:
	if not _pemain_ok():
		return Vector3.ZERO
	var v: Variant = player.get("velocity")
	return v if v is Vector3 else Vector3.ZERO


func _peta() -> RID:
	var w: World3D = (station_root as Node3D).get_world_3d() if station_root is Node3D else null
	if w == null and _pemain_ok():
		w = (player as Node3D).get_world_3d()
	return w.navigation_map if w != null else RID()


func _ruang_fisika() -> PhysicsDirectSpaceState3D:
	var w: World3D = null
	if _pemain_ok():
		w = (player as Node3D).get_world_3d()
	elif station_root is Node3D:
		w = (station_root as Node3D).get_world_3d()
	return w.direct_space_state if w != null else null


func _jalur(a: Vector3, b: Vector3, berat := false) -> PackedVector3Array:
	var map := peta_berat if (berat and peta_berat.is_valid()) else _peta()
	if not map.is_valid() or NavigationServer3D.map_get_iteration_id(map) <= 0:
		return PackedVector3Array()
	if berat and peta_berat.is_valid():
		return NavigationServer3D.map_get_path(map, a, b, true, 2)
	return NavigationServer3D.map_get_path(map, a, b, true)


static func _panjang(p: PackedVector3Array) -> float:
	var t := 0.0
	for i in range(1, p.size()):
		t += p[i - 1].distance_to(p[i])
	return t


func jalur_sah(a: Vector3, b: Vector3, toleransi := 1.6, berat := false) -> Dictionary:
	## {ok, panjang, jalur}. ok bila jalur berakhir dekat b (bukan jalur parsial). berat: peta agen berat (Penghantam)
	var map := peta_berat if (berat and peta_berat.is_valid()) else _peta()
	if not map.is_valid():
		return {"ok": false, "panjang": INF, "jalur": PackedVector3Array()}
	var tb := NavigationServer3D.map_get_closest_point(map, b)
	var p := _jalur(a, tb, berat)
	if p.size() < 1:
		return {"ok": false, "panjang": INF, "jalur": p}
	var ok := p[p.size() - 1].distance_to(tb) <= toleransi and tb.distance_to(b) <= maxf(toleransi, 2.5)
	return {"ok": ok, "panjang": _panjang(p), "jalur": p}


func dapat_dijangkau(m, pos: Vector3, maks_panjang: float) -> bool:
	var r := jalur_sah(m.global_position, pos, 2.0)
	return bool(r.ok) and float(r.panjang) <= maks_panjang


var _ruang_cache: Dictionary = {}


func ruang_di(pos: Vector3) -> String:
	var r := _ruang_pasti(pos)
	if r != "":
		return r
	# ambang pintu dan tebal dinding: penanda terdekat, disimpan per petak 0,25 m dan dihitung dari pusat petak,
	# jadi jawabannya tidak bergantung pada titik mana yang ditanya lebih dulu
	var kunci := Vector3i(floori(pos.x * 4.0), floori(pos.y * 2.0), floori(pos.z * 4.0))
	if not _ruang_cache.has(kunci):
		_ruang_cache[kunci] = _ruang_terdekat((Vector3(kunci) + Vector3(0.5, 0.5, 0.5)) * Vector3(0.25, 0.5, 0.25))
	return _ruang_cache[kunci]


## Ruang yang benar-benar memuat titik ini; "" di ambang pintu atau di luar semua ruang.
func _ruang_pasti(pos: Vector3) -> String:
	for r in ruang_list:
		if (r.aabb as AABB).has_point(pos + Vector3(0, 0.5, 0)):
			return str(r.kode)
	return ""


func _ruang_terdekat(pos: Vector3) -> String:
	var best := ""
	var bd := 10.0
	for k in markers:
		var m: Marker3D = markers[k]
		if not m.has_meta("room"):
			continue
		if absf(m.global_position.y - pos.y) > 3.5:
			continue
		var d := m.global_position.distance_to(pos)
		if d < bd:
			bd = d
			best = str(m.get_meta("room"))
	return best


func ruang_pemain() -> String:
	if session != null and session.has_method("ruang_pemain"):
		return str(session.ruang_pemain())
	return ruang_di(kaki_pemain())


func boleh_tuju(pos: Vector3) -> bool:
	## sektor aman (A00, A01, A02, A04, A05, AB, B04, BC, C01, C02, C04) bebas musuh
	return not aman.has(ruang_di(pos))


func _sektor_dari_ruang(kode: String) -> String:
	if kode.begins_with("A03"):
		return "A03"
	if kode == "A05a" or kode == "A05b":
		return "A05a"
	if kode.begins_with("B01") or kode.begins_with("B02"):
		return "B01"
	if kode.begins_with("B03"):
		return "B03"
	if kode.begins_with("B05"):
		return "B05"
	if kode.begins_with("C03") or kode.begins_with("C05"):
		return "C03"
	return kode


func _kamera_list() -> Array:
	var out: Array = []
	if _pemain_ok():
		var c: Variant = player.get("cam")
		if c is Camera3D:
			out.append(c)
	var vp := get_viewport()
	if vp != null and vp.get_camera_3d() != null and not out.has(vp.get_camera_3d()):
		out.append(vp.get_camera_3d())
	for c2 in get_tree().get_nodes_in_group("nv2_kamera_muat"):
		if c2 is Camera3D:
			out.append(c2)
	return out


func _garis_bebas(a: Vector3, b: Vector3) -> bool:
	## true bila tak ada penghalang; kaca (meta "kaca") tembus pandang
	var ruang := _ruang_fisika()
	if ruang == null:
		return true
	var excl: Array[RID] = []
	if _pemain_ok() and player is CollisionObject3D:
		excl.append((player as CollisionObject3D).get_rid())
	for i in 5:
		var q := PhysicsRayQueryParameters3D.create(a, b, 1)
		q.exclude = excl
		var h := ruang.intersect_ray(q)
		if h.is_empty():
			return true
		var col: Object = h.collider
		if col is Node and (col as Node).has_meta("kaca") and col is CollisionObject3D:
			excl.append((col as CollisionObject3D).get_rid())
			continue
		return false
	return false


func terlihat_kamera(pos: Vector3, tinggi := 1.8) -> bool:
	for c in _kamera_list():
		var cam: Camera3D = c
		if not cam.is_inside_tree():
			continue
		for h in [0.2, tinggi * 0.5, tinggi]:
			var p := pos + Vector3(0, h, 0)
			if cam.is_position_in_frustum(p) and _garis_bebas(cam.global_position, p):
				return true
	return false


func _dari_titik_pulih_terlihat(pos: Vector3) -> bool:
	var cp := _titik_pulih()
	if cp == Vector3.INF:
		return false
	return _garis_bebas(cp + Vector3(0, 1.6, 0), pos + Vector3(0, 1.0, 0))


func _titik_pulih() -> Vector3:
	if marker_ada(cp_sekarang):
		return marker_pos(cp_sekarang)
	return Vector3.INF


# ================================================================== pemicu
func _on_jurnal(jid: String) -> void:
	match jid:
		"J02":
			pemicu("INSIDEN_SELESAI")
		"J03":
			pemicu("KAPAL_DITANDAI")
		"J06", "J07", "J08":
			jej_ids[jid] = true
			var n := jej_ids.size()
			if n >= 1:
				pemicu("JEJAK_SATU")
			if n >= 2:
				pemicu("JEJAK_DUA")
			if n >= 3:
				pemicu("JEJAK_TIGA")
		"J10":
			pemicu("KOPER_DIAMBIL")
		"J14":
			pemicu("KAMERA_MUAT")


func _on_barang(nama: String, lokasi: String) -> void:
	var n := nama.to_lower()
	var l := lokasi.to_lower()
	var dibawa := l.contains("bawa") or l == "inventaris"
	if (n == "modul" or n == "roda") and dibawa:
		pemicu("BARANG_PERTAMA")
	if n == "modul" and (l.contains("pasang") or l.contains("soket")):
		pemicu("MODUL_TERPASANG")
	if n == "koper" and dibawa:
		pemicu("KOPER_DIAMBIL")
	if n == "aktuator" and dibawa:
		pemicu("AKTUATOR_DIAMBIL")


func _on_mesin(mid: String, keadaan: String) -> void:
	var k := keadaan.to_lower()
	if mid.to_upper().contains("DAYA") and k != "mati" and k != "padam" and k != "off" and k != "":
		pemicu("DAYA_AKTIF", {"bantuan": keadaan})


func _on_kondisi(k: int) -> void:
	if k >= 4:
		pemicu("KAMERA_MUAT")


func _on_cp(cp: String) -> void:
	cp_sekarang = cp


func _on_pemicu_sesi(nama: String) -> void:
	pemicu(nama)


func _on_game_noise(pos: Vector3, radius: float, jenis: String) -> void:
	if jenis == "tembakan":
		bunyi(pos, TEMBAKAN_RADIUS, "tembakan", null)
	elif jenis == "benda" or jenis == "mesin" or jenis == "getar":
		bunyi(pos, radius, jenis, null)


func pemicu(nama: String, param: Dictionary = {}) -> void:
	## satu peristiwa mengajukan ID sekali; urutan diproses menurut progres (urutan JSON)
	if not PEMICU_DIKENAL.has(nama):
		_catat_peristiwa("pemicu_tak_dikenal", "", nama)
		return
	if nama == "SIMPANG_DITINGGALKAN" and _cp_indeks() >= 1:
		_catat_peristiwa("pemicu_diabaikan", "", nama + " setelah CP1")
		return
	if pemicu_tercatat.has(nama) and nama != "DAYA_AKTIF":
		return
	var k2 := false
	if nama == "DAYA_AKTIF":
		k2 = str(param.get("bantuan", "")).to_upper().replace("-", "").contains("K2")
		if pemicu_tercatat.has(nama) and not k2:
			return
		if k2 and b01_hingga < 0.0:
			umpan_b01(true)
	pemicu_tercatat[nama] = true
	_catat_peristiwa("pemicu", "", nama)
	if nama == "KAMERA_MUAT":
		_set_tahap(maxi(penghantam_tahap, 1))
	if nama == "PINTU_BERAT":
		_mulai_urutan_penghantam()
	for sid in urutan:
		var s: Dictionary = slots[sid]
		if s.status == "belum" and str(s.def.get("pemicu", "")) == nama:
			_set_status(sid, "menunggu", "dipicu:" + nama)


func _cp_indeks() -> int:
	return URUTAN_CP.find(cp_sekarang)


func _cek_pemicu_ruang() -> void:
	## penanda ST_TRIG_<PEMICU>[_sufiks]: zona picu (meta radius, bawaan 3 m)
	if not _pemain_ok():
		return
	var kp := kaki_pemain()
	for k in markers:
		var ks: String = k
		if not ks.begins_with("ST_TRIG_"):
			continue
		var nama := _nama_pemicu(ks.substr(8))
		if nama == "" or pemicu_tercatat.has(nama):
			continue
		var m: Marker3D = markers[k]
		var r := float(m.get_meta("radius", 3.0))
		if absf(m.global_position.y - kp.y) < 3.0 and Vector2(m.global_position.x - kp.x, m.global_position.z - kp.z).length() <= r:
			pemicu(nama)


func _nama_pemicu(sisa: String) -> String:
	var best := ""
	for n in PEMICU_DIKENAL:
		if sisa == n or sisa.begins_with(n + "_"):
			if n.length() > best.length():
				best = n
	return best


# ================================================================== kemunculan
func _set_status(sid: String, status: String, alasan := "") -> void:
	var s: Dictionary = slots[sid]
	var lama: String = s.status
	s.status = status
	s.alasan = alasan
	_riwayat(sid, status, alasan)
	if lama != status:
		slot_berubah.emit(sid, status, alasan)


func _riwayat(sid: String, aksi: String, alasan: String) -> void:
	var s: Dictionary = slots[sid]
	var r: Array = s.riwayat
	if not r.is_empty() and r[r.size() - 1].aksi == aksi and r[r.size() - 1].alasan == alasan:
		return
	r.append({"t": snappedf(waktu, 0.01), "aksi": aksi, "alasan": alasan})
	if r.size() > 40:
		r.pop_front()
	_catat_peristiwa(aksi, sid, alasan)


func _catat_peristiwa(aksi: String, sid: String, alasan: String) -> void:
	log_peristiwa.append({"t": snappedf(waktu, 0.01), "aksi": aksi, "id": sid, "alasan": alasan})
	if log_peristiwa.size() > 3000:
		log_peristiwa = log_peristiwa.slice(1500)


func total_dimunculkan() -> int:
	var n := 0
	for sid in slots:
		if bool(slots[sid].pernah_hadir):
			n += 1
	return n


func _kind_dari_jenis(j: String) -> String:
	return j.to_lower()


func _monster_hidup(m) -> bool:
	return m != null and is_instance_valid(m) and m.state != MonsterScript.S.DEAD and m.state != MonsterScript.S.DORMANT


func daftar_aktif() -> Array:
	var out: Array = []
	for sid in slots:
		var m = slots[sid].node
		if _monster_hidup(m):
			out.append(m)
	return out


func aktif_sekitar() -> Array:
	var out: Array = []
	var kp := kaki_pemain()
	for m in daftar_aktif():
		if absf(m.global_position.y - kp.y) <= 6.0 and Vector2(m.global_position.x - kp.x, m.global_position.z - kp.z).length() <= AKTIF_RADIUS:
			out.append(m)
	return out


func aktif_gerbang() -> Array:
	var out: Array = []
	var kp := kaki_pemain()
	for m in daftar_aktif():
		if absf(m.global_position.y - kp.y) <= 6.0 and Vector2(m.global_position.x - kp.x, m.global_position.z - kp.z).length() <= GERBANG_RADIUS:
			out.append(m)
	return out


func _jumlah_mengejar() -> int:
	var n := 0
	for m in daftar_aktif():
		if m.hitung_mengejar():
			n += 1
	return n


func penghantam_node():
	var s: Dictionary = slots.get("C03-03", {})
	return s.get("node", null)


func penghantam_aktif() -> bool:
	return _monster_hidup(penghantam_node())


func _batas_aktif() -> int:
	var b := int(mode_def.get("aktif", 2))
	if session != null and session.has_method("batas_aktif"):
		b = int(session.batas_aktif())          # satu sumber batas: sesi
	if penghantam_aktif():
		b = mini(b, aktif_saat_penghantam)
	return b


func cek_spawn(sid: String, abaikan_jarak_kamera := false, pos_ov := Vector3.INF) -> String:
	## "" bila aman; selain itu alasan penundaan (NV2 15 §3-4)
	var s: Dictionary = slots[sid]
	var def: Dictionary = s.def
	var spn := "SP_" + sid
	if not marker_ada(spn):
		return "marker_tidak_ada"
	var pos := marker_pos(spn) if pos_ov == Vector3.INF else pos_ov
	var room := str(marker_meta(spn, "room", ""))
	if room != "" and aman.has(room):
		return "sektor_aman"
	if not bool(s.muat) and session != null and session.has_method("ancaman_diizinkan") and not bool(session.ancaman_diizinkan(sid)):
		return "sesi_menolak"          # saat membangun ulang dari simpanan, status hadir sudah benar di sesi
	if not bool(s.pernah_hadir) and total_dimunculkan() >= int(mode_def.get("total", 12)):
		return "batas_total"
	var kind := _kind_dari_jenis(str(def.get("jenis", "")))
	if grace_sisa > 0.0 and sid == "A03-02":
		return "perlindungan_pembuka"
	if kind == "penghantam":
		if penghantam_aktif():
			return "penghantam_sudah_aktif"
		if penghantam_tahap < 2:
			return "pintu_berat_belum"
		if _urutan_ph_t < 3.0:
			return "peringatan_baut"     # baut jatuh dan pintu melengkung dahulu; tubuh baru boleh maju sesudahnya
	else:
		if penghantam_aktif():
			return "penghantam_aktif"
		if str(def.get("sektor", "")) == "C03" and penghantam_tahap >= 2:
			return "penjaga_sudah_lewat"
	if kind == "penyelam" and _ada_penyelam_hidup(sid):
		return "lintasan_dikuasai"
	if (sid == "B01-05" or sid == "B01-06") and b01_hingga >= 0.0 and waktu < b01_hingga:
		return "jendela_k2"
	# batas aktif di sekitar pemain
	var kp := kaki_pemain()
	var dekat := absf(pos.y - kp.y) <= 6.0 and Vector2(pos.x - kp.x, pos.z - kp.z).length() <= GERBANG_RADIUS
	if kind == "penghantam":
		for mk in aktif_gerbang():
			if not _cabut.has(mk.id):         # penjaga yang hak serangnya dicabut dan sudah diam dianggap dinonaktifkan
				return "bahaya_kecil_aktif"
		if not _penjaga_c03_aman():
			return "penjaga_belum_ditarik"
	else:
		if not dekat:
			return "terlalu_jauh"      # ditunda sampai pemain mendekat; dipensiunkan bila pemain melewati sektor
		if aktif_gerbang().size() >= _batas_aktif():
			return "batas_aktif"
	# jarak aman dan kamera
	if pos.distance_to(kp) < JARAK_SPAWN_MIN:
		return "terlalu_dekat_pemain"
	if not abaikan_jarak_kamera and terlihat_kamera(pos, float(MonsterScript.CFG[kind].height)):
		return "di_kamera"
	var cp := _titik_pulih()
	if cp != Vector3.INF and pos.distance_to(cp) < JARAK_CP_MIN:
		return "dekat_titik_pulih"
	for k in markers:
		var ks: String = k
		if ks.begins_with("I_"):
			var m: Marker3D = markers[k]
			if absf(m.global_position.y - pos.y) < 3.0 and Vector2(m.global_position.x - pos.x, m.global_position.z - pos.z).length() < JARAK_INTERAKSI_MIN:
				return "dekat_interaksi"
	# kapsul bebas
	var ruang := _ruang_fisika()
	if ruang != null:
		var cfgm: Dictionary = MonsterScript.CFG[kind]
		var cap := CapsuleShape3D.new()
		cap.radius = float(cfgm.radius)
		cap.height = float(cfgm.height)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cap
		q.transform = Transform3D(Basis.IDENTITY, pos + Vector3(0, float(cfgm.height) / 2.0 + 0.06, 0))
		q.collision_mask = 1 | 4 | 8
		if _pemain_ok() and player is CollisionObject3D:
			q.exclude = [(player as CollisionObject3D).get_rid()]
		if not ruang.intersect_shape(q, 1).is_empty():
			return "kapsul_terhalang"
	# navigasi mencapai titik selidik, jarak rute dari pemain
	var patrol := _patroli_dari_marker(spn, pos)
	var tujuan: Vector3 = patrol[mini(1, patrol.size() - 1)]
	var rn := jalur_sah(pos, tujuan, 2.0)
	if not bool(rn.ok):
		return "navigasi_tak_sampai"
	var rp := jalur_sah(kp, pos, 2.5)
	if bool(rp.ok) and float(rp.panjang) < JARAK_SPAWN_MIN:
		return "terlalu_dekat_pemain"
	# jangan mengapit dan jangan menutup jalan keluar
	if _mengapit(pos):
		return "mengapit"
	if _menutup_jalan_keluar(pos):
		return "di_pintu_keluar"
	return ""


func _ada_penyelam_hidup(kecuali: String) -> bool:
	for sid in slots:
		if sid == kecuali:
			continue
		var s: Dictionary = slots[sid]
		if str(s.def.get("jenis", "")) == "Penyelam" and (s.status == "hadir" or s.status == "mundur") and _monster_hidup(s.node):
			return true
	return false


func _mengapit(pos: Vector3) -> bool:
	var kp := kaki_pemain()
	var a := Vector2(pos.x - kp.x, pos.z - kp.z)
	if a.length() > 18.0:
		return false
	for m in aktif_sekitar():
		var b := Vector2(m.global_position.x - kp.x, m.global_position.z - kp.z)
		if b.length() > 18.0 or b.length() < 0.1 or a.length() < 0.1:
			continue
		if rad_to_deg(a.angle_to(b)) > 150.0:
			return true
	return false


func _target_keluar_pemain() -> Vector3:
	var kp := kaki_pemain()
	var best := Vector3.INF
	var bd := 1e9
	for k in markers:
		var ks: String = k
		var cocok := false
		for p in PREFIX_PERLINDUNGAN:
			if ks.begins_with(p):
				cocok = true
				break
		if not cocok:
			continue
		var m: Marker3D = markers[k]
		var d := m.global_position.distance_to(kp)
		if d < bd and d > 1.5:
			bd = d
			best = m.global_position
	return best


func _menutup_jalan_keluar(pos: Vector3) -> bool:
	var tgt := _target_keluar_pemain()
	if tgt == Vector3.INF:
		return false
	var r := jalur_sah(kaki_pemain(), tgt, 2.0)
	if not bool(r.ok):
		return false
	var j: PackedVector3Array = r.jalur
	for i in range(1, j.size()):
		var a := Vector2(j[i - 1].x, j[i - 1].z)
		var b := Vector2(j[i].x, j[i].z)
		var p := Vector2(pos.x, pos.z)
		var cp := Geometry2D.get_closest_point_to_segment(p, a, b)
		if cp.distance_to(p) < 1.8:
			return true
	return false


func _patroli_dari_marker(spn: String, pos: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var v: Variant = marker_meta(spn, "patrol", [])
	if v is Array or v is PackedVector3Array:
		for p in v:
			if p is Vector3:
				out.append(p)
	if out.size() < 2:
		out.append(pos)
		out.append(pos + Vector3(2, 0, 0))
	return out


func _coba_spawn(sid: String) -> void:
	if session != null and session.get("kampanye") != null and sid in K3Data.SLOT_SEPI:
		return
	var s: Dictionary = slots[sid]
	var spn := "SP_" + sid
	var pos := marker_pos(spn)
	var alasan := ""
	if bool(s.muat):
		# membangun ulang dari simpanan: posisi patroli aman di luar pandangan titik pulih (NV2 12)
		pos = _pos_muat(sid)
		alasan = "muat_tunggu_posisi_aman" if pos == Vector3.INF else cek_spawn(sid, false, pos)
	else:
		alasan = cek_spawn(sid)
	if alasan != "":
		if s.alasan != alasan:
			s.alasan = alasan
			_riwayat(sid, "tunda", alasan)
		return
	_pasang_node(sid, pos)


func _pos_muat(sid: String) -> Vector3:
	var s: Dictionary = slots[sid]
	var spn := "SP_" + sid
	var sp := marker_pos(spn)
	var cand: Array[Vector3] = []
	if s.pos is Vector3:
		cand.append(s.pos)
	for p in _patroli_dari_marker(spn, sp):
		cand.append(p)
	if sp != Vector3.INF:
		cand.append(sp)
	var cp := _titik_pulih()
	var map := _peta()
	var kind := _kind_dari_jenis(str(s.def.get("jenis", "")))
	for c in cand:
		var cc: Vector3 = c
		if map.is_valid() and NavigationServer3D.map_get_iteration_id(map) > 0:
			if NavigationServer3D.map_get_closest_point(map, cc).distance_to(cc) > 1.5:
				continue
		if cp != Vector3.INF and (cc.distance_to(cp) < 8.0 or _garis_bebas(cp + Vector3(0, 1.6, 0), cc + Vector3(0, 1.0, 0))):
			continue
		if terlihat_kamera(cc, float(MonsterScript.CFG[kind].height)):
			continue
		return cc
	return Vector3.INF


func _pasang_node(sid: String, pos: Vector3) -> void:
	var s: Dictionary = slots[sid]
	var spn := "SP_" + sid
	var kind := _kind_dari_jenis(str(s.def.get("jenis", "")))
	var was_muat := bool(s.muat)
	var m = MonsterScript.new()
	m.konfigurasi(kind, sid, s.def, self, player, mode)
	m.name = "M_" + sid.replace("-", "_")
	var patrol := _patroli_dari_marker(spn, pos)
	m.patrol_points = patrol
	m.home = pos
	var esc: Variant = marker_meta(spn, "escape", null)
	m.escape_pos = esc if esc is Vector3 else patrol[0]
	add_child(m)
	if kind == "penghantam" and peta_berat.is_valid():
		m.pakai_peta_berat(peta_berat)
	m.mati_sig.connect(_on_mati_makhluk)
	var map := _peta()
	if map.is_valid() and NavigationServer3D.map_get_iteration_id(map) > 0:
		var snap := NavigationServer3D.map_get_closest_point(map, pos)
		if snap.distance_to(pos) < 1.0:
			pos = Vector3(pos.x, snap.y, pos.z)
	m.aktifkan(pos)
	s.node = m
	s.pernah_hadir = true
	if bool(s.muat) and float(s.hp) > 0.0 and kind != "penghantam":
		m.hp = float(s.hp)
	s.muat = false
	_set_status(sid, "hadir", "")
	var teks_tanda: String = str(s.def.get("tanda", ""))
	if teks_tanda != "":
		_takarir(teks_tanda, pos, "tanda")
		tanda_log.append({"t": waktu, "id": sid, "jenis": "kedatangan", "teks": teks_tanda, "atk": ""})
	if kind == "penghantam":
		_set_tahap(3)
		if not was_muat:
			_buka_c05()


func _on_mati_makhluk(m) -> void:
	makhluk_tewas.emit(m)
	if _hak == m:
		lepas_hak(m)
	var sid: String = m.id
	if slots.has(sid) and slots[sid].status != "mati":
		_set_status(sid, "mati", "")
		_catat_sesi("makhluk_mati", {"id": sid})
	if b03_antre and _penyelam_aktif() == null:
		b03_antre = false          # Penyelam mati: perintah tertunda gugur dan jatah tidak terpakai
		_toast("Jalur aman", "k2")


func _pensiun_menunggu(delta: float) -> void:
	var ps := _sektor_dari_ruang(_ruang_pemain)
	var kp := kaki_pemain()
	for sid in urutan:
		var s: Dictionary = slots[sid]
		if s.status != "menunggu":
			continue
		var sektor := str(s.def.get("sektor", ""))
		if ps == sektor:
			s.pernah_di_sektor = true
			s.jauh_t = 0.0
		elif bool(s.pernah_di_sektor):
			s.jauh_t += delta
			if s.jauh_t > 6.0:
				_set_status(sid, "selesai", "dilewati")
				continue
		var p := marker_pos("SP_" + sid)
		if p != Vector3.INF and (absf(p.y - kp.y) > 9.0 or Vector2(p.x - kp.x, p.z - kp.z).length() > 90.0) and bool(s.pernah_di_sektor):
			_set_status(sid, "selesai", "terlewat_jauh")


# ================================================================== gelung utama
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		grace_sisa = maxf(grace_sisa, GRACE_BUKA_ANTARMUKA)


var prof_mgr_total := 0
var prof_mgr_puncak := 0
var prof_mon_total := 0
var prof_mon_puncak := 0
var prof_langkah := 0


func profil() -> Dictionary:
	## biaya skrip ancaman per langkah fisika (mikrodetik): pengelola dan seluruh makhluk
	var n := maxi(prof_langkah, 1)
	return {"langkah": prof_langkah, "mgr_rata_us": float(prof_mgr_total) / n, "mgr_puncak_us": prof_mgr_puncak,
		"mon_rata_us": float(prof_mon_total) / n, "mon_puncak_langkah_us": prof_mon_puncak}


func _physics_process(delta: float) -> void:
	var _p0 := Time.get_ticks_usec()
	_physics_isi(delta)
	var _d := Time.get_ticks_usec() - _p0
	prof_mgr_total += _d
	prof_mgr_puncak = maxi(prof_mgr_puncak, _d)
	prof_langkah += 1


func _physics_isi(delta: float) -> void:
	waktu += delta
	grace_sisa = maxf(0.0, grace_sisa - delta)
	kaleng_cd = maxf(0.0, kaleng_cd - delta)
	_langkah_pemain(delta)
	_perbarui_k2(delta)
	_pantau_hak(delta)
	_tick_t += delta
	if _tick_t >= 0.25:
		var dt := _tick_t
		_tick_t = 0.0
		_tick(dt)
	_spawn_t += delta
	if _spawn_t >= 0.5:
		_spawn_t = 0.0
		if ancaman_aktif and _pemain_ok():
			for sid in urutan:
				if slots[sid].status == "menunggu":
					_coba_spawn(sid)
	_statistik()


func _tick(dt: float) -> void:
	_ruang_pemain = ruang_pemain() if _pemain_ok() else ""
	_cek_pemicu_ruang()
	_pensiun_menunggu(dt)
	_pensiun_ditinggalkan(dt)
	_tegakkan_sektor_aman()
	_periksa_mundur()
	_langkah_penghantam(dt)
	_c03_antre_cek()
	_b03_antre_cek()
	if _kena.size() > 200:
		_kena.clear()


func _pensiun_ditinggalkan(dt: float) -> void:
	## makhluk yang jauh tertinggal (di luar pandangan) dipensiunkan agar batas aktif tidak diduduki sisa lama
	var kp := kaki_pemain()
	for sid in slots:
		var s: Dictionary = slots[sid]
		var m = s.node
		if s.status != "hadir" or not _monster_hidup(m) or sid == "C03-03":
			continue
		var d := Vector2(m.global_position.x - kp.x, m.global_position.z - kp.z).length()
		var jauh := d > PENSIUN_JAUH or absf(m.global_position.y - kp.y) > 6.0
		if jauh and not m.sedang_serang() and not m.k2_aktif() and not terlihat_kamera(m.global_position, float(m.cfg.height)):
			s["jauh_hadir"] = float(s.get("jauh_hadir", 0.0)) + dt
			if float(s.jauh_hadir) >= PENSIUN_DETIK:
				_pensiunkan(sid, "ditinggalkan")
		else:
			s["jauh_hadir"] = 0.0


func _tegakkan_sektor_aman() -> void:
	for m in daftar_aktif():
		if m.state in [MonsterScript.S.MUNDUR, MonsterScript.S.KEDATANGAN, MonsterScript.S.K2_MENUJU, MonsterScript.S.K2_TERPIKAT, MonsterScript.S.K2_PULIH]:
			continue
		var r := _ruang_pasti(m.global_position)      # ambang pintu bukan ruang aman
		if r != "" and aman.has(r) and not m.sedang_diusir():
			_catat_peristiwa("paksa_keluar_sektor_aman", m.id, r)
			m.batalkan_serangan("sektor_aman")
			m.usir(3.0)
			m.set_state(MonsterScript.S.PATROL)
			m._pilih_patroli(false)


func _statistik() -> void:
	var a := aktif_sekitar().size()
	stat.maks_aktif = maxi(int(stat.maks_aktif), a)
	var c := _jumlah_mengejar()
	stat.maks_kejar = maxi(int(stat.maks_kejar), c)
	var kontak := 0
	for m in daftar_aktif():
		if m.dalam_kontak():
			kontak += 1
	stat.maks_kontak = maxi(int(stat.maks_kontak), kontak)
	if kontak > 1:
		stat.pelanggaran_kontak = int(stat.pelanggaran_kontak) + 1


func statistik() -> Dictionary:
	return stat.duplicate()


# ================================================================== hak serang tunggal dan kerusakan
func minta_hak(m) -> bool:
	if not ancaman_aktif or not pemain_hidup():
		return false
	if _cabut.has(m.id):
		return false
	if grace_sisa > 0.0:
		return false
	if _hak != null and _hak != m:
		if is_instance_valid(_hak) and _hak.sedang_serang() and _hak_t < HAK_BASI:
			return false
	if session != null and session.has_method("minta_hak_serang"):
		# sesi = pemegang satu-satunya hak serang; hak basi pengelola dilepas dulu
		if _hak != null and _hak != m and is_instance_valid(_hak):
			session.lepas_hak_serang(str(_hak.id))
		if not bool(session.minta_hak_serang(str(m.id))):
			return false
	_hak = m
	_hak_t = 0.0
	return true


func lepas_hak(m) -> void:
	if _hak == m:
		_hak = null
	if session != null and session.has_method("lepas_hak_serang"):
		session.lepas_hak_serang(str(m.id))


func _lepas_hak_basi() -> void:
	if _hak != null and is_instance_valid(_hak) and session != null and session.has_method("lepas_hak_serang"):
		session.lepas_hak_serang(str(_hak.id))
	_hak = null


func _pantau_hak(delta: float) -> void:
	if _hak != null:
		if not is_instance_valid(_hak) or _hak.state == MonsterScript.S.DEAD or _hak.state == MonsterScript.S.DORMANT:
			_lepas_hak_basi()
			return
		_hak_t += delta
		if not _hak.sedang_serang():
			_lepas_hak_basi()      # keadaan tidak lagi menyerang: hak kembali (jeda, pemulihan, adegan)
	else:
		_hak_t = 0.0


func terapkan_kerusakan(m, attack_id: String, persen: float) -> bool:
	## satu pasangan serangan-korban hanya kena sekali; periksa korban, fase, penghalang dan sesi sebelum HP berkurang
	if _hak != m or attack_id == "" or m._attack_epoch != epoch:
		return false
	if not pemain_hidup() or grace_sisa > 0.0:
		return false
	var key := attack_id + "|pemain"
	if _kena.has(key):
		return false
	if not _garis_bebas(m.global_position + Vector3(0, 0.9, 0), dada_pemain()):
		return false       # sekat/pelindung memutus serangan
	_kena[key] = true
	var skala := 0.5 if mode == 0 else 1.0
	var hpmax := float(_sesi_get("hp_max", 100.0))
	var jumlah := persen / 100.0 * hpmax * skala
	var pembuka := not pembuka_terpakai and str(m.slot.get("sektor", "")) == "A03"
	var diterima := true
	var insiden_belum: bool = false
	if session != null and pembuka:
		var sd: Variant = session.get("S")
		insiden_belum = sd is Dictionary and not bool((sd as Dictionary).get("insiden", true))
	if pembuka and insiden_belum and session.has_method("minta_interaksi"):
		# perayap pembuka menubruk sebelum simpang dilewati: dunia mengirim "tertabrak" (satu insiden, satu J02, cedera pembuka)
		var rt: Variant = session.minta_interaksi("A03_PILAR", "tertabrak", {"jangkauan": true, "dunia": true, "pesan_id": "tabrak:" + attack_id})
		if rt is Dictionary and not bool((rt as Dictionary).get("ok", false)):
			diterima = false
	elif session != null and session.has_method("terima_kerusakan"):
		var nama: String = str(m.cfg.get("nama", "Makhluk"))
		var sumber := "%s %s" % [nama, m.id]
		var r: Variant
		if _argc_kerusakan() >= 3:
			r = session.terima_kerusakan(jumlah, sumber, attack_id)     # sesi mencatat ID serangan juga
		else:
			r = session.terima_kerusakan(jumlah, sumber)
		if r is bool and not bool(r):
			diterima = false          # sesi menolak (perlindungan cedera sesi, sudah mati): bukan cedera
	if not diterima:
		_catat_peristiwa("cedera_ditolak_sesi", m.id, attack_id)
		return false
	grace_sisa = GRACE_PEMBUKA if pembuka else GRACE_CEDERA
	if pembuka:
		pembuka_terpakai = true
	kerusakan_log.append({"t": waktu, "id": m.id, "atk": attack_id, "jumlah": jumlah, "persen": persen, "fase": "kena",
		"grace": grace_sisa, "pembuka": pembuka})
	_catat_sesi("cedera_makhluk", {"id": m.id, "atk": attack_id, "jumlah": jumlah})
	if m.kind == "penghantam" and _pemain_ok() and player.has_method("knock"):
		player.knock(dada_pemain() - m.global_position, 5.0)
	return true


var _argc_cache := -1


func _argc_kerusakan() -> int:
	if _argc_cache >= 0:
		return _argc_cache
	_argc_cache = 2
	if session != null and session.get_script() != null:
		for md in (session.get_script() as Script).get_script_method_list():
			if str(md.name) == "terima_kerusakan":
				_argc_cache = (md.args as Array).size()
	return _argc_cache


func baru_id_serangan(m) -> String:
	return m.id


func skala_ancang() -> float:
	return 1.5 if mode == 0 else 1.0


func minta_kejar(m) -> bool:
	if not ancaman_aktif:
		return false
	if session != null and session.has_method("set_mengejar"):
		# sesi = sumber tunggal batas pengejar (1/2/3): segarkan hitungannya lalu minta jatah untuk makhluk ini
		for o in daftar_aktif():
			if o != m:
				session.set_mengejar(str(o.id), o.hitung_mengejar())
		return bool(session.set_mengejar(str(m.id), true))
	var n := 0
	for o in daftar_aktif():
		if o != m and o.hitung_mengejar():
			n += 1
	return n < int(mode_def.get("mengejar", 1))


# ================================================================== bunyi
func _permukaan_di_bawah(kaki: Vector3) -> String:
	var ruang := _ruang_fisika()
	if ruang == null:
		return "pelat"
	var q := PhysicsRayQueryParameters3D.create(kaki + Vector3(0, 0.4, 0), kaki + Vector3(0, -1.0, 0), 1)
	var h := ruang.intersect_ray(q)
	if h.is_empty():
		return "pelat"
	var col: Object = h.collider
	if col is Node:
		var n := col as Node
		for i in 3:
			if n == null:
				break
			if n.has_meta("permukaan"):
				return str(n.get_meta("permukaan"))
			n = n.get_parent()
	return "pelat"


func _langkah_pemain(delta: float) -> void:
	if not _pemain_ok() or not pemain_hidup():
		_akum_langkah = 0.0
		return
	var v := _kecepatan_pemain()
	var sp := Vector2(v.x, v.z).length()
	if sp < 0.4:
		_akum_langkah = 0.0       # diam tidak memicu
		return
	if player.has_method("is_on_floor") and not player.is_on_floor():
		return
	var lari := sp > 3.8
	var jongkok := pemain_jongkok()
	var stride := 2.9 if lari else (1.7 if jongkok else 2.2)
	_akum_langkah += sp * delta
	if _akum_langkah < stride:
		return
	_akum_langkah = 0.0
	var perm := _permukaan_di_bawah(kaki_pemain())
	var tab: Dictionary = RADIUS_LANGKAH.get(perm, RADIUS_LANGKAH["pelat"])
	var r := float(tab["lari" if lari else "jalan"])
	if jongkok:
		r *= 0.6
	if mode == 2 and perm == "kisi":
		r *= 1.2
	bunyi(kaki_pemain(), r, "lari" if lari else "langkah", null)


func bunyi(pos: Vector3, radius: float, jenis: String, sumber = null) -> void:
	## semua bunyi bersumber dari titik fisik; latar/musik/menu tidak pernah memanggil fungsi ini
	if not ancaman_aktif:
		return
	bunyi_log.append({"t": waktu, "pos": pos, "r": radius, "jenis": jenis})
	if bunyi_log.size() > 600:
		bunyi_log = bunyi_log.slice(300)
	for m in daftar_aktif():
		if m == sumber:
			continue
		m.dengar(pos, radius, jenis)


func perkiraan_jatuh(asal: Vector3, arah: Vector3, kecepatan := 10.0) -> Dictionary:
	## titik jatuh di permukaan terlihat; bila tak ada sasaran sah: ok=false (batal tanpa biaya)
	var ruang := _ruang_fisika()
	if ruang == null:
		return {"ok": false}
	var v := arah.normalized() * kecepatan + Vector3(0, 2.0, 0)
	var p := asal
	var dt := 0.02
	for i in 200:
		var np := p + v * dt
		v.y -= 9.8 * dt
		var q := PhysicsRayQueryParameters3D.create(p, np, 1)
		var h := ruang.intersect_ray(q)
		if not h.is_empty():
			return {"ok": true, "pos": h.position, "normal": h.normal}
		p = np
	return {"ok": false}


func lempar_kaleng(asal: Vector3, arah: Vector3, kecepatan := 10.0) -> Dictionary:
	if kaleng_cd > 0.0:
		return {"ok": false, "alasan": "belum_siap", "sisa": kaleng_cd}
	var j := perkiraan_jatuh(asal, arah, kecepatan)
	if not bool(j.ok):
		return {"ok": false, "alasan": "tanpa_sasaran"}
	kaleng_cd = KALENG_ULANG
	var k: RigidBody3D = KalengScript.new()
	k.mgr = self
	k.radius_bunyi = KALENG_RADIUS
	add_child(k)
	k.global_position = asal
	k.linear_velocity = arah.normalized() * kecepatan + Vector3(0, 2.0, 0)
	return {"ok": true, "jatuh": j.pos, "kaleng": k}


func _on_kaleng_siap() -> bool:
	return kaleng_cd <= 0.0


# ================================================================== K-2
func _penyelam_aktif():
	for sid in slots:
		var s: Dictionary = slots[sid]
		if str(s.def.get("jenis", "")) == "Penyelam" and s.status == "hadir" and _monster_hidup(s.node):
			return s.node
	return null


func umpan_b03() -> Dictionary:
	if jatah_b03_terpakai:
		return {"ok": false, "alasan": "jatah_habis", "teks": "Pengalihan lab sudah dipakai"}
	var p = _penyelam_aktif()
	if p == null:
		_toast("Jalur aman", "k2")
		return {"ok": false, "alasan": "jalur_aman", "teks": "Jalur aman"}
	if b03_antre:
		return {"ok": false, "alasan": "antre_penuh", "teks": "Menunggu lintasan bebas"}
	if b03_jalan:
		return {"ok": false, "alasan": "sedang_berjalan"}
	if p.sedang_terjang():
		b03_antre = true
		_toast("Menunggu lintasan bebas", "k2")
		k2_berubah.emit("B03", "MENUNGGU", 0.0)
		return {"ok": true, "alasan": "menunggu", "teks": "Menunggu lintasan bebas"}
	return _jalankan_b03()


func _jalankan_b03() -> Dictionary:
	b03_antre = false
	var p = _penyelam_aktif()
	if p == null:
		_toast("Jalur aman", "k2")
		return {"ok": false, "alasan": "jalur_aman", "teks": "Jalur aman"}
	if not marker_ada("ST_K2_B03_TRANSDUSER"):
		_catat_peristiwa("k2_b03_gagal", "", "marker ST_K2_B03_TRANSDUSER tidak ada")
		return {"ok": false, "alasan": "marker_tidak_ada"}
	var pos := marker_pos("ST_K2_B03_TRANSDUSER")
	var r := jalur_sah(p.global_position, pos, 1.8)
	if not bool(r.ok) or _jalur_lewat_pintu(r.jalur):
		_catat_peristiwa("k2_b03_gagal", "", "rute tidak sah (tanpa melewati pintu)")
		_toast("Sumber tak terjangkau", "k2")
		return {"ok": false, "alasan": "rute"}
	jatah_b03_terpakai = true       # aktivasi sumber berhasil: ketukan fisik + indikator
	b03_jalan = true
	_takarir("Ketukan di transduser lab", pos, "k2")
	denyut_lampu.emit(pos, 2)
	bunyi_log.append({"t": waktu, "pos": pos, "r": 0.0, "jenis": "k2_b03"})
	p.k2_menuju(pos, "B03")
	k2_berubah.emit("B03", "MENUJU", 0.0)
	_catat_sesi("k2_b03", {})
	return {"ok": true, "alasan": "dijalankan"}


func _jalur_lewat_pintu(j: PackedVector3Array) -> bool:
	for n in ["ST_PINTU_LAB", "ST_K2_B03_PINTU"]:
		if marker_ada(n):
			var pp := marker_pos(n)
			var rr := float(marker_meta(n, "radius", 1.2))
			for i in range(1, j.size()):
				var cp := Geometry3D.get_closest_point_to_segment(pp, j[i - 1], j[i])
				if cp.distance_to(pp) < rr:
					return true
	return false


func _b03_antre_cek() -> void:
	if not b03_antre:
		return
	var p = _penyelam_aktif()
	if p == null:
		b03_antre = false
		_toast("Jalur aman", "k2")
		return
	if not p.sedang_terjang():
		_jalankan_b03()


func umpan_c03(sisi: String) -> Dictionary:
	var sd := sisi.to_lower()
	if sd != "utara" and sd != "selatan":
		return {"ok": false, "alasan": "sisi_tak_dikenal"}
	if c03_fase != "SIAP":
		return {"ok": false, "alasan": "belum_siap", "fase": c03_fase}
	if c03_antre != "":
		return {"ok": false, "alasan": "antre_penuh", "teks": "Menunggu lintasan bebas"}
	var t = penghantam_node()
	if not _monster_hidup(t) or penghantam_tahap < 3:
		_catat_peristiwa("k2_c03_tanpa_sasaran", "C03-03", sd)
		return {"ok": true, "terpicu": false, "alasan": "tanpa_sasaran"}
	if t.sedang_terjang():
		c03_antre = sd
		_toast("Menunggu lintasan bebas", "k2")
		k2_berubah.emit("C03", "MENUNGGU", 0.0)
		return {"ok": true, "alasan": "menunggu", "teks": "Menunggu lintasan bebas"}
	return _mulai_c03(sd)


func _mulai_c03(sd: String) -> Dictionary:
	c03_antre = ""
	var t = penghantam_node()
	var nama := "ST_K2_C03_" + sd.to_upper()
	if not _monster_hidup(t) or not marker_ada(nama):
		return _gagal_c03("marker/penghantam tak ada")
	var pos := marker_pos(nama)
	var r := jalur_sah(t.global_position, pos, 2.0, true)
	if not bool(r.ok):
		return _gagal_c03("rute")
	c03_fase = "MENUJU"
	_k2_catat("C03", "MENUJU")
	c03_sisi = sd
	c03_sisa = 0.0
	denyut_lampu.emit(pos, 2)
	_toast("MENUJU", "k2")
	k2_berubah.emit("C03", "MENUJU", 0.0)
	t.k2_menuju(pos, "C03_" + sd)
	return {"ok": true, "terpicu": true, "alasan": "menuju"}


func _gagal_c03(sebab: String) -> Dictionary:
	## sumber tak terjangkau: lepas kunci, catat kerusakan rute; jangan memainkan status sibuk palsu
	c03_fase = "SIAP"
	_k2_catat("C03", "SIAP")
	c03_sisa = 0.0
	c03_antre = ""
	c03_gagal.append({"t": waktu, "sebab": sebab})
	_catat_peristiwa("k2_c03_gagal_rute", "C03-03", sebab)
	_catat_sesi("k2_c03_gagal_rute", {"sebab": sebab})
	var t = penghantam_node()
	if _monster_hidup(t):
		t.k2_lepas()
	_toast("Sumber tidak terjangkau • coba lagi", "k2")
	k2_berubah.emit("C03", "SIAP", 0.0)
	return {"ok": false, "alasan": "gagal_rute", "sebab": sebab}


func _c03_antre_cek() -> void:
	if c03_antre == "":
		return
	var t = penghantam_node()
	if not _monster_hidup(t):
		c03_antre = ""
		return
	if c03_fase == "SIAP" and not t.sedang_terjang():
		_mulai_c03(c03_antre)


func umpan_a03r() -> Dictionary:
	## tombol uji A03r: Perayap bergerak ke kisi sisi dok. Tidak memakai jatah B03.
	var pos := marker_pos("ST_K2_A03R")
	if pos == Vector3.INF:
		return {"ok": false, "alasan": "marker_tidak_ada"}
	_takarir("Dua ketukan di balik kisi dok", pos, "k2")
	denyut_lampu.emit(pos, 2)
	var n := 0
	for sid in slots:
		var s: Dictionary = slots[sid]
		if str(s.def.get("sektor", "")) != "A03" or s.status != "hadir" or not _monster_hidup(s.node):
			continue
		var m = s.node
		if m.k2_aktif() or m.sedang_serang():
			continue
		if not bool(jalur_sah(m.global_position, pos, 1.8).ok):
			continue
		m.k2_menuju(pos, "A03R")
		n += 1
	return {"ok": true, "terpicu": n > 0, "penerima": n}


func umpan_b01(dari_daya := false) -> Dictionary:
	## sakelar "Uji K-2 • dinding barat" atau enam detik pertama setelah daya K-2. Tidak memakai jatah B03.
	var pos := marker_pos("ST_K2_B01")
	if pos == Vector3.INF:
		return {"ok": false, "alasan": "marker_tidak_ada"}
	if b01_hingga >= 0.0 and waktu < b01_hingga:
		return {"ok": false, "alasan": "sedang_berjalan"}
	b01_hingga = waktu + K2_B01_JENDELA
	_takarir("K-2 mengetuk di dinding barat", pos, "k2")
	_toast("Sumber berpindah • Bengkel", "k2")
	denyut_lampu.emit(pos, 2)
	var n := 0
	for sid in slots:
		var s: Dictionary = slots[sid]
		if str(s.def.get("jenis", "")) != "Pendengar" or str(s.def.get("sektor", "")) != "B01":
			continue
		if s.status != "hadir" or not _monster_hidup(s.node):
			continue
		var m = s.node
		if m.sedang_serang():
			continue
		if not bool(jalur_sah(m.global_position, pos, 1.8).ok):
			continue
		m.k2_menuju(pos, "B01")
		n += 1
	return {"ok": true, "terpicu": n > 0, "penerima": n}


func k2_tiba(m, sumber: String) -> void:
	_catat_peristiwa("k2_tiba", m.id, sumber)
	if sumber.begins_with("C03"):
		c03_fase = "TERPIKAT"
		_k2_catat("C03", "TERPIKAT")
		c03_sisa = K2_C03_TERPIKAT          # delapan detik DIHITUNG SEJAK TIBA
		m.k2_tahan(-1.0)
		_toast("TERPIKAT", "k2")
		_takarir("Benturan di pemukul yang aktif", m.global_position, "k2")
		k2_berubah.emit("C03", "TERPIKAT", c03_sisa)
	elif sumber == "B03":
		b03_jalan = false
		m.k2_tahan(2.0)
	elif sumber == "B01":
		m.k2_tahan(maxf(2.0, b01_hingga - waktu))
	else:
		m.k2_tahan(K2_A03R_TAHAN)


func k2_selesai_tahan(m) -> void:
	m.k2_lepas()


func k2_gagal(m, sebab: String) -> void:
	_catat_peristiwa("k2_gagal", m.id, sebab)
	var sumber: String = m._k2_sumber
	if sumber.begins_with("C03"):
		_gagal_c03(sebab)
	else:
		if sumber == "B03":
			b03_jalan = false
		m.k2_lepas()


func _perbarui_k2(delta: float) -> void:
	if c03_fase == "TERPIKAT":
		var t = penghantam_node()
		if not _monster_hidup(t):
			c03_fase = "SIAP"
			return
		c03_sisa -= delta
		if c03_sisa <= 0.0:
			c03_fase = "PULIH"
			_k2_catat("C03", "PULIH")
			c03_sisa = K2_C03_PULIH
			t.k2_pulih()
			_toast("PULIH", "k2")
			k2_berubah.emit("C03", "PULIH", c03_sisa)
	elif c03_fase == "PULIH":
		c03_sisa -= delta
		if c03_sisa <= 0.0:
			c03_fase = "SIAP"
			_k2_catat("C03", "SIAP")
			c03_sisa = 0.0
			var t2 = penghantam_node()
			if _monster_hidup(t2):
				t2.k2_lepas()
			_toast("SIAP", "k2")
			k2_berubah.emit("C03", "SIAP", 0.0)


func status_k2() -> Dictionary:
	return {"b03_terpakai": jatah_b03_terpakai, "b03_antre": b03_antre, "c03_fase": c03_fase, "c03_sisa": c03_sisa,
		"c03_sisi": c03_sisi, "c03_antre": c03_antre, "b01_hingga": b01_hingga}


# ================================================================== Penghantam dan penjaga C03
func _k2_catat(nama: String, fase: String) -> void:
	k2_log.append({"t": waktu, "nama": nama, "fase": fase})
	if k2_log.size() > 400:
		k2_log = k2_log.slice(200)


func _set_tahap(t: int) -> void:
	if t != penghantam_tahap:
		penghantam_tahap = t
		penghantam_tahap_berubah.emit(t)
		_catat_peristiwa("penghantam_tahap", "C03-03", str(t))


func _mulai_urutan_penghantam() -> void:
	if penghantam_tahap >= 2:
		return
	_set_tahap(2)
	_urutan_ph_t = 0.0
	_takarir("Dua baut jatuh • pintu alat berat melengkung", marker_pos("SP_C03-03") if marker_ada("SP_C03-03") else Vector3.ZERO, "tanda")
	tarik_penjaga_c03()


func tarik_penjaga_c03() -> void:
	for sid in ["C03-01", "C03-02"]:
		if not slots.has(sid):
			continue
		var s: Dictionary = slots[sid]
		if s.status == "belum" or s.status == "menunggu":
			_set_status(sid, "selesai", "penjaga_ditarik_sebelum_hadir")
		elif s.status == "hadir" and _monster_hidup(s.node):
			var m = s.node
			m.batalkan_serangan("penjaga_ditarik")
			_cabut[sid] = true          # cabut hak serang segera
			_set_status(sid, "mundur", "penjaga_ditarik")
			m.mundur(_escape_penjaga(m))


func _escape_penjaga(m) -> Vector3:
	return m.escape_pos


func _periksa_mundur() -> void:
	for sid in slots:
		var s: Dictionary = slots[sid]
		if s.status != "mundur":
			continue
		var m = s.node
		if not _monster_hidup(m):
			if m == null or not is_instance_valid(m):
				_set_status(sid, "selesai", "mundur_tanpa_tubuh")
			continue
		s["mundur_t"] = float(s.get("mundur_t", 0.0)) + 0.25
		var di_tujuan: bool = Vector2(m.global_position.x - m.escape_pos.x, m.global_position.z - m.escape_pos.z).length() < 1.6
		if _cabut.has(sid) and m.state != MonsterScript.S.MUNDUR and m.state != MonsterScript.S.IDLE:
			# penjaga yang ditarik tidak boleh kembali berpatroli/mengejar: ke perlindungan lalu diam
			if di_tujuan:
				m.parkir = true
				m.set_state(MonsterScript.S.IDLE)
			else:
				m.mundur(m.escape_pos)
		if (di_tujuan or float(s.mundur_t) > 10.0) and not terlihat_kamera(m.global_position, float(m.cfg.height)):
			_pensiunkan(sid, "mundur_tertutup_pandangan")
		elif float(s.mundur_t) > 10.0 and float(s.mundur_t) <= 10.25:
			_catat_peristiwa("mundur_gagal_alternatif", sid, "jalur mundur gagal: hak serang dicabut, cari perlindungan lain")
			_cabut[sid] = true
			var alt := _perlindungan_alternatif(m)
			m.escape_pos = alt
			m.mundur(alt)


func _perlindungan_alternatif(m) -> Vector3:
	var terbaik: Vector3 = m.escape_pos
	var skor := -1.0
	var cp := _titik_pulih()
	var kp := kaki_pemain()
	for p in m.patrol_points:
		var sc: float = p.distance_to(kp)
		if not _garis_bebas(kp + Vector3(0, 1.6, 0), p + Vector3(0, 1.0, 0)):
			sc += 30.0
		if sc > skor:
			skor = sc
			terbaik = p
	return terbaik


func mundur_tiba(m) -> void:
	var sid: String = m.id
	if not slots.has(sid):
		return
	var s: Dictionary = slots[sid]
	if s.status != "mundur":
		return
	if not terlihat_kamera(m.global_position, float(m.cfg.height)):
		_pensiunkan(sid, "mundur_tertutup_pandangan")
	else:
		# belum tertutup pandangan: tetap diam dengan hak serang dicabut, diperiksa ulang tiap detik
		_cabut[sid] = true
		m.k2_lepas()
		m.set_state(MonsterScript.S.IDLE)


func _pensiunkan(sid: String, alasan: String) -> void:
	var s: Dictionary = slots[sid]
	var m = s.node
	if m != null and is_instance_valid(m):
		m.nonaktifkan()
		m.queue_free()          # selesai tidak pernah kembali aktif: tubuh dilepas
	if _hak == m:
		lepas_hak(m)
	s.node = null
	_set_status(sid, "selesai", alasan)


func _penjaga_c03_aman() -> bool:
	for sid in ["C03-01", "C03-02"]:
		if not slots.has(sid):
			continue
		var s: Dictionary = slots[sid]
		if s.status == "hadir":
			return false
		if s.status == "mundur":
			# hak serang dicabut dan sudah diberi waktu mundur: dinonaktifkan secara fungsi (tak dapat menyerang)
			var m = s.node
			if not _monster_hidup(m):
				continue
			if float(s.get("mundur_t", 0.0)) > 12.0 and _cabut.has(sid):
				continue
			return false
	return true


func _langkah_penghantam(dt: float) -> void:
	if penghantam_tahap == 2:
		_urutan_ph_t += dt
		var s: Dictionary = slots.get("C03-03", {})
		if s.is_empty():
			return
		if s.status == "belum":
			_set_status("C03-03", "menunggu", "urutan_pintu_berat")
		if _urutan_ph_t > 12.0 and s.status == "menunggu" and not _penjaga_c03_aman():
			# jalur mundur macet terlalu lama: cabut serangan penjaga yang tersisa (dinonaktifkan secara fungsi)
			for sid in ["C03-01", "C03-02"]:
				if slots.has(sid) and slots[sid].status == "hadir" and _monster_hidup(slots[sid].node):
					slots[sid].node.batalkan_serangan("pintu_berat")
					_cabut[sid] = true
	if penghantam_tahap == 3 and c05_pernah_dibuka and not _penutupan_c05:
		var t = penghantam_node()
		if _monster_hidup(t) and marker_ada("SP_C03-03") and t.global_position.distance_to(marker_pos("SP_C03-03")) > 6.0:
			_penutupan_c05 = true
			_tutup_c05()


func _buka_c05() -> void:
	c05_pernah_dibuka = true
	if session != null and session.has_method("set_mesin"):
		session.set_mesin("PINTU_C05", "terbuka")


func _tutup_c05() -> void:
	## tutup akses C05 bila ambang kosong (pintu khusus makhluk)
	if session != null and session.has_method("set_mesin"):
		session.set_mesin("PINTU_C05", "tertutup")


# ================================================================== pemulihan, ekspor, impor
func _posisi_aman_patroli(m) -> Vector3:
	## di luar pandangan titik pulih; terjangkau; jauh dari titik pulih
	var cp := _titik_pulih()
	var cand: Array[Vector3] = []
	for p in m.patrol_points:
		cand.append(p)
	cand.append(m.home)
	var terbaik := Vector3.INF
	var bd := 1e9
	var terjauh: Vector3 = m.home
	var jmax := -1.0
	var map := _peta()
	for c in cand:
		var cc: Vector3 = c
		if map.is_valid() and NavigationServer3D.map_get_iteration_id(map) > 0:
			var sn := NavigationServer3D.map_get_closest_point(map, cc)
			if sn.distance_to(cc) > 1.5:
				continue
		var dcp := cc.distance_to(cp) if cp != Vector3.INF else 99.0
		var terlihat := cp != Vector3.INF and _garis_bebas(cp + Vector3(0, 1.6, 0), cc + Vector3(0, 1.0, 0))
		if dcp > jmax:
			jmax = dcp
			terjauh = cc
		if dcp >= 8.0 and not terlihat and not terlihat_kamera(cc, float(m.cfg.height)):
			var dm := cc.distance_to(m.global_position)
			if dm < bd:
				bd = dm
				terbaik = cc
	return terbaik if terbaik != Vector3.INF else terjauh


func pulih_setelah_mati() -> void:
	## kematian atau muat ulang: hentikan terjangan, kosongkan umpan tertunda dan hak serang, posisi patroli aman
	epoch += 1
	_hak = null
	_kena.clear()
	grace_sisa = 0.0
	b03_antre = false
	b03_jalan = false
	c03_antre = ""
	c03_fase = "SIAP"
	c03_sisa = 0.0
	b01_hingga = -1.0
	var tidak_terlihat_baru := []
	for sid in slots:
		var s: Dictionary = slots[sid]
		var m = s.node
		if m == null or not is_instance_valid(m):
			continue
		if m.state == MonsterScript.S.DEAD or m.state == MonsterScript.S.DORMANT:
			continue
		m.batalkan_serangan("pulih")
		m.k2_lepas()
		m.velocity = Vector3.ZERO
		var pos := _posisi_aman_patroli(m)
		m.pindahkan(pos)
		m.process_mode = Node.PROCESS_MODE_INHERIT
		if s.status == "mundur":
			m.mundur(m.escape_pos)
		else:
			m.set_state(MonsterScript.S.PATROL)
			m._pilih_patroli(false)
		_catat_peristiwa("pulih_posisi_aman", sid, str(pos))
	var t = penghantam_node()
	if _monster_hidup(t):
		t.k2_lepas()
	_catat_peristiwa("pulih", "", "epoch=%d" % epoch)


func pulih_setelah_muat() -> void:
	pulih_setelah_mati()


func ekspor_status() -> Dictionary:
	var sl := {}
	for sid in slots:
		var s: Dictionary = slots[sid]
		var m = s.node
		var hp := -1.0
		var pos: Variant = null
		if m != null and is_instance_valid(m) and m.state != MonsterScript.S.DEAD:
			hp = float(m.hp)
			pos = [m.global_position.x, m.global_position.y, m.global_position.z]
		var rr: Array = []
		for e in (s.riwayat as Array).slice(-12):
			rr.append(e.duplicate())
		sl[sid] = {"status": s.status, "alasan": s.alasan, "pernah_hadir": s.pernah_hadir, "hp": hp, "pos": pos,
			"pernah_di_sektor": s.pernah_di_sektor, "riwayat": rr}
	return {"versi": 1, "mode": mode, "slot": sl, "pemicu": pemicu_tercatat.keys(), "jej": jej_ids.keys(),
		"jatah_b03": jatah_b03_terpakai, "penghantam_tahap": penghantam_tahap, "c05_dibuka": c05_pernah_dibuka,
		"pembuka_terpakai": pembuka_terpakai, "cabut": _cabut.keys()}


func impor_status(d: Dictionary) -> bool:
	## memulihkan status per ID. Tubuh hidup ditempatkan ulang oleh pulih/_coba_spawn tanpa menggandakan.
	if d.is_empty() or int(d.get("versi", 0)) != 1:
		return false
	if int(d.get("mode", mode)) != mode:
		return false
	var ds: Dictionary = d.get("slot", {})
	# singkirkan tubuh yang ada: muat ulang membangun ulang makhluk berdasarkan ID
	for sid in slots:
		var m = slots[sid].node
		if m != null and is_instance_valid(m):
			m.queue_free()
		slots[sid].node = null
	for sid in ds:
		if not slots.has(sid):
			continue
		var e: Dictionary = ds[sid]
		var s: Dictionary = slots[sid]
		var st := str(e.get("status", "belum"))
		s.pernah_hadir = bool(e.get("pernah_hadir", false))
		s.pernah_di_sektor = bool(e.get("pernah_di_sektor", false))
		s.alasan = str(e.get("alasan", ""))
		s.riwayat = e.get("riwayat", [])
		s.hp = float(e.get("hp", -1.0))
		var p: Variant = e.get("pos", null)
		s.pos = Vector3(p[0], p[1], p[2]) if (p is Array and (p as Array).size() == 3) else null
		if st == "hadir" or st == "mundur":
			s.status = "menunggu"      # dibangun ulang bila aman; tetap satu tubuh per ID
			s.muat = true
			s.alasan = "muat_ulang"
		else:
			s.status = st
	pemicu_tercatat.clear()
	for n in d.get("pemicu", []):
		pemicu_tercatat[str(n)] = true
	jej_ids.clear()
	for n in d.get("jej", []):
		jej_ids[str(n)] = true
	jatah_b03_terpakai = bool(d.get("jatah_b03", false))
	penghantam_tahap = int(d.get("penghantam_tahap", 0))
	c05_pernah_dibuka = bool(d.get("c05_dibuka", false))
	_penutupan_c05 = c05_pernah_dibuka and penghantam_tahap >= 3
	pembuka_terpakai = bool(d.get("pembuka_terpakai", false))
	_cabut.clear()
	for n in d.get("cabut", []):
		_cabut[str(n)] = true
	if penghantam_tahap >= 2:
		_urutan_ph_t = 99.0          # peringatan baut sudah dilihat sebelum simpan
		for sid in ["C03-01", "C03-02"]:
			if slots.has(sid) and slots[sid].status in ["belum", "menunggu", "hadir", "mundur"]:
				slots[sid].status = "selesai"
				slots[sid].alasan = "penjaga_tidak_dibangun_ulang"
				slots[sid].muat = false
	epoch += 1
	_hak = null
	_kena.clear()
	b03_antre = false
	b03_jalan = false
	c03_antre = ""
	c03_fase = "SIAP"
	c03_sisa = 0.0
	b01_hingga = -1.0
	grace_sisa = 0.0
	return true


# ================================================================== penyajian (takarir, toast, bunyi, tanda)
func _kirim_sesi(nama: String, args: Array) -> void:
	if session == null:
		return
	if session.has_method(nama):
		session.callv(nama, args)
	elif session.has_signal(nama):
		session.callv("emit_signal", [nama] + args)


func _toast(teks: String, jenis: String) -> void:
	_kirim_sesi("toast", [teks, jenis])
	tanda_log.append({"t": waktu, "id": "", "jenis": "toast", "teks": teks, "atk": ""})


func _takarir(teks: String, sumber: Vector3, jenis: String) -> void:
	_kirim_sesi("takarir", [teks, sumber, jenis])


func _catat_sesi(aksi: String, rinci: Dictionary) -> void:
	if session != null and session.has_method("catat"):
		session.catat(aksi, rinci)


func pesan(teks: String, sumber: Vector3, jenis: String) -> void:
	_takarir(teks, sumber, jenis)
	_kirim_sesi("toast", [teks, jenis])
	tanda_log.append({"t": waktu, "id": "", "jenis": jenis, "teks": teks, "atk": ""})


func percik(pos: Vector3) -> void:
	sfx("benda", pos, -2.0, 30.0)


func sfx(nama: String, pos: Vector3, vol := 0.0, maks := 40.0) -> void:
	sfx_log.append({"t": waktu, "nama": nama, "pos": pos})
	if sfx_log.size() > 600:
		sfx_log = sfx_log.slice(300)
	var s := get_node_or_null("/root/Sfx")
	if s != null and s.has_method("play_at"):
		s.play_at(nama, pos, vol, maks)


const TEKS_TANDA := {
	"perayap": {"menoleh": "Gesekan rendah di lantai", "ancang": "Bahu turun • cakar menekan lantai",
		"ancang_melee": "Cakar terangkat", "tersangkut": "Cakar tersangkut sesaat", "mengejar": "Gesekan mendekat"},
	"pendengar": {"menoleh": "Kepala miring ke arah bunyi", "ancang_melee": "Tangan meraba ke arah Anda",
		"mengejar": "Kepala berputar mengikuti bunyi"},
	"penyelam": {"menoleh": "Air tersibak di jalur tangki", "ancang": "Air tersibak di jalur tangki",
		"ancang_melee": "Rahang terbuka", "mengejar": "Riak lurus di lantai basah"},
	"penghantam": {"menoleh": "Dentum berat mendekat", "ancang": "Serbuk jatuh • lengan menapak",
		"ancang_melee": "Lengan terangkat", "benturan": "Benturan keras", "mengejar": "Langkah berat mendekat"},
}
const SFX_TANDA := {"perayap": "perayap_lihat", "pendengar": "pendengar_lihat", "penyelam": "penyelam_lihat", "penghantam": "penghantam_lihat"}
const SFX_ANCANG := {"perayap": "perayap_serang", "pendengar": "pendengar_serang", "penyelam": "penyelam_serang", "penghantam": "penghantam_serang"}


func tanda(m, jenis: String, pos: Vector3, atk := "") -> void:
	## setiap bahaya memiliki tanda: visual (animasi/marka di makhluk) + bunyi + takarir dari peristiwa yang sama
	var teks := ""
	var tabel: Dictionary = TEKS_TANDA.get(m.kind, {})
	if tabel.has(jenis):
		teks = str(tabel[jenis])
	var sfxnama: String = str(SFX_TANDA.get(m.kind, "geram"))
	if jenis == "ancang" or jenis == "ancang_melee":
		sfxnama = str(SFX_ANCANG.get(m.kind, sfxnama))
	elif jenis == "terjang":
		sfxnama = str(m.kind) + "_serang"
	tanda_log.append({"t": waktu, "id": m.id, "jenis": jenis, "teks": teks, "atk": atk, "windup": 0.0})
	if tanda_log.size() > 1500:
		tanda_log = tanda_log.slice(700)
	if jenis != "mengamati":
		sfx(sfxnama, pos + Vector3(0, 1.0, 0), -2.0, 35.0)
	if teks != "":
		_takarir(teks, pos, "bahaya" if jenis.begins_with("ancang") or jenis == "terjang" else "tanda")
