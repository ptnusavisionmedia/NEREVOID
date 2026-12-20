extends Node3D
## Kamera bebas untuk pratinjau peta (tidak ada sesi, tidak mengubah kondisi). WASD gerak, Q/E turun/naik, Shift cepat, mouse pandang.

signal keluar

var kecepatan := 6.0
var _cam: Camera3D
var _pitch := 0.0


func _ready() -> void:
	_cam = Camera3D.new()
	_cam.near = 0.05
	_cam.far = 300.0
	add_child(_cam)
	_cam.current = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * 0.003)
		_pitch = clampf(_pitch - event.relative.y * 0.003, -1.5, 1.5)
		_cam.rotation.x = _pitch
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		keluar.emit()


func _process(delta: float) -> void:
	var d := Vector3.ZERO
	if Input.is_key_pressed(KEY_W): d.z -= 1.0
	if Input.is_key_pressed(KEY_S): d.z += 1.0
	if Input.is_key_pressed(KEY_A): d.x -= 1.0
	if Input.is_key_pressed(KEY_D): d.x += 1.0
	if Input.is_key_pressed(KEY_E): d.y += 1.0
	if Input.is_key_pressed(KEY_Q): d.y -= 1.0
	var v: float = kecepatan * (3.0 if Input.is_key_pressed(KEY_SHIFT) else 1.0)
	var b := Basis(Vector3.UP, rotation.y)
	global_position += (b * Vector3(d.x, 0, d.z) + Vector3(0, d.y, 0)) * v * delta
