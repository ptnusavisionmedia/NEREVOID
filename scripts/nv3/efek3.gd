class_name K3Efek
extends Node3D
## Efek visual kampanye V3. Semua partikel tinggal di beberapa MultiMesh tetap; geraknya dihitung di shader dari waktu lahir,
## jadi CPU hanya menulis sekali per partikel dan tidak ada simpul baru saat menembak. Slot tertua dipakai ulang bila penuh.
##
##   var efek := K3Efek.new(); add_child(efek); efek.siapkan(pemain.cam, peta)
##   efek.tembak(pemain._muzzle, "p9"); efek.peluru_kena(h.position, h.normal, efek.jenis_permukaan(h.collider))
##   efek.pasang_suasana(kode_ruang)      # dipanggil saat pemain pindah ruang

const DIR := "res://assets/nadir/vfx/"
const SLOT := {"asap": 176, "nyala": 144, "bekas": 56, "selongsong": 18, "pecahan": 64, "daging": 40, "s_asap": 190, "s_bekas": 24}
const DEBU_UDARA := 120
const G := 9.8

# sel atlas asap: [sel pertama, jumlah bingkai]
const ASAP := [0, 16]
const UAP := [16, 12]
const DEBU := [28, 8]
const DARAH := [44, 8]
const TETES_BULAT := [52, 1]
const TETES_EKOR := [53, 1]
const TETES_BENANG := [54, 1]
const CIPRATAN := [55, 5]
const GELEMBUNG := [60, 1]
const DEBU_BUTIR := [62, 1]
# sel atlas nyala
const BUSUR := 20
const GORESAN := [28, 1]
const KILAP := [29, 1]
const HALO := [30, 1]
const BARA := [31, 1]
# sel bekas
const B_LOGAM := 0
const B_BETON := 2
const B_KACA := 4
const B_KARANG := 6
const B_DARAH := 8
const B_RETAK := 12

enum { PUDAR, SURUT, TETAP, LENGKUNG }          # kurva alfa di shader

const WARNA_DARAH := Color(0.42, 0.95, 0.90)
const KABUT_DARAH := Color(0.035, 0.17, 0.165)
const PERCIK_PANAS := Color(1.0, 0.72, 0.40)
const LARAS := {
	"p9": {"sel": 0, "uk": 0.24, "kuat": 1.0, "lama": 0.050, "asap": 0.20},
	"sg4": {"sel": 1, "uk": 0.46, "kuat": 1.0, "lama": 0.065, "asap": 0.42},
	"ar7": {"sel": 2, "uk": 0.30, "kuat": 0.95, "lama": 0.042, "asap": 0.18},
}

## Kurangi kilat: nyala diredam, cahaya sesaat hampir hilang, busur listrik tidak berkedip.
var kurangi_kilat := false:
	set(v):
		kurangi_kilat = v
		if _mat.has("nyala"):
			_mat["nyala"].set_shader_parameter(&"redam", 0.38 if v else 1.0)
## Android dan perangkat lemah: jumlah partikel dan debu udara dikurangi.
var hemat := OS.has_feature("mobile")
var kamera: Camera3D = null
var senter: SpotLight3D = null
var peta: Node3D = null
var ruang := ""
var waktu := 0.0

var _g := {}                                    # nama -> {mm, mi, n, i, habis}
var _mat := {}
var _kilat: MeshInstance3D
var _kilat_m: ShaderMaterial
var _kilat_t := 0.0
var _kilat_lama := 0.05
var _kilat_kuat := 0.0
var _laras: Node3D = null
var _cahaya: OmniLight3D
var _cahaya_t := 0.0
var _cahaya_lama := 0.1
var _cahaya_kuat := 0.0
var _pancar: Array[Dictionary] = []             # pemancar sementara berslot tetap: uap dan inti bos
var _tanda: Array[Dictionary] = []
var _bebek := 0                                 # panggilan peluru_kena pada bingkai ini
var _bingkai := -1
var _senapan := 0
var _tanpa_bekas := false
var _lampu: Array = []
var _lampu_dekat: Array = []
var _lampu_t := 0.0
var _hangat := 4
var _lp := PackedVector4Array()
var _lw := PackedVector3Array()
var _titik_uap := {}                            # ruang -> [[pos, arah]]
var _acak := RandomNumberGenerator.new()
var _segi := QuadMesh.new()


func _init() -> void:
	name = "K3Efek"
	top_level = true


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_acak.randomize()
	_lp.resize(4)
	_lw.resize(4)
	_mat["asap"] = _bahan("efek_asap", {"lembar": "efek_asap"}, 2)
	_mat["nyala"] = _bahan("efek_nyala", {"lembar": "efek_nyala"}, 3)
	_mat["bekas"] = _bahan("efek_bekas", {"lembar": "efek_bekas", "arah_muka": "efek_bekas_n"}, 1)
	_mat["jaring"] = _bahan("efek_jaring", {}, 0)
	var jr := _jaring()
	for n: String in SLOT:
		var dasar: String = n.trim_prefix("s_")
		_grup(n, jr.get(n, _segi), _mat["jaring"] if jr.has(n) else _mat[dasar], int(SLOT[n]))
	# gelembung di luar jendela digambar sebelum kaca
	var luar: ShaderMaterial = _mat["asap"].duplicate()
	luar.render_priority = -1
	_mat["luar"] = luar
	_grup("s_luar", _segi, luar, 40)
	_buat_kilat()
	_cahaya = OmniLight3D.new()
	_cahaya.shadow_enabled = false
	_cahaya.visible = false
	_cahaya.omni_range = 5.0
	add_child(_cahaya)
	for i in 4:
		_pancar.append({"sisa": 0.0, "t": 0.0, "pos": Vector3.ZERO, "arah": Vector3.UP, "jenis": "", "simpul": null})
	for i in 3:
		_tanda.append(_buat_tanda())
	kurangi_kilat = kurangi_kilat


## `kam` kamera pemain (senter dicari pada anaknya), `peta_` akar stasiun untuk lampu, jendela, dan pipa.
func siapkan(kam: Camera3D, peta_: Node3D = null) -> void:
	kamera = kam
	senter = null
	if kam != null:
		for c in kam.get_children():
			if c is SpotLight3D:
				senter = c
	peta = peta_
	_lampu = peta.find_children("*", "Light3D", true, false).filter(func(l: Node) -> bool: return l is OmniLight3D or l is SpotLight3D) if peta != null else []
	_lampu_dekat = _lampu
	_titik_uap.clear()


# ================================================================== penyusunan
func _bahan(shader: String, lembar: Dictionary, urut: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(DIR + shader + ".gdshader")
	for k: String in lembar:
		var p: String = DIR + String(lembar[k]) + ".png"
		if ResourceLoader.exists(p):
			m.set_shader_parameter(k, load(p))
	m.render_priority = urut
	return m


func _jaring() -> Dictionary:
	var hasil := {}
	if ResourceLoader.exists(DIR + "efek_jaring.glb"):
		var g: Node = (load(DIR + "efek_jaring.glb") as PackedScene).instantiate()
		for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
			hasil[String(mi.name)] = mi.mesh
		g.free()
	return hasil


func _grup(n: String, jaring: Mesh, m: Material, jumlah: int) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = jaring
	mm.instance_count = jumlah
	mm.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	var mati := Transform3D(Basis(Vector3.ZERO, Vector3(-1.0e6, 0.001, 0.0), Vector3.ZERO), Vector3.ZERO)
	for i in jumlah:
		mm.set_instance_transform(i, mati)
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.name = n
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.custom_aabb = mm.custom_aabb
	mi.ignore_occlusion_culling = true
	add_child(mi)
	_g[n] = {"mm": mm, "mi": mi, "n": jumlah, "i": 0, "habis": -1.0}


func _buat_kilat() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b: Array in [[Vector3(0, 0, -1), Vector3(0, 1, 0), 0.0], [Vector3(0, 0, -1), Vector3(1, 0, 0), 0.0], [Vector3(1, 0, 0), Vector3(0, 1, 0), 1.0]]:
		var kn: Vector3 = b[0]
		var at: Vector3 = b[1]
		var depan: bool = b[2] > 0.5
		var o := Vector3(0, 0, -0.10) if depan else Vector3(0, 0, 0.076)      # pangkal api sel samping ada di 7,6% dari kiri
		for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			st.set_normal(kn.cross(at))
			st.set_uv(Vector2(q[0], 1 - q[1]))
			st.set_uv2(Vector2(b[2], 0))
			st.add_vertex(o + kn * (q[0] - (0.5 if depan else 0.0)) + at * (q[1] - 0.5))
	_kilat = MeshInstance3D.new()
	_kilat.name = "KilatLaras"
	_kilat.mesh = st.commit()
	_kilat_m = _bahan("efek_kilat", {"lembar": "efek_nyala"}, 4)
	_kilat.material_override = _kilat_m
	_kilat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kilat.extra_cull_margin = 2.0
	_kilat.ignore_occlusion_culling = true
	_kilat.visible = false
	add_child(_kilat)


func _buat_tanda() -> Dictionary:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	mi.mesh = pm
	var m := _bahan("efek_tanda", {"derau": "efek_urat"}, 1)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return {"mi": mi, "m": m, "t": 0.0, "lama": 0.0}


# ================================================================== tiap bingkai
func _process(dt: float) -> void:
	waktu += dt
	_urus_lampu(dt)
	for n: String in _g:
		var r: Dictionary = _g[n]
		(r["mi"] as Node3D).visible = waktu < float(r["habis"]) or _hangat > 0
	_kilat.visible = _kilat_t > 0.0 or _hangat > 0
	if _hangat > 0:                                 # gambar sekali sejak awal supaya pipa shader siap sebelum tembakan pertama
		_hangat -= 1
	if _kilat_t > 0.0:
		_kilat_t -= dt
		if _laras != null and is_instance_valid(_laras) and _laras.is_inside_tree():
			var b: Basis = _laras.global_transform.basis.orthonormalized()
			_kilat.global_transform = Transform3D(b * Basis(Vector3.BACK, _kilat.get_meta(&"guling", 0.0)) * Basis.from_scale(Vector3.ONE * _kilat.get_meta(&"uk", 0.2)), _laras.global_position)
		_kilat_m.set_shader_parameter(&"kuat", _kilat_kuat * clampf(_kilat_t / _kilat_lama + 0.25, 0.0, 1.0))
	else:
		_laras = null
	if _cahaya_t > 0.0:
		_cahaya_t -= dt
		var f := clampf(_cahaya_t / _cahaya_lama, 0.0, 1.0)
		_cahaya.light_energy = _cahaya_kuat * f * f
		_cahaya.visible = _cahaya_t > 0.0
	for p in _pancar:
		if p["sisa"] > 0.0:
			_urus_pancar(p, dt)
	for t in _tanda:
		if t["lama"] > 0.0:
			t["t"] += dt
			t["m"].set_shader_parameter(&"maju", clampf(t["t"] / t["lama"], 0.0, 1.0))
			t["m"].set_shader_parameter(&"jam", t["t"])
			if t["t"] > t["lama"] + 0.05:
				t["lama"] = 0.0
				(t["mi"] as Node3D).visible = false


func _urus_lampu(dt: float) -> void:
	if kamera == null or not is_instance_valid(kamera):
		kamera = get_viewport().get_camera_3d()
		if kamera != null:
			for c in kamera.get_children():
				if c is SpotLight3D:
					senter = c
	var sa := Vector4.ZERO
	var sb := Vector4(0, 0, -1, 0.8)
	if senter != null and is_instance_valid(senter) and senter.is_inside_tree():
		if senter.visible:
			var p := senter.global_position
			sa = Vector4(p.x, p.y, p.z, senter.light_energy * 0.42)
		var z := -senter.global_transform.basis.z.normalized()
		sb = Vector4(z.x, z.y, z.z, cos(deg_to_rad(senter.spot_angle)))
	_lampu_t -= dt
	var segar := _lampu_t <= 0.0
	if segar:
		_lampu_t = 0.25
		_pilih_lampu()
	for n: String in _mat:
		var m: ShaderMaterial = _mat[n]
		m.set_shader_parameter(&"waktu", waktu)
		if n == "nyala":
			continue
		m.set_shader_parameter(&"senter_a", sa)
		m.set_shader_parameter(&"senter_b", sb)
		if segar:
			m.set_shader_parameter(&"lampu_p", _lp)
			m.set_shader_parameter(&"lampu_w", _lw)


## Empat lampu ruangan yang paling berpengaruh di dekat kamera, untuk menerangi asap dan pecahan di shader.
func _pilih_lampu() -> void:
	var skor := [0.0, 0.0, 0.0, 0.0]
	for i in 4:
		_lp[i] = Vector4(0, -999, 0, 0.01)
		_lw[i] = Vector3.ZERO
	if kamera == null:
		return
	var k := kamera.global_position
	for l: Light3D in _lampu_dekat:
		if not is_instance_valid(l) or not l.is_visible_in_tree() or l.light_energy < 0.02:
			continue
		var r: float = (l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range
		var p := l.global_position
		var s: float = l.light_energy * r / (1.0 + p.distance_squared_to(k))
		if s <= skor[3]:
			continue
		var j := 3
		while j > 0 and s > skor[j - 1]:
			skor[j] = skor[j - 1]
			_lp[j] = _lp[j - 1]
			_lw[j] = _lw[j - 1]
			j -= 1
		skor[j] = s
		_lp[j] = Vector4(p.x, p.y, p.z, r)
		var w := l.light_color.srgb_to_linear() * minf(l.light_energy, 4.0) * 0.55
		_lw[j] = Vector3(w.r, w.g, w.b)


# ================================================================== menulis partikel
## Papan yang selalu menghadap kamera. `putaran` > 0: berulang selamanya tiap sekian detik (untuk suasana).
func _papan(grup: String, sel: Array, pos: Vector3, v: Vector3, umur: float, s0: float, s1: float, w: Color, redup := PUDAR,
		grav := 0.0, hambat := 0.0, tarik := 0.0, sudut := -1.0, tunda := 0.0, putaran := 0.0) -> void:
	var r: Dictionary = _g[grup]
	var i: int = r["i"]
	r["i"] = (i + 1) % int(r["n"])
	var lahir := waktu + tunda
	r["habis"] = INF if putaran != 0.0 else maxf(r["habis"], lahir + umur)
	var mm: MultiMesh = r["mm"]
	mm.set_instance_transform(i, Transform3D(Basis(v, Vector3(lahir, umur, s0), Vector3(s1, grav, hambat)), pos))
	mm.set_instance_color(i, w)
	var a: float = sudut if sudut >= 0.0 else _acak.randf_range(0.02, TAU)
	mm.set_instance_custom_data(i, Color(float(sel[0]) + 64.0 * float(sel[1]), a + 8.0 * redup, tarik, putaran))


## Gambar pada permukaan. `uk` garis tengah akhir (m); `awal` bagian ukuran saat lahir, melebar dengan laju `muai`.
func _bekas(sel: int, pos: Vector3, n: Vector3, uk: float, umur: float, w := Color.WHITE, awal := 1.0, muai := 0.0, tunda := 0.0,
		riak_ := false, putaran := 0.0, grup := "bekas") -> void:
	if _tanpa_bekas and grup == "bekas" and not riak_:
		return
	var r: Dictionary = _g[grup]
	var i: int = r["i"]
	r["i"] = (i + 1) % int(r["n"])
	var kn := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized().rotated(n, _acak.randf() * TAU)
	var lahir := waktu + tunda
	r["habis"] = INF if putaran != 0.0 else maxf(r["habis"], lahir + umur)
	var mm: MultiMesh = r["mm"]
	mm.set_instance_transform(i, Transform3D(Basis(n * uk, Vector3(lahir, umur, awal), kn), pos))
	mm.set_instance_color(i, w)
	mm.set_instance_custom_data(i, Color(float(sel), 1.0 if riak_ else 0.0, muai, putaran))


func _benda(grup: String, varian: int, pos: Vector3, v: Vector3, umur: float, s: float, lantai: float, w := Color.WHITE, putar := 14.0, tebal := 0.006) -> void:
	var r: Dictionary = _g[grup]
	var i: int = r["i"]
	r["i"] = (i + 1) % int(r["n"])
	r["habis"] = maxf(r["habis"], waktu + umur)
	var mm: MultiMesh = r["mm"]
	mm.set_instance_transform(i, Transform3D(Basis(v, Vector3(waktu, umur, s), Vector3(maxf(lantai, 0.0), varian, putar)), pos))
	mm.set_instance_color(i, w)
	mm.set_instance_custom_data(i, Color(tebal, 0, 0, 0))


func _sinar(a: Vector3, b: Vector3) -> Dictionary:
	if not is_inside_tree():
		return {}
	var ruang_f := get_world_3d().direct_space_state
	return ruang_f.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)) if ruang_f != null else {}


## Jarak ke lantai di bawah titik; 1,2 m bila tidak ada lantai (dunia uji tanpa kolisi).
func _ke_lantai(p: Vector3, jauh := 5.0) -> float:
	var h := _sinar(p, p - Vector3(0, jauh, 0))
	return p.y - (h.position as Vector3).y if not h.is_empty() else 1.2


func _kerucut(n: Vector3, lebar: float) -> Vector3:
	var a := _acak.randf() * TAU
	var kn := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var r := sqrt(_acak.randf()) * lebar
	return (n + (kn * cos(a) + n.cross(kn) * sin(a)) * r).normalized()


func _banyak(n: int) -> int:
	return maxi(1, int(n * (0.6 if hemat else 1.0)))


func _abu(k: float, a: float) -> Color:
	return Color(k, k, k, a)


func _sorot(pos: Vector3, w: Color, kuat: float, lama: float, jangkau := 5.0) -> void:
	if kurangi_kilat:
		kuat *= 0.2
		lama *= 2.0
	_cahaya.global_position = pos
	_cahaya.light_color = w
	_cahaya.omni_range = jangkau
	_cahaya.light_energy = kuat
	_cahaya.visible = true
	_cahaya_kuat = kuat
	_cahaya_lama = lama
	_cahaya_t = lama


func _percik(pos: Vector3, n: Vector3, jumlah: int, laju: float, lebar := 0.9, w := PERCIK_PANAS, umur := 0.38) -> void:
	for i in _banyak(jumlah):
		var v := _kerucut(n, lebar) * laju * _acak.randf_range(0.35, 1.0)
		var s := _acak.randf_range(0.010, 0.020)
		_papan("nyala", GORESAN, pos, v, umur * _acak.randf_range(0.5, 1.2), s, s * 0.6, w * _acak.randf_range(0.8, 1.0), SURUT, G, 1.6, 1.5)


# ================================================================== senjata
## Api dan asap di ujung laras. -Z simpul laras = arah tembak. tb1 hanya mengembuskan gas.
func tembak(muzzle: Node3D, senjata: String) -> void:
	if muzzle == null or not muzzle.is_inside_tree():
		return
	var t := muzzle.global_transform
	var maju := -t.basis.z.normalized()
	if senjata == "tb1":
		for i in 3:
			_papan("asap", UAP, t.origin + maju * (0.06 + 0.10 * i), maju * (3.4 - i * 0.8) + Vector3(0, 0.15, 0), 0.40 + 0.12 * i, 0.09, 0.42, Color(0.80, 0.92, 0.95, 0.34), PUDAR, -0.2, 5.0)
		for i in _banyak(5):
			_papan("asap", TETES_BULAT, t.origin, _kerucut(maju, 0.5) * _acak.randf_range(1.0, 3.0), 0.45, 0.008, 0.006, Color(1.3, 1.5, 1.5, 0.8), TETAP, G, 0.8, 0.05)
		return
	if not LARAS.has(senjata):
		return
	var c: Dictionary = LARAS[senjata]
	var sel: int = c["sel"]
	if senjata == "ar7":
		_senapan += 1
		sel += _senapan % 2
	_laras = muzzle
	_kilat_lama = c["lama"]
	_kilat_t = _kilat_lama
	_kilat_kuat = float(c["kuat"]) * (0.28 if kurangi_kilat else 1.0)
	_kilat.set_meta(&"uk", float(c["uk"]) * _acak.randf_range(0.85, 1.15))
	_kilat.set_meta(&"guling", _acak.randf() * TAU)
	_kilat.global_position = t.origin
	_kilat_m.set_shader_parameter(&"sel", float(sel))
	if senjata == "ar7" and _senapan % 2 == 0:             # tembakan beruntun: asap tiap dua peluru
		return
	for i in 3 if senjata == "sg4" else 1:
		_papan("asap", ASAP, t.origin + maju * (0.10 + 0.12 * i), maju * (1.9 - 0.45 * i) + Vector3(0, 0.22, 0), 0.75 + 0.2 * i, 0.07, float(c["asap"]) * (1.0 + 0.35 * i), Color(0.62, 0.63, 0.66, 0.26), PUDAR, -0.12, 3.6)
	if senjata == "sg4":
		_percik(t.origin + maju * 0.1, maju, 6, 7.0, 0.35, PERCIK_PANAS, 0.22)


## Selongsong terlempar ke kanan laras. sg4 dipanggil saat pompa ditarik.
func casing(asal: Node3D, senjata: String) -> void:
	if asal == null or not asal.is_inside_tree() or not (senjata in ["p9", "sg4", "ar7"]):
		return
	var b := asal.global_transform.basis.orthonormalized()
	var mundur: float = {"p9": 0.14, "sg4": 0.50, "ar7": 0.42}[senjata]
	var p := asal.global_position + b.z * mundur + b.x * 0.03
	var v := b.x * _acak.randf_range(1.2, 1.9) + Vector3.UP * _acak.randf_range(1.1, 1.8) + b.z * _acak.randf_range(0.0, 0.5)
	_benda("selongsong", {"p9": 0, "sg4": 1, "ar7": 2}[senjata], p, v, 7.0, 1.0, _ke_lantai(p, 3.0), Color.WHITE, _acak.randf_range(16.0, 30.0), {"p9": 0.005, "sg4": 0.010, "ar7": 0.005}[senjata])


## Jenis bekas dari simpul yang kena. Meta "permukaan" pada penabrak menang; selain itu ditebak dari nama.
func jenis_permukaan(benda: Object) -> String:
	if not benda is Node:
		return "logam"
	var x: Node = benda
	if x.has_meta("permukaan"):
		return str(x.get_meta("permukaan"))
	if x.is_in_group("k3_makhluk"):
		return "daging"
	for i in 3:
		var nm := String(x.name).to_lower()
		if "kaca" in nm:                                 # kusen jendela tetap logam
			return "kaca"
		if "sarang" in nm or "karang" in nm:
			return "karang"
		if "air" == nm or "k3_air" in nm:
			return "air"
		x = x.get_parent()
		if x == null:
			break
	return "logam"


## `normal` keluar dari permukaan. Tembakan menyebar dalam satu bingkai otomatis memakai versi ringan sesudah tiga titik.
func peluru_kena(pos: Vector3, normal: Vector3, jenis: String, tanpa_bekas := false) -> void:
	var f := Engine.get_process_frames()
	if f != _bingkai:
		_bingkai = f
		_bebek = 0
	_bebek += 1
	var ringan := _bebek > 3
	var n := normal.normalized() if normal.length() > 0.01 else Vector3.UP
	_tanpa_bekas = tanpa_bekas                       # benda bergerak: bekas akan tertinggal melayang
	match jenis:
		"daging": darah_makhluk(pos, -n)
		"beton": _kena_beton(pos, n, ringan)
		"air": _kena_air(pos, ringan)
		"karang": _kena_karang(pos, n, ringan)
		"kaca": _kena_kaca(pos, n, ringan)
		_: _kena_logam(pos, n, ringan)
	_tanpa_bekas = false


func _kena_logam(pos: Vector3, n: Vector3, ringan: bool) -> void:
	var p := pos + n * 0.012
	_papan("nyala", HALO, p, Vector3.ZERO, 0.07, 0.20, 0.10, Color(1.0, 0.62, 0.30, 1.0), SURUT)
	_percik(p, n, 3 if ringan else 9, 6.5, 1.3)
	_bekas(B_LOGAM + _acak.randi() % 2, pos, n, _acak.randf_range(0.085, 0.115), 22.0)
	if ringan:
		return
	_papan("asap", ASAP, p + n * 0.05, n * 0.5 + Vector3(0, 0.15, 0), 0.9, 0.07, 0.32, Color(0.56, 0.57, 0.60, 0.55), PUDAR, -0.1, 3.0)
	var l := _ke_lantai(p)
	for i in 2:
		_benda("pecahan", 0, p, _kerucut(n, 0.9) * _acak.randf_range(1.2, 3.0), 3.0, _acak.randf_range(0.5, 1.0), l)


func _kena_beton(pos: Vector3, n: Vector3, ringan: bool) -> void:
	var p := pos + n * 0.02
	_papan("asap", DEBU, p + n * 0.07, n * 1.5, 0.85, 0.14, 0.62, Color(0.62, 0.58, 0.50, 0.92), PUDAR, 0.15, 4.5)
	_bekas(B_BETON + _acak.randi() % 2, pos, n, _acak.randf_range(0.15, 0.22), 22.0)
	if ringan:
		return
	_papan("asap", ASAP, p + n * 0.12, n * 0.5 + Vector3(0, 0.05, 0), 1.5, 0.16, 0.60, Color(0.66, 0.64, 0.60, 0.26), PUDAR, 0.05, 3.0)
	var l := _ke_lantai(p)
	for i in _banyak(6):
		_benda("pecahan", 1 + _acak.randi() % 2, p, _kerucut(n, 1.0) * _acak.randf_range(1.0, 3.6), 3.5, _acak.randf_range(0.4, 1.0), l)
	_percik(p, n, 2, 4.0)


func _kena_air(pos: Vector3, ringan: bool) -> void:
	_papan("asap", CIPRATAN, pos + Vector3(0, 0.13, 0), Vector3.ZERO, 0.42, 0.26, 0.40, Color(1.5, 1.7, 1.75, 0.85), TETAP, 0.0, 0.0, 0.0, 0.0)
	_bekas(0, pos, Vector3.UP, 0.9, 1.5, Color(1.2, 1.35, 1.4), 1.0, 0.0, 0.0, true)
	if ringan:
		return
	_bekas(0, pos, Vector3.UP, 1.3, 1.9, Color(1.0, 1.1, 1.2), 1.0, 0.0, 0.22, true)
	_papan("asap", UAP, pos + Vector3(0, 0.12, 0), Vector3(0, 1.0, 0), 0.55, 0.14, 0.40, Color(0.80, 0.92, 0.95, 0.30), PUDAR, 1.0, 2.0)
	for i in _banyak(8):
		_papan("asap", TETES_EKOR, pos, _kerucut(Vector3.UP, 0.45) * _acak.randf_range(1.4, 3.2), 0.55, 0.018, 0.012, Color(2.6, 3.0, 3.1, 0.75), TETAP, G, 0.0, 0.35)


func _kena_karang(pos: Vector3, n: Vector3, ringan: bool) -> void:
	var p := pos + n * 0.02
	_papan("asap", DEBU, p + n * 0.06, n * 1.2, 0.65, 0.10, 0.42, Color(0.55, 0.40, 0.31, 0.60), PUDAR, 0.3, 4.0)
	_bekas(B_KARANG + _acak.randi() % 2, pos, n, _acak.randf_range(0.14, 0.20), 18.0)
	_tetes_darah(p, n, 3 if ringan else 6, 2.4)
	if ringan:
		return
	var l := _ke_lantai(p)
	for i in _banyak(4):
		_benda("daging", 3, p, _kerucut(n, 0.9) * _acak.randf_range(1.0, 3.0), 4.0, _acak.randf_range(0.35, 0.8), l, Color.WHITE, 12.0, 0.02)


func _kena_kaca(pos: Vector3, n: Vector3, ringan: bool) -> void:
	var p := pos + n * 0.012
	_bekas(B_KACA + _acak.randi() % 2, pos, n, _acak.randf_range(0.26, 0.38), 24.0, Color(1.5, 1.6, 1.65))
	_papan("asap", DEBU, p + n * 0.04, n * 0.9, 0.45, 0.06, 0.24, Color(0.80, 0.90, 0.92, 0.38), PUDAR, 0.6, 4.0)
	if ringan:
		return
	var l := _ke_lantai(p)
	for i in _banyak(8):
		_benda("pecahan", 3, p, _kerucut(n, 1.0) * _acak.randf_range(0.8, 2.8), 3.5, _acak.randf_range(0.3, 0.9), l, Color(1.2, 1.3, 1.3), 18.0, 0.002)
	for i in 3:
		_papan("nyala", KILAP, p, _kerucut(n, 1.0) * _acak.randf_range(0.6, 1.8), 0.30, 0.05, 0.02, Color(0.45, 0.60, 0.65), LENGKUNG, G, 0.5)


# ================================================================== makhluk
func _tetes_darah(pos: Vector3, arah: Vector3, jumlah: int, laju: float, lebar := 0.8) -> void:
	for i in _banyak(jumlah):
		var v := _kerucut(arah, lebar) * laju * _acak.randf_range(0.35, 1.0) + Vector3(0, 0.6, 0)
		var s := _acak.randf_range(0.012, 0.034)
		_papan("asap", TETES_EKOR if i % 3 else TETES_BENANG, pos, v, _acak.randf_range(0.4, 0.75), s, s * 0.7, WARNA_DARAH, TETAP, G, 0.4, 0.28)


## Darah hijau kebiruan. `arah` arah peluru: semburan keluar di sisi masuk, percikan utama terbawa ke belakang.
func darah_makhluk(pos: Vector3, arah: Vector3) -> void:
	var a := arah.normalized() if arah.length() > 0.01 else Vector3.FORWARD
	_papan("asap", DARAH, pos - a * 0.06, -a * 0.5, 0.34, 0.18, 0.46, WARNA_DARAH, TETAP, 1.0, 3.0)
	_papan("asap", ASAP, pos - a * 0.05, -a * 0.6, 0.55, 0.12, 0.44, Color(KABUT_DARAH * 2.6, 0.62), PUDAR, 0.4, 3.5)
	_tetes_darah(pos, -a, 4, 2.2)
	_tetes_darah(pos, a, 4, 3.6, 0.6)
	var h := _sinar(pos + a * 0.4, pos + a * 2.6)              # dinding di belakang tubuh ikut ternoda
	if not h.is_empty():
		_bekas(B_DARAH + _acak.randi() % 4, h.position, h.normal, _acak.randf_range(0.28, 0.55), 26.0, Color.WHITE, 0.75, 5.0, 0.06 + pos.distance_to(h.position) / 9.0)
	elif _acak.randf() < 0.6:
		noda_darah(pos + a * 0.5, _acak.randf_range(0.16, 0.34), 0.35)


## Noda di lantai di bawah titik.
func noda_darah(pos: Vector3, garis_tengah: float, tunda := 0.0, umur := 28.0) -> void:
	var h := _sinar(pos, pos - Vector3(0, 4.0, 0))
	if not h.is_empty():
		_bekas(B_DARAH + _acak.randi() % 4, h.position, h.normal, garis_tengah, umur, Color.WHITE, 0.55, 3.0, tunda)


func mati_makhluk(pos: Vector3, skala := 1.0) -> void:
	for i in 3:
		_papan("asap", DARAH, pos + Vector3(_acak.randf_range(-0.12, 0.12), 0.1 * i, _acak.randf_range(-0.12, 0.12)), Vector3(0, 0.5, 0), 0.42, 0.34 * skala, 0.95 * skala, WARNA_DARAH, TETAP, 1.5, 2.0, 0.0, -1.0, 0.04 * i)
		_papan("asap", ASAP, pos + _kerucut(Vector3.UP, 1.5) * 0.15, _kerucut(Vector3.UP, 1.5) * 0.7, 1.1 + 0.2 * i, 0.25 * skala, 0.95 * skala, Color(KABUT_DARAH * 2.2, 0.55), PUDAR, 0.25, 3.0)
	_tetes_darah(pos, Vector3.UP, int(14 * skala), 3.4, 1.3)
	var l := _ke_lantai(pos)
	for i in 3:
		_benda("daging", [0, 1, 4][i], pos, _kerucut(Vector3.UP, 1.1) * _acak.randf_range(1.6, 3.0), 9.0, _acak.randf_range(0.8, 1.2) * skala, l, Color.WHITE, 9.0, 0.012)
	var h := _sinar(pos, pos - Vector3(0, 4.0, 0))
	if not h.is_empty():                                       # genangan merembes pelan di bawah tubuh
		_bekas(B_DARAH + _acak.randi() % 4, h.position, h.normal, 1.35 * skala, 30.0, Color.WHITE, 0.25, 0.9, 0.35)


func sarang_pecah(pos: Vector3) -> void:
	var p := pos + Vector3(0, 0.45, 0)
	_sorot(p, Color(1.0, 0.50, 0.20), 3.0, 0.35, 4.5)
	_papan("nyala", HALO, p, Vector3.ZERO, 0.22, 1.4, 0.7, Color(0.95, 0.42, 0.14, 0.8), SURUT)
	for i in 4:
		_papan("asap", DARAH, p + _kerucut(Vector3.UP, 1.4) * 0.2, _kerucut(Vector3.UP, 1.4) * 0.8, 0.45, 0.45, 1.25, WARNA_DARAH, TETAP, 1.5, 2.0, 0.0, -1.0, 0.03 * i)
	for i in 5:
		var v := _kerucut(Vector3.UP, 1.8)
		_papan("asap", DEBU if i % 2 else ASAP, p + v * 0.2, v * 1.5, 1.3 + 0.2 * i, 0.4, 1.35, Color(0.38, 0.33, 0.28, 0.55), PUDAR, 0.2, 2.6)
	_tetes_darah(p, Vector3.UP, 16, 4.6, 1.5)
	var l := _ke_lantai(p)
	for i in _banyak(14):
		var v := _kerucut(Vector3.UP, 1.6) * _acak.randf_range(1.6, 4.2)
		_benda("daging", 2 + i % 3, p + v * 0.05, v, 10.0, _acak.randf_range(0.7, 1.6), l, Color.WHITE, 11.0, 0.03)
	for i in 3:
		_benda("daging", i % 2, p, _kerucut(Vector3.UP, 1.2) * _acak.randf_range(2.0, 3.6), 10.0, 1.25, l, Color.WHITE, 8.0, 0.014)
	for i in _banyak(9):                                       # sisa cahaya telur melayang padam
		_papan("nyala", BARA, p, _kerucut(Vector3.UP, 1.4) * _acak.randf_range(0.8, 2.2), _acak.randf_range(0.9, 1.9), 0.030, 0.012, Color(1.0, 0.45, 0.14), SURUT, -0.25, 2.2)
	var h := _sinar(p, p - Vector3(0, 3.0, 0))
	if not h.is_empty():
		_bekas(B_DARAH + _acak.randi() % 4, h.position, h.normal, 1.9, 30.0, Color.WHITE, 0.45, 4.0, 0.08)


## Serpih karang tanpa bekas, untuk sarang dan cangkang yang bergerak atau hancur.
func serpih_karang(pos: Vector3, normal: Vector3) -> void:
	peluru_kena(pos, normal, "karang", true)


## Pelat zirah menahan sebagian peluru: percik logam tanpa bekas (tubuhnya terus bergerak).
func kena_zirah(pos: Vector3, normal: Vector3) -> void:
	var p := pos + normal.normalized() * 0.05
	_papan("nyala", HALO, p, Vector3.ZERO, 0.14, 0.34, 0.14, Color(1.0, 0.66, 0.34, 1.0), SURUT)
	_percik(p, normal.normalized(), 14, 4.5, 1.2)


## Ujung pisau mengenai dinding: goresan dan beberapa percik.
func gores(pos: Vector3, normal: Vector3, tanpa_bekas := false) -> void:
	var n := normal.normalized()
	_percik(pos + n * 0.012, n, 3, 2.4, 1.4)
	_tanpa_bekas = tanpa_bekas
	_bekas(B_LOGAM + _acak.randi() % 2, pos, n, 0.045, 14.0)
	_tanpa_bekas = false


## Karang penutup pintu runtuh.
func karang_runtuh(pos: Vector3) -> void:
	for i in 5:
		var v := _kerucut(Vector3.UP, 2.4)
		_papan("asap", DEBU if i % 2 else ASAP, pos + v * 0.35, v * 1.1, 1.3 + 0.2 * i, 0.35, 1.25, Color(0.52, 0.40, 0.33, 0.55), PUDAR, 0.2, 2.6)
	var l := _ke_lantai(pos)
	for i in _banyak(20):
		var v := _kerucut(Vector3.UP, 2.2) * _acak.randf_range(1.0, 3.2)
		_benda("daging", 2 + i % 2, pos + Vector3(v.x, v.y * 0.5, v.z) * 0.18, v, 8.0, _acak.randf_range(0.8, 1.8), l, Color.WHITE, 10.0, 0.03)


## Pemain terluka: tetes darah merah jatuh di dekat kaki.
func luka_pemain(kaki: Vector3) -> void:
	for i in _banyak(5):
		var s := _acak.randf_range(0.012, 0.024)
		_papan("asap", TETES_BULAT, kaki + Vector3(_acak.randf_range(-0.2, 0.2), 0.9, _acak.randf_range(-0.2, 0.2)),
				Vector3(_acak.randf_range(-0.4, 0.4), 0.2, _acak.randf_range(-0.4, 0.4)), 0.45, s, s, Color(0.45, 0.02, 0.015, 1.0), TETAP, G, 0.2)
	var h := _sinar(kaki + Vector3(0, 0.5, 0), kaki - Vector3(0, 0.6, 0))
	if not h.is_empty():
		_bekas(B_DARAH + _acak.randi() % 4, h.position + Vector3(_acak.randf_range(-0.3, 0.3), 0, _acak.randf_range(-0.3, 0.3)), h.normal,
				_acak.randf_range(0.22, 0.34), 30.0, Color(4.5, 0.08, 0.06), 0.7, 3.0, 0.4)


## Hapus bekas pada permukaan (dipakai saat mesin atau sekat bergerak).
func bersihkan_bekas() -> void:
	var r: Dictionary = _g["bekas"]
	if r["habis"] < 0.0:
		return
	var mati := Transform3D(Basis(Vector3.ZERO, Vector3(-1.0e6, 0.001, 0.0), Vector3.ZERO), Vector3.ZERO)
	for i in int(r["n"]):
		(r["mm"] as MultiMesh).set_instance_transform(i, mati)
	r["habis"] = -1.0


# ================================================================== benda dan mesin
func ambil(pos: Vector3, warna: Color) -> void:
	var w := Color(warna.r, warna.g, warna.b) * 0.85
	w.a = 1.0
	_papan("nyala", KILAP, pos + Vector3(0, 0.05, 0), Vector3(0, 0.25, 0), 0.55, 0.14, 0.46, w, LENGKUNG, 0.0, 0.0, 0.0, 0.0)
	_papan("nyala", HALO, pos, Vector3.ZERO, 0.60, 0.22, 0.52, w * Color(0.55, 0.55, 0.55, 1.0), LENGKUNG)
	for i in _banyak(7):
		var v := _kerucut(Vector3.UP, 0.9) * _acak.randf_range(0.4, 0.9)
		_papan("nyala", BARA, pos + v * 0.12, v, _acak.randf_range(0.45, 0.8), 0.022, 0.008, w, SURUT, -0.5, 2.5, 0.0, -1.0, 0.03 * i)


func percik_listrik(pos: Vector3) -> void:
	var jl := 2 if kurangi_kilat else 4
	for i in jl:
		_papan("nyala", [BUSUR + _acak.randi() % 8, 1], pos, Vector3.ZERO, 0.10 if not kurangi_kilat else 0.18, _acak.randf_range(0.28, 0.46), 0.42, Color(0.75, 0.90, 1.0), TETAP, 0.0, 0.0, 0.0, -1.0, 0.075 * i + _acak.randf() * 0.03)
	_papan("nyala", HALO, pos, Vector3.ZERO, 0.30, 0.50, 0.28, Color(0.22, 0.48, 0.90), SURUT)
	_percik(pos, Vector3.UP, 7, 3.2, 1.8, Color(0.75, 0.88, 1.0), 0.5)
	_percik(pos, Vector3.DOWN, 7, 2.2, 1.4, PERCIK_PANAS, 0.65)
	_papan("asap", ASAP, pos + Vector3(0, 0.05, 0), Vector3(0, 0.35, 0), 1.3, 0.08, 0.38, Color(0.55, 0.57, 0.62, 0.30), PUDAR, -0.1, 1.5, 0.0, -1.0, 0.12)
	_sorot(pos, Color(0.55, 0.78, 1.0), 1.8, 0.22, 4.0)


## Semburan uap dari titik bocor selama `detik`; paling banyak empat pemancar sekaligus (yang tersisa paling sedikit diganti).
func uap(pos: Vector3, arah: Vector3, detik: float) -> void:
	_mulai_pancar("uap", pos, arah.normalized() if arah.length() > 0.01 else Vector3.UP, detik, null)


func _mulai_pancar(jenis: String, pos: Vector3, arah: Vector3, detik: float, simpul: Node3D) -> void:
	var pilih: Dictionary = _pancar[0]
	for p in _pancar:
		if p["sisa"] < pilih["sisa"]:
			pilih = p
	pilih["sisa"] = minf(detik, 60.0)
	pilih["t"] = 0.0
	pilih["pos"] = pos
	pilih["arah"] = arah
	pilih["jenis"] = jenis
	pilih["simpul"] = simpul


func _urus_pancar(p: Dictionary, dt: float) -> void:
	p["sisa"] -= dt
	p["t"] -= dt
	if p["t"] > 0.0:
		return
	var pos: Vector3 = p["pos"]
	if p["jenis"] == "uap":
		p["t"] = 0.11 if not hemat else 0.17
		var a: Vector3 = p["arah"]
		var v := _kerucut(a, 0.12)
		_papan("asap", UAP, pos + v * 0.10, v * _acak.randf_range(4.2, 5.6), 0.80, 0.10, 0.85, Color(0.82, 0.88, 0.90, 0.38), PUDAR, -0.7, 3.6)
		if _acak.randf() < 0.4:
			_papan("asap", ASAP, pos + a * 0.7, a * 0.7 + Vector3(0, 0.3, 0), 1.7, 0.45, 1.15, Color(0.78, 0.84, 0.87, 0.16), PUDAR, -0.25, 1.2)
		return
	var s: Variant = p["simpul"]
	if s != null and (not is_instance_valid(s) or not (s as Node3D).is_inside_tree()):
		p["sisa"] = 0.0
		return
	if s != null:
		pos = (s as Node3D).global_transform * pos
	p["t"] = 0.20
	_papan("nyala", HALO, pos, Vector3.ZERO, 0.60, 1.15, 1.45, Color(0.70, 0.27, 0.07) if not kurangi_kilat else Color(0.42, 0.16, 0.05), LENGKUNG)
	for i in 2:
		_papan("nyala", BARA, pos + _kerucut(Vector3.UP, 3.0) * 0.35, _kerucut(Vector3.UP, 1.2) * 0.6, 1.2, 0.030, 0.010, Color(1.0, 0.50, 0.16), SURUT, -0.4, 0.8)
	if _acak.randf() < 0.45:
		_papan("asap", UAP, pos + _kerucut(Vector3.UP, 2.0) * 0.4, Vector3(0, 0.7, 0), 1.2, 0.3, 0.9, Color(0.75, 0.62, 0.52, 0.20), PUDAR, -0.2, 1.0)


## Uap pekat yang mengisi kotak bahaya selama menyembur. Dipanggil berulang; `kotak` titik tengah dan ukuran dalam ruang `tf`.
func awan_uap(tf: Transform3D, ukuran: Vector3) -> void:
	for i in _banyak(6):
		var p := tf * Vector3(_acak.randf_range(-0.45, 0.45) * ukuran.x, _acak.randf_range(-0.5, 0.1) * ukuran.y, _acak.randf_range(-0.45, 0.45) * ukuran.z)
		_papan("asap", UAP if i % 2 else ASAP, p, Vector3(0, _acak.randf_range(1.2, 2.4), 0), _acak.randf_range(0.6, 0.85), 0.45, 1.05,
				Color(0.86, 0.90, 0.93, 0.50), PUDAR, -0.3, 1.6)


## Setetes air dari `pos` (langit-langit) sampai lantai, lalu cipratan dan riak kecil.
func tetes(pos: Vector3) -> void:
	var l := _ke_lantai(pos, 8.0)
	var t := sqrt(2.0 * l / G)
	_papan("asap", TETES_EKOR, pos, Vector3.ZERO, t, 0.020, 0.016, Color(2.6, 3.0, 3.1, 0.8), TETAP, G, 0.0, 0.30)
	var b := pos - Vector3(0, l, 0)
	_papan("asap", CIPRATAN, b + Vector3(0, 0.035, 0), Vector3.ZERO, 0.26, 0.07, 0.11, Color(1.5, 1.7, 1.75, 0.8), TETAP, 0.0, 0.0, 0.0, 0.0, t)
	_bekas(0, b, Vector3.UP, 0.34, 0.9, Color(1.2, 1.35, 1.4), 1.0, 0.0, t, true)


func riak(pos: Vector3) -> void:
	_bekas(0, pos, Vector3.UP, 0.95, 1.7, Color(1.2, 1.35, 1.4), 1.0, 0.0, 0.0, true)
	_bekas(0, pos, Vector3.UP, 1.35, 2.1, Color(0.9, 1.05, 1.1), 1.0, 0.0, 0.28, true)


func gelembung(pos: Vector3) -> void:
	for i in _banyak(10):
		var s := _acak.randf_range(0.010, 0.040)
		_papan("asap", [GELEMBUNG[0] + (1 if i % 5 == 0 else 0), 1], pos + _kerucut(Vector3.UP, 3.0) * 0.08, Vector3(_acak.randf_range(-0.12, 0.12), 0.35 + s * 9.0, _acak.randf_range(-0.12, 0.12)), _acak.randf_range(1.2, 2.2), s, s * 1.4, Color(1.8, 2.1, 2.2, 0.75), TETAP, 0.0, 0.0, 0.0, -1.0, _acak.randf() * 0.5)


## Debu rontok (benturan, pintu berat, langkah besar).
func debu(pos: Vector3) -> void:
	for i in 4:
		var v := _kerucut(Vector3.UP, 2.2)
		_papan("asap", DEBU if i < 2 else ASAP, pos + v * 0.12, v * 0.8, 1.1 + 0.3 * i, 0.22, 0.85, Color(0.62, 0.60, 0.56, 0.36), PUDAR, 0.15, 2.4)
	var l := _ke_lantai(pos)
	for i in 4:
		_benda("pecahan", 2, pos, _kerucut(Vector3.UP, 1.5) * _acak.randf_range(0.4, 1.4), 3.0, _acak.randf_range(0.4, 0.9), l)


## Mesin menyala: hentakan uap, percikan kecil, debu terguncang, dan pijar kuning sebentar.
func mesin_hidup(pos: Vector3) -> void:
	_sorot(pos + Vector3(0, 0.6, 0), Color(1.0, 0.78, 0.42), 1.6, 0.9, 4.0)
	_papan("nyala", HALO, pos, Vector3.ZERO, 0.9, 0.5, 1.2, Color(0.55, 0.36, 0.13), LENGKUNG)
	for i in 5:
		var v := Vector3(_acak.randf_range(-1, 1), 0.5, _acak.randf_range(-1, 1)).normalized()
		_papan("asap", UAP if i < 3 else ASAP, pos + v * 0.2, v * 2.4, 1.2 + 0.2 * i, 0.2, 1.05, Color(0.76, 0.80, 0.82, 0.36), PUDAR, -0.5, 2.6, 0.0, -1.0, 0.09 * i)
	_percik(pos, Vector3.UP, 9, 3.6, 1.6, PERCIK_PANAS, 0.6)
	uap(pos + Vector3(0, 0.1, 0), Vector3.UP, 0.8)


# ================================================================== bos
## Tanda lingkaran di lantai selama `detik` sebelum pukulan jatuh. Hilang sendiri; bos_batal() menghapus lebih awal.
func bos_tanda_hantam(pos: Vector3, jari: float, detik: float) -> void:
	_pasang_tanda(Transform3D(Basis.from_scale(Vector3(jari * 2.0, 1, jari * 2.0)), pos + Vector3(0, 0.03, 0)), true, Vector2.ONE * jari * 2.0, detik)


## Tanda sapuan: jalur dari `pos` ke `arah`.
func bos_tanda_sapu(pos: Vector3, arah: Vector3, panjang: float, lebar: float, detik: float) -> void:
	var a := Vector3(arah.x, 0, arah.z).normalized()
	_pasang_tanda(Transform3D(Basis(Vector3.UP, atan2(a.x, a.z)) * Basis.from_scale(Vector3(lebar, 1, panjang)), pos + a * panjang * 0.5 + Vector3(0, 0.03, 0)), false, Vector2(lebar, panjang), detik)


func _pasang_tanda(tf: Transform3D, lingkar: bool, uk: Vector2, detik: float) -> void:
	var t: Dictionary = _tanda[0]
	for x in _tanda:
		if x["lama"] <= 0.0:
			t = x
			break
		if x["t"] > t["t"]:
			t = x
	t["t"] = 0.0
	t["lama"] = maxf(detik, 0.05)
	(t["mi"] as MeshInstance3D).global_transform = tf
	(t["mi"] as MeshInstance3D).visible = true
	var m: ShaderMaterial = t["m"]
	m.set_shader_parameter(&"lingkar", lingkar)
	m.set_shader_parameter(&"ukuran", uk)
	m.set_shader_parameter(&"maju", 0.0)


func bos_batal() -> void:
	for t in _tanda:
		t["lama"] = 0.0
		(t["mi"] as Node3D).visible = false


## Hantaman tentakel: lantai retak, cincin debu keluar, serpih beton terlempar.
func bos_hantam(pos: Vector3, jari: float) -> void:
	_bekas(B_RETAK + _acak.randi() % 2, pos, Vector3.UP, jari * 1.9, 20.0, Color.WHITE, 0.7, 14.0)
	var n := _banyak(13)
	for i in n:
		var a := TAU * (i + _acak.randf() * 0.6) / n
		var v := Vector3(cos(a), 0.10, sin(a))
		_papan("asap", DEBU if i % 2 else ASAP, pos + v * jari * 0.28 + Vector3(0, 0.14, 0), v * jari * 2.3, _acak.randf_range(0.9, 1.4), 0.40, 1.35, Color(0.60, 0.57, 0.52, 0.50), PUDAR, -0.05, 2.6)
	_papan("asap", DEBU, pos + Vector3(0, 0.35, 0), Vector3(0, 2.0, 0), 1.0, 0.7, 1.9, Color(0.60, 0.57, 0.52, 0.55), PUDAR, 1.0, 2.5)
	for i in _banyak(16):
		var v := _kerucut(Vector3.UP, 1.2) * _acak.randf_range(2.0, 5.5)
		_benda("pecahan", 1 + i % 2, pos + Vector3(v.x, 0.3, v.z) * 0.15, v, 6.0, _acak.randf_range(1.0, 2.8), 0.05, Color.WHITE, 12.0, 0.015)
	_tetes_darah(pos + Vector3(0, 0.1, 0), Vector3.UP, 5, 3.0, 1.4)


func bos_sapu(pos: Vector3, arah: Vector3, panjang: float, lebar: float) -> void:
	var a := Vector3(arah.x, 0, arah.z).normalized()
	var kn := a.cross(Vector3.UP)
	var n := _banyak(16)
	for i in n:
		var u := (i + 0.5) / n
		var sisi := 1.0 if i % 2 else -1.0
		var p := pos + a * panjang * u + kn * sisi * _acak.randf() * lebar * 0.35 + Vector3(0, 0.18, 0)
		_papan("asap", DEBU if i % 3 else ASAP, p, a * 3.2 + kn * sisi * 1.6 + Vector3(0, 0.5, 0), 1.2, 0.45, 1.5, Color(0.60, 0.57, 0.52, 0.46), PUDAR, 0.0, 2.4, 0.0, -1.0, 0.16 * u)
		if i % 2 == 0:
			_benda("pecahan", 1 + i % 2, p, a * 3.0 + _kerucut(Vector3.UP, 1.0) * _acak.randf_range(1.0, 3.2), 5.0, _acak.randf_range(0.9, 2.0), 0.18, Color.WHITE, 12.0, 0.012)
	for i in 3:
		_bekas(B_RETAK + i % 2, pos + a * panjang * (0.2 + 0.3 * i), Vector3.UP, lebar * 0.85, 18.0, Color.WHITE, 0.8, 12.0, 0.04 * i)


## Inti terbuka: pijar berdenyut dan bara selama `detik`. `simpul` diikuti; `geser` titik inti pada ruang lokalnya.
func bos_inti(simpul: Node3D, detik: float, geser := Vector3.ZERO) -> void:
	bos_inti_tutup()
	if simpul == null or not simpul.is_inside_tree():
		return
	_mulai_pancar("inti", geser, Vector3.UP, detik, simpul)
	var p := simpul.global_transform * geser
	_sorot(p, Color(1.0, 0.45, 0.16), 3.5, 0.6, 7.0)
	for i in 4:
		var v := _kerucut(-simpul.global_transform.basis.z.normalized(), 1.0)
		_papan("asap", UAP, p + v * 0.3, v * 2.2, 1.1, 0.3, 1.3, Color(0.80, 0.70, 0.62, 0.36), PUDAR, -0.4, 2.4)


func bos_inti_tutup() -> void:
	for p in _pancar:
		if p["jenis"] == "inti":
			p["sisa"] = 0.0


func bos_kena_inti(pos: Vector3, arah: Vector3) -> void:
	darah_makhluk(pos, arah)
	_papan("nyala", HALO, pos, Vector3.ZERO, 0.14, 0.75, 0.4, Color(1.0, 0.50, 0.18), SURUT)
	for i in _banyak(6):
		_papan("nyala", BARA, pos, _kerucut(-arah.normalized(), 0.9) * _acak.randf_range(1.0, 3.0), 0.6, 0.032, 0.012, Color(1.0, 0.55, 0.20), SURUT, 2.0, 1.5)


func bos_mati(pos: Vector3) -> void:
	bos_batal()
	bos_inti_tutup()
	_sorot(pos + Vector3(0, 1.5, 0), Color(1.0, 0.50, 0.20), 5.0, 1.2, 10.0)
	var depan := Vector3.ZERO
	if kamera != null and is_instance_valid(kamera):
		depan = ((kamera.global_position - pos) * Vector3(1, 0, 1)).normalized() * 1.6
	for i in 5:
		var p := pos + depan + Vector3(_acak.randf_range(-1.0, 1.0), 0.8 + 0.5 * i, _acak.randf_range(-1.0, 1.0))
		_papan("asap", DARAH, p, Vector3(0, 0.4, 0), 0.55, 0.7, 2.0, WARNA_DARAH, TETAP, 1.0, 2.0, 0.0, -1.0, 0.28 * i)
		_papan("asap", ASAP, p, _kerucut(Vector3.UP, 1.5) * 0.9, 2.4, 0.8, 2.2, Color(KABUT_DARAH * 2.4, 0.55), PUDAR, 0.1, 1.6, 0.0, -1.0, 0.28 * i)
	_tetes_darah(pos + Vector3(0, 1.8, 0), Vector3.UP, 20, 5.0, 1.6)
	for i in 10:
		_papan("nyala", BARA, pos + Vector3(0, 1.8, 0), _kerucut(Vector3.UP, 1.6) * _acak.randf_range(0.8, 2.6), _acak.randf_range(1.4, 3.0), 0.04, 0.012, Color(1.0, 0.45, 0.14), SURUT, -0.2, 1.4)
	var h := _sinar(pos + Vector3(0, 1.0, 0), pos - Vector3(0, 3.0, 0))
	if not h.is_empty():
		_bekas(B_DARAH, h.position, h.normal, 5.0, 60.0, Color.WHITE, 0.2, 0.5, 0.6)


# ================================================================== suasana ruang
## Suasana hanya untuk ruang tempat pemain berada: debu udara dalam cahaya, tetesan langit-langit, uap bocor, gelembung di luar jendela.
## Memanggil lagi dengan ruang yang sama tidak berbuat apa-apa. "" menghapus.
func pasang_suasana(ruang_: String) -> void:
	if ruang_ == ruang:
		return
	hapus_suasana()
	ruang = ruang_
	var kotak := kotak_ruang(ruang_)
	if kotak.size == Vector3.ZERO:
		ruang = ""
		_lampu_dekat = _lampu
		return
	var luas := kotak.grow(5.0)
	_lampu_dekat = _lampu.filter(func(l: Variant) -> bool: return is_instance_valid(l) and luas.has_point((l as Node3D).global_position))
	_lampu_t = 0.0
	_mat["asap"].set_shader_parameter(&"ruang_a", kotak.position)
	_mat["asap"].set_shader_parameter(&"ruang_b", kotak.end)
	var rg := RandomNumberGenerator.new()
	rg.seed = hash(ruang_)                                     # letak tetap sama tiap kali kembali ke ruang ini
	for i in DEBU_UDARA / (2 if hemat else 1):
		var s := rg.randf_range(0.0035, 0.0085)
		_papan("s_asap", [DEBU_BUTIR[0] + (1 if i % 4 == 0 else 0), 1], Vector3(rg.randf() * 9.0, rg.randf() * 4.0, rg.randf() * 9.0),
			Vector3(rg.randf_range(-0.03, 0.03), rg.randf_range(-0.025, 0.012), rg.randf_range(-0.03, 0.03)), 1.0, s, s, Color(0.80, 0.86, 0.86, 0.85), TETAP, 0.0, 0.0, 0.0, -1.0, 0.0, -1.0)
	var aman := ruang_ in ["H02", "R05", "M03"]
	_pasang_tetes(kotak, rg, 1 if aman else 3)
	if not aman:
		_pasang_uap(kotak, rg, 2 if ruang_[0] in ["M", "C"] else 1)
	_pasang_jendela(kotak, rg)
	_pasang_air(kotak, rg)


func hapus_suasana() -> void:
	ruang = ""
	var mati := Transform3D(Basis(Vector3.ZERO, Vector3(-1.0e6, 0.001, 0.0), Vector3.ZERO), Vector3.ZERO)
	for n in ["s_asap", "s_bekas", "s_luar"]:
		var r: Dictionary = _g[n]
		if r["habis"] < 0.0:
			continue
		for i in int(r["n"]):
			(r["mm"] as MultiMesh).set_instance_transform(i, mati)
			(r["mm"] as MultiMesh).set_instance_custom_data(i, Color(0, 0, 0, 0))
		r["i"] = 0
		r["habis"] = -1.0


## Kotak dalam sebuah ruang V3 atau V2; ukuran nol bila kode tidak dikenal.
static func kotak_ruang(kode: String) -> AABB:
	for w: String in K3Denah.SAYAP:
		for r: Array in K3Denah.SAYAP[w]:
			if r[0] == kode:
				return AABB(Vector3(r[2], float(K3Denah.Y[w]) + 0.02, r[3]), Vector3(r[4], 3.2, r[5]))
	for d: String in NV2Denah.DEKS:
		for r: Array in NV2Denah.DEKS[d]:
			if r[0] == kode:
				return AABB(Vector3(r[2], float(NV2Denah.DEK_Y[d]) + 0.02 - (2.0 if d == "C" else 0.0), r[3]), Vector3(r[4], 3.2 + (2.0 if d == "C" else 0.0), r[5]))
	return AABB()


static func _ada_ruang(p: Vector3) -> bool:
	return K3Denah.ruang_di(p) != "" or NV2Denah.ruang_di(NV2Denah.dek_dari_y(p.y), p.x, p.z) != ""


func _pasang_tetes(kotak: AABB, rg: RandomNumberGenerator, jumlah: int) -> void:
	var dapat := 0
	for coba in jumlah * 4:
		if dapat >= jumlah:
			return
		var p := kotak.position + Vector3(rg.randf_range(0.12, 0.88) * kotak.size.x, minf(1.6, kotak.size.y * 0.5), rg.randf_range(0.12, 0.88) * kotak.size.z)
		var atas := _sinar(p, p + Vector3(0, 6.0, 0))
		var bawah := _sinar(p, p - Vector3(0, 6.0, 0))
		if atas.is_empty() or bawah.is_empty() or (bawah.normal as Vector3).y < 0.9:
			continue
		var l: float = (atas.position as Vector3).y - (bawah.position as Vector3).y
		if l < 1.8:
			continue
		dapat += 1
		var a: Vector3 = atas.position - Vector3(0, 0.02, 0)
		var b: Vector3 = bawah.position
		var t := sqrt(2.0 * (l - 0.02) / G)
		var ulang := rg.randf_range(1.9, 4.6)
		var mulai := rg.randf() * ulang
		_papan("s_asap", TETES_BULAT, a, Vector3.ZERO, ulang * 0.55, 0.002, 0.020, Color(2.4, 2.8, 2.9, 0.8), TETAP, 0.0, 0.0, 0.0, 0.0, mulai + ulang * 0.45, ulang)
		_papan("s_asap", TETES_EKOR, a, Vector3.ZERO, t, 0.020, 0.016, Color(2.6, 3.0, 3.1, 0.8), TETAP, G, 0.0, 0.30, -1.0, mulai, ulang)
		_papan("s_asap", CIPRATAN, b + Vector3(0, 0.035, 0), Vector3.ZERO, 0.26, 0.07, 0.11, Color(1.5, 1.7, 1.75, 0.8), TETAP, 0.0, 0.0, 0.0, 0.0, mulai + t, ulang)
		_bekas(B_DARAH + rg.randi() % 4, b, bawah.normal, rg.randf_range(0.5, 0.8), 1.0e5, Color(0.10, 0.09, 0.09, 0.55), 1.0, 0.0, 0.0, false, 2.0e5, "s_bekas")
		_bekas(0, b, Vector3.UP, 0.34, 0.9, Color(1.2, 1.35, 1.4), 1.0, 0.0, mulai + t, true, ulang, "s_bekas")


func _pasang_uap(kotak: AABB, rg: RandomNumberGenerator, maks: int) -> void:
	if not _titik_uap.has(ruang):
		_titik_uap[ruang] = _cari_pipa(kotak, rg, maks)
	for x: Array in _titik_uap[ruang]:
		var ulang := 0.96
		var v: Vector3 = x[1]
		for i in 7:
			_papan("s_asap", UAP, x[0], (v + Vector3(rg.randf_range(-0.09, 0.09), 0.0, rg.randf_range(-0.09, 0.09))) * 2.6, ulang * 0.96, 0.07, 0.60, Color(0.84, 0.89, 0.92, 0.46), PUDAR, -0.6, 3.2, 0.0, -1.0, ulang * i / 7.0, ulang)


## Titik bocor nyata: sisi bawah atau samping sebuah pipa di dalam ruang, dengan arah semburan yang bebas dari dinding.
func _cari_pipa(kotak: AABB, rg: RandomNumberGenerator, maks: int) -> Array:
	var hasil: Array = []
	if peta == null:
		return hasil
	var calon: Array = []
	for pola in ["*pipa_besi*", "*SaluranUap*"]:
		for mi: MeshInstance3D in peta.find_children(pola, "MeshInstance3D", true, false):
			if mi.mesh != null and mi.is_visible_in_tree() and (mi.global_transform * mi.get_aabb()).intersects(kotak):
				calon.append(mi)
	if calon.is_empty():
		return hasil
	var dalam := kotak.grow(-0.05)
	for i in mini(calon.size(), 2):
		var mi: MeshInstance3D = calon[rg.randi() % calon.size()]
		var ar := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
		if v.is_empty() or n.size() != v.size():
			continue
		for coba in 60:
			if hasil.size() >= maks:
				return hasil
			var j := rg.randi() % v.size()
			var p := mi.global_transform * v[j]
			var a := (mi.global_transform.basis * n[j]).normalized()
			if not dalam.has_point(p) or a.y > 0.25 or p.y < kotak.position.y + 1.7:
				continue
			if hasil.any(func(x: Array) -> bool: return (x[0] as Vector3).distance_to(p) < 3.0) or not _sinar(p + a * 0.06, p + a * 1.1).is_empty():
				continue
			var q := p + a * 0.12                           # harus terlihat dari bawah: pipa di balik plafon tidak dipakai
			if not _sinar(Vector3(q.x, kotak.position.y + 1.5, q.z), q).is_empty():
				continue
			hasil.append([p + a * 0.02, a])
	return hasil


func _pasang_jendela(kotak: AABB, rg: RandomNumberGenerator) -> void:
	if peta == null:
		return
	var luas := kotak.grow(0.7)
	var ke := 0
	for kc: MeshInstance3D in peta.find_children("Vidro", "MeshInstance3D", true, false):
		var b := kc.global_transform * kc.get_aabb()
		if ke >= 2 or not luas.intersects(b):
			continue
		var n := Vector3.RIGHT if b.size.x < b.size.z else Vector3.BACK
		var c := b.get_center()
		if _ada_ruang(c + n * 0.9):
			n = -n
		if _ada_ruang(c + n * 0.9):                             # jendela antar ruang, bukan ke laut
			continue
		ke += 1
		var sp := Vector3.UP.cross(n)
		var lebar: float = maxf(b.size.x, b.size.z)
		for i in 18 if not hemat else 10:
			var s := rg.randf_range(0.010, 0.038)
			var naik := 0.30 + s * 8.0
			var u := (b.size.y + 0.9) / naik
			var asal := c + n * rg.randf_range(0.25, 1.3) + sp * (rg.randf_range(-0.5, 0.5) * lebar) - Vector3(0, b.size.y * 0.5 + 0.35, 0)
			if i % 3:                                           # sebagian naik berombongan dari satu celah
				asal = c + n * 0.45 + sp * (lebar * 0.28 + rg.randf_range(-0.07, 0.07)) - Vector3(0, b.size.y * 0.5 + 0.35, 0)
			_papan("s_luar", [GELEMBUNG[0] + (1 if i % 6 == 0 else 0), 1], asal, Vector3(rg.randf_range(-0.05, 0.05), naik, rg.randf_range(-0.05, 0.05)), u, s, s * 1.25, Color(1.7, 2.1, 2.2, 0.7), TETAP, 0.0, 0.0, 0.0, -1.0, rg.randf() * u, u + rg.randf() * 1.5)


func _pasang_air(kotak: AABB, rg: RandomNumberGenerator) -> void:
	if peta == null:
		return
	for a: MeshInstance3D in peta.find_children("K3_AIR*", "MeshInstance3D", true, false):
		var b := a.global_transform * a.get_aabb()
		if not a.is_visible_in_tree() or not kotak.grow(1.0).intersects(b):
			continue
		for i in 6:
			var p := Vector3(rg.randf_range(b.position.x + 0.4, b.end.x - 0.4), b.end.y + 0.004, rg.randf_range(b.position.z + 0.4, b.end.z - 0.4))
			var ulang := rg.randf_range(3.0, 6.5)
			var mulai := rg.randf() * ulang
			_bekas(0, p, Vector3.UP, rg.randf_range(0.7, 1.3), 2.0, Color(1.1, 1.3, 1.35), 1.0, 0.0, mulai, true, ulang, "s_bekas")
			_papan("s_asap", GELEMBUNG, p, Vector3.ZERO, 0.8, 0.02, 0.05, Color(1.6, 1.9, 2.0, 0.7), TETAP, 0.0, 0.0, 0.0, 0.0, mulai - 0.8 + ulang, ulang)


# ================================================================== pemeriksaan
## Hapus semua efek sesaat (muat simpanan, pindah lantai).
func bersihkan() -> void:
	bos_batal()
	_kilat_t = 0.0
	_cahaya_t = 0.0
	_cahaya.visible = false
	for p in _pancar:
		p["sisa"] = 0.0
	for n: String in _g:
		if not n.begins_with("s_"):
			_g[n]["habis"] = -1.0
	waktu += 120.0                                             # semua partikel sesaat melewati umurnya


## Ringkasan untuk uji: jumlah simpul dan slot tetap, serta apakah masih ada efek sesaat yang berjalan.
func keadaan() -> Dictionary:
	var hidup: Array = []
	var slot := 0
	for n: String in _g:
		slot += (_g[n]["mm"] as MultiMesh).instance_count
		if not n.begins_with("s_") and waktu < float(_g[n]["habis"]):
			hidup.append(n)
	return {"simpul": get_child_count(), "slot": slot, "hidup": hidup, "cahaya": _cahaya.visible, "kilat": _kilat_t > 0.0,
		"pancar": _pancar.filter(func(p: Dictionary) -> bool: return p["sisa"] > 0.0).size(),
		"tanda": _tanda.filter(func(t: Dictionary) -> bool: return t["lama"] > 0.0).size()}
