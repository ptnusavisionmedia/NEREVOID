class_name Monster
extends CharacterBody3D
## Makhluk uji Proyek Nereid. Empat jenis memakai satu mesin keadaan:
##   biasa (Perayap)  : penguntit lorong, melihat + mendengar
##   pendengar        : buta, pendengaran tajam, tidak melihat pemain yang diam
##   cepat (Penyelam) : pelari rendah, menerjang lalu mundur sejenak
##   tank (Penghantam): subjek berat, menyerbu garis lurus, terpukau bila menabrak
## Model masih berupa bentuk primitif sementara (sampai model Blender dibuat); logika tidak bergantung pada model.

signal died_sig(m: Monster)

enum S { IDLE, PATROL, INVESTIGATE, CHASE, ATTACK, SEARCH, STAGGER, RECOVER, CHARGE, DEAD, DORMANT, AMBUSH }

const CFG := {
	"biasa": {"hp": 80.0, "walk": 1.8, "run": 4.2, "sight": 12.0, "fov": 70.0, "hear": 1.0, "dmg": 25.0, "cd": 1.2,
		"reach": 1.7, "height": 1.8, "radius": 0.4, "lose": 5.0, "name": "Perayap"},
	"pendengar": {"hp": 70.0, "walk": 1.4, "run": 5.2, "sight": 0.0, "fov": 0.0, "hear": 1.6, "dmg": 35.0, "cd": 1.5,
		"reach": 1.8, "height": 1.9, "radius": 0.4, "lose": 3.5, "name": "Pendengar"},
	"cepat": {"hp": 50.0, "walk": 2.5, "run": 6.0, "sight": 15.0, "fov": 120.0, "hear": 1.0, "dmg": 20.0, "cd": 1.3,
		"reach": 1.6, "height": 1.0, "radius": 0.4, "lose": 5.0, "name": "Penyelam"},
	"tank": {"hp": 320.0, "walk": 2.4, "run": 3.5, "sight": 9.0, "fov": 100.0, "hear": 0.8, "dmg": 70.0, "cd": 2.0,
		"reach": 2.4, "height": 2.3, "radius": 0.65, "lose": 8.0, "name": "Penghantam"},
}

var kind := "biasa"
var id := ""
var state: S = S.IDLE
var hp := 80.0
var cfg: Dictionary = {}
var home := Vector3.ZERO
var patrol_radius := 0.0
var patrol_points: Array[Vector3] = []
var known_pos := Vector3.ZERO
var ignore_until := 0.0

var _agent: NavigationAgent3D
var _parts: Dictionary = {}
var _mats: Array[StandardMaterial3D] = []
var _timer := 0.0
var _path_t := 0.0
var _perceive_t := 0.0
var _last_perceived := -100.0
var _atk_phase := 0
var _atk_t := 0.0
var _cd := 0.0
var _anim := 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _stuck_t := 0.0
var _charge_dir := Vector3.ZERO
var _charge_t := 0.0
var _snd_t := 3.0
var _patrol_i := 0
var _flash_t := 0.0
var _speed_cmd := 0.0
var _spawn_state: S = S.IDLE


static func spawn(parent: Node, k: String, pos: Vector3, mid: String, st: S = S.IDLE, radius := 0.0) -> Monster:
	var m := Monster.new()
	m.kind = k
	m.id = mid
	m._spawn_state = st
	m.patrol_radius = radius
	parent.add_child(m)
	m.global_position = pos
	m.home = pos
	return m


func _ready() -> void:
	cfg = CFG[kind]
	hp = cfg.hp
	add_to_group("monster")
	collision_layer = 4
	collision_mask = 1
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.4
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = cfg.radius
	cap.height = cfg.height
	cs.shape = cap
	cs.position.y = cfg.height / 2.0
	add_child(cs)
	_agent = NavigationAgent3D.new()
	_agent.path_desired_distance = 0.6
	_agent.target_desired_distance = 0.9
	_agent.path_max_distance = 2.0
	_agent.radius = cfg.radius
	_agent.height = cfg.height
	_agent.avoidance_enabled = false
	add_child(_agent)
	_build_visual()
	state = _spawn_state
	Game.noise_made.connect(_on_noise)
	_timer = randf_range(0.5, 2.0)


# ------------------------------------------------------------------ visual (bentuk sementara)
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


func _sphere(r: float, sx := 1.0, sy := 1.0, sz := 1.0) -> SphereMesh:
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
	match kind:
		"biasa":
			var skin := _mat(Color(0.34, 0.38, 0.31), 0.9)
			var dark := _mat(Color(0.2, 0.23, 0.2), 0.9)
			var body := _pivot(root, Vector3(0, 1.1, 0))
			_parts["body"] = body
			_part(body, _capsule(0.3, 0.9), Vector3.ZERO, skin).scale = Vector3(1.0, 1.0, 0.8)
			_part(body, _box(Vector3(0.12, 0.5, 0.1)), Vector3(0, 0.15, 0.28), dark)
			var head := _pivot(body, Vector3(0, 0.62, -0.12))
			_parts["head"] = head
			_part(head, _sphere(0.2), Vector3.ZERO, skin).scale = Vector3(1.1, 0.8, 1.2)
			_part(head, _sphere(0.035), Vector3(0.09, 0.03, -0.2), _mat(Color(0.05, 0.05, 0.05), 0.2, 0.0))
			_part(head, _sphere(0.035), Vector3(-0.09, 0.03, -0.2), _mat(Color(0.05, 0.05, 0.05), 0.2, 0.0))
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
		"cepat":
			var skin := _mat(Color(0.28, 0.34, 0.42), 0.8)
			var belly := _mat(Color(0.6, 0.62, 0.62), 0.8)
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
			_part(body, _box(Vector3(0.3, 0.05, 0.9)), Vector3(0, -0.16, 0), belly)
			for i in 4:
				var sx := -1.0 if i % 2 == 0 else 1.0
				var front := i < 2
				var leg := _pivot(root, Vector3(0.2 * sx, 0.45, -0.3 if front else 0.35))
				_part(leg, _capsule(0.05, 0.55 if front else 0.45), Vector3(0.04 * sx, -0.2, 0), skin, Vector3(0, 0, 10 * sx))
				_parts[("leg" if front else "hind") + ("L" if sx < 0 else "R")] = leg
		"tank":
			var plate := _mat(Color(0.18, 0.18, 0.19), 0.95)
			var skin := _mat(Color(0.42, 0.4, 0.36), 0.9)
			var body := _pivot(root, Vector3(0, 1.35, 0))
			_parts["body"] = body
			_part(body, _box(Vector3(1.2, 0.95, 0.8)), Vector3.ZERO, plate)
			_part(body, _box(Vector3(1.4, 0.4, 0.9)), Vector3(0, 0.4, 0.05), plate)
			_part(body, _box(Vector3(0.8, 0.6, 0.6)), Vector3(0, -0.5, 0), skin)
			for i in 3:
				_part(body, _box(Vector3(1.0 - i * 0.1, 0.12, 0.2)), Vector3(0, 0.15 - i * 0.25, 0.42), plate)
			var head := _pivot(body, Vector3(0, 0.6, -0.4))
			_parts["head"] = head
			_part(head, _sphere(0.2), Vector3.ZERO, skin).scale = Vector3(1.0, 0.8, 1.0)
			_part(head, _sphere(0.03), Vector3(0.08, 0.02, -0.18), _mat(Color(0.02, 0.02, 0.02), 0.1))
			_part(head, _sphere(0.03), Vector3(-0.08, 0.02, -0.18), _mat(Color(0.02, 0.02, 0.02), 0.1))
			for s in [-1.0, 1.0]:
				var arm := _pivot(body, Vector3(0.75 * s, 0.35, 0))
				_part(arm, _capsule(0.22, 1.4), Vector3(0, -0.55, 0), plate)
				_part(arm, _box(Vector3(0.4, 0.3, 0.4)), Vector3(0, -1.2, 0), skin)
				_parts["arm" + ("L" if s < 0 else "R")] = arm
				var leg := _pivot(root, Vector3(0.3 * s, 0.9, 0))
				_part(leg, _capsule(0.2, 0.9), Vector3(0, -0.4, 0), skin)
				_parts["leg" + ("L" if s < 0 else "R")] = leg


func _animate(delta: float) -> void:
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
	var lunge := 0.0
	if state == S.ATTACK:
		lunge = clampf(sin(_atk_t * 9.0), 0.0, 1.0)
	if _parts.has("armL"):
		var raise := -1.3 * lunge if state == S.ATTACK else 0.0
		(_parts.armL as Node3D).rotation.x = -sw * 0.8 + raise
		(_parts.armR as Node3D).rotation.x = sw * 0.8 + raise
	if _parts.has("tail"):
		(_parts.tail as Node3D).rotation.y = sin(_anim * 1.5) * 0.4
	if body:
		var lean := 0.0
		if state == S.CHASE or state == S.CHARGE:
			lean = 0.18
		(body as Node3D).rotation.x = lerpf((body as Node3D).rotation.x, lean - lunge * 0.3, minf(1.0, delta * 8.0))
	if state == S.STAGGER:
		root.rotation.x = lerpf(root.rotation.x, -0.2, minf(1.0, delta * 10.0))
	else:
		root.rotation.x = lerpf(root.rotation.x, 0.0, minf(1.0, delta * 8.0))
	if _flash_t > 0.0:
		_flash_t -= delta
		for m in _mats:
			m.emission_enabled = _flash_t > 0.0
			m.emission = Color(1.0, 0.2, 0.1)
			m.emission_energy_multiplier = 1.5


# ------------------------------------------------------------------ util
func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _eye() -> Vector3:
	return global_position + Vector3(0, cfg.height * 0.9, 0)


func _nav_ready() -> bool:
	return NavigationServer3D.map_get_iteration_id(_agent.get_navigation_map()) > 0


func _face(dir: Vector3, delta: float, rate := 8.0) -> void:
	dir.y = 0.0
	if dir.length() < 0.01:
		return
	var target := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target, minf(1.0, delta * rate))


func _blocked(to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(_eye(), to + Vector3(0, 1.0, 0), 1)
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


func _go(target: Vector3) -> void:
	_agent.target_position = target


func _step_nav(speed: float, delta: float) -> bool:
	## bergerak sepanjang jalur navigasi; true bila sudah sampai
	if not _nav_ready():
		return false
	if _agent.is_navigation_finished():
		return true
	var nxt := _agent.get_next_path_position()
	var dir := nxt - global_position
	dir.y = 0.0
	if dir.length() > 0.02:
		dir = dir.normalized()
	_speed_cmd = speed
	velocity.x = move_toward(velocity.x, dir.x * speed, 18.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, 18.0 * delta)
	_face(dir, delta)
	return false


func _stop(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)


func set_state(s: S) -> void:
	state = s
	_timer = 0.0
	_stuck_t = 0.0


# ------------------------------------------------------------------ persepsi
func _on_noise(pos: Vector3, radius: float, nkind: String) -> void:
	if state == S.DEAD or state == S.DORMANT or state == S.AMBUSH or not is_inside_tree():
		return
	if _now() < ignore_until:
		return
	var r: float = radius * float(cfg.hear)
	if kind == "tank" and (nkind == "lari" or nkind == "mesin" or nkind == "getar"):
		r *= 1.5
	var d := global_position.distance_to(pos)
	var dy := absf(pos.y - global_position.y)
	if dy > 3.5:
		d += dy * 3.0
	if d > r:
		return
	if d > 3.0 and _blocked(pos):
		if d > r * 0.6:
			return
	known_pos = pos
	_last_perceived = _now() if (nkind == "tembakan" or nkind == "lari" or nkind == "langkah") else _last_perceived
	match state:
		S.IDLE, S.PATROL, S.SEARCH, S.INVESTIGATE:
			if nkind == "tembakan" and d < 16.0 and kind != "pendengar":
				_last_perceived = _now()
				set_state(S.CHASE)
			else:
				set_state(S.INVESTIGATE)
				_go(known_pos)
				_growl()
		S.CHASE:
			_go(known_pos)


func _growl() -> void:
	var snd := "geram"
	match kind:
		"biasa":
			snd = "gesek" if randf() < 0.5 else "geram"
		"pendengar":
			snd = "klik_pendengar"
		"cepat":
			snd = "cakar"
		"tank":
			snd = "dentum"
	Sfx.play_at(snd, global_position + Vector3(0, 1, 0), -2.0, 35.0)


func _perceive(delta: float) -> bool:
	## true bila saat ini menyadari pemain (lihat atau sentuh)
	_perceive_t -= delta
	var p := Game.player as Player
	if p == null or not p.alive:
		return false
	var to := p.global_position - global_position
	var dist := to.length()
	# sentuhan: pemain yang bergerak sangat dekat selalu terasa
	if dist < 1.2 and p.speed_now > 0.8:
		return true
	if float(cfg.sight) <= 0.0:
		return false
	var rng: float = float(cfg.sight) * (0.65 if p.crouching else 1.0) * (1.3 if p.is_flashlight_on() else 1.0)
	if dist > rng:
		return false
	var fwd := -global_transform.basis.z
	var flat := Vector3(to.x, 0, to.z).normalized()
	var ang := rad_to_deg(acos(clampf(fwd.dot(flat), -1.0, 1.0)))
	if ang > float(cfg.fov) * 0.5 and dist > 2.5:
		return false
	var q := PhysicsRayQueryParameters3D.create(_eye(), p.cam.global_position, 1)
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


# ------------------------------------------------------------------ logika utama
func _physics_process(delta: float) -> void:
	if state == S.DEAD:
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= _gravity * delta
		move_and_slide()
		return
	_cd = maxf(0.0, _cd - delta)
	_timer += delta
	_snd_t -= delta
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = -0.5
	var p := Game.player as Player
	var aware := false
	if state != S.DORMANT and state != S.AMBUSH and state != S.STAGGER and state != S.CHARGE and _now() >= ignore_until:
		aware = _perceive(delta)
	if aware and p:
		known_pos = p.global_position
		_last_perceived = _now()
		if state in [S.IDLE, S.PATROL, S.INVESTIGATE, S.SEARCH]:
			set_state(S.CHASE)
			_growl()
	match state:
		S.IDLE:
			_stop(delta)
			if patrol_radius > 0.0 and _timer > randf_range(4.0, 8.0):
				_pick_patrol()
		S.PATROL:
			if _step_nav(float(cfg.walk), delta):
				_stop(delta)
				if _timer > 2.5:
					_pick_patrol()
			elif _snd_t <= 0.0:
				_snd_t = randf_range(5.0, 9.0)
				if kind != "tank":
					_growl()
		S.INVESTIGATE:
			if _step_nav(float(cfg.run) * 0.65, delta):
				set_state(S.SEARCH)
			_check_stuck(delta)
			if _timer > 25.0:
				set_state(S.SEARCH)
		S.SEARCH:
			_stop(delta)
			if _timer > 1.6 and fmod(_timer, 2.0) < delta:
				_go(_random_nav_point(known_pos, 4.0))
			if _timer > 1.6:
				_step_nav(float(cfg.walk), delta)
			if _timer > 7.0:
				_return_home()
		S.CHASE:
			_chase(delta, p)
		S.ATTACK:
			_attack(delta, p)
		S.STAGGER:
			_stop(delta)
			if _timer > (3.0 if kind == "tank" else 0.45):
				set_state(S.CHASE)
		S.RECOVER:
			_recover(delta, p)
		S.CHARGE:
			_charge(delta, p)
		S.DORMANT:
			_stop(delta)
			_dormant(delta)
		S.AMBUSH:
			_stop(delta)
	move_and_slide()
	_animate(delta)


func _return_home() -> void:
	if patrol_radius > 0.0 or not patrol_points.is_empty():
		set_state(S.PATROL)
		_pick_patrol()
	else:
		set_state(S.IDLE)
		_go(home)


func _pick_patrol() -> void:
	_timer = 0.0
	state = S.PATROL
	if not patrol_points.is_empty():
		_patrol_i = (_patrol_i + 1) % patrol_points.size()
		_go(patrol_points[_patrol_i])
	else:
		_go(_random_nav_point(home, maxf(patrol_radius, 2.0)))


func _check_stuck(delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	if spd < 0.25 and _speed_cmd > 0.5:
		_stuck_t += delta
	else:
		_stuck_t = 0.0
	if _stuck_t > 1.2:
		for i in get_slide_collision_count():
			var c := get_slide_collision(i).get_collider()
			if c is Node and (c as Node).is_in_group("sekat"):
				# terhalang sekat tertutup: menyerah dan kembali berpatroli
				ignore_until = _now() + 25.0
				set_state(S.SEARCH)
				known_pos = global_position
				return
		if _stuck_t > 4.0:
			set_state(S.SEARCH)


func _chase(delta: float, p: Player) -> void:
	if p == null or not p.alive:
		_stop(delta)
		return
	if kind == "pendengar":
		# buta: mengejar posisi bunyi terakhir; berhenti bila pemain diam
		pass
	var since := _now() - _last_perceived
	if since > float(cfg.lose):
		set_state(S.SEARCH)
		return
	var dist := global_position.distance_to(p.global_position)
	var tgt := known_pos
	_path_t -= delta
	if _path_t <= 0.0:
		_path_t = 0.25
		_go(tgt)
	if kind == "tank" and since < 0.6 and dist > 4.5 and dist < 18.0 and _cd <= 0.0:
		var flat := p.global_position - global_position
		flat.y = 0.0
		if absf(p.global_position.y - global_position.y) < 1.5 and not _blocked(p.global_position):
			_charge_dir = flat.normalized()
			_charge_t = 0.0
			set_state(S.CHARGE)
			Sfx.play_at("geram", global_position, 2.0, 50.0)
			return
	if dist <= float(cfg.reach) and absf(p.global_position.y - global_position.y) < 1.6 and _cd <= 0.0:
		_atk_phase = 0
		_atk_t = 0.0
		set_state(S.ATTACK)
		return
	if _step_nav(float(cfg.run), delta):
		_stop(delta)
	_check_stuck(delta)
	if _snd_t <= 0.0:
		_snd_t = randf_range(3.0, 5.0)
		_growl()


func _attack(delta: float, p: Player) -> void:
	_stop(delta)
	if p == null:
		set_state(S.CHASE)
		return
	_atk_t += delta
	_face(p.global_position - global_position, delta, 14.0)
	var windup := 0.45 if kind == "tank" else 0.35
	var hits := 2 if kind == "cepat" else 1
	var due := windup + float(_atk_phase) * 0.45
	if _atk_t >= due and _atk_phase < hits:
		_atk_phase += 1
		var dist := global_position.distance_to(p.global_position)
		if dist <= float(cfg.reach) + 0.7 and absf(p.global_position.y - global_position.y) < 1.8:
			p.hurt(float(cfg.dmg), global_position, cfg.name)
			Sfx.play_at("serang", p.global_position, 0.0, 20.0)
			if kind == "tank":
				p.knock((p.global_position - global_position), 6.0)
		else:
			Sfx.play_at("serang", global_position, -6.0, 20.0)
	if _atk_phase >= hits and _atk_t > windup + hits * 0.45:
		_cd = float(cfg.cd)
		set_state(S.RECOVER if kind == "cepat" else S.CHASE)


func _recover(delta: float, p: Player) -> void:
	# cepat: mundur sejenak setelah menerjang
	if p == null:
		set_state(S.CHASE)
		return
	var away := global_position - p.global_position
	away.y = 0.0
	away = away.normalized()
	velocity.x = move_toward(velocity.x, away.x * 3.0, 20.0 * delta)
	velocity.z = move_toward(velocity.z, away.z * 3.0, 20.0 * delta)
	_face(-away, delta)
	if _timer > 0.9:
		set_state(S.CHASE)


func _charge(delta: float, p: Player) -> void:
	_charge_t += delta
	velocity.x = _charge_dir.x * 6.0
	velocity.z = _charge_dir.z * 6.0
	_face(_charge_dir, delta, 20.0)
	if p and p.alive:
		var dist := global_position.distance_to(p.global_position)
		if dist <= float(cfg.reach) and absf(p.global_position.y - global_position.y) < 1.8:
			p.hurt(float(cfg.dmg), global_position, cfg.name)
			p.knock(_charge_dir, 8.0)
			Sfx.play_at("serang", p.global_position, 2.0, 30.0)
			_cd = float(cfg.cd)
			set_state(S.RECOVER)
			return
	# menabrak benda (kolom, dinding): terpukau
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var n := col.get_normal()
		if absf(n.y) < 0.5 and n.dot(_charge_dir) < -0.6 and _charge_t > 0.15:
			Sfx.play_at("dentum", global_position, 4.0, 60.0)
			Game.emit_noise(global_position, 20.0, "benda")
			if Game.player:
				var d := global_position.distance_to(Game.player.global_position)
				if d < 30.0:
					(Game.player as Player).add_trauma(clampf(1.0 - d / 30.0, 0.2, 0.9))
			_cd = 1.0
			set_state(S.STAGGER)
			return
	if _charge_t > 2.4:
		_cd = 1.5
		set_state(S.RECOVER)


func _dormant(_delta: float) -> void:
	# subjek di sel B06: menghantam sekat secara berkala selama pemain berada di dek yang sama
	var p := Game.player as Player
	if p == null:
		return
	if _timer > randf_range(14.0, 22.0):
		_timer = 0.0
		if absf(p.global_position.y - global_position.y) < 5.0 and p.global_position.distance_to(global_position) < 45.0:
			Sfx.play_at("dentum", global_position + Vector3(0, 1.2, 0), 3.0, 60.0)
			p.add_trauma(0.35)
			Game.emit_noise(global_position, 10.0, "benda")


func wake(pos: Vector3) -> void:
	## dipakai misi: pindahkan dan aktifkan (mis. Penghantam saat tuas ditarik)
	global_position = pos
	velocity = Vector3.ZERO
	home = pos
	_last_perceived = _now()
	if Game.player:
		known_pos = Game.player.global_position
	ignore_until = 0.0
	set_state(S.CHASE)


func ambush_trigger(p: Player) -> void:
	## serangan skrip di simpang: melompat ke pemain
	_last_perceived = _now()
	known_pos = p.global_position
	set_state(S.CHASE)
	_growl()


# ------------------------------------------------------------------ kerusakan
func hit(pos: Vector3, dmg: float, _by: Node) -> void:
	if state == S.DEAD:
		return
	if state == S.DORMANT:
		Sfx.play_at("benda", pos, -4.0)
		return
	var head := pos.y > global_position.y + float(cfg.height) - 0.35
	var d := dmg
	if head and kind != "tank":
		d *= 2.0
	elif kind == "tank":
		d *= 1.0 if head else 0.5
	hp -= d
	_flash_t = 0.12
	Sfx.play_at("sakit", pos, -2.0, 25.0)
	_last_perceived = _now()
	if Game.player:
		known_pos = Game.player.global_position
	if hp <= 0.0:
		die()
		return
	if state == S.AMBUSH:
		set_state(S.CHASE)
	elif kind != "tank":
		if state != S.ATTACK:
			set_state(S.STAGGER)
	elif state in [S.IDLE, S.PATROL, S.INVESTIGATE, S.SEARCH]:
		set_state(S.CHASE)


func die() -> void:
	state = S.DEAD
	Game.dead[id] = true
	collision_layer = 0
	remove_from_group("monster")
	Sfx.play_at("geram", global_position, -2.0, 30.0)
	var root: Node3D = _parts["root"]
	var tw := create_tween()
	tw.tween_property(root, "rotation:x", -1.45, 0.5)
	tw.parallel().tween_property(root, "position:y", 0.12, 0.5)
	died_sig.emit(self)
