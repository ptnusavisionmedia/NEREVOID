class_name K3Jejak
extends MultiMeshInstance3D
## Panah cahaya di lantai dari pemain menuju tujuan aktif, mengikuti jaring jalan. Menyala sebentar saat pemain meminta petunjuk ketiga. Satu MultiMesh, tanpa lampu.
## Bila jalan terputus pintu terkunci, panah berhenti di pintu itu.

const JARAK := 1.15
const MAKS := 16
const MULAI := 1.3

var dunia: Node
var hub: Node
var _tik := 0.0
var _jam := 0.0


func siapkan(dunia_: Node, hub_: Node) -> void:
	name = "K3Jejak"
	dunia = dunia_
	hub = hub_
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:                         # dua lengan panah, ujungnya ke -Z
		var a := Vector3(0, 0, -0.16)
		var b := Vector3(s * 0.17, 0, 0.04)
		var c := Vector3(s * 0.17, 0, 0.12)
		var d := Vector3(0, 0, -0.08)
		for v: Vector3 in ([a, b, c, a, c, d] if s > 0.0 else [a, c, b, a, d, c]):
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	st.set_material(m)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = st.commit()
	multimesh.instance_count = MAKS
	multimesh.visible_instance_count = 0


func _process(dt: float) -> void:
	_jam += dt
	_tik -= dt
	if _tik <= 0.0:
		_tik = 0.35
		_susun()
	for i in multimesh.visible_instance_count:           # denyut berjalan ke arah tujuan
		var t: float = fposmod(_jam * 1.1 - float(i) / 7.0, 1.0)
		var kuat: float = (0.22 + 0.5 * pow(1.0 - t, 3.0)) * (1.0 - float(i) / MAKS)
		multimesh.set_instance_color(i, Color(1.0, 0.72, 0.28, kuat))


## Jalan dari kaki pemain ke tujuan aktif (kosong bila tidak ada).
func jalur() -> PackedVector3Array:
	var tuju: Vector3 = hub.sasaran_mentah(dunia.sesi.tujuan_id)
	if tuju == Vector3.INF:
		return PackedVector3Array()
	return NavigationServer3D.map_get_path(get_world_3d().navigation_map, dunia.kaki_pemain(), tuju, true)


func _susun() -> void:
	multimesh.visible_instance_count = 0
	if not dunia.hud.jalan_aktif() or not dunia.pemain.alive or dunia.hud.is_modal():
		return
	var kaki: Vector3 = dunia.kaki_pemain()
	var j: PackedVector3Array = jalur()
	var n := 0
	var tempuh := 0.0
	var berikut := MULAI
	for i in range(1, j.size()):
		var a: Vector3 = j[i - 1]
		var b: Vector3 = j[i]
		var l: float = a.distance_to(b)
		if l < 0.01:
			continue
		var arah: Vector3 = (b - a) / l
		while berikut <= tempuh + l and n < MAKS:
			var p: Vector3 = a + arah * (berikut - tempuh)
			var atas := Vector3.UP if absf(arah.y) < 0.98 else Vector3.BACK
			multimesh.set_instance_transform(n, Transform3D(Basis.looking_at(arah, atas), p + Vector3(0, 0.05, 0)))
			n += 1
			berikut += JARAK
		tempuh += l
	multimesh.visible_instance_count = n
	if n > 0:
		custom_aabb = AABB(kaki - Vector3.ONE * 24.0, Vector3.ONE * 48.0)
