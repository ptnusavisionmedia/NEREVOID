class_name RupaMakhluk
extends Node3D
## Rupa makhluk berangka: satu kulit, satu AnimationPlayer yang dimajukan sendiri.
## Hemat: jauh = lebih jarang dimajukan, di luar layar = ditunda lalu disusulkan, bahan dipakai bersama.

const DIR := "res://assets/nadir/models/makhluk/"
const TABEL := preload("res://scripts/nv3/rupa_tabel.gd")
const JARAK_LIHAT := 45.0
const LAJU_MAKS := 2.4

var nama := ""
var ap: AnimationPlayer
var sk: Skeleton3D
var kulit: MeshInstance3D
var klip := ""                     # klip yang sedang jalan
var selalu := false                # uji/foto: abaikan penundaan luar layar
var mata_nyala := 1.0: set = _atur_mata

var _laju := 1.0
var _tunda := 0.0
var _bingkai := 0
var _kena := -1.0                  # detik klip saat pukulan mendarat; sesudahnya laju kembali 1
var _laju_kena := 1.0
var _gugur := false
var _tampak := true
var _kilat_t := 0.0
var _putar := {}                   # tulang -> Quaternion tambahan di ruang induk tulang
var _tulis := {}
var _skala := {}
var _mata_q := 4

static var _bahan_kilat: StandardMaterial3D
static var _bahan_mata := {}


static func buat(nama_: String) -> RupaMakhluk:
	var p := DIR + nama_ + ".glb"
	if not TABEL.KLIP.has(nama_) or not ResourceLoader.exists(p):
		return null
	var ps := load(p) as PackedScene
	if ps == null:
		return null
	var g := ps.instantiate() as Node3D
	var a := g.find_children("*", "AnimationPlayer", true, false)
	var s := g.find_children("*", "Skeleton3D", true, false)
	var m := g.find_children("*", "MeshInstance3D", true, false)
	if a.is_empty() or s.is_empty() or m.is_empty():
		g.free()
		return null
	var r := RupaMakhluk.new()
	r.name = "Rupa"
	r.nama = nama_
	r.add_child(g)
	r.ap = a[0]
	r.sk = s[0]
	r.kulit = m[0]
	r._siapkan()
	return r


func _siapkan() -> void:
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	ap.playback_default_blend_time = 0.0
	for k: String in TABEL.KLIP[nama]:
		var an := ap.get_animation(k) if ap.has_animation(k) else null
		if an and TABEL.KLIP[nama][k][3]:
			an.loop_mode = Animation.LOOP_LINEAR
	kulit.extra_cull_margin = 1.0
	kulit.visibility_range_end = JARAK_LIHAT
	kulit.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if OS.has_feature("mobile"):
		kulit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var t: float = TABEL.TINGGI[nama]
	var v := VisibleOnScreenNotifier3D.new()
	v.aabb = AABB(Vector3(-t, -0.2, -t), Vector3(t * 2.0, t * 1.5, t * 2.0))
	v.screen_entered.connect(func() -> void: _tampak = true)
	v.screen_exited.connect(func() -> void: _tampak = false)
	add_child(v)
	mainkan("diam", randf_range(0.92, 1.08), 0.0)
	ap.advance(randf() * lama("diam"))
	_pasca()


# ------------------------------------------------------------------ klip
func punya(k: String) -> bool:
	return ap.has_animation(k)


func lama(k: String) -> float:
	return ap.get_animation(k).length if ap.has_animation(k) else 0.0


## Detik di dalam klip saat pukulan mendarat; -1 bila klip tidak memukul.
func detik_kena(k: String) -> float:
	var x: Array = TABEL.KLIP[nama].get(k, [0.0, -1.0, 0.0, false])
	return x[1] * lama(k) if x[1] >= 0.0 else -1.0


## Klip berulang yang sama hanya ganti laju; klip sekali jalan selalu mulai dari awal.
func mainkan(k: String, laju := 1.0, campur := 0.18) -> void:
	if _gugur or not ap.has_animation(k):
		return
	_laju = laju
	_kena = -1.0
	if klip == k and ap.get_animation(k).loop_mode != Animation.LOOP_NONE:
		return
	_susul()
	var ulang := klip == k
	klip = k
	if ulang:
		ap.stop(true)
	ap.play(k, campur * laju)          # peralihan dihitung dalam waktu klip


func selesai() -> bool:
	return not ap.is_playing() or ap.current_animation_position >= ap.current_animation_length - 0.001


## Mainkan serangan supaya pukulan mendarat tepat `detik` lagi.
func serang_dalam(detik: float, k := "serang") -> void:
	var h := detik_kena(k)
	if h < 0.0 or _gugur:
		return
	detik = maxf(detik, 0.04)
	mainkan(k, 1.0, minf(0.14, detik * 0.4))
	_laju_kena = h / detik
	var lewat := 0.0
	if _laju_kena > LAJU_MAKS:         # waktu mepet: lewati awal ancang
		_laju_kena = LAJU_MAKS
		lewat = h - detik * LAJU_MAKS
		ap.advance(lewat)
	_kena = h


## Pilih diam/jalan/lari dari laju nyata dan samakan ayunan kaki dengan tanah.
func langkah(laju: float) -> void:
	var t: Dictionary = TABEL.KLIP[nama]
	if laju < 0.12:
		mainkan("diam", 1.0, 0.25)
		return
	var j: float = t["jalan"][2]
	var l: float = t["lari"][2]
	var batas := lerpf(j, l, 0.42 if klip == "lari" else 0.55)
	var k := "lari" if laju > batas else "jalan"
	mainkan(k, clampf(laju / (l if k == "lari" else j), 0.45, 1.7), 0.2)


func mati() -> void:
	mainkan("mati", 1.0, 0.1)
	_gugur = true
	_atur_mata(0.0)


# ------------------------------------------------------------------ kilat, mata, tulang
func kilat() -> void:
	if _bahan_kilat == null:
		_bahan_kilat = StandardMaterial3D.new()
		_bahan_kilat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_bahan_kilat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_bahan_kilat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_bahan_kilat.albedo_color = Color(1.0, 0.34, 0.22, 0.32)
	kulit.material_overlay = _bahan_kilat
	_kilat_t = 0.09


func _atur_mata(v: float) -> void:
	mata_nyala = v
	var q := clampi(roundi(v * 4.0), 0, 12)
	if kulit == null or q == _mata_q or kulit.mesh.get_surface_count() < 2:
		return
	_mata_q = q
	var kunci := "%s:%d" % [nama, q]
	if not _bahan_mata.has(kunci):
		var b := kulit.mesh.surface_get_material(1).duplicate() as StandardMaterial3D
		b.emission_energy_multiplier *= q / 4.0
		_bahan_mata[kunci] = b
	kulit.set_surface_override_material(1, _bahan_mata[kunci] if q != 4 else null)


## Putaran tambahan (radian, sumbu ruang model) di atas klip; dipakai cangkang Induk dan teleng kepala.
func putar_tulang(t: String, sumbu: Vector3, sudut: float) -> void:
	var i := sk.find_bone(t)
	if i < 0:
		return
	if is_zero_approx(sudut):
		_putar.erase(i)
		return
	var ib := sk.get_bone_parent(i)
	var u := sumbu if ib < 0 else sk.get_bone_global_rest(ib).basis.orthonormalized().inverse() * sumbu
	_putar[i] = Quaternion(u.normalized(), sudut)


func skala_tulang(t: String, s: float) -> void:
	var i := sk.find_bone(t)
	if i >= 0:
		_skala[i] = s


func _pasca() -> void:
	for i: int in _putar:
		var q := sk.get_bone_pose_rotation(i)
		if _tulis.has(i) and q.is_equal_approx(_tulis[i][1]):      # klip sudah berhenti menulis tulang ini
			q = _tulis[i][0]
		sk.set_bone_pose_rotation(i, _putar[i] * q)
		_tulis[i] = [q, sk.get_bone_pose_rotation(i)]
	for i: int in _skala:
		sk.set_bone_pose_scale(i, Vector3.ONE * _skala[i])


# ------------------------------------------------------------------ waktu
func _susul() -> void:
	if _tunda > 0.0:
		_maju(_tunda)
		_tunda = 0.0


func _maju(dt: float) -> void:
	if _kena >= 0.0:
		var sisa := (_kena - ap.current_animation_position) / _laju_kena if ap.is_playing() else 0.0
		if dt < sisa:
			ap.advance(dt * _laju_kena)
			return
		ap.advance(maxf(0.0, sisa) * _laju_kena)
		dt -= maxf(0.0, sisa)
		_kena = -1.0
	ap.advance(dt * _laju)


func _process(dt: float) -> void:
	if _kilat_t > 0.0:
		_kilat_t -= dt
		if _kilat_t <= 0.0:
			kulit.material_overlay = null
	_tunda += dt
	if not selalu:
		if not _tampak:
			_tunda = minf(_tunda, 6.0)
			return
		var kam := get_viewport().get_camera_3d()
		var d := kam.global_position.distance_to(global_position) if kam else 0.0
		if d > JARAK_LIHAT + 2.0:
			_tunda = minf(_tunda, 6.0)
			return
		_bingkai += 1
		if d > 12.0 and (_bingkai + get_instance_id()) % (4 if d > 25.0 else 2) != 0:
			return
	_susul()
	_pasca()
	if _gugur and selesai():
		set_process(false)             # diam di pose terakhir
		kulit.material_overlay = null
