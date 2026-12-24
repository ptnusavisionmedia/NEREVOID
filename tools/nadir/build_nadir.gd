extends SceneTree
## Generator map Stasiun Nadir.
## Jalankan dari akar proyek:
##   godot --headless --path . --script res://tools/nadir/build_nadir.gd
## (tekstur: python tools/nadir/gen_textures.py, lalu godot --headless --import)
## Aman dijalankan ulang: semua modul, material, dan scene ditulis ulang dari nol.

const Kit = preload("res://tools/nadir/kit.gd")
const Rm = preload("res://tools/nadir/rooms.gd")
const Props = preload("res://tools/nadir/props.gd")
const Batch = preload("res://tools/nadir/batch.gd")
const Weather = preload("res://tools/nadir/weather.gd")
const LampFix = preload("res://tools/nadir/lampfix.gd")
const OPTIMIZE := true
const OUT := "res://scenes/levels/nadir/"
const DECKS := ["a", "b", "c", "poros"]


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	Kit.reset()
	Kit.Papan.reset()
	Rm.reset()
	print("[nadir] modul prop...")
	Props.build_all()

	var roots := {}
	var scripts := {}
	for d in DECKS:
		var p := "res://tools/nadir/deck_%s.gd" % d
		if ResourceLoader.exists(p):
			scripts[d] = load(p)
			var r := Node3D.new()
			r.name = {"a": "DekA", "b": "DekB", "c": "DekC", "poros": "PorosTangga"}[d]
			roots[d] = r
	for d in scripts:
		scripts[d].define()
	print("[nadir] %d ruangan, %d bukaan" % [Rm.ROOMS.size(), Rm.LINKS.size()])
	for id in Rm.ROOMS:
		var d: String = _deck_of(id)
		if roots.has(d):
			Rm.build(id, roots[d], roots[d])
	Rm.build_links()
	for d in scripts:
		scripts[d].dress()
	var lf: Dictionary = LampFix.fix(roots)
	print("[nadir] lampu %d | menempel %d | dirapatkan %d | tanpa permukaan %d" % [lf.lamps, lf.ok, lf.snapped, lf.lost.size()])
	for ln in LampFix.report:
		print("   ", ln)
	for ln in lf.lost:
		print("   MELAYANG: ", ln)
	Weather.apply()
	Rm.build_occluders()
	if OPTIMIZE:
		for d in roots:
			var os: Dictionary = Batch.optimize(roots[d])
			print("[nadir] optimasi %s: instance diratakan %d | mesh %d -> %d chunk | lampu %d | maks lampu/chunk %d | chunk >8 lampu: %d" % [d, os.flattened, os.meshes_before, os.chunks, os.lights, os.max_lights, os.over_limit])
	for d in roots:
		var path: String = OUT + {"a": "dek_a", "b": "dek_b", "c": "dek_c", "poros": "poros_tangga"}[d] + (".scn" if OPTIMIZE else ".tscn")
		var err := Kit.save_scene(roots[d], path)
		print("[nadir] simpan ", path, " err=", err, " node=", _count(roots[d]))
	_station(roots.keys())
	for d in roots:
		(roots[d] as Node).free()
	Kit.Papan.selesai(Kit)
	print("[nadir] selesai dalam %d ms" % (Time.get_ticks_msec() - t0))
	quit()


func _deck_of(id: String) -> String:
	if id == "AB" or id == "BC":
		return "poros"
	return id.substr(0, 1).to_lower()


func _count(n: Node) -> int:
	var c := 1
	for ch in n.get_children():
		c += _count(ch)
	return c


func _station(decks: Array) -> void:
	var root := Node3D.new()
	root.name = "StasiunNadir"
	Kit.OWN = root
	Kit.COL = null
	root.set_script(load("res://scripts/nadir/nadir_station.gd"))
	root.set_meta("_edit_lock_", false)
	# lingkungan: satu WorldEnvironment
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.004, 0.014, 0.022)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.20, 0.27, 0.34)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_strength = 1.0
	env.glow_bloom = 0.08
	env.fog_enabled = true
	env.fog_light_color = Color(0.015, 0.05, 0.07)
	env.fog_density = 0.012
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.95
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	root.add_child(we, true)
	we.owner = root
	# laut dan eksterior
	if ResourceLoader.exists("res://tools/nadir/exterior.gd"):
		load("res://tools/nadir/exterior.gd").build(root)
	for d in decks:
		var p: String = OUT + {"a": "dek_a", "b": "dek_b", "c": "dek_c", "poros": "poros_tangga"}[d] + (".scn" if OPTIMIZE else ".tscn")
		Kit.inst(root, p)
	var mk := Kit.node3d(root, "Marcadores")
	for m in Rm.MARKERS:
		Kit.marker(mk, m[0], m[1], m[2])
	var err := Kit.save_scene(root, OUT + "stasiun_nadir.tscn")
	print("[nadir] simpan stasiun_nadir.tscn err=", err)
	root.free()
