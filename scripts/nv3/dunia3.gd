class_name K3Dunia
extends Node3D
## Dunia kampanye penuh V3 di atas peta dan sesi V2: pintu, benda, stasiun, ruang aman, lift, musuh, Pemburu, bos.
## Zona interaksi didaftarkan ke pengikat V2 (`ida.zona`, kunci "K3:<penanda>") supaya fokus, tanda, dan sentuh memakai satu jalur.

const D := preload("res://scripts/nv3/data_k3.gd")
const Denah := preload("res://scripts/nv3/denah_k3.gd")
const Model := preload("res://scripts/nv3/model_k3.gd")
const Induk := preload("res://scripts/nv3/induk3.gd")
const JAUH_MUNCUL := 26.0
const JAUH_HILANG := 38.0
const MAKS_MUSUH := 8
const STASIUN := {
	"K_PETI": ["k3_peti", "Isi ulang bekal."], "K_LOG": ["k3_log", "Simpan dan pulihkan diri."],
	"K_BEBAN": ["k3_beban", "Nyalakan listrik Klinik."], "K_BRANKAS": ["k3_brankas", "Buka brankas."], "K_TAKARAN": ["k3_takaran", "Racik pelarut."],
	"K_KETUKAN": ["k3_ketukan", "Buka kotak dokumen."], "K_TEKANAN": ["k3_tekanan", "Setimbangkan tekanan."],
	"K_TURBIN": ["k3_turbin_panel", "Nyalakan turbin."], "K_LIFT": ["k3_lift_panel", "Gunakan lift."],
	"K_SEGEL": ["k3_segel_soket", "Masukkan dokumen."], "K_SEKERING": ["k3_sekering_soket", "Pasang sekering."],
	"K_AKUMULATOR": ["k3_akumulator", "Tarik tuas akumulator."], "K_KUNCIAKI": ["k3_kunci_aki", "Ambil kunci akumulator."],
	"K_UAP": ["k3_katup_merah", "Buka katup uap."],
}

var sesi: Node
var k: K3Kampanye
var pemain: CharacterBody3D
var ui: Node
var hud: Node
var ida: Node
var ancaman: Node
var runtime: Node
var penanda := {}                    # nama -> Marker3D
var pintu := {}                      # D_* -> rekaman
var benda := {}                      # penanda P_ / L_ / K_ / lepas -> Node3D
var lepas := {}                      # id -> {id, n}
var musuh := {}                      # penanda S_ -> K3Makhluk
var bos: Node3D = null
var efek: K3Efek = null
var _tahan_efek := 0.0
var _riak_t := 0.0
var _hp_lalu := 0.0
var pemburu: K3Makhluk = null
var ruang := ""                      # ruang V3 tempat pemain berada ("" = ruang V2)
var _hp_simpan := {}
var _hak: Node = null
var _hak_t := 0.0
var _seq := 0
var _tik := 0.0
var _langkah := 0.0
var _jangkau := {}
var _pemburu_id := ""
var _pemburu_sepi := 0.0
var _pasok := 0.0
var _obat := 0.0
var _naik := false
var _baru_muat := true
var _air: Node3D = null
var _air_y := 0.0


func siapkan(utama: Node) -> void:
	name = "K3Dunia"
	sesi = utama.sesi
	k = sesi.kampanye
	pemain = utama.pemain
	hud = utama.hud
	ida = utama.ida
	ancaman = utama.ancaman
	runtime = utama.runtime
	var akar: Node = utama.peta.get_node_or_null("Marcadores/NV3")
	if akar == null:
		push_error("K3: peta tanpa penanda NV3")
		return
	for m in akar.get_children():
		if m is Marker3D:
			penanda[String(m.name)] = m
	_air = utama.peta.find_child("K3_AIR_R04", true, false)
	if _air != null:
		_air_y = _air.position.y
	for w: String in Denah.pintu:
		Denah.pintu[w] = []
	for n: String in penanda:
		if n.begins_with("D_") and D.PINTU.has(n):
			_buat_pintu(n)
	ida.k3 = self
	runtime.jejak_tambahan = jejak_terkunci
	k.berubah.connect(_pada_berubah)
	k.pesan.connect(func(t: String, j: String) -> void: sesi.toast.emit(t, j))
	k.fakta_baru.connect(_pada_fakta)
	efek = K3Efek.new()
	add_child(efek)
	efek.siapkan(pemain.cam, utama.peta)
	sesi.mesin_berubah.connect(func(_i: String, _k: String) -> void: efek.bersihkan_bekas())
	_hp_lalu = float(sesi.hp)
	sesi.hp_berubah.connect(_efek_hp)
	if not ancaman.makhluk_tewas.is_connected(_makhluk_lama_tewas):
		ancaman.makhluk_tewas.connect(_makhluk_lama_tewas)
	sesi.dimuat.connect(func(_i: Dictionary) -> void: muat_ulang())
	segarkan()
	runtime.susun_navigasi()


## Sesudah simpanan dimuat: singkirkan musuh dan jatuhan, susun ulang benda, pintu, dan bos.
func muat_ulang() -> void:
	if sesi.kampanye == null:
		return
	k = sesi.kampanye
	for m in musuh.values():
		if is_instance_valid(m):
			m.queue_free()
	musuh.clear()
	_hp_simpan.clear()
	_hak = null
	if pemburu != null and is_instance_valid(pemburu):
		pemburu.queue_free()
	pemburu = null
	_pemburu_id = ""
	for n: String in lepas.keys():
		_hapus_benda(n)
	lepas.clear()
	_antre_serbu.clear()
	tahan = {}
	for x: Variant in sarang.values():
		if is_instance_valid(x):
			x.queue_free()
	sarang.clear()
	if bos != null and is_instance_valid(bos):
		bos.queue_free()
	bos = null
	k.ulang_bos()
	_jangkau.clear()
	if _naik:                                  # simpanan dimuat di tengah perjalanan lift
		pemain.kunci_gerak = false
	_naik = false
	_baru_muat = true
	efek.bersihkan()
	efek.hapus_suasana()
	_hp_lalu = float(sesi.hp)
	for d: String in pintu:
		pintu[d]["paksa"] = false
	segarkan()
	runtime.susun_navigasi()


var _buka_lalu: Array = []
var _antre_serbu: Array = []         # [jenis, umur detik]
var sarang := {}                     # N_* -> K3Sarang
var tahan := {}                      # mesin yang sedang dipertahankan: {n, t, lama, teks, jenis, i, jeda}


## Menyalakan mesin memancing serangan (D.GELOMBANG).
func _pada_fakta(f: String) -> void:
	_jangkau.clear()
	if D.BANGKIT.has(f):
		k.bangkitkan(D.BANGKIT[f])
	if not D.GELOMBANG.has(f):
		return
	var j: Array = (D.GELOMBANG[f] as Array).duplicate()
	if int(sesi.mode) == 0:
		j.pop_back()
	elif int(sesi.mode) == 2:
		j.append("awak")
	for i in j.size():
		_antre_serbu.append([j[i], -1.5 * i])
	sesi.toast.emit("Makhluk datang. Bersiap!", "bahaya")


func _pada_berubah(apa: String) -> void:
	if apa in ["peluru", "senjata", "tas"]:
		return
	_jangkau.clear()
	segarkan()
	var buka: Array = pintu.keys().filter(func(n: String) -> bool: return k.pintu_terbuka(n) and not pintu[n]["paksa"])
	if apa == "bos" or buka != _buka_lalu:            # jaring jalan hanya disusun ulang bila ada pintu yang berubah
		_buka_lalu = buka
		runtime.nav_kotor = true
		runtime.susun_navigasi()


# ================================================================== pintu
func _buat_pintu(n: String) -> void:
	var m: Marker3D = penanda[n]
	var d: Dictionary = D.PINTU[n]
	var lebar: float = float(m.get_meta("lebar", 1.8))
	var tinggi: float = float(m.get_meta("tinggi", 2.6))
	var sx: bool = str(m.get_meta("sumbu", "x")) == "x"
	var b := AnimatableBody3D.new()
	b.name = n
	b.sync_to_physics = false
	b.collision_layer = 1
	b.collision_mask = 0
	add_child(b)
	b.global_position = m.global_position
	b.rotation.y = 0.0 if sx else PI / 2.0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(lebar, tinggi, 0.12)
	cs.shape = bx
	cs.position.y = tinggi / 2.0
	b.add_child(cs)
	var daun := Node3D.new()
	b.add_child(daun)
	var berat: bool = d.get("berat", false)
	Model.pasang(daun, "k3_pintu_berat" if berat else "k3_pintu")
	daun.scale = Vector3(lebar / (3.0 if berat else 1.8), tinggi / (3.0 if berat else 2.6), 1.0)
	var r := {"badan": b, "asal": b.global_position, "arah": Vector3.RIGHT if sx else Vector3.BACK, "lebar": lebar, "buka": 0.0, "paksa": false,
		"normal": Vector3.BACK if sx else Vector3.RIGHT, "tambahan": null}
	if d.get("karang", false) or d["cara"] == "palang":
		var t := Node3D.new()
		add_child(t)
		var karang: bool = d.get("karang", false)
		Model.pasang(t, "k3_karang" if karang else "k3_palang")
		t.global_position = m.global_position
		t.rotation.y = b.rotation.y
		if not karang:
			var geser: Vector3 = r["normal"] * 0.12
			if _sisi_ruang(d, m.global_position + r["normal"]) != d["sisi"]:
				geser = -geser
				t.rotation.y += PI
			t.global_position += geser + Vector3(0, 1.1, 0)
		r["tambahan"] = t
	pintu[n] = r
	var w: String = Denah.sayap(d["a"]) if Denah.sayap(d["a"]) != "" else Denah.sayap(d["b"])
	Denah.pintu[w].append([d["a"], d["b"], m.global_position.x, m.global_position.z, "x" if sx else "z", lebar, n])


## Ruang (a atau b) di posisi p. Ruang V2 dikenali karena berada di luar persegi V3.
func _sisi_ruang(d: Dictionary, p: Vector3) -> String:
	var r: String = Denah.ruang_di(p, 0.0)
	if r == d["a"] or r == d["b"]:
		return r
	r = Denah.ruang_di(p)
	if r == d["a"] or r == d["b"]:
		return r
	return d["a"] if Denah.sayap(d["a"]) == "" else d["b"]


func jejak_terkunci() -> Array:
	var a: Array = []
	for n: String in pintu:
		if k.pintu_terbuka(n) and not pintu[n]["paksa"]:
			continue
		var r: Dictionary = pintu[n]
		var p: Vector3 = r["asal"]
		var u: Vector3 = r["arah"] * (float(r["lebar"]) / 2.0)
		var v: Vector3 = r["normal"] * 0.15
		var poli := PackedVector2Array()
		for q: Vector3 in [p - u - v, p + u - v, p + u + v, p - u + v]:
			poli.append(Vector2(q.x, q.z))
		a.append({"poli": poli, "y0": p.y - 0.5, "y1": p.y + 1.5})
	return a


func _gerak_pintu(dt: float) -> void:
	var kaki: Vector3 = kaki_pemain()
	for n: String in pintu:
		var r: Dictionary = pintu[n]
		var p: Vector3 = r["asal"]
		var mau := 0.0
		if k.pintu_terbuka(n) and not r["paksa"]:
			if absf(kaki.y - p.y) < 2.0 and _datar(kaki, p) < 2.3:
				mau = 1.0
			else:
				var aman: bool = D.PINTU[n]["a"] in D.RUANG_AMAN or D.PINTU[n]["b"] in D.RUANG_AMAN
				for m: K3Makhluk in semua_musuh():
					if not aman and _datar(m.global_position, p) < 1.7 and absf(m.global_position.y - p.y) < 2.0:
						mau = 1.0
						break
		if is_equal_approx(r["buka"], mau):
			continue
		if r["buka"] == 0.0 or r["buka"] == 1.0:
			sfx("pintu_geser", p)
			if r["buka"] == 0.0 and D.PINTU[n].get("berat", false):     # pintu berat merontokkan debu dari kusennya
				efek.debu(_sisi_pemain(r) + Vector3(0, float((r["badan"] as Node3D).get_child(0).shape.size.y) - 0.15, 0))
		r["buka"] = move_toward(r["buka"], mau, dt * 2.6)
		var t: float = r["buka"]
		(r["badan"] as Node3D).global_position = p + r["arah"] * (float(r["lebar"]) + 0.04) * (t * t * (3.0 - 2.0 * t))


## Pintu tidak punya tombol: kunci dipakai dan palang diangkat begitu pemain berdiri di depannya.
## Bila belum bisa, alasannya disebut sekali setiap kali didekati.
func _buka_pintu_dekat() -> void:
	var kaki: Vector3 = kaki_pemain()
	for n: String in pintu:
		var r: Dictionary = pintu[n]
		var p: Vector3 = r["asal"]
		if k.pintu_terbuka(n) or absf(kaki.y - p.y) > 2.0 or _datar(kaki, p) > 2.0:
			r["tegur"] = false
			continue
		var d: Dictionary = D.PINTU[n]
		var sini: String = _ruang_penuh(kaki)
		if not (sini in [d["a"], d["b"]]):
			continue
		var h: Dictionary = k.coba_pintu(n, sini)
		if h["ok"]:
			sfx("palang" if d["cara"] == "palang" else "buka_kunci", p)
			if d.get("karang", false):
				efek.karang_runtuh(_sisi_pemain(r) + Vector3(0, 1.2, 0))
			elif d["cara"] == "palang":
				efek.debu(_sisi_pemain(r) + Vector3(0, 1.1, 0))
			sesi.toast.emit("Pintu %s terbuka." % D.nama_ruang(d["b"] if sini == d["a"] else d["a"]), "info")
		elif not r.get("tegur", false):
			r["tegur"] = true
			sfx("pintu_kunci", p)
			sesi.toast.emit(str(h["alasan"]), "peringatan")


# ================================================================== benda dan zona
func _v3(m: Node, kunci: String, bawaan: Vector3) -> Vector3:
	var v: Variant = m.get_meta(kunci, null)
	return v if v is Vector3 else bawaan


func _zona(n: String, look: Vector3, stand: Vector3, radius := 1.5, r := "") -> void:
	var kunci := "K3:" + n
	ida.zona[kunci] = {"kunci": kunci, "titik": kunci, "pos": look, "marker": penanda.get(n), "stand": stand, "look": look, "radius": radius, "room": r, "cara": ""}


func _hapus_benda(n: String) -> void:
	if benda.has(n):
		if is_instance_valid(benda[n]):
			(benda[n] as Node).queue_free()
		benda.erase(n)
	ida.zona.erase("K3:" + n)


func _taruh(n: String, model: String, tf: Transform3D) -> Dictionary:
	var a := Node3D.new()
	a.name = n
	add_child(a)
	a.global_transform = tf
	benda[n] = a
	var bagian: Dictionary = Model.pasang(a, model)
	a.set_meta("bagian", bagian)
	if bagian.has("putar") and bagian.has("daun"):        # piringan kode ikut terbuka bersama daun brankas
		(bagian["putar"] as Node3D).reparent(bagian["daun"])
	for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 30.0
	return bagian


func model_isi(id: String) -> String:
	if id.begins_with("c:"):
		return "surat"
	return "k3_pita" if id == "pita" else str(D.BARANG[id]["model"])


## Menyamakan benda di dunia dengan status kampanye.
func segarkan() -> void:
	for n: String in penanda:
		var m: Marker3D = penanda[n]
		var st: Vector3 = _v3(m, "stand", m.global_position)
		var r: String = str(m.get_meta("room", ""))
		if n.begins_with("P_"):
			var ada: bool = k.ada_di_dunia(n)
			if ada and not benda.has(n):
				var tf: Transform3D = m.global_transform
				if str(m.get_meta("pasang", "")) == "dinding":           # lembar menempel dinding, mukanya ke arah pemain
					var muka: Vector3 = st - m.global_position
					muka.y = 0.0
					muka = muka.normalized()
					tf.basis = Basis(muka.cross(Vector3.DOWN), muka, Vector3.DOWN)
				_taruh(n, model_isi(D.TARUH[n][0]), tf)
				_zona(n, m.global_position + Vector3(0, 0.08, 0), st, 1.5, r)
			elif not ada and benda.has(n):
				_hapus_benda(n)
		elif n.begins_with("L_") and D.LOKER.has(n):
			if not benda.has(n):
				_taruh(n, "k3_loker", m.global_transform)
				_zona(n, m.global_position + Vector3(0, 0.22, 0), st, 1.5, r)
			if n in k.s["diambil"]:
				ida.zona.erase("K3:" + n)
				_buka_bagian(n, "daun", Vector3(0, -1.9, 0))
		elif n.begins_with("K_"):
			_segarkan_stasiun(n, m, st, r)
	for n: String in pintu:
		var buka: bool = k.pintu_terbuka(n)
		if pintu[n]["tambahan"] != null:
			(pintu[n]["tambahan"] as Node3D).visible = not buka


func _jenis_stasiun(n: String) -> String:
	for j: String in STASIUN:
		if n.begins_with(j):
			return j
	return ""


func _segarkan_stasiun(n: String, m: Marker3D, st: Vector3, r: String) -> void:
	var model := ""
	var j := _jenis_stasiun(n)
	if n.begins_with("K_KATUP"):
		model = "k3_katup_" + str(D.WARNA_KATUP[n])
	elif j != "":
		model = STASIUN[j][0]
	else:
		return
	if j == "K_KUNCIAKI" and "kunci_aki" in k.s["fakta"]:
		_hapus_benda(n)
		return
	if not benda.has(n):
		_taruh(n, model, m.global_transform)
	if stasiun_selesai(n):
		ida.zona.erase("K3:" + n)
	elif not ida.zona.has("K3:" + n):
		var tinggi: float = {"K_PETI": 0.6, "K_AKUMULATOR": 1.1, "K_BRANKAS": 0.35}.get(j, 0.12)
		_zona(n, m.global_position + Vector3(0, tinggi, 0), st, 1.6, r)
	_samakan_panel(n, j)
	match j:
		"K_BRANKAS":
			if k.fakta("brankas"):
				_buka_bagian(n, "daun", Vector3(0, -1.8, 0))
		"K_AKUMULATOR":
			if k.fakta("akumulator"):
				_buka_bagian(n, "tuas", Vector3(-1.1, 0, 0))
		"K_TURBIN":
			if k.fakta("turbin"):
				_geser_bagian(n, "laci", Vector3(0, 0, -0.12))
		"K_UAP":
			_buka_bagian(n, "roda", Vector3(0, 0, TAU * 0.75) if n in k.s["uap"] else Vector3.ZERO)


## Sakelar, jarum, lampu, dan cairan pada panel mengikuti status teka-tekinya.
func _samakan_panel(n: String, j: String) -> void:
	var b: Dictionary = (benda[n] as Node3D).get_meta("bagian", {})
	var nama := func(dasar: String, i: int) -> Node3D: return b.get(dasar if i == 0 else dasar + str(i + 1))
	var lampu := func(i: int, nyala: bool) -> void:
		var l: Node3D = nama.call("lampu", i)
		if l != null:
			l.visible = nyala
	var putar := func(dasar: String, i: int, r: Vector3) -> void:
		var x: Node3D = nama.call(dasar, i)
		if x != null:
			x.rotation_degrees = r
	match j:
		"K_BEBAN":
			for i in 5:
				putar.call("sakelar", i, Vector3(35.0 if k.fakta("daya_klinik") else -35.0, 0, 0))
				lampu.call(i, k.fakta("daya_klinik"))
			putar.call("jarum", 0, Vector3(0, 0, 20.0 if k.fakta("daya_klinik") else -60.0))
		"K_TEKANAN":
			for i in 4:
				putar.call("jarum", i, Vector3(0, 0, 15.0 if k.fakta("tekanan") else [-75.0, -45.0, 45.0, 75.0][i]))
		"K_KETUKAN":
			for i in 5:
				lampu.call(i, k.fakta("ketukan"))
			putar.call("palu", 0, Vector3(-25, 0, 0))
		"K_TAKARAN":
			for x: Array in [["cairan8", 0.5, 1.0], ["cairan5", 0.0, 0.8], ["cairan3", 0.0, 0.0]]:      # sebelum dan sesudah diracik
				if b.has(x[0]):
					var isi: float = x[2] if k.fakta("pelarut_jadi") else x[1]
					(b[x[0]] as Node3D).visible = isi > 0.0
					(b[x[0]] as Node3D).scale.y = maxf(isi, 0.01)
		"K_LIFT":
			for i in 3:
				lampu.call(i, k.lantai_boleh(["LFH", "LFR", "LFM"][i]))
		"K_SEKERING":
			lampu.call(0, k.fakta("sekering_pasang"))
			if k.fakta("sekering_pasang"):
				_tempel(n, "k3_sekering", Vector3(0, 0, -0.06), Vector3(0, -90, 90))
		"K_SEGEL":
			var urut: Array = [["segel_aman", 0.165], ["segel_ratih", 0.0], ["segel_teknik", -0.165]]
			for i in 3:
				var ada: bool = urut[i][0] in k.s["segel"]
				lampu.call(i, ada)
				if ada:
					_tempel(n, "k3_" + str(urut[i][0]), Vector3(urut[i][1], 0.012, -0.072), Vector3(-90, 0, 0))
		"K_TURBIN":
			if b.has("sabuk"):
				(b["sabuk"] as Node3D).visible = "sabuk_pasang" in k.s["fakta"]


## Benda yang sudah dipasang pemain ikut tampak pada soketnya.
func _tempel(n: String, model: String, p: Vector3, r: Vector3) -> void:
	var a: Node3D = benda[n]
	if a.has_meta(model):
		return
	a.set_meta(model, true)
	var x := Node3D.new()
	a.add_child(x)
	Model.pasang(x, model)
	x.position = p
	x.rotation_degrees = r


func _geser_bagian(n: String, bagian: String, geser: Vector3) -> void:
	var a: Node3D = benda[n]
	var d: Dictionary = a.get_meta("bagian", {})
	if d.has(bagian) and not a.has_meta("geser_" + bagian):
		a.set_meta("geser_" + bagian, true)
		(d[bagian] as Node3D).create_tween().tween_property(d[bagian], "position", (d[bagian] as Node3D).position + geser, 0.7)


func stasiun_selesai(n: String) -> bool:
	match _jenis_stasiun(n):
		"K_BEBAN": return k.fakta("daya_klinik")
		"K_BRANKAS": return k.fakta("brankas")
		"K_TAKARAN": return k.fakta("pelarut_jadi")
		"K_KETUKAN": return k.fakta("ketukan")
		"K_TEKANAN": return k.fakta("tekanan")
		"K_TURBIN": return k.fakta("turbin")
		"K_SEGEL": return k.fakta("segel_lengkap")
		"K_SEKERING": return k.fakta("sekering_pasang")
		"K_AKUMULATOR": return k.fakta("akumulator")
		"K_UAP": return n in k.s["uap"] or bos == null or k.fakta("induk_mati")
	return n.begins_with("K_KATUP") and (k.fakta("kolam_surut") or D.WARNA_KATUP[n] in k.s["katup"])


func _buka_bagian(n: String, bagian: String, putar: Vector3) -> void:
	var a: Node3D = benda[n]
	var d: Dictionary = a.get_meta("bagian", {})
	if d.has(bagian) and a.get_meta("putar_" + bagian, Vector3.ZERO) != putar:
		a.set_meta("putar_" + bagian, putar)
		var p: Node3D = d[bagian]
		if not p.has_meta("awal"):
			p.set_meta("awal", p.rotation)
		p.create_tween().tween_property(p, "rotation", (p.get_meta("awal") as Vector3) + putar, 0.7).set_trans(Tween.TRANS_SINE)


# ------------------------------------------------------------------ dipanggil pengikat interaksi V2
func prompt(kunci: String) -> String:
	var n := kunci.substr(3)
	if n.begins_with("P_"):
		var id: String = D.TARUH[n][0]
		if id.begins_with("c:"):
			return "Baca catatan."
		return "Ambil rekaman." if id == "pita" else "Ambil %s." % str(D.BARANG[id]["nama"])
	if n.begins_with("L_"):
		return "Buka loker kecil."
	if n.begins_with("K_KATUP"):
		return "Putar katup %s." % D.WARNA_KATUP[n]
	if n.begins_with("K_LIFT"):
		var ke: String = lantai_tuju(str(penanda[n].get_meta("room")))
		return "Naik lift ke %s." % Denah.NAMA[ke.substr(2)] if ke != "" else "Lift belum berdaya."
	return STASIUN[_jenis_stasiun(n)][1]


## Sekali tekan: lift menuju sayap tujuan aktif; bila sudah di sana, lantai berikutnya yang boleh.
func lantai_tuju(dari: String) -> String:
	var tid: String = sesi.tujuan_id
	var r: String = str(D.TUJUAN[tid][1]) if D.TUJUAN.has(tid) else ""
	var w: String = Denah.sayap(r)
	var mau: String = "LFH" if w == "" else "LF" + w
	if mau != dari and k.lantai_boleh(mau):
		return mau
	var urut: Array = ["LFH", "LFR", "LFM"]
	for i in [1, 2]:
		var l: String = urut[(urut.find(dari) + i) % 3]
		if k.lantai_boleh(l):
			return l
	return ""


func aktifkan(kunci: String) -> Dictionary:
	var n := kunci.substr(3)
	var h := {"ok": true}
	if n.begins_with("P_"):
		h = k.ambil(n)
		if h["ok"]:
			_umpan_ambil(h["id"], int(h["n"]))
			efek.ambil((penanda[n] as Node3D).global_position + Vector3(0, 0.1, 0), _warna_ambil(str(h["id"])))
			if str(h["id"]).begins_with("c:"):
				ui.baca(str(h["id"]).substr(2))
	elif n.begins_with("L_"):
		h = k.buka_loker(n)
		if h["ok"]:
			sfx("buka_kunci", kaki_pemain())
			efek.ambil(_muka(n, 0.25), _warna_ambil("kunci_kecil"))
			for x: Array in D.LOKER[n]:
				_umpan_ambil(x[0], int(x[1]))
	elif n.begins_with("K_KATUP"):
		h = k.putar_katup(n)
		if h["ok"] and not h.get("ulang", false):
			efek.uap(_muka(n, 0.12), Vector3(0, 0.35, 0) + _arah_muka(n), 1.1)
		sfx("katup", kaki_pemain())
		_buka_bagian(n, "roda", Vector3(0, 0, TAU))
	else:
		h = _stasiun(n)
	if not h["ok"]:
		sesi.toast.emit(str(h.get("alasan", "")), "peringatan")
	return h


func _stasiun(n: String) -> Dictionary:
	match _jenis_stasiun(n):
		"K_PETI":
			var baru: Array = k.isi_bekal()
			for x: Array in baru:
				_umpan_ambil(x[0], int(x[1]))
			if not baru.is_empty():
				efek.ambil(_muka(n, 0.6), _warna_ambil("peluru_p9"))
			if baru.is_empty():
				sesi.toast.emit("Bekalmu sudah penuh.", "info")
		"K_LOG":
			sesi.hp = float(sesi.hp_max)
			k.simpan_di(str(penanda[n].get_meta("room")))
			sfx("simpan", kaki_pemain())
			efek.ambil(_muka(n, 0.15), Color(0.35, 0.95, 0.70))
		"K_BEBAN": return bertahan(n)
		"K_BRANKAS":
			var hb: Dictionary = _mesin(k.buka_brankas(), "brankas")
			if hb["ok"] and not hb.get("ulang", false):
				efek.debu(_muka(n, 0.35))
				efek.ambil(_muka(n, 0.35), _warna_ambil("kunci_kecil"))
			return hb
		"K_TAKARAN", "K_KETUKAN", "K_TEKANAN": return bertahan(n)
		"K_LIFT":
			var ke: String = lantai_tuju(str(penanda[n].get_meta("room")))
			if ke == "":
				return {"ok": false, "alasan": "Lift belum berdaya. Nyalakan panel di Ruang Daya, dek B."}
			naik_lift(ke)
		"K_TURBIN":
			var kurang: Dictionary = k.turbin_siap()
			return bertahan(n) if kurang.is_empty() else kurang
		"K_SEGEL": return bertahan(n) if k.dokumen() == D.DOKUMEN_TOTAL else k.pasang_segel()
		"K_SEKERING":
			var hs: Dictionary = _mesin(k.pasang_sekering(), "listrik_nyala")
			if hs["ok"] and not hs.get("ulang", false):
				efek.percik_listrik(_muka(n, 0.12))
			return hs
		"K_KUNCIAKI": return _mesin(k.ambil_kunci_aki(), "ambil_kunci")
		"K_AKUMULATOR":
			var ha: Dictionary = _mesin(k.akumulator(), "tuas")
			if ha["ok"] and not ha.get("ulang", false):
				efek.mesin_hidup(_muka(n, 1.1))
				efek.percik_listrik(_muka(n, 1.3))
			return ha
		"K_UAP":
			if bos != null and k.buka_uap(n):
				bos.kena_uap(penanda[n].global_position)
				var ke_bos: Vector3 = bos.global_position + Vector3(0, 1.6, 0) - _muka(n, 0.3)
				efek.uap(_muka(n, 0.3), ke_bos, 2.5)
				efek.uap(bos.global_position + Vector3(0, 0.2, 0), Vector3.UP, 1.8)
				sfx("katup", kaki_pemain())
	return {"ok": true}


## Mesin butuh waktu: musuh berdatangan sampai selesai. Menjauh menghentikan hitungan, bukan mengulangnya dari awal.
func bertahan(n: String) -> Dictionary:
	if not tahan.is_empty():
		return {"ok": false, "alasan": "Sudah berjalan. Bertahan!"} if tahan["n"] == n else {"ok": false, "alasan": "Selesaikan dulu: %s." % tahan["teks"]}
	var b: Array = D.BERTAHAN[_jenis_stasiun(n)]
	tahan = {"n": n, "t": 0.0, "lama": float(b[0]) * [0.75, 1.0, 1.15][clampi(int(sesi.mode), 0, 2)], "teks": b[1], "jenis": b[2], "i": 0, "jeda": 2.5}
	sfx("tuas", kaki_pemain())
	sfx("alarm", penanda[n].global_position)
	sesi.toast.emit("Bertahan sampai selesai!", "bahaya")
	return {"ok": true}


func _urus_tahan(dt: float) -> void:
	if tahan.is_empty():
		return
	var n: String = tahan["n"]
	if not sejajar(penanda[n].global_position) or _datar(penanda[n].global_position, kaki_pemain()) > 22.0:
		return
	tahan["t"] += dt
	tahan["jeda"] -= dt
	_tahan_efek -= dt
	if _tahan_efek <= 0.0:
		_tahan_efek = randf_range(1.6, 2.8)
		_efek_mesin(n, false)
	if tahan["jeda"] <= 0.0 and _penyerbu() + _antre_serbu.size() < 3 + int(sesi.mode) and tahan["t"] < tahan["lama"] - 4.0:
		tahan["jeda"] = [6.0, 4.5, 3.5][clampi(int(sesi.mode), 0, 2)]
		var jenis: String = tahan["jenis"][int(tahan["i"]) % (tahan["jenis"] as Array).size()]
		if jenis == "selam_berat" and semua_musuh().any(func(m: Node3D) -> bool: return m.get("jenis") == "selam_berat" and _datar(m.global_position, kaki_pemain()) < 24.0):
			jenis = "awak"                                  # tidak pernah dua Penyelam Berat sekaligus dari serangan
		_antre_serbu.append([jenis, 1.0])
		tahan["i"] += 1
	if tahan["t"] < tahan["lama"]:
		return
	tahan = {}
	_efek_mesin(n, true)
	match _jenis_stasiun(n):
		"K_BEBAN": _mesin(k.nyalakan_klinik(), "listrik_nyala")
		"K_TAKARAN": _mesin(k.racik_pelarut(), "ambil_kunci")
		"K_KETUKAN": _mesin(k.buka_kotak_peneliti(), "buka_kunci")
		"K_TEKANAN": _mesin(k.setimbangkan(), "katup")
		"K_TURBIN": _mesin(k.turbin(), "turbin_nyala")
		"K_SEGEL": _mesin(k.pasang_segel(), "segel")


## Musuh yang sedang menyerbu; yang diam di ruang lain tidak dihitung supaya serangan tetap datang.
func _penyerbu() -> int:
	return semua_musuh().filter(func(m: Node3D) -> bool: return str(m.get("id")).begins_with("G_") and _datar(m.global_position, kaki_pemain()) < 24.0).size()


func sejajar(p: Vector3) -> bool:
	return absf(p.y - kaki_pemain().y) < 3.0


## Sarang tumbuh dari lantai saat syaratnya terpenuhi.
func _urus_sarang() -> void:
	for n: String in D.SARANG:
		if sarang.has(n) or not (n in k.sarang_sisa(n[2])):
			continue
		var p: Vector3 = penanda[D.SARANG[n]].global_position
		if not sejajar(p) or _datar(p, kaki_pemain()) > 40.0 or _datar(p, kaki_pemain()) < 1.6:
			continue
		var x := K3Sarang.new()
		x.id = n
		x.dunia = self
		add_child(x)
		x.global_position = p
		x.rotation.y = float(absi(hash(n)) % 628) / 100.0
		efek.debu(p + Vector3(0, 0.35, 0))
		x.pecah.connect(func(y: K3Sarang) -> void:
			jatuhkan(y.global_position + Vector3(0.5, 0, 0), "peluru_sg4" if k.punya("sg4") else "peluru_p9", 4 if k.punya("sg4") else 12)
			jatuhkan(y.global_position - Vector3(0.5, 0, 0), "perban", 1)
			pemain.add_trauma(0.35)
			k.sarang_pecah(y.id))
		sarang[n] = x


## Anakan keluar dari sarang dan langsung mengejar.
func lahirkan(s: K3Sarang) -> K3Makhluk:
	if semua_musuh().size() >= MAKS_MUSUH - 2 or ruang in D.RUANG_AMAN:
		return null
	_seq += 1
	var arah: Vector3 = (kaki_pemain() - s.global_position) * Vector3(1, 0, 1)
	var p: Vector3 = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, s.global_position + arah.normalized() * 0.7)
	var m := _munculkan("G_%s_%d" % [s.id.split("_")[1], _seq], "anakan", p)
	m.pos_tahu = kaki_pemain()
	m._ganti(K3Makhluk.S.KEJAR)
	return m


func _mesin(h: Dictionary, bunyi_: String) -> Dictionary:
	if bool(h["ok"]) and not bool(h.get("ulang", false)):
		sfx(bunyi_, kaki_pemain())
		pemain.add_trauma(0.3)
		for x: Array in h.get("isi", []):
			_umpan_ambil(x[0], int(x[1]))
	return h


## Kartu "+8 Peluru pistol" dan bunyi menurut jenis barang.
func _umpan_ambil(id: String, n: int) -> void:
	var jenis: String = "dokumen" if id.begins_with("c:") else ("pita" if id == "pita" else str(D.BARANG[id]["jenis"]))
	if not id.begins_with("c:") and id != "pita":
		ui.umpan(id, n)
		if D.BARANG[id].get("dokumen", false):
			jenis = "dokumen"
	sfx({"peluru": "ambil_peluru", "obat": "ambil_obat", "dokumen": "ambil_dokumen", "pita": "ambil_pita", "senjata": "ambil_senjata"}.get(jenis, "ambil_kunci"), kaki_pemain())


# ================================================================== lift
func naik_lift(ke: String) -> void:
	if _naik or not k.lantai_boleh(ke) or not penanda.has("T_" + ke):
		return
	_naik = true
	pemain.kunci_gerak = true
	sfx("lift_jalan", kaki_pemain())
	ui.gelapkan(0.5, 1.9)
	var sid: int = int(sesi.sesi_id)
	await get_tree().create_timer(1.5, false).timeout
	if not is_inside_tree() or not _naik or int(sesi.sesi_id) != sid:
		return
	var t: Marker3D = penanda["T_" + ke]
	pemain.taruh_di_kaki(t.global_position, t.global_rotation.y)
	await get_tree().create_timer(0.7, false).timeout
	if not is_inside_tree():
		return
	sfx("lift_tiba", kaki_pemain())
	pemain.kunci_gerak = false
	_naik = false


## Tempat bangkit: ruang aman terakhir, selama belum ada titik aman V2 yang lebih baru.
func titik_bangkit() -> Marker3D:
	if str(k.s["aman"]) != "" and str(k.s.get("aman_cp", "")) == str(sesi.cp):
		return penanda.get("T_" + str(k.s["aman"]))
	return null


## Permainan menyimpan di tengah baku tembak, jadi simpanan bisa berisi nol peluru. Yang bangkit dengan tangan kosong
## menemukan bekal secukupnya di dekatnya, supaya tidak mati berulang di tempat yang sama.
func bekal_bangkit() -> void:
	var p: Vector3 = kaki_pemain()
	var cukup: float = [480.0, 420.0, 360.0][clampi(int(sesi.mode), 0, 2)]
	var kurang: float = cukup - k.daya_tembak()
	var ada := false
	if kurang > 0.0 and k.punya_senjata("p9"):
		jatuhkan(p + Vector3(0.7, 0, 0), "peluru_p9", ceili(kurang / float(D.SENJATA["p9"]["dmg"])))
		ada = true
	if not k.punya("perban") and not k.punya("p3k"):
		jatuhkan(p - Vector3(0.7, 0, 0), "perban", 1)
		ada = true
	if ada:
		sesi.toast.emit("Ada sisa perbekalan di dekatmu.", "info")


# ================================================================== layanan untuk musuh dan pemain
func kaki_pemain() -> Vector3:
	return pemain.kaki()


func _datar(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func semua_musuh() -> Array:
	var a: Array = []
	for m in musuh.values():
		if is_instance_valid(m) and m.hidup():
			a.append(m)
	if pemburu != null and is_instance_valid(pemburu):
		a.append(pemburu)
	return a


func wilayah(m: K3Makhluk) -> Array:
	var r: String = _ruang_penuh(m.global_position)
	if r == "":
		r = m.ruang_asal
	if not _jangkau.has(r):
		var w: String = Denah.sayap(r)
		if w == "":                                        # dek lama: semua ruang sedek kecuali ruang aman
			_jangkau[r] = ancaman.ruang_list.map(func(x: Dictionary) -> String: return x["kode"]).filter(func(x: String) -> bool: return x[0] == r[0] and not (x in ancaman.aman))
			return _jangkau[r]
		_jangkau[r] = k.terjangkau(r).filter(func(x: String) -> bool: return Denah.sayap(x) == w and not (x in D.RUANG_AMAN))
	return _jangkau[r]


func _ruang_penuh(p: Vector3) -> String:
	var r: String = Denah.ruang_di(p)
	return r if r != "" else str(ancaman.ruang_di(p))


func boleh_kejar(m: K3Makhluk) -> bool:
	return pemain.alive and _ruang_penuh(kaki_pemain()) in wilayah(m)


func boleh_ke(m: K3Makhluk, p: Vector3) -> bool:
	return _ruang_penuh(p) in wilayah(m)


func minta_hak(m: Node) -> bool:
	if _hak != null and is_instance_valid(_hak) and _hak != m:
		return false
	if _hak_t > 0.0:
		return false
	_hak = m
	return true


func lepas_hak(m: Node) -> void:
	if _hak == m:
		_hak = null
		_hak_t = 0.55


func lukai(m: Node, luka: float) -> bool:
	_seq += 1
	var ok: bool = sesi.terima_kerusakan(luka * [0.6, 1.0, 1.25][clampi(int(sesi.mode), 0, 2)], str(m.name), "k3_%d_%d" % [int(sesi.sesi_id), _seq])
	if ok:
		pemain.add_trauma(0.55)
		sfx("kena_1stperson", kaki_pemain())
		ui.kilat_luka()
	return ok


func pisah(m: K3Makhluk) -> Vector3:
	var v := Vector3.ZERO
	for x: K3Makhluk in semua_musuh():
		var d: float = _datar(x.global_position, m.global_position)
		if x != m and d < 1.3 and d > 0.01:
			v += (m.global_position - x.global_position) / d * (1.3 - d)
	v.y = 0.0
	return v


func titik_acak(p: Vector3, r: float) -> Vector3:
	var a := randf() * TAU
	var q: Vector3 = p + Vector3(cos(a), 0, sin(a)) * randf_range(1.0, r)
	return NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, q)


func titik_mundur(m: K3Makhluk) -> Vector3:
	var w: Array = wilayah(m)
	var t: Vector3 = m.global_position
	var jauh := -1.0
	for n: String in penanda:
		if n.begins_with("S_") and n.split("_")[1] in w:
			var d: float = _datar(penanda[n].global_position, kaki_pemain())
			if d > jauh:
				jauh = d
				t = penanda[n].global_position
	return t


func tak_terlihat(p: Vector3) -> bool:
	var cam: Camera3D = pemain.cam
	if not cam.is_position_in_frustum(p + Vector3(0, 1, 0)):
		return true
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, p + Vector3(0, 1.2, 0), 1)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func bunyi(p: Vector3, radius: float, jenis: String) -> void:
	for m: K3Makhluk in semua_musuh():
		m.dengar(p, radius)
	if ancaman != null:
		ancaman.bunyi(p, radius, jenis, null)


func sfx(nama: String, p: Vector3) -> void:
	if ancaman != null:
		ancaman.sfx(nama, p, -2.0, 30.0)


## Peluru mengenai makhluk, sarang, atau Induk.
func percik(p: Vector3, jenis: String) -> void:
	var arah: Vector3 = (p - pemain.cam.global_position).normalized()
	match jenis:
		"induk": efek.serpih_karang(p, -arah)              # cangkang tertutup
		"induk_inti": efek.bos_kena_inti(p, arah)
		"sarang":
			efek.darah_makhluk(p, arah)
			efek.serpih_karang(p, -arah)
		_: efek.darah_makhluk(p, arah)


func efek_sarang_pecah(p: Vector3) -> void:
	efek.sarang_pecah(p)


# ------------------------------------------------------------------ efek visual
## Arah dari panel stasiun ke tempat pemain berdiri, mendatar.
func _arah_muka(n: String) -> Vector3:
	var m: Node3D = penanda[n]
	var v: Vector3 = (_v3(m, "stand", m.global_position) - m.global_position) * Vector3(1, 0, 1)
	return v.normalized() if v.length() > 0.05 else Vector3.ZERO


## Titik sedikit di depan panel, supaya efek tidak muncul di dalam dinding.
func _muka(n: String, tinggi: float) -> Vector3:
	return (penanda[n] as Node3D).global_position + _arah_muka(n) * 0.14 + Vector3(0, tinggi, 0)


func _sisi_pemain(r: Dictionary) -> Vector3:
	var u: Vector3 = r["normal"]
	return r["asal"] + u * (0.3 if (kaki_pemain() - (r["asal"] as Vector3)).dot(u) >= 0.0 else -0.3)


func _warna_ambil(id: String) -> Color:
	var jenis: String = "dokumen" if id.begins_with("c:") or id == "pita" else str(D.BARANG[id]["jenis"])
	return {"peluru": Color(1.0, 0.72, 0.30), "obat": Color(0.40, 1.0, 0.55), "dokumen": Color(0.55, 0.80, 1.0),
		"senjata": Color(1.0, 0.92, 0.70)}.get(jenis, Color(1.0, 0.85, 0.35))


## Mesin yang sedang dipertahankan sesekali bereaksi; `selesai` memberi hentakan penutup.
func _efek_mesin(n: String, selesai: bool) -> void:
	var p := _muka(n, 0.2)
	match _jenis_stasiun(n):
		"K_BEBAN":
			efek.percik_listrik(p)
		"K_TURBIN":
			if selesai:
				efek.mesin_hidup(p)
			else:
				efek.percik_listrik(p)
		"K_TAKARAN", "K_TEKANAN":
			efek.uap(p, Vector3.UP + _arah_muka(n) * 0.4, 1.8 if selesai else 0.6)
		"K_KETUKAN":
			efek.debu(p)
		"K_SEGEL":
			efek.ambil(p, Color(0.55, 0.80, 1.0))


## Tetes darah tiap kali kesehatan berkurang, dari makhluk mana pun.
func _efek_hp(hp: float) -> void:
	if hp < _hp_lalu - 0.01:
		efek.luka_pemain(kaki_pemain())
	_hp_lalu = hp


## Suasana ruang, semburan uap C01, riak kolam, dan opsi kilatan.
func _urus_efek(dt: float) -> void:
	var redam: bool = hud != null and bool(hud.opsi.get("kilat_kurang", false))
	if redam != efek.kurangi_kilat:
		efek.kurangi_kilat = redam
	var kaki: Vector3 = kaki_pemain()
	efek.pasang_suasana(_ruang_penuh(kaki))
	if runtime.uap_aktif():
		var celah: Array = runtime._uap_sweeps()
		for i in mini(celah.size(), 2):
			if runtime.uap_fase(i)["fase"] != "semburan" or (celah[i] as Node3D).global_position.distance_to(kaki) > 18.0:
				continue
			for cs: CollisionShape3D in (celah[i] as Node).find_children("*", "CollisionShape3D", true, false):
				if cs.shape is BoxShape3D:                  # uap mengisi persis kotak yang melukai
					efek.awan_uap(cs.global_transform, (cs.shape as BoxShape3D).size)
	if _air != null and pemain.speed_now > 0.4:
		_riak_t -= dt
		var b: AABB = (_air as MeshInstance3D).global_transform * (_air as MeshInstance3D).get_aabb() if _air is MeshInstance3D else AABB()
		if _riak_t <= 0.0 and b.has_surface() and kaki.x > b.position.x and kaki.x < b.end.x and kaki.z > b.position.z and kaki.z < b.end.z and kaki.y < b.end.y and kaki.y > b.end.y - 1.5:
			_riak_t = 0.55
			efek.riak(Vector3(kaki.x, b.end.y + 0.004, kaki.z))


# ================================================================== jatuhan
func jatuhkan(p: Vector3, id: String, n: int) -> void:
	_seq += 1
	var nama := "JATUH_%d" % _seq
	var q: Vector3 = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, p)
	if q.distance_to(p) > 3.0:                             # peta navigasi belum siap: jangan melempar barang ke tempat lain
		q = p
	var h: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 0.8, 0), q - Vector3(0, 1.0, 0), 1))
	if not h.is_empty():
		q = h.position
	lepas[nama] = {"id": id, "n": n, "umur": 0.0, "pos": q}
	_taruh(nama, model_isi(id), Transform3D(Basis(Vector3.UP, randf() * TAU), q))


## Jatuhan terbang ke pemain begitu ia dekat: tidak perlu menekan apa pun.
func _tarik_jatuhan(dt: float) -> void:
	for n: String in lepas.keys():
		var x: Dictionary = lepas[n]
		x["umur"] += dt
		var b: Node3D = benda.get(n)
		if b == null or not pemain.alive or x["umur"] < 0.45:
			continue
		var t: Vector3 = kaki_pemain() + Vector3(0, 0.9, 0)
		var d: float = b.global_position.distance_to(t)
		if not x.has("laju"):
			if d > 3.2 or not _bebas(b.global_position + Vector3(0, 0.25, 0), t):
				continue
			x["laju"] = 2.0
			sfx("magnet", b.global_position)
			efek.ambil(b.global_position + Vector3(0, 0.12, 0), _warna_ambil(str(x["id"])))
		x["laju"] += dt * 22.0
		b.global_position = b.global_position.move_toward(t, float(x["laju"]) * dt)
		b.rotate_y(dt * 9.0)
		if d < 0.45:
			k.ambil_lepas(x["id"], int(x["n"]))
			_umpan_ambil(x["id"], int(x["n"]))
			lepas.erase(n)
			_hapus_benda(n)


func _bebas(a: Vector3, b: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()


## Makhluk dek lama yang dikalahkan selalu memberi hadiah.
func _makhluk_lama_tewas(m: Node3D) -> void:
	k.s["jatuh"] = int(k.s["jatuh"]) + 1
	efek.mati_makhluk(m.global_position + Vector3(0, 0.8, 0))
	jatuhkan(m.global_position, "peluru_p9", 8)
	if k.jumlah("perban") + k.jumlah("p3k") < 3:
		jatuhkan(m.global_position + Vector3(0.4, 0, 0), "perban", 1)


## Jatuhan mengikuti kebutuhan: pasti saat persediaan menipis, tetap sering saat berlimpah.
func _jatuhan_musuh(m: K3Makhluk) -> void:
	var daya: float = k.daya_tembak()
	if randf() > (1.0 if daya < 500.0 else (0.7 if daya < 1200.0 else 0.4)):
		return
	var pilih: Array = ["peluru_p9", 6]
	if float(sesi.hp) < 55.0 and k.jumlah("perban") + k.jumlah("p3k") < 2:
		pilih = ["perban", 1]
	elif k.punya("sg4") and randf() < 0.45:
		pilih = ["peluru_sg4", 2]
	jatuhkan(m.global_position, pilih[0], pilih[1])


func jatuhkan_hadiah(m: K3Makhluk) -> void:
	jatuhkan(m.global_position + Vector3(0.5, 0, 0), "peluru_sg4" if k.punya("sg4") else "peluru_p9", 6 if k.punya("sg4") else 14)
	jatuhkan(m.global_position - Vector3(0.5, 0, 0), "p3k", 1)
	sesi.toast.emit("Pemburu mundur dan menjatuhkan sesuatu.", "info")


# ================================================================== pengelolaan musuh
func _physics_process(dt: float) -> void:
	if pemain == null or penanda.is_empty():
		return
	k.s["waktu"] = float(k.s["waktu"]) + dt
	_hak_t = maxf(0.0, _hak_t - dt)
	_gerak_pintu(dt)
	_tarik_jatuhan(dt)
	_urus_tahan(dt)
	if _air != null:
		_air.position.y = move_toward(_air.position.y, _air_y - (0.45 if k.fakta("kolam_surut") else 0.0), dt * 0.12)
	_tik -= dt
	if _tik > 0.0:
		return
	_tik = 0.2
	ruang = Denah.ruang_di(kaki_pemain())
	if ruang != "" and hud != null:
		hud.visited[ruang] = true
	_urus_efek(0.2)
	if not pemain.alive:
		return
	_buka_pintu_dekat()
	_langkah -= 0.2
	if _langkah <= 0.0 and pemain.speed_now > 0.5 and ruang != "":
		_langkah = 0.6
		for m: K3Makhluk in semua_musuh():
			m.dengar(kaki_pemain(), 9.0 if pemain.sprinting else (1.5 if pemain.crouching else 4.0))
	_urus_musuh()
	_urus_sarang()
	_urus_serbu()
	_urus_pemburu()
	_urus_bos()
	_baru_muat = false


func _urus_musuh() -> void:
	var kaki: Vector3 = kaki_pemain()
	for n: String in musuh.keys():
		var m: Variant = musuh[n]
		if not is_instance_valid(m):
			musuh.erase(n)
		elif m.hidup() and (absf(m.global_position.y - kaki.y) > 4.0 or _datar(m.global_position, kaki) > JAUH_HILANG):
			_hp_simpan[n] = m.hp
			lepas_hak(m)
			m.queue_free()
			musuh.erase(n)
	var hidup: int = semua_musuh().size()
	for n: String in D.MUSUH:
		if hidup >= MAKS_MUSUH:
			return
		if musuh.has(n) or not penanda.has(n) or not k.musuh_perlu(n):
			continue
		var p: Vector3 = penanda[n].global_position
		var d: float = _datar(p, kaki)
		if absf(p.y - kaki.y) > 3.0 or d > JAUH_MUNCUL or n.split("_")[1] == ruang and not _baru_muat and d < 6.0:
			continue
		if not tak_terlihat(p):
			continue
		_munculkan(n, D.MUSUH[n][0], p)
		hidup += 1
	if ruang != "":
		return
	var dek: String = _ruang_penuh(kaki).left(1)
	for n: String in D.MUSUH_LAMA:
		var r: String = n.split("_")[1]
		if hidup >= MAKS_MUSUH:
			return
		if musuh.has(n) or r[0] != dek or not k.musuh_perlu(n) or r in ancaman.aman:
			continue
		var p: Vector3 = _titik_ruang_lama(r)
		if p != Vector3.INF:
			_munculkan(n, D.MUSUH_LAMA[n][0], p)
			hidup += 1


## Titik lantai di dalam ruang lama yang jauh dari pemain dan tidak terlihat; INF bila belum ada (dicoba lagi nanti).
func _titik_ruang_lama(r: String) -> Vector3:
	var peta: RID = get_world_3d().navigation_map
	for x: Dictionary in ancaman.ruang_list:
		if x["kode"] != r:
			continue
		var a: AABB = x["aabb"]
		for i in 4:
			var q := Vector3(a.position.x + randf() * a.size.x, a.position.y + 0.2, a.position.z + randf() * a.size.z)
			var p: Vector3 = NavigationServer3D.map_get_closest_point(peta, q)
			var d: float = _datar(p, kaki_pemain())
			if _datar(p, q) < 0.8 and absf(p.y - kaki_pemain().y) < 3.0 and d > 7.0 and d < JAUH_MUNCUL and ancaman.ruang_di(p) == r and tak_terlihat(p):
				return p
	return Vector3.INF


## Serangan yang dipancing mesin: muncul di luar pandangan lalu langsung mengejar.
func _urus_serbu() -> void:
	for x: Array in _antre_serbu:
		x[1] = float(x[1]) + 0.2
	if _antre_serbu.is_empty() or float(_antre_serbu[0][1]) < 1.5 or semua_musuh().size() >= MAKS_MUSUH:
		return
	if float(_antre_serbu[0][1]) > 40.0:                   # pemain sudah pergi jauh
		_antre_serbu.pop_front()
		return
	if ruang == "" and not tahan.is_empty():              # bertahan di dek lama: datang dari ruang tetangga
		for r: String in ["B03", "B02", "B04"]:
			var q: Vector3 = _titik_ruang_lama(r)
			if q != Vector3.INF:
				_datangkan(r, q)
				return
		return
	if ruang == "" or ruang in D.RUANG_AMAN:
		return
	var w: Array = k.terjangkau(ruang)
	var calon: Array = penanda.keys().filter(func(n: String) -> bool:
		if not n.begins_with("S_") or not (n.split("_")[1] in w):
			return false
		var d: float = _datar(penanda[n].global_position, kaki_pemain())
		return absf(penanda[n].global_position.y - kaki_pemain().y) < 3.0 and d > 6.0 and d < 24.0 and tak_terlihat(penanda[n].global_position))
	if calon.is_empty():
		return
	var n: String = calon.pick_random()
	_datangkan(n.split("_")[1], penanda[n].global_position)


func _datangkan(r: String, p: Vector3) -> void:
	_seq += 1
	var m := _munculkan("G_%s_%d" % [r, _seq], _antre_serbu.pop_front()[0], p)
	m.pos_tahu = kaki_pemain()
	m._ganti(K3Makhluk.S.SELIDIK)


func _munculkan(n: String, jenis: String, p: Vector3) -> K3Makhluk:
	var m: K3Makhluk = K3Makhluk.buat(jenis, n, self)
	m.ruang_asal = n.split("_")[1]
	add_child(m)
	m.global_position = p + Vector3(0, 0.05, 0)
	m.rumah = p
	m.pos_tahu = p
	m.rotation.y = randf() * TAU
	if _hp_simpan.has(n):
		m.hp = _hp_simpan[n]
	musuh[n] = m
	m.tewas.connect(func(x: K3Makhluk) -> void:
		var tinggi: float = float(x.c["tinggi"])
		efek.mati_makhluk(x.global_position + Vector3(0, tinggi * 0.5, 0), clampf(tinggi / 1.8, 0.55, 1.25))
		k.s["jatuh"] = int(k.s["jatuh"]) + 1
		if D.MUSUH.has(n) or D.MUSUH_LAMA.has(n):
			k.musuh_mati(n)
		lepas_hak(x)
		_jatuhan_musuh(x))
	return m


func _urus_pemburu() -> void:
	if pemburu != null and is_instance_valid(pemburu):
		_pemburu_sepi = _pemburu_sepi + 0.2 if not boleh_kejar(pemburu) else 0.0
		if _pemburu_sepi > 18.0 and tak_terlihat(pemburu.global_position):
			_pemburu_pergi(pemburu)
		return
	if ruang == "" or ruang in D.RUANG_AMAN or bos != null:
		return
	for e: Dictionary in D.PEMBURU:
		if e["id"] in k.s["pemburu"] or not k.fakta(e["fakta"]) or Denah.sayap(ruang) != e["wilayah"]:
			continue
		var w: Array = k.terjangkau(ruang)
		for n: String in penanda:
			if not n.begins_with("S_") or not (n.split("_")[1] in e["ruang"]) or not (n.split("_")[1] in w):
				continue
			var p: Vector3 = penanda[n].global_position
			var d: float = _datar(p, kaki_pemain())
			if d < 9.0 or d > 30.0 or not tak_terlihat(p):
				continue
			_pemburu_id = e["id"]
			_pemburu_sepi = 0.0
			pemburu = K3Makhluk.buat("pemburu", "PEMBURU", self)
			pemburu.ruang_asal = n.split("_")[1]
			add_child(pemburu)
			pemburu.global_position = p + Vector3(0, 0.05, 0)
			pemburu.pos_tahu = kaki_pemain()
			pemburu._ganti(K3Makhluk.S.KEJAR)
			pemburu.pergi.connect(_pemburu_pergi)
			sfx("pemburu_lihat", p)
			sesi.toast.emit("Sesuatu yang berat berjalan ke arahmu.", "bahaya")
			return


func _pemburu_pergi(m: K3Makhluk) -> void:
	if not (_pemburu_id in k.s["pemburu"]):
		k.s["pemburu"].append(_pemburu_id)
	lepas_hak(m)
	m.queue_free()
	pemburu = null


# ================================================================== bos
func _urus_bos() -> void:
	if bos == null:
		if ruang != "M06" or k.fakta("induk_mati") or not penanda.has("T_INDUK") or _datar(kaki_pemain(), pintu["D_M01_M06"]["asal"]) < 3.0:
			return
		k.ulang_bos()
		pintu["D_M01_M06"]["paksa"] = true
		bos = Induk.new()
		bos.dunia = self
		add_child(bos)
		var t: Marker3D = penanda["T_INDUK"]
		bos.global_transform = t.global_transform
		bos.kalah.connect(_bos_kalah)
		_pasok = 12.0
		_obat = 8.0
		segarkan()
		runtime.susun_navigasi()
		sesi.toast.emit("Induk terbangun. Cangkangnya menahan peluru: buka tiga katup uap.", "bahaya")
		return
	_pasok -= 0.2
	if _pasok <= 0.0 and k.daya_tembak() < 260.0 and lepas.size() < 3:
		_pasok = 14.0
		var terbaik := ""
		var jauh := -1.0
		for n: String in penanda:
			if n.begins_with("S_M06_"):
				var d: float = _datar(penanda[n].global_position, bos.global_position)
				if d > jauh:
					jauh = d
					terbaik = n
		if terbaik != "":
			jatuhkan(penanda[terbaik].global_position, "peluru_p9", 15)
			sesi.toast.emit("Ada peluru di tepi sarang.", "info")
	_obat -= 0.2
	if _obat <= 0.0 and float(sesi.hp) < 45.0 and not k.punya("perban") and not k.punya("p3k") and lepas.size() < 4:
		_obat = [20.0, 32.0, 50.0][clampi(int(sesi.mode), 0, 2)]
		var dekat := ""
		for n: String in penanda:                    # titik tepi yang dekat pemain tetapi jauh dari Induk
			if n.begins_with("S_M06_") and _datar(penanda[n].global_position, bos.global_position) > 5.0 and (dekat == "" or _datar(penanda[n].global_position, kaki_pemain()) < _datar(penanda[dekat].global_position, kaki_pemain())):
				dekat = n
		if dekat != "":
			jatuhkan(penanda[dekat].global_position + Vector3(0.4, 0, 0), "perban", 1)
			sesi.toast.emit("Ada perban di tepi sarang.", "info")


## Anakan panggilan bos: paling banyak dua hidup bersamaan.
func panggil_anakan() -> void:
	var hidup := 0
	for m: K3Makhluk in semua_musuh():
		if m.jenis == "anakan":
			hidup += 1
	for n: String in penanda:
		if hidup >= 2:
			return
		if n.begins_with("S_M06_") and not musuh.has(n) and _datar(penanda[n].global_position, kaki_pemain()) > 5.0:
			_munculkan(n, "anakan", penanda[n].global_position)
			musuh[n]._ganti(K3Makhluk.S.KEJAR)
			hidup += 1


func _bos_kalah() -> void:
	for m: K3Makhluk in semua_musuh():
		m.mati()
	pintu["D_M01_M06"]["paksa"] = false
	k.bos_kalah()
	bos = null
	segarkan()
	sesi.toast.emit("Induk mati. Tarik tuas akumulator.", "jurnal")


# ================================================================== penunjuk arah
## Titik antara menuju sasaran di sayap lain: panel lift di sayap pemain. Vector3.INF = tuju langsung.
## Sayap tempat pemain berada menurut jalan keluarnya: gudang B05 yang dimasuki dari R05 masih bagian Karantina
## selama pintu gudangnya terkunci.
func sayap_pemain() -> String:
	if ruang == "" and k.pintu_terbuka("D_R05_B05") and sesi.keadaan_mesin("PINTU_GUDANG") == "terkunci" and ancaman.ruang_di(kaki_pemain()) == "B05":
		return "R"
	return Denah.sayap(ruang)


## Dek C dan Dek Mesin setinggi: sesudah palangnya bebas, jalan kaki lebih dekat daripada lift.
const BAWAH := "D_M01_C01"


func jalur_bawah(tuju: String) -> bool:
	var w: String = sayap_pemain()
	return k.palang_bebas(BAWAH) and ((w == "M" and tuju == "") or (w == "" and tuju == "M" and kaki_pemain().y < -10.0))


func lewat_lift(sasaran_sayap: String) -> Vector3:
	var w: String = sayap_pemain()
	if w == sasaran_sayap or (w in ["", "H"] and sasaran_sayap in ["", "H"]):
		return Vector3.INF
	if jalur_bawah(sasaran_sayap):
		return Vector3.INF if k.pintu_terbuka(BAWAH) else muka_pintu(BAWAH, [])
	var l := "LFH" if w in ["", "H"] else "LF" + w
	if not k.lantai_boleh(l) or not penanda.has("K_LIFT_" + l):
		return Vector3.INF
	return _v3(penanda["K_LIFT_" + l], "stand", penanda["K_LIFT_" + l].global_position)


func sasaran(tid: String) -> Vector3:
	var n: String = D.TUJUAN[tid][3]
	var t: Vector3 = lewat_lift(Denah.sayap(str(D.TUJUAN[tid][1])))
	if t != Vector3.INF:
		return t
	if tid in ["K18", "K19", "K20"]:
		var w: String = {"K18": "H", "K19": "R", "K20": "M"}[tid]
		var dekat := Vector3.INF
		for x: String in k.sarang_sisa(w):
			var p: Vector3 = penanda[D.SARANG[x]].global_position
			if dekat == Vector3.INF or _datar(p, kaki_pemain()) < _datar(dekat, kaki_pemain()):
				dekat = p
		return dekat
	var hadang := pintu_hadang(str(D.TUJUAN[tid][1]))
	if hadang != "":
		return muka_pintu(hadang, k.terjangkau(_ruang_penuh(kaki_pemain())))
	if tid == "K06":
		n = _terdekat(penanda.keys().filter(func(x: String) -> bool: return x.begins_with("K_KATUP") and not stasiun_selesai(x)), n)
	elif tid == "K15" and bos != null:
		n = _terdekat(penanda.keys().filter(func(x: String) -> bool: return x.begins_with("K_UAP") and not stasiun_selesai(x)), n)
	return _v3(penanda[n], "stand", penanda[n].global_position) if penanda.has(n) else Vector3.INF


## Titik berdiri di depan pintu, di sisi yang bisa dicapai pemain. Dari dekat mengikuti sisi tempat ia berdiri.
func muka_pintu(n: String, capai: Array) -> Vector3:
	var r: Dictionary = pintu[n]
	var d: Dictionary = D.PINTU[n]
	var v: Vector3 = kaki_pemain() - (r["asal"] as Vector3)
	var s: float = -1.0 if v.dot(r["normal"]) < 0.0 else 1.0
	if v.length() > 2.0:
		if not r.has("plus"):
			r["plus"] = _sisi_ruang(d, r["asal"] + r["normal"] * 0.7)
		var minus: String = d["b"] if r["plus"] == d["a"] else d["a"]
		if (r["plus"] in capai) != (minus in capai):
			s = 1.0 if r["plus"] in capai else -1.0
		elif (Denah.sayap(r["plus"]) == "") != (Denah.sayap(minus) == ""):      # pintu antara dek lama dan sayap: pilih sisi pemain
			s = 1.0 if (Denah.sayap(r["plus"]) == "") == (sayap_pemain() == "") else -1.0
	return r["asal"] + r["normal"] * s * 0.7


## Pintu tertutup pertama pada jalan termudah ke ruang tujuan ("" bila jalan sudah terbuka). Jejak cahaya berhenti di sana.
func pintu_hadang(tuju: String) -> String:
	var dari: String = _ruang_penuh(kaki_pemain())
	if dari == tuju or dari == "":
		return ""
	var biaya := {dari: 0}
	var lewat := {dari: ""}                                 # pintu tertutup pertama menuju ruang ini
	var antre: Array = [dari]
	while not antre.is_empty():
		antre.sort_custom(func(a: String, b: String) -> bool: return biaya[a] < biaya[b])
		var r: String = antre.pop_front()
		for n: String in D.PINTU:
			var p: Dictionary = D.PINTU[n]
			if not pintu.has(n) or not (r in [p["a"], p["b"]]):
				continue
			var ke: String = p["b"] if r == p["a"] else p["a"]
			var buka: bool = k.pintu_terbuka(n)
			var bisa: bool = buka or (p["cara"] == "kunci" and k.punya(p["kunci"])) or (p["cara"] == "palang" and k.sisi_palang(n, r) and k.palang_bebas(n))
			var b: int = biaya[r] + (1 if buka else (2 if bisa else 100))
			if not biaya.has(ke) or b < biaya[ke]:
				biaya[ke] = b
				lewat[ke] = lewat[r] if lewat[r] != "" or buka else n
				antre.append(ke)
	return lewat.get(tuju, "")


func _terdekat(a: Array, bawaan: String) -> String:
	for n: String in a:
		if bawaan not in a or _datar(penanda[n].global_position, kaki_pemain()) < _datar(penanda[bawaan].global_position, kaki_pemain()):
			bawaan = n
	return bawaan
