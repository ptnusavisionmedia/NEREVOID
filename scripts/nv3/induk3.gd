extends Node3D
## Bos kampanye V3: Induk. Diam di sisi barat arena M06, memutar badan ke pemain, menyerang dengan tanda di lantai.
## Tahap 1 cangkang tertutup (tiga katup uap), tahap 2 inti terbuka sesudah tiap serangan, tahap 3 mengamuk di bawah 40 persen.

signal kalah

const DIR := "res://assets/nadir/models/makhluk/induk"
const HP := 1300.0
const JARI_HANTAM := 2.3
const LEBAR_SAPU := 2.6

var dunia: Node
var hp := HP
var hp_maks := HP
var tahap := 1
var terbuka := 0.0              # sisa waktu inti terbuka
var uap := 0
var mati := false
var _jeda := 3.5
var _anakan := 18.0
var _serang := {}               # serangan berjalan: {jenis, t, lama, pos, arah, tanda}
var _antre: Array = []
var _bagian := {}
var _awal := {}
var _jam := 0.0
var _buka := 0.0
var _goyang := 0.0
var _hantam := 0.0


class Sasaran extends StaticBody3D:
	var induk: Node
	var inti := false

	func hit(p: Vector3, dmg: float, _by: Node) -> void:
		induk.kena(p, dmg, inti)


func _ready() -> void:
	name = "Induk"
	hp_maks = HP * [0.7, 1.0, 1.2][clampi(int(dunia.sesi.mode), 0, 2)]
	hp = hp_maks
	if ResourceLoader.exists(DIR + ".glb"):
		var g: Node3D = (load(DIR + ".glb") as PackedScene).instantiate()
		add_child(g)
		for n in g.find_children("*", "Node3D", true, false):
			_bagian[String(n.name)] = n
			_awal[String(n.name)] = [(n as Node3D).position, (n as Node3D).rotation]
			if n is MeshInstance3D and not String(n.name).begins_with("inti") and (n as MeshInstance3D).mesh.get_surface_count() == 1 and ResourceLoader.exists(DIR + "_bahan.tres"):
				(n as MeshInstance3D).material_override = load(DIR + "_bahan.tres")
	_sasaran(Vector3(0, 1.9, 0.5), 1.35, 3.8, false)
	_sasaran(Vector3(0, 1.92, -0.62), 0.55, 1.1, true)


func _sasaran(p: Vector3, r: float, t: float, inti: bool) -> void:
	var b := Sasaran.new()
	b.induk = self
	b.inti = inti
	b.collision_layer = 4
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = r
	c.height = maxf(t, r * 2.0)
	cs.shape = c
	b.add_child(cs)
	add_child(b)
	b.position = p


func kena(p: Vector3, dmg: float, inti: bool) -> void:
	if mati:
		return
	var kali: float = 0.0 if tahap == 1 and terbuka <= 0.0 else (1.0 if inti and terbuka > 0.0 else 0.12)
	dunia.percik(p, "induk")
	dunia.sfx("sakit" if kali >= 1.0 else "benda", p)
	hp -= dmg * kali
	if kali >= 1.0:
		_goyang = 0.25
	if hp <= 0.0:
		_gugur()
	elif tahap == 2 and hp < hp_maks * 0.4:
		tahap = 3
		_anakan = 2.0
		dunia.sfx("geram", global_position)
		dunia.sesi.toast.emit("Induk mengamuk.", "bahaya")


func kena_uap(_p: Vector3) -> void:
	uap += 1
	_batal()
	terbuka = 5.0
	_jeda = 5.5
	dunia.sfx("geram", global_position)
	dunia.pemain.add_trauma(0.5)
	if uap >= 3 and tahap == 1:
		tahap = 2
		dunia.sesi.toast.emit("Cangkangnya retak. Tembak inti yang menyala sesudah ia menyerang.", "info")
	else:
		dunia.sesi.toast.emit("Uap melunakkan cangkangnya. Katup tersisa: %d." % maxi(0, 3 - uap), "info")


func _tanda(ukuran: Vector2, lingkar: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	if lingkar:
		var c := CylinderMesh.new()
		c.top_radius = ukuran.x
		c.bottom_radius = ukuran.x
		c.height = 0.02
		m.mesh = c
	else:
		var b := BoxMesh.new()
		b.size = Vector3(ukuran.x, 0.02, ukuran.y)
		m.mesh = b
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = Color(1.0, 0.25, 0.1, 0.12)
	m.material_override = mt
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dunia.add_child(m)
	return m


func _mulai(jenis: String) -> void:
	var kaki: Vector3 = dunia.kaki_pemain()
	var cepat: float = [1.45, 1.15, 1.0][clampi(int(dunia.sesi.mode), 0, 2)] * (0.85 if tahap == 3 else 1.0)
	var s := {"jenis": jenis, "t": 0.0, "pos": Vector3(kaki.x, global_position.y, kaki.z)}
	if jenis == "hantam":
		s["lama"] = 1.25 * cepat
		s["tanda"] = _tanda(Vector2(JARI_HANTAM, 0), true)
		s["tanda"].global_position = s["pos"] + Vector3(0, 0.04, 0)
	else:
		var arah: Vector3 = s["pos"] - global_position
		arah.y = 0.0
		arah = arah.normalized() if arah.length() > 0.1 else -global_transform.basis.z
		s["arah"] = arah
		s["lama"] = 1.5 * cepat
		s["tanda"] = _tanda(Vector2(LEBAR_SAPU, 18.0), false)
		s["tanda"].global_position = global_position + arah * 9.0 + Vector3(0, 0.05, 0)
		s["tanda"].rotation.y = atan2(arah.x, arah.z)
	_serang = s
	dunia.sfx("geram", global_position)


func _batal() -> void:
	if _serang.has("tanda") and is_instance_valid(_serang["tanda"]):
		_serang["tanda"].queue_free()
	_serang = {}
	_antre.clear()


func _exit_tree() -> void:
	_batal()


func _terkena(s: Dictionary) -> bool:
	var kaki: Vector3 = dunia.kaki_pemain()
	if s["jenis"] == "hantam":
		return Vector2(kaki.x - s["pos"].x, kaki.z - s["pos"].z).length() < JARI_HANTAM
	var d: Vector3 = kaki - global_position
	d.y = 0.0
	var maju: float = d.dot(s["arah"])
	if maju < 0.0 or maju > 18.0 or (d - s["arah"] * maju).length() > LEBAR_SAPU / 2.0 + 0.2:
		return false
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.0, 0), kaki + Vector3(0, 1.0, 0), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()      # pilar menahan sapuan


func _physics_process(dt: float) -> void:
	_jam += dt
	if mati:
		return
	terbuka = maxf(0.0, terbuka - dt)
	_goyang = maxf(0.0, _goyang - dt)
	_hantam = maxf(0.0, _hantam - dt)
	var arah: Vector3 = dunia.kaki_pemain() - global_position
	if _serang.is_empty() and terbuka <= 0.0:
		rotation.y = lerp_angle(rotation.y, atan2(-arah.x, -arah.z), minf(1.0, dt * 1.4))
	if dunia.pemain.alive:
		_atur_serangan(dt)
	_gerakkan(dt)


func _atur_serangan(dt: float) -> void:
	if tahap == 3:
		_anakan -= dt
		if _anakan <= 0.0:
			_anakan = 22.0
			dunia.panggil_anakan()
	if not _serang.is_empty():
		_serang["t"] += dt
		var f: float = clampf(_serang["t"] / _serang["lama"], 0.0, 1.0)
		((_serang["tanda"] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.a = 0.1 + 0.4 * f
		if f >= 1.0:
			_hantam = 0.35
			dunia.sfx("dentum", _serang["pos"])
			dunia.pemain.add_trauma(0.35)
			if _terkena(_serang):
				dunia.lukai(self, 30.0 if _serang["jenis"] == "hantam" else 34.0)
			_serang["tanda"].queue_free()
			_serang = {}
			if _antre.is_empty():
				if tahap >= 2:
					terbuka = 3.6 if tahap == 2 else 4.4
				_jeda = terbuka + (1.2 if tahap == 3 else 2.0)
			else:
				_jeda = 0.15
		return
	_jeda -= dt
	if _jeda > 0.0:
		return
	if _antre.is_empty():
		_antre = [["hantam"], ["sapu"], ["hantam", "hantam"], ["sapu", "hantam"], ["hantam", "hantam", "sapu"]][randi() % (3 if tahap == 1 else 5)].duplicate()
	_mulai(_antre.pop_front())


func _gugur() -> void:
	mati = true
	_batal()
	dunia.sfx("geram", global_position)
	dunia.pemain.add_trauma(0.8)
	for b in get_children():
		if b is Sasaran:
			b.collision_layer = 0
	var tw := create_tween()
	tw.tween_property(self, "position:y", position.y - 1.4, 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(self, "rotation:z", 0.22, 2.2)
	tw.tween_callback(func() -> void: kalah.emit())


# ------------------------------------------------------------------ gerak tubuh
func _putar(n: String, r: Vector3) -> void:
	if _bagian.has(n):
		(_bagian[n] as Node3D).rotation = (_awal[n][1] as Vector3) + r


func _gerakkan(dt: float) -> void:
	_buka = move_toward(_buka, 1.0 if terbuka > 0.0 else 0.0, dt * 2.5)
	_putar("cangkangL", Vector3(0, 1.2 * _buka, 0))
	_putar("cangkangR", Vector3(0, -1.2 * _buka, 0))
	_putar("badan", Vector3(sin(_jam * 1.1) * 0.03 - _hantam * 0.5, 0, sin(_jam * 34.0) * 0.05 * _goyang * 4.0))
	_putar("kepala", Vector3(sin(_jam * 0.8) * 0.06, sin(_jam * 0.5) * 0.12, 0))
	var f: float = clampf(_serang["t"] / _serang["lama"], 0.0, 1.0) if not _serang.is_empty() else 0.0
	_putar("lenganL", Vector3(2.0 * f - _hantam * 2.0, 0, sin(_jam) * 0.05))
	_putar("lenganR", Vector3(2.0 * f - _hantam * 2.0, 0, -sin(_jam) * 0.05))
	for i in range(1, 7):
		_putar("tentakel%d" % i, Vector3(sin(_jam * 1.3 + i) * 0.14, 0, cos(_jam * 1.1 + i * 1.7) * 0.14))
	if _bagian.has("inti"):
		(_bagian["inti"] as Node3D).scale = Vector3.ONE * (1.0 + sin(_jam * 5.0) * 0.05 * _buka)
