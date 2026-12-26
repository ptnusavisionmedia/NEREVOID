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
## C01_LEPAS punya dua alat di tempat berbeda: aksi yang sah mengikuti meta `cara` penanda. "uap_kena" hanya laporan fisik dari runtime.
const AKSI_CARA := {
	"C01_LEPAS:atas": ["bypass", "siku1", "siku2", "contoh"],
	"C01_LEPAS:bawah": ["tuas"],
}
const PROMPT_CARA := {"C01_LEPAS:atas": "Sambung kedua siku lalu buka bypass.", "C01_LEPAS:bawah": "Tarik tuas pelepas tekanan."}
const AKSI_INTERNAL := ["C01_LEPAS:uap_kena"]
## titik yang tidak dipakai di kampanye: pekerjaannya sudah masuk ke satu tekan pada titik lain
const SEMBUNYI_K3 := ["B04_KARTU", "B04_JAM", "B04_SEBAB", "C04_RAK", "C04_DARURAT", "A03_SEKAT", "A03_SEKAT_JAUH", "A04_SEKAT", "B03_SEKAT", "C02_SEGEL"]
## pintu yang di kampanye terbuka sendiri saat didekati: dicoba lagi tiap detik selama pemain di depannya
const BUKA_SENDIRI_K3 := ["C02_SEGEL"]
const JEDA_MIN := 0.3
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

var _seq: int = 0
var _tombol_lalu: bool = false
var _tunggu_lepas: bool = false
var _frame_terakhir: int = -1
var _jeda_sampai: float = 0.0
var _jam: float = 0.0
var _auto_selesai: Dictionary = {}
var _auto_keluar: Dictionary = {}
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
		return bool(_opsi_hud("tanda", true)) and pemain != null and is_instance_valid(pemain) and bool(pemain.get("alive")) and not bool(pemain.get("kunci_gerak"))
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


## Nama barang yang bisa diambil, ditulis di bawah tandanya saat pemain dekat.
func _nama_benda(titik: String) -> String:
	if titik.begins_with("K3:P_"):
		var t: Array = K3Data.TARUH.get(titik.substr(3), [])
		if not t.is_empty():
			var id := str(t[0])
			return "Catatan" if id.begins_with("c:") else ("Rekaman" if id == "pita" else str(K3Data.BARANG.get(id, {}).get("nama", "")))
	return ""


func _sumber_tanda() -> Array:
	var a: Array = []
	var tuju: String = titik_tujuan()
	var badan: Array = [(pemain as CollisionObject3D).get_rid()] if pemain is CollisionObject3D else []
	for k in zona:
		var z: Dictionary = zona[k]
		var titik: String = str(z["titik"])
		if titik in OTOMATIS or tersembunyi(titik) or titik_selesai(titik):
			continue
		var look: Vector3 = z["look"]
		if _tanda_kembar(str(k), z):
			continue
		a.append({"id": k, "nama": _nama_benda(titik), "tujuan": titik == tuju, "pos": look + Vector3(0, 0.12, 0), "fokus": str(fokus.get("kunci", "")) == str(k),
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


func tersembunyi(titik: String) -> bool:
	return k3 != null and titik in SEMBUNYI_K3


## Satu tekan menjalankan urutan ini dari awal sampai selesai atau sampai ada yang ditolak: [[titik, aksi], ...]
func rangkai(z: Dictionary, titik: String) -> Array:
	var s: Dictionary = sesi.get("S") if sesi.get("S") is Dictionary else {}
	if s.is_empty():
		return [[titik, aksi_bawaan(titik)]]
	match titik:
		"A03_SEKAT", "A03_SEKAT_JAUH": return [[titik, "buka" if str(s["sekat_a03a"]) == "tertutup" else "tutup"]]
		"A04_SEKAT": return [[titik, "buka" if str(s["sekat_kontrol"]) == "tertutup" else "tutup"]]
		"A04_KONTROL": return [[titik, "tandai_bengkel"]]
		"B01_LABEL": return [[titik, "periksa"], [titik, "baca_balik"]]
		"B02_SOKET":                                       # kampanye: modul masuk, daya langsung mengalir dan pintu Laboratorium terbuka
			return [[titik, aksi_bawaan(titik)]] + (rangkai(z, "B02_PANEL") if k3 != null else [])
		"B02_PANEL":
			var a: Array = []
			if not bool(s["daya"]["pintu"]):
				a.append([titik, "pintu"])
			if not bool(s["daya"]["k2"]) and not bool(s["daya"]["lampu"]):
				a.append([titik, "k2"])
			return a + [[titik, "alirkan"]]
		"B04_EKSPOR":
			var a: Array = []
			if not bool(s["kartu_verif"]):
				a.append(["B04_KARTU", "pindai"])
			if str(s["jam"]) != "stasiun":
				a.append(["B04_JAM", "pakai_stasiun"])
			if not bool(s["rekon"]):
				a.append(["B04_SEBAB", "pompa"])
			return a + [[titik, "salin"]]
		"C01_POROS": return [[titik, "pasang_roda"], ["C01_ALIRAN", "ke_bak"]]
		"C01_LEPAS":
			if str(z.get("cara", "")) != "atas":
				return [[titik, "tuas"]]
			var a: Array = []
			for i in 2:
				if int(s["siku"][i]) != 1:
					a.append([titik, "siku%d" % (i + 1)])
			return a + [[titik, "bypass"]]
		"C04_DARURAT": return [["C04_KUNCI", "tinjau_darurat"]]
	return [[titik, aksi_bawaan(titik)]]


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


## `longgar`: benda tujuan cukup berada di arah pandang mendatar, setinggi apa pun letaknya.
func _pandang_ok(z: Dictionary, longgar := false) -> bool:
	var mata: Vector3 = _mata()
	var tgt: Vector3 = z["look"]
	var arah: Vector3 = tgt - mata
	var jarak: float = arah.length()
	if jarak < 0.9:
		return true
	var lurus: bool = arah.normalized().dot(_maju()) >= 0.5
	if not lurus and longgar:
		var m: Vector3 = _maju()
		lurus = Vector2(arah.x, arah.z).normalized().dot(Vector2(m.x, m.z).normalized()) >= 0.5
	if not lurus:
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
	var titik_tuju: String = titik_tujuan()
	for k in zona.keys():
		var z: Dictionary = zona[k]
		if not dalam_zona(z):
			continue
		if str(z["titik"]) in OTOMATIS or tersembunyi(str(z["titik"])):
			continue          # zona otomatis tidak bersaing memperebutkan fokus tombol
		var tuju: bool = str(z["titik"]) == titik_tuju
		if k3 != null and not tuju and titik_selesai(str(z["titik"])):
			continue          # kampanye: benda yang sudah selesai tidak pernah menutupi benda yang masih harus dipakai
		if not _pandang_ok(z, tuju and k3 != null):
			continue
		var arah: Vector3 = (z["look"] as Vector3) - mata
		var d: float = arah.length()
		var sudut: float = acos(clampf(arah.normalized().dot(maju), -1.0, 1.0)) if d > 0.05 else 0.0
		# bidikan paling lurus menang; jarak memutuskan bila sudut sama
		var skor: float = sudut * 2.0 + d * 0.5 - (0.9 if tuju and k3 != null else 0.0)
		if skor < skor_terbaik:
			skor_terbaik = skor
			terbaik = z
	return terbaik


## Titik peta untuk tujuan yang sedang aktif ("" bila tidak ada).
func titik_tujuan() -> String:
	var tid: String = str(sesi.get("tujuan_id")) if sesi != null and sesi.get("tujuan_id") != null else ""
	if tid == "":
		return ""
	if K3Data.TUJUAN.has(tid):
		return "K3:" + str(K3Data.TUJUAN[tid][3])
	return str(NV2Data.interaksi_by_id(tid).get("titik", ""))


func fokus_titik() -> String:
	return str(fokus.get("titik", ""))


func _set_fokus(z: Dictionary) -> void:
	var lama: String = str(fokus.get("kunci", ""))
	var baru_k: String = str(z.get("kunci", ""))
	if lama != baru_k:
		_tunggu_lepas = _tunggu_lepas and tombol_ditekan()
	fokus = z
	var teks: String = ""
	if not z.is_empty():
		var titik: String = str(z["titik"])
		if titik in OTOMATIS:
			teks = ""
		else:
			teks = _prompt_zona(z, titik)
	if pemain != null and pemain.get("interact_prompt") != null:
		pemain.set("interact_prompt", teks)
	if lama != baru_k:
		fokus_berubah.emit(str(z.get("titik", "")))


func reset() -> void:
	_tunggu_lepas = tombol_ditekan()
	_set_fokus({})


# ================================================================== masukan
func tombol_ditekan() -> bool:
	return tombol_uji or (pakai_input_nyata and Input.is_action_pressed("interaksi"))


func _physics_process(dt: float) -> void:
	if sesi == null or pemain == null or not is_instance_valid(pemain):
		return
	_jam += dt
	var terkunci: bool = get_tree().paused or not bool(pemain.get("alive")) or bool(pemain.get("kunci_gerak"))
	if terkunci:
		if not fokus.is_empty():
			reset()
		_tombol_lalu = tombol_ditekan()
		return
	_set_fokus(hitung_fokus())
	_proses_otomatis(dt)
	_proses_tombol()
	if k3 != null:
		_buka_sendiri(dt)


var _buka_t := 0.0


func _buka_sendiri(dt: float) -> void:
	_buka_t -= dt
	if _buka_t > 0.0:
		return
	_buka_t = 1.0
	for t: String in BUKA_SENDIRI_K3:
		var z: Dictionary = _zona_titik(t)
		if not z.is_empty() and not titik_selesai(t) and dalam_zona(z):
			_kirim(z, t, "sensor", int(sesi.sesi_id), false)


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


func _proses_tombol() -> void:
	var tekan: bool = tombol_ditekan()
	var baru_tekan: bool = tekan and not _tombol_lalu
	_tombol_lalu = tekan
	if not tekan:
		_tunggu_lepas = false
	elif baru_tekan and not _tunggu_lepas and not fokus.is_empty():
		aktifkan(fokus, "", int(sesi.sesi_id))


## Masukan sintetis (uji/sentuh) setara menekan tombol interaksi satu kali pada fokus saat ini.
func tekan_sekali() -> Dictionary:
	if fokus.is_empty():
		return {"ok": false, "alasan": "tak ada fokus"}
	return aktifkan(fokus, "")


func _zona_titik(titik: String) -> Dictionary:
	for k in zona.keys():
		if str(zona[k]["titik"]) == titik:
			return zona[k]
	return {}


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
		if aksi != "" and not (aksi in boleh):
			return _tolak_lokal("Alat itu tidak ada di sini.")
	if aksi != "":
		return _kirim(z, titik, aksi, sesi_id)
	var h: Dictionary = {}
	for l: Array in rangkai(z, titik):
		h = _kirim(z, l[0], l[1], sesi_id, false)
		if not bool(h.get("ok", false)):
			break
	_umpan_hasil(h, titik)
	if bool(h.get("ok", false)) and bool(h.get("diterapkan", false)):
		_bunyi_titik(titik)
	return h


## Bunyi benda di dek lama saat dipakai; pintu dan mesin bergerak dibunyikan NV2Suara dari sinyal sesi.
const BUNYI := {"A02_POS": "bip", "A04_KONTROL": "sakelar", "B01_MODUL": "ambil_kunci", "B01_RODA": "ambil_kunci", "B02_SOKET": "listrik_nyala", "B02_PANEL": "listrik_nyala",
	"B03_MOTOR": "ambil_dokumen", "B03_TANGKI": "ambil_dokumen", "B03_KACA": "ambil_dokumen", "B04_EKSPOR": "bip", "B04_KOPER": "ambil_kunci", "B05_AKTUATOR": "ambil_kunci",
	"C01_POROS": "katup", "C01_MOTOR": "pompa", "C01_LEPAS": "tuas", "C02_SEGEL": "sakelar", "C03_AKTUATOR": "segel", "C03_REL": "tuas", "C04_KUNCI": "segel", "C04_LUNCUR": "luncur",
	"A04_PERBAN": "ambil_obat", "B05_PERBAN": "ambil_obat", "A02_SURAT": "ambil_dokumen", "B05_SURAT": "ambil_dokumen", "C02_SURAT": "ambil_dokumen"}


func _bunyi_titik(titik: String) -> void:
	var s := get_node_or_null("/root/Sfx")
	if s != null and BUNYI.has(titik):
		s.play_ui(BUNYI[titik], -4.0)


## Kalimat hasil di kampanye: satu kalimat, tanpa kode lembar. "" = tidak ada pemberitahuan.
const UMPAN_K3 := {"A02_POS": "Pos jaga dilewati.", "A04_KONTROL": "Pintu timur terbuka.", "AB_BAWAH": "", "B01_MODUL": "Modul daya diambil.", "B01_RODA": "Roda katup diambil.",
	"B02_SOKET": "Modul terpasang. Daya mengalir, pintu Laboratorium terbuka.", "B02_PANEL": "Daya mengalir. Pintu Laboratorium dan lift hidup.", "B03_GALERI": "", "B04_AMBANG": "", "B04_EKSPOR": "Tiga rekaman tersimpan.",
	"B04_KOPER": "Koper diambil. Pintu Gudang terbuka.", "B05_AMBANG": "", "B05_AKTUATOR": "Aktuator diambil. Jalan ke Ruang Pompa terbuka.", "BC_BORDES": "", "C01_CATWALK": "",
	"C01_POROS": "Roda terpasang dan aliran mengarah ke bak.", "C01_MOTOR": "Pompa hidup. Bertahan sampai air surut.", "C01_LEPAS": "Tekanan lepas. Air turun lagi.", "C02_SEGEL": "Lorong Bawah terbuka.",
	"C02_KAMERA": "Hanggar terlihat di denah.", "C03_AMBANG": "", "C03_AKTUATOR": "Aktuator terpasang. Rel siap.", "C03_REL": "Rel bergerak. Jauhi garis belang.", "C03_KAIT": "Kait kapal lepas.",
	"C03_PALKA": "Kamu masuk ke NADIR-2.", "C04_KUNCI": "Koper terkunci di rak.", "C04_LUNCUR": ""}


func _umpan_hasil(h: Dictionary, titik := "") -> void:
	var ok: bool = bool(h.get("ok", false))
	if k3 != null and ok and UMPAN_K3.has(titik):
		_umpan("" if bool(h.get("ulang", false)) or not bool(h.get("diterapkan", false)) else UMPAN_K3[titik], ok)
		return
	if k3 != null and not ok and "Lokasi:" in str(h.get("alasan", "")):      # penolakan rute dasar menyebut kode ruang: ganti dengan tujuan sekarang
		var tid: String = sesi.tujuan_id
		_umpan("Belum bisa. " + str(K3Data.TUJUAN[tid][2] if K3Data.TUJUAN.has(tid) else K3Data.DASAR.get(tid, ["", "", "Lihat peta."])[2]), false)
		return
	if not bool(h.get("lokal", false)):
		_umpan("" if bool(h.get("ulang", false)) else str(h.get("umpan" if ok else "alasan", "")), ok)


func _kirim(z: Dictionary, titik: String, aksi: String, sesi_id: int, umpan := true) -> Dictionary:
	var halang: bool = runtime != null and runtime.has_method("terhalang_untuk") and runtime.terhalang_untuk(titik, aksi)
	if halang and (titik == "A03_SEKAT" or titik == "A04_SEKAT" or titik == "A03_SEKAT_JAUH"):
		# sesi tidak memeriksa penghalang untuk sekat dok: dunia menolak sendiri, tak ada perubahan status
		if hud != null and is_instance_valid(hud) and hud.has_method("ambang_terhalang"):
			hud.ambang_terhalang()
		if runtime.has_signal("terhalang"):
			runtime.terhalang.emit(str(NV2MechRuntimeRef.TITIK_SWEEP.get(titik, "")))
		return _tolak_lokal("Ambang terhalang. Posisi sekat tidak berubah. Tunggu ambang kosong lalu coba lagi.")
	_seq += 1
	var ctx: Dictionary = {"pesan_id": "w%d" % _seq, "sesi_id": sesi_id if sesi_id >= 0 else int(sesi.sesi_id),
		"jangkauan": dalam_zona(z), "penghalang": halang, "langsung": true}
	jumlah_permintaan += 1
	var h: Dictionary = sesi.minta_interaksi(titik, aksi, ctx)
	hasil_terakhir = h
	var ok: bool = bool(h.get("ok", false))
	if umpan:
		_umpan_hasil(h, titik)
	if not ok and str(h.get("alasan", "")).begins_with("Ambang terhalang") and hud != null and is_instance_valid(hud) and hud.has_method("ambang_terhalang"):
		hud.ambang_terhalang()
	if titik == "C03_REL" and ok and not bool(h.get("diterapkan", false)) and not bool(h.get("ulang", false)) and runtime != null:
		runtime.mulai_rel()
	interaksi_selesai.emit(titik, aksi, h)
	return h

