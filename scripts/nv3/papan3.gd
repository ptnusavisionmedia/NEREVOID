class_name K3Papan
extends Node3D
## Papan nama ruangan di atas setiap pintu, di kedua sisinya: tulisannya ruang di balik pintu itu.
## Lampu di bawah papan hijau bila jalannya terbuka, merah bila masih terkunci.

const D := preload("res://scripts/nv3/data_k3.gd")
const Model := preload("res://scripts/nv3/model_k3.gd")
const Denah := preload("res://scripts/nv3/denah_k3.gd")
const PintuLama := preload("res://scripts/ui/pintu_denah.gd")
const Gaya := preload("res://scripts/ui/gaya_ui.gd")
const LEBAR_TEKS := 0.96
const TERTUTUP := ["A03s", "B06", "B06T", "C05", "A05"]          # bukan jalur pemain

const LANTAI := {"BC_C01": -10.0, "C01_C02": -14.0, "C02_C03": -14.0, "C03_C04": -14.0}          # lantai dek C tidak setinggi denahnya
const BATANG := 0.13                    # dudukan papan yang berdiri di depan kusen; ujungnya masuk ke dinding

var dunia: Node
var papan: Array = []                    # {node, lampu, pintu, lama, buka}
var _antre: Array = []
var _tik := 0.0
var _hijau: Material
var _merah: Material
var _baja: Material


func siapkan(dunia_: Node) -> void:
	name = "K3Papan"
	dunia = dunia_
	_hijau = load(Model.MATDIR + "led_g.tres")
	_merah = load(Model.MATDIR + "led_r.tres")
	_baja = load(Model.MATDIR + "metal_dark.tres")
	for n: String in dunia.pintu:
		var r: Dictionary = dunia.pintu[n]
		var d: Dictionary = D.PINTU[n]
		var m: Marker3D = dunia.penanda[n]
		for s: float in [1.0, -1.0]:
			var sini: String = dunia._sisi_ruang(d, r["asal"] + r["normal"] * s * 0.8)
			_antre.append([r["asal"], r["normal"] * s, float(m.get_meta("tinggi", 2.6)), D.nama_ruang(d["b"] if sini == d["a"] else d["a"]), n, "", 0.385, r["arah"] * -0.12])
	for dek: String in PintuLama.V2:
		var y: float = NV2Denah.DEK_Y[dek]
		for p: Array in PintuLama.V2[dek]:
			if p[0] in TERTUTUP or p[1] in TERTUTUP:
				continue
			var asal := Vector3(p[2], LANTAI.get("%s_%s" % [p[0], p[1]], y), p[3])
			var normal := Vector3.BACK if p[4] == "x" else Vector3.RIGHT
			for s: float in [1.0, -1.0]:
				var q: Vector3 = asal + normal * s * 1.2
				var sini: String = NV2Denah.ruang_di(dek, q.x, q.z)
				var ke: String = p[1] if sini == p[0] else (p[0] if sini == p[1] else (p[0] if s > 0.0 else p[1]))
				_antre.append([asal, normal * s, 2.4, _nama(ke, dek), "", D.PINTU_LAMA.get("%s_%s" % [p[0], p[1]], ""),
					0.0 if p[1] == "C04" else (0.47 if D.PINTU_LAMA.has("%s_%s" % [p[0], p[1]]) else 0.40), Vector3.ZERO])


static func _nama(ke: String, dek: String) -> String:
	match ke:
		"AB": return "Tangga ke Dek " + ("B" if dek == "A" else "A")
		"BC": return "Tangga ke Dek " + ("C" if dek == "B" else "B")
	return D.nama_ruang(ke)


func _physics_process(dt: float) -> void:
	for i in mini(4, _antre.size()):                      # beberapa papan tiap bingkai supaya muat tidak tersendat
		_buat(_antre.pop_back())
	_tik -= dt
	if _tik <= 0.0:
		_tik = 0.5
		segarkan()


func segarkan() -> void:
	for x: Dictionary in papan:
		var buka: bool = dunia.k.pintu_terbuka(x["pintu"]) if x["pintu"] != "" else (x["lama"] == "" or dunia.sesi.keadaan_mesin(x["lama"]) == "terbuka")
		if buka != x["buka"]:
			x["buka"] = buka
			for mi: MeshInstance3D in x["lampu"].find_children("*", "MeshInstance3D", true, false):
				mi.material_override = _hijau if buka else _merah


## Di muka kusen pintu; tanpa kusen, papan mencari dinding rata di atas ambang.
func _buat(a: Array) -> void:
	var asal: Vector3 = a[0]
	var normal: Vector3 = a[1]
	if float(a[6]) > 0.0:
		_pasang(a, asal + normal * float(a[6]) + (a[7] as Vector3) + Vector3(0, a[2] + (0.256 if a[4] != "" else 0.32), 0), 1.40 if a[4] != "" else 1.0)
		if a[4] == "":
			_dudukan(papan.back()["node"])
		return
	var ruang := get_world_3d().direct_space_state
	for y: float in [a[2] + 0.22, a[2] + 0.36, a[2] + 0.5, a[2] + 0.06]:
		var mulai: Vector3 = asal + normal * 1.3 + Vector3(0, y, 0)
		var datar := true
		var kena := Vector3.INF
		var samping: Vector3 = normal.cross(Vector3.UP)
		for g: float in [0.0, -0.5, 0.5]:
			for t: float in [0.0, 0.12, -0.12]:
				var q := PhysicsRayQueryParameters3D.create(mulai + samping * g + Vector3(0, t, 0), asal + samping * g - normal * 0.05 + Vector3(0, y + t, 0), 1)
				var h: Dictionary = ruang.intersect_ray(q)
				if h.is_empty() or (h["position"] as Vector3).distance_to(q.from) < 0.4:
					datar = false
					break
				if kena == Vector3.INF:
					kena = h["position"]
				elif absf((h["position"] - kena).dot(normal)) > 0.03:
					datar = false
					break
			if not datar:
				break
		if not datar:
			continue
		_pasang(a, kena + normal * 0.004, 1.0)
		return
	print("K3Papan: tak ada dinding untuk %s di %s" % [a[3], str(asal)])


## Dua batang baja dari punggung papan ke dinding.
func _dudukan(n: Node3D) -> void:
	for x: float in [-0.38, 0.38]:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.011
		c.bottom_radius = 0.011
		c.height = BATANG
		c.radial_segments = 10
		c.rings = 1
		mi.mesh = c
		mi.material_override = _baja
		mi.rotation.x = PI / 2.0
		mi.position = Vector3(x, 0.0, 0.004 - BATANG * 0.5)
		mi.visibility_range_end = 32.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)


func _pasang(a: Array, p: Vector3, lebar: float) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = p
	n.rotation.y = atan2(a[1].x, a[1].z)
	var badan := Node3D.new()
	badan.scale.x = lebar
	n.add_child(badan)
	var b: Dictionary = Model.pasang(badan, "k3_papan_nama")
	if b.is_empty():
		n.queue_free()
		return
	var l := Label3D.new()
	l.text = str(a[3]).to_upper()
	l.font = Gaya.fon(800)
	l.font_size = 96
	l.outline_size = 0
	l.pixel_size = minf(0.0011, LEBAR_TEKS * lebar / maxf(1.0, l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x))
	l.shaded = false
	l.modulate = Color(0.93, 0.95, 0.88)
	l.position = Vector3(0, 0.012, 0.026)
	n.add_child(l)
	for mi: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		mi.visibility_range_end = 32.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	papan.append({"node": n, "lampu": b["lampu"], "pintu": a[4], "lama": a[5], "buka": null, "teks": l.text})
