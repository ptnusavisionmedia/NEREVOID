extends Node3D
## Bos kampanye V3: Induk. Diam di sisi barat arena M06, memutar badan ke pemain, menyerang dengan tanda di lantai.
## Tahap 1 cangkang tertutup (tiga katup uap), tahap 2 inti terbuka sesudah tiap serangan, tahap 3 mengamuk di bawah 40 persen.

signal kalah

const Rupa := preload("res://scripts/nv3/rupa_makhluk.gd")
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
var _rupa: Node3D               # RupaMakhluk; null bila model belum dipasang
var _rupa_serang := {}          # serangan yang klipnya sedang jalan
var _rupa_goyang := 0.0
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
	_rupa = Rupa.buat("induk")
	if _rupa:
		add_child(_rupa)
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
	dunia.percik(p, "induk_inti" if kali >= 1.0 else "induk")
	dunia.sfx("induk_sakit" if kali >= 1.0 else "peluru_besi", p)
	hp -= dmg * kali
	if kali >= 1.0:
		_goyang = 0.25
	if hp <= 0.0:
		_gugur()
	elif tahap == 2 and hp < hp_maks * 0.4:
		tahap = 3
		_anakan = 2.0
		dunia.sfx("induk_lihat", global_position)
		dunia.sesi.toast.emit("Induk mengamuk.", "bahaya")


func kena_uap(p: Vector3) -> void:
	uap += 1
	_batal()
	terbuka = 5.0
	_efek_inti()
	_jeda = 5.5
	dunia.sfx("uap", p)
	dunia.sfx("induk_sakit", global_position)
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
	var fx: K3Efek = dunia.efek
	if fx != null:                                     # tanda berurat di lantai menggantikan bidang polos
		s["tanda"].visible = false
		if jenis == "hantam":
			fx.bos_tanda_hantam(s["pos"], JARI_HANTAM, s["lama"])
		else:
			fx.bos_tanda_sapu(global_position, s["arah"], 18.0, LEBAR_SAPU, s["lama"])
	dunia.sfx("induk_serang", global_position)


func _batal() -> void:
	if _serang.has("tanda") and is_instance_valid(_serang["tanda"]):
		_serang["tanda"].queue_free()
		if dunia.efek != null:
			dunia.efek.bos_batal()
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
			var fx: K3Efek = dunia.efek
			if fx != null:
				fx.bos_batal()
				if _serang["jenis"] == "hantam":
					fx.bos_hantam(_serang["pos"], JARI_HANTAM)
				else:
					fx.bos_sapu(global_position, _serang["arah"], 18.0, LEBAR_SAPU)
			if _terkena(_serang):
				dunia.lukai(self, 30.0 if _serang["jenis"] == "hantam" else 34.0)
			_serang["tanda"].queue_free()
			_serang = {}
			if _antre.is_empty():
				if tahap >= 2:
					terbuka = 3.6 if tahap == 2 else 4.4
					_efek_inti()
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
	dunia.sfx("induk_mati", global_position)
	dunia.pemain.add_trauma(0.8)
	if dunia.efek != null:
		dunia.efek.bos_mati(global_position)
	for b in get_children():
		if b is Sasaran:
			b.collision_layer = 0
	if _rupa:
		_rupa.mati()
	var tw := create_tween()
	tw.tween_property(self, "position:y", position.y - 1.4, 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(self, "rotation:z", 0.22, 2.2)
	tw.tween_callback(func() -> void: kalah.emit())


func _efek_inti() -> void:
	if dunia.efek != null:
		dunia.efek.bos_inti(self, terbuka, Vector3(0, 1.92, -0.62))


# ------------------------------------------------------------------ gerak tubuh
func _gerakkan(dt: float) -> void:
	_buka = move_toward(_buka, 1.0 if terbuka > 0.0 else 0.0, dt * 2.5)
	if _rupa == null:
		return
	# klip: serangan > goyah (inti kena) > teriak saat terbuka > diam
	if not _serang.is_empty():
		if not is_same(_serang, _rupa_serang):
			_rupa_serang = _serang
			_rupa.serang_dalam(float(_serang["lama"]) - float(_serang["t"]), String(_serang.get("jenis", "hantam")))
	else:
		if not _rupa_serang.is_empty() and _hantam <= 0.0 and not _rupa.selesai() and _jeda > 2.4:
			_rupa.mainkan("limbung", 1.0, 0.2)               # dibatalkan uap
		_rupa_serang = {}
		if _goyang > _rupa_goyang and (_rupa.klip != "limbung" or _rupa.selesai()):
			_rupa.mainkan("limbung", 1.3, 0.08)
		elif _rupa.klip != "diam" and _rupa.selesai():
			_rupa.mainkan("diam", 1.0, 0.35)
	if _goyang > _rupa_goyang:
		_rupa.kilat()
	_rupa_goyang = _goyang
	# cangkang dan inti di atas klip
	_rupa.putar_tulang("cangkangL", Vector3.UP, 1.2 * _buka)
	_rupa.putar_tulang("cangkangR", Vector3.UP, -1.2 * _buka)
	_rupa.skala_tulang("inti", 1.0 + sin(_jam * 5.0) * 0.05 * _buka)
	_rupa.mata_nyala = 1.0 + _buka * (0.6 + 0.4 * sin(_jam * 5.0))
	_rupa.position.x = sin(_jam * 34.0) * 0.05 * _goyang * 4.0
