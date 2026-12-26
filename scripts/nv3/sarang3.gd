class_name K3Sarang
extends StaticBody3D
## Sarang karang: diam di lantai, melahirkan Anakan selama pemain dekat, dan bisa ditembak sampai pecah.
## Kampanye mencatat yang pecah lewat penanda "N_<ruang>_<nomor>".

signal pecah(s: K3Sarang)

const HP := 130.0
const TINGGI := 0.95
const JEDA_LAHIR := 7.0
const JARAK_BANGUN := 13.0
const Model := preload("res://scripts/nv3/model_k3.gd")

var id := ""
var dunia: Node
var jenis := "sarang"
var c := {"tinggi": TINGGI, "kepala": 0.0, "r": 0.45}
var hp := HP
var st := 0
var _tumbuh := 0.05
var anak: Array = []
var _lahir := 2.5
var _jam := 0.0
var _kejut := 0.0
var _mati := false
var _model: Node3D
var _telur: Node3D
var _cahaya: OmniLight3D


func _ready() -> void:
	name = "K3_" + id
	collision_layer = 4
	collision_mask = 0
	hp = HP * [0.7, 1.0, 1.25][clampi(int(dunia.sesi.mode), 0, 2)]
	var cs := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.42
	s.height = TINGGI
	cs.shape = s
	cs.position.y = TINGGI / 2.0
	add_child(cs)
	_model = Node3D.new()
	add_child(_model)
	_telur = Model.pasang(_model, "k3_sarang").get("telur")
	_cahaya = OmniLight3D.new()
	_cahaya.light_color = Color(1.0, 0.45, 0.15)
	_cahaya.light_energy = 1.1
	_cahaya.omni_range = 3.2
	_cahaya.shadow_enabled = false
	_cahaya.distance_fade_enabled = true
	_cahaya.distance_fade_begin = 14.0
	_cahaya.distance_fade_length = 4.0
	_cahaya.position.y = 0.9
	add_child(_cahaya)


func hidup() -> bool:
	return not _mati


func hit(p: Vector3, dmg: float, _by: Node) -> void:
	if _mati:
		return
	hp -= dmg
	_kejut = 1.0
	_lahir = minf(_lahir, 1.2)
	dunia.percik(p, "sarang")
	dunia.sfx("peluru_daging", p)
	if hp <= 0.0:
		_pecahkan()


func _pecahkan() -> void:
	_mati = true
	collision_layer = 0
	dunia.sfx("induk_sakit", global_position)
	dunia.sfx("bunuh", global_position)
	for i in 5:
		dunia.percik(global_position + Vector3(randf_range(-0.4, 0.4), randf_range(0.2, 0.9), randf_range(-0.4, 0.4)), "sarang")
	pecah.emit(self)
	if _telur != null:
		_telur.visible = false
	var tw := create_tween()
	tw.tween_property(_model, "scale", Vector3(1.25, 0.8, 1.25), 0.10)
	tw.tween_property(_model, "scale", Vector3(1.1, 0.16, 1.1), 0.45).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_cahaya, "light_energy", 0.0, 0.45)


func _physics_process(dt: float) -> void:
	if _mati:
		return
	_jam += dt
	_kejut = maxf(0.0, _kejut - dt * 4.0)
	var d: float = global_position.distance_to(dunia.kaki_pemain())
	if d < 22.0:
		var n: float = 1.0 + 0.035 * sin(_jam * 2.6) + 0.10 * _kejut
		_tumbuh = minf(1.0, _tumbuh + dt * 0.8)
		_model.scale = Vector3(n, 2.0 - n, n) * ease(_tumbuh, 0.4)
		_cahaya.light_energy = 1.0 + 0.45 * sin(_jam * 2.6) + 1.8 * _kejut
	if d > JARAK_BANGUN or not dunia.pemain.alive or not dunia.sejajar(global_position):
		return
	_lahir -= dt
	if _lahir > 0.0:
		return
	_lahir = JEDA_LAHIR * [1.4, 1.0, 0.8][clampi(int(dunia.sesi.mode), 0, 2)]
	anak = anak.filter(func(x: Variant) -> bool: return is_instance_valid(x) and x.hidup())
	if anak.size() < 2:
		_kejut = 1.0
		var m: Node = dunia.lahirkan(self)
		if m != null:
			anak.append(m)
		else:
			_lahir = 1.0
