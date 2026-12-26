class_name NV2Session
extends Node
## Pengelola sesi V2: satu-satunya pemilik status perjalanan NEREVOID V2.2 "Dua Ketukan".
## Pemain, benda, antarmuka dan makhluk hanya MENGIRIM PERMINTAAN (minta_interaksi, terima_kerusakan, ...).
## Tiap aksi sah = SATU transaksi: validasi -> ubah semua fakta terkait -> revisi +1 -> simpan -> terbitkan sinyal.
## Logika murni (tanpa dunia 3D). Teks kondisi di JSON tidak pernah dijalankan; seluruh aturan ada di sini.
## Rujukan: NV2 08 (tujuan), 10 (cedera/mode), 12 (progres), 16 (34 interaksi), 17 (transaksi/pemulihan).

const _D = preload("res://scripts/nv2/data_nv2.gd")
const _SV = preload("res://scripts/nv2/simpan_nv2.gd")

# ---- sinyal (KONTRAK §5) ----
signal tujuan_berubah(t: Dictionary)
signal jurnal_bertambah(id: String)
signal toast(teks: String, jenis: String)
signal takarir(teks: String, sumber: Vector3, jenis: String)
signal cp_tersimpan(cp: String)
signal kondisi_berubah(k: int)
signal barang_berubah(nama: String, lokasi: String)
signal mesin_berubah(id: String, keadaan: String)
signal hp_berubah(hp: float)
signal mati()
signal akhir(id: String)
signal simpan_gagal(pesan: String)
signal simpan_pulih()                     # simpan berhasil lagi sesudah gagal (HUD menyembunyikan pesan "belum tersimpan")
# ---- sinyal tambahan (tidak mengubah kontrak) ----
signal dialog_berubah(jenis: String, token: int)
signal k2_c03_berubah(tahap: String, sisi: String, sisa: float)
signal slot_berubah(id: String, status: String)
signal dimuat(info: Dictionary)

const URUTAN_CP: Array[String] = ["CP0", "CP1", "CP2", "CP3", "CP4", "CP5", "CP5B", "CP6", "CP7", "CP8"]
const AWAL_PELURU := 8
const PERBAN_MAKS := 2
const HP_AWAL := 100.0
const CEDERA_PERSEN := {"Perayap": 0.20, "Pendengar": 0.25, "Penyelam": 0.30, "Penghantam": 0.40}
const PERBAN_PULIH := 0.40
const PULIH_MATI_MIN := 0.60
const T_LINDUNG_BIASA := 1.5
const T_LINDUNG_PEMBUKA := 2.0
const T_K2_B01 := 6.0
const T_TERPIKAT := 8.0
const T_PULIH := 2.0
const T_KURAS := 12.0
const T_SURUT := 10.0
const T_REL := 3.0
const T_MENUJU_DEFAULT := 4.0
const T_PETUNJUK := 90.0

## Aksi sah per titik semantik. Elemen pertama = aksi bawaan (aksi kosong). Titik di luar 34 T-ID
## adalah pemicu/kendali pendukung yang dibutuhkan aturan NV2 (surat, sekat, pemukul, ambang, perban).
const AKSI := {
	"A02_POS": ["masuk"], "A02_BALAS": ["balas", "lewat"], "A02_SURAT": ["baca"],
	"A03_PILAR": ["dekati", "a03a", "a03r", "ambang", "hindari", "tertabrak"], "A03_UJI": ["tes"],
	"A03_SEKAT": ["tutup", "buka"], "A03_SEKAT_JAUH": ["tutup", "buka"], "A03_KEMBALI": ["kembali"],
	"A04_KONTROL": ["tampilkan_kendaraan", "tandai_bengkel", "tutup"], "A04_SEKAT": ["tutup", "buka"], "A04_PERBAN": ["ambil"],
	"A05A_AMBANG": ["masuk", "ceruk"],
	"AB_BAWAH": ["turun"],
	"B01_MODUL": ["ambil"], "B01_RODA": ["ambil"], "B01_LABEL": ["periksa", "baca_balik"], "B01_SAKELAR": ["uji"],
	"B02_SOKET": ["pasang"],
	"B02_PANEL": ["pintu", "k2", "lampu", "tukar_k2", "tukar_lampu", "lepas_k2", "lepas_lampu", "reset", "alirkan"],
	"B03_GALERI": ["masuk"], "B03_PULAU": ["lewat"], "B03_SEKAT": ["putar", "putar_a", "putar_b"],
	"B03_MOTOR": ["salin", "baca_ulang"], "B03_TANGKI": ["salin", "buka"], "B03_KACA": ["salin"],
	"B03_TRANSDUSER": ["alihkan"],
	"B04_AMBANG": ["masuk"], "B04_KARTU": ["pindai"],
	"B04_JAM": ["pakai_stasiun", "pertahankan_cetak", "tunjukkan_j06", "tunjukkan_j07", "tunjukkan_j08"],
	"B04_SEBAB": ["pompa", "k2", "terpandu"], "B04_EKSPOR": ["salin", "tinjau"], "B04_KOPER": ["ambil"],
	"B05_AMBANG": ["masuk"], "B05_AKTUATOR": ["ambil"], "B05_SURAT": ["baca"], "B05_PERBAN": ["ambil"],
	"BC_BORDES": ["tiba"],
	"C01_CATWALK": ["turun"], "C01_POROS": ["pasang_roda"], "C01_ALIRAN": ["ke_bak", "ke_lorong", "uji"],
	"C01_MOTOR": ["nyalakan"], "C01_GARIS": ["amati", "sensor"],
	"C01_LEPAS": ["bypass", "siku1", "siku2", "contoh", "tuas", "uap_kena"],
	"C02_SEGEL": ["periksa", "sensor"], "C02_KAMERA": ["lihat"],
	"C03_AMBANG": ["masuk", "ceruk_barat"], "C03_AKTUATOR": ["pasang"], "C03_REL": ["tarik", "coba_lagi"],
	"C03_KAIT": ["tarik"], "C03_PEMUKUL": ["utara", "selatan"], "C03_PALKA": ["masuk"],
	"C04_RAK": ["kembali_peti", "tinjau_darurat"], "C04_KELUAR": ["keluar"], "C04_AMBANG": ["masuk"],
	"C04_KUNCI": ["kunci", "tinjau_darurat"], "C04_LUNCUR": ["luncurkan", "konfirmasi", "batal"],
	"C04_DARURAT": ["batal", "luncurkan_tanpa_pengikat"],
}

# ---- properti publik (KONTRAK §5) ----
var mode: int = 1
var kondisi: int = 0
var hp: float = HP_AWAL
var hp_max: float = HP_AWAL
var peluru: int = AWAL_PELURU
var perban: int = 0
var cp: String = "CP0"
var revisi: int = 0
var tujuan_id: String = ""

# ---- pengaturan runtime ----
var slot_aktif: int = 0
var sesi_id: int = 0
var trip_id: String = ""
var S: Dictionary = {}                    # seluruh fakta progres (disimpan)
var dijeda: bool = false                  # dunia dibekukan (jurnal, peta, konfirmasi): tick diabaikan
var tick_manual: bool = false             # true: pemanggil memanggil tick() sendiri (uji)
var otomatis_mesin: bool = true           # kuras/surut/C02 berjalan dari tick; false: dunia memberi ctx.dunia
var auto_cp: bool = true                  # false: CP menunggu konfirmasi_aman() dari dunia
var autosimpan: bool = true
var ambang_bebas: bool = true             # dunia: ambang C02 kosong (tidak tertutup tubuh/objek)
var rel_terhalang: bool = false           # dunia: zona sapuan rel terisi
var penyelam_menerjang: bool = false
var penghantam_menerjang: bool = false
var jarak_hint: Dictionary = {}           # {"B03_MOTOR": jarak, ...} untuk JEJAK (opsional)
var k2_menuju_detik: float = T_MENUJU_DEFAULT
var k2_otomatis_tiba: bool = true
var opsi_tanpa_senjata: bool = false
var opsi_tanpa_suara: bool = false
var sim_putus: String = ""                # uji: "tmp"|"validasi"|"ganti" (sekali pakai)
var sim_putus_laporan: String = ""        # uji: "laporan"
var terakhir_simpan: Dictionary = {"ok": true}
var terakhir_simpan_ok: bool = true
var log_aksi: Array = []
var pelanggaran: Array = []               # uji: aksi ditolak yang ternyata mengubah status
var laporan_tertunda: Dictionary = {}     # laporan akhir yang menunggu dibuka setelah muat

# ---- sementara (tidak disimpan) ----
## Pemilik tunggal waktu K-2 dan jatah B03 = pengelola ancaman (NV2Threat, duck-typed: status_k2, umpan_b03, ekspor_status).
## Bila terpasang: sesi hanya membaca hasilnya (cermin siklus C03, jatah B03 dari balasan umpan_b03) dan menyimpan status ancaman
## di dalam berkas simpanannya sendiri (satu transaksi). Tanpa pemilik (uji logika murni) perilaku lama berlaku.
var pemilik_ancaman: Object = null
var kampanye: K3Kampanye = null           # kampanye penuh V3; null = rute singkat V2 (perilaku lama)
var ancaman_tersimpan: Dictionary = {}    # status ancaman terakhir yang dimuat/ditulis bersama simpanan
var penyedia_penanda: Callable = Callable()   # dunia: (tujuan_id: String) -> Vector3 (titik pintu/tangga menuju sasaran) atau Vector3.INF
var _antre: Array = []
var _cache_pesan: Dictionary = {}
var _dialog: String = ""
var _dialog_token: int = 0
var _lindung: float = 0.0
var _hak: String = ""
var _serang_tercatat: Dictionary = {}
var _antri: Dictionary = {}
var _k2: Dictionary = {"tahap": "SIAP", "sisi": "", "sisa": 0.0, "menuju": 0.0}
var _k2b01: float = 0.0
var _t_kuras: float = 0.0
var _t_surut: float = 0.0
var _rel_timer: float = 0.0
var _idle: float = 0.0
var _petunjuk_tampil: bool = false
var _gagal_ct: Dictionary = {}
var _bantuan_tingkat: int = 0
var _tujuan_kunci: String = ""
var _mati_flag: bool = false
var _mati_id: int = 0
var _pulih_selesai: int = 0
var _mengejar: Dictionary = {}
var _dirty: bool = false


func _ready() -> void:
	add_to_group("nv2_session")
	if S.is_empty():
		S = _s_baru()
	set_process(not tick_manual)


func _process(delta: float) -> void:
	tick(delta)


# =====================================================================================
#  Status dasar
# =====================================================================================

func _s_baru() -> Dictionary:
	return {
		"pos": false, "ketukan": "", "insiden": false, "cedera_pembuka": false, "simpang_ditinggalkan": false,
		"ditandai": false, "ab": false, "lorong": false, "ceruk": false, "gudang": false,
		"barang": {"modul": "B01_rak", "roda": "B01_rak", "kartu": "B03_klip", "koper": "B04_dudukan", "aktuator": "B05_dudukan"},
		"daya": {"pintu": false, "k2": false, "lampu": false},
		"daya_dialirkan": false, "daya_bantuan": "", "daya_terkunci": false, "jatah_b03": false,
		"j04_balas": false, "galeri": false, "lab_dilalui": false, "sekat_lab": "A", "tangki_terbuka": false,
		"bukti": {"J06": false, "J07": false, "J08": false},
		"kartu_verif": false, "jam": "cetak", "rekon": false, "rekon_salah": 0, "rekon_terpandu": false,
		"ekspor": false, "jejak_dipilih": "", "b04_masuk": false,
		"bc": false, "catwalk": false,
		"arah": "lorong", "tahap_pompa": "poros_kosong", "air": 3, "tekanan": 0,
		"pelepas": "", "siku": [0, 0], "bypass_gagal": 0,
		"segel_c02": "tertutup", "kamera": false, "c03_masuk": false, "c05_dibuka": false, "c05_fisik": "", "penghantam_tahap": "sel",
		"rel": "awal", "palka": "tertutup", "kait": "macet", "rak": "terbuka",
		"di_kabin": false, "kabin_pernah": false, "niat_kembali": false,
		"sekat_a03a": "terbuka", "sekat_kontrol": "terbuka",
		"jurnal": [], "dibaca": [], "slot": {}, "diambil": [],
		"cp_tertunda": "", "akhir": "", "akhir_tambahan": "", "percobaan": 1,
	}


func _ke_dict() -> Dictionary:
	var d: Dictionary = {
		"format": 1, "konten": "2.2", "trip_id": trip_id, "mode": mode, "kondisi": kondisi,
		"hp": hp, "hp_max": hp_max, "peluru": peluru, "perban": perban, "cp": cp, "revisi": revisi,
		"slot_simpan": slot_aktif, "S": S.duplicate(true),
	}
	# status ancaman ikut transaksi yang sama (tidak ada berkas pendamping yang bisa tidak sinkron)
	if pemilik_ancaman != null and is_instance_valid(pemilik_ancaman) and pemilik_ancaman.has_method("ekspor_status"):
		ancaman_tersimpan = _json_aman(pemilik_ancaman.call("ekspor_status"))
	if not ancaman_tersimpan.is_empty():
		d["ancaman"] = ancaman_tersimpan.duplicate(true)
	return d


## Salinan yang lolos putaran JSON (vektor, node, dsb. menjadi teks) sehingga checksum dan muat tidak berubah isi.
func _json_aman(v: Variant) -> Dictionary:
	var t: String = JSON.stringify(v)
	var r: Variant = JSON.parse_string(t)
	return r if r is Dictionary else {}


func _dari_dict(d: Dictionary) -> void:
	ancaman_tersimpan = (d["ancaman"] as Dictionary).duplicate(true) if d.get("ancaman", null) is Dictionary else {}
	trip_id = str(d.get("trip_id", ""))
	mode = int(d.get("mode", 1))
	kondisi = int(d.get("kondisi", 0))
	hp = float(d.get("hp", HP_AWAL))
	hp_max = float(d.get("hp_max", HP_AWAL))
	peluru = int(d.get("peluru", 0))
	perban = int(d.get("perban", 0))
	cp = str(d.get("cp", "CP0"))
	revisi = int(d.get("revisi", 0))
	var nb: Dictionary = _s_baru()
	var sd: Dictionary = (d.get("S", {}) as Dictionary).duplicate(true)
	for k in sd.keys():
		nb[k] = sd[k]
	for k in ["air", "tekanan", "bypass_gagal", "rekon_salah", "percobaan"]:
		nb[k] = int(nb[k])
	var sk: Array = nb["siku"]
	nb["siku"] = [int(sk[0]), int(sk[1])]
	S = nb


func _normalisasi_muat(kabin_dari_cp: bool = true) -> void:
	_antre.clear()
	_cache_pesan.clear()
	_dialog = ""
	_dialog_token = 0
	_lindung = 0.0
	_hak = ""
	_serang_tercatat.clear()
	_antri = {}
	_k2 = {"tahap": "SIAP", "sisi": "", "sisa": 0.0, "menuju": 0.0}
	_k2b01 = 0.0
	_rel_timer = 0.0
	_t_surut = 0.0
	_t_kuras = 0.0 if int(S["air"]) >= 3 else T_KURAS * 0.5
	penyelam_menerjang = false
	penghantam_menerjang = false
	_mengejar.clear()
	_idle = 0.0
	_petunjuk_tampil = false
	_gagal_ct.clear()
	_bantuan_tingkat = 0
	_tujuan_kunci = ""
	_mati_flag = false
	S["niat_kembali"] = false
	S["cp_tertunda"] = ""
	if kabin_dari_cp:
		S["di_kabin"] = (cp == "CP8")
	sesi_id = (randi() & 0x7fffffff) + 1


func _baru_trip_id() -> String:
	return "%d-%d" % [int(Time.get_unix_time_from_system()), randi() % 1000000]


# =====================================================================================
#  Permainan baru / muat / simpan
# =====================================================================================

func baru(mode_: int, slot: int = 0, penuh: bool = false) -> bool:
	_batal_tertunda()
	kampanye = null
	ancaman_tersimpan = {}
	mode = clampi(mode_, 0, 2)
	slot_aktif = slot
	trip_id = _baru_trip_id()
	S = _s_baru()
	kondisi = 0
	hp_max = HP_AWAL
	hp = HP_AWAL
	peluru = AWAL_PELURU
	perban = 0
	cp = "CP0"
	revisi = 0
	laporan_tertunda = {}
	log_aksi.clear()
	pelanggaran.clear()
	_mati_id = 0
	_pulih_selesai = 0
	_normalisasi_muat()
	S["di_kabin"] = false
	if penuh:
		kampanye = K3Kampanye.new()
		kampanye.pasang(self)
	_tambah_jurnal("J01")
	_ev("cp_tersimpan", ["CP0"])
	_segarkan_tujuan(true)
	_SV.uji_penyimpanan()
	_simpan_internal(true)
	_lepas_ev()
	catat("baru", {"mode": mode, "slot": slot})
	return true


## Simpanan kampanye memuat blok S.k3; objek lama dipertahankan supaya sambungan sinyalnya tidak putus.
func _pasang_kampanye() -> void:
	if not (S.get("k3") is Dictionary):
		kampanye = null
	elif kampanye == null:
		kampanye = K3Kampanye.new()
		kampanye.pasang(self)
	else:
		kampanye.hubungkan()


func slot_terpakai(slot: int) -> bool:
	return not _SV.pilih_terbaik(slot)["terbaik"].is_empty()


## Muat simpanan. Hasil: {ok, pesan, cadangan, laporan, pilihan, slot_lain}.
func muat(slot: int = 0) -> Dictionary:
	var pil: Dictionary = _SV.pilih_terbaik(slot)
	var terbaik: Dictionary = pil["terbaik"]
	if terbaik.is_empty():
		if pil["ada_berkas"]:
			var r1: Dictionary = {
				"ok": false, "rusak": true,
				"pesan": "Kedua generasi simpanan rusak. Berkas dipertahankan, tidak dihapus. Pilih slot lain atau mulai permainan baru di slot lain.",
				"slot_lain": _SV.slot_valid(8, slot), "pilihan": ["pilih_slot_lain", "permainan_baru"],
			}
			catat("muat_gagal", {"slot": slot, "sebab": "kedua generasi rusak"})
			return r1
		return {"ok": false, "rusak": false, "pesan": "Belum ada simpanan di slot ini.", "slot_lain": _SV.slot_valid(8, slot), "pilihan": ["permainan_baru"]}
	var cadangan: bool = false
	var galat_gen: Array = []
	for r in pil["generasi"]:
		if r["ada"] and not r["ok"]:
			cadangan = true
			galat_gen.append(r["galat"])
	_batal_tertunda()
	_dari_dict(terbaik["data"])
	slot_aktif = slot
	_normalisasi_muat()
	_pasang_kampanye()
	laporan_tertunda = {}
	var pesan: String = "Simpanan dimuat."
	var pilihan: Array = []
	var lap: Dictionary = _SV.baca_berkas_laporan(_SV.path_laporan(slot))
	var ada_laporan: bool = false
	if lap["ok"] and str(lap["data"].get("trip_id", "")) == trip_id and int(lap["data"].get("percobaan", 1)) == int(S["percobaan"]):
		laporan_tertunda = lap["data"]
		S["akhir"] = str(lap["data"]["akhir"])
		ada_laporan = true
		pesan = "Laporan akhir ditemukan. Lihat laporan, muat sebelum berangkat, atau mulai permainan baru."
		pilihan = ["lihat_laporan", "muat_sebelum_berangkat", "permainan_baru"]
	if cadangan:
		pesan = "Simpanan terbaru rusak. Cadangan dimuat; sebagian progres terakhir mungkin hilang."
	_segarkan_tujuan(true)
	var info: Dictionary = {"ok": true, "pesan": pesan, "cadangan": cadangan, "laporan": ada_laporan, "pilihan": pilihan, "slot_lain": [], "revisi": revisi, "cp": cp, "galat_generasi": galat_gen}
	catat("muat", {"slot": slot, "cadangan": cadangan, "revisi": revisi, "cp": cp})
	dimuat.emit(info)
	_lepas_ev()
	if cadangan:
		toast.emit(pesan, "peringatan")
	return info


## Setelah laporan akhir: buka kembali CP8 dengan sengaja. Percobaan baru, laporan lama diarsipkan.
func muat_sebelum_berangkat() -> Dictionary:
	if laporan_tertunda.is_empty():
		return {"ok": false, "pesan": "Tidak ada laporan akhir yang menunggu."}
	_SV.arsipkan_laporan(slot_aktif, int(S["percobaan"]))
	S["percobaan"] = int(S["percobaan"]) + 1
	S["akhir"] = ""
	S["akhir_tambahan"] = ""
	laporan_tertunda = {}
	revisi += 1
	_segarkan_tujuan(true)
	_simpan_internal(true)
	_lepas_ev()
	catat("muat_sebelum_berangkat", {"percobaan": S["percobaan"]})
	return {"ok": true, "pesan": "Kembali ke kabin sebelum berangkat.", "percobaan": S["percobaan"]}


func laporan_akhir() -> Dictionary:
	return laporan_tertunda


## Simpan publik. cp_baru memperbarui titik aman (tidak pernah turun, kecuali pembaruan CP8).
func simpan(cp_baru: String = "") -> bool:
	if cp_baru != "":
		if not (cp_baru in URUTAN_CP):
			return false
		_set_cp(cp_baru)
		_lepas_ev()
	return _simpan_internal(true)


func _simpan_internal(langsung: bool = false) -> bool:
	if S.get("akhir", "") != "" or not autosimpan:
		return true
	var putus: String = sim_putus
	sim_putus = ""
	var r: Dictionary = _SV.tulis(slot_aktif, _ke_dict(), putus)
	var sebelumnya_ok: bool = terakhir_simpan_ok
	terakhir_simpan = r
	terakhir_simpan_ok = bool(r["ok"])
	if bool(r["ok"]) and not sebelumnya_ok:
		simpan_pulih.emit()
	if not r["ok"]:
		catat("simpan_gagal", {"sebab": str(r.get("sebab", ""))})
		if langsung:
			simpan_gagal.emit(str(r["pesan"]))
		else:
			_ev("simpan_gagal", [str(r["pesan"])])
	return bool(r["ok"])


func konfirmasi_aman(cp_baru: String = "") -> bool:
	var c: String = cp_baru if cp_baru != "" else str(S["cp_tertunda"])
	if c == "" or not (c in URUTAN_CP):
		return false
	_set_cp(c)
	revisi += 1
	_simpan_internal(true)
	_lepas_ev()
	return true


func _cp_minta(c: String) -> void:
	_dirty = true
	if auto_cp:
		_set_cp(c)
	else:
		S["cp_tertunda"] = c


func _set_cp(c: String) -> void:
	var ic: int = URUTAN_CP.find(c)
	var ik: int = URUTAN_CP.find(cp)
	S["cp_tertunda"] = ""
	if ic < 0:
		return
	if c == "CP8" or ic > ik:
		cp = c
		_dirty = true
		_ev("cp_tersimpan", [c])


# =====================================================================================
#  Peristiwa, log
# =====================================================================================

func _ev(nama: String, args: Array = []) -> void:
	_antre.append([nama, args])


func _lepas_ev() -> void:
	var q: Array = _antre
	_antre = []
	for e in q:
		var nama: String = e[0]
		var a: Array = e[1]
		callv("emit_signal", [nama] + a)


func catat(aksi: String, rinci: Dictionary = {}) -> void:
	log_aksi.append({"rev": revisi, "trip": trip_id, "aksi": aksi, "rinci": rinci.duplicate(true), "cp": cp, "tujuan": tujuan_id, "kondisi": kondisi})
	if log_aksi.size() > 4000:
		log_aksi = log_aksi.slice(2000)


# =====================================================================================
#  Pertanyaan status
# =====================================================================================

func sudah_punya(barang: String) -> bool:
	var b: Dictionary = S["barang"]
	if not b.has(barang):
		return false
	return str(b[barang]) in ["dibawa", "B02_soket", "C01_poros", "C03_soket", "C04_rak"]


func lokasi_barang(nama: String) -> String:
	return str((S["barang"] as Dictionary).get(nama, ""))


func keadaan_mesin(id: String) -> String:
	return str(daftar_mesin().get(id, ""))


func daftar_mesin() -> Dictionary:
	var b: Dictionary = S["barang"]
	var roda_s: String = "kosong"
	if str(b["roda"]) == "C01_poros":
		roda_s = str(S["arah"])
	return {
		"SEKAT_A03A": str(S["sekat_a03a"]),
		"SEKAT_KONTROL": str(S["sekat_kontrol"]),
		"PINTU_A04_TIMUR": "terbuka" if bool(S["ditandai"]) else "terkunci",
		"PINTU_LAB": "terbuka" if bool(S["daya_dialirkan"]) else "terkunci",
		"SEKAT_LAB": str(S["sekat_lab"]),
		"PINTU_B04": "terbuka" if bool(S["daya_dialirkan"]) else "terkunci",
		"PINTU_GUDANG": "terbuka" if str(b["koper"]) != "B04_dudukan" else "terkunci",
		"PINTU_BC": "terbuka" if str(b["aktuator"]) != "B05_dudukan" else "terkunci",
		"RODA_C01": roda_s,
		"POMPA_C01": str(S["tahap_pompa"]),
		"AIR_C01": str(int(S["air"])),
		"UAP_C01": "on" if str(S["tahap_pompa"]) == "garis_putih" else "off",
		"SEGEL_C02": str(S["segel_c02"]),
		"REL_C03": str(S["rel"]),
		"KAIT_PETI2": str(S["kait"]),
		"PALKA_C04": str(S["palka"]),
		"RAK_KABIN": str(S["rak"]),
		"PINTU_C05": _keadaan_c05(),
		"K2": _keadaan_k2(),
		"TEKANAN_C01": _keadaan_tekanan(),
	}


## PINTU_C05 (khusus makhluk): tertutup -> melengkung (pemain memasuki ceruk barat) -> terbuka (Penghantam lewat) -> tertutup lagi.
func _keadaan_c05() -> String:
	var f: String = str(S.get("c05_fisik", ""))
	if f != "":
		return f
	return "melengkung" if bool(S["c05_dibuka"]) else "tertutup"


## Mesin K2 untuk UI: tahap saja (detik dikirim lewat mesin_berubah oleh penghubung).
func _keadaan_k2() -> String:
	if not _antri.is_empty() or (pemilik_ancaman != null and pemilik_ancaman.get("b03_antre") == true):
		return "menunggu"
	return str(_k2["tahap"]).to_lower()


func _keadaan_tekanan() -> String:
	match str(S["tahap_pompa"]):
		"garis_putih": return "tertahan"
		"tekanan_lepas", "kering": return "nol" if int(S["tekanan"]) == 0 else "lepas"
	return ""


func _t_set(kunci: String, nilai: Variant) -> Dictionary:
	S[kunci] = nilai
	return _ok("", true)


## Laporan fisik dari dunia (animasi selesai, sekat berputar). Hanya menerima yang selaras aturan.
func set_mesin(id: String, keadaan: String) -> bool:
	match id:
		"SEKAT_A03A", "SEKAT_KONTROL":
			if not (keadaan in ["terbuka", "tertutup"]):
				return false
			var kunci: String = "sekat_a03a" if id == "SEKAT_A03A" else "sekat_kontrol"
			if str(S[kunci]) == keadaan:
				return true
			return bool(_internal("set_mesin", _t_set.bind(kunci, keadaan)).get("ok", false))
		"SEKAT_LAB":
			if not (keadaan in ["A", "B"]):
				return false
			if str(S["sekat_lab"]) == keadaan:
				return true
			return bool(_internal("set_mesin", _t_set.bind("sekat_lab", keadaan)).get("ok", false))
		"AIR_C01":
			var v: int = int(keadaan)
			if v == int(S["air"]):
				return true
			var t: String = str(S["tahap_pompa"])
			if t == "menguras" and v == 2 and int(S["air"]) == 3:
				return bool(_internal("air_turun", _t_set.bind("air", 2)).get("ok", false))
			if t == "tekanan_lepas" and v == 0 and int(S["air"]) == 1:
				var h: Dictionary = _internal("air_rendah", _t_set.bind("air", 0))
				_coba_buka_c02()
				return bool(h.get("ok", false))
			return false
		"PINTU_C05":
			# penghantam membuka/menutup pintu alat berat (hanya makhluk; pemain tak dapat melewatinya)
			if not (keadaan in ["tertutup", "terbuka", "melengkung"]):
				return false
			if str(S.get("c05_fisik", "")) == keadaan:
				return true
			return bool(_internal("set_mesin", _t_set.bind("c05_fisik", keadaan)).get("ok", false))
		_:
			catat("set_mesin_ditolak", {"id": id, "keadaan": keadaan})
			return false


# =====================================================================================
#  Jurnal
# =====================================================================================

func _tambah_jurnal(id: String, baca: bool = false) -> bool:
	var jr: Array = S["jurnal"]
	if id in jr:
		if baca:
			_tandai_dibaca(id)
		return false
	jr.append(id)
	_dirty = true
	if id == "J04":
		S["j04_balas"] = (str(S["ketukan"]) == "balas")
	if baca:
		_tandai_dibaca(id)
	_ev("jurnal_bertambah", [id])
	var e: Dictionary = NV2Data.jurnal_by_id(id)
	_ev("toast", ["Catatan baru • %s" % str(e.get("judul", id)), "jurnal"])
	return true


func _tandai_dibaca(id: String) -> void:
	var d: Array = S["dibaca"]
	if not (id in d) and id in (S["jurnal"] as Array):
		d.append(id)


## Entri yang sudah terbuka (urutan penemuan). Rekaman yang belum ditemukan tidak muncul.
func jurnal() -> Array:
	var hasil: Array = []
	for id in S["jurnal"]:
		var e: Dictionary = NV2Data.jurnal_by_id(str(id))
		if e.is_empty():
			continue
		var teks: String = str(e["teks"])
		if id == "J04" and bool(S["j04_balas"]):
			teks = "Tadi aku mengetuk balik. " + teks
		hasil.append({
			"id": id, "jenis": e["jenis"], "judul": e["judul"], "lokasi": e["lokasi"], "sumber": e["sumber"],
			"ringkas": e["ringkas"], "teks": teks, "dibaca": (id in (S["dibaca"] as Array)),
		})
	return hasil


func jurnal_dibaca(id: String) -> bool:
	if not (id in (S["jurnal"] as Array)) or id in (S["dibaca"] as Array):
		return false
	_tandai_dibaca(id)
	revisi += 1
	_simpan_internal(true)
	return true


func surat_lengkap() -> bool:
	for p in ["P01", "P02", "P03"]:
		if not (p in (S["dibaca"] as Array)):
			return false
	return true


func jejak_jumlah() -> int:
	var n: int = 0
	for k in ["J06", "J07", "J08"]:
		if bool((S["bukti"] as Dictionary)[k]):
			n += 1
	return n


## Daftar slot bukti yang belum ada (tanpa judul) untuk pemutar B04: {slot, titik, tujuan}.
func jejak_hilang() -> Array:
	var h: Array = []
	var peta: Array = [["J06", "motor", "B03_MOTOR", "T10"], ["J07", "tangki", "B03_TANGKI", "T11"], ["J08", "kaca", "B03_KACA", "T12"]]
	for p in peta:
		if not bool((S["bukti"] as Dictionary)[p[0]]):
			h.append({"slot": p[1], "titik": p[2], "tujuan": p[3]})
	return h


# =====================================================================================
#  Tujuan dan bantuan (NV2 08, 12)
# =====================================================================================

func tujuan() -> Dictionary:
	return _bangun_tujuan(_hitung_tujuan())


func _hitung_tujuan() -> String:
	if str(S["akhir"]) != "":
		return ""
	if _dialog == "darurat":
		return "T34"
	var b: Dictionary = S["barang"]
	if str(S["rel"]) == "maju":
		if bool(S["di_kabin"]):
			if str(S["kait"]) == "macet":
				return "T30"
			if str(S["rak"]) != "terkunci":
				return "T32"
			return "T33"
		if bool(S["niat_kembali"]) and str(S["kait"]) == "macet":
			return "T31"
		return "T29"
	if str(b["aktuator"]) == "C03_soket":
		return "T28"
	if kondisi >= 4:
		if not bool(S["kamera"]):
			return "T26"
		return "T27"
	if bool(S["catwalk"]):
		match str(S["tahap_pompa"]):
			"poros_kosong":
				return "T20"
			"roda_terpasang":
				return "T21"
			"arah_bak":
				return "T22"
			"menguras":
				return "T23"
			"garis_putih":
				return "T24"
			_:
				return "T25"
	if str(b["aktuator"]) != "B05_dudukan":
		return "T19"
	if str(b["koper"]) != "B04_dudukan":
		return "T18"
	if bool(S["galeri"]):
		if jejak_jumlah() < 3:
			return _pilih_jejak()
		if not bool(S["kartu_verif"]):
			return "T13"
		if str(S["jam"]) != "stasiun":
			return "T14"
		if not bool(S["rekon"]):
			return "T15"
		if not bool(S["ekspor"]):
			return "T16"
		return "T17"
	if bool(S["ab"]):
		if str(b["modul"]) == "B01_rak":
			return "T05"
		if str(b["roda"]) == "B01_rak":
			return "T06"
		if str(b["modul"]) == "dibawa":
			return "T07"
		if not bool(S["daya_dialirkan"]):
			return "T08"
		return "T09"
	if bool(S["ditandai"]):
		return "T04"
	if bool(S["insiden"]):
		return "T03"
	if bool(S["pos"]):
		return "T02"
	return "T01"


## T10-T12 yang belum selesai: pilihan pemain, lalu jarak terdekat, lalu urutan ID.
func _pilih_jejak() -> String:
	var kandidat: Array = []
	var peta: Array = [["J06", "T10", "B03_MOTOR"], ["J07", "T11", "B03_TANGKI"], ["J08", "T12", "B03_KACA"]]
	for p in peta:
		if not bool((S["bukti"] as Dictionary)[p[0]]):
			kandidat.append(p)
	var pilih: String = str(S["jejak_dipilih"])
	for p in kandidat:
		if p[0] == pilih:
			return p[1]
	if not jarak_hint.is_empty():
		var terbaik: Array = []
		var jb: float = INF
		for p in kandidat:
			var j: float = float(jarak_hint.get(p[2], INF))
			if j < jb:
				jb = j
				terbaik = p
		if not terbaik.is_empty():
			return terbaik[1]
	return kandidat[0][1]


func _proses_teks(tid: String) -> String:
	var b: Dictionary = S["barang"]
	var cek := func(v: bool) -> String: return "✓" if v else "○"
	match tid:
		"T05", "T06", "T07", "T08":
			return "Modul %s · Roda %s%s" % [cek.call(str(b["modul"]) != "B01_rak"), cek.call(str(b["roda"]) != "B01_rak"), " · Susunan daya disimpan" if bool((S["daya"] as Dictionary)["pintu"]) else ""]
		"T10", "T11", "T12":
			return "Jejak %d/3" % jejak_jumlah()
		"T13":
			return "Jejak 3/3 · Kartu %s" % cek.call(bool(S["kartu_verif"]))
		"T14":
			return "Kartu ✓ · Jam %s" % ("STASIUN" if str(S["jam"]) == "stasiun" else "cetak LOKAL")
		"T15":
			return "Kartu ✓ · Jam ✓ · Sebab %s" % cek.call(bool(S["rekon"]))
		"T16":
			return "Kartu ✓ · Jam ✓ · Sebab ✓ · Ekspor ○"
		"T20", "T21", "T22", "T23", "T24", "T25":
			return _teks_tahap_pompa()
		"T29", "T30", "T31", "T32", "T33", "T34":
			var kait: String = "Kait bebas" if str(S["kait"]) == "bebas" else "Kait macet"
			var kunci: String = "Koper terkunci" if str(S["rak"]) == "terkunci" else ("Kunci koper di rak kabin" if str(S["kait"]) == "bebas" else "Koper belum aman")
			return "%s · %s" % [kait, kunci]
		_:
			return ""


func _teks_tahap_pompa() -> String:
	match str(S["tahap_pompa"]):
		"poros_kosong":
			return "Poros kosong"
		"roda_terpasang":
			return "Roda terpasang → Arahkan aliran"
		"arah_bak":
			return "Arah KE BAK → Nyalakan P-03"
		"menguras":
			return "Menguras → Menunggu garis putih"
		"garis_putih":
			return "TEKANAN TERTAHAN → Menunggu pelepas"
		"tekanan_lepas":
			return "TEKANAN LEPAS → Air turun lagi"
		_:
			return "Lorong kering"


func _bantuan_untuk(tid: String) -> Array:
	if kampanye != null and tid.begins_with("K"):
		return K3Data.TUJUAN[tid][4]
	var t: Dictionary = NV2Data.tujuan_by_id(tid)
	var arr: Array = (t.get("bantuan", []) as Array).duplicate()
	# Setelah kait bebas, hilangkan anjuran mencari peti 2 dari bantuan.
	if str(S["kait"]) == "bebas" and tid == "T29" and arr.size() == 3:
		var kal: PackedStringArray = str(arr[2]).split(". ")
		var keep: PackedStringArray = []
		for k in kal:
			if not k.begins_with("Jika kait macet"):
				keep.append(k)
		var s: String = ". ".join(keep)
		if not s.ends_with("."):
			s += "."
		arr[2] = s
	return arr


func _bangun_tujuan(tid: String) -> Dictionary:
	if tid == "":
		return {"id": "", "bab": 0, "ruang": "", "tujuan": "", "bantuan": ["", "", ""], "kode_ruang": "", "patokan": "", "proses": "", "hasil": "", "alasan": "", "bantuan_tingkat": 0}
	if kampanye != null and tid.begins_with("K"):
		return kampanye.bangun_tujuan(tid, _bantuan_tingkat)
	var t: Dictionary = NV2Data.tujuan_by_id(tid)
	var it: Dictionary = NV2Data.interaksi_by_id(tid)
	var bant: Array = _bantuan_untuk(tid)
	var lok: String = str(it.get("lokasi", ""))
	var patokan: String = lok.get_slice(" · ", 1) if lok.contains(" · ") else lok
	var tujuan_teks: String = str(t.get("tujuan", ""))
	var hasil_t := {
		"id": tid, "bab": int(t.get("bab", 0)), "ruang": str(t.get("ruang", "")), "tujuan": tujuan_teks, "bantuan": bant,
		"kode_ruang": str(t.get("ruang", "")), "patokan": patokan, "proses": _proses_teks(tid),
		"hasil": str(it.get("umpan_balik", "")), "alasan": str(bant[0]) if bant.size() > 0 else "",
		"aksi": str(it.get("aksi", "")), "titik": str(it.get("titik", "")), "bantuan_tingkat": _bantuan_tingkat,
	}
	return kampanye.tulis_ulang(hasil_t) if kampanye != null else hasil_t


## Hitung ulang tujuan; terbitkan tujuan_berubah bila id atau isi (proses/bantuan) berubah.
func _segarkan_tujuan(paksa: bool = false) -> void:
	var tid: String = _hitung_tujuan()
	if kampanye != null:
		tid = kampanye.tujuan(tid)
	var d: Dictionary = _bangun_tujuan(tid)
	var kunci: String = "%s|%s|%s" % [tid, str(d["proses"]), "|".join(PackedStringArray(d["bantuan"]))]
	if tid != tujuan_id:
		_bantuan_tingkat = 0
		d["bantuan_tingkat"] = 0
		_idle = 0.0
		_petunjuk_tampil = false
	elif kunci != _tujuan_kunci:
		_idle = 0.0
	if paksa or kunci != _tujuan_kunci or tid != tujuan_id:
		tujuan_id = tid
		_tujuan_kunci = kunci
		_ev("tujuan_berubah", [d])
	tujuan_id = tid


## Tingkat bantuan berikut (1 alasan, 2 patokan, 3 cara). Teks tingkat 3 menyebut tindakan persis.
func minta_bantuan() -> String:
	if tujuan_id == "":
		return ""
	if _bantuan_tingkat < 3:
		_bantuan_tingkat += 1
	var bant: Array = _bantuan_untuk(tujuan_id)
	catat("bantuan", {"tujuan": tujuan_id, "tingkat": _bantuan_tingkat})
	return str(bant[_bantuan_tingkat - 1])


func tingkat_bantuan() -> int:
	return _bantuan_tingkat


# =====================================================================================
#  Interaksi: satu transaksi per aksi (NV2 17 §2)
# =====================================================================================

func _ok(umpan: String, diterapkan: bool = true, pilihan: Array = []) -> Dictionary:
	return {"ok": true, "alasan": "", "umpan": umpan, "pilihan": pilihan, "diterapkan": diterapkan, "ulang": false}


func _sudah(umpan: String, pilihan: Array = []) -> Dictionary:
	return _ok(umpan, false, pilihan)


func _tolak(alasan: String, pilihan: Array = [], diterapkan: bool = false) -> Dictionary:
	return {"ok": false, "alasan": alasan, "umpan": "", "pilihan": pilihan, "diterapkan": diterapkan, "ulang": false}


## Satu tindakan dan lokasi yang bisa dicapai (dari data tujuan + interaksi).
func _arahan(tid: String) -> String:
	var t: Dictionary = NV2Data.tujuan_by_id(tid)
	var it: Dictionary = NV2Data.interaksi_by_id(tid)
	return "%s Lokasi: %s." % [str(t.get("tujuan", "")).trim_suffix("."), str(it.get("lokasi", ""))]


func _butuh(tid: String, pilihan: Array = []) -> Dictionary:
	return _tolak(_arahan(tid), pilihan)


func aksi_tersedia(titik: String) -> Array:
	return (AKSI.get(titik.to_upper().trim_suffix("_ALT"), []) as Array).duplicate()


## Permintaan interaksi. ctx (opsional): pesan_id (idempotensi), sesi_id, jangkauan (bool), penghalang (bool),
## dunia (bool: laporan sensor fisik), token (konfirmasi dialog). Balikan: {ok, alasan, umpan, pilihan, diterapkan, ulang}.
func minta_interaksi(titik_id: String, aksi_: String = "", ctx: Dictionary = {}) -> Dictionary:
	var pid: String = str(ctx.get("pesan_id", ""))
	if pid != "" and _cache_pesan.has(pid):
		var lama: Dictionary = (_cache_pesan[pid] as Dictionary).duplicate(true)
		lama["ulang"] = true
		lama["diterapkan"] = false
		return lama
	var h: Dictionary = _proses(titik_id, aksi_, ctx)
	h["tujuan_id"] = tujuan_id
	h["revisi"] = revisi
	if pid != "":
		_cache_pesan[pid] = h.duplicate(true)
		if _cache_pesan.size() > 256:
			_cache_pesan.erase(_cache_pesan.keys()[0])
	return h


func _proses(titik_id: String, aksi_: String, ctx: Dictionary) -> Dictionary:
	var titik: String = titik_id.strip_edges().to_upper()
	if titik.ends_with("_ALT"):
		titik = titik.substr(0, titik.length() - 4)
	var a: String = aksi_.strip_edges().to_lower()
	var sebelum_tujuan: String = tujuan_id
	var sebelum_kondisi: int = kondisi
	var h: Dictionary = _validasi_awal(titik, a, ctx)
	if h.is_empty() and kampanye != null:
		h = kampanye.cegah(titik, a)
		if not h.is_empty():
			_segarkan_tujuan()
			_lepas_ev()
	if h.is_empty():
		if a == "":
			a = str((AKSI[titik] as Array)[0])
		var snap: Dictionary = _ke_dict()
		var mesin_lama: Dictionary = daftar_mesin()
		_antre.clear()
		_dirty = false
		h = _jalankan(titik, a, ctx)
		if _dirty:
			h["diterapkan"] = true
		if bool(h.get("diterapkan", false)):
			revisi += 1
			if kampanye != null:
				kampanye._cermin()
			_selesai_tx(mesin_lama, h)
		else:
			# aksi yang tidak diterapkan tidak boleh mengubah status tersimpan
			var sesudah: Dictionary = _ke_dict()
			if JSON.stringify(sesudah["S"], "", true) != JSON.stringify(snap["S"], "", true) or kondisi != int(snap["kondisi"]) or cp != str(snap["cp"]):
				pelanggaran.append({"titik": titik, "aksi": a})
				push_error("NV2: aksi ditolak mengubah status: %s/%s" % [titik, a])
				var ok_lama: bool = bool(h.get("ok", false))
				_dari_dict(snap)
				_pasang_kampanye()
				h["ok"] = ok_lama
				_antre.clear()
			else:
				_segarkan_tujuan()
				_lepas_ev()
		if not bool(h.get("ok", false)):
			_gagal_ct[titik] = int(_gagal_ct.get(titik, 0)) + 1
		else:
			_gagal_ct[titik] = 0
	catat("interaksi", {
		"titik": titik, "aksi": a, "ok": bool(h.get("ok", false)), "alasan": str(h.get("alasan", "")),
		"diterapkan": bool(h.get("diterapkan", false)), "kondisi_sebelum": sebelum_kondisi, "kondisi_sesudah": kondisi,
		"tujuan_sebelum": sebelum_tujuan, "tujuan_sesudah": tujuan_id, "simpan_ok": terakhir_simpan_ok,
	})
	return h


func _validasi_awal(titik: String, a: String, ctx: Dictionary) -> Dictionary:
	if str(S["akhir"]) != "":
		return _tolak("Perjalanan sudah selesai. Buka laporan akhir.", ["lihat_laporan", "muat_sebelum_berangkat", "permainan_baru"])
	if _mati_flag:
		return _tolak("Pemain sudah gugur. Muat ulang dari titik aman.", ["muat"])
	if ctx.has("sesi_id") and int(ctx["sesi_id"]) != sesi_id:
		return _tolak("Permintaan berasal dari sesi lama dan diabaikan.")
	if not AKSI.has(titik):
		return _tolak("Titik '%s' tidak dikenal." % titik)
	if a != "" and not (a in (AKSI[titik] as Array)):
		return _tolak("Aksi '%s' tidak tersedia di titik %s." % [a, titik], (AKSI[titik] as Array).duplicate())
	if not bool(ctx.get("jangkauan", true)):
		var tid: String = NV2Data.id_dari_titik(titik)
		var lok: String = str(NV2Data.interaksi_by_id(tid).get("lokasi", titik)) if tid != "" else titik
		return _tolak("Di luar jangkauan. Dekati: %s." % lok)
	return {}


func _selesai_tx(mesin_lama: Dictionary, h: Dictionary) -> void:
	_segarkan_tujuan()
	var mb: Dictionary = daftar_mesin()
	for k in mb.keys():
		if str(mesin_lama.get(k, "")) != str(mb[k]):
			_ev("mesin_berubah", [k, str(mb[k])])
	h["simpan_ok"] = _simpan_internal(false)
	_lepas_ev()


## Transaksi internal (tick, laporan dunia). f: Callable -> Dictionary hasil handler.
func _internal(nama: String, f: Callable) -> Dictionary:
	var mesin_lama: Dictionary = daftar_mesin()
	_antre.clear()
	var h: Dictionary = f.call()
	if bool(h.get("diterapkan", false)):
		revisi += 1
		_selesai_tx(mesin_lama, h)
	catat(nama, {"ok": bool(h.get("ok", false)), "diterapkan": bool(h.get("diterapkan", false))})
	return h


func _set_kondisi(k: int) -> void:
	if k > kondisi:
		_dirty = true
		kondisi = k
		_ev("kondisi_berubah", [k])


func _ambil_barang(nama: String, lokasi: String) -> void:
	(S["barang"] as Dictionary)[nama] = lokasi
	_dirty = true
	_ev("barang_berubah", [nama, lokasi])


func _lokasi_titik(tid: String) -> String:
	return str(NV2Data.interaksi_by_id(tid).get("lokasi", ""))


# ---- dispatcher ----

func _jalankan(titik: String, a: String, ctx: Dictionary) -> Dictionary:
	match titik:
		"A02_POS": return _h_pos()
		"A02_BALAS": return _h_balas(a)
		"A02_SURAT": return _h_surat("P01", "A02_SURAT")
		"B05_SURAT": return _h_surat("P03", "B05_SURAT")
		"A03_PILAR": return _h_pilar(a)
		"A03_UJI": return _h_a03_uji()
		"A03_SEKAT", "A03_SEKAT_JAUH": return _h_sekat("sekat_a03a", a)
		"A04_SEKAT": return _h_sekat("sekat_kontrol", a)
		"A03_KEMBALI": return _h_kembali_simpang()
		"A04_KONTROL": return _h_kontrol(a)
		"A04_PERBAN": return _h_perban("A04_PERBAN")
		"B05_PERBAN": return _h_perban("B05_PERBAN")
		"A05A_AMBANG": return _h_a05a(a)
		"AB_BAWAH": return _h_ab()
		"B01_MODUL": return _h_ambil_b01("modul")
		"B01_RODA": return _h_ambil_b01("roda")
		"B01_LABEL": return _h_label(a)
		"B01_SAKELAR": return _h_sakelar()
		"B02_SOKET": return _h_soket()
		"B02_PANEL": return _h_panel(a)
		"B03_GALERI": return _h_galeri()
		"B03_PULAU": return _h_pulau()
		"B03_SEKAT": return _h_sekat_lab(a, ctx)
		"B03_MOTOR": return _h_salin("J06", a)
		"B03_TANGKI": return _h_tangki(a)
		"B03_KACA": return _h_salin("J08", a)
		"B03_TRANSDUSER": return _h_transduser()
		"B04_AMBANG": return _h_b04_ambang()
		"B04_KARTU": return _h_kartu()
		"B04_JAM": return _h_jam(a)
		"B04_SEBAB": return _h_sebab(a)
		"B04_EKSPOR": return _h_ekspor(a)
		"B04_KOPER": return _h_koper()
		"B05_AMBANG": return _h_b05_ambang()
		"B05_AKTUATOR": return _h_aktuator()
		"BC_BORDES": return _h_bordes()
		"C01_CATWALK": return _h_catwalk()
		"C01_POROS": return _h_poros()
		"C01_ALIRAN": return _h_aliran(a)
		"C01_MOTOR": return _h_motor()
		"C01_GARIS": return _h_garis(a, ctx)
		"C01_LEPAS": return _h_lepas(a)
		"C02_SEGEL": return _h_segel(a, ctx)
		"C02_KAMERA": return _h_kamera()
		"C03_AMBANG": return _h_c03_ambang(a)
		"C03_AKTUATOR": return _h_pasang_aktuator()
		"C03_REL": return _h_rel(ctx)
		"C03_KAIT": return _h_kait()
		"C03_PEMUKUL": return _h_pemukul(a)
		"C03_PALKA": return _h_palka()
		"C04_RAK": return _h_rak(a)
		"C04_KELUAR": return _h_keluar()
		"C04_AMBANG": return _h_ambang_c04()
		"C04_KUNCI": return _h_kunci(a)
		"C04_LUNCUR": return _h_luncur(a, ctx)
		"C04_DARURAT": return _h_darurat(a, ctx)
	return _tolak("Titik '%s' belum punya penangan." % titik)


# =====================================================================================
#  Bab 1 · Dok
# =====================================================================================

func _h_pos() -> Dictionary:
	if bool(S["pos"]):
		return _sudah("Pos sudah dikenali.")
	S["pos"] = true
	return _ok("Pos dikenali. J01 tersedia di jurnal.")


func _h_balas(a: String) -> Dictionary:
	if a == "lewat":
		_ev("takarir", ["Dua ketukan dari balik dinding", Vector3.ZERO, "bunyi"])
		return _sudah("Kamu melewati pipa tanpa membalas.")
	if str(S["ketukan"]) == "balas":
		return _sudah("Ketukanmu sudah dibalas sekali.")
	S["ketukan"] = "balas"
	_ev("takarir", ["Dua ketukan di balik dinding", Vector3.ZERO, "bunyi"])
	return _ok("Kamu mengetuk balik. Dua ketukan menyusul. “Ada yang bisa dengar saya?”")


func _h_surat(id: String, titik: String) -> Dictionary:
	if id in (S["jurnal"] as Array):
		_tandai_dibaca(id)
		return _sudah("Surat sudah ada di catatan.")
	_tambah_jurnal(id, true)
	return _ok("Surat dibaca dan disimpan di catatan.")


func _h_pilar(a: String) -> Dictionary:
	if bool(S["insiden"]):
		return _sudah("Radio sudah putus. Insiden simpang tidak terulang.")
	if not bool(S["pos"]):
		S["pos"] = true
	S["insiden"] = true
	_tambah_jurnal("J02")
	_set_kondisi(1)
	var umpan: String = "Radio putus sekali. Lampu DOK padam."
	if a == "tertabrak":
		S["cedera_pembuka"] = true
		var d: float = cedera_untuk("Perayap")
		hp = maxf(1.0, hp - d)
		_lindung = T_LINDUNG_PEMBUKA
		_ev("hp_berubah", [hp])
		umpan += " Perayap menubruk bahumu."
	else:
		umpan += " Kamu lolos tanpa cedera."
	_ev("takarir", ["Sambungan radio patah", Vector3.ZERO, "radio"])
	return _ok(umpan)


func _h_a03_uji() -> Dictionary:
	var label: String = "Uji K-2 dok" if "J04" in (S["jurnal"] as Array) else "Tes dinding dok"
	_ev("takarir", ["Ketukan dari balik kisi sisi dok", Vector3.ZERO, "bunyi"])
	return _sudah("%s: debu jatuh di sisi bunyi, Perayap bergerak ke kisi." % label)


func _h_sekat(kunci: String, a: String) -> Dictionary:
	var baru_s: String = "tertutup" if a == "tutup" else "terbuka"
	if str(S[kunci]) == baru_s:
		return _sudah("Sekat sudah %s." % baru_s)
	S[kunci] = baru_s
	return _ok("Sekat %s." % baru_s)


func _h_kembali_simpang() -> Dictionary:
	if bool(S["ditandai"]) or not bool(S["insiden"]):
		return _sudah("")
	if bool(S["simpang_ditinggalkan"]):
		return _sudah("")
	S["simpang_ditinggalkan"] = true
	return _ok("Kamu kembali ke arah dok.")


func _h_kontrol(a: String) -> Dictionary:
	if a == "tutup":
		if bool(S["ditandai"]):
			return _sudah("Panel ditutup. Penanda bengkel sudah tersalin.")
		return _sudah("Panel ditutup sebelum siluet muncul. Panel timur melanjutkan langkah yang belum selesai.")
	if bool(S["ditandai"]):
		return _sudah("NADIR-2 sudah ditandai. Denah ringkas dan arah tangga AB tersalin.")
	var implisit: String = ""
	if not bool(S["insiden"]):
		# kejadian A03 terlewat pemicu: jalankan kegagalan sambungan tanpa kerusakan tubuh
		S["pos"] = true
		S["insiden"] = true
		_tambah_jurnal("J02")
		_set_kondisi(1)
		implisit = " (insiden simpang disusulkan tanpa cedera)"
	S["ditandai"] = true
	_tambah_jurnal("J03")
	_cp_minta("CP1")
	return _ok("NADIR-2 terlihat. J03 tersalin, pintu timur terbuka.%s" % implisit)


func _h_perban(kunci: String) -> Dictionary:
	if kunci in (S["diambil"] as Array):
		return _sudah("Perban di sini sudah diambil.")
	if perban >= PERBAN_MAKS:
		return _tolak("Kamu sudah membawa %d perban." % PERBAN_MAKS)
	perban += 1
	(S["diambil"] as Array).append(kunci)
	return _ok("Perban diambil (%d/%d)." % [perban, PERBAN_MAKS])


func _h_a05a(a: String) -> Dictionary:
	if not bool(S["ditandai"]):
		return _butuh("T03")
	var kunci: String = "ceruk" if a == "ceruk" else "lorong"
	if bool(S[kunci]):
		return _sudah("")
	S[kunci] = true
	if kunci == "ceruk":
		S["lorong"] = true
	return _ok("")


# =====================================================================================
#  Bab 2 · Bengkel dan daya
# =====================================================================================

func _h_ab() -> Dictionary:
	if not bool(S["ditandai"]):
		return _butuh("T03")
	if bool(S["ab"]):
		return _sudah("Bordes AB sudah dicapai.")
	S["ab"] = true
	S["lorong"] = true
	S["ceruk"] = true
	_cp_minta("CP2")
	return _ok("Gambar modul dan roda muncul di papan servis.")


func _ab_implisit() -> void:
	if not bool(S["ab"]):
		S["ab"] = true
		_dirty = true
		_cp_minta("CP2")


func _h_ambil_b01(nama: String) -> Dictionary:
	if not bool(S["ditandai"]):
		return _butuh("T03")
	var b: Dictionary = S["barang"]
	if str(b[nama]) != "B01_rak":
		return _sudah("%s sudah tercatat." % nama.capitalize())
	_ab_implisit()
	_ambil_barang(nama, "dibawa")
	_tambah_jurnal("J05")
	return _ok("Lampu dudukan padam. %s tercatat." % ("Modul" if nama == "modul" else "Roda P-03"))


func _h_label(a: String) -> Dictionary:
	if not bool(S["ditandai"]):
		return _butuh("T03")
	_ab_implisit()
	if a == "baca_balik":
		if "P02" in (S["jurnal"] as Array):
			_tandai_dibaca("P02")
			return _sudah("Lembar balik sudah dibaca.")
		_tambah_jurnal("P02", true)
		return _ok("Sisi balik kartu servis dibaca.")
	if _tambah_jurnal("J05"):
		return _ok("Label servis dibaca.")
	return _sudah("Label servis sudah tercatat.")


func _h_sakelar() -> Dictionary:
	if not bool(S["ditandai"]):
		return _butuh("T03")
	_ab_implisit()
	_ev("takarir", ["K-2 mengetuk di dinding barat", Vector3.ZERO, "bunyi"])
	if _tambah_jurnal("J04"):
		return _ok("Sumber berpindah • Bengkel. Dua pemukul bergerak bergantian.")
	return _sudah("K-2 mengetuk di dinding barat. Uji ini tidak memakai jatah B03.")


func _h_soket() -> Dictionary:
	if not bool(S["ditandai"]):
		return _butuh("T03")
	var b: Dictionary = S["barang"]
	if str(b["modul"]) == "B02_soket":
		return _sudah("Modul sudah terpasang di soket.")
	if str(b["modul"]) != "dibawa":
		return _butuh("T05")
	_ab_implisit()
	_ambil_barang("modul", "B02_soket")
	_tambah_jurnal("J04")
	var u: String = "Tiga petak daya siap."
	if str(b["roda"]) == "B01_rak":
		u += " Roda P-03 masih di rak selatan B01."
	return _ok(u)


func _daya_petak() -> int:
	var d: Dictionary = S["daya"]
	return (2 if bool(d["pintu"]) else 0) + (1 if bool(d["k2"]) else 0) + (1 if bool(d["lampu"]) else 0)


func _h_panel(a: String) -> Dictionary:
	var b: Dictionary = S["barang"]
	if str(b["modul"]) != "B02_soket":
		if str(b["modul"]) == "dibawa":
			return _butuh("T07")
		return _butuh("T05")
	if bool(S["daya_dialirkan"]):
		return _sudah("Daya sudah dialirkan. Pilihan bab terkunci.")
	var d: Dictionary = S["daya"]
	match a:
		"pintu":
			if bool(d["pintu"]):
				d["pintu"] = false
				return _ok("Pintu lab dilepas dari panel (%d petak terisi)." % _daya_petak())
			if _daya_petak() + 2 > 3:
				return _tolak("Panel hanya punya 3 petak. Lepas satu bantuan dulu agar Pintu lab (2 petak) muat.", ["lepas_k2", "lepas_lampu"])
			d["pintu"] = true
			return _ok("Garis menuju B03 menyala (%d petak terisi)." % _daya_petak())
		"k2", "lampu":
			var lain: String = "lampu" if a == "k2" else "k2"
			if bool(d[a]):
				d[a] = false
				return _ok("Beban dilepas (%d petak terisi)." % _daya_petak())
			if _daya_petak() + 1 > 3:
				var pil: Array = ["tukar_k2"] if a == "k2" else ["tukar_lampu"]
				return _tolak("Panel hanya punya 3 petak. Tawaran: %s." % ("Tukar ke pemukul" if a == "k2" else "Tukar ke lampu"), pil)
			d[a] = true
			return _ok("%s ditambahkan (%d petak terisi)." % [("Pemukul K-2" if a == "k2" else "Lampu kerja"), _daya_petak()])
		"tukar_k2", "tukar_lampu":
			var tujuan_b: String = a.trim_prefix("tukar_")
			var lain2: String = "lampu" if tujuan_b == "k2" else "k2"
			if bool(d[tujuan_b]) and not bool(d[lain2]):
				return _sudah("Susunan sudah memakai itu.")
			d[lain2] = false
			d[tujuan_b] = true
			return _ok("Bantuan ditukar ke %s." % ("Pemukul K-2" if tujuan_b == "k2" else "Lampu kerja"))
		"lepas_k2", "lepas_lampu":
			var k: String = a.trim_prefix("lepas_")
			if not bool(d[k]):
				return _sudah("")
			d[k] = false
			return _ok("Beban dilepas.")
		"reset":
			if _daya_petak() == 0:
				return _sudah("Panel sudah kosong.")
			d["pintu"] = false
			d["k2"] = false
			d["lampu"] = false
			return _ok("Susunan panel dikosongkan.")
		"alirkan":
			if not bool(d["pintu"]):
				return _tolak("Garis ke LAB masih putus. Aktifkan Pintu lab (2 petak) dan satu bantuan, lalu Alirkan daya.", ["pintu"])
			var n_bantuan: int = (1 if bool(d["k2"]) else 0) + (1 if bool(d["lampu"]) else 0)
			if n_bantuan != 1:
				return _tolak("Pilih tepat satu bantuan: Pemukul K-2 atau Lampu kerja.", ["k2", "lampu"])
			if str(b["roda"]) == "B01_rak":
				return _tolak("Roda P-03 masih di B01. Roda diperlukan untuk menguras jalur kapal. Susunan daya disimpan. " + _arahan("T06"))
			S["daya_dialirkan"] = true
			S["daya_bantuan"] = "k2" if bool(d["k2"]) else "lampu"
			_set_kondisi(2)
			if str(S["daya_bantuan"]) == "k2":
				_k2b01 = T_K2_B01
				_ev("takarir", ["K-2 mengetuk di dinding barat", Vector3.ZERO, "bunyi"])
			return _ok("Tiga petak terisi. Garis ke LAB aktif, pintu terbuka.")
	return _tolak("Aksi panel tidak dikenal.")


func _h_galeri() -> Dictionary:
	if not bool(S["daya_dialirkan"]):
		return _butuh("T08")
	if bool(S["galeri"]):
		return _sudah("Galeri B03 sudah dimasuki.")
	S["galeri"] = true
	S["daya_terkunci"] = true
	_cp_minta("CP3")
	return _ok("Denah tiga alat menampilkan Jejak 0/3. Pilihan daya terkunci.")


func _h_pulau() -> Dictionary:
	if not bool(S["galeri"]):
		return _butuh("T09")
	if bool(S["lab_dilalui"]):
		return _sudah("")
	S["lab_dilalui"] = true
	return _ok("")


func _h_sekat_lab(a: String, ctx: Dictionary) -> Dictionary:
	if not bool(S["galeri"]):
		return _butuh("T09")
	if bool(ctx.get("penghalang", false)):
		return _tolak("Ambang terhalang. Posisi sekat tidak berubah. Tunggu lintasan daun kosong lalu coba lagi.", ["coba_lagi"])
	var baru_s: String = "B" if str(S["sekat_lab"]) == "A" else "A"
	if a == "putar_a":
		baru_s = "A"
	elif a == "putar_b":
		baru_s = "B"
	if baru_s == str(S["sekat_lab"]):
		return _sudah("Sekat sudah di posisi itu.")
	S["sekat_lab"] = baru_s
	return _ok("Sekat berputar: %s." % ("Lindungi tangki" if baru_s == "A" else "Lindungi kaca sel"))


func _h_salin(id: String, a: String) -> Dictionary:
	if not bool(S["galeri"]):
		return _butuh("T09")
	var bukti: Dictionary = S["bukti"]
	if bool(bukti[id]):
		return _sudah("%s sudah tersalin. Baca ulang tersedia di catatan." % id, ["baca_ulang"])
	bukti[id] = true
	_tambah_jurnal(id)
	if id == "J06":
		_ambil_barang("kartu", "dibawa")
		return _ok("J06 dan kartu Ratih masuk bersamaan. Cap 02.18 LOKAL dan stiker +7 tersimpan." if kampanye == null else _dok())
	if id == "J08":
		return _ok("J08 masuk. Jalur umpan dan cap 02.16 STASIUN terlihat." if kampanye == null else _dok())
	return _ok("J07 masuk. Arah pecahan dan cap 02.12 STASIUN terlihat." if kampanye == null else _dok())


func _dok() -> String:
	return "Dokumen %d/%d tersimpan." % [kampanye.dokumen(), K3Data.DOKUMEN_TOTAL]


func _h_tangki(a: String) -> Dictionary:
	if not bool(S["galeri"]):
		return _butuh("T09")
	if a == "buka":
		if bool(S["tangki_terbuka"]):
			return _sudah("Pelindung rekaman sudah terbuka.")
		S["tangki_terbuka"] = true
		return _ok("Pelindung rekaman terbuka.")
	var sebelum_buka: bool = bool(S["tangki_terbuka"])
	S["tangki_terbuka"] = true
	var h: Dictionary = _h_salin("J07", a)
	if not bool(h["diterapkan"]) and not sebelum_buka:
		h["diterapkan"] = true
	return h


func _penyelam_hidup() -> bool:
	for id in S["slot"].keys():
		var sl: Dictionary = NV2Data.slot_by_id(str(id))
		if str(sl.get("jenis", "")) == "Penyelam" and str(S["slot"][id]) in ["hadir", "mundur"]:
			return true
	return false


func _h_transduser() -> Dictionary:
	if not bool(S["galeri"]):
		return _butuh("T09")
	if str(S["daya_bantuan"]) != "k2":
		return _tolak("Konsol pengalih tidak aktif: daya bab ini dipilih untuk Lampu kerja.")
	if bool(S["jatah_b03"]):
		return _sudah("Pengalihan jarak jauh sudah terpakai.")
	if pemilik_ancaman != null and is_instance_valid(pemilik_ancaman) and pemilik_ancaman.has_method("umpan_b03"):
		return _h_transduser_ancaman()
	if not _penyelam_hidup():
		return _sudah("Jalur aman. Perintah diabaikan dan jatah tidak terpakai.")
	if penyelam_menerjang:
		if _antri.is_empty():
			_antri = {"jenis": "lab"}
		return _ok("Menunggu lintasan bebas.", false)
	return _pakai_jatah_b03()


## Pengelola ancaman memegang waktu dan jatah: sesi hanya mencatat jatah bila umpan benar-benar dijalankan.
func _h_transduser_ancaman() -> Dictionary:
	var r: Dictionary = pemilik_ancaman.call("umpan_b03")
	var alasan: String = str(r.get("alasan", ""))
	if bool(r.get("ok", false)):
		if alasan == "menunggu":
			return _ok("Menunggu lintasan bebas.", false)
		return _pakai_jatah_b03(false)
	match alasan:
		"jalur_aman":
			return _sudah("Jalur aman. Perintah diabaikan dan jatah tidak terpakai.")
		"jatah_habis":
			S["jatah_b03"] = true
			_dirty = true
			return _sudah("Pengalihan jarak jauh sudah terpakai.")
		"antre_penuh", "sedang_berjalan":
			return _sudah("Menunggu lintasan bebas.")
	return _tolak("Sumber tak terjangkau dari lintasan itu. Jatah tidak terpakai. Coba lagi.")


## Dipanggil penghubung bila pengelola menjalankan perintah B03 yang tadinya menunggu lintasan bebas.
func jatah_b03_dipakai() -> void:
	if bool(S["jatah_b03"]):
		return
	_internal("jatah_b03_antri", _pakai_jatah_b03.bind(true))


func _pakai_jatah_b03(dari_antrean: bool = false) -> Dictionary:
	S["jatah_b03"] = true
	if pemilik_ancaman == null:
		_ev("takarir", ["Ketukan di sisi pintu lab", Vector3.ZERO, "bunyi"])
	return _ok("Transduser mengulang pola K-2. Penyelam menuju sumber bunyi. Jatah pengalihan terpakai.")


# =====================================================================================
#  Bab 3 · Arsip
# =====================================================================================

func _cek_cp4() -> void:
	if jejak_jumlah() == 3 and bool(S["b04_masuk"]) and URUTAN_CP.find(cp) < URUTAN_CP.find("CP4"):
		_cp_minta("CP4")


func _b04_masuk() -> void:
	if not bool(S["b04_masuk"]):
		S["b04_masuk"] = true
		_dirty = true
	_cek_cp4()


func _h_b04_ambang() -> Dictionary:
	if not bool(S["daya_dialirkan"]):
		return _butuh("T08")
	if bool(S["b04_masuk"]):
		return _sudah("")
	_b04_masuk()
	return _ok("")


func _h_kartu() -> Dictionary:
	if not bool(S["daya_dialirkan"]):
		return _butuh("T08")
	var b: Dictionary = S["barang"]
	_b04_masuk()
	if str(b["kartu"]) != "dibawa":
		return _butuh("T10")
	if bool(S["kartu_verif"]):
		return _sudah("Ratih dikenali.")
	S["kartu_verif"] = true
	var sisa: String = ""
	if jejak_jumlah() < 3:
		sisa = " Jejak %d/3: kembali ke B03." % jejak_jumlah()
	return _ok("Teks Ratih dikenali tetap menyala.%s" % sisa)


func _h_jam(a: String) -> Dictionary:
	if not bool(S["daya_dialirkan"]):
		return _butuh("T08")
	if a.begins_with("tunjukkan_"):
		var id: String = a.trim_prefix("tunjukkan_").to_upper()
		if bool((S["bukti"] as Dictionary).get(id, true)):
			return _sudah("Bukti itu sudah ada.")
		S["jejak_dipilih"] = id
		return _ok("Alat yang dimaksud disorot di B03.")
	_b04_masuk()
	if not bool((S["bukti"] as Dictionary)["J06"]):
		return _butuh("T10")
	if bool(S["ekspor"]):
		return _sudah("Pita sudah terkunci. Rekaman dapat diputar ulang.")
	if a == "pakai_stasiun":
		if str(S["jam"]) == "stasiun":
			return _sudah("Pita motor sudah memakai jam stasiun.")
		S["jam"] = "stasiun"
		return _ok("Pita motor pindah ke 02.11. Cap asli tetap terlihat.")
	# pertahankan jam cetak
	if str(S["jam"]) == "cetak":
		return _sudah("Pita lokal tidak sebanding. Sorot label LOKAL dan foto stiker.")
	S["jam"] = "cetak"
	S["rekon"] = false
	return _ok("Acuan dikembalikan ke jam cetak. Jawaban rekonstruksi dihapus; bukti lain dipertahankan.")


func _h_sebab(a: String) -> Dictionary:
	if not bool(S["daya_dialirkan"]):
		return _butuh("T08")
	_b04_masuk()
	if not bool((S["bukti"] as Dictionary)["J06"]):
		return _butuh("T10")
	if bool(S["ekspor"]):
		return _sudah("Urutan terkunci: 02.11 → 02.12 → 02.16.")
	if str(S["jam"]) != "stasiun":
		return _tolak("Waktu belum selaras. Pilih pita motor lalu Pakai jam stasiun. " + _arahan("T14"))
	if bool(S["rekon"]):
		return _sudah("Urutan sudah terverifikasi: 02.11 → 02.12 → 02.16.")
	match a:
		"pompa":
			S["rekon"] = true
			return _ok("Pratinjau urutan 02.11 → 02.12 → 02.16.")
		"k2":
			S["rekon_salah"] = int(S["rekon_salah"]) + 1
			var pil: Array = []
			if int(S["rekon_salah"]) >= 2:
				pil = ["pompa", "terpandu"]
			var r: Dictionary = _tolak("Ketukan K-2 berbunyi 02.16, empat menit setelah tangki pecah 02.12. Cari getaran yang sudah ada sebelum itu.", pil, true)
			return r
		"terpandu":
			if int(S["rekon_salah"]) < 2:
				return _tolak("Rekonstruksi terpandu muncul setelah dua jawaban keliru.")
			S["rekon"] = true
			S["rekon_terpandu"] = true
			return _ok("Rekonstruksi terpandu diputar: pompa 02.11, benturan 02.12, ketukan 02.16. Konfirmasi ekspor tetap diperlukan.")
	return _tolak("Pilihan tidak dikenal.")


func _h_ekspor(a: String) -> Dictionary:
	if not bool(S["daya_dialirkan"]):
		return _butuh("T08")
	_b04_masuk()
	if bool(S["ekspor"]):
		return _sudah("Tiga pita sudah diberi centang. Ekspor selesai.")
	var hil: Array = jejak_hilang()
	if not hil.is_empty():
		return _butuh(str(hil[0]["tujuan"]))
	if not bool(S["kartu_verif"]):
		return _butuh("T13")
	if str(S["jam"]) != "stasiun":
		return _butuh("T14")
	if not bool(S["rekon"]):
		return _butuh("T15")
	if a == "tinjau":
		return _sudah("Semua syarat terpenuhi. Pilih Salin ke koper untuk mengonfirmasi.", ["salin"])
	S["ekspor"] = true
	_tambah_jurnal("J09")
	return _ok("Tiga pita diberi centang. J09 tersimpan. Pengikat dudukan terbuka.")


func _h_koper() -> Dictionary:
	var b: Dictionary = S["barang"]
	if str(b["koper"]) != "B04_dudukan":
		return _sudah("Koper sudah di tanganmu.")
	if not bool(S["ekspor"]):
		return _butuh("T16")
	_ambil_barang("koper", "dibawa")
	_tambah_jurnal("J10")
	_set_kondisi(3)
	return _ok("J10 tersimpan. Akses gudang terbuka.")


func _h_b05_ambang() -> Dictionary:
	if str(S["barang"]["koper"]) == "B04_dudukan":
		return _butuh("T17")
	if bool(S["gudang"]):
		return _sudah("")
	S["gudang"] = true
	return _ok("")


func _h_aktuator() -> Dictionary:
	var b: Dictionary = S["barang"]
	if str(b["koper"]) == "B04_dudukan":
		return _butuh("T17")
	if str(b["aktuator"]) != "B05_dudukan":
		return _sudah("Aktuator sudah dibawa.")
	S["gudang"] = true
	_ambil_barang("aktuator", "dibawa")
	_tambah_jurnal("J11")
	return _ok("J11 tersimpan. Akses BC aktif.")


func _h_bordes() -> Dictionary:
	var b: Dictionary = S["barang"]
	if str(b["aktuator"]) == "B05_dudukan":
		return _butuh("T18")
	if bool(S["bc"]):
		return _sudah("")
	S["bc"] = true
	_cp_minta("CP5")
	return _ok("Bordes atas BC dicapai.")


# =====================================================================================
#  Bab 4 · Pompa
# =====================================================================================

func _catwalk_implisit() -> void:
	if not bool(S["catwalk"]):
		S["catwalk"] = true
		_dirty = true
		_tambah_jurnal("J12")
		_tambah_jurnal("J13")


func _h_catwalk() -> Dictionary:
	if str(S["barang"]["aktuator"]) == "B05_dudukan":
		return _butuh("T18")
	if bool(S["catwalk"]):
		return _sudah("Daftar awak dan kartu darurat sudah di catatan.")
	_catwalk_implisit()
	return _ok("J12 dan J13 tersimpan. Tanda roda menyala di cabang utara.")


func _h_poros() -> Dictionary:
	var b: Dictionary = S["barang"]
	if str(b["aktuator"]) == "B05_dudukan":
		return _butuh("T18")
	if str(b["roda"]) == "C01_poros":
		return _sudah("Roda sudah terpasang pada poros.")
	if str(b["roda"]) != "dibawa":
		return _tolak("Roda P-03 belum kamu bawa. " + _arahan("T06"))
	_catwalk_implisit()
	_ambil_barang("roda", "C01_poros")
	S["tahap_pompa"] = "roda_terpasang"
	S["arah"] = "lorong"
	return _ok("Roda terlihat pada poros. Panah aliran siap diputar.")


func _h_aliran(a: String) -> Dictionary:
	if str(S["barang"]["roda"]) != "C01_poros":
		return _butuh("T20")
	var tahap: String = str(S["tahap_pompa"])
	var maju: bool = _SV.TAHAP_POMPA.find(tahap) >= 3
	if a == "uji":
		if str(S["arah"]) == "bak":
			return _sudah("Pita meninggalkan lorong, pelampung di bak naik.")
		return _sudah("Air kembali ke C02. Putar roda ke bak.", ["ke_bak"])
	if a == "ke_bak":
		if str(S["arah"]) == "bak":
			return _sudah("Roda sudah di posisi KE BAK.")
		S["arah"] = "bak"
		S["tahap_pompa"] = "arah_bak"
		return _ok("Pita pada kaca bergerak ke bak. Tombol motor siap.")
	if maju:
		return _tolak("Arah dikunci selama pompa berjalan.")
	if str(S["arah"]) == "lorong":
		return _sudah("Roda sudah di posisi BALIK KE LORONG.")
	S["arah"] = "lorong"
	S["tahap_pompa"] = "roda_terpasang"
	return _ok("Roda diputar kembali ke BALIK KE LORONG.")


func _h_motor() -> Dictionary:
	if str(S["barang"]["roda"]) != "C01_poros":
		return _butuh("T20")
	var ti: int = _SV.TAHAP_POMPA.find(str(S["tahap_pompa"]))
	if ti >= 3:
		return _sudah("P-03 sudah menyala. Amati garis putih.")
	if str(S["arah"]) != "bak":
		return _tolak("Air akan kembali ke C02. Putar roda ke KE BAK dulu. " + _arahan("T21"), ["ke_bak"])
	S["tahap_pompa"] = "menguras"
	_t_kuras = 0.0
	return _ok("Motor bergerak. Arah dikunci. Permukaan air mulai turun.")


func _h_garis(a: String, ctx: Dictionary) -> Dictionary:
	var t: String = str(S["tahap_pompa"])
	var ti: int = _SV.TAHAP_POMPA.find(t)
	if a == "amati":
		if ti < 3:
			return _sudah("Pompa belum menyala.")
		return _sudah(_teks_tahap_pompa())
	if ti >= 4:
		return _sudah("Air sudah mencapai garis putih.")
	if t != "menguras":
		return _tolak("Pompa belum menguras. " + _arahan("T22"))
	if not (bool(ctx.get("dunia", false)) or _t_kuras >= T_KURAS):
		return _tolak("Air belum mencapai garis putih. Tunggu dan amati.")
	return _sensor_garis_putih()


func _sensor_garis_putih() -> Dictionary:
	S["tahap_pompa"] = "garis_putih"
	S["air"] = 1
	S["tekanan"] = 1
	_cp_minta("CP5B")
	_ev("takarir", ["Dudukan pompa bergetar", Vector3.ZERO, "bunyi"])
	return _ok("TEKANAN TERTAHAN. Dua jalur pelepas tersedia: panel atas atau tuas bawah.")


func _h_lepas(a: String) -> Dictionary:
	var t: String = str(S["tahap_pompa"])
	var ti: int = _SV.TAHAP_POMPA.find(t)
	if ti >= 5:
		return _sudah("TEKANAN LEPAS. Satu pelepas sudah cukup.")
	if ti < 4:
		return _tolak("Tekanan belum tertahan. " + _arahan("T23"))
	var siku: Array = S["siku"]
	match a:
		"siku1", "siku2":
			var i: int = 0 if a == "siku1" else 1
			siku[i] = 1 - int(siku[i])
			return _ok("Siku %d diputar." % (i + 1))
		"contoh":
			if int(S["bypass_gagal"]) < 2:
				return _tolak("Contoh putaran muncul setelah dua kali gagal.")
			return _sudah("Contoh: siku pertama dari kiri ke atas, siku kedua dari bawah ke kanan.")
		"uap_kena":
			return _sudah("Terkena uap. Kamu kembali ke bibir aman terakhir tanpa kehilangan kemajuan.")
		"bypass":
			if int(siku[0]) != 1 or int(siku[1]) != 1:
				S["bypass_gagal"] = int(S["bypass_gagal"]) + 1
				var pertama: String = "Siku pertama belum menyambung dari kiri ke atas." if int(siku[0]) != 1 else "Siku kedua belum menyambung dari bawah ke kanan."
				var pil: Array = ["contoh"] if int(S["bypass_gagal"]) >= 2 else []
				return _tolak("Bypass gagal. " + pertama, pil, true)
			return _lepas_tekanan("atas")
		"tuas":
			return _lepas_tekanan("bawah")
	return _tolak("Aksi tidak dikenal.")


func _lepas_tekanan(metode: String) -> Dictionary:
	S["tahap_pompa"] = "tekanan_lepas"
	S["tekanan"] = 0
	S["pelepas"] = metode
	_t_surut = 0.0
	return _ok("TEKANAN LEPAS, uap mati, air turun lagi.")


func _h_segel(a: String, ctx: Dictionary) -> Dictionary:
	if str(S["segel_c02"]) == "terbuka":
		return _sudah("C02 sudah terbuka dan kering.")
	var ti: int = _SV.TAHAP_POMPA.find(str(S["tahap_pompa"]))
	if a == "periksa":
		if ti < 5:
			return _sudah("BEDA TEKANAN belum nol. Kunci menahan sekat.")
		return _sudah("Menunggu air rendah dan ambang kosong. Kunci membuka sendiri.")
	if ti < 5:
		return _tolak("Tekanan belum dilepas. " + _arahan("T24"))
	if int(S["air"]) != 0 or int(S["tekanan"]) != 0:
		return _tolak("Air masih turun. Tunggu indikator BEDA TEKANAN NOL.")
	if not ambang_bebas or bool(ctx.get("ambang_terhalang", false)):
		return _tolak("Ambang terhalang. Tahap dipertahankan; sensor pembuka aktif lagi saat ambang kosong.")
	return _buka_c02()


func _buka_c02() -> Dictionary:
	S["segel_c02"] = "terbuka"
	S["tahap_pompa"] = "kering"
	S["penghantam_tahap"] = "terowongan"
	_set_kondisi(4)
	_tambah_jurnal("J14")
	_cp_minta("CP6")
	return _ok("Air rendah dan tekanan nol membuka kedua ujung. J14 tersimpan.")


func _coba_buka_c02() -> void:
	if str(S["tahap_pompa"]) == "tekanan_lepas" and int(S["air"]) == 0 and int(S["tekanan"]) == 0 and ambang_bebas and str(S["segel_c02"]) != "terbuka":
		_internal("buka_c02", _buka_c02)


func _h_kamera() -> Dictionary:
	if kondisi < 4:
		return _butuh("T25")
	if bool(S["kamera"]):
		return _sudah("J15 sudah tersimpan.")
	S["kamera"] = true
	_tambah_jurnal("J15")
	return _ok("J15 tersimpan. Denah menunjukkan letak panel, palka dan kait peti 2.")


# =====================================================================================
#  Bab 5 · Hanggar dan kabin
# =====================================================================================

func _h_c03_ambang(a: String) -> Dictionary:
	if kondisi < 4:
		return _butuh("T25")
	var ubah: bool = false
	if not bool(S["kamera"]):
		S["kamera"] = true
		_tambah_jurnal("J15")
		ubah = true
	if not bool(S["c03_masuk"]):
		S["c03_masuk"] = true
		ubah = true
	if a == "ceruk_barat" and not bool(S["c05_dibuka"]):
		S["c05_dibuka"] = true
		S["penghantam_tahap"] = "galeri"
		ubah = true
		_ev("takarir", ["Dua baut jatuh. Pintu C05 melengkung", Vector3.ZERO, "bunyi"])
	if not ubah:
		return _sudah("")
	return _ok("")


func _h_pasang_aktuator() -> Dictionary:
	var b: Dictionary = S["barang"]
	if kondisi < 4:
		return _butuh("T25")
	if str(b["aktuator"]) == "C03_soket":
		return _sudah("Aktuator sudah terpasang pada soket.")
	if str(b["aktuator"]) != "dibawa":
		return _butuh("T18")
	if not bool(S["kamera"]):
		S["kamera"] = true
		_tambah_jurnal("J15")
	S["c03_masuk"] = true
	_ambil_barang("aktuator", "C03_soket")
	return _ok("Lampu motor menyala. Pegangan rel kini aktif.")


func _h_rel(ctx: Dictionary) -> Dictionary:
	if str(S["barang"]["aktuator"]) != "C03_soket":
		return _butuh("T27")
	if str(S["rel"]) == "maju":
		return _sudah("Rel sudah menutup tengah. Palka terbuka.")
	if _rel_timer > 0.0:
		return _tolak("Rel sedang bergerak. Jauhi garis belang.")
	if rel_terhalang or bool(ctx.get("penghalang", false)):
		return _tolak("Zona rel terhalang. Tarik perhatian ke sisi luar lalu coba lagi. Aktuator tetap terpasang.", ["coba_lagi"])
	_rel_timer = T_REL
	return _ok("Rel mulai bergerak. Garis belang menandai zona sapuan.", false)


func rel_tiba() -> Dictionary:
	if _rel_timer <= 0.0:
		return _sudah("")
	_rel_timer = 0.0
	return _internal("rel_tiba", _selesai_rel)


func _selesai_rel() -> Dictionary:
	if rel_terhalang:
		_ev("toast", ["Zona rel terhalang. Tarik perhatian ke sisi luar lalu coba lagi.", "peringatan"])
		return _tolak("Zona rel terhalang.", ["coba_lagi"])
	S["rel"] = "maju"
	S["palka"] = "terbuka"
	_cp_minta("CP7")
	_ev("takarir", ["Rel transfer menutup tengah", Vector3.ZERO, "mesin"])
	return _ok("Rel transfer menutup tengah. Palka terbuka untuk akses. Gerbang laut masih tertutup.")


func rel_gagal() -> void:
	if _rel_timer > 0.0:
		_rel_timer = 0.0
		catat("rel_gagal", {})
		_ev("toast", ["Rel berhenti: zona terhalang. Coba lagi.", "peringatan"])
		_lepas_ev()


func _h_kait() -> Dictionary:
	if kondisi < 4:
		return _butuh("T25")
	if str(S["kait"]) == "bebas":
		return _sudah("KAIT BEBAS. Kunci koper di kabin.")
	S["kait"] = "bebas"
	S["niat_kembali"] = false
	return _ok("Lengan rak terbuka. Kait bebas. Koper masih harus dikunci di kabin.")


func _h_palka() -> Dictionary:
	if str(S["rel"]) != "maju":
		if str(S["barang"]["aktuator"]) == "C03_soket":
			return _butuh("T28")
		return _butuh("T27")
	if bool(S["di_kabin"]):
		return _sudah("Kamu sudah di kabin NADIR-2.")
	S["di_kabin"] = true
	S["kabin_pernah"] = true
	S["niat_kembali"] = false
	_tambah_jurnal("J16")
	_cp_minta("CP8")
	var kait: String = "Kait macet" if str(S["kait"]) == "macet" else ("Koper terkunci" if str(S["rak"]) == "terkunci" else "Kait bebas • Kunci koper di rak kabin")
	return _ok("%s. Belum berangkat." % kait)


func _h_keluar() -> Dictionary:
	if not bool(S["di_kabin"]):
		return _sudah("")
	S["di_kabin"] = false
	if _dialog != "":
		_dialog = ""
		_dialog_token = 0
		_ev("dialog_berubah", ["", 0])
	return _ok("Kamu keluar dari kabin. Palka belum disegel.")


## Ambang kabin (sisi lambung C04): masuk lagi sesudah keluar. Pertama kali masuk sudah dicatat C03_PALKA.
func _h_ambang_c04() -> Dictionary:
	if not bool(S["kabin_pernah"]):
		return _butuh("T29")
	if bool(S["di_kabin"]):
		return _sudah("Kamu sudah di kabin NADIR-2.")
	S["di_kabin"] = true
	S["niat_kembali"] = false
	_cp_minta("CP8")
	return _ok("Kamu masuk kabin NADIR-2.")


func _butuh_kabin() -> Dictionary:
	if not bool(S["di_kabin"]):
		return _tolak("Masuk ke kabin NADIR-2 dulu. " + _arahan("T29"))
	return {}


func _h_rak(a: String) -> Dictionary:
	var k: Dictionary = _butuh_kabin()
	if not k.is_empty():
		return k
	if a == "kembali_peti":
		if str(S["kait"]) == "bebas":
			return _sudah("Kait sudah bebas. Kunci koper di rak kabin.")
		if bool(S["niat_kembali"]):
			return _sudah("Rute ke peti 2 sudah disorot.")
		S["niat_kembali"] = true
		return _ok("Rute ke peti 2 disorot. Kamu masih bisa kembali ke kabin.")
	return _buka_dialog("darurat")


func _h_kunci(a: String) -> Dictionary:
	var k: Dictionary = _butuh_kabin()
	if not k.is_empty():
		return k
	if a == "tinjau_darurat":
		return _buka_dialog("darurat")
	if str(S["rak"]) == "terkunci":
		return _sudah("Koper sudah terkunci di rak.")
	if str(S["kait"]) != "bebas":
		return _tolak("Kait masih macet. " + _arahan("T31"))
	if str(S["barang"]["koper"]) != "dibawa":
		return _tolak("Koper tidak ada di tanganmu.")
	_ambil_barang("koper", "C04_rak")
	S["rak"] = "terkunci"
	_cp_minta("CP8")
	_dialog = ""
	_ev("dialog_berubah", ["", 0])
	_ev("takarir", ["Kait koper tertutup", Vector3.ZERO, "mesin"])
	return _ok("Dua kait tertutup dan dua tanda kunci muncul.")


func _buka_dialog(jenis: String) -> Dictionary:
	if str(S["rak"]) == "terkunci" and jenis == "darurat":
		return _tolak("Koper sudah terkunci. " + _arahan("T33"))
	if str(S["rel"]) != "maju":
		return _tolak("Rel belum lepas. " + _arahan("T28"))
	if jenis == "luncur" and str(S["rak"]) != "terkunci":
		return _tolak("Koper belum terkunci. " + _arahan("T32"))
	_dialog_token = (randi() & 0x7fffffff) + 1
	_dialog = jenis
	var baru_j: bool = false
	if jenis == "darurat":
		baru_j = _tambah_jurnal("J17")
	_ev("dialog_berubah", [jenis, _dialog_token])
	var h: Dictionary = _ok("Konsekuensi ditampilkan. Fokus awal: Batal.", baru_j, ["batal", "luncurkan_tanpa_pengikat" if jenis == "darurat" else "konfirmasi"])
	h["token"] = _dialog_token
	h["fokus_awal"] = "batal"
	h["dialog"] = jenis
	return h


func _h_luncur(a: String, ctx: Dictionary) -> Dictionary:
	var k: Dictionary = _butuh_kabin()
	if not k.is_empty():
		return k
	match a:
		"luncurkan":
			if not bool(ctx.get("langsung", false)):
				return _buka_dialog("luncur")
			if str(S["rel"]) != "maju":
				return _tolak("Rel belum lepas. " + _arahan("T28"))
			if str(S["rak"]) != "terkunci":
				return _tolak("Koper belum terkunci. " + _arahan("T32"))
			return _selesaikan_akhir("E01")
		"batal":
			return _tutup_dialog()
		"konfirmasi":
			if _dialog != "luncur" or int(ctx.get("token", -1)) != _dialog_token:
				return _tolak("Tidak ada konfirmasi luncur yang menunggu. Pilih Tutup palka dan luncurkan dulu.")
			if str(S["rak"]) != "terkunci":
				return _tolak("Koper belum terkunci. " + _arahan("T32"))
			return _selesaikan_akhir("E01")
	return _tolak("Aksi tidak dikenal.")


func _h_darurat(a: String, ctx: Dictionary) -> Dictionary:
	var k: Dictionary = _butuh_kabin()
	if not k.is_empty():
		return k
	if a == "batal":
		return _tutup_dialog()
	if _dialog != "darurat" or int(ctx.get("token", -1)) != _dialog_token:
		return _tolak("Layar konfirmasi darurat belum dibuka. Tinjau keberangkatan darurat dulu.", ["tinjau_darurat"])
	if str(S["rak"]) == "terkunci":
		return _tolak("Koper sudah terkunci. " + _arahan("T33"))
	if not ("J17" in (S["jurnal"] as Array)):
		return _tolak("Baca peringatan J17 dulu.")
	return _selesaikan_akhir("E02")


func _tutup_dialog() -> Dictionary:
	if _dialog == "":
		return _sudah("Tidak ada lapisan yang terbuka.")
	_dialog = ""
	_dialog_token = 0
	_ev("dialog_berubah", ["", 0])
	return _sudah("Batal. Kembali ke kabin dengan semua barang.")


## Hilang fokus aplikasi: tutup konfirmasi, bersihkan antrean. Tidak pernah mengonfirmasi apa pun.
func hilang_fokus() -> void:
	if _dialog != "":
		_dialog = ""
		_dialog_token = 0
		dialog_berubah.emit("", 0)
	_antri = {}
	_hak = ""
	catat("hilang_fokus", {})
	_segarkan_tujuan()
	_lepas_ev()


func dialog_aktif() -> String:
	return _dialog


func _selesaikan_akhir(id: String) -> Dictionary:
	var e03: bool = surat_lengkap()
	var jr: Array = (S["jurnal"] as Array).duplicate()
	jr.append(id)
	if e03:
		jr.append("E03")
	var lap: Dictionary = {
		"trip_id": trip_id, "percobaan": int(S["percobaan"]), "akhir": id,
		"koper_terkunci": str(S["rak"]) == "terkunci", "jurnal": jr, "e03": e03,
		"revisi": revisi + 1, "mode": mode, "cp": cp,
	}
	var putus: String = sim_putus_laporan
	sim_putus_laporan = ""
	var r: Dictionary = _SV.tulis_laporan(slot_aktif, lap, putus)
	terakhir_simpan = r
	terakhir_simpan_ok = bool(r["ok"])
	if not r["ok"]:
		simpan_gagal.emit(str(r["pesan"]))
		catat("laporan_gagal", {"sebab": str(r.get("sebab", ""))})
		return _tolak(str(r["pesan"]), ["coba_lagi", "batal"])
	S["akhir"] = id
	_tambah_jurnal(id)
	if e03:
		S["akhir_tambahan"] = "E03"
		_tambah_jurnal("E03")
	_dialog = ""
	_dialog_token = 0
	laporan_tertunda = lap
	_ev("dialog_berubah", ["", 0])
	_ev("akhir", [id])
	if e03:
		_ev("akhir", ["E03"])
	return _ok("Laporan akhir tersimpan. %s%s" % [id, " lalu E03" if e03 else ""])


# =====================================================================================
#  Pemukul hanggar (siklus K-2 C03) dan perintah antrean
# =====================================================================================

func _h_pemukul(a: String) -> Dictionary:
	if kondisi < 4:
		return _tolak("Pemukul hanggar belum dapat dicapai. " + _arahan("T25"))
	var tahap: String = str(_k2["tahap"])
	if tahap != "SIAP":
		return _tolak("Pemukul %s%s." % [tahap, (" • %.0f detik" % ceilf(float(_k2["sisa"]))) if tahap != "MENUJU" else ""])
	var ph: String = str((S["slot"] as Dictionary).get("C03-03", "belum"))
	if ph != "hadir":
		return _sudah("Pemukul %s berdenyut dua kali. Tidak ada yang menanggapi." % a)
	if penghantam_menerjang:
		if _antri.is_empty():
			_antri = {"jenis": "c03", "sisi": a}
		return _ok("Menunggu lintasan bebas.", false)
	_mulai_k2c03(a)
	return _ok("Pemukul %s berdenyut dua kali. MENUJU." % a, false)


func _mulai_k2c03(sisi: String) -> void:
	_k2 = {"tahap": "MENUJU", "sisi": sisi, "sisa": 0.0, "menuju": k2_menuju_detik}
	k2_c03_berubah.emit("MENUJU", sisi, 0.0)
	_ev("takarir", ["Benturan di pemukul yang aktif", Vector3.ZERO, "bunyi"])
	_lepas_ev()


func k2_tiba() -> void:
	if str(_k2["tahap"]) == "MENUJU":
		_k2["tahap"] = "TERPIKAT"
		_k2["sisa"] = T_TERPIKAT
		k2_c03_berubah.emit("TERPIKAT", str(_k2["sisi"]), T_TERPIKAT)


func k2_gagal() -> void:
	if str(_k2["tahap"]) in ["MENUJU", "TERPIKAT"]:
		catat("k2_c03_gagal_rute", {"sisi": _k2["sisi"]})
		_k2 = {"tahap": "SIAP", "sisi": "", "sisa": 0.0, "menuju": 0.0}
		k2_c03_berubah.emit("SIAP", "", 0.0)


func k2_c03_status() -> Dictionary:
	return _k2.duplicate()


func k2_jendela_sisa() -> float:
	return _k2b01


func terjangan_selesai() -> void:
	penyelam_menerjang = false
	penghantam_menerjang = false
	_proses_antri()


func _proses_antri() -> void:
	if _antri.is_empty() or _mati_flag:
		_antri = {}
		return
	var q: Dictionary = _antri
	_antri = {}
	if str(q["jenis"]) == "lab":
		if penyelam_menerjang or bool(S["jatah_b03"]) or not _penyelam_hidup():
			return
		_internal("pengalihan_antri", _pakai_jatah_b03)
	elif str(q["jenis"]) == "c03":
		if penghantam_menerjang or str(_k2["tahap"]) != "SIAP":
			return
		if str((S["slot"] as Dictionary).get("C03-03", "belum")) != "hadir":
			return
		_mulai_k2c03(str(q["sisi"]))


# =====================================================================================
#  Waktu
# =====================================================================================

## Siklus C03 dibaca dari pengelola ancaman (pemilik tunggal waktu K-2): tidak ada penghitung ganda di sesi.
func _cermin_k2() -> void:
	var st: Dictionary = pemilik_ancaman.call("status_k2")
	var fase: String = str(st.get("c03_fase", "SIAP"))
	var sisa: float = float(st.get("c03_sisa", 0.0))
	var tahap: String = str(_k2["tahap"])
	if fase == "SIAP":
		_k2 = {"tahap": "SIAP", "sisi": "", "sisa": 0.0, "menuju": 0.0}
		k2_c03_berubah.emit("SIAP", "", 0.0)
		_proses_antri()
	elif fase == "PULIH" and tahap == "TERPIKAT":
		_k2["tahap"] = "PULIH"
		_k2["sisa"] = sisa
		k2_c03_berubah.emit("PULIH", str(_k2["sisi"]), sisa)
	elif fase == tahap:
		_k2["sisa"] = sisa


## Titik dunia (pintu/tangga/sasaran yang bisa dicapai) untuk penanda arah UI; null bila dunia belum menyediakan.
func penanda_tujuan() -> Variant:
	if tujuan_id == "" or not penyedia_penanda.is_valid():
		return null
	var v: Variant = penyedia_penanda.call(tujuan_id)
	if v is Vector3 and (v as Vector3) != Vector3.INF:
		return v
	return null


func tick(delta: float) -> void:
	if dijeda or _mati_flag or str(S["akhir"]) != "":
		return
	_lindung = maxf(0.0, _lindung - delta)
	_idle += delta
	if not _petunjuk_tampil and _idle >= T_PETUNJUK and tujuan_id != "":
		_petunjuk_tampil = true
		toast.emit("Butuh petunjuk? Buka tombol Tujuan.", "petunjuk")
	if _k2b01 > 0.0:
		_k2b01 = maxf(0.0, _k2b01 - delta)
	# siklus pemukul C03
	var tahap: String = str(_k2["tahap"])
	if tahap == "MENUJU" and k2_otomatis_tiba:
		_k2["menuju"] = float(_k2["menuju"]) - delta
		if float(_k2["menuju"]) <= 0.0:
			k2_tiba()
	elif (tahap == "TERPIKAT" or tahap == "PULIH") and pemilik_ancaman != null and pemilik_ancaman.has_method("status_k2"):
		_cermin_k2()
	elif tahap == "TERPIKAT":
		_k2["sisa"] = float(_k2["sisa"]) - delta
		if float(_k2["sisa"]) <= 0.0:
			_k2["tahap"] = "PULIH"
			_k2["sisa"] = T_PULIH
			k2_c03_berubah.emit("PULIH", str(_k2["sisi"]), T_PULIH)
	elif tahap == "PULIH":
		_k2["sisa"] = float(_k2["sisa"]) - delta
		if float(_k2["sisa"]) <= 0.0:
			_k2 = {"tahap": "SIAP", "sisi": "", "sisa": 0.0, "menuju": 0.0}
			k2_c03_berubah.emit("SIAP", "", 0.0)
			_proses_antri()
	# rel
	if _rel_timer > 0.0:
		_rel_timer -= delta
		if _rel_timer <= 0.0:
			_rel_timer = 0.0
			_internal("rel_selesai", _selesai_rel)
	# mesin pompa dari status
	if otomatis_mesin:
		var t: String = str(S["tahap_pompa"])
		if t == "menguras":
			_t_kuras += delta
			if _t_kuras >= T_KURAS * 0.5 and int(S["air"]) == 3:
				_internal("air_turun", _t_set.bind("air", 2))
			if _t_kuras >= T_KURAS:
				_internal("sensor_garis", _sensor_garis_putih)
		elif t == "tekanan_lepas":
			if int(S["air"]) == 1:
				_t_surut += delta
				if _t_surut >= T_SURUT:
					_internal("air_rendah", _t_set.bind("air", 0))
			if int(S["air"]) == 0:
				_coba_buka_c02()


# =====================================================================================
#  HP, cedera, mode, kematian
# =====================================================================================

## Cedera dalam HP untuk jenis makhluk pada mode berjalan (Cerita separuh).
func cedera_untuk(jenis: String) -> float:
	var p: float = float(CEDERA_PERSEN.get(jenis, 0.0))
	if mode == 0:
		p *= 0.5
	return hp_max * p


func batas_aktif() -> int:
	return NV2Data.AKTIF_MODE[mode]


func batas_mengejar() -> int:
	return NV2Data.KEJAR_MODE[mode]


## jumlah <= 0 dan sumber = jenis makhluk -> pakai tabel cedera. id_serang mencegah korban terkena dua kali.
func terima_kerusakan(jumlah: float, sumber: String, id_serang: String = "") -> bool:
	if _mati_flag or str(S["akhir"]) != "":
		return false
	if id_serang != "":
		if _serang_tercatat.has(id_serang):
			return false
	if _lindung > 0.0:
		return false
	var d: float = jumlah
	if d <= 0.0:
		d = cedera_untuk(sumber)
	if d <= 0.0:
		return false
	if id_serang != "":
		_serang_tercatat[id_serang] = true
	hp = maxf(0.0, hp - d)
	_lindung = T_LINDUNG_BIASA
	hp_berubah.emit(hp)
	catat("kerusakan", {"jumlah": d, "sumber": sumber, "hp": hp, "id": id_serang})
	if hp <= 0.0:
		_matikan(sumber)
	return true


func matikan(sumber: String = "uji") -> void:
	if _mati_flag:
		return
	hp = 0.0
	hp_berubah.emit(hp)
	_matikan(sumber)


func _matikan(sumber: String) -> void:
	_mati_flag = true
	_mati_id += 1
	_batal_tertunda()
	catat("mati", {"sumber": sumber})
	mati.emit()


func sedang_mati() -> bool:
	return _mati_flag


## Batalkan semua yang tertunda dari sesi lama: perintah umpan, hak serang, dialog, gerak rel, hasil sinyal.
func _batal_tertunda() -> void:
	_antri = {}
	_hak = ""
	_dialog = ""
	_dialog_token = 0
	_rel_timer = 0.0
	_k2 = {"tahap": "SIAP", "sisi": "", "sisa": 0.0, "menuju": 0.0}
	_k2b01 = 0.0
	_cache_pesan.clear()
	_antre.clear()
	penyelam_menerjang = false
	penghantam_menerjang = false
	_mengejar.clear()


## Muat ulang dari titik aman terbaru setelah mati. HP minimal 60%, tanpa menambah peluru/perban. Sekali per kematian.
func pulih_setelah_mati() -> Dictionary:
	if not _mati_flag:
		return {"ok": true, "ulang": true, "pesan": "Tidak ada kematian yang menunggu."}
	var mid: int = _mati_id
	var peluru_mem: int = peluru
	var perban_mem: int = perban
	var r: Dictionary = muat(slot_aktif)
	if not bool(r.get("ok", false)):
		return r
	_mati_id = mid
	if mid != _pulih_selesai:
		_pulih_selesai = mid
		hp = maxf(hp, hp_max * (PULIH_MATI_MIN if kampanye == null else (0.8 if int(mode) == 2 else 1.0)))
		peluru = mini(peluru, peluru_mem)
		perban = mini(perban, perban_mem)
		hp_berubah.emit(hp)
	r["hp"] = hp
	return r


func pakai_perban() -> Dictionary:
	if _mati_flag:
		return _tolak("Pemain sudah gugur.")
	if hp >= hp_max - 0.001:
		return _tolak("HP sudah penuh. Perban tidak dipakai.")
	if perban <= 0:
		return _tolak("Tidak ada perban.")
	perban -= 1
	hp = minf(hp_max, hp + hp_max * PERBAN_PULIH)
	revisi += 1
	hp_berubah.emit(hp)
	_simpan_internal(true)
	return _ok("HP pulih 40%%. Sisa perban %d." % perban)


func pakai_peluru(n: int = 1) -> bool:
	if opsi_tanpa_senjata or peluru < n or _mati_flag:
		return false
	peluru -= n
	return true


# =====================================================================================
#  Ancaman (NV2 10, 15): jatah, izin, penarikan penjaga
# =====================================================================================

func status_slot(id: String) -> String:
	return str((S["slot"] as Dictionary).get(id, "belum"))


func slot_mode() -> Array:
	return NV2Data.slot_untuk_mode(mode)


func jumlah_aktif() -> int:
	var n: int = 0
	for id in (S["slot"] as Dictionary).keys():
		if str(S["slot"][id]) in ["hadir", "mundur"]:
			n += 1
	return n


func jumlah_mengejar() -> int:
	var n: int = 0
	for id in _mengejar.keys():
		if bool(_mengejar[id]) and str((S["slot"] as Dictionary).get(id, "belum")) == "hadir":
			n += 1
	return n


func set_mengejar(id: String, ya: bool) -> bool:
	if ya and not bool(_mengejar.get(id, false)) and jumlah_mengejar() >= batas_mengejar():
		return false
	_mengejar[id] = ya
	return true


func minta_hak_serang(id: String) -> bool:
	if _mati_flag or (_hak != "" and _hak != id):
		return false
	_hak = id
	return true


func lepas_hak_serang(id: String) -> void:
	if _hak == id:
		_hak = ""


func pemegang_hak_serang() -> String:
	return _hak


func _pemicu_ok(p: String) -> bool:
	var b: Dictionary = S["barang"]
	match p:
		"POS_DILEWATI": return bool(S["pos"])
		"INSIDEN_SELESAI": return bool(S["insiden"]) and _lindung <= 0.0
		"SIMPANG_DITINGGALKAN": return bool(S["simpang_ditinggalkan"]) and not bool(S["ditandai"])
		"KAPAL_DITANDAI": return bool(S["ditandai"])
		"LORONG_DIMASUKI": return bool(S["lorong"])
		"CERUK_DILEWATI": return bool(S["ceruk"])
		"BENGKEL_TERLIHAT": return bool(S["ab"])
		"BARANG_PERTAMA": return str(b["modul"]) != "B01_rak" or str(b["roda"]) != "B01_rak"
		"MODUL_TERPASANG": return str(b["modul"]) == "B02_soket"
		"DAYA_AKTIF": return bool(S["daya_dialirkan"]) and _k2b01 <= 0.0
		"GALERI_AMAN": return bool(S["galeri"])
		"LAB_DILALUI": return bool(S["lab_dilalui"])
		"JEJAK_SATU": return jejak_jumlah() >= 1
		"JEJAK_DUA": return jejak_jumlah() >= 2
		"JEJAK_TIGA": return jejak_jumlah() >= 3
		"KOPER_DIAMBIL": return str(b["koper"]) != "B04_dudukan"
		"GUDANG_DIMASUKI": return bool(S["gudang"])
		"AKTUATOR_DIAMBIL": return str(b["aktuator"]) != "B05_dudukan"
		"KAMERA_MUAT": return kondisi >= 4
		"PINTU_BERAT": return bool(S["c05_dibuka"])
	return false


## "" = boleh hadir sekarang; selain itu alasan penundaan (untuk catatan uji).
func alasan_ancaman(id: String) -> String:
	var sl: Dictionary = NV2Data.slot_by_id(id)
	if sl.is_empty():
		return "slot tidak dikenal"
	if NV2Data.peringkat_mulai(str(sl["mulai"])) > mode:
		return "tidak ada pada mode ini"
	var st: String = status_slot(id)
	if st in ["mati", "selesai"]:
		return "sudah " + st
	if st in ["hadir", "mundur"]:
		return "sudah hadir"
	if _mati_flag or str(S["akhir"]) != "":
		return "sesi tidak aktif"
	var sp: Dictionary = NV2Data.muat()["spawn"]
	var aman: Array = (sp.get("pengecualian", {}) as Dictionary).get("aman", [])
	if str(sl["sektor"]) in aman:
		return "sektor aman"
	if bool(S["di_kabin"]) or bool(S["kabin_pernah"]):
		if str(sl["jenis"]) != "Penghantam" or bool(S["di_kabin"]):
			return "setelah kabin tidak ada penjaga baru"
	if not _pemicu_ok(str(sl["pemicu"])):
		return "pemicu %s belum terpenuhi" % str(sl["pemicu"])
	var aktif: int = jumlah_aktif()
	if aktif >= batas_aktif():
		return "batas aktif %d tercapai" % batas_aktif()
	# Penghantam: hanya satu, dan hanya bila penjaga kecil sudah ditarik/dinonaktifkan
	var ada_penghantam: bool = false
	for oid in (S["slot"] as Dictionary).keys():
		if str(S["slot"][oid]) in ["hadir", "mundur"] and str(NV2Data.slot_by_id(str(oid)).get("jenis", "")) == "Penghantam":
			ada_penghantam = true
	if ada_penghantam:
		return "Penghantam aktif: tidak ada makhluk lain yang boleh hadir"
	if str(sl["jenis"]) == "Penghantam":
		if aktif > 0:
			return "penjaga kecil C03 belum ditarik"
	return ""


func ancaman_diizinkan(id_slot: String) -> bool:
	return alasan_ancaman(id_slot) == ""


const _ALIH_SLOT := {
	"belum": ["menunggu", "hadir", "selesai"],
	"menunggu": ["hadir", "selesai"],
	"hadir": ["mundur", "mati", "selesai"],
	"mundur": ["selesai", "mati"],
	"mati": [], "selesai": [],
}


## Catat perubahan status slot (transaksi tersimpan). Mengembalikan false bila tidak sah.
func tandai_slot(id: String, status: String) -> bool:
	var sl: Dictionary = NV2Data.slot_by_id(id)
	if sl.is_empty() or not (status in _SV.STATUS_SLOT):
		return false
	var lama: String = status_slot(id)
	if not (status in (_ALIH_SLOT[lama] as Array)):
		catat("slot_ditolak", {"id": id, "dari": lama, "ke": status})
		return false
	if status == "hadir":
		var a: String = alasan_ancaman(id)
		if a != "":
			catat("slot_ditunda", {"id": id, "alasan": a})
			return false
	if NV2Data.peringkat_mulai(str(sl["mulai"])) > mode:
		return false
	var h: Dictionary = _internal("slot", _t_slot.bind(id, status))
	slot_berubah.emit(id, status)
	if status in ["mati", "selesai"]:
		_mengejar.erase(id)
		if _hak == id:
			_hak = ""
	return bool(h.get("ok", false))


func _t_slot(id: String, status: String) -> Dictionary:
	(S["slot"] as Dictionary)[id] = status
	return _ok("", true)


## Tarik penjaga kecil C03 sebelum Penghantam aktif. Mengembalikan jumlah yang diperintah mundur.
func tarik_penjaga_c03() -> int:
	var n: int = 0
	for id in ["C03-01", "C03-02"]:
		if status_slot(id) == "hadir":
			if tandai_slot(id, "mundur"):
				n += 1
	return n


func penjaga_c03_bebas() -> bool:
	for id in ["C03-01", "C03-02"]:
		if status_slot(id) in ["hadir", "mundur"]:
			return false
	return true
