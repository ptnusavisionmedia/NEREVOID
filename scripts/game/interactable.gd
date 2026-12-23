class_name Interactable
extends StaticBody3D
## Objek yang bisa dipakai pemain (tekan atau tahan E). Berada di layer fisika 2 agar terdeteksi ray interaksi.
## `gate` mengembalikan "" bila boleh dipakai, atau teks alasan bila belum bisa.

signal activated(by: Node)

var prompt := ""
var hold_time := 0.0
var noise_radius := 0.0
var gate: Callable = Callable()
var blocks_movement := false:
	set(v):
		blocks_movement = v
		_refresh_layer()
var enabled := true:
	set(v):
		enabled = v
		_refresh_layer()


func _init() -> void:
	add_to_group("interactable")
	collision_layer = 2
	collision_mask = 0


func _refresh_layer() -> void:
	collision_layer = (2 if enabled else 0) | (1 if blocks_movement else 0)


func reason() -> String:
	if gate.is_valid():
		return str(gate.call())
	return ""


func do_activate(by: Node) -> void:
	activated.emit(by)


static func make(parent: Node, pos: Vector3, size: Vector3, text: String, hold := 0.0, yaw_deg := 0.0) -> Interactable:
	var it := Interactable.new()
	it.prompt = text
	it.hold_time = hold
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	it.add_child(cs)
	parent.add_child(it)
	it.global_position = pos
	it.rotation_degrees.y = yaw_deg
	return it
