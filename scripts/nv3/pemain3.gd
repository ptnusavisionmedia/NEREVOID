extends "res://scripts/nv2/player_v2.gd"
## Pemain kampanye V3: lima senjata, magasin dan isi ulang, bidik, obat dari tas. Gerak dan senter dari V2.

const D := preload("res://scripts/nv3/data_k3.gd")
const Model := preload("res://scripts/nv3/model_k3.gd")
# tangan per senjata: [model, bagian, letak bila berbeda dari bawaan]
const TANGAN := {
	"pisau": [["k3_tangan2", "kanan_pisau"]],
	"p9": [["k3_tangan", "kanan"], ["k3_tangan2", "kiri_p9"]],
	"sg4": [["k3_tangan", "kanan"], ["k3_tangan", "kiri"]],
	"ar7": [["k3_tangan", "kanan"], ["k3_tangan", "kiri", Vector3(0, 0.050, -0.315)]],
	"tb1": [["k3_tangan", "kanan"], ["k3_tangan", "kiri", Vector3(0, 0.0445, -0.400)]],
}
# letak senjata terhadap kamera: siap, putaran siap (derajat), bidik
const POSE := {
	"pisau": [Vector3(0.13, -0.14, -0.33), Vector3(48, 18, 8), Vector3(0.13, -0.14, -0.33)],
	"p9": [Vector3(0.105, -0.150, -0.33), Vector3(1.5, 4, 0), Vector3(0, -0.0885, -0.36)],
	"sg4": [Vector3(0.120, -0.165, -0.27), Vector3(2, 5, 0), Vector3(0, -0.1035, -0.30)],
	"ar7": [Vector3(0.115, -0.170, -0.27), Vector3(2, 5, 0), Vector3(0, -0.1330, -0.24)],
	"tb1": [Vector3(0.120, -0.170, -0.27), Vector3(2, 5, 0), Vector3(0, -0.110, -0.30)],
}
const FOV_BIDIK := 58.0

signal menembak(id: String)

var k: K3Kampanye = null
var dunia: Node = null
var ui: Node = null
var membidik := false
var _pegang := ""
var _isi_t := 0.0
var _ayun := 0.0
var _senjata: Node3D = null
var _bagian := {}
var _letak := {}
var _bidik_t := 0.0
var _goyang := 0.0


func pasang_kampanye(k_: K3Kampanye, dunia_: Node) -> void:
	k = k_
	dunia = dunia_
	k.berubah.connect(func(_a: String) -> void: segarkan_senjata())
	segarkan_senjata()
	_flash_on = true                                    # senter menyala sejak awal supaya musuh di ruang gelap terlihat
	if _flash_light != null:
		_flash_light.visible = true


func segarkan_senjata() -> void:
	if k == null or _pegang == str(k.s["pakai"]):
		return
	_pegang = str(k.s["pakai"])
	_isi_t = 0.0
	reloading = 0.0
	cooldown = maxf(cooldown, 0.35)
	for c in _viewmodel.get_children():
		if c != _muzzle:
			c.queue_free()
	_senjata = Node3D.new()
	_viewmodel.add_child(_senjata)
	_viewmodel.position.y = -0.6
	_bagian = Model.pasang(_senjata, D.BARANG[_pegang]["model"])
	for x: Array in TANGAN[_pegang]:
		var h: Dictionary = Model.pasang(_senjata, x[0], [x[1]])
		if h.has(x[1]):
			_bagian["tangan_" + str(x[1])] = h[x[1]]
			if x.size() > 2:
				(h[x[1]] as Node3D).position = x[2]
	_letak = {}
	for b: String in _bagian:
		_letak[b] = (_bagian[b] as Node3D).position
	for mi: GeometryInstance3D in _senjata.find_children("*", "GeometryInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tempel_tingkat()
	_muzzle.position = {"p9": Vector3(0, 0.05, -0.2), "sg4": Vector3(0, 0.05, -0.62), "ar7": Vector3(0, 0.07, -0.605)}.get(_pegang, Vector3(0, 0.03, -0.45))


func _input(event: InputEvent) -> void:
	if terkunci() or k == null:
		return
	if event.is_action_pressed("perban"):
		use_bandage()
	elif event.is_action_pressed("lempar"):
		throw_item("benda")
	elif event.is_action_pressed("senter"):
		toggle_flashlight()
	elif event.is_action_pressed("k3_isi"):
		start_reload()
	elif event.is_action_pressed("k3_ganti"):
		ganti(1)
	else:
		for i in D.URUT_SENJATA.size():
			if event.is_action_pressed("k3_senjata%d" % (i + 1)):
				k.pegang(D.URUT_SENJATA[i])


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if not terkunci() and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			ganti(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			ganti(1)


func ganti(arah: int) -> void:
	if k == null:
		return
	var ada: Array = D.URUT_SENJATA.filter(func(x: String) -> bool: return k.punya_senjata(x))
	k.pegang(ada[posmod(ada.find(k.s["pakai"]) + arah, ada.size())])


func _physics_process(delta: float) -> void:
	membidik = not terkunci() and _semua_input and Input.is_action_pressed("k3_bidik") and reloading <= 0.0 and not sprinting
	if reloading > 0.0:
		reloading -= delta
		if not alive:
			reloading = 0.0
		elif reloading <= 0.0:
			_selesai_isi()
	super(delta)
	if membidik:
		velocity.x *= 0.9
		velocity.z *= 0.9
	_goyang = lerpf(_goyang, clampf(speed_now * 0.35, 0.0, 1.6), minf(1.0, delta * 6.0))


func _camera_fx(delta: float, moving: bool) -> void:
	super(delta, moving)
	if membidik:
		cam.fov = lerpf(cam.fov, FOV_BIDIK, minf(1.0, delta * 14.0))
	_ayun = maxf(0.0, _ayun - delta * 3.2)
	var pose: Array = POSE.get(_pegang, POSE["p9"])
	_bidik_t = move_toward(_bidik_t, float(membidik and _pegang != "pisau"), delta * 7.0)
	var dasar: Vector3 = pose[2] if membidik else pose[0]
	if reloading > 0.0:
		dasar += Vector3(0, -0.12, 0.05)
	if terkunci() and not alive:
		dasar.y -= 0.5
	var t := minf(1.0, delta * 13.0)
	_pos_senjata = _pos_senjata.lerp(dasar, t)
	var bob := sin(_bob) * 0.012 * (0.3 if membidik else 1.0) * clampf(speed_now, 0.0, 1.5)
	_viewmodel.position = _pos_senjata + Vector3(0, bob, _kick * 1.6 - sin(_ayun * PI) * 0.22 * float(_pegang == "pisau"))
	_viewmodel.rotation = Vector3(_kick * 1.3 - (0.55 if reloading > 0.0 else 0.0) - sin(_ayun * PI) * 0.5 * float(_pegang == "pisau"), sin(_ayun * PI) * 0.7 * float(_pegang == "pisau"), 0) \
		+ (pose[1] as Vector3) * (PI / 180.0) * (1.0 - _bidik_t)
	if _senjata != null and is_instance_valid(_senjata):
		_geser("slide", clampf(_kick * 0.9, 0.0, 0.036))
		var pompa: float = sin(clampf(cooldown / 0.95, 0.0, 1.0) * PI) * 0.09 if _pegang == "sg4" and reloading <= 0.0 else 0.0
		_geser("pompa", pompa)
		if _pegang == "sg4":
			_geser("tangan_kiri", pompa)
		if _pegang == "ar7":                                # magasin turun, lalu masuk lagi
			var f: float = 1.0 - clampf(reloading / 2.1, 0.0, 1.0) if reloading > 0.0 else 0.0
			var turun: float = smoothstep(0.08, 0.30, f) * (1.0 - smoothstep(0.50, 0.74, f))
			for b: String in ["magasin", "tangan_kiri"]:
				if _bagian.has(b):
					(_bagian[b] as Node3D).position = _letak[b] + Vector3(-0.05 * turun, -0.26 * turun, 0.12 * turun * float(b != "magasin"))
		if _bagian.has("tombak"):
			(_bagian["tombak"] as Node3D).visible = k != null and int(k.s["mag"]["tb1"]) > 0


func _geser(bagian: String, z: float) -> void:
	if _bagian.has(bagian):
		(_bagian[bagian] as Node3D).position = _letak[bagian] + Vector3(0, 0, z)


## Tingkat yang sudah dipasang terlihat pada senjatanya.
func _tempel_tingkat() -> void:
	for x: Array in [["p9", "magasin", "k3_magasin", Vector3(-0.0114, -0.0158, 0.0029), Vector3(166, 0, -90)],
			["sg4", "popor", "k3_popor", Vector3(0.019, 0.0175, 0.1765), Vector3(-90, 0, 90)]]:
		if _pegang == x[0] and x[1] in k.s["tingkat"]:
			var a := Node3D.new()
			_senjata.add_child(a)
			Model.pasang(a, x[2])
			a.position = x[3]
			a.rotation_degrees = x[4]


var _pos_senjata := Vector3(0.17, -0.5, -0.42)


# ------------------------------------------------------------------ tembak
func sebaran() -> float:
	var c: Dictionary = D.SENJATA[_pegang]
	var s: float = float(c["sebar"])
	if _pegang == "sg4":
		return s * (0.65 if "popor" in k.s["tingkat"] else 1.0)
	return s * (0.25 if membidik else 1.0) + _goyang * (0.3 if membidik else 1.0)


func shoot() -> void:
	if terkunci() or not tembak_aktif or k == null or cooldown > 0.0 or healing > 0.0:
		return
	var id: String = _pegang
	var c: Dictionary = D.SENJATA[id]
	if reloading > 0.0:
		if not c.get("satuan", false) or int(k.s["mag"][id]) <= 0:
			return
		reloading = 0.0
	if not k.tembak():
		cooldown = 0.3
		if k.bisa_isi():
			start_reload()
		else:
			_bunyi("kosong", -4.0)
		return
	cooldown = float(c["jeda"])
	if id == "pisau":
		_ayun = 1.0
		_bunyi("pisau_ayun", -6.0)
	else:
		_kick = {"p9": 0.045, "sg4": 0.13, "ar7": 0.032, "tb1": 0.06}[id]
		add_trauma({"p9": 0.16, "sg4": 0.42, "ar7": 0.10, "tb1": 0.15}[id])
		_muzzle.light_energy = 0.0 if id == "tb1" else 7.0
		_bunyi("tembak_" + id, 0.0)
		if id == "ar7":                                     # laras naik sedikit tiap peluru
			head.rotation.x = clampf(head.rotation.x + deg_to_rad(0.20 if membidik else 0.32), -1.4, 1.4)
			rotation.y += deg_to_rad(randf_range(-0.16, 0.16))
		if id == "sg4":
			get_tree().create_timer(0.32, false).timeout.connect(_bunyi.bind("pompa_sg4", -5.0))
	var fx := _efek()
	if fx != null and id != "pisau":
		fx.tembak(_muzzle, id)
		if id == "p9" or id == "ar7":
			fx.casing(_muzzle, id)
		elif id == "sg4":                                   # selongsong keluar saat pompa ditarik
			get_tree().create_timer(0.36, false).timeout.connect(_selongsong_pompa)
	menembak.emit(id)
	if dunia != null:
		dunia.bunyi(kaki(), float(c["bunyi"]), "tembakan")
	var ruang := get_world_3d().direct_space_state
	var asal: Vector3 = cam.global_position
	var basis_k: Basis = cam.global_transform.basis
	var kena := {}
	for i in int(c["butir"]):
		var lebar: float = tan(deg_to_rad(sebaran()))
		var a := randf() * TAU
		var r := sqrt(randf()) * lebar
		var arah: Vector3 = (-basis_k.z + basis_k.x * cos(a) * r + basis_k.y * sin(a) * r).normalized()
		var q := PhysicsRayQueryParameters3D.create(asal, asal + arah * float(c["jangkau"]), 1 | 4)
		q.exclude = [get_rid()]
		var h: Dictionary = ruang.intersect_ray(q)
		if h.is_empty():
			continue
		if h.collider != null and h.collider.has_method("hit"):
			var jarak: float = asal.distance_to(h.position)
			var susut: float = clampf(1.25 - jarak / float(c["jangkau"]), 0.25, 1.0) if id == "sg4" else 1.0
			if not kena.has(h.collider):
				kena[h.collider] = [0.0, h.position, arah, false]
			var kali: float = h.collider.pengali(h.position, arah, float(c["kepala"])) if h.collider.has_method("pengali") else 1.0
			kena[h.collider][0] += float(c["dmg"]) * susut * kali
			kena[h.collider][3] = kena[h.collider][3] or kali > 1.3
		elif id == "pisau":
			if fx != null:
				fx.gores(h.position, h.normal, h.collider is AnimatableBody3D)
		else:
			if fx != null:
				var permukaan: String = fx.jenis_permukaan(h.collider)
				if permukaan == "logam" and (h.normal as Vector3).y > 0.8 and h.position.y < kaki().y + 0.15:
					permukaan = "beton"                             # lantai berubin: debu dan serpih, bukan percik logam
				fx.peluru_kena(h.position, h.normal, permukaan, h.collider is AnimatableBody3D or h.collider is RigidBody3D)
			else:
				_spark(h.position, h.normal)
			if i == 0 and has_node("/root/Sfx"):
				get_node("/root/Sfx").play_at("peluru_besi", h.position, -8.0, 25.0)
	if id == "pisau" and not kena.is_empty():
		_bunyi("pisau_kena", -4.0)
	for m in kena:
		if fx != null and m is Node:                        # makhluk dek lama tidak meminta percik sendiri; zirah Penyelam Berat memantulkan
			if m.is_in_group("monster_v2"):
				if m.tak_terkalahkan:                      # Penghantam memantulkan peluru: tidak berdarah
					fx.kena_zirah(kena[m][1], -(kena[m][2] as Vector3))
				elif m.hidup() and m.state != m.S.DORMANT:
					fx.darah_makhluk(kena[m][1], kena[m][2])
			elif m is K3Makhluk and m.jenis == "selam_berat" and m.pengali(kena[m][1], kena[m][2], 1.0) < 1.0:
				fx.kena_zirah(kena[m][1], -(kena[m][2] as Vector3))
		m.hit(kena[m][1], kena[m][0], self)
		if m.has_method("dorong"):
			m.dorong(kena[m][2], float(c["dorong"]))
		var jatuh: bool = m.has_method("hidup") and not m.hidup()
		if jatuh:
			_bunyi("bunuh", -4.0)
		elif kena[m][3]:
			_bunyi("kena_kepala", -5.0)
		if ui != null:
			ui.tanda_kena(2 if jatuh else int(kena[m][3]))


func _efek() -> K3Efek:
	return dunia.get("efek") as K3Efek if dunia != null else null


func _selongsong_pompa() -> void:
	var fx := _efek()
	if fx != null and alive and _pegang == "sg4":
		fx.casing(_muzzle, "sg4")


func _bunyi(nama: String, db: float) -> void:
	if has_node("/root/Sfx"):
		get_node("/root/Sfx").play_ui(nama, db)


func start_reload() -> void:
	if terkunci() or reloading > 0.0 or healing > 0.0 or k == null or not k.bisa_isi():
		return
	reloading = k.jeda_isi()
	_bunyi("isi_" + _pegang, -4.0)


func _selesai_isi() -> void:
	reloading = 0.0
	if k.isi() > 0 and D.SENJATA[_pegang].get("satuan", false) and k.bisa_isi():
		start_reload()


func use_bandage() -> void:
	if terkunci() or k == null or healing > 0.0:
		return
	if k.pakai_obat():
		healing = 1.2
		_bunyi("perban", -4.0)


func bangkit() -> void:
	super()
	reloading = 0.0
	segarkan_senjata()
