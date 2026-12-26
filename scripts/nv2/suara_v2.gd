class_name NV2Suara
extends Node
## Bunyi yang mengikuti keadaan permainan: latar tiap wilayah, musik tempur, langkah dan napas makhluk, jantung pemain,
## dan mesin stasiun. Hanya mendengar sinyal dan membaca keadaan; tidak mengubah permainan.

const LATAR := {"A": "latar_dok", "B": "latar_bengkel", "C": "latar_hanggar", "H": "latar_hunian", "R": "latar_karantina", "M": "latar_mesin"}
## awalan id mesin -> [bunyi, daftar keadaan yang membunyikannya (kosong = semua)]
const MESIN := {
	"PINTU_BERAT": ["pintu_berat", []], "PINTU_SERVIS": ["pintu_berat", []], "PINTU_GUDANG": ["pintu_berat", []], "PINTU_BC": ["pintu_berat", []],
	"PINTU": ["pintu_geser", []], "SEKAT": ["pintu_berat", []], "PALKA": ["palka_kapal", []], "REL": ["rel_gerak", ["bergerak", "maju"]],
	"KAIT": ["kait_lepas", []], "UAP": ["uap", ["on", "hidup"]], "AIR": ["air_kuras", ["turun", "0"]], "POMPA": ["pompa", ["on", "hidup", "jalan"]],
	"RAK_KABIN": ["segel", []], "RODA": ["katup", []], "SEGEL": ["pintu_berat", ["terbuka"]], "LAMPU": ["listrik_nyala", ["on", "hidup", "nyala"]]}
const LANGKAH := {"awak": 0.75, "selam_berat": 0.95, "anakan": 0.45, "pemburu": 1.05, "perayap": 0.7, "pendengar": 0.8, "penyelam": 0.9, "penghantam": 1.2}
const JAUH := 20.0

var main: Node
var s: NV2Session
var sfx: Node
var _tik := 0.0
var _jantung := 0.0
var _napas := 0.0
var _acak := 14.0                                 # bunyi stasiun sesekali: lambung, tetes air, percik listrik
var _tempur := 0.0
var _senyap := 1.2                                # keadaan awal dan simpanan yang dimuat tidak berbunyi
var _jejak := {}                                  # id makhluk -> {pos, m, napas}
var _tujuan := ""
var _latar := ""


func siapkan(main_: Node) -> void:
	name = "NV2Suara"
	main = main_
	s = main.sesi
	sfx = get_node_or_null("/root/Sfx")
	if sfx == null:
		set_process(false)
		return
	s.mesin_berubah.connect(_mesin)
	s.cp_tersimpan.connect(func(_c: String) -> void: _ui("simpan", -8.0))
	s.jurnal_bertambah.connect(func(_i: String) -> void: _ui("ambil_dokumen", -6.0))
	s.tujuan_berubah.connect(_tujuan_baru)
	s.mati.connect(func() -> void: _ui("mati_pemain", -2.0))
	s.akhir.connect(func(_i: String) -> void:
		_ui("palka_kapal", -4.0)
		_ui("luncur", -2.0)
		_ui("mesin_kapal", -4.0)
		_ganti_latar("akhir"))
	s.dimuat.connect(func(_i: Dictionary) -> void: _senyap = 1.2)


func _exit_tree() -> void:
	if sfx != null and sfx.has_method("hentikan_latar"):
		sfx.hentikan_latar()
		if sfx.has_method("ulang"):
			for n: String in ["lari_napas", "alarm"]:
				sfx.ulang(n, false)


func _ui(nama: String, db: float) -> void:
	if _senyap <= 0.0:
		sfx.play_ui(nama, db)


func _tujuan_baru(t: Dictionary) -> void:
	var id := str(t.get("id", ""))
	if id != _tujuan and _tujuan != "" and id != "":
		_ui("tujuan_baru", -9.0)
	_tujuan = id


func _mesin(id: String, keadaan: String) -> void:
	if _senyap > 0.0:
		return
	for awalan: String in MESIN:
		if id.begins_with(awalan):
			var b: Array = MESIN[awalan]
			if (b[1] as Array).is_empty() or keadaan in b[1]:
				var rec: Dictionary = main.runtime.mech.get(id, {})
				var n: Node3D = rec.get("node") as Node3D
				sfx.play_at(b[0], n.global_position if n != null else main.pemain.global_position, -2.0, 35.0)
			return


func _ganti_latar(nama: String) -> void:
	if nama == _latar or not sfx.has_method("latar"):
		return
	_latar = nama
	sfx.latar(nama, -14.0, 2.5)


func _process(dt: float) -> void:
	var p: Node3D = main.pemain
	if p == null or not is_instance_valid(p) or not p.is_inside_tree():
		return
	_senyap = maxf(0.0, _senyap - dt)
	_jantung -= dt
	_napas -= dt
	if p.alive and float(s.hp) < 32.0 and _jantung <= 0.0:
		_jantung = lerpf(0.75, 1.15, float(s.hp) / 32.0)
		_ui("detak", -6.0)
	if p.get("sprinting") and float(p.get("stamina") if p.get("stamina") != null else 1.0) < 0.35:
		_napas = 1.6
	if sfx.has_method("ulang"):
		sfx.ulang("lari_napas", _napas > 0.0 and p.alive and not get_tree().paused, -10.0)
		sfx.ulang("alarm", main.dunia3 != null and not main.dunia3.tahan.is_empty() and p.alive and not get_tree().paused, -17.0)
	_acak -= dt
	if _acak <= 0.0 and _senyap <= 0.0 and s.S["akhir"] == "":
		_acak = randf_range(11.0, 26.0)
		var arah := Vector3(randf_range(6.0, 13.0), 2.2, 0).rotated(Vector3.UP, randf() * TAU)
		sfx.play_at(["retakan_lambung", "derit", "derit", "tetes", "tetes", "percik_listrik"].pick_random(), p.global_position + arah, -6.0, 26.0)
	_tik -= dt
	if _tik > 0.0:
		return
	_tik = 0.1
	_makhluk(0.1)
	_turbin()
	if s.S["akhir"] == "":
		_pilih_latar()


## Turbin yang sudah menyala terus berdengung di tempatnya, juga setelah memuat simpanan.
func _turbin() -> void:
	var d: K3Dunia = main.dunia3
	if d == null or not d.penanda.has("K_TURBIN_M02"):
		return
	var n: Node3D = d.penanda["K_TURBIN_M02"]
	var nyala: bool = d.k.fakta("turbin")
	if nyala and not n.has_node("DengungTurbin"):
		sfx.loop_on(n, "turbin", -8.0, 22.0).name = "DengungTurbin"
	elif not nyala and n.has_node("DengungTurbin"):
		n.get_node("DengungTurbin").queue_free()


func _semua() -> Array:
	var a: Array = get_tree().get_nodes_in_group("monster_v2")
	if main.dunia3 != null:
		a += main.dunia3.semua_musuh()
	return a


func _makhluk(dt: float) -> void:
	var kejar := false
	var ada := {}
	for m: Node3D in _semua():
		if not is_instance_valid(m) or not m.is_inside_tree():
			continue
		var jenis: String = str(m.get("jenis") if m.get("jenis") != null else m.get("kind"))
		var hidup: bool = m.hidup() if m.has_method("hidup") else m.get("state") != NV2Monster.S.DEAD
		if not hidup or (m.get("state") != null and m.state == NV2Monster.S.DORMANT) or m.global_position.distance_to(main.pemain.global_position) > JAUH:
			continue
		kejar = kejar or (m.mengejar() if m.has_method("mengejar") else m.state in [NV2Monster.S.CHASE, NV2Monster.S.ANCANG, NV2Monster.S.TERJANG])
		var id := m.get_instance_id()
		ada[id] = true
		if not _jejak.has(id):
			_jejak[id] = {"pos": m.global_position, "m": 0.0, "napas": randf_range(1.0, 5.0)}
		var j: Dictionary = _jejak[id]
		j["m"] += Vector2(m.global_position.x - j["pos"].x, m.global_position.z - j["pos"].z).length()
		j["pos"] = m.global_position
		if j["m"] >= float(LANGKAH.get(jenis, 0.8)):
			j["m"] = 0.0
			sfx.play_at(jenis + "_langkah", m.global_position, -5.0, JAUH)
		j["napas"] -= dt
		if j["napas"] <= 0.0:
			j["napas"] = randf_range(4.0, 9.0)
			sfx.play_at(jenis + "_diam", m.global_position + Vector3(0, 1.0, 0), -5.0, JAUH)
	for id in _jejak.keys():
		if not ada.has(id):
			_jejak.erase(id)
	_tempur = 4.0 if kejar and main.pemain.alive else maxf(0.0, _tempur - dt)
	if sfx.has_method("latar_tempur"):
		sfx.latar_tempur(_tempur > 0.0)


func _pilih_latar() -> void:
	var r: String = str(main.ancaman.ruang_di(main.pemain.global_position - Vector3(0, 0.9, 0)))
	if main.dunia3 != null and main.dunia3.bos != null:
		_ganti_latar("bos")
	elif r in K3Data.RUANG_AMAN or (K3Denah.sayap(r) == "" and r in main.ancaman.aman):
		_ganti_latar("latar_aman")
	elif r != "":
		_ganti_latar(LATAR.get("H" if r == "LFH" else ("R" if r == "LFR" else ("M" if r == "LFM" else r.left(1))), "latar_dok"))
