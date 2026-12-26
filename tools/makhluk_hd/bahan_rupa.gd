# Bahan makhluk berangka: <nama>_bahan.tres (kulit) dan <nama>_menyala_bahan.tres (mata / lampu / inti).
# godot --headless --path . --script res://tools/makhluk_hd/bahan_rupa.gd -- <nama,nama>
extends SceneTree

const TEX := "res://assets/nadir/textures/makhluk/"
const MODEL := "res://assets/nadir/models/makhluk/"
## iris, pendar, bentuk pupil. Mata hewan laut: pupil lebar, iris berlapis, tepi gelap; lampu dan inti memakai tekstur kulit
const MATA := {"awak_a": [Color(0.34, 0.44, 0.40), 0.18, "keruh"], "awak_b": [Color(0.42, 0.16, 0.06), 0.35, "majemuk"], "awak_c": [Color(0.62, 0.44, 0.16), 0.30, "w"],
	"selam_berat": [Color(0.70, 0.34, 0.08), 0.75, "majemuk"], "pemburu": [Color(0.42, 0.74, 0.86), 0.55, "bulat"], "perayap": [Color(0.80, 0.72, 0.34), 0.40, "bulat"], "penyelam": [Color(0.56, 0.60, 0.42), 0.35, "celah"],
	"penghantam": [Color(0.42, 0.72, 0.46), 0.60, "pita"], "anakan": [Color(0.30, 0.12, 0.05), 0.30, "majemuk"], "induk": [Color(0.95, 0.60, 0.22), 1.3, "w"]}
const NYALA := {"induk": 2.2}


static func _pupil(p: Vector2, bentuk: String) -> float:
	match bentuk:
		"celah":
			return Vector2(p.x * 3.6, p.y * 1.05).length() - 0.46
		"pita":
			return maxf(absf(p.y) - 0.085, absf(p.x) - 0.62)
		"w":                                    # huruf W lebar seperti sotong
			var x := absf(p.x)
			var y := 0.20 - 0.62 * x if x < 0.36 else -0.023 + 0.95 * (x - 0.36)
			return maxf(absf(p.y + y * 0.85 - 0.02) - 0.105, x - 0.66)
		"majemuk":
			return 9.0
		"keruh":
			return p.length() - 0.30
	return p.length() - 0.40


static func mata(nama: String) -> StandardMaterial3D:
	var w: Color = MATA[nama][0]
	var bentuk: String = MATA[nama][2]
	var im := Image.create(128, 128, false, Image.FORMAT_RGB8)
	var dr := FastNoiseLite.new()
	dr.seed = nama.hash()
	dr.frequency = 0.9
	for y in 128:
		for x in 128:
			var p := Vector2(x - 63.5, y - 63.5) / 64.0
			var r := p.length()
			var serat := dr.get_noise_2d(p.angle() * 9.0, r * 2.0)          # serat iris
			var c := w.darkened(clampf(0.25 + serat * 0.9 + r * 0.35, 0.0, 0.85))
			if bentuk == "majemuk":              # mata majemuk krustasea: hitam berbutir, kilau di tepi
				var q := Vector2(fposmod(p.x * 11.0 + floorf(p.y * 11.0) * 0.5, 1.0) - 0.5, fposmod(p.y * 11.0, 1.0) - 0.5)
				c = Color(0.015, 0.012, 0.014).lerp(w, smoothstep(0.15, 0.85, r) * (1.0 - smoothstep(0.25, 0.5, q.length())) * 0.75)
			var d := _pupil(p, bentuk)
			c = c.lerp(w.lightened(0.15), 0.55 * (1.0 - smoothstep(0.0, 0.10, absf(d - 0.05))))
			c = c.lerp(Color(0.006, 0.008, 0.012) if bentuk != "keruh" else w * 0.18, 1.0 - smoothstep(-0.03, 0.03, d))
			c = c.lerp(Color(0.02, 0.016, 0.018), smoothstep(0.66, 0.86, r))
			im.set_pixel(x, y, c)
	im.generate_mipmaps()
	var t := ImageTexture.create_from_image(im)
	var b := StandardMaterial3D.new()
	b.albedo_texture = t
	b.texture_repeat = false
	b.roughness = 0.06
	b.metallic_specular = 0.8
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
