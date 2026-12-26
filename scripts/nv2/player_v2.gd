extends "res://scripts/player.gd"
## Pemain NEREVOID V2.2 (turunan Player V1): gerak, jongkok, lari bertenaga, senter, lempar kaleng (perkiraan titik jatuh),
## pistol dan perban lewat sesi V2, jeda baca, `alive`, `look_by`, `interact_prompt`.
## Tidak menaruh status V2 di autoload `Game`. Interaksi (fokus, tahan/tekan) dipegang NV2 interaksi_dunia.
## Kapsul sama seperti V1 (radius 0,5; tinggi 2,0; pusat 1,05 m di atas kaki).

signal gugur_selesai
signal kaleng_dilempar(hasil: Dictionary)

const KAKI := 1.05

var sesi: Node = null
var ancaman: Node = null
var kunci_gerak := false           # menu/pembaca membekukan gerak dan pandang
var interact_prompt := ""
var punya_senter := true
var tembak_aktif := true
var terakhir_lempar: Dictionary = {}
var sasaran_jatuh := Vector3.INF
var _cincin: MeshInstance3D = null
var _cincin_t := 0.0
var _semua_input: bool = true       # false: uji menonaktifkan pembacaan Input nyata
var gerak_uji := Vector2.ZERO       # uji: pengganti Input (x kanan, y mundur)
var lari_uji := false
var jongkok_uji := false


func _ready() -> void:
	add_to_group("player")
	add_to_group("nv2_player")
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


func pasang(sesi_: Node, ancaman_: Node = null) -> void:
	sesi = sesi_
	ancaman = ancaman_


func terkunci() -> bool:
	return (not alive) or kunci_gerak or get_tree().paused


func kaki() -> Vector3:
	return global_position - Vector3(0, KAKI, 0)


func taruh_di_kaki(pos: Vector3, yaw: float = 0.0) -> void:
	global_position = pos + Vector3(0, KAKI, 0)
	velocity = Vector3.ZERO
	rotation.y = yaw
	head.rotation.x = 0.0


# ------------------------------------------------------------------ masukan
func _unhandled_input(event: InputEvent) -> void:
	if terkunci():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, -1.4, 1.4)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		shoot()


func _input(event: InputEvent) -> void:
	if terkunci():
		return
	if event.is_action_pressed("perban"):
		use_bandage()
	elif event.is_action_pressed("lempar"):
		throw_item("benda")
	elif event.is_action_pressed("senter"):
		toggle_flashlight()


func look_by(rel: Vector2) -> void:
	if terkunci():
		return
	rotate_y(-rel.x * 0.0042)
	head.rotate_x(-rel.y * 0.0042)
	head.rotation.x = clampf(head.rotation.x, -1.4, 1.4)


func toggle_flashlight() -> void:
	if not punya_senter:
		return
	_flash_on = not _flash_on
	_flash_light.visible = _flash_on
	if has_node("/root/Sfx"):
		get_node("/root/Sfx").play_ui("senter", -8.0)
	if has_node("/root/Sfx"):
		get_node("/root/Sfx").play_ui("klik", -8.0)


## Pada layar sentuh kursor tidak pernah ditangkap; tombol Tembak di layar yang memegang aksi "tembak".
func _layar_sentuh() -> bool:
	var g: Node = get_node_or_null("/root/Game")
	return g != null and bool(g.get("touch_mode"))


func _aksi(nama: String) -> float:
	return Input.get_action_strength(nama) if _semua_input else 0.0


# ------------------------------------------------------------------ fisika
func _physics_process(delta: float) -> void:
	_throw_cd = maxf(0.0, _throw_cd - delta)
	cooldown = maxf(0.0, cooldown - delta)
	if healing > 0.0:
		healing -= delta
	var locked: bool = terkunci()
	var wish := Vector2.ZERO
	var tekan_lari: bool = false
	if not locked:
		wish = Vector2(_aksi("kanan") - _aksi("kiri"), _aksi("mundur") - _aksi("maju")) + gerak_uji
		wish = wish.limit_length(1.0)
		tekan_lari = (_semua_input and Input.is_action_pressed("lari")) or lari_uji
		_update_crouch_v2(delta)
	else:
		crouching = crouching and alive
	var holding: bool = hold_progress > 0.0
	var moving: bool = wish.length() > 0.1
	sprinting = false
	var spd: float = WALK
	if crouching:
		spd = CROUCH
	elif not locked and tekan_lari and moving and stamina > 0.2 and not holding:
		sprinting = true
		spd = SPRINT
	if holding or healing > 0.0:
		spd *= 0.4
	if sprinting:
		stamina = maxf(0.0, stamina - delta)
	else:
		stamina = minf(STAMINA_MAX, stamina + delta * (STAMINA_MAX / 4.0))
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif not locked and _semua_input and Input.is_action_just_pressed("lompat") and not crouching:
		velocity.y = jump_velocity
	var dir: Vector3 = (global_transform.basis * Vector3(wish.x, 0, wish.y)).normalized()
	var accel: float = 14.0 if moving else 18.0
	var target: Vector3 = dir * spd
	velocity.x = move_toward(velocity.x, target.x, accel * delta)
	velocity.z = move_toward(velocity.z, target.z, accel * delta)
	move_and_slide()
	speed_now = Vector2(velocity.x, velocity.z).length()
	_bunyi_langkah(delta, moving)
	_camera_fx(delta, moving)
	if not locked and _semua_input and Input.is_action_pressed("tembak") and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or _layar_sentuh()):
		shoot()
	_perbarui_cincin(delta)


func _update_crouch_v2(delta: float) -> void:
	var want: bool = (_semua_input and Input.is_action_pressed("jongkok")) or jongkok_uji
	if want and not crouching:
		crouching = true
	elif not want and crouching and _stand_clear():
		crouching = false
	var h: float = CROUCH_H if crouching else STAND_H
	var cap := body_shape.shape as CapsuleShape3D
	cap.height = lerpf(cap.height, h, minf(1.0, delta * 12.0))
	if absf(cap.height - h) < 0.01:
		cap.height = h
	body_shape.position.y = -(STAND_H - cap.height) / 2.0
	var eye: float = 0.6 - (STAND_H - cap.height) * 1.0
	head.position.y = lerpf(head.position.y, eye, minf(1.0, delta * 12.0))


func _nama_langkah() -> String:
	var p: String = str(ancaman._permukaan_di_bawah(kaki())) if ancaman != null else "pelat"
	if p == "pelat":
		return "langkah_lantai" if K3Denah.sayap(K3Denah.ruang_di(kaki())) in ["H", "R"] else "langkah_besi"
	return "langkah_air" if p.contains("air") else ("langkah_kisi" if p.contains("kisi") else ("langkah_karet" if p.contains("karet") else "langkah_besi"))


func _bunyi_langkah(delta: float, moving: bool) -> void:
	## bunyi langkah ke makhluk dihitung NV2Threat dari kecepatan dan permukaan; di sini hanya suara pemain
	if moving and is_on_floor():
		var stride: float = 2.9 if sprinting else (1.7 if crouching else 2.2)
		_step_acc += speed_now * delta
		if _step_acc >= stride:
			_step_acc = 0.0
			if has_node("/root/Sfx"):
				get_node("/root/Sfx").play_at(_nama_langkah(), global_position + Vector3(0, -0.9, 0), -12.0 if crouching else (-3.0 if sprinting else -6.0), 20.0)
	else:
		_step_acc = 0.0


func _footsteps(_delta: float, _moving: bool) -> void:
	pass      # diganti _bunyi_langkah (V1 memakai Game.emit_noise dan Game.level)


# ------------------------------------------------------------------ senjata, perban, kaleng (lewat sesi V2)
func shoot() -> void:
	if terkunci() or not tembak_aktif or cooldown > 0.0 or healing > 0.0:
		return
	if sesi == null or not sesi.pakai_peluru(1):
		cooldown = 0.3
		return
	cooldown = FIRE_DELAY
	_kick = 0.045
	add_trauma(0.18)
	_muzzle.light_energy = 6.0
	if ancaman != null and ancaman.has_method("bunyi"):
		ancaman.bunyi(kaki(), 22.0, "tembakan", null)
	var space := get_world_3d().direct_space_state
	var from: Vector3 = cam.global_position
	var fwd: Vector3 = -cam.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(from, from + fwd * 60.0, 1 | 4)
	q.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return
	var col: Object = hit.collider
	if col != null and col.has_method("hit"):
		col.hit(hit.position, SHOT_DAMAGE, self)


func start_reload() -> void:
	pass      # sesi V2 menyimpan satu jumlah peluru; tanpa isi ulang


func use_bandage() -> void:
	if terkunci() or sesi == null or healing > 0.0:
		return
	var h: Dictionary = sesi.pakai_perban()
	if bool(h.get("ok", false)):
		healing = 1.5
		if has_node("/root/Sfx"):
			get_node("/root/Sfx").play_ui("ambil", -4.0)
	if sesi.has_signal("toast"):
		sesi.toast.emit(str(h.get("umpan", h.get("alasan", ""))), "info" if bool(h.get("ok", false)) else "peringatan")


func throw_item(_mode: String) -> void:
	## lempar kaleng: titik jatuh diperkirakan lebih dulu; tanpa sasaran sah = batal tanpa biaya
	if terkunci() or _throw_cd > 0.0 or ancaman == null or not ancaman.has_method("lempar_kaleng"):
		return
	var arah: Vector3 = -cam.global_transform.basis.z
	var asal: Vector3 = cam.global_position + arah * 0.5
	var h: Dictionary = ancaman.lempar_kaleng(asal, arah, 10.0)
	terakhir_lempar = h
	if bool(h.get("ok", false)):
		_throw_cd = 0.6
		sasaran_jatuh = h.get("jatuh", Vector3.INF)
		_tampil_cincin(sasaran_jatuh)
	elif sesi != null and sesi.has_signal("toast"):
		var alasan: String = str(h.get("alasan", ""))
		sesi.toast.emit("Kaleng belum siap." if alasan == "belum_siap" else "Tidak ada sasaran untuk kaleng.", "info")
	kaleng_dilempar.emit(h)


func perkiraan_jatuh() -> Dictionary:
	if ancaman == null or not ancaman.has_method("perkiraan_jatuh"):
		return {"ok": false}
	var arah: Vector3 = -cam.global_transform.basis.z
	return ancaman.perkiraan_jatuh(cam.global_position + arah * 0.5, arah, 10.0)


func _tampil_cincin(pos: Vector3) -> void:
	if _cincin == null:
		_cincin = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.16
		tm.outer_radius = 0.22
		_cincin.mesh = tm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.8, 0.3)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cincin.material_override = m
		_cincin.top_level = true
		add_child(_cincin)
	_cincin.global_position = pos + Vector3(0, 0.03, 0)
	_cincin.visible = true
	_cincin_t = 1.2


func _perbarui_cincin(delta: float) -> void:
	if _cincin != null and _cincin.visible:
		_cincin_t -= delta
		if _cincin_t <= 0.0:
			_cincin.visible = false


# ------------------------------------------------------------------ gugur dan bangkit (dipimpin penghubung)
func hurt(_amount: float, _from_pos: Vector3, _cause := "makhluk") -> void:
	pass      # kerusakan makhluk masuk lewat sesi.terima_kerusakan; Game.health tidak dipakai V2


func die(_cause: String) -> void:
	gugur()


func gugur() -> void:
	if not alive:
		return
	alive = false
	hold_progress = 0.0
	interact_prompt = ""
	if is_inside_tree():
		var tw := create_tween()
		tw.tween_property(head, "rotation:x", -0.2, 0.7)
		tw.parallel().tween_property(head, "position:y", -0.3, 0.7)
		tw.tween_callback(func() -> void: gugur_selesai.emit())
	else:
		gugur_selesai.emit()


func bangkit() -> void:
	alive = true
	crouching = false
	healing = 0.0
	hold_progress = 0.0
	head.rotation.x = 0.0
	head.position.y = 0.6
	velocity = Vector3.ZERO
