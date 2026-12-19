class_name Player
extends CharacterBody3D
## Pemain NEREVOID: gerak (jalan, lari bertenaga, jongkok), interaksi tekan/tahan, pistol, perban,
## benda lempar, pemancar getar, senter, kebisingan langkah, kerusakan dan kematian.

signal died(cause: String)
signal damaged

const WALK := 3.0
const SPRINT := 5.0
const CROUCH := 1.5
const STAND_H := 2.0
const CROUCH_H := 1.4
const STAMINA_MAX := 6.0
const FIRE_DELAY := 0.35
const RELOAD_TIME := 2.2
const SHOT_DAMAGE := 20.0

@export var jump_velocity := 4.5
@export var mouse_sensitivity := 0.003

@onready var head: Node3D = $Head
@onready var cam: Camera3D = $Head/Camera3D
@onready var body_shape: CollisionShape3D = $CollisionShape3D

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var crouching := false
var sprinting := false
var stamina := STAMINA_MAX
var alive := true
var carrying_case := false
var invulnerable := false
var focus: Interactable = null
var focus_reason := ""
var hold_progress := 0.0
var noise_level := 0.0         # radius bunyi saat ini (untuk indikator)
var trauma := 0.0
var healing := 0.0
var reloading := 0.0
var cooldown := 0.0
var speed_now := 0.0

var _ray: RayCast3D
var _flash_light: SpotLight3D
var _muzzle: OmniLight3D
var _viewmodel: Node3D
var _step_acc := 0.0
var _bob := 0.0
var _noise_tick := 0.0
var _hold_noise := 0.0
var _throw_cd := 0.0
var _flash_on := false
var _kick := 0.0
var _last_target: Interactable = null
var _stand_shape: CapsuleShape3D


func _ready() -> void:
	add_to_group("player")
	Game.player = self
	_stand_shape = CapsuleShape3D.new()
	_stand_shape.radius = 0.5
	_stand_shape.height = STAND_H
	var cap := CapsuleShape3D.new()
	cap.radius = 0.5
	cap.height = STAND_H
	body_shape.shape = cap
	collision_layer = 8
	collision_mask = 5
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.35
	cam.fov = 75.0
	cam.near = 0.05
	cam.current = true
	_ray = RayCast3D.new()
	_ray.target_position = Vector3(0, 0, -2.7)
	_ray.collision_mask = 3
	_ray.collide_with_areas = false
	_ray.exclude_parent = true
	cam.add_child(_ray)
	_flash_light = SpotLight3D.new()
	_flash_light.spot_range = 15.0
	_flash_light.spot_angle = 34.0
	_flash_light.spot_attenuation = 0.8
	_flash_light.light_energy = 3.0
	_flash_light.visible = false
	cam.add_child(_flash_light)
	_build_viewmodel()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if (Game.started and not Game.touch_mode) else Input.MOUSE_MODE_VISIBLE


func _build_viewmodel() -> void:
	_viewmodel = Node3D.new()
	_viewmodel.position = Vector3(0.17, -0.17, -0.5)
	cam.add_child(_viewmodel)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.09, 0.09, 0.1)
	steel.metallic = 0.85
	steel.roughness = 0.35
	var grip := StandardMaterial3D.new()
	grip.albedo_color = Color(0.17, 0.17, 0.16)
	grip.roughness = 0.8
	var sleeve := StandardMaterial3D.new()
	sleeve.albedo_color = Color(0.1, 0.14, 0.2)
	sleeve.roughness = 0.9
	var glove := StandardMaterial3D.new()
	glove.albedo_color = Color(0.07, 0.07, 0.07)
	glove.roughness = 0.85
	var parts := [
		[Vector3(0, 0.0, 0.0), Vector3(0.032, 0.04, 0.2), steel, Vector3.ZERO],        # slide
		[Vector3(0, -0.03, 0.01), Vector3(0.026, 0.02, 0.18), steel, Vector3.ZERO],    # rangka
		[Vector3(0, -0.075, 0.06), Vector3(0.03, 0.09, 0.045), grip, Vector3(12, 0, 0)], # gagang
		[Vector3(0, -0.04, -0.01), Vector3(0.02, 0.012, 0.07), steel, Vector3.ZERO],   # pelindung picu
		[Vector3(0, -0.09, 0.075), Vector3(0.06, 0.06, 0.07), glove, Vector3(12, 0, 0)], # tangan
		[Vector3(0.03, -0.115, 0.3), Vector3(0.075, 0.075, 0.38), sleeve, Vector3(-8, -4, 0)], # lengan
	]
	for p in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[1]
		mi.mesh = bm
		mi.material_override = p[2]
		mi.position = p[0]
		mi.rotation_degrees = p[3]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_viewmodel.add_child(mi)
	_muzzle = OmniLight3D.new()
	_muzzle.position = Vector3(0, 0.02, -0.16)
	_muzzle.omni_range = 7.0
	_muzzle.light_energy = 0.0
	_muzzle.light_color = Color(1.0, 0.8, 0.5)
	_viewmodel.add_child(_muzzle)


# ------------------------------------------------------------------ input mouse
func _unhandled_input(event: InputEvent) -> void:
	if not alive or Game.input_locked or get_tree().paused:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not Game.touch_mode:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, -1.4, 1.4)


func _input(event: InputEvent) -> void:
	if not alive or Game.input_locked or get_tree().paused or not Game.started:
		return
	if event.is_action_pressed("isi_ulang"):
		start_reload()
	elif event.is_action_pressed("perban"):
		use_bandage()
	elif event.is_action_pressed("lempar"):
		throw_item("benda")
	elif event.is_action_pressed("pemancar"):
		if Game.emitters > 0 and _throw_cd <= 0.0:
			Game.emitters -= 1
			Game.stats_changed.emit()
			throw_item("getar")
	elif event.is_action_pressed("senter"):
		toggle_flashlight()


## arah pandang dari sentuhan (piksel virtual, sudah dikali sensitivitas oleh pemanggil)
func look_by(rel: Vector2) -> void:
	if not alive or Game.input_locked or get_tree().paused:
		return
	rotate_y(-rel.x * 0.0042)
	head.rotate_x(-rel.y * 0.0042)
	head.rotation.x = clampf(head.rotation.x, -1.4, 1.4)


func toggle_flashlight() -> void:
	if not Game.has_item("senter"):
		return
	_flash_on = not _flash_on
	_flash_light.visible = _flash_on
	Sfx.play_ui("klik", -8.0)


func is_flashlight_on() -> bool:
	return _flash_on


# ------------------------------------------------------------------ fisika
func _physics_process(delta: float) -> void:
	_throw_cd = maxf(0.0, _throw_cd - delta)
	cooldown = maxf(0.0, cooldown - delta)
	if reloading > 0.0:
		reloading -= delta
		if reloading <= 0.0:
			_finish_reload()
	if healing > 0.0:
		healing -= delta
		Game.health = minf(Game.MAX_HEALTH, Game.health + 40.0 * delta / 1.5)
		if healing <= 0.0:
			Game.stats_changed.emit()
	var locked := (not alive) or Game.input_locked or get_tree().paused or not Game.started
	var wish := Vector2.ZERO
	if not locked:
		wish = Vector2(
			Input.get_action_strength("kanan") - Input.get_action_strength("kiri"),
			Input.get_action_strength("mundur") - Input.get_action_strength("maju"))
		_update_crouch(delta)
	else:
		crouching = crouching and alive
	var holding := hold_progress > 0.0
	var moving := wish.length() > 0.1
	sprinting = false
	var spd := WALK
	if crouching:
		spd = CROUCH
	elif not locked and Input.is_action_pressed("lari") and moving and stamina > 0.2 and not holding and reloading <= 0.0:
		sprinting = true
		spd = SPRINT
	if holding or healing > 0.0:
		spd *= 0.4
	if carrying_case:
		spd *= 0.9
	if sprinting:
		stamina = maxf(0.0, stamina - delta)
	else:
		stamina = minf(STAMINA_MAX, stamina + delta * (STAMINA_MAX / 4.0))
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif not locked and Input.is_action_just_pressed("lompat") and not crouching:
		velocity.y = jump_velocity
	var dir := (global_transform.basis * Vector3(wish.x, 0, wish.y)).normalized()
	var accel := 14.0 if moving else 18.0
	var target := dir * spd
	velocity.x = move_toward(velocity.x, target.x, accel * delta)
	velocity.z = move_toward(velocity.z, target.z, accel * delta)
	move_and_slide()
	speed_now = Vector2(velocity.x, velocity.z).length()
	_footsteps(delta, moving)
	_camera_fx(delta, moving)
	if not locked:
		_update_interaction(delta)
		if Input.is_action_pressed("tembak") and (Game.touch_mode or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
			shoot()
	else:
		_clear_focus()


func _update_crouch(delta: float) -> void:
	var want := Input.is_action_pressed("jongkok")
	if want and not crouching:
		crouching = true
	elif not want and crouching and _stand_clear():
		crouching = false
	var h := CROUCH_H if crouching else STAND_H
	var cap := body_shape.shape as CapsuleShape3D
	cap.height = lerpf(cap.height, h, minf(1.0, delta * 12.0))
	if absf(cap.height - h) < 0.01:
		cap.height = h
	body_shape.position.y = -(STAND_H - cap.height) / 2.0
	var eye := 0.6 - (STAND_H - cap.height) * 1.0
	head.position.y = lerpf(head.position.y, eye, minf(1.0, delta * 12.0))


func _stand_clear() -> bool:
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _stand_shape
	q.transform = Transform3D(Basis.IDENTITY, global_position)
	q.collision_mask = 1
	q.exclude = [get_rid()]
	return space.intersect_shape(q, 1).is_empty()


# ------------------------------------------------------------------ bunyi dan kamera
func _footsteps(delta: float, moving: bool) -> void:
	var r := 0.0
	if moving and is_on_floor():
		if sprinting:
			r = 12.0
		elif crouching:
			r = 1.5
		else:
			r = 6.0
		var mult := 1.0
		if Game.level and Game.level.has_method("noise_mult"):
			mult = Game.level.noise_mult(global_position)
		r *= mult
		var stride := 2.9 if sprinting else (1.7 if crouching else 2.2)
		_step_acc += speed_now * delta
		if _step_acc >= stride:
			_step_acc = 0.0
			var snd := "langkah"
			if mult > 1.5:
				snd = "langkah_kisi"
			elif mult < 0.6:
				snd = "langkah_karet"
			var vol := -6.0 if crouching else (-2.0 if sprinting else -8.0)
			Sfx.play_at(snd, global_position + Vector3(0, -0.9, 0), vol, 20.0)
			Game.emit_noise(global_position, r, "langkah" if not sprinting else "lari")
	else:
		_step_acc = 0.0
	noise_level = lerpf(noise_level, r, minf(1.0, delta * 8.0))
	if hold_progress > 0.0 and focus and focus.noise_radius > 0.0:
		_hold_noise -= delta
		if _hold_noise <= 0.0:
			_hold_noise = 0.8
			Game.emit_noise(global_position, focus.noise_radius, "mesin")


func add_trauma(t: float) -> void:
	trauma = minf(1.0, trauma + t)


func _camera_fx(delta: float, moving: bool) -> void:
	trauma = maxf(0.0, trauma - delta * 1.1)
	var bob_amp := 0.0
	if moving and is_on_floor():
		_bob += delta * speed_now * (2.6 if sprinting else 3.4)
		bob_amp = 0.02 if not sprinting else 0.035
	else:
		_bob = lerpf(_bob, 0.0, delta * 4.0)
	cam.position = Vector3(sin(_bob * 0.5) * bob_amp * 0.6, absf(sin(_bob)) * bob_amp, 0)
	var s := trauma * trauma
	cam.rotation = Vector3(
		randf_range(-1, 1) * s * 0.05 - _kick,
		randf_range(-1, 1) * s * 0.05,
		randf_range(-1, 1) * s * 0.07)
	_kick = lerpf(_kick, 0.0, minf(1.0, delta * 14.0))
	var fov_t := 80.0 if sprinting else 75.0
	cam.fov = lerpf(cam.fov, fov_t, minf(1.0, delta * 6.0))
	_viewmodel.position = Vector3(0.17, -0.17 + sin(_bob) * bob_amp * 0.7, -0.5 + _kick * 2.5)
	_viewmodel.rotation.x = _kick * 1.5 - (0.5 if reloading > 0.0 else 0.0)
	_muzzle.light_energy = maxf(0.0, _muzzle.light_energy - delta * 60.0)


# ------------------------------------------------------------------ interaksi
func _clear_focus() -> void:
	focus = null
	focus_reason = ""
	hold_progress = 0.0


func _update_interaction(delta: float) -> void:
	var target: Interactable = null
	if _ray.is_colliding():
		var c := _ray.get_collider()
		if c is Interactable and (c as Interactable).enabled:
			target = c
	if target != focus:
		hold_progress = 0.0
	focus = target
	focus_reason = ""
	if focus == null:
		return
	focus_reason = focus.reason()
	if focus_reason != "":
		hold_progress = 0.0
		if Input.is_action_just_pressed("interaksi"):
			Sfx.play_ui("klik", -10.0)
			Game.notify(focus_reason)
		return
	if focus.hold_time <= 0.0:
		if Input.is_action_just_pressed("interaksi"):
			_activate(focus)
	else:
		if Input.is_action_pressed("interaksi"):
			hold_progress += delta / focus.hold_time
			if hold_progress >= 1.0:
				hold_progress = 0.0
				_activate(focus)
		else:
			hold_progress = 0.0


func _activate(it: Interactable) -> void:
	hold_progress = 0.0
	it.do_activate(self)


func interact_progress() -> float:
	return clampf(hold_progress, 0.0, 1.0)


# ------------------------------------------------------------------ senjata dan barang
func shoot() -> void:
	if not alive or cooldown > 0.0 or reloading > 0.0 or healing > 0.0:
		return
	if Game.mag <= 0:
		cooldown = 0.3
		Sfx.play_ui("klik", -4.0)
		if Game.reserve > 0:
			start_reload()
		return
	cooldown = FIRE_DELAY
	Game.mag -= 1
	Game.stats_changed.emit()
	_kick = 0.045
	add_trauma(0.18)
	_muzzle.light_energy = 6.0
	Sfx.play_at("tembak", global_position, 2.0, 80.0)
	Game.emit_noise(global_position, 35.0, "tembakan")
	var space := get_world_3d().direct_space_state
	var from := cam.global_position
	var fwd := -cam.global_transform.basis.z
	var to := from + fwd * 60.0
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 4)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return
	var col: Object = hit.collider
	if col and col.has_method("hit"):
		var p: Vector3 = hit.position
		col.hit(p, SHOT_DAMAGE, self)
	else:
		_spark(hit.position, hit.normal)


func _spark(pos: Vector3, n: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.4)
	l.light_energy = 1.5
	l.omni_range = 2.0
	get_tree().current_scene.add_child(l)
	l.global_position = pos + n * 0.1
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.12)
	tw.tween_callback(l.queue_free)


func start_reload() -> void:
	if reloading > 0.0 or Game.mag >= Game.MAG_SIZE or Game.reserve <= 0 or healing > 0.0:
		return
	reloading = RELOAD_TIME
	Sfx.play_ui("isi_ulang", -4.0)


func _finish_reload() -> void:
	var need := Game.MAG_SIZE - Game.mag
	var n := mini(need, Game.reserve)
	Game.mag += n
	Game.reserve -= n
	Game.stats_changed.emit()


func use_bandage() -> void:
	if Game.bandages <= 0 or Game.health >= Game.MAX_HEALTH - 0.5 or healing > 0.0 or reloading > 0.0:
		return
	Game.bandages -= 1
	healing = 1.5
	Game.stats_changed.emit()
	Sfx.play_ui("ambil", -4.0)


func throw_item(mode: String) -> void:
	if _throw_cd > 0.0 or not alive:
		return
	_throw_cd = 0.6
	var t := Throwable.new()
	t.mode = mode
	get_tree().current_scene.add_child(t)
	t.global_position = cam.global_position + (-cam.global_transform.basis.z) * 0.5
	t.linear_velocity = (-cam.global_transform.basis.z) * 10.0 + Vector3(0, 2.0, 0) + velocity * 0.5
	Sfx.play_ui("klik", -12.0)


# ------------------------------------------------------------------ kerusakan
func hurt(amount: float, from_pos: Vector3, cause := "makhluk") -> void:
	if not alive or invulnerable:
		return
	Game.health = maxf(0.0, Game.health - amount * Game.opt_damage_scale)
	Game.stats_changed.emit()
	add_trauma(0.55)
	Sfx.play_ui("sakit", 0.0)
	var d := from_pos - global_position
	d.y = 0.0
	if d.length() > 0.1:
		var back := -d.normalized() * 3.0
		velocity.x += back.x
		velocity.z += back.z
	damaged.emit()
	Game.vibrate(70)
	if Game.health <= 0.0:
		die(cause)


func knock(dir: Vector3, force: float) -> void:
	velocity += dir.normalized() * force + Vector3(0, 2.0, 0)
	add_trauma(0.8)


func die(cause: String) -> void:
	if not alive:
		return
	alive = false
	hold_progress = 0.0
	Game.input_locked = true
	died.emit(cause)
	Game.player_died.emit(cause)
	var tw := create_tween()
	tw.tween_property(head, "rotation:x", -0.2, 0.7)
	tw.parallel().tween_property(head, "position:y", -0.3, 0.7)
