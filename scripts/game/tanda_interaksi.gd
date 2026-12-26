extends Node3D
## Tanda di atas benda yang bisa dipakai pemain (V1 dan V2).
## Titik kuning = bisa dipakai, titik abu-abu = belum bisa, lencana dengan huruf tombol = sedang dibidik.
## `sumber` mengembalikan daftar {id, pos, fokus, terkunci, toleransi, sisi}; benda yang sudah selesai tidak ikut dikirim.
## `sisi` (opsional) = arah mendatar tempat pemain berdiri; mencegah tanda tampak dari balik dinding.

const JARAK_MUNCUL := 8.5
const JARAK_HILANG := 10.5
const JARAK_NAMA := 4.0
const BEDA_TINGGI := 2.4
const JEDA_CEK := 0.12
const MAKS := 12
const KUNING := Color(1.0, 0.82, 0.35)
const ABU := Color(0.7, 0.76, 0.8)
const UKURAN := 0.00125      ## ukuran piksel pada jarak 1 m (ukuran di layar tetap)

const NAIK := 62.0          ## geser lencana ke atas (piksel tekstur)

static var _tex_titik: Texture2D
static var _tex_lencana: Texture2D
static var _tex_cincin: Texture2D

var sumber: Callable
var aktif: Callable           ## () -> bool
var tenang: Callable          ## () -> bool, true = tanpa denyut
var teks_tombol: Callable     ## () -> String, "" = tanpa huruf (kontrol sentuh)
var tampil: Dictionary = {}   ## id -> data tanda yang lolos pemeriksaan (dibaca uji)
var _simpul: Dictionary = {}  ## id -> {akar, titik, lencana, huruf, a, f}
var _t := 0.0
var _cek := 0.0


static func _lingkaran(isi: Callable) -> Texture2D:
	var im := Image.create(96, 96, true, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			im.set_pixel(x, y, isi.call(Vector2(x + 0.5 - 48.0, y + 0.5 - 48.0).length()))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


## Titik: inti terang, celah, cincin tipis; tepi gelap supaya terbaca di dinding terang.
static func _warna_titik(r: float) -> Color:
	var terang := maxf(1.0 - smoothstep(15.0, 17.5, r), smoothstep(27.0, 29.0, r) * (1.0 - smoothstep(34.0, 36.0, r)))
	var gelap := 0.55 * (1.0 - smoothstep(37.0, 44.0, r))
	return Color(terang, terang, terang, maxf(terang, gelap))


static func _warna_lencana(r: float) -> Color:
	var cincin := smoothstep(36.0, 38.0, r) * (1.0 - smoothstep(43.0, 45.0, r))
	return Color(cincin, cincin, cincin, maxf(cincin, 0.78 * (1.0 - smoothstep(44.0, 47.0, r))))


func _ready() -> void:
	if _tex_titik == null:
		_tex_titik = _lingkaran(_warna_titik)
		_tex_lencana = _lingkaran(_warna_lencana)
		_tex_cincin = _lingkaran(func(r: float) -> Color: return Color(1, 1, 1, smoothstep(39.0, 41.0, r) * (1.0 - smoothstep(44.0, 46.0, r))))


func _sprite(tex: Texture2D, prioritas: int) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.fixed_size = true
	s.no_depth_test = true
	s.shaded = false
	s.render_priority = prioritas
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return s


func _buat(id: Variant) -> Dictionary:
	var akar := Node3D.new()
	add_child(akar)
	var titik := _sprite(_tex_titik, 20)
	var lencana := _sprite(_tex_lencana, 21)
	var huruf := Label3D.new()
	huruf.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	huruf.fixed_size = true
	huruf.no_depth_test = true
	huruf.shaded = false
	huruf.render_priority = 23
	huruf.outline_render_priority = 22
	huruf.font_size = 62
	huruf.outline_size = 0
	huruf.pixel_size = UKURAN
	var cincin := _sprite(_tex_cincin, 19)
	var nama := Label3D.new()
	nama.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nama.fixed_size = true
	nama.no_depth_test = true
	nama.shaded = false
	nama.render_priority = 23
	nama.outline_render_priority = 22
	nama.font_size = 34
	nama.outline_size = 12
	nama.outline_modulate = Color(0.01, 0.03, 0.04, 0.9)
	nama.pixel_size = UKURAN * 0.8
	nama.offset = Vector2(0, -52)
	for n: Node3D in [cincin, titik, lencana, huruf, nama]:
		akar.add_child(n)
	var d := {"akar": akar, "titik": titik, "lencana": lencana, "huruf": huruf, "cincin": cincin, "nama": nama, "a": 0.0, "f": 0.0, "n": 0.0}
	_simpul[id] = d
	return d


func _process(dt: float) -> void:
	_t += dt
	_cek -= dt
	if _cek <= 0.0:
		_cek = JEDA_CEK
		_periksa()
	if _simpul.is_empty():
		return
	var denyut := 0.0 if tenang.is_valid() and bool(tenang.call()) else sin(_t * 3.2)
	var huruf_t := str(teks_tombol.call()) if teks_tombol.is_valid() else "E"
	for id in _simpul.keys():
		var s: Dictionary = _simpul[id]
		var d: Dictionary = tampil.get(id, {})
		s.a = move_toward(s.a, float(d.get("alfa", 0.0)), dt * 5.0)
		s.f = move_toward(s.f, 1.0 if bool(d.get("fokus", false)) else 0.0, dt * 8.0)
		if s.a <= 0.0 and d.is_empty():
			(s.akar as Node3D).queue_free()
			_simpul.erase(id)
			continue
		if not d.is_empty():
			(s.akar as Node3D).global_position = d.pos
			s.warna = ABU if bool(d.get("terkunci", false)) else KUNING
		var w: Color = s.warna
		s.titik.modulate = Color(w, s.a * (1.0 - s.f) * (0.88 + 0.12 * denyut))
		s.titik.pixel_size = UKURAN * 0.8 * (1.0 + 0.1 * denyut)
		s.titik.visible = s.f < 1.0
		# cincin yang melebar: menarik mata ke benda; tujuan aktif lebih besar dan lebih terang
		var tujuan := bool(d.get("tujuan", false))
		var g := fposmod(_t * 0.75, 1.0) if denyut != 0.0 or not (tenang.is_valid() and bool(tenang.call())) else 0.35
		s.cincin.pixel_size = UKURAN * (0.75 + (1.35 if tujuan else 0.7) * g)
		s.cincin.modulate = Color(w, s.a * (1.0 - s.f) * (1.0 - g) * (1.0 if tujuan else 0.6))
		s.cincin.visible = s.f < 1.0
		s.n = move_toward(s.n, 1.0 if bool(d.get("dekat", false)) and not bool(d.get("fokus", false)) else 0.0, dt * 6.0)
		s.nama.visible = s.n > 0.0 and s.a > 0.0
		if s.nama.visible:
			if str(d.get("nama", "")) != "":
				s.nama.text = d.nama
			s.nama.modulate = Color(0.96, 0.97, 0.93, s.a * s.n)
			s.nama.outline_modulate.a = 0.9 * s.a * s.n
		s.lencana.modulate = Color(w, s.a * s.f)
		var besar := lerpf(0.7, 1.15, s.f)
		s.lencana.pixel_size = UKURAN * besar
		s.lencana.offset = Vector2(0, NAIK * s.f)            # lencana berada di atas benda, tidak menutupinya
		s.huruf.offset = Vector2(0, NAIK * s.f * besar)
		s.lencana.visible = s.f > 0.0
		s.huruf.text = huruf_t if huruf_t.length() <= 2 else "•"
		s.huruf.modulate = Color(w, s.a * s.f)
		s.huruf.visible = s.f > 0.0


func _periksa() -> void:
	tampil = {}
	var cam := get_viewport().get_camera_3d()
	if cam == null or not sumber.is_valid() or (aktif.is_valid() and not bool(aktif.call())):
		return
	var mata := cam.global_position
	var calon: Array = []
	for d: Dictionary in sumber.call():
		var p: Vector3 = d.pos
		var jarak := mata.distance_to(p)
		if bool(d.get("fokus", false)):
			d.alfa = 1.0
			calon.append([-1.0, d])
			continue
		if jarak > JARAK_HILANG or absf(p.y - mata.y) > BEDA_TINGGI or cam.is_position_behind(p):
			continue
		var sisi: Vector3 = d.get("sisi", Vector3.ZERO)
		if sisi.length() > 0.3 and Vector2(mata.x - p.x, mata.z - p.z).dot(Vector2(sisi.x, sisi.z).normalized()) < -0.1:
			continue
		d.alfa = clampf(inverse_lerp(JARAK_HILANG, JARAK_MUNCUL, jarak), 0.0, 1.0) * 0.9
		d.dekat = jarak < JARAK_NAMA and str(d.get("nama", "")) != ""
		calon.append([jarak - (20.0 if bool(d.get("tujuan", false)) else 0.0), d])
	calon.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var ruang := get_world_3d().direct_space_state
	for c: Array in calon:
		if tampil.size() >= MAKS:
			break
		var d: Dictionary = c[1]
		if not bool(d.get("fokus", false)):
			var q := PhysicsRayQueryParameters3D.create(mata, d.pos, 1)
			q.exclude = d.get("abaikan", [])
			var h := ruang.intersect_ray(q)
			if not h.is_empty() and (h.position as Vector3).distance_to(d.pos) > float(d.get("toleransi", 0.6)):
				continue
		tampil[d.id] = d
		if not _simpul.has(d.id):
			_buat(d.id)
