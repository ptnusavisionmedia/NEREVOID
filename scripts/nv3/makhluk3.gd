class_name K3Makhluk
extends CharacterBody3D
## Musuh kampanye V3: awak, selam_berat, anakan, pemburu. Keputusan izin (ruang, hak serang, kerusakan) ada di dunia3.gd.
## Setiap serangan punya ancang-ancang yang terlihat dan terdengar; pukulan bisa dihindari dengan mundur.

signal tewas(m: K3Makhluk)
signal pergi(m: K3Makhluk)

enum S { DIAM, KELUYUR, SELIDIK, KEJAR, ANCANG, PULIH, LIMBUNG, MUNDUR, MATI }

const CFG := {
	"awak": {"hp": 70.0, "jalan": 0.8, "kejar": 2.1, "lihat": 11.0, "dengar": 1.0, "luka": 12.0, "ancang": 0.75, "pulih": 1.3, "jangkau": 1.55, "tinggi": 1.75, "r": 0.36, "limbung": 34.0, "kepala": 0.24},
	"selam_berat": {"hp": 170.0, "jalan": 0.7, "kejar": 1.6, "lihat": 10.0, "dengar": 1.1, "luka": 22.0, "ancang": 1.05, "pulih": 1.8, "jangkau": 1.85, "tinggi": 2.0, "r": 0.45, "limbung": 90.0, "kepala": 0.0},
	"anakan": {"hp": 22.0, "jalan": 1.6, "kejar": 4.1, "lihat": 9.0, "dengar": 0.8, "luka": 6.0, "ancang": 0.45, "pulih": 1.0, "jangkau": 1.25, "tinggi": 0.5, "r": 0.28, "limbung": 14.0, "kepala": 0.0},
	"pemburu": {"hp": 340.0, "jalan": 1.8, "kejar": 3.5, "lihat": 20.0, "dengar": 1.6, "luka": 20.0, "ancang": 0.8, "pulih": 1.6, "jangkau": 2.1, "tinggi": 2.35, "r": 0.42, "limbung": 120.0, "kepala": 0.24},
}
const Rupa := preload("res://scripts/nv3/rupa_makhluk.gd")

var jenis := "awak"
var id := ""
var dunia: Node = null
var c: Dictionary = {}
var hp := 90.0
var st: S = S.DIAM
var rumah := Vector3.ZERO
var ruang_asal := ""
var pos_tahu := Vector3.ZERO
var _t := 0.0
var _jam := 0.0
var _luka_limbung := 0.0
var _lihat_t := 0.0
var _hilang := 0.0
var _pukul := false
var _cek := 0.0
var _macet := 0.0
var _pos_lalu := Vector3.ZERO
var _dorong := Vector3.ZERO
var _model: Node3D
var _rupa: Node3D              # RupaMakhluk; null = kapsul uji
var _rupa_st := -1
var _rupa_hp := 0.0
var _agen: NavigationAgent3D
var _g: float = 9.8


static func buat(jenis_: String, id_: String, dunia_: Node) -> K3Makhluk:
	var m := K3Makhluk.new()
	m.jenis = jenis_
	m.id = id_
	m.dunia = dunia_
	m.c = CFG[jenis_]
	m.hp = float(m.c["hp"]) * [0.75, 1.0, 1.2][clampi(int(dunia_.sesi.mode), 0, 2)]
	m.name = "K3_" + id_
	return m


func _ready() -> void:
	add_to_group("k3_makhluk")
	_g = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	collision_layer = 4
	collision_mask = 1
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.4
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = c["r"]
	cap.height = maxf(float(c["tinggi"]), float(c["r"]) * 2.0)
	cs.shape = cap
	cs.position.y = cap.height / 2.0
	add_child(cs)
	_agen = NavigationAgent3D.new()
	_agen.path_desired_distance = 0.5
	_agen.target_desired_distance = 0.7
	_agen.radius = c["r"]
	_agen.avoidance_enabled = false
	add_child(_agen)
	rumah = global_position
	pos_tahu = rumah
	_bangun_model()
	_ganti(S.KELUYUR if randf() < 0.5 else S.DIAM)


func _bangun_model() -> void:
	var nama := jenis
	if jenis == "awak":
		nama = ["awak_a", "awak_b", "awak_c"][absi(hash(id)) % 3]
	_model = Node3D.new()
	add_child(_model)
	_rupa = Rupa.buat(nama)
	if _rupa:
		_model.add_child(_rupa)
	else:                                            # model belum dipasang: kapsul uji
		var mi := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = c["r"]
		cm.height = maxf(float(c["tinggi"]), float(c["r"]) * 2.0)
		mi.mesh = cm
		mi.position.y = cm.height / 2.0
		_model.add_child(mi)


func hidup() -> bool:
	return st != S.MATI


func mengejar() -> bool:
	return st in [S.KEJAR, S.ANCANG, S.PULIH]


func _ganti(b: S) -> void:
	if st == S.ANCANG and b != S.ANCANG:
		dunia.lepas_hak(self)
	st = b
	_t = 0.0


# ------------------------------------------------------------------ indra
func _datar(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func jarak() -> float:
	return _datar(global_position, dunia.kaki_pemain())


func _bebas_ke(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, float(c["tinggi"]) * 0.85, 0), p, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func melihat() -> bool:
	if not dunia.boleh_kejar(self):
		return false
	var p: Vector3 = dunia.kaki_pemain()
	var d: float = jarak()
	var jangkau: float = float(c["lihat"]) * (0.6 if dunia.pemain.crouching else 1.0) * (1.25 if dunia.pemain.is_flashlight_on() else 1.0)
	if d > jangkau or absf(p.y - global_position.y) > 2.5:
		return false
	var arah: Vector3 = (p - global_position)
	arah.y = 0.0
	if d > 2.5 and not mengejar() and arah.normalized().dot(-global_transform.basis.z) < 0.35:
		return false
	return _bebas_ke(p + Vector3(0, 1.2, 0))


func dengar(p: Vector3, radius: float) -> void:
	if not (st in [S.DIAM, S.KELUYUR, S.SELIDIK]) or global_position.distance_to(p) > radius * float(c["dengar"]):
		return
	if not dunia.boleh_ke(self, p):
		return
	pos_tahu = p
	_ganti(S.SELIDIK)


# ------------------------------------------------------------------ gerak
func _hadap(arah: Vector3, dt: float, laju := 7.0) -> void:
	arah.y = 0.0
	if arah.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-arah.x, -arah.z), minf(1.0, dt * laju))


func _jalan_ke(t: Vector3, laju: float, dt: float) -> bool:
	if _agen.target_position.distance_to(t) > 0.4:
		_agen.target_position = t
	var berikut: Vector3 = _agen.get_next_path_position()
	if _agen.is_navigation_finished():
		_berhenti(dt)
		return true
	var arah: Vector3 = berikut - global_position
	arah.y = 0.0
	if arah.length() > 0.02:
		arah = arah.normalized()
		arah = (arah + dunia.pisah(self) * 0.6).normalized()
	_hadap(arah, dt)
	velocity.x = move_toward(velocity.x, arah.x * laju, dt * 9.0)
	velocity.z = move_toward(velocity.z, arah.z * laju, dt * 9.0)
	return false


func _berhenti(dt: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, dt * 10.0)
	velocity.z = move_toward(velocity.z, 0.0, dt * 10.0)


func dorong(arah: Vector3, kuat: float) -> void:
	arah.y = 0.0
	_dorong = arah.normalized() * kuat * (0.25 if jenis in ["selam_berat", "pemburu"] else 1.0)


func _physics_process(dt: float) -> void:
	_jam += dt
	_t += dt
	if st == S.MATI:
		return
	if not is_on_floor():
		velocity.y -= _g * dt
	_cek -= dt
	if _cek <= 0.0:
		_cek = 0.15
		if st in [S.DIAM, S.KELUYUR, S.SELIDIK] and melihat():
			_lihat_t += 0.15
			if _lihat_t >= (0.3 if jarak() < 5.0 else 0.6):
				pos_tahu = dunia.kaki_pemain()
				_ganti(S.KEJAR)
				dunia.sfx(jenis + "_lihat", global_position)
		else:
			_lihat_t = 0.0
	match st:
		S.DIAM:
			_berhenti(dt)
			if _t > 6.0:
				_ganti(S.KELUYUR)
				pos_tahu = dunia.titik_acak(rumah, 4.0)
		S.KELUYUR:
			if _jalan_ke(pos_tahu, float(c["jalan"]), dt) or _t > 9.0:
				_ganti(S.DIAM)
		S.SELIDIK:
			if _jalan_ke(pos_tahu, float(c["kejar"]) * 0.75, dt) and _t > 3.0 or _t > 14.0:
				pos_tahu = rumah
				_ganti(S.KELUYUR)
		S.KEJAR: _kejar(dt)
		S.ANCANG: _ancang(dt)
		S.PULIH:
			_berhenti(dt)
			if _t > float(c["pulih"]):
				_ganti(S.KEJAR)
		S.LIMBUNG:
			_berhenti(dt)
			if _t > (0.9 if jenis != "anakan" else 0.5):
				_ganti(S.KEJAR)
		S.MUNDUR:
			if _jalan_ke(pos_tahu, float(c["kejar"]) * 1.2, dt) or _t > 14.0:
				if dunia.tak_terlihat(global_position) or _t > 14.0:
					pergi.emit(self)
	if _dorong.length() > 0.05:
		velocity.x += _dorong.x
		velocity.z += _dorong.z
		_dorong = Vector3.ZERO
	move_and_slide()
	_pantau_macet(dt)
	_gerakkan(dt)


func _kejar(dt: float) -> void:
	if not dunia.boleh_kejar(self):
		pos_tahu = rumah
		_ganti(S.KELUYUR)
		return
	if melihat():
		_hilang = 0.0
		pos_tahu = dunia.kaki_pemain()
	else:
		_hilang += dt
		if _hilang > (9.0 if jenis == "pemburu" else 5.0):
			_hilang = 0.0
			_ganti(S.SELIDIK)
			return
		if _hilang < 1.5 or jenis == "pemburu":
			pos_tahu = dunia.kaki_pemain()
	var d: float = jarak()
	if d <= float(c["jangkau"]) * 0.85 and absf(dunia.kaki_pemain().y - global_position.y) < 1.4 and _bebas_ke(dunia.kaki_pemain() + Vector3(0, 1.0, 0)):
		_hadap(dunia.kaki_pemain() - global_position, dt, 10.0)
		_berhenti(dt)
		if dunia.minta_hak(self):
			_ganti(S.ANCANG)
			_pukul = false
			dunia.sfx(jenis + "_serang", global_position)
		return
	_jalan_ke(pos_tahu, float(c["kejar"]) * (1.0 if jenis != "awak" or _hilang > 0.0 or d > 2.5 else 1.25), dt)


func _ancang(dt: float) -> void:
	var lama: float = float(c["ancang"]) * (1.35 if int(dunia.sesi.mode) == 0 else 1.0)
	_berhenti(dt)
	if _t < lama * 0.7:
		_hadap(dunia.kaki_pemain() - global_position, dt, 5.0)
	elif jenis in ["anakan", "pemburu", "awak"] and _t < lama and jarak() > 0.9:
		velocity.x = -global_transform.basis.z.x * 2.6
		velocity.z = -global_transform.basis.z.z * 2.6
	if _t >= lama and not _pukul:
		_pukul = true
		var arah: Vector3 = dunia.kaki_pemain() - global_position
		arah.y = 0.0
		if jarak() <= float(c["jangkau"]) and (jarak() < 0.7 or arah.normalized().dot(-global_transform.basis.z) > 0.45):
			dunia.lukai(self, float(c["luka"]))
		dunia.sfx("dentum" if jenis == "selam_berat" else "cakar", global_position)
	if _t >= lama + 0.25:
		_ganti(S.PULIH)


func _pantau_macet(dt: float) -> void:
	if st in [S.KEJAR, S.SELIDIK, S.KELUYUR, S.MUNDUR] and _datar(global_position, _pos_lalu) < 0.25 * dt and not _agen.is_navigation_finished():
		_macet += dt
		if _macet > 2.5:
			_macet = 0.0
			if st == S.KEJAR:
				_dorong = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 1.5
			else:
				pos_tahu = dunia.titik_acak(global_position, 3.0)
				_agen.target_position = pos_tahu
	else:
		_macet = 0.0
	_pos_lalu = global_position


# ------------------------------------------------------------------ luka
## Pengali kerusakan menurut titik kena: kepala; selam berat kebal dari depan dan lemah di tabung punggung.
func pengali(p: Vector3, arah: Vector3, kepala: float) -> float:
	var t: float = p.y - global_position.y
	if jenis == "selam_berat":
		var dari_belakang: float = Vector3(arah.x, 0, arah.z).normalized().dot(-global_transform.basis.z)
		if dari_belakang > 0.4 and t > 0.7 and t < 1.75:
			return 2.4
		return 0.45
	if float(c["kepala"]) > 0.0 and t > float(c["tinggi"]) - float(c["kepala"]) - 0.12:
		return kepala
	return 1.0


func hit(p: Vector3, dmg: float, _by: Node) -> void:
	if st == S.MATI:
		return
	hp -= dmg
	_luka_limbung += dmg
	dunia.percik(p, jenis)
	dunia.sfx("peluru_daging", p)
	dunia.sfx(jenis + "_sakit", p)
	pos_tahu = dunia.kaki_pemain()
	if hp <= 0.0:
		if jenis == "pemburu":
			_mundur()
		else:
			mati()
		return
	if _luka_limbung >= float(c["limbung"]) and st != S.MUNDUR:
		_luka_limbung = 0.0
		_ganti(S.LIMBUNG)
	elif st in [S.DIAM, S.KELUYUR, S.SELIDIK]:
		_ganti(S.KEJAR)


func _mundur() -> void:
	hp = 1.0e6
	collision_layer = 0
	pos_tahu = dunia.titik_mundur(self)
	_ganti(S.MUNDUR)
	dunia.sfx(jenis + "_mati", global_position)
	dunia.jatuhkan_hadiah(self)


func mati() -> void:
	_ganti(S.MATI)
	collision_layer = 0
	velocity = Vector3.ZERO
	tewas.emit(self)
	dunia.sfx(jenis + "_mati", global_position)
	var tw := create_tween()
	if _rupa:
		_rupa.mati()
		tw.tween_interval(_rupa.lama("mati") * 0.62)      # tubuh menyentuh lantai
	else:
		tw.tween_property(_model, "rotation:x", (PI / 2.0) * 0.96, 0.75).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(_model, "position:y", 0.22, 0.75)
	tw.tween_callback(func() -> void: dunia.sfx("benda", global_position))
	tw.tween_interval(25.0)
	tw.tween_callback(func() -> void:
		if dunia.tak_terlihat(global_position):
			queue_free())


# ------------------------------------------------------------------ gerak tubuh
## Klip dipilih dari keadaan; pukulan mendarat tepat saat ancang habis.
func _gerakkan(_dt: float) -> void:
	if _rupa == null or st == S.MATI:
		return
	var baru: bool = int(st) != _rupa_st
	var lalu := _rupa_st
	_rupa_st = int(st)
	if hp < _rupa_hp:
		_rupa.kilat()
	_rupa_hp = hp
	if baru:
		_rupa.mata_nyala = 1.75 if mengejar() else 1.0
		match st:
			S.ANCANG:
				_rupa.serang_dalam(float(c["ancang"]) * (1.35 if int(dunia.sesi.mode) == 0 else 1.0) - _t, "serang" if randf() < 0.6 else "serang2")
				return
			S.LIMBUNG:
				_rupa.mainkan("limbung", _rupa.lama("limbung") / (0.95 if jenis != "anakan" else 0.55), 0.05)
				return
			S.KEJAR:
				if lalu in [S.DIAM, S.KELUYUR] and jarak() > 4.0:
					_rupa.mainkan("teriak", 1.35, 0.12)
	if st == S.ANCANG:
		return
	var laju: float = Vector2(velocity.x, velocity.z).length()
	if _rupa.klip in ["serang", "serang2", "limbung", "teriak"] and not _rupa.selesai() and laju < 0.5:
		return
	_rupa.langkah(laju)
