extends Node
## Pengikat interaksi dunia NV2 (pekerja WORLD): setiap penanda `I_<titik>` di `Marcadores/NV2` menjadi zona fokus.
## Menghitung fokus pemain (jarak, pandangan, garis lurus), menampilkan prompt aksi dari `interaksi_nv2.json`, melaporkan
## jangkauan/penghalang ke `NV2Session.minta_interaksi(titik, aksi, ctx)` dan menampilkan umpan balik lewat toast sesi.
## Satu tekan = satu permintaan: tombol tahan tidak mengulang, dua masukan serentak digabung, klik basi (sesi lama) ditolak.

signal fokus_berubah(titik: String)
signal interaksi_selesai(titik: String, aksi: String, hasil: Dictionary)

const TandaRef = preload("res://scripts/game/tanda_interaksi.gd")
const NV2MechRuntimeRef = preload("res://scripts/nv2/world/mech_runtime.gd")
const KAKI := 1.05
## titik yang berjalan otomatis saat pemain memasuki zona (ambang, turun tangga, mengamati): tanpa tombol
const OTOMATIS := ["A03_PILAR", "A05A_AMBANG", "AB_BAWAH", "B03_GALERI", "B04_AMBANG", "B05_AMBANG", "BC_BORDES",
	"C01_CATWALK", "C01_GARIS", "C03_AMBANG", "C04_AMBANG"]
## titik tanpa penanda I_ di peta: zona turunan dari penanda lain (jalan sementara sampai peta menyediakan; lihat KONFLIK "Permintaan INT-GAME")
## titik -> [penanda sumber, radius, arah pandang (offset dari posisi, atau ZERO = pakai yaw penanda)]
const TURUNAN := {"BC_BORDES": ["CP5", 2.2, ""], "C04_KELUAR": ["ST_C04_KABIN_MASUK", 0.6, ""],
	"C03_AMBANG": ["ST_C03_CERUK_BARAT", 2.5, "ceruk_barat"], "C03_PEMUKUL": ["ST_K2_C03_TOMBOL_UTARA", 1.6, ""]}
## teks pilihan menu mengikuti catatan desain (NV2 16): kunci "TITIK:aksi"
const LABEL_AKSI := {
	"A02_BALAS:balas": "Balas ketukan", "A02_BALAS:lewat": "Lewat saja",
	"A03_PILAR:dekati": "Dekati simpang", "A03_SEKAT:tutup": "Tutup sekat", "A03_SEKAT:buka": "Buka sekat",
	"A03_SEKAT_JAUH:tutup": "Tutup sekat", "A03_SEKAT_JAUH:buka": "Buka sekat",
	"A04_SEKAT:tutup": "Tutup sekat", "A04_SEKAT:buka": "Buka sekat",
	"A04_KONTROL:tampilkan_kendaraan": "Tampilkan kendaraan tersedia", "A04_KONTROL:tandai_bengkel": "Tandai bengkel", "A04_KONTROL:tutup": "Tutup panel",
	"A05A_AMBANG:masuk": "Masuk lorong", "A05A_AMBANG:ceruk": "Periksa ceruk",
	"B01_LABEL:periksa": "Periksa label", "B01_LABEL:baca_balik": "Baca sisi balik kartu",
	"B02_PANEL:pintu": "Pintu lab (2 petak)", "B02_PANEL:k2": "Pemukul K-2", "B02_PANEL:lampu": "Lampu kerja",
	"B02_PANEL:tukar_k2": "Tukar ke pemukul", "B02_PANEL:tukar_lampu": "Tukar ke lampu", "B02_PANEL:lepas_k2": "Lepas pemukul",
	"B02_PANEL:lepas_lampu": "Lepas lampu", "B02_PANEL:reset": "Kosongkan panel", "B02_PANEL:alirkan": "Alirkan daya",
	"B03_SEKAT:putar": "Putar sekat", "B03_SEKAT:putar_a": "Lindungi tangki", "B03_SEKAT:putar_b": "Lindungi kaca sel",
	"B03_MOTOR:salin": "Salin pita motor", "B03_MOTOR:baca_ulang": "Baca ulang pita motor",
	"B03_TANGKI:salin": "Salin rekaman tangki", "B03_TANGKI:buka": "Buka pelindung rekaman",
	"B03_KACA:salin": "Salin rekaman K-2 dari sisi lab",
	"B04_JAM:pakai_stasiun": "Pakai jam stasiun", "B04_JAM:pertahankan_cetak": "Pertahankan jam cetak",
	"B04_JAM:tunjukkan_j06": "Tunjukkan pita motor", "B04_JAM:tunjukkan_j07": "Tunjukkan rekaman tangki", "B04_JAM:tunjukkan_j08": "Tunjukkan rekaman K-2",
	"B04_SEBAB:pompa": "Getaran pompa", "B04_SEBAB:k2": "Getaran K-2", "B04_SEBAB:terpandu": "Putar rekonstruksi terpandu",
	"B04_EKSPOR:salin": "Salin ke koper", "B04_EKSPOR:tinjau": "Tinjau ekspor",
	"C01_ALIRAN:ke_bak": "Putar ke KE BAK", "C01_ALIRAN:ke_lorong": "Putar ke KE LORONG", "C01_ALIRAN:uji": "Uji aliran",
	"C01_LEPAS:bypass": "Buka bypass", "C01_LEPAS:siku1": "Sambung siku 1", "C01_LEPAS:siku2": "Sambung siku 2",
	"C01_LEPAS:contoh": "Lihat contoh susunan", "C01_LEPAS:tuas": "Tarik tuas", "C01_LEPAS:uap_kena": "Terkena uap",
	"C02_SEGEL:periksa": "Periksa indikator", "C02_SEGEL:sensor": "Sensor ambang",
	"C03_AMBANG:masuk": "Masuki hanggar", "C03_AMBANG:ceruk_barat": "Masuk ceruk barat",
	"C03_PEMUKUL:utara": "Ketuk pemukul utara", "C03_PEMUKUL:selatan": "Ketuk pemukul selatan",
	"C03_REL:tarik": "Tarik tuas rel", "C03_REL:coba_lagi": "Coba tarik lagi",
	"C04_RAK:kembali_peti": "Kembali ke peti 2", "C04_RAK:tinjau_darurat": "Tinjau keberangkatan darurat",
	"C04_KUNCI:kunci": "Kunci koper", "C04_KUNCI:tinjau_darurat": "Tinjau keberangkatan darurat",
	"C04_LUNCUR:luncurkan": "Tutup palka dan luncurkan",
	"C04_DARURAT:luncurkan_tanpa_pengikat": "Luncurkan tanpa pengikat", "C04_DARURAT:batal": "Batal",
}
## aksi bawaan titik otomatis (bila bukan yang pertama)
const AKSI_OTOMATIS := {"C01_GARIS": "amati"}
## titik yang harus ditahan (detik)
const TAHAN := {"C03_REL": 0.7, "C03_KAIT": 0.7, "C01_LEPAS": 0.0, "B03_SEKAT": 0.5}
## C01_LEPAS punya dua alat di tempat berbeda: aksi yang sah mengikuti meta `cara` penanda. "uap_kena" hanya laporan fisik dari runtime.
const AKSI_CARA := {
	"C01_LEPAS:atas": ["bypass", "siku1", "siku2", "contoh"],
	"C01_LEPAS:bawah": ["tuas"],
}
const PROMPT_CARA := {"C01_LEPAS:atas": "Sambung kedua siku lalu buka bypass.", "C01_LEPAS:bawah": "Tarik tuas pelepas tekanan."}
const AKSI_INTERNAL := ["C01_LEPAS:uap_kena"]
## titik dengan banyak aksi yang dipilih lewat menu (bukan otomatis); selain itu E menjalankan aksi pertama
const JEDA_MIN := 0.3
const MAKS_MENU := 9
const PROMPT_PENDUKUNG := {
	"A02_BALAS": "Balas ketukan atau lewat.", "A02_SURAT": "Baca surat.", "A03_UJI": "Uji dinding dok.",
	"A03_SEKAT": "Atur sekat jalur servis.", "A03_SEKAT_JAUH": "Atur sekat jalur servis.", "A03_KEMBALI": "Kembali ke simpang.", "A04_SEKAT": "Atur sekat ruang kontrol.",
	"A04_PERBAN": "Ambil perban.", "B01_LABEL": "Periksa label.", "B01_SAKELAR": "Uji K-2 dinding barat.",
	"B03_PULAU": "Lewati pulau alat.", "B03_SEKAT": "Putar sekat lab.", "B03_TRANSDUSER": "Alihkan lewat transduser.",
	"B05_SURAT": "Baca surat.", "B05_PERBAN": "Ambil perban.", "C03_PEMUKUL": "Ketuk pemukul.", "C04_KELUAR": "Keluar kabin.",
}

const Gaya = preload("res://scripts/ui/gaya_ui.gd")
var sesi: Node = null
var pemain: Node3D = null
var runtime: Node = null
var hud: Node = null
var k3: Node = null                      # dunia kampanye V3; memegang zona berkunci "K3:"
var zona: Dictionary = {}                # kunci (mis. "B01_MODUL_ALT") -> rekaman
var tak_dikenal: Array[String] = []      # marker I_* tanpa padanan di NV2Session.AKSI
var turunan_aktif: bool = true           # false: tanpa zona turunan (dunia uji kecil)
var zona_turunan: Array[String] = []     # titik yang zonanya dibuat dari penanda lain (peta tak punya I_<titik>)
var fokus: Dictionary = {}               # rekaman terpilih ({} bila tak ada)
var hasil_terakhir: Dictionary = {}
var jumlah_permintaan: int = 0           # permintaan yang benar-benar dikirim ke sesi (bukti uji)
var jumlah_ditolak_lokal: int = 0
var tombol_uji: bool = false             # uji: pengganti tombol interaksi
var pakai_input_nyata: bool = true
var menu_terbuka: bool = false

var _seq: int = 0
var _tombol_lalu: bool = false
var _tunggu_lepas: bool = false
var _tahan: float = 0.0
var _tahan_sesi_id: int = -1
var _frame_terakhir: int = -1
var _jeda_sampai: float = 0.0
var _jam: float = 0.0
var _auto_selesai: Dictionary = {}
var _auto_keluar: Dictionary = {}
var _menu_layer: CanvasLayer = null
var _menu_titik: String = ""
var _menu_aksi: Array = []
var _menu_sesi_id: int = -1
var tanda: Node3D = null         # tanda di atas benda yang bisa dipakai


# ================================================================== persiapan
func siapkan(sesi_: Node, akar: Node, pemain_: Node3D, runtime_: Node = null, hud_: Node = null, turunan: bool = true) -> void:
	turunan_aktif = turunan
	sesi = sesi_
	pemain = pemain_
	runtime = runtime_
	hud = hud_
	NV2Data.muat()
	_kumpulkan(akar)
	_buat_tanda()


func _kumpulkan(akar: Node) -> void:
	zona.clear()
	zona_turunan.clear()
	tak_dikenal.clear()
	var daftar: Array = []
	var nv2: Node = akar.get_node_or_null("Marcadores/NV2")
	if nv2 != null:
		for c in nv2.get_children():
			if c is Marker3D and String(c.name).begins_with("I_"):
				daftar.append(c)
	else:
		for n in akar.find_children("I_*", "Marker3D", true, false):
			daftar.append(n)
	for m in daftar:
		var kunci: String = String(m.name).substr(2)
		var titik: String = kunci
		if titik.ends_with("_ALT"):
			titik = titik.substr(0, titik.length() - 4)
		if not NV2Session.AKSI.has(titik):
			tak_dikenal.append(String(m.name))
			continue
		var pos: Vector3 = (m as Marker3D).global_position
		zona[kunci] = {
			"kunci": kunci, "titik": titik, "pos": pos, "marker": m,
			"stand": _v3(m.get_meta("stand", null), pos),
			"look": _v3(m.get_meta("look", null), pos),
			"radius": float(m.get_meta("radius", 1.6)), "room": str(m.get_meta("room", "")), "cara": str(m.get_meta("cara", "")),
		}
	_buat_turunan(akar)


# ================================================================== tanda di atas benda
func _buat_tanda() -> void:
	if tanda != null:
		tanda.queue_free()
	tanda = TandaRef.new()
	tanda.name = "Tanda"
	tanda.sumber = _sumber_tanda
	tanda.aktif = func() -> bool:
		return bool(_opsi_hud("tanda", true)) and pemain != null and is_instance_valid(pemain) and bool(pemain.get("alive")) and not bool(pemain.get("kunci_gerak")) and not menu_terbuka
	tanda.tenang = func() -> bool: return bool(_opsi_hud("kilat_kurang", false))
	tanda.teks_tombol = func() -> String:
		if hud == null or not is_instance_valid(hud) or not hud.has_method("_nama_tombol"):
			return "E"
		return "" if bool(hud.call("_sentuh_aktif")) else str(hud.call("_nama_tombol", "interaksi"))
	add_child(tanda)


func _opsi_hud(kunci: String, bawaan: Variant) -> Variant:
	if hud == null or not is_instance_valid(hud) or not (hud.get("opsi") is Dictionary):
		return bawaan
	return (hud.get("opsi") as Dictionary).get(kunci, bawaan)


func _sumber_tanda() -> Array:
	var a: Array = []
	var badan: Array = [(pemain as CollisionObject3D).get_rid()] if pemain is CollisionObject3D else []
	for k in zona:
		var z: Dictionary = zona[k]
		var titik: String = str(z["titik"])
		if titik in OTOMATIS or titik_selesai(titik):
			continue
		var look: Vector3 = z["look"]
		if _tanda_kembar(str(k), z):
			continue
		a.append({"id": k, "pos": look + Vector3(0, 0.12, 0), "fokus": str(fokus.get("kunci", "")) == str(k),
			"sisi": (z["stand"] as Vector3) - look, "toleransi": 1.0, "abaikan": badan})
	return a


## Satu benda dengan dua tempat berdiri (penanda utama dan _ALT) cukup satu tanda: yang difokus, atau yang tempat berdirinya terdekat.
func _tanda_kembar(k: String, z: Dictionary) -> bool:
	var lain: String = k.trim_suffix("_ALT") if k.ends_with("_ALT") else k + "_ALT"
	if not zona.has(lain) or (zona[lain]["look"] as Vector3).distance_to(z["look"]) > 0.8:
		return false
	var fk: String = str(fokus.get("kunci", ""))
	if fk == k or fk == lain:
		return fk == lain
	return kaki().distance_squared_to(zona[lain]["stand"]) < kaki().distance_squared_to(z["stand"])


## Benar bila titik itu tidak punya kegunaan lagi (sudah diambil, dibaca, dipasang), menurut fakta sesi. Hanya untuk tanda.
func titik_selesai(titik: String) -> bool:
	if titik.begins_with("K3:"):
		return false          # zona V3 yang selesai langsung dihapus dunia V3
	if sesi == null or not (sesi.get("S") is Dictionary) or (sesi.get("S") as Dictionary).is_empty():
		return false
	var s: Dictionary = sesi.get("S")
	var b: Dictionary = s["barang"]
	var jurnal: Array = s["jurnal"]
	var bukti: Dictionary = s["bukti"]
	var pompa: int = NV2Simpan.TAHAP_POMPA.find(str(s["tahap_pompa"]))
	match titik:
		"A02_POS": return bool(s["pos"])
		"A02_BALAS": return str(s["ketukan"]) == "balas"
		"A02_SURAT": return "P01" in jurnal
		"B05_SURAT": return "P03" in jurnal
		"A03_KEMBALI": return bool(s["ditandai"]) or not bool(s["insiden"]) or bool(s["simpang_ditinggalkan"])
		"A04_KONTROL": return bool(s["ditandai"])
		"A04_PERBAN", "B05_PERBAN": return titik in (s["diambil"] as Array)
		"B01_MODUL": return str(b["modul"]) != "B01_rak"
		"B01_RODA": return str(b["roda"]) != "B01_rak"
		"B01_LABEL": return "J05" in jurnal and "P02" in jurnal
		"B02_SOKET": return str(b["modul"]) == "B02_soket"
		"B02_PANEL": return bool(s["daya_dialirkan"])
		"B03_PULAU": return bool(s["lab_dilalui"])
		"B03_MOTOR": return bool(bukti["J06"])
		"B03_TANGKI": return bool(bukti["J07"])
		"B03_KACA": return bool(bukti["J08"])
		"B03_TRANSDUSER": return bool(s["jatah_b03"]) or str(s["daya_bantuan"]) != "k2"
		"B04_KARTU": return bool(s["kartu_verif"])
		"B04_JAM", "B04_EKSPOR": return bool(s["ekspor"])
		"B04_SEBAB": return bool(s["rekon"])
		"B04_KOPER": return str(b["koper"]) != "B04_dudukan"
		"B05_AKTUATOR": return str(b["aktuator"]) != "B05_dudukan"
		"C01_POROS": return str(b["roda"]) == "C01_poros"
		"C01_ALIRAN": return str(b["roda"]) != "C01_poros" or pompa >= 3
		"C01_MOTOR": return pompa >= 3
		"C01_LEPAS": return pompa >= 5
		"C02_SEGEL": return str(s["segel_c02"]) == "terbuka"
		"C02_KAMERA": return bool(s["kamera"])
		"C03_AKTUATOR": return str(b["aktuator"]) == "C03_soket"
		"C03_REL": return str(s["rel"]) == "maju"
		"C03_KAIT": return str(s["kait"]) == "bebas"
		"C03_PALKA": return bool(s["di_kabin"])
		"C04_KELUAR", "C04_LUNCUR", "C04_DARURAT": return not bool(s["di_kabin"])
		"C04_RAK", "C04_KUNCI": return str(s["rak"]) == "terkunci"
	return false


func _buat_turunan(akar: Node) -> void:
	var nv2: Node = akar.get_node_or_null("Marcadores/NV2")
	if nv2 == null or not turunan_aktif:
		return
	for titik in TURUNAN.keys():
		if zona.has(titik):
			continue
		var sumber: Node = nv2.get_node_or_null(str(TURUNAN[titik][0]))
		if not (sumber is Marker3D):
			continue
		var m: Marker3D = sumber
		var pos: Vector3 = m.global_position
		var maju: Vector3 = -m.global_transform.basis.z
		maju.y = 0.0
		var look: Vector3 = pos + maju.normalized() * 1.5 + Vector3(0, 1.4, 0)
		if m.has_meta("tombol"):                           # bila penanda menyebut letak tombol, bidik ke sana
			look = _v3(m.get_meta("tombol"), look)
		zona[titik] = {"kunci": titik, "titik": titik, "pos": pos + Vector3(0, 1.0, 0), "marker": m, "stand": pos, "look": look,
			"radius": float(TURUNAN[titik][1]), "room": str(m.get_meta("room", "")), "aksi": str(TURUNAN[titik][2])}
		zona_turunan.append(titik)


static func _v3(v: Variant, bawaan: Vector3) -> Vector3:
	if v is Vector3:
		return v
	if v is Array and (v as Array).size() >= 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	if v is PackedFloat32Array and (v as PackedFloat32Array).size() >= 3:
		return Vector3(v[0], v[1], v[2])
	return bawaan


func titik_terdaftar() -> Array:
	var a: Dictionary = {}
	for k in zona.keys():
		a[zona[k]["titik"]] = true
	return a.keys()


# ================================================================== teks
func prompt_untuk(titik: String) -> String:
	var id: String = NV2Data.id_dari_titik(titik)
	var teks: String = ""
	if id != "":
		teks = str(NV2Data.interaksi_by_id(id).get("aksi", ""))
	if teks == "":
		teks = str(PROMPT_PENDUKUNG.get(titik, "Gunakan."))
	return teks


func label_aksi(titik: String, aksi: String) -> String:
	return str(LABEL_AKSI.get("%s:%s" % [titik, aksi], aksi.replace("_", " ").capitalize()))


func perlu_menu(titik: String) -> bool:
	return not (titik in OTOMATIS) and float(TAHAN.get(titik, 0.0)) <= 0.0 and aksi_zona(_zona_aktif(titik), titik).size() > 1


## Zona yang sedang difokus bila titiknya sama (membedakan penanda utama dan _ALT), selain itu zona pertama titik.
func _zona_aktif(titik: String) -> Dictionary:
	return fokus if str(fokus.get("titik", "")) == titik else _zona_titik(titik)


## Aksi yang boleh dipilih pemain di zona ini.
func aksi_zona(z: Dictionary, titik: String) -> Array:
	if titik.begins_with("K3:"):
		return ["k3"]
	var kunci: String = "%s:%s" % [titik, str(z.get("cara", ""))]
	if AKSI_CARA.has(kunci):
		return (AKSI_CARA[kunci] as Array).duplicate()
	return (NV2Session.AKSI[titik] as Array).filter(func(a: String) -> bool: return not ("%s:%s" % [titik, a] in AKSI_INTERNAL))


func _prompt_zona(z: Dictionary, titik: String) -> String:
	if titik.begins_with("K3:"):
		return k3.prompt(titik)
	return str(PROMPT_CARA.get("%s:%s" % [titik, str(z.get("cara", ""))], prompt_untuk(titik)))


func aksi_bawaan(titik: String) -> String:
	var zt: Dictionary = _zona_aktif(titik)
	if not zt.is_empty() and str(zt.get("aksi", "")) != "":
		return str(zt["aksi"])
	if AKSI_OTOMATIS.has(titik):
		return str(AKSI_OTOMATIS[titik])
	return str(aksi_zona(zt, titik)[0])


# ================================================================== fokus
func kaki() -> Vector3:
	return pemain.global_position - Vector3(0, KAKI, 0)


func _mata() -> Vector3:
	var c: Variant = pemain.get("cam")
	if c is Camera3D:
		return (c as Camera3D).global_position
	return pemain.global_position + Vector3(0, 0.6, 0)


func _maju() -> Vector3:
	var c: Variant = pemain.get("cam")
	if c is Camera3D:
		return -(c as Camera3D).global_transform.basis.z
	return -pemain.global_transform.basis.z


func dalam_zona(z: Dictionary) -> bool:
	var k: Vector3 = kaki()
	var st: Vector3 = z["stand"]
	var ps: Vector3 = z["pos"]
	if absf(k.y - st.y) > 1.8 and absf(k.y - ps.y) > 2.2:
		return false
	var d_stand: float = Vector2(k.x - st.x, k.z - st.z).length()
	var d_pos: float = Vector2(k.x - ps.x, k.z - ps.z).length()
	return minf(d_stand, d_pos) <= float(z["radius"])


func _pandang_ok(z: Dictionary) -> bool:
	var mata: Vector3 = _mata()
	var tgt: Vector3 = z["look"]
	var arah: Vector3 = tgt - mata
	var jarak: float = arah.length()
	if jarak < 0.9:
		return true
	if arah.normalized().dot(_maju()) < 0.5:
		return false
	var ruang: PhysicsDirectSpaceState3D = pemain.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(mata, tgt, 1)
	q.exclude = [(pemain as CollisionObject3D).get_rid()]
	var h: Dictionary = ruang.intersect_ray(q)
	if not h.is_empty() and mata.distance_to(h.position) < jarak - 1.0:
		return false
	return true


func hitung_fokus() -> Dictionary:
	var terbaik: Dictionary = {}
	var skor_terbaik: float = 1e9
	var mata: Vector3 = _mata()
	var maju: Vector3 = _maju()
	for k in zona.keys():
		var z: Dictionary = zona[k]
		if not dalam_zona(z):
			continue
		if str(z["titik"]) in OTOMATIS:
			continue          # zona otomatis tidak bersaing memperebutkan fokus tombol
		if not _pandang_ok(z):
			continue
		var arah: Vector3 = (z["look"] as Vector3) - mata
		var d: float = arah.length()
		var sudut: float = acos(clampf(arah.normalized().dot(maju), -1.0, 1.0)) if d > 0.05 else 0.0
		# bidikan paling lurus menang; jarak memutuskan bila sudut sama
		var skor: float = sudut * 2.0 + d * 0.5
		if skor < skor_terbaik:
			skor_terbaik = skor
			terbaik = z
	return terbaik


func fokus_titik() -> String:
	return str(fokus.get("titik", ""))


func _set_fokus(z: Dictionary) -> void:
	var lama: String = str(fokus.get("kunci", ""))
	var baru_k: String = str(z.get("kunci", ""))
	if lama != baru_k:
		_tahan = 0.0
		_tunggu_lepas = _tunggu_lepas and tombol_ditekan()
		if menu_terbuka:
			tutup_menu()
	fokus = z
	var teks: String = ""
	if not z.is_empty():
		var titik: String = str(z["titik"])
		if titik in OTOMATIS:
			teks = ""
		else:
			teks = _prompt_zona(z, titik)
			if perlu_menu(titik):
				teks += " (pilih)"
	if pemain != null and pemain.get("interact_prompt") != null:
		pemain.set("interact_prompt", teks)
	if lama != baru_k:
		fokus_berubah.emit(str(z.get("titik", "")))


func reset() -> void:
	_tahan = 0.0
	_tunggu_lepas = tombol_ditekan()
	_set_fokus({})
	if pemain != null and pemain.get("hold_progress") != null:
		pemain.set("hold_progress", 0.0)
	tutup_menu()


# ================================================================== masukan
func tombol_ditekan() -> bool:
	return tombol_uji or (pakai_input_nyata and Input.is_action_pressed("interaksi"))


func _physics_process(dt: float) -> void:
	if sesi == null or pemain == null or not is_instance_valid(pemain):
		return
	_jam += dt
	var terkunci: bool = get_tree().paused or not bool(pemain.get("alive")) or bool(pemain.get("kunci_gerak"))
	if terkunci:
		if not fokus.is_empty() or _tahan > 0.0:
			reset()
		_tombol_lalu = tombol_ditekan()
		return
	_set_fokus(hitung_fokus())
	_proses_otomatis(dt)
	_proses_tombol(dt)


func _proses_otomatis(dt: float) -> void:
	# zona otomatis: sekali per masuk. Keluar > 0,6 dtk mengizinkan masuk ulang (sesi tetap idempoten).
	for k in zona.keys():
		var z: Dictionary = zona[k]
		if not (str(z["titik"]) in OTOMATIS):
			continue
		var di: bool = dalam_zona(z)
		if di:
			_auto_keluar[k] = 0.0
			if not _auto_selesai.get(k, false):
				_auto_selesai[k] = true
				aktifkan(z, aksi_bawaan(str(z["titik"])))
		else:
			_auto_keluar[k] = float(_auto_keluar.get(k, 0.0)) + dt
			if float(_auto_keluar[k]) > 0.6:
				_auto_selesai[k] = false


func _proses_tombol(dt: float) -> void:
	var tekan: bool = tombol_ditekan()
	var baru_tekan: bool = tekan and not _tombol_lalu
	_tombol_lalu = tekan
	if not tekan:
		_tunggu_lepas = false
		_tahan = 0.0
		_set_progres(0.0)
		return
	if fokus.is_empty():
		_tahan = 0.0
		_set_progres(0.0)
		return
	if menu_terbuka or _tunggu_lepas:
		return
	var titik: String = str(fokus["titik"])
	var ht: float = float(TAHAN.get(titik, 0.0))
	if ht <= 0.0:
		if baru_tekan:
			_tekan_aksi(fokus)
	else:
		if _tahan == 0.0:
			_tahan_sesi_id = int(sesi.sesi_id)
		_tahan += dt / ht
		_set_progres(_tahan)
		if _tahan >= 1.0:
			_tahan = 0.0
			_set_progres(0.0)
			_tunggu_lepas = true
			_tekan_aksi(fokus, true)


func _set_progres(v: float) -> void:
	if pemain != null and pemain.get("hold_progress") != null:
		pemain.set("hold_progress", clampf(v, 0.0, 1.0))


func _tekan_aksi(z: Dictionary, dari_tahan: bool = false) -> void:
	var titik: String = str(z["titik"])
	if perlu_menu(titik):
		buka_menu(titik)
		return
	var sid: int = _tahan_sesi_id if dari_tahan else int(sesi.sesi_id)
	aktifkan(z, "", sid)


## Masukan sintetis (uji/sentuh) setara menekan tombol interaksi satu kali pada fokus saat ini.
func tekan_sekali() -> Dictionary:
	if fokus.is_empty():
		return {"ok": false, "alasan": "tak ada fokus"}
	var titik: String = str(fokus["titik"])
	if perlu_menu(titik):
		buka_menu(titik)
		return {"ok": true, "menu": true}
	return aktifkan(fokus, "")


# ================================================================== menu pilihan aksi
func buka_menu(titik: String) -> void:
	_menu_titik = titik
	_menu_aksi = []
	var tersedia: Array = aksi_zona(_zona_aktif(titik), titik)
	for a in tersedia:
		if _menu_aksi.size() < MAKS_MENU:
			_menu_aksi.append(str(a))
	_menu_sesi_id = int(sesi.sesi_id)
	menu_terbuka = true
	if _menu_layer == null:
		_menu_layer = CanvasLayer.new()
		_menu_layer.layer = 30
		add_child(_menu_layer)
	for c in _menu_layer.get_children():
		c.queue_free()
	var panel := PanelContainer.new()
	panel.theme = Gaya.tema_baru()
	panel.add_theme_stylebox_override("panel", Gaya.panel(get_viewport().get_visible_rect().size.y < 500.0))
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_menu_layer.add_child(panel)
	var luar := VBoxContainer.new()
	luar.add_theme_constant_override("separation", 8)
	panel.add_child(luar)
	var judul := Label.new()
	judul.text = _prompt_zona(_zona_aktif(titik), titik)
	judul.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	judul.custom_minimum_size = Vector2(360, 0)
	judul.add_theme_font_override("font", Gaya.fon(700))
	judul.add_theme_font_size_override("font_size", 20)
	judul.add_theme_color_override("font_color", Gaya.KUNING)
	luar.add_child(judul)
	# banyak aksi (mis. panel beban B02: 9): dua kolom dan dapat digulir agar semua tombol selalu terjangkau jari di layar kecil
	var layar_t: float = get_viewport().get_visible_rect().size.y
	var gulir := ScrollContainer.new()
	gulir.name = "Gulir"
	gulir.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	gulir.custom_minimum_size = Vector2(0, minf(layar_t * 0.62, 56.0 * float(ceili(float(_menu_aksi.size()) / (2.0 if _menu_aksi.size() > 4 else 1.0)))))
	luar.add_child(gulir)
	var kisi := GridContainer.new()
	kisi.columns = 2 if _menu_aksi.size() > 4 else 1
	kisi.add_theme_constant_override("h_separation", 8)
	kisi.add_theme_constant_override("v_separation", 8)
	kisi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gulir.add_child(kisi)
	for i in _menu_aksi.size():
		var a: String = _menu_aksi[i]
		var b := Button.new()
		b.text = "%d  %s" % [i + 1, label_aksi(titik, a)]
		b.custom_minimum_size = Vector2(190, 48)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(pilih_menu.bind(i))
		kisi.add_child(b)
	var tutup := Button.new()
	tutup.text = "0  Batal"
	tutup.custom_minimum_size = Vector2(0, 48)
	tutup.pressed.connect(tutup_menu)
	luar.add_child(tutup)


func tutup_menu() -> void:
	menu_terbuka = false
	_tunggu_lepas = tombol_ditekan()
	if _menu_layer != null:
		for c in _menu_layer.get_children():
			c.queue_free()


func pilih_menu(i: int) -> Dictionary:
	if not menu_terbuka or i < 0 or i >= _menu_aksi.size():
		return {"ok": false, "alasan": "menu tertutup"}
	var titik: String = _menu_titik
	var aksi: String = _menu_aksi[i]
	var sid: int = _menu_sesi_id
	tutup_menu()
	var z: Dictionary = fokus if str(fokus.get("titik", "")) == titik else _zona_titik(titik)
	if z.is_empty() or not dalam_zona(z):
		return _tolak_lokal("Terlalu jauh. Dekati titik itu lagi.")
	return aktifkan(z, aksi, sid)


func _zona_titik(titik: String) -> Dictionary:
	for k in zona.keys():
		if str(zona[k]["titik"]) == titik:
			return zona[k]
	return {}


func _input(event: InputEvent) -> void:
	if not menu_terbuka:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = event.keycode
		if kc >= KEY_1 and kc <= KEY_9:
			pilih_menu(kc - KEY_1)
			get_viewport().set_input_as_handled()
		elif kc == KEY_0 or kc == KEY_ESCAPE or kc == KEY_E:
			tutup_menu()
			get_viewport().set_input_as_handled()


# ================================================================== permintaan ke sesi
func _tolak_lokal(alasan: String) -> Dictionary:
	jumlah_ditolak_lokal += 1
	_umpan(alasan, false)
	return {"ok": false, "alasan": alasan, "diterapkan": false, "lokal": true}


func _umpan(teks: String, ok: bool) -> void:
	if teks == "" or sesi == null or not sesi.has_signal("toast"):
		return
	sesi.toast.emit(teks, "info" if ok else "peringatan")


## Kirim satu permintaan. aksi "" = aksi bawaan titik. sesi_id: sesi saat masukan dimulai (klik basi ditolak sesi).
func aktifkan(z: Dictionary, aksi: String = "", sesi_id: int = -1) -> Dictionary:
	var titik: String = str(z["titik"])
	# satu transaksi per aksi: dua masukan serentak (satu frame fisika) dan pengulangan cepat digabung
	var frame: int = Engine.get_physics_frames()
	if frame == _frame_terakhir or _jam < _jeda_sampai:
		jumlah_ditolak_lokal += 1
		return {"ok": false, "alasan": "terlalu cepat", "diterapkan": false, "lokal": true}
	_frame_terakhir = frame
	_jeda_sampai = _jam + JEDA_MIN
	if titik.begins_with("K3:"):
		jumlah_permintaan += 1
		hasil_terakhir = k3.aktifkan(titik)
		return hasil_terakhir
	if AKSI_CARA.has("%s:%s" % [titik, str(z.get("cara", ""))]):
		var boleh: Array = aksi_zona(z, titik)
		if aksi == "":
			aksi = str(boleh[0])          # bawaan sesi mengikuti panel atas, bukan alat di zona ini
		elif not (aksi in boleh):
			return _tolak_lokal("Alat itu tidak ada di sini.")
	var a_eff: String = aksi if aksi != "" else aksi_bawaan(titik)
	var halang: bool = runtime != null and runtime.has_method("terhalang_untuk") and runtime.terhalang_untuk(titik, a_eff)
	if halang and (titik == "A03_SEKAT" or titik == "A04_SEKAT" or titik == "A03_SEKAT_JAUH"):
		# sesi tidak memeriksa penghalang untuk sekat dok: dunia menolak sendiri, tak ada perubahan status
		if hud != null and is_instance_valid(hud) and hud.has_method("ambang_terhalang"):
			hud.ambang_terhalang()
		if runtime.has_signal("terhalang"):
			runtime.terhalang.emit(str(NV2MechRuntimeRef.TITIK_SWEEP.get(titik, "")))
		return _tolak_lokal("Ambang terhalang. Posisi sekat tidak berubah. Tunggu ambang kosong lalu coba lagi.")
	_seq += 1
	var ctx: Dictionary = {"pesan_id": "w%d" % _seq, "sesi_id": sesi_id if sesi_id >= 0 else int(sesi.sesi_id),
		"jangkauan": dalam_zona(z), "penghalang": halang}
	jumlah_permintaan += 1
	var h: Dictionary = sesi.minta_interaksi(titik, aksi, ctx)
	hasil_terakhir = h
	var ok: bool = bool(h.get("ok", false))
	var teks: String = str(h.get("umpan", "")) if ok else str(h.get("alasan", ""))
	if bool(h.get("ulang", false)):
		teks = ""
	elif ok and not bool(h.get("diterapkan", false)) and teks == "":
		teks = ""
	_umpan(teks, ok)
	if not ok and teks.begins_with("Ambang terhalang") and hud != null and is_instance_valid(hud) and hud.has_method("ambang_terhalang"):
		hud.ambang_terhalang()
	if titik == "C03_REL" and ok and not bool(h.get("diterapkan", false)) and not bool(h.get("ulang", false)) and runtime != null:
		runtime.mulai_rel()
	interaksi_selesai.emit(titik, a_eff, h)
	return h

