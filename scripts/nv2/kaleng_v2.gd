class_name NV2Kaleng
extends RigidBody3D
## Kaleng lempar V2 (NV2 10): hanya benturan pertama yang menjadi umpan (radius 14 m dalam sektor).
## Tidak memakai slot barang misi. Bunyi dikirim ke pengelola ancaman dari titik benturan fisik.

var mgr = null
var radius_bunyi := 14.0
var _hit := false
var _life := 0.0


func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 2
	body_entered.connect(_on_hit)
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.08
	cs.shape = sh
	add_child(cs)
	preload("res://scripts/game/item_model.gd").pasang(self, "kaleng")


func _on_hit(_b: Node) -> void:
	if _hit:
		return
	_hit = true
	if mgr != null:
		mgr.bunyi(global_position, radius_bunyi, "benda", null)
		mgr.sfx("benda", global_position, -2.0, 30.0)


func sudah_membentur() -> bool:
	return _hit


func _physics_process(delta: float) -> void:
	_life += delta
	if _life > 8.0:
		queue_free()
