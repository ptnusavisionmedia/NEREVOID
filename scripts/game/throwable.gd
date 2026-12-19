class_name Throwable
extends RigidBody3D
## Benda lempar. mode "benda": bunyi tabrakan sekali. mode "getar": pemancar getar yang memanggil
## makhluk selama `duration` detik setelah menyentuh permukaan.

var mode := "benda"
var duration := 12.0
var _hit := false
var _life := 0.0
var _pulse := 0.0
var _active := false
var _light: OmniLight3D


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
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.07
	mesh.bottom_radius = 0.07
	mesh.height = 0.14 if mode == "benda" else 0.2
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.45, 0.42) if mode == "benda" else Color(0.9, 0.55, 0.1)
	m.metallic = 0.6
	m.roughness = 0.5
	if mode == "getar":
		m.emission_enabled = true
		m.emission = Color(1.0, 0.45, 0.05)
		m.emission_energy_multiplier = 0.6
	mi.material_override = m
	add_child(mi)
	if mode == "getar":
		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.5, 0.1)
		_light.omni_range = 2.5
		_light.light_energy = 0.0
		add_child(_light)


func _on_hit(_b: Node) -> void:
	if _hit:
		return
	_hit = true
	if mode == "benda":
		Game.emit_noise(global_position, 13.0, "benda")
		Sfx.play_at("benda", global_position, -2.0)
	else:
		_active = true
		Sfx.play_at("benda", global_position, -6.0)
		if _light:
			_light.light_energy = 1.2


func _physics_process(delta: float) -> void:
	_life += delta
	if mode == "benda":
		if _life > 8.0:
			queue_free()
		return
	if not _hit and _life > 3.0:
		_on_hit(null)
	if _active:
		_pulse -= delta
		if _pulse <= 0.0:
			_pulse = 0.6
			Game.emit_noise(global_position, 30.0, "getar")
			Sfx.play_at("bip", global_position, -10.0, 15.0)
		duration -= delta
		if _light:
			_light.light_energy = 0.8 + 0.6 * sin(_life * 12.0)
		if duration <= 0.0:
			queue_free()
