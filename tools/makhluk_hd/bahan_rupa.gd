# Bahan makhluk berangka: <nama>_bahan.tres (kulit) dan <nama>_menyala_bahan.tres (mata / lampu / inti).
# godot --headless --path . --script res://tools/makhluk_hd/bahan_rupa.gd -- <nama,nama>
extends SceneTree

const TEX := "res://assets/nadir/textures/makhluk/"
const MODEL := "res://assets/nadir/models/makhluk/"
## warna iris dan kekuatan pendar; lampu dan inti memakai tekstur kulit
const MATA := {"awak_a": [Color(0.62, 0.72, 0.68), 0.16], "awak_b": [Color(0.66, 0.70, 0.60), 0.14], "awak_c": [Color(0.58, 0.68, 0.74), 0.16],
	"perayap": [Color(0.72, 0.80, 0.50), 0.4], "penyelam": [Color(0.86, 0.42, 0.08), 0.55], "penghantam": [Color(1.0, 0.36, 0.08), 1.9], "anakan": [Color(1.0, 0.55, 0.2), 0.6]}
const NYALA := {"selam_berat": 0.8, "induk": 2.2}


static func mata(nama: String) -> StandardMaterial3D:
	var w: Color = MATA[nama][0]
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.13, 0.17, 0.34, 0.46, 0.62, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0), Color(0.01, 0.01, 0.01), w * 0.9, w, w.darkened(0.55), Color(0.10, 0.07, 0.05), Color(0.03, 0.02, 0.02)])
	if nama.begins_with("awak") or nama == "perayap":      # mata mayat: keruh, tanpa pupil tegas
		g.offsets = PackedFloat32Array([0.0, 0.16, 0.30, 0.37, 0.44, 0.66, 1.0])
		g.colors = PackedColorArray([w * 0.55, w * 0.62, w * 0.72, w * 0.22, Color(0.50, 0.46, 0.38), Color(0.34, 0.15, 0.11), Color(0.05, 0.02, 0.02)])
		for i in 4:
			g.set_color(i, Color(g.get_color(i), 1.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var b := StandardMaterial3D.new()
	b.albedo_texture = t
	b.texture_repeat = false
	b.roughness = 0.12
	b.metallic_specular = 0.7
	b.emission_enabled = true
	b.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	b.emission = Color.WHITE
	b.emission_texture = t
	b.emission_energy_multiplier = MATA[nama][1]
	return b


func _initialize() -> void:
	for nama in OS.get_cmdline_user_args()[0].split(","):
		var b := StandardMaterial3D.new()
		b.albedo_texture = load(TEX + nama + "_a.jpg")
		b.metallic = 1.0
		b.metallic_texture = load(TEX + nama + "_o.jpg")
		b.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		b.roughness_texture = b.metallic_texture
		b.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		b.normal_enabled = true
		b.normal_texture = load(TEX + nama + "_n.jpg")
		if ResourceLoader.exists(TEX + nama + "_e.jpg"):
			b.emission_enabled = true
			b.emission_texture = load(TEX + nama + "_e.jpg")
			b.emission_energy_multiplier = 1.4
		print("BAHAN ", nama, " ", error_string(ResourceSaver.save(b, MODEL + nama + "_bahan.tres")))
		var c: StandardMaterial3D = null
		if NYALA.has(nama):
			c = b.duplicate()
			c.emission_energy_multiplier = NYALA[nama]
		elif MATA.has(nama):
			c = mata(nama)
		if c:
			print("BAHAN ", nama, "_menyala ", error_string(ResourceSaver.save(c, MODEL + nama + "_menyala_bahan.tres")))
	quit()
