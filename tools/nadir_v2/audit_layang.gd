extends SceneTree
## Benda melayang di SELURUH peta kampanye V3 seperti yang dimainkan: peta kanonik (dek A, B, C, tangga, H, R, M) ditambah semua benda
## yang dipasang saat main (pintu, stasiun, barang, loker, mekanisme). Segitiga dunia tiap mesh ditulis ke berkas lalu diperiksa audit_layang.py.
##   godot --headless --path . --script res://tools/nadir_v2/audit_layang.gd -- [hanya_dump]
## env NV2_LAYANG_PETA = peta lain (mis. build NV2_NOOPT=1 supaya laporan memakai nama asli), NV2_LAYANG_KELUAR = awalan berkas dump.
const Rm = preload("res://tools/nadir_v2/rooms.gd")
var m: Node
var d: Node
var k: Object
var _d := PackedVector3Array()
var _m: Array = []


func _initialize() -> void:
	_run.call_deferred()


func tik(n: int) -> void:
	for i in n:
		await physics_frame


## kampanye baru di atas peta ini, tanpa musuh, semua titik barang terisi
func siapkan(peta: String) -> void:
	await mulai_di(peta)
	for n: String in d.penanda:
		if n.begins_with("S_"):
			k.musuh_mati(n)
	k.s["kap"] = 99
	for f in ["kolam_surut", "tekanan"]:
		k._set_fakta(f)
	d.segarkan()
	await tik(5)


func _run() -> void:
	var peta := OS.get_environment("NV2_LAYANG_PETA")
	var ke_berkas := OS.get_environment("NV2_LAYANG_KELUAR")
	if ke_berkas == "":
		ke_berkas = OS.get_environment("NV2_SAVE_DIR") + "/layang"
	await siapkan(peta)
	_telusur(m.peta, "", "", "", "peta")
	for c in m.get_children():
		if c != m.peta and c != m.pemain and not (c is CanvasLayer):
			_telusur(c, String(c.name), "", "", "main")
	var ruang := {}
	for id: String in ["a", "b", "c", "poros", "h", "r", "m"]:
		load("res://tools/nadir_v2/deck_%s.gd" % id).define()
	for id: String in Rm.ROOMS:
		var R: Dictionary = Rm.ROOMS[id]
		ruang[id] = [R.x0, R.y, R.z0, R.x1, R.y + R.h, R.z1]
	ruang["KBN"] = [18.05, -40.0, 26.4, 21.15, -37.9, 28.8]    # kabin NADIR-2 (deck_c.gd CABIN), di luar daftar ruang
	var bukaan: Array = []
	for L: Dictionary in Rm.LINKS:
		if L.kind != "window" and L.b != "":
			bukaan.append([L.a + "-" + L.b, L.plane, L.c, L.gx if L.plane == "x" else L.gz, L.y0, L.w, L.h])
	var penanda: Array = []
	for n: String in d.penanda:
		var p: Marker3D = d.penanda[n]
		var st: Vector3 = d._v3(p, "stand", p.global_position)
		penanda.append([n, str(p.get_meta("pasang", "")), p.global_position.x, p.global_position.y, p.global_position.z, st.x, st.y, st.z])
	var f := FileAccess.open(ke_berkas + ".bin", FileAccess.WRITE)
	f.store_buffer(_d.to_byte_array())
	f.close()
	f = FileAccess.open(ke_berkas + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"benda": _m, "ruang": ruang, "bukaan": bukaan, "penanda": penanda, "lolos": _lolos(ruang)}))
	f.close()
	print("mesh %d, titik %d, ruang %d" % [_m.size(), _d.size(), ruang.size()])
	if "hanya_dump" in OS.get_cmdline_user_args():
		quit()
		return
	var out: Array = []
	var kode := OS.execute("python", [ProjectSettings.globalize_path("res://tools/nadir_v2/audit_layang.py"), ke_berkas], out, true)
	print("".join(out))
	for x in [".bin", ".json"]:
		DirAccess.remove_absolute(ke_berkas + x)
	quit(kode)


## sinar dari tiga titik setinggi mata tiap ruang ke segala arah; yang tidak mengenai apa pun berarti melihat ke luar bangunan
const ARAH := 6000
func _lolos(ruang: Dictionary) -> Array:
	var buang := OS.get_environment("NV2_LAYANG_BUANG")       # uji pemeriksa ini: satu mesh dianggap tidak ada
	var f := PackedVector3Array()
	for b: Array in _m:
		if buang != "" and String(b[0]).ends_with(buang):
			continue
		if not String(b[0]).contains("/Eksterior") and not String(b[1]) in ["stain", "decal", "streak", "dirt", "crack", "peel"]:
			f.append_array(_d.slice(b[5], b[6]))
	var tm := TriangleMesh.new()
	if not tm.create_from_faces(f):
		push_error("TriangleMesh gagal")
		return [["?", 0, [0, 0, 0], []]]
	var keluar: Array = []
	for id: String in ruang:
		var r: Array = ruang[id]
		var x: bool = r[3] - r[0] >= r[5] - r[2]
		for t: float in [0.2, 0.5, 0.8]:
			var o := Vector3(lerpf(r[0], r[3], t if x else 0.5), r[1] + 1.62, lerpf(r[2], r[5], 0.5 if x else t))
			var ar: Array = []
			for i in ARAH:
				var ph := acos(1.0 - 2.0 * (i + 0.5) / ARAH)
				var th := PI * (1.0 + sqrt(5.0)) * (i + 0.5)
				var v := Vector3(cos(th) * sin(ph), cos(ph), sin(th) * sin(ph))
				if tm.intersect_ray(o, v).is_empty():
					ar.append([v.x, v.y, v.z])
			if not ar.is_empty():
				keluar.append([id, ar.size(), [o.x, o.y, o.z], ar.slice(0, 200)])
	return keluar


func mulai_di(peta: String) -> void:
	m = (load("res://scenes/nv2/main_v2.tscn") as PackedScene).instantiate()
	m.tanpa_menu = true
	m.tunda_pulih = 0.0
	if peta != "":
		m.peta_instans = (load(peta) as PackedScene).instantiate()
	root.add_child(m)
	current_scene = m
	m.mulai_baru(1, true)
	d = m.dunia3
	k = m.sesi.kampanye
	m.sesi.S["insiden"] = true
	m.pemain._semua_input = false
	m.ida.pakai_input_nyata = false
	await tik(5)


## `keadaan` = MECH_x/S_y (rangka MECH di luar S_ = benda tetap): bagian yang hanya tampak pada satu keadaan mekanisme ikut diperiksa walau sedang tersembunyi
func _telusur(n: Node, jalur: String, modul: String, keadaan: String, asal: String) -> void:
	for c in n.get_children():
		if c is Light3D or c is OccluderInstance3D or c is Marker3D or c is CanvasLayer or c.is_in_group("nadir_eksterior"):
			continue
		var j := jalur + "/" + String(c.name)
		var md := modul
		var kd := keadaan
		if c is Node3D and String(c.scene_file_path) != "" and String(c.scene_file_path).contains("modules/"):
			md = String(c.scene_file_path).get_file().get_basename() + "@" + str(_m.size())
		elif asal == "main" and c.has_meta("bagian"):
			md = String(c.name) + "@" + str(_m.size())
		if String(n.name).begins_with("MECH_") and String(c.name).begins_with("S_"):
			kd = String(n.name) + "/" + String(c.name)
		elif c.has_meta("kond"):
			kd = "kond/" + String(c.name)
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null and ((c as MeshInstance3D).visible or kd != ""):
			var mi := c as MeshInstance3D
			var mt := mi.material_override as BaseMaterial3D
			var a := _d.size()
			_d.append_array(mi.global_transform * mi.mesh.get_faces())
			var bahan := "" if mt == null else (mt.resource_name if mt.resource_name != "" else mt.resource_path.get_file().get_basename())
			_m.append([j, bahan, md, kd, asal, a, _d.size(), mt != null and mt.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED])
		if not (c is Node3D) or (c as Node3D).visible or kd != "" or String(c.name).begins_with("MECH_"):
			_telusur(c, j, md, kd, asal)
