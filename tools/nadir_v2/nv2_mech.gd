extends RefCounted
## Pembantu NV2 untuk generator Dek C (dan boleh dipakai dek lain): mekanisme `MECH_<ID>/S_<keadaan>` (KONTRAK §4),
## penanda `I_/CP/SP_/ST_` (KONTRAK §3) dan manifes `data/nv2/mech_c.json`, `data/nv2/titik_c.json`.
## Semua posisi memakai ruang dunia (simpul ruang, dek dan MECH berada pada transformasi identitas).

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Rm = preload("res://tools/nadir_v2/rooms.gd")

static var REG: Array = []        # entri manifes mekanisme
static var PTS: Dictionary = {}   # titik buatan dek ini: nama -> {stand, look, room, ...}
static var _cur: Node3D = null
static var _cur_default := ""


static func reset() -> void:
	REG.clear()
	PTS.clear()
	_cur = null


## buat simpul MECH_<id>; keadaan dibuat dengan state()
static func mech(parent: Node3D, id: String, jenis: String, room: String, states: Array, default: String, ket: String) -> Node3D:
	var m := Kit.node3d(parent, "MECH_" + id)
	var st: Array[String] = []
	for s in states:
		st.append(String(s))
	m.set_meta("states", st)
	m.set_meta("default", default)
	m.set_meta("room", room)
	m.set_meta("jenis", jenis)
	_cur = m
	_cur_default = default
	REG.append({"id": id, "jenis": jenis, "room": room, "states": states, "default": default, "node": "MECH_" + id, "keterangan": ket})
	return m


## buka keadaan: mengembalikan simpul S_<nama>; badan statik `Col` miliknya menjadi COL aktif (panggil end_state() di akhir)
static func state(m: Node3D, nm: String) -> Node3D:
	var s := Kit.node3d(m, "S_" + nm)
	Kit.begin_body(s, "Col")
	return s


static func end_state() -> void:
	Kit.end_body()


## rapikan: hanya keadaan bawaan yang tampil dan berkolisi; badan kosong dibuang
static func finish(m: Node3D) -> void:
	var def: String = m.get_meta("default")
	for c in m.get_children():
		if not String(c.name).begins_with("S_"):
			continue
		var on: bool = String(c.name) == "S_" + def
		(c as Node3D).visible = on
		for b in c.get_children():
			if b is StaticBody3D:
				if b.get_child_count() == 0:
					c.remove_child(b)
					b.free()
				else:
					(b as StaticBody3D).collision_layer = 1 if on else 0
					b.set_meta("aktif_saat", String(c.name))


## volume sapuan (Area3D) untuk cek terhalang; tidak memantau sampai runtime menyalakannya
static func sweep(parent: Node3D, nm: String, center: Vector3, size: Vector3, meta := {}) -> Area3D:
	var a := Area3D.new()
	a.name = nm
	a.collision_layer = 0
	a.collision_mask = 1
	a.monitorable = false
	a.position = center
	parent.add_child(a, true)
	a.owner = Kit.OWN
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	cs.name = "Bentuk"
	a.add_child(cs, true)
	cs.owner = Kit.OWN
	for k in meta:
		a.set_meta(k, meta[k])
	return a


## penghalang navigasi bernama NavBlock_<keadaan> (persegi di bidang XZ)
static func navblock(m: Node3D, keadaan: String, x0: float, z0: float, x1: float, z1: float, y: float, tinggi: float) -> NavigationObstacle3D:
	var o := NavigationObstacle3D.new()
	o.name = "NavBlock_" + keadaan
	o.vertices = PackedVector3Array([Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1)])
	o.height = tinggi
	o.affect_navigation_mesh = true
	o.carve_navigation_mesh = true
	o.position = Vector3(0, y, 0)
	m.add_child(o, true)
	o.owner = Kit.OWN
	return o


# ---------------------------------------------------------------- penanda
## I_<titik>: pos = pusat benda/zona; stand = kaki pemain; look = titik bidik
static func I(nama: String, pos: Vector3, stand: Vector3, look: Vector3, room: String, radius := 1.6, extra := {}) -> void:
	var meta := {"stand": stand, "look": look, "room": room, "radius": radius}
	for k in extra:
		meta[k] = extra[k]
	_add(nama, pos, meta)


## penanda umum (CP, SP_, ST_): yaw derajat (0 = menghadap utara/-Z, +90 = barat, -90 = timur, 180 = selatan)
static func P(nama: String, pos: Vector3, yaw: float, room: String, extra := {}) -> void:
	var meta := {"room": room, "yaw": yaw}
	for k in extra:
		meta[k] = extra[k]
	_add(nama, pos, meta)


static func _add(nama: String, pos: Vector3, meta: Dictionary) -> void:
	Rm.nv2_marker(nama, pos, meta)
	var rec := {"pos": pos}
	for k in meta:
		rec[k] = meta[k]
	PTS[nama] = rec


# ---------------------------------------------------------------- manifes
static func _v(v: Vector3) -> Array:
	return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]


static func write_manifest(dir_abs: String, deck: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir_abs)
	var ms: Array = []
	for r in REG:
		ms.append(r)
	var f := FileAccess.open(dir_abs + "/mech_%s.json" % deck, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"versi": "2.2", "dek": deck.to_upper(), "mekanisme": ms}, "\t", false))
		f.close()
	var tt := {}
	var names: Array = PTS.keys()
	names.sort()
	for n in names:
		var rec: Dictionary = PTS[n]
		var o := {}
		for k in rec:
			var val = rec[k]
			if val is Vector3:
				o[k] = _v(val)
			elif val is Array:
				var a: Array = []
				for e in val:
					a.append(_v(e) if e is Vector3 else e)
				o[k] = a
			else:
				o[k] = val
		tt[n] = o
	var f2 := FileAccess.open(dir_abs + "/titik_%s.json" % deck, FileAccess.WRITE)
	if f2 != null:
		f2.store_string(JSON.stringify({"versi": "2.2", "dek": deck.to_upper(), "titik": tt}, "\t", false))
		f2.close()


# ---------------------------------------------------------------- penerapan keadaan (alat uji; runtime meniru logika yang sama)
## tampilkan hanya S_<st> pada MECH_<id>; kolisi keadaan lain dimatikan (layer 0). Mengembalikan false bila tidak ditemukan.
static func set_state(root: Node, id: String, st: String) -> bool:
	var m: Node = root.find_child("MECH_" + id, true, false)
	if m == null or m.get_node_or_null("S_" + st) == null:
		return false
	for c in m.get_children():
		if not String(c.name).begins_with("S_"):
			continue
		var on: bool = String(c.name) == "S_" + st
		(c as Node3D).visible = on
		for b in c.get_children():
			if b is CollisionObject3D:
				(b as CollisionObject3D).collision_layer = 1 if on else 0
	return true
