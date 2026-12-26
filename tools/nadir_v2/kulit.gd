extends RefCounted
## Kulit Blender untuk benda peta yang dibangun sebagai kotak/tabung polos (mesin, rak, panel, lampu, pipa, baut, ...).
## Struktur (dinding, lantai, plafon, kusen) tetap primitif bertekstur. Modelnya dibuat tools/peta_hd/kulit.py tepat
## seukuran bentuk lama, jadi letak, tabrakan, dan tumpuan tidak berubah; yang diganti hanya mesh tampilannya.
## Ukuran yang belum ada modelnya dicatat di `minta` lalu ditulis ke tools/peta_hd/minta.json (lihat bangun_kulit.sh).

const Kit = preload("res://tools/nadir_v2/kit.gd")
const GLB := "res://assets/nadir/models/peta/kulit.glb"
const DAFTAR := "res://assets/nadir/models/peta/kulit.json"
const MINTA := "res://tools/peta_hd/minta.json"

## [pola nama simpul (tanpa angka ekor), keluarga untuk kotak, keluarga untuk tabung]
const PETA := [
	["LampuRel|LampuSegel|LampuServis|LampuDaun[TB]|Lampada|LampadaSegel|Lampu_[A-Z_]+|LampuBypass|LampuDenyut|LampuPlafonKabin|Status|StatusLED|PelembapLED|LED|Lensa|BrankasLampu|Denyut|TandaKunci", "lampu", ""],
	["Parafuso|ParafusoTarik|Pino", "baut_kotak", "baut"],
	["Baut|BautFlensa|BautKaki|BautJatuh|Bolt|[A-Za-z0-9_]+_Baut", "baut_kotak", "baut"],
	["CerukBarat_Stub[SU]|CerukTimur_[SU]|[NS]B\\d_(Depan|Ujung[BT])|KantongPelat[SU]|KantongTimur[AB]|TembokTuas|DindingJalurS|DindingBalik(U|Barat)|SekatBalik|TiangRumahPalang|TiangUjung|PenahanSayap[US]|PenahanTengah|PelatPanelTimur|DaunPintuBuka", "slab", ""],
	["DaunServis|DaunServisBuka", "daun_rata", ""],
	["Brankas(Atas|Bawah|SisiBarat|SisiTimur|Sekat|PlatPanel|Fundo)|Gerbang|GerbangArmasi|Folha|Reforco|PartisiPelat|PartisiBawah|Partisi|Panel|PulauPelindungBarat|DeflektorBawah|MejaDepan|MejaBelakang|MejaSisi[BT]|RakPapanBelakang|Moldura|PanelPecahB", "slab", ""],
	["SlatPintu", "daun_slat", ""],
	["PemisahBawah|PemisahAtas|MotorServisBadan|DudukanMesin|PulauInti|PulauAlat|Pelembap|MotorKotak|RumahSolenoid|Motor|PelatMotor|Alojamento|MotorGerbang|Kereta|BlokKait|RumahVisor|RakKotak|Troli|CerobongSungkup|PlatformAmbang|Peti|BakPenampung|AlasTombol|Ganjal", "mesin", "bejana"],
	["RakTiang(Depan|Belakang)|RakBalok(Depan|Samping)|PemisahTiang|TiangSekat|TiangKisi|RangkaLift|KakiMeja|KakiPengaman|Longarina|KakiLengan|Viga|BalokDerek|SayapBalok|BalokAtas|BalokBawah|BalokTengah|BalokJembatan|BalokAtap|RelPlafon|RelTroli|RelKapal|RelTank|Trilho|RelKaca|RelTirai|RelPintuTimur|RelSekat[A-Za-z0-9]*|Bantalan|PalangAtas|PalangBawah|Tiang|TiangUjung[AB]", "balok", ""],
	["KakiSekat|TutupSekat|Peti2Pilar|Peti2PitaA|SlatRusuk|KakiSolenoid|CalhaPalang|KakiJembatan|Kaki|Tapak|DeflektorTiang|Cradle|KursiKaki|KotakBraket|KotakBraketTiang|GerbangRusuk|BingkaiKisi|PartisiRangka|PartisiBalok|RangkaBak|PelindungVisor|PipaSinyal|PipaSinyalTurun|Palang|LenganPemukul|DeflektorStrip", "balok", ""],
	["Alas(Pembaca|Pemutar|Perekam|Solenoid|Soket)|Pelat|PelatSiku|PelatTumbuk|PelatTekuk|PelatUkur|PelatUkurBak|PelatKaki|PelatRel|PlatPoros|DudukanFlens|[A-Za-z0-9_]+_Alas|TapakRel|PemisahTapak|KakiTapak|KotakTapak|Brak(Atas|Bawah|Utama)|MotorEtiket|KlemDaya|KlemCabang|KlemK|KlemKatup|SikuRel|RangkaTembok|DeflektorAtas|Punggung|Bibir|Papan|PapanPengumuman|PenahanAlas|RakRak|RakTapak|Meja|MejaPapan|Bangku|BangkuAlas|GantunganPipa|GantunganPintu|CradlePe|CradlePelana|BumperPeti|PalkaBak|Peti2Tutup|KoperRak|SungkupBibir|FlangePlafon|Rangka|Sambungan|StatusPlaca|KerahTiang|PulauTampo|KunciPintu|VisorQ|BingkaiAtas|BingkaiBawah|Peringatan", "plat", ""],
	["Grade|KisiBawahTangga|KisiGot|KisiInspeksi|KisiUap|KisiTerowongan|KisiLubangServis|TutupBak|JembatanKisi|PlatformAtas|Bordes", "kisi", ""],
	["PipaPlafon|PipaInduk|PipaKatup|PipaTangki|SaluranUap|SaluranBuang|PipaBilas|Pegangan|TrilhoA|TrilhoB|CorrimaoRampa", "", "pipa"],
	["Poste|PosteA|PosteB|PosteM|EngselTiang|KotakKaki|TiangPapan|TiangLampu|Pilar|TiangPenahanTimur|BollardMiring|[A-Za-z0-9]+_Bollard", "", "tiang"],
	["KlemPipa|KlemLampu", "plat", "klem"],
	["FlensaPipa|Flange|SiripM|MotorSirip|AlasTiangTimur|TopiTiangTimur|EngselAlas|EngselAtas|LeherLubang", "", "flens"],
	["Corpo|Isi|Dasar|Tampa|Topo|Plinto|MotorCorpo|MotorTutup[AB]|MotorPoros|MotorKopling|MotorServisSilinder|Base|TabungAmbang|KakiBak|KepalaBilas|LeherManometro", "", "bejana"],
	["Lata", "", "kaleng"],
	["Manometro|MostradorM", "", "meter"],
	["Papel|Pengumuman|Dokumen|CapAsli|Placa", "kertas", ""],
	["KasurJatuh|KursiDudukan|KursiSandaran", "kasur", ""],
	["Ranjang", "ranjang", ""],
	["Sungkup", "sungkup", ""],
	["PanelPlafonLepas|PanelTerkelupas|PanelPecah", "rusak", ""],
	["KacaGerigi", "beling", ""],
	["Siku", "siku", ""],
	["DudukanEngsel|Engsel", "engsel", ""],
	["KatupBilas", "katup", ""],
	["PulauCatok", "catok", ""],
	["Calha", "talang", ""],
	["CalhaB", "kabel", ""],
	["Veneziana", "bilah", ""],
]

static var minta := {}
static var _re: Array = []
static var _daftar := {}
static var _mesh := {}
static var _siap := false


static func _muat() -> void:
	if _siap:
		return
	_siap = true
	for e: Array in PETA:
		var r := RegEx.new()
		r.compile("^(" + String(e[0]) + ")$")
		_re.append([r, e[1], e[2]])
	if not FileAccess.file_exists(DAFTAR) or not ResourceLoader.exists(GLB):
		return
	_daftar = JSON.parse_string(FileAccess.get_file_as_string(DAFTAR))
	var src := (load(GLB) as PackedScene).instantiate()
	for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		_mesh[String(mi.name)] = mi.mesh
	src.free()


static func _keluarga(mi: MeshInstance3D) -> String:
	var nm := String(mi.name).rstrip("0123456789").rstrip("_")
	var tabung := mi.mesh is CylinderMesh
	for e: Array in _re:
		if (e[0] as RegEx).search(nm) != null:
			var f: String = e[2] if tabung else e[1]
			if f != "":
				return f
	return ""


static func _kunci(mi: MeshInstance3D, fam: String) -> String:
	var s: Vector3
	if mi.mesh is BoxMesh:
		s = (mi.mesh as BoxMesh).size
	else:
		var c := mi.mesh as CylinderMesh
		s = Vector3(c.top_radius * 2.0, c.height, c.top_radius * 2.0)
	var v := ""
	if fam == "meter" and mi.material_override != null and mi.material_override == Kit._mats.get("screen_r", null):
		v = "layar"
	elif fam == "meter" and mi.material_override != null and mi.material_override == Kit._mats.get("screen_a", null):
		v = "layar"
	return "%s|%s|%.3f|%.3f|%.3f" % [fam, v, s.x, s.y, s.z]


## Ganti tampilan semua benda di bawah `node`. own = pemilik scene.
static func terapkan(node: Node, own: Node, terpisah := false) -> int:
	_muat()
	var n := 0
	for c in node.get_children():
		if not (c is Node3D) or c is CollisionObject3D or c is OccluderInstance3D:
			continue
		var sendiri := terpisah or String(c.name).begins_with("MECH_") or c.has_meta("kond")
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			if (mi.mesh is BoxMesh or mi.mesh is CylinderMesh) and not mi.has_meta("kulit"):
				n += _pasang(mi, own, sendiri)
		n += terapkan(c, own, sendiri)
	return n


static func _pasang(mi: MeshInstance3D, own: Node, sendiri: bool) -> int:
	var mat := mi.material_override as BaseMaterial3D
	if mat == null or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return 0
	var fam := _keluarga(mi)
	if fam == "":
		return 0
	var key := _kunci(mi, fam)
	if not _daftar.has(key):
		minta[key] = int(minta.get(key, 0)) + 1
		return 0
	var e: Dictionary = _daftar[key]
	var kotak := mi.mesh is BoxMesh
	var ukuran := mi.mesh.get_aabb().size
	var induk := mi.get_parent()
	var utama := false
	for bahan: String in e["bahan"]:
		var mesh: Mesh = _mesh.get("k%04d__%s" % [int(e["i"]), bahan])
		if mesh == null:
			push_error("kulit hilang: " + key + " " + bahan)
			continue
		var t := mi
		if bahan != "u":
			t = MeshInstance3D.new()
			t.name = "Kulit_" + bahan
			t.material_override = Kit.mat(bahan)
			t.cast_shadow = mi.cast_shadow
			if sendiri:
				mi.add_child(t, true)
			else:
				t.transform = mi.transform
				induk.add_child(t, true)
			t.owner = own
		else:
			utama = true
			if kotak:
				t.set_meta("kulit_ukuran", ukuran)
		t.mesh = mesh
		t.set_meta("gabung", true)
		t.set_meta("kulit", true)
	if not utama:      # seluruh model berbahan lain (mis. bezel saja): simpul asli disembunyikan dari gambar
		mi.mesh = null
	return 1


static func tulis_minta() -> void:
	var lama := {}
	var p := ProjectSettings.globalize_path(MINTA)
	if FileAccess.file_exists(MINTA):
		lama = JSON.parse_string(FileAccess.get_file_as_string(MINTA))
	var baru := 0
	for k in minta:
		if not lama.has(k):
			baru += 1
		lama[k] = minta[k]
	if baru > 0:
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_string(JSON.stringify(lama, "\t", true))
	print("[nadir] kulit: ukuran tanpa model %d (baru %d)" % [minta.size(), baru])
