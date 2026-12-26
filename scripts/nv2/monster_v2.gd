class_name NV2Monster
extends CharacterBody3D
## Makhluk NEREVOID V2.2 (turunan scripts/game/monster.gd, V1 tidak disentuh).
## Empat jenis (NV2 10): perayap (Biasa), pendengar, penyelam (Cepat), penghantam (Tank).
## Semua keputusan serangan lewat pengelola (NV2Threat, properti `mgr`): hak serang tunggal, ID serangan,
## kerusakan sekali per pasangan, tanda (visual + bunyi + takarir) sebelum setiap bahaya.
## Tidak memakai Game/Player V1: pemain dibaca lewat duck-typing (global_position, velocity, crouching).

signal mati_sig(m: NV2Monster)

const Rupa := preload("res://scripts/nv3/rupa_makhluk.gd")

enum S { DORMANT, KEDATANGAN, IDLE, PATROL, SELIDIK, MENGAMATI, CHASE, ANCANG, TERJANG, PULIH_SERANG,
	SEARCH, STAGGER, MUNDUR, K2_MENUJU, K2_TERPIKAT, K2_PULIH, DEAD }

## Semua angka adalah usulan penyeimbangan NV2 10 yang dapat disetel (satu set di sini).
const CFG := {
	"perayap": {"nama": "Perayap", "hp": 80.0, "walk": 1.8, "run": 4.2, "sight": 12.0, "fov": 70.0,
		"hear": 0.6, "pct": 20.0, "windup": 0.6, "melee_windup": 0.45, "lunge_speed": 7.5, "lunge_max": 3.4,
		"recover_hit": 0.9, "recover_miss": 1.4, "hit_r": 1.1, "reach_melee": 1.5, "attack_range": 3.8,
		"height": 1.8, "radius": 0.4, "lose": 3.0, "invest": 3.2},
	"pendengar": {"nama": "Pendengar", "hp": 70.0, "walk": 1.4, "run": 2.6, "sight": 0.0, "fov": 0.0,
		"hear": 1.0, "pct": 25.0, "windup": 0.5, "melee_windup": 0.5, "lunge_speed": 0.0, "lunge_max": 0.0,
		"recover_hit": 1.2, "recover_miss": 1.2, "hit_r": 1.0, "reach_melee": 1.5, "attack_range": 0.0,
		"height": 1.9, "radius": 0.4, "lose": 3.0, "invest": 2.4},
	"penyelam": {"nama": "Penyelam", "hp": 50.0, "walk": 2.5, "run": 4.0, "sight": 15.0, "fov": 120.0,
		"hear": 0.6, "pct": 30.0, "windup": 1.2, "melee_windup": 0.45, "lunge_speed": 11.0, "lunge_max": 16.0,
		"recover_hit": 2.5, "recover_miss": 2.5, "hit_r": 1.1, "reach_melee": 1.4, "attack_range": 16.0,
		"height": 1.0, "radius": 0.4, "lose": 3.0, "invest": 3.6},
	"penghantam": {"nama": "Penghantam", "hp": 99999.0, "walk": 2.4, "run": 3.2, "sight": 9.0, "fov": 100.0,
		"hear": 0.5, "pct": 40.0, "windup": 1.8, "melee_windup": 0.7, "lunge_speed": 8.0, "lunge_max": 18.0,
		"recover_hit": 3.0, "recover_miss": 3.0, "hit_r": 1.6, "reach_melee": 2.2, "attack_range": 18.0,
		"height": 2.3, "radius": 0.65, "lose": 3.0, "invest": 2.8},
}

var kind := "perayap"
var id := ""
var slot: Dictionary = {}
var state: S = S.DORMANT
var cfg: Dictionary = {}
var hp := 80.0
var mgr = null            # NV2Threat (duck-typed)
var player = null         # simpul pemain (duck-typed)
var home := Vector3.ZERO
var patrol_points: Array[Vector3] = []
var escape_pos := Vector3.ZERO
var known_pos := Vector3.ZERO
var tak_terkalahkan := false
var parkir := false             # ditarik pengelola: diam di perlindungan, tanpa persepsi dan serangan

var mode_ancang := 1.0
var mode_search := 4.0

var _agent: NavigationAgent3D
var _parts: Dictionary = {}
var _mats: Array[StandardMaterial3D] = []
var _t := 0.0                   # waktu dalam keadaan ini
var _clock := 0.0
var _gravity: float = 9.8
var _patrol_i := 0
var _wait_t := 0.0
var _last_seen := -100.0
var _lost_t := 0.0
var _noise_kuat := 0.0
var _noise_umur := 0.0
var _cd := 0.0
var _anim := 0.0
var _flash_t := 0.0
var _miring := 0.0
var _attack_id := ""
var _attack_n := 0
var _attack_epoch := 0
var _dir := Vector3.FORWARD
var _melee := false
var _was_melee := false
var _hit_done := false
var _hit_start := Vector3.ZERO
var _punya_hak := false
var _prog_t := 0.0
var _prog_pos := Vector3.ZERO
var _buntu_t := 0.0
var _buntu_n := 0
var _bergerak_cmd := false
var _miring_t := 0.0
var _resume: S = S.PATROL
var _k2_tahan := -1.0
var _k2_sumber := ""
var _arr_t := 0.0
var _req_t := 0.0
var _marka: MeshInstance3D
var _debu: CPUParticles3D
var _rupa: Node3D               # RupaMakhluk; null = bentuk sementara
var _rupa_st := -1
var _toast_pantul := -100.0
var _gesek_ok := true
var _ignore_until := 0.0
var _out_of_view_t := 0.0
var maks_langkah := 0.0          # langkah terbesar per langkah fisika (bukti tanpa teleport)
var _pos_akhir := Vector3.INF
var jejak: Array = []           # catatan uji: [{t, aksi}] (maks 60)


func konfigurasi(k: String, mid: String, slot_def: Dictionary, m, p, mode: int) -> void:
	kind = k
	id = mid
	slot = slot_def
	mgr = m
	player = p
	cfg = CFG[k]
	hp = float(cfg.hp)
	tak_terkalahkan = (k == "penghantam")
	mode_ancang = 1.5 if mode == 0 else 1.0
	mode_search = 6.0 if mode == 2 else 4.0
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))


func _ready() -> void:
	if cfg.is_empty():
		cfg = CFG[kind]
	add_to_group("monster_v2")
	collision_layer = 4
	collision_mask = 1
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.4
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = float(cfg.radius)
	cap.height = float(cfg.height)
	cs.shape = cap
	cs.position.y = float(cfg.height) / 2.0
	add_child(cs)
	_agent = NavigationAgent3D.new()
	_agent.path_desired_distance = 0.6
	_agent.target_desired_distance = 0.9
	_agent.path_max_distance = 2.0
	_agent.radius = float(cfg.radius)
	_agent.height = float(cfg.height)
	_agent.avoidance_enabled = false
	add_child(_agent)
	_build_visual()
	_buat_marka()


# ------------------------------------------------------------------ visual (bentuk sementara, sama dengan V1)
func _mat(c: Color, rough := 0.8, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	_mats.append(m)
	return m


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 8
	c.rings = 3
	return c


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 10
	s.rings = 5
	return s


func _box(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = sz
	return b


func _build_visual() -> void:
	var root := Node3D.new()
	root.name = "Model"
	add_child(root)
	_parts["root"] = root
	_rupa = Rupa.buat(kind)
	if _rupa:
		root.add_child(_rupa)
		if kind == "penghantam":
			_buat_debu()
		return
	match kind:
		"perayap":
			var skin := _mat(Color(0.34, 0.38, 0.31), 0.9)
			var dark := _mat(Color(0.2, 0.23, 0.2), 0.9)
			var body := _pivot(root, Vector3(0, 1.1, 0))
			_parts["body"] = body
			_part(body, _capsule(0.3, 0.9), Vector3.ZERO, skin).scale = Vector3(1.0, 1.0, 0.8)
			_part(body, _box(Vector3(0.12, 0.5, 0.1)), Vector3(0, 0.15, 0.28), dark)
			var head := _pivot(body, Vector3(0, 0.62, -0.12))
			_parts["head"] = head
			_part(head, _sphere(0.2), Vector3.ZERO, skin).scale = Vector3(1.1, 0.8, 1.2)
			for s in [-1.0, 1.0]:
				var arm := _pivot(body, Vector3(0.36 * s, 0.4, 0))
				_part(arm, _capsule(0.1, 0.75), Vector3(0, -0.3, 0), skin)
				_parts["arm" + ("L" if s < 0 else "R")] = arm
				var leg := _pivot(root, Vector3(0.16 * s, 0.82, 0))
				_part(leg, _capsule(0.12, 0.8), Vector3(0, -0.38, 0), dark)
				_parts["leg" + ("L" if s < 0 else "R")] = leg
		"pendengar":
			var skin := _mat(Color(0.58, 0.6, 0.62), 0.85)
			var ochre := _mat(Color(0.62, 0.45, 0.2), 0.7)
			var body := _pivot(root, Vector3(0, 1.2, 0))
			_parts["body"] = body
			_part(body, _capsule(0.2, 0.9), Vector3.ZERO, skin).scale = Vector3(0.9, 1.0, 0.7)
			var head := _pivot(body, Vector3(0, 0.66, -0.1))
			_parts["head"] = head
			_part(head, _sphere(0.17), Vector3.ZERO, skin).scale = Vector3(0.9, 1.25, 1.0)
			for s in [-1.0, 1.0]:
				var fold := _part(head, _sphere(0.2), Vector3(0.17 * s, -0.04, 0.1), ochre)
				fold.scale = Vector3(0.18, 1.0, 0.7)
				var arm := _pivot(body, Vector3(0.27 * s, 0.4, 0))
				_part(arm, _capsule(0.06, 1.0), Vector3(0, -0.45, 0), skin)
				_parts["arm" + ("L" if s < 0 else "R")] = arm
				var leg := _pivot(root, Vector3(0.12 * s, 0.85, 0))
				_part(leg, _capsule(0.08, 0.85), Vector3(0, -0.4, 0), skin)
				_parts["leg" + ("L" if s < 0 else "R")] = leg
		"penyelam":
			var skin := _mat(Color(0.28, 0.34, 0.42), 0.8)
			var body := _pivot(root, Vector3(0, 0.5, 0))
			_parts["body"] = body
			_part(body, _capsule(0.2, 1.0), Vector3.ZERO, skin, Vector3(90, 0, 0))
			var head := _pivot(body, Vector3(0, 0.05, -0.62))
			_parts["head"] = head
			_part(head, _sphere(0.14), Vector3.ZERO, skin).scale = Vector3(0.8, 0.7, 1.4)
			var eye := _mat(Color(0.9, 0.7, 0.3), 0.3, 1.5)
			_part(head, _sphere(0.025), Vector3(0.08, 0.04, -0.15), eye)
			_part(head, _sphere(0.025), Vector3(-0.08, 0.04, -0.15), eye)
			var tail := _pivot(body, Vector3(0, 0, 0.55))
			_part(tail, _box(Vector3(0.05, 0.08, 0.8)), Vector3(0, 0, 0.35), skin)
			_parts["tail"] = tail
			for i in 4:
				var sx := -1.0 if i % 2 == 0 else 1.0
				var front := i < 2
				var leg := _pivot(root, Vector3(0.2 * sx, 0.45, -0.3 if front else 0.35))
				_part(leg, _capsule(0.05, 0.55 if front else 0.45), Vector3(0.04 * sx, -0.2, 0), skin, Vector3(0, 0, 10 * sx))
				_parts[("leg" if front else "hind") + ("L" if sx < 0 else "R")] = leg
		"penghantam":
			var plate := _mat(Color(0.18, 0.18, 0.19), 0.95)
			var skin := _mat(Color(0.42, 0.4, 0.36), 0.9)
			var body := _pivot(root, Vector3(0, 1.35, 0))
			_parts["body"] = body
			_part(body, _box(Vector3(1.2, 0.95, 0.8)), Vector3.ZERO, plate)
			_part(body, _box(Vector3(1.4, 0.4, 0.9)), Vector3(0, 0.4, 0.05), plate)
			_part(body, _box(Vector3(0.8, 0.6, 0.6)), Vector3(0, -0.5, 0), skin)
			var head := _pivot(body, Vector3(0, 0.6, -0.4))
			_parts["head"] = head
			_part(head, _sphere(0.2), Vector3.ZERO, skin).scale = Vector3(1.0, 0.8, 1.0)
			for s in [-1.0, 1.0]:
				var arm := _pivot(body, Vector3(0.75 * s, 0.35, 0))
				_part(arm, _capsule(0.22, 1.4), Vector3(0, -0.55, 0), plate)
				_part(arm, _box(Vector3(0.4, 0.3, 0.4)), Vector3(0, -1.2, 0), skin)
				_parts["arm" + ("L" if s < 0 else "R")] = arm
				var leg := _pivot(root, Vector3(0.3 * s, 0.9, 0))
				_part(leg, _capsule(0.2, 0.9), Vector3(0, -0.4, 0), skin)
				_parts["leg" + ("L" if s < 0 else "R")] = leg
			_buat_debu()


func _buat_debu() -> void:
	## serbuk dan serpihan pertanda terjangan
	_debu = CPUParticles3D.new()
	_debu.emitting = false
	_debu.amount = 24
	_debu.lifetime = 0.9
	_debu.direction = Vector3(0, 1, 0)
	_debu.spread = 60.0
	_debu.initial_velocity_min = 0.8
	_debu.initial_velocity_max = 2.2
	_debu.gravity = Vector3(0, -3.0, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.06, 0.06, 0.06)
	_debu.mesh = bm
	_debu.position = Vector3(0, 0.1, 0.6)
	add_child(_debu)


func _buat_marka() -> void:
	## garis peringatan di lantai sepanjang lintasan terjangan (padanan visual tanpa suara)
	_marka = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.5 if kind != "penghantam" else 1.2, 0.03, 1.0)
	_marka.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.25, 0.1, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color(1.0, 0.2, 0.1)
	m.emission_energy_multiplier = 0.8
	_marka.material_override = m
	_marka.top_level = true
	_marka.visible = false
	_marka.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_marka)


func _tampil_marka(panjang: float) -> void:
	if _marka == null:
		return
	(_marka.mesh as BoxMesh).size.z = maxf(panjang, 0.5)
	var mid := global_position + _dir * (panjang * 0.5) + Vector3(0, 0.04, 0)
	_marka.global_transform = Transform3D(Basis.looking_at(_dir, Vector3.UP), mid)
	_marka.visible = true


## Rupa berangka: pilih klip dari keadaan. Pukulan mendarat tepat saat ancang habis.
func _animasi_rupa(delta: float) -> void:
	var baru := int(state) != _rupa_st
	var lalu := _rupa_st
	_rupa_st = int(state)
	if _flash_t > 0.0:
		if _flash_t >= 0.12:
			_rupa.kilat()
		_flash_t -= delta
	if _debu:
		_debu.emitting = state == S.ANCANG or state == S.TERJANG
	_miring = move_toward(_miring, 0.5 if state == S.SELIDIK and _miring_t > 0.0 else 0.0, delta * 2.5)
	_rupa.putar_tulang("kepala", Vector3.BACK, _miring)
	if baru:
		_rupa.mata_nyala = 1.75 if state in [S.CHASE, S.ANCANG, S.TERJANG] else 1.0
		match state:
			S.KEDATANGAN:
				_rupa.mainkan("teriak", _rupa.lama("teriak") / 1.5)
				return
			S.ANCANG:
				var need: float = (float(cfg.melee_windup) if _melee else float(cfg.windup)) * mode_ancang
				if _melee or not _rupa.punya("ancang"):
					_rupa.serang_dalam(need - _t, "serang" if _attack_n % 3 != 2 else "serang2")
				else:
					_rupa.mainkan("ancang", _rupa.lama("ancang") / need, 0.12)
				return
			S.TERJANG:
				_rupa.mainkan("terjang", 1.0, 0.07)
				return
			S.STAGGER:
				_rupa.mainkan("limbung", _rupa.lama("limbung") / (0.6 if kind != "penghantam" else 1.1), 0.05)
				return
			S.PULIH_SERANG:
				if lalu == S.TERJANG:
					_rupa.mainkan("limbung", 0.85, 0.1)
				return
	if state in [S.ANCANG, S.TERJANG]:
		return
	# sisa ayunan serangan, limbung, teriak: tunggu habis selama ia tidak sedang berjalan
	var spd := Vector2(velocity.x, velocity.z).length()
	if _rupa.klip in ["serang", "serang2", "limbung", "teriak", "ancang"] and not _rupa.selesai() and spd < 0.6:
		return
	_rupa.langkah(spd)


func _animate(delta: float) -> void:
	if _rupa:
		if state != S.DEAD:
			_animasi_rupa(delta)
		return
	var spd := Vector2(velocity.x, velocity.z).length()
	_anim += delta * (2.0 + spd * 2.2)
	var sw := sin(_anim) * clampf(spd / 3.0, 0.0, 1.0) * 0.7
	var body: Node3D = _parts.get("body")
	var root: Node3D = _parts["root"]
	if state == S.DEAD:
		return
	if _parts.has("legL"):
		(_parts.legL as Node3D).rotation.x = sw
		(_parts.legR as Node3D).rotation.x = -sw
	if _parts.has("hindL"):
		(_parts.hindL as Node3D).rotation.x = -sw
		(_parts.hindR as Node3D).rotation.x = sw
	var ancang := state == S.ANCANG
	if _parts.has("armL"):
		var raise := -1.5 if (ancang and (_melee or kind == "penghantam")) else 0.0
		(_parts.armL as Node3D).rotation.x = -sw * 0.8 + raise
		(_parts.armR as Node3D).rotation.x = sw * 0.8 + raise
	if _parts.has("tail"):
		(_parts.tail as Node3D).rotation.y = sin(_anim * 1.5) * 0.4
	if _parts.has("head"):
		var tilt := 0.5 if (state == S.SELIDIK and _miring_t > 0.0) else 0.0
		(_parts.head as Node3D).rotation.z = lerpf((_parts.head as Node3D).rotation.z, tilt, minf(1.0, delta * 8.0))
	if body:
		var lean := 0.0
		if state == S.CHASE or state == S.TERJANG:
			lean = 0.18
		if ancang:
			lean = 0.45   # bahu/tubuh merendah sebelum menerjang
		body.rotation.x = lerpf(body.rotation.x, lean, minf(1.0, delta * 8.0))
	root.position.y = lerpf(root.position.y, -0.18 if ancang else 0.0, minf(1.0, delta * 8.0))
	if state == S.STAGGER or state == S.PULIH_SERANG:
		root.rotation.x = lerpf(root.rotation.x, -0.15, minf(1.0, delta * 10.0))
	else:
		root.rotation.x = lerpf(root.rotation.x, 0.0, minf(1.0, delta * 8.0))
	if _debu:
		_debu.emitting = state == S.ANCANG or state == S.TERJANG
	if _flash_t > 0.0:
		_flash_t -= delta
		for m in _mats:
			m.emission_enabled = _flash_t > 0.0
			m.emission = Color(1.0, 0.2, 0.1)
			m.emission_energy_multiplier = 1.5


# ------------------------------------------------------------------ util
func _catat(aksi: String) -> void:
	jejak.append({"t": _clock, "aksi": aksi})
	if jejak.size() > 60:
		jejak.pop_front()


func _eye() -> Vector3:
	return global_position + Vector3(0, float(cfg.height) * 0.9, 0)


func _nav_ready() -> bool:
	return _agent != null and NavigationServer3D.map_get_iteration_id(_agent.get_navigation_map()) > 0


func _face(dir: Vector3, delta: float, rate := 8.0) -> void:
	dir.y = 0.0
	if dir.length() < 0.01:
		return
	var target := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target, minf(1.0, delta * rate))


func _hadap_langsung(dir: Vector3) -> void:
	dir.y = 0.0
	if dir.length() > 0.01:
		rotation.y = atan2(-dir.x, -dir.z)


func _blocked(to: Vector3, from_ := Vector3.INF) -> bool:
	## true bila garis ke `to` terhalang geometri dunia (lapisan 1)
	var a := _eye() if from_ == Vector3.INF else from_
	var q := PhysicsRayQueryParameters3D.create(a, to, 1)
	q.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _random_nav_point(center: Vector3, r: float) -> Vector3:
	var map := _agent.get_navigation_map()
	for i in 6:
		var off := Vector3(randf_range(-r, r), 0, randf_range(-r, r))
		var p := NavigationServer3D.map_get_closest_point(map, center + off)
		if p.distance_to(center + off) < 2.5:
			return p
	return NavigationServer3D.map_get_closest_point(map, center)


## Penghantam memakai peta kedua (jaring agen berat, layer 2); peta ini punya tautan pintu sendiri.
func pakai_peta_berat(rid: RID) -> void:
	if _agent != null:
		_agent.set_navigation_map(rid)
		_agent.navigation_layers = 2


func _go(target: Vector3) -> void:
	_agent.target_position = target


func _step_nav(speed: float, delta: float) -> bool:
	## bergerak sepanjang jalur navigasi; true bila navigasi selesai
	if not _nav_ready():
		return false
	if _agent.is_navigation_finished():
		return true
	var nxt := _agent.get_next_path_position()
	var dir := nxt - global_position
	dir.y = 0.0
	if dir.length() > 0.02:
		dir = dir.normalized()
	_bergerak_cmd = true
	velocity.x = move_toward(velocity.x, dir.x * speed, 18.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, 18.0 * delta)
	_face(dir, delta)
	return false


func _stop(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)


func set_state(s: S) -> void:
	if _punya_hak and s != S.ANCANG and s != S.TERJANG:
		_lepas_hak()        # hak serang selalu kembali bila keluar dari fase serang (dibatalkan, dipaksa, diganti)
		if _marka:
			_marka.visible = false
	state = s
	_t = 0.0
	_buntu_t = 0.0


func _pemain_ada() -> bool:
	return player != null and is_instance_valid(player)


func _pemain_kaki() -> Vector3:
	return mgr.kaki_pemain()


func _pemain_hidup() -> bool:
	return mgr.pemain_hidup()


func _jarak_datar_pemain() -> float:
	var pk: Vector3 = _pemain_kaki()
	return Vector2(pk.x - global_position.x, pk.z - global_position.z).length()


func _dy_pemain() -> float:
	return absf((mgr.kaki_pemain() as Vector3).y - global_position.y)


# ------------------------------------------------------------------ persepsi
func _lihat_pemain() -> bool:
	if not _pemain_ada() or not _pemain_hidup():
		return false
	if float(cfg.sight) <= 0.0:
		return false
	if _dy_pemain() > 2.6:
		return false
	var pk: Vector3 = _pemain_kaki()
	var dist := _jarak_datar_pemain()
	var sight := float(cfg.sight) * (0.65 if mgr.pemain_jongkok() else 1.0) * (1.3 if mgr.pemain_senter() else 1.0)
	if dist > sight:
		return false
	var to := pk - global_position
	var fwd := -global_transform.basis.z
	var flat := Vector3(to.x, 0, to.z).normalized()
	var ang := rad_to_deg(acos(clampf(fwd.dot(flat), -1.0, 1.0)))
	if ang > float(cfg.fov) * 0.5 and dist > 2.5:
		return false
	return not _blocked(mgr.mata_pemain())


func _kontak_langsung() -> bool:
	if not _pemain_ada() or not _pemain_hidup():
		return false
	return _jarak_datar_pemain() <= float(cfg.reach_melee) and _dy_pemain() < 1.6 and not _blocked(mgr.dada_pemain())


func dengar(pos: Vector3, radius: float, jenis: String, kuat_ekstra := 1.0) -> bool:
	## dipanggil pengelola. true bila bunyi diterima (makhluk tertarik menyelidik).
	if state == S.DEAD or state == S.DORMANT or state == S.KEDATANGAN or not is_inside_tree():
		return false
	if state in [S.K2_MENUJU, S.K2_TERPIKAT, S.K2_PULIH, S.MUNDUR, S.ANCANG, S.TERJANG, S.PULIH_SERANG]:
		return false      # K-2 aktif dan terjangan yang sudah dimulai mengalahkan bunyi lain
	if _clock < _ignore_until or parkir:
		return false
	var mult := 1.0
	if jenis == "langkah" or jenis == "lari":
		mult = float(cfg.hear)
	var r := radius * mult * kuat_ekstra
	var d := global_position.distance_to(pos)
	var dy := absf(pos.y - global_position.y)
	if dy > 3.5:
		return false      # dek lain: tidak terdengar
	if d > r:
		return false
	if not mgr.boleh_tuju(pos):
		return false
	if not mgr.dapat_dijangkau(self, pos, maxf(r * 2.5, 10.0)):
		return false      # sektor sumber tak terjangkau (sekat kedap tertutup memutus)
	var kuat := r / maxf(d, 1.0)
	_noise_umur = 0.0
	# tidak mengganti sasaran yang masih segar dan lebih kuat
	if state == S.SELIDIK and kuat < _noise_kuat * 0.95 and _noise_umur < 3.0:
		return true
	_noise_kuat = kuat
	known_pos = pos
	# serangan tembakan memanggil pengejar (kecuali Pendengar yang buta terhadap pemain)
	if jenis == "tembakan" and kind != "pendengar" and kind != "penghantam" and d < 16.0 and _lihat_pemain():
		_mulai_chase()
		return true
	_mulai_selidik(pos)
	return true


func _mulai_selidik(pos: Vector3) -> void:
	known_pos = pos
	set_state(S.SELIDIK)
	_miring_t = 0.7          # satu gerakan menoleh sebelum berpindah
	_hadap_langsung(pos - global_position)
	_go(pos)
	mgr.tanda(self, "menoleh", global_position)


func _mulai_chase() -> void:
	if not mgr.minta_kejar(self):
		if state != S.MENGAMATI:
			set_state(S.MENGAMATI)
			mgr.tanda(self, "mengamati", global_position)
		return
	if state != S.CHASE:
		set_state(S.CHASE)
		_lost_t = 0.0
		mgr.tanda(self, "mengejar", global_position)


# ------------------------------------------------------------------ logika utama
func aktifkan(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	visible = true
	collision_layer = 4
	collision_mask = 1
	process_mode = Node.PROCESS_MODE_INHERIT
	_prog_pos = pos
	_pos_akhir = Vector3.INF
	set_state(S.KEDATANGAN)
	_arr_t = 0.0


func pindahkan(pos: Vector3) -> void:
	## satu-satunya jalan pindah posisi di luar gerak fisik (pengelola: pemulihan setelah mati/muat, di luar pandangan)
	global_position = pos
	velocity = Vector3.ZERO
	_pos_akhir = Vector3.INF
	_prog_pos = pos
	_catat("dipindahkan pengelola")


func nonaktifkan() -> void:
	_lepas_hak()
	set_state(S.DORMANT)
	visible = false
	collision_layer = 0
	velocity = Vector3.ZERO
	if _marka:
		_marka.visible = false
	if _debu:
		_debu.emitting = false
	process_mode = Node.PROCESS_MODE_DISABLED


func _lepas_hak() -> void:
	if _punya_hak and mgr != null:
		mgr.lepas_hak(self)
	_punya_hak = false


func batalkan_serangan(alasan := "") -> void:
	if state == S.ANCANG or state == S.TERJANG:
		_catat("batal:" + alasan)
		_lepas_hak()
		if _marka:
			_marka.visible = false
		_attack_id = ""
		velocity.x = 0.0
		velocity.z = 0.0
		set_state(S.SEARCH)
		known_pos = global_position
	elif _punya_hak:
		_lepas_hak()


func sedang_serang() -> bool:
	return state == S.ANCANG or state == S.TERJANG


func sedang_terjang() -> bool:
	## ancang atau terjangan terkunci (antrean K-2 menunggu sampai ini selesai)
	return (state == S.ANCANG or state == S.TERJANG) and not _melee


func dalam_kontak() -> bool:
	return _punya_hak and (state == S.ANCANG or state == S.TERJANG)


func hitung_mengejar() -> bool:
	## pukulan kontak langsung (tubuh bersentuhan) memakai hak serang, bukan jatah pengejar
	if state == S.CHASE:
		return true
	if state == S.ANCANG or state == S.TERJANG:
		return not _melee
	return state == S.PULIH_SERANG and not _was_melee


func _physics_process(delta: float) -> void:
	if state == S.DORMANT:
		return
	var _p0 := Time.get_ticks_usec()
	_langkah_fisika(delta)
	if mgr != null:
		var _d := Time.get_ticks_usec() - _p0
		mgr.prof_mon_total += _d
		mgr.prof_mon_puncak = maxi(mgr.prof_mon_puncak, _d)


func _langkah_fisika(delta: float) -> void:
	_clock += delta
	if _pos_akhir != Vector3.INF:
		maks_langkah = maxf(maks_langkah, global_position.distance_to(_pos_akhir))
	if state == S.DEAD:
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= _gravity * delta
		move_and_slide()
		return
	_cd = maxf(0.0, _cd - delta)
	_t += delta
	_noise_umur += delta
	_bergerak_cmd = false
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = -0.5
	if mgr != null and _attack_epoch != mgr.epoch and (state == S.ANCANG or state == S.TERJANG):
		batalkan_serangan("epoch")
	match state:
		S.KEDATANGAN:
			_stop(delta)
			_arr_t += delta
			if _pemain_ada():
				_face(_pemain_kaki() - global_position, delta, 3.0)
			if _arr_t >= 1.5:
				set_state(S.PATROL)
				_pilih_patroli(false)
		S.IDLE:
			_stop(delta)
			_persepsi(delta)
			if _t > 2.0 and not parkir:
				_pilih_patroli(true)
		S.PATROL:
			_persepsi(delta)
			if state == S.PATROL:
				if _step_nav(float(cfg.walk), delta):
					_stop(delta)
					_wait_t += delta
					if _wait_t > 2.0:
						_wait_t = 0.0
						_pilih_patroli(true)
				_pantau_buntu(delta)
		S.SELIDIK:
			_selidik(delta)
		S.MENGAMATI:
			_mengamati(delta)
		S.CHASE:
			_chase(delta)
		S.ANCANG:
			_ancang(delta)
		S.TERJANG:
			_terjang(delta)
		S.PULIH_SERANG:
			_stop(delta)
			if _t >= _recover_time:
				set_state(S.SEARCH)
		S.SEARCH:
			_search(delta)
		S.STAGGER:
			_stop(delta)
			if _t > (0.45 if kind != "penghantam" else 1.0):
				set_state(S.SEARCH)
		S.MUNDUR:
			_mundur(delta)
		S.K2_MENUJU:
			_k2_menuju(delta)
		S.K2_TERPIKAT:
			_stop(delta)
			_k2_kontak(delta)
			if _pemain_ada():
				pass
			if _k2_tahan >= 0.0 and _t >= _k2_tahan:
				mgr.k2_selesai_tahan(self)
		S.K2_PULIH:
			_stop(delta)
			_k2_kontak(delta)
	move_and_slide()
	_pos_akhir = global_position
	_animate(delta)


var _recover_time := 1.0


func _pilih_patroli(maju: bool) -> void:
	set_state(S.PATROL)
	if patrol_points.is_empty():
		_go(home)
		return
	if maju:
		_patrol_i = (_patrol_i + 1) % patrol_points.size()
	_go(patrol_points[_patrol_i])


var _usir_sampai := 0.0


## Diusir dari ruang aman: selama beberapa detik hanya berjalan pulang ke patroli, tidak mengincar pemain.
func usir(detik: float) -> void:
	_usir_sampai = _clock + detik


func sedang_diusir() -> bool:
	return _clock < _usir_sampai


func _persepsi(delta: float) -> void:
	## dipanggil saat IDLE/PATROL/SEARCH/SELIDIK: kontak langsung, lalu sasaran terlihat
	if sedang_diusir():
		return
	if parkir or not _pemain_ada() or not _pemain_hidup():
		return
	if _kontak_langsung():
		_mulai_melee()
		return
	if _lihat_pemain():
		known_pos = _pemain_kaki()
		_last_seen = _clock
		_mulai_chase()


func _selidik(delta: float) -> void:
	_persepsi(delta)
	if state != S.SELIDIK:
		return
	if _miring_t > 0.0:
		_miring_t -= delta
		_stop(delta)
		_face(known_pos - global_position, delta, 10.0)
		return
	if _step_nav(float(cfg.invest), delta):
		set_state(S.SEARCH)
		return
	_pantau_buntu(delta)
	if _t > 25.0:
		set_state(S.SEARCH)


func _search(delta: float) -> void:
	_stop(delta)
	_persepsi(delta)
	if state != S.SEARCH:
		return
	if _t > 1.0 and fmod(_t, 2.0) < delta:
		_go(_random_nav_point(known_pos, 3.0))
	if _t > 1.0:
		_step_nav(float(cfg.walk), delta)
	if _t > mode_search:
		_pilih_patroli(false)


func _mengamati(delta: float) -> void:
	_stop(delta)
	if not _pemain_ada():
		set_state(S.PATROL)
		return
	_face(_pemain_kaki() - global_position, delta, 5.0)
	_req_t += delta
	if _req_t >= 0.5:
		_req_t = 0.0
		if _kontak_langsung():
			_mulai_melee()
			return
		if _lihat_pemain() and mgr.boleh_tuju(_pemain_kaki()):
			_mulai_chase()
			return
	if _t > 6.0:
		set_state(S.SEARCH)


func _chase(delta: float) -> void:
	if not _pemain_ada() or not _pemain_hidup():
		_stop(delta)
		set_state(S.SEARCH)
		return
	if not mgr.boleh_tuju(_pemain_kaki()) and _lihat_pemain():
		# pemain di sektor aman: boleh mengamati dari tepi, tidak masuk
		set_state(S.MENGAMATI)
		return
	if _kontak_langsung():
		_mulai_melee()
		return
	var terlihat := _lihat_pemain()
	if terlihat:
		known_pos = _pemain_kaki()
		_last_seen = _clock
		_lost_t = 0.0
	else:
		_lost_t += delta
	if not terlihat and _lost_t > float(cfg.lose):
		set_state(S.SEARCH)       # hilang kontak: periksa posisi terakhir, cari (4 dtk; 6 pada Sulit), lalu patroli
		return
	_req_t -= delta
	if _req_t <= 0.0:
		_req_t = 0.25
		_go(known_pos)
	var dist := _jarak_datar_pemain()
	if terlihat and _cd <= 0.0 and _dy_pemain() < 1.6:
		var ar := float(cfg.attack_range)
		var min_ar := 0.0
		if kind == "penyelam":
			min_ar = 3.0
		elif kind == "penghantam":
			min_ar = 4.5
		if ar > 0.0 and dist <= ar and dist >= min_ar:
			if _lintasan_bebas(known_pos):
				_mulai_terjang_ancang(known_pos)
				return
	if _step_nav(float(cfg.run), delta):
		_stop(delta)
		set_state(S.SEARCH)
	_pantau_buntu(delta)


func _lintasan_bebas(target: Vector3) -> bool:
	## lintasan lurus ke sasaran: tidak ada penghalang dalam jarak terjangan efektif
	var dir := target - global_position
	dir.y = 0.0
	if dir.length() < 0.1:
		return false
	dir = dir.normalized()
	var panjang := minf(float(cfg.lunge_max), maxf(_jarak_datar_pemain(), 1.0))
	var from_ := global_position + Vector3(0, 0.5, 0)
	for off in [-0.3, 0.0, 0.3]:
		var side: Vector3 = dir.cross(Vector3.UP) * float(off)
		var q := PhysicsRayQueryParameters3D.create(from_ + side, from_ + side + dir * panjang, 1)
		q.exclude = [get_rid()]
		if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			return false
	return true


# --- serangan ---
func _ambil_hak() -> bool:
	if mgr.minta_hak(self):
		_punya_hak = true
		return true
	return false


func _mulai_melee() -> void:
	if _cd > 0.0 or state == S.ANCANG or state == S.TERJANG:
		return
	if not _ambil_hak():
		return
	_attack_n += 1
	_attack_id = "%s#%d" % [id, _attack_n]
	_attack_epoch = mgr.epoch
	_melee = true
	_hit_done = false
	_dir = (_pemain_kaki() - global_position)
	_dir.y = 0.0
	_dir = _dir.normalized() if _dir.length() > 0.01 else -global_transform.basis.z
	_hadap_langsung(_dir)
	_resume = state if state in [S.K2_MENUJU, S.K2_TERPIKAT, S.K2_PULIH] else S.SEARCH
	set_state(S.ANCANG)
	mgr.tanda(self, "ancang_melee", global_position, _attack_id)


func _mulai_terjang_ancang(target: Vector3) -> void:
	if not _ambil_hak():
		return
	_attack_n += 1
	_attack_id = "%s#%d" % [id, _attack_n]
	_attack_epoch = mgr.epoch
	_melee = false
	_hit_done = false
	_dir = target - global_position
	_dir.y = 0.0
	_dir = _dir.normalized()
	_hadap_langsung(_dir)      # arah terkunci sejak ancang: terbaca dan bisa dielakkan
	_resume = S.SEARCH
	set_state(S.ANCANG)
	_tampil_marka(minf(float(cfg.lunge_max), maxf(_jarak_datar_pemain() + 1.5, 3.0)))
	mgr.tanda(self, "ancang", global_position, _attack_id)
	_catat("ancang " + _attack_id)


func _ancang(delta: float) -> void:
	_stop(delta)
	var need: float = (float(cfg.melee_windup) if _melee else float(cfg.windup)) * mode_ancang
	if not _melee:
		_hadap_langsung(_dir)
		_marka_ikuti()
	else:
		_face(_pemain_kaki() - global_position, delta, 14.0)
	if not _pemain_ada() or not _pemain_hidup():
		batalkan_serangan("pemain_tiada")
		return
	if _t < need:
		return
	if _melee:
		_pukulan_melee()
	else:
		_hit_start = global_position
		if _marka:
			_marka.visible = false
		set_state(S.TERJANG)
		mgr.tanda(self, "terjang", global_position, _attack_id)


func _marka_ikuti() -> void:
	if _marka and _marka.visible:
		var panjang := (_marka.mesh as BoxMesh).size.z
		var mid := global_position + _dir * (panjang * 0.5) + Vector3(0, 0.04, 0)
		_marka.global_transform = Transform3D(Basis.looking_at(_dir, Vector3.UP), mid)


func _pukulan_melee() -> void:
	## pukulan jarak dekat sesaat: kena bila pemain masih dalam jangkauan dan tanpa penghalang
	var jauh := _jarak_datar_pemain() > float(cfg.reach_melee) + 0.3 or _dy_pemain() > 1.8
	if not jauh and not _hit_done:
		if mgr.terapkan_kerusakan(self, _attack_id, float(cfg.pct)):
			_hit_done = true
	mgr.tanda(self, "pukul", global_position, _attack_id)
	_selesai_serangan(_hit_done)


func _terjang(delta: float) -> void:
	var spd := float(cfg.lunge_speed)
	if kind == "perayap":
		spd = float(cfg.lunge_speed)
	velocity.x = _dir.x * spd
	velocity.z = _dir.z * spd
	_hadap_langsung(_dir)       # lurus: tidak berbelok selama terjangan
	var moved := Vector2(global_position.x - _hit_start.x, global_position.z - _hit_start.z).length()
	# kena pemain (sekali per pasangan serangan-korban)
	if not _hit_done and _pemain_ada() and _pemain_hidup():
		if _jarak_datar_pemain() <= float(cfg.hit_r) + 0.35 and _dy_pemain() < 1.6:
			if mgr.terapkan_kerusakan(self, _attack_id, float(cfg.pct)):
				_hit_done = true
	if _hit_done:
		_akhiri_terjang("kena")
		return
	# benturan dengan pelindung solid (kolom, dinding, peti)
	if _t > 0.12:
		for i in get_slide_collision_count():
			var col := get_slide_collision(i)
			var n := col.get_normal()
			if absf(n.y) < 0.5 and n.dot(_dir) < -0.5:
				_akhiri_terjang("benturan")
				return
	if moved >= float(cfg.lunge_max) or _t > 3.5:
		_akhiri_terjang("ujung")


func _akhiri_terjang(sebab: String) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_catat("akhir_terjang " + sebab)
	if sebab == "benturan":
		if kind == "penghantam":
			mgr.tanda(self, "benturan", global_position, _attack_id)
			mgr.bunyi(global_position, 20.0, "benda", self)
	if kind == "perayap" and not _hit_done:
		mgr.tanda(self, "tersangkut", global_position, _attack_id)
	_selesai_serangan(_hit_done, sebab)


func _selesai_serangan(kena: bool, sebab := "") -> void:
	_lepas_hak()
	_cd = 0.4
	if _marka:
		_marka.visible = false
	_recover_time = float(cfg.recover_hit) if kena else float(cfg.recover_miss)
	if _melee:
		_recover_time = 1.0
		set_state(_resume if _resume in [S.K2_MENUJU, S.K2_TERPIKAT, S.K2_PULIH] else S.PULIH_SERANG)
		if state == S.PULIH_SERANG:
			known_pos = _pemain_kaki() if _pemain_ada() else global_position
	else:
		set_state(S.PULIH_SERANG)
	_was_melee = _melee
	_melee = false
	_attack_id = ""


# --- mundur, tarik, K-2 ---
func mundur(escape_to: Vector3) -> void:
	_lepas_hak()
	if _marka:
		_marka.visible = false
	escape_pos = escape_to
	set_state(S.MUNDUR)
	_go(escape_to)
	_catat("mundur")


func _mundur(delta: float) -> void:
	if _step_nav(float(cfg.run), delta):
		mgr.mundur_tiba(self)
		return
	_pantau_buntu(delta)
	if global_position.distance_to(escape_pos) < 1.2:
		mgr.mundur_tiba(self)


func k2_menuju(pos: Vector3, sumber: String) -> void:
	_lepas_hak()
	if _marka:
		_marka.visible = false
	_k2_sumber = sumber
	_k2_tahan = -1.0
	known_pos = pos
	set_state(S.K2_MENUJU)
	_go(pos)
	_catat("k2_menuju " + sumber)
	mgr.tanda(self, "menoleh", global_position)


func k2_tahan(detik: float) -> void:
	_k2_tahan = detik
	set_state(S.K2_TERPIKAT)
	velocity = Vector3(0, velocity.y, 0)


func k2_pulih() -> void:
	set_state(S.K2_PULIH)


func k2_lepas() -> void:
	_k2_sumber = ""
	_k2_tahan = -1.0
	if state in [S.K2_MENUJU, S.K2_TERPIKAT, S.K2_PULIH]:
		set_state(S.SEARCH)
		known_pos = global_position


func k2_aktif() -> bool:
	return state in [S.K2_MENUJU, S.K2_TERPIKAT]


func _k2_menuju(delta: float) -> void:
	_k2_kontak(delta)
	if state != S.K2_MENUJU:
		return
	if global_position.distance_to(known_pos) <= 1.4 or _datar(global_position, known_pos) <= 1.4:
		velocity.x = 0.0
		velocity.z = 0.0
		mgr.k2_tiba(self, _k2_sumber)
		return
	if _step_nav(float(cfg.run), delta):
		if _datar(global_position, known_pos) > 2.2:
			mgr.k2_gagal(self, "sasaran_tak_terjangkau")
		else:
			mgr.k2_tiba(self, _k2_sumber)
		return
	_prog_t += delta
	_pantau_buntu(delta)


func _datar(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _k2_kontak(delta: float) -> void:
	## tubuh tetap melukai pemain yang menghalangi jalannya (dengan tanda ancang)
	if _cd <= 0.0 and _kontak_langsung():
		_mulai_melee()


# --- macet ---
func _pantau_buntu(delta: float) -> void:
	_prog_t += delta
	if _prog_t < 1.0:
		return
	_prog_t = 0.0
	var moved := _datar(global_position, _prog_pos)
	_prog_pos = global_position
	if _bergerak_cmd and moved < 0.25:
		_buntu_t += 1.0
	else:
		_buntu_t = 0.0
	if _buntu_t >= 3.0:
		_buntu_t = 0.0
		_buntu_n += 1
		_catat("buntu %d" % _buntu_n)
		if state in [S.K2_MENUJU]:
			mgr.k2_gagal(self, "buntu")
			return
		for i in get_slide_collision_count():
			var c := get_slide_collision(i).get_collider()
			if c is Node and ((c as Node).is_in_group("sekat") or (c as Node).has_meta("pintu")):
				_ignore_until = _clock + 20.0
				set_state(S.SEARCH)
				known_pos = global_position
				return
		if state == S.MUNDUR:
			mgr.mundur_tiba(self)      # tidak bisa mundur lewat rute ini: pengelola memilih perlindungan lain
			return
		if _buntu_n % 3 == 0 and not patrol_points.is_empty():
			_pilih_patroli(true)     # mundur ke jalur patroli bila buntu
		else:
			_go(_random_nav_point(global_position, 4.0))   # jalan memutar yang sah


# ------------------------------------------------------------------ kerusakan terhadap makhluk
func hidup() -> bool:
	return state != S.DEAD


func hit(pos: Vector3, dmg: float, _by: Node) -> void:
	if state == S.DEAD or state == S.DORMANT:
		return
	_flash_t = 0.12
	if tak_terkalahkan:
		# peluru memantul: tanpa kerusakan, menarik perhatian
		if _clock - _toast_pantul > 6.0:
			_toast_pantul = _clock
			mgr.pesan("Peluru memantul • Cari perlindungan", pos, "pantul")
		mgr.percik(pos)
		if not k2_aktif() and state in [S.IDLE, S.PATROL, S.SELIDIK, S.SEARCH] and _pemain_ada():
			_mulai_selidik(_pemain_kaki())
		return
	var head := pos.y > global_position.y + float(cfg.height) - 0.35
	var d := dmg * (2.0 if head else 1.0)
	hp -= d
	mgr.sfx("peluru_daging", pos, -2.0, 25.0)
	mgr.sfx(kind + "_sakit", pos, -3.0, 25.0)
	if hp <= 0.0:
		die()
		return
	if state != S.ANCANG and state != S.TERJANG and not (state in [S.K2_MENUJU, S.K2_TERPIKAT, S.K2_PULIH]):
		set_state(S.STAGGER)


func die() -> void:
	if state == S.DEAD:
		return
	_lepas_hak()
	state = S.DEAD
	collision_layer = 0
	remove_from_group("monster_v2")
	if _marka:
		_marka.visible = false
	if _debu:
		_debu.emitting = false
	mgr.sfx(kind + "_mati", global_position, -2.0, 30.0)
	var root: Node3D = _parts["root"]
	if _rupa:
		_rupa.mati()
	elif is_inside_tree():
		var tw := create_tween()
		tw.tween_property(root, "rotation:x", -1.45, 0.5)
		tw.parallel().tween_property(root, "position:y", 0.12, 0.5)
	mati_sig.emit(self)


func status_ringkas() -> Dictionary:
	return {"id": id, "jenis": kind, "state": S.keys()[state], "hp": hp, "pos": global_position}
