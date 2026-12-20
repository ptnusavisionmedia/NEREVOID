extends CharacterBody3D
## Pemain tiruan (kapsul) untuk uji ancaman V2. Bukan bagian permainan.
## Kecepatan jalan 3,0 m/s dan lari 5,0 m/s mengikuti Player V1 (scripts/player.gd).

var alive := true
var crouching := false
var cam: Camera3D
var kecepatan_cmd := Vector3.ZERO     # kecepatan datar yang diminta uji
var dilukai := 0
var _g: float = 9.8


func _ready() -> void:
	collision_layer = 8
	collision_mask = 1 | 4
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.5
	cap.height = 2.0
	cs.shape = cap
	add_child(cs)
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 0.6, 0)
	add_child(head)
	cam = Camera3D.new()
	cam.name = "Camera3D"
	cam.fov = 75.0
	cam.near = 0.05
	head.add_child(cam)
	cam.current = true


func _physics_process(delta: float) -> void:
	if not alive:
		velocity = Vector3(0, velocity.y, 0)
	else:
		velocity.x = kecepatan_cmd.x
		velocity.z = kecepatan_cmd.z
	if not is_on_floor():
		velocity.y -= _g * delta
	else:
		velocity.y = -0.5
	move_and_slide()


func hadap(arah: Vector3) -> void:
	## putar badan menghadap arah datar (kamera di anak mengikuti)
	arah.y = 0.0
	if arah.length() > 0.01:
		rotation.y = atan2(-arah.x, -arah.z)
