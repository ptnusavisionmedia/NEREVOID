extends Node
## Autoload "Sfx": suara prosedural (tanpa file audio) + pemutar 2D/3D.
## Semua bunyi disintesis sekali lalu di-cache sebagai AudioStreamWAV 16-bit mono.

const RATE := 22050

var _cache: Dictionary = {}
var _ui_pool: Array[AudioStreamPlayer] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 7
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_ui_pool.append(p)


# ------------------------------------------------------------------ pemutar
func play_ui(sound: String, vol_db := 0.0) -> void:
	for p in _ui_pool:
		if not p.playing:
			p.stream = get_stream(sound)
			p.volume_db = vol_db
			p.play()
			return


func play_at(sound: String, pos: Vector3, vol_db := 0.0, max_dist := 40.0) -> AudioStreamPlayer3D:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = get_stream(sound)
	p.volume_db = vol_db
	p.max_distance = max_dist
	p.unit_size = 6.0
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	tree.current_scene.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()
	return p


## pemutar berulang yang ditempel pada node (mesin, pompa, dengung)
func loop_on(parent: Node3D, sound: String, vol_db := 0.0, max_dist := 40.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = get_stream(sound)
	p.volume_db = vol_db
	p.max_distance = max_dist
	p.unit_size = 5.0
	parent.add_child(p)
	p.play()
	return p


func get_stream(sound: String) -> AudioStreamWAV:
	if _cache.has(sound):
		return _cache[sound]
	var s := _make(sound)
	_cache[sound] = s
	return s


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
