extends Node
## Autoload "Sfx": pustaka suara NEREVOID + pemutar 2D/3D + latar.
## Berkas: res://assets/nadir/suara/<nama>.ogg atau <nama>_<n>.ogg (varian dipilih acak, tidak dua kali berturut-turut).
## Nama tanpa berkas jatuh ke sintesis 22 kHz di bawah. Berkas dibangun oleh tools/suara/buat_suara.py.

const RATE := 22050
const DIR := "res://assets/nadir/suara/"
const KOLAM := 24
const KOLAM_UI := 10
## berkas yang berulang; sisanya sekali bunyi
const BERULANG := ["lari_napas", "detak_jantung", "lift_jalan", "turbin", "uap", "air_kuras", "alarm", "mesin_kapal",
	"dengung", "motor", "pompa", "drone", "naik", "tempur", "bos", "akhir"]
## bunyi bernada: tinggi nadanya tidak diacak
const NADA_TETAP := ["tujuan_baru", "bab_baru", "simpan", "bunuh", "ketukan", "lift_tiba", "bip"]

var _berkas: Dictionary = {}              # nama -> PackedStringArray jalur
var _cache: Dictionary = {}               # nama -> Array[AudioStream]
var _akhir: Dictionary = {}               # nama -> indeks varian terakhir
var _sekali: Dictionary = {}              # aliran berulang -> salinan sekali bunyi
var _ui_pool: Array[AudioStreamPlayer] = []
var _ui_urut := PackedInt64Array()
var _kolam: Array[AudioStreamPlayer3D] = []
var _kolam_urut := PackedInt64Array()
var _tepi: Dictionary = {}                # pemutar -> Tween pudar tepi
var _wadah: Node
var _urut := 0
var _lapis: Dictionary = {}               # nama -> {"p": AudioStreamPlayer, "tw": Tween, "henti": bool}
var _latar := ""
var _tempur := ""
var _hangat: Array = []
var _rng := RandomNumberGenerator.new()
var _undi := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 7
	_undi.randomize()
	_siapkan_bus()
	_baca_daftar()
	for i in KOLAM_UI:
		var p := AudioStreamPlayer.new()
		p.bus = &"Suara"
		add_child(p)
		_ui_pool.append(p)
		_ui_urut.append(0)
	_wadah = Node.new()
	_wadah.name = "Kolam3D"
	_wadah.process_mode = Node.PROCESS_MODE_PAUSABLE      # bunyi dunia ikut berhenti saat jeda
	add_child(_wadah)
	for i in KOLAM:
		_kolam.append(_pemutar3d())
		_kolam_urut.append(0)
	get_tree().scene_changed.connect(_ganti_adegan)
	for n: String in _berkas:
		if not n.begins_with("latar_") and n not in ["tempur", "bos", "akhir"]:
			_hangat.append(n)


## muat satu nama tiap bingkai supaya tembakan pertama tidak tersendat
func _process(_delta: float) -> void:
	if _hangat.is_empty():
		set_process(false)
		return
	_varian(_hangat.pop_back())


## bus dibuat saat jalan: Ruang (gema tipis, bunyi 3D) -> Suara (pembatas puncak) -> Master
func _siapkan_bus() -> void:
	if AudioServer.get_bus_index(&"Suara") < 0:
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, "Suara")
		AudioServer.set_bus_send(i, &"Master")
		var b := AudioEffectHardLimiter.new()
		b.ceiling_db = -0.5
		b.release = 0.12
		AudioServer.add_bus_effect(i, b)
	if AudioServer.get_bus_index(&"Ruang") < 0:
		var j := AudioServer.bus_count
		AudioServer.add_bus(j)
		AudioServer.set_bus_name(j, "Ruang")
		AudioServer.set_bus_send(j, &"Suara")
		var g := AudioEffectReverb.new()
		g.room_size = 0.55
		g.damping = 0.65
		g.spread = 0.8
		g.hipass = 0.12
		g.predelay_msec = 22.0
		g.predelay_feedback = 0.15
		g.dry = 1.0
		g.wet = 0.09
		AudioServer.add_bus_effect(j, g)


func _baca_daftar() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for f in ResourceLoader.list_directory(DIR):
		if f.get_extension() != "ogg":
			continue
		var n := f.get_basename()
		var k := n.rfind("_")
		if k > 0 and n.substr(k + 1).is_valid_int():
			n = n.left(k)
		var a: PackedStringArray = _berkas.get(n, PackedStringArray())
		a.append(DIR + f)
		_berkas[n] = a


func _pemutar3d() -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = &"Ruang"
	p.unit_size = 6.0
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	_wadah.add_child(p)
	return p


func _ganti_adegan() -> void:
	for p in _kolam:
		if is_instance_valid(p):
			p.stop()


# ------------------------------------------------------------------ aliran
## true bila nama punya berkas (bukan sintesis cadangan)
func punya(sound: String) -> bool:
	return _berkas.has(sound)


func daftar_nama() -> Array:
	return _berkas.keys()


func get_stream(sound: String) -> AudioStream:
	var v := _varian(sound)
	if v.size() == 1:
		return v[0]
	var lalu: int = _akhir.get(sound, -1)
	var i := _undi.randi() % v.size() if lalu < 0 else (lalu + 1 + _undi.randi() % (v.size() - 1)) % v.size()
	_akhir[sound] = i
	return v[i]


func _varian(sound: String) -> Array:
	if _cache.has(sound):
		return _cache[sound]
	var v := []
	for j: String in _berkas.get(sound, PackedStringArray()):
		var s := load(j) as AudioStream if ResourceLoader.exists(j) else null
		if s == null:
			continue
		if s is AudioStreamOggVorbis:
			s.loop = sound in BERULANG or sound.begins_with("latar_")
		v.append(s)
	if v.is_empty():
		v.append(_make(sound))
	_cache[sound] = v
	return v


## play_ui/play_at selalu sekali bunyi: aliran berulang akan menahan pemutar kolam selamanya
func _satu_kali(sound: String) -> AudioStream:
	var s := get_stream(sound)
	if _sekali.has(s):
		return _sekali[s]
	if s is AudioStreamOggVorbis and s.loop:
		var o: AudioStreamOggVorbis = s.duplicate()
		o.loop = false
		_sekali[s] = o
		return o
	if s is AudioStreamWAV and s.loop_mode != AudioStreamWAV.LOOP_DISABLED:
		var w: AudioStreamWAV = s.duplicate()
		w.loop_mode = AudioStreamWAV.LOOP_DISABLED
		_sekali[s] = w
		return w
	return s


func _nada(sound: String, lebar: float) -> float:
	return 1.0 if sound in NADA_TETAP or sound.begins_with("ambil") else _undi.randf_range(1.0 - lebar, 1.0 + lebar)


# ------------------------------------------------------------------ pemutar
## bunyi berulang yang masih terdengar tidak ditumpuk (detak jantung, napas dipanggil berkali-kali)
func play_ui(sound: String, vol_db := 0.0) -> void:
	var aliran := _satu_kali(sound)
	var k := 0
	if sound in BERULANG:
		for p in _ui_pool:
			if p.playing and p.stream == aliran:
				return
	for i in _ui_pool.size():
		if not _ui_pool[i].playing:
			k = i
			break
		if _ui_urut[i] < _ui_urut[k]:
			k = i
	_urut += 1
	_ui_urut[k] = _urut
	var p := _ui_pool[k]
	p.stream = aliran
	p.volume_db = vol_db
	p.pitch_scale = _nada(sound, 0.03)
	p.play()
	_haluskan(p, vol_db)


## Pemutar berasal dari kolam: boleh dipindah atau dihentikan pemanggil selama bunyinya, jangan disimpan atau dihapus.
func play_at(sound: String, pos: Vector3, vol_db := 0.0, max_dist := 40.0) -> AudioStreamPlayer3D:
	if not is_inside_tree():
		return null
	var k := -1
	var tua := 0
	for i in _kolam.size():
		if not is_instance_valid(_kolam[i]) or _kolam[i].is_queued_for_deletion():
			_kolam[i] = _pemutar3d()
		if not _kolam[i].playing:
			k = i
			break
		if _kolam_urut[i] < _kolam_urut[tua]:
			tua = i
	if k < 0:
		k = tua
	_urut += 1
	_kolam_urut[k] = _urut
	var p := _kolam[k]
	p.stop()
	p.stream = _satu_kali(sound)
	p.volume_db = vol_db
	p.max_distance = max_dist
	p.pitch_scale = _nada(sound, 0.05)
	p.global_position = pos
	p.play()
	_haluskan(p, vol_db)
	return p


## aliran berulang yang diputar sekali mulai dan berhenti di tengah dengung: pudarkan tepinya
func _haluskan(p: Node, vol_db: float) -> void:
	if _tepi.has(p):
		_tepi[p].kill()
		_tepi.erase(p)
	if not p.stream in _sekali.values():
		return
	var d: float = p.stream.get_length() / p.pitch_scale
	p.volume_db = vol_db - 40.0
	var tw: Tween = p.create_tween()
	tw.tween_property(p, "volume_db", vol_db, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	tw.tween_interval(maxf(d - 1.0, 0.0))
	tw.tween_property(p, "volume_db", vol_db - 50.0, 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_tepi[p] = tw


## pemutar berulang yang ditempel pada node (mesin, pompa, dengung)
func loop_on(parent: Node3D, sound: String, vol_db := 0.0, max_dist := 40.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = get_stream(sound)
	p.volume_db = vol_db
	p.max_distance = max_dist
	p.unit_size = 5.0
	p.bus = &"Ruang"
	parent.add_child(p)
	p.play()
	return p


# ------------------------------------------------------------------ latar & lapisan 2D
## ganti latar stereo dengan silang-pudar; nama boleh "dok" atau "latar_dok"; "" menghentikan
func latar(nama: String, db := -14.0, campur := 2.5) -> void:
	if nama != "" and not _berkas.has(nama) and _berkas.has("latar_" + nama):
		nama = "latar_" + nama
	if _latar != "" and _latar != nama:
		_lapis_henti(_latar, campur)
	_latar = nama
	if nama in ["bos", "akhir"]:
		latar_tempur(false)
	if nama != "":
		_lapis_main(nama, db, campur)


## lapisan tempur di atas latar; diam selama latar sudah berupa musik bos/akhir (ketukannya bertabrakan)
func latar_tempur(nyala: bool, nama := "tempur", db := -10.0) -> void:
	nyala = nyala and _latar not in ["bos", "akhir"]
	if _tempur != "" and (not nyala or _tempur != nama):
		_lapis_henti(_tempur, 4.0)
		_tempur = ""
	if nyala and _tempur != nama:
		_tempur = nama
		_lapis_main(nama, db, 1.0)


func hentikan_latar(campur := 2.5) -> void:
	for n: String in [_latar, _tempur]:
		if n != "":
			_lapis_henti(n, campur)
	_latar = ""
	_tempur = ""


## bunyi berulang tanpa posisi (lari_napas, detak_jantung); aman dipanggil tiap bingkai
func ulang(nama: String, nyala: bool, db := -8.0, campur := 0.6) -> void:
	var hidup: bool = _lapis.has(nama) and not _lapis[nama]["henti"]
	if nyala and (not hidup or not is_equal_approx(_lapis[nama]["db"], db)):
		_lapis_main(nama, db, campur)
	elif not nyala and hidup:
		_lapis_henti(nama, campur)


func _lapis_main(nama: String, db: float, campur: float) -> void:
	if not _lapis.has(nama):
		var baru := AudioStreamPlayer.new()
		baru.stream = get_stream(nama)
		baru.bus = &"Suara"
		baru.volume_linear = 0.0
		add_child(baru)
		baru.play()
		_lapis[nama] = {"p": baru, "tw": null, "henti": false, "db": db}
	var l: Dictionary = _lapis[nama]
	l["henti"] = false
	l["db"] = db
	_pudar(l, db_to_linear(db), campur, Tween.EASE_OUT)


func _lapis_henti(nama: String, campur: float) -> void:
	if not _lapis.has(nama):
		return
	var l: Dictionary = _lapis[nama]
	l["henti"] = true
	var tw := _pudar(l, 0.0, campur, Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		l["p"].queue_free()
		_lapis.erase(nama))


## naik = sinus, turun = kosinus: jumlah dayanya tetap selama silang-pudar
func _pudar(l: Dictionary, ke: float, campur: float, arah: Tween.EaseType) -> Tween:
	if l["tw"] != null:
		l["tw"].kill()
	var tw := create_tween()
	tw.tween_property(l["p"], "volume_linear", ke, maxf(campur, 0.02)).set_trans(Tween.TRANS_SINE).set_ease(arah)
	l["tw"] = tw
	return tw


# ------------------------------------------------------------------ sintesis
func _wav(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


func _buf(sec: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(int(sec * RATE))
	return a


## derau yang disaring low-pass satu kutub; cutoff 0..1 (lebih kecil = lebih gelap)
func _noise(n: int, cutoff: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(n)
	var y := 0.0
	for i in n:
		y += (_rng.randf_range(-1.0, 1.0) - y) * cutoff
		a[i] = y
	return a


func _make(sound: String) -> AudioStreamWAV:
	match sound:
		"tembak":
			var n := int(0.45 * RATE)
			var nz := _noise(n, 0.5)
			var a := _buf(0.45)
			for i in n:
				var t := float(i) / RATE
				a[i] = (nz[i] * exp(-t * 18.0) * 1.3 + sin(TAU * (160.0 - t * 200.0) * t) * exp(-t * 22.0) * 0.8)
			return _wav(a)
		"klik":
			var a := _buf(0.06)
			for i in a.size():
				var t := float(i) / RATE
				a[i] = sin(TAU * 1800.0 * t) * exp(-t * 90.0) * 0.5
			return _wav(a)
		"isi_ulang":
			var a := _buf(0.9)
			for k in [0.0, 0.35, 0.72]:
				var s0 := int(k * RATE)
				for i in int(0.06 * RATE):
					var t := float(i) / RATE
					a[s0 + i] += sin(TAU * (900.0 + k * 400.0) * t) * exp(-t * 60.0) * 0.5
			return _wav(a)
		"langkah":
			var n := int(0.18 * RATE)
			var nz := _noise(n, 0.18)
			var a := _buf(0.18)
			for i in n:
				a[i] = nz[i] * exp(-float(i) / RATE * 28.0) * 1.4
			return _wav(a)
		"langkah_kisi":
			var n := int(0.3 * RATE)
			var nz := _noise(n, 0.6)
			var a := _buf(0.3)
			for i in n:
				var t := float(i) / RATE
				a[i] = nz[i] * exp(-t * 20.0) * 0.8 + sin(TAU * 620.0 * t) * exp(-t * 25.0) * 0.4 + sin(TAU * 910.0 * t) * exp(-t * 30.0) * 0.25
			return _wav(a)
		"langkah_karet":
			var n := int(0.14 * RATE)
			var nz := _noise(n, 0.08)
			var a := _buf(0.14)
			for i in n:
				a[i] = nz[i] * exp(-float(i) / RATE * 35.0) * 1.2
			return _wav(a)
		"dentum":
			var a := _buf(1.2)
			var nz := _noise(a.size(), 0.05)
			for i in a.size():
				var t := float(i) / RATE
				a[i] = sin(TAU * (55.0 - t * 18.0) * t) * exp(-t * 4.0) * 0.9 + nz[i] * exp(-t * 6.0) * 1.2
			return _wav(a)
		"benda":
			var n := int(0.35 * RATE)
			var nz := _noise(n, 0.4)
			var a := _buf(0.35)
			for i in n:
				var t := float(i) / RATE
				a[i] = nz[i] * exp(-t * 20.0) * 0.8 + sin(TAU * 1200.0 * t) * exp(-t * 40.0) * 0.4
			return _wav(a)
		"gesek":
			var a := _buf(1.6)
			var nz := _noise(a.size(), 0.35)
			for i in a.size():
				var t := float(i) / RATE
				var env := sin(PI * t / 1.6)
				a[i] = nz[i] * env * (0.5 + 0.5 * sin(TAU * 7.0 * t)) * 0.9
			return _wav(a)
		"klik_pendengar":
			var a := _buf(0.5)
			for k in [0.0, 0.12, 0.2]:
				var s0 := int(k * RATE)
				for i in int(0.03 * RATE):
					var t := float(i) / RATE
					a[s0 + i] += sin(TAU * 2600.0 * t) * exp(-t * 140.0) * 0.6
			return _wav(a)
		"cakar":
			var a := _buf(0.35)
			for k in [0.0, 0.09, 0.18, 0.27]:
				var s0 := int(k * RATE)
				var nz := _noise(int(0.04 * RATE), 0.7)
				for i in nz.size():
					a[s0 + i] += nz[i] * exp(-float(i) / RATE * 80.0)
			return _wav(a)
		"geram":
			var a := _buf(1.0)
			var nz := _noise(a.size(), 0.1)
			for i in a.size():
				var t := float(i) / RATE
				var env := sin(PI * t) * (0.6 + 0.4 * sin(TAU * 22.0 * t))
				a[i] = (sin(TAU * 70.0 * t) * 0.5 + nz[i] * 1.2) * env
			return _wav(a)
		"serang":
			var n := int(0.4 * RATE)
			var nz := _noise(n, 0.3)
			var a := _buf(0.4)
			for i in n:
				var t := float(i) / RATE
				a[i] = nz[i] * exp(-t * 14.0) * 1.2 + sin(TAU * 90.0 * t) * exp(-t * 12.0) * 0.6
			return _wav(a)
		"sakit":
			var a := _buf(0.5)
			var nz := _noise(a.size(), 0.2)
			for i in a.size():
				var t := float(i) / RATE
				a[i] = (sin(TAU * 60.0 * t) * 0.7 + nz[i]) * exp(-t * 8.0)
			return _wav(a)
		"detak":
			var a := _buf(1.0)
			for k in [0.0, 0.25]:
				var s0 := int(k * RATE)
				for i in int(0.12 * RATE):
					var t := float(i) / RATE
					a[s0 + i] += sin(TAU * 52.0 * t) * exp(-t * 28.0) * 0.9
			return _wav(a)
		"dengung":
			var a := _buf(2.0)
			for i in a.size():
				var t := float(i) / RATE
				a[i] = (sin(TAU * 100.0 * t) * 0.45 + sin(TAU * 200.0 * t) * 0.25 + sin(TAU * 300.0 * t) * 0.12) * (0.85 + 0.15 * sin(TAU * 4.0 * t))
			return _wav(a, true)
		"motor":
			var a := _buf(2.0)
			var nz := _noise(a.size(), 0.06)
			for i in a.size():
				var t := float(i) / RATE
				a[i] = sin(TAU * 60.0 * t) * 0.5 + sin(TAU * 120.0 * t) * 0.3 + nz[i] * 0.6 + sin(TAU * 8.0 * t) * 0.15
			return _wav(a, true)
		"pompa":
			var a := _buf(2.0)
			var nz := _noise(a.size(), 0.04)
			for i in a.size():
				var t := float(i) / RATE
				a[i] = sin(TAU * 40.0 * t) * 0.6 + sin(TAU * 80.0 * t) * 0.25 + nz[i] * 1.0 + sin(TAU * 6.0 * t) * 0.2
			return _wav(a, true)
		"drone":
			var a := _buf(6.0)
			var nz := _noise(a.size(), 0.02)
			for i in a.size():
				var t := float(i) / RATE
				a[i] = sin(TAU * 48.0 * t) * 0.35 + sin(TAU * 72.0 * t) * 0.2 + nz[i] * 0.5
			# lipat ujung agar mulus
			var fade := int(0.5 * RATE)
			for i in fade:
				var k := float(i) / fade
				a[i] = a[i] * k + a[a.size() - fade + i] * (1.0 - k) * 0.0
				a[a.size() - fade + i] *= (1.0 - k)
			return _wav(a, true)
		"tetes":
			var a := _buf(0.4)
			for i in a.size():
				var t := float(i) / RATE
				a[i] = sin(TAU * (1400.0 + t * 300.0) * t) * exp(-t * 35.0) * 0.5
			return _wav(a)
		"derit":
			var a := _buf(2.2)
			for i in a.size():
				var t := float(i) / RATE
				a[i] = sin(TAU * (140.0 + 40.0 * sin(TAU * 0.5 * t)) * t) * sin(PI * t / 2.2) * 0.35
			return _wav(a)
		"pintu":
			var a := _buf(1.3)
			var nz := _noise(a.size(), 0.15)
			for i in a.size():
				var t := float(i) / RATE
				a[i] = nz[i] * sin(PI * t / 1.3) * 0.7 + sin(TAU * 80.0 * t) * exp(-t * 3.0) * 0.4
			# bunyi kunci di ujung
			var s0 := a.size() - int(0.1 * RATE)
			for i in int(0.09 * RATE):
				var t := float(i) / RATE
				a[s0 + i] += sin(TAU * 220.0 * t) * exp(-t * 40.0) * 0.8
			return _wav(a)
		"ambil":
			var a := _buf(0.25)
			for i in a.size():
				var t := float(i) / RATE
				a[i] = (sin(TAU * 660.0 * t) + sin(TAU * 990.0 * t) * 0.6) * exp(-t * 14.0) * 0.35
			return _wav(a)
		"bip":
			var a := _buf(0.2)
			for i in a.size():
				var t := float(i) / RATE
				a[i] = sin(TAU * 1000.0 * t) * exp(-t * 10.0) * 0.4
			return _wav(a)
		"alarm":
			var a := _buf(1.0)
			for i in a.size():
				var t := float(i) / RATE
				a[i] = sin(TAU * (500.0 + 350.0 * (0.5 + 0.5 * sin(TAU * 1.5 * t))) * t) * 0.35
			return _wav(a, true)
		"statis":
			var a := _buf(1.4)
			var nz := _noise(a.size(), 0.9)
			for i in a.size():
				var t := float(i) / RATE
				a[i] = nz[i] * 0.6 * (0.5 + 0.5 * sin(TAU * 13.0 * t)) * exp(-t * 1.5)
			return _wav(a)
		"percik":
			var n := int(0.5 * RATE)
			var nz := _noise(n, 0.5)
			var a := _buf(0.5)
			for i in n:
				var t := float(i) / RATE
				a[i] = nz[i] * exp(-t * 7.0) * (0.5 + 0.5 * sin(TAU * 38.0 * t))
			return _wav(a)
		"ledakan":
			var a := _buf(1.8)
			var nz := _noise(a.size(), 0.06)
			for i in a.size():
				var t := float(i) / RATE
				a[i] = nz[i] * exp(-t * 2.5) * 1.6 + sin(TAU * (45.0 - t * 12.0) * t) * exp(-t * 2.0) * 1.0
			return _wav(a)
		"naik":
			var a := _buf(4.0)
			var nz := _noise(a.size(), 0.05)
			for i in a.size():
				var t := float(i) / RATE
				a[i] = sin(TAU * (50.0 + t * 8.0) * t) * 0.5 + nz[i] * 0.9 + sin(TAU * 9.0 * t) * 0.15
			return _wav(a, true)
	return _wav(_buf(0.1))
