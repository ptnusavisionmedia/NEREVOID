extends Node
## Pemain otomatis NV2 (alat uji): menjalankan main_v2.tscn pada peta kanonik dan menggerakkan pemain nyata (player_v2.gd,
## kapsul fisika) lewat InputMap yang sama seperti papan ketik: aksi "maju", "interaksi", tombol angka menu. Sasaran jalan
## dihitung dari navmesh dunia (NavigationServer). Tidak memanggil sesi untuk MENGUBAH status; sesi hanya dibaca untuk memeriksa hasil.
## Dipakai playtest_v2.gd dan perf_v2.gd.

signal baris(teks: String)

var main: Node = null
var sesi: NV2Session = null
var pemain: CharacterBody3D = null
var ida: Node = null
var hub: Node = null
var rt: Node = null
var hud: Node = null
var ancaman: Node = null
var tree_: SceneTree = null
var skala: float = 4.0
var log_baris: Array[String] = []
var gagal_langkah: Array = []
var jumlah_mati: int = 0
var jumlah_muat: int = 0
var langkah_selesai: Array = []         # [{titik, aksi, ok, alasan, waktu}]
var waktu_bab: Dictionary = {}          # bab -> detik permainan
var _bab_lalu: String = ""
var _t_bab0: float = 0.0
var kecepatan_lari: bool = false
var mati_flag: bool = false
var trace: bool = OS.get_environment("NV2_TRACE") == "1"
var batas_walk: float = 120.0           # detik permainan per segmen jalan


func catat(t: String) -> void:
	log_baris.append(t)
	print(t)
	baris.emit(t)


func frames(n: int) -> void:
	## menunggu n langkah fisika; tetap mengelak bila makhluk berancang (pemain nyata tidak diam saat diserang)
	var bergerak_elak: bool = false
	for i in n:
		if pemain != null and is_instance_valid(pemain) and not mati_flag:
			var e: Vector3 = arah_elak()
			if e != Vector3.ZERO:
				bergerak_elak = true
				jumlah_elak += 1
				gerak_dunia(e, true)
			elif bergerak_elak:
				bergerak_elak = false
				for a in ["maju", "mundur", "kiri", "kanan", "lari"]:
					Input.action_release(a)
			rawat_diri(1.0 / 60.0)
		await tree_.physics_frame
	if bergerak_elak:
		for a in ["maju", "mundur", "kiri", "kanan", "lari"]:
			Input.action_release(a)


func detik(t: float) -> void:
	## detik PERMAINAN (waktu nyata dibagi skala)
	await frames(int(ceil(t * 60.0)))


func set_skala(s: float) -> void:
	skala = s
	Engine.time_scale = s
	Engine.physics_ticks_per_second = int(60.0 * s)
	Engine.max_physics_steps_per_frame = int(8 * maxf(1.0, s))


func bangun(mode: int, opsi: Dictionary = {}) -> void:
	tree_ = get_tree()
	tree_.root.size = Vector2i(1280, 720)       # mode --script headless memberi jendela 64x64; pakai ukuran layar nyata
	if main != null and is_instance_valid(main):
		main.queue_free()
		await frames(3)
	var ps: PackedScene = load("res://scenes/nv2/main_v2.tscn")
	main = ps.instantiate()
	main.tanpa_menu = true
	main.peta_path = str(opsi.get("peta", "res://scenes/levels/nadir_v2/stasiun_nadir.tscn"))
	main.tunda_pulih = float(opsi.get("tunda_pulih", 0.8))
	tree_.root.add_child(main)
	main._buat_sesi()
	if bool(opsi.get("lanjut", false)):
		var r: Dictionary = main.lanjutkan()
		catat("lanjutkan: " + str(r))
	else:
		main.mulai_baru(mode)
	_ambil()
	await frames(20)
	if opsi.has("tanpa_ancaman") and bool(opsi["tanpa_ancaman"]):
		ancaman.ancaman_aktif = false
	if rt != null:
		rt.skala_waktu = float(opsi.get("skala_mech", 1.0))


func _ambil() -> void:
	sesi = main.sesi
	pemain = main.pemain
	ida = main.ida
	hub = main.hub
	rt = main.runtime
	hud = main.hud
	ancaman = main.ancaman
	if pemain != null:
		pemain._semua_input = true
	if ida != null:
		ida.pakai_input_nyata = true
		ida.tombol_uji = false
	mati_flag = false
	if sesi != null:
		if not sesi.mati.is_connected(_pada_mati):
			sesi.mati.connect(_pada_mati)
		if not sesi.dimuat.is_connected(_pada_dimuat):
			sesi.dimuat.connect(_pada_dimuat)


func _pada_mati() -> void:
	jumlah_mati += 1
	mati_flag = true
	catat("  [MATI #%d] cp=%s hp=%.0f" % [jumlah_mati, sesi.cp, sesi.hp])


func _pada_dimuat(_i: Dictionary) -> void:
	jumlah_muat += 1
	mati_flag = false
	lepas_semua()


func lepas_semua() -> void:
	if mode_sentuh:
		_stik_set(Vector2.ZERO)
	for a in ["maju", "mundur", "kiri", "kanan", "lari", "jongkok", "interaksi", "tembak"]:
		if InputMap.has_action(a):
			Input.action_release(a)


func bersih() -> void:
	lepas_semua()
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	if main != null and is_instance_valid(main):
		main.queue_free()
	main = null


# ------------------------------------------------------------------ pembantu pemain
func kaki() -> Vector3:
	return pemain.global_position - Vector3(0, 1.05, 0)


func hadap_ke(titik: Vector3, pitch_ke: Vector3 = Vector3.INF) -> void:
	var p: Vector3 = kaki()
	pemain.rotation.y = atan2(-(titik.x - p.x), -(titik.z - p.z))
	if pitch_ke != Vector3.INF:
		var mata: Vector3 = pemain.cam.global_position
		var dm: Vector3 = pitch_ke - mata
		pemain.head.rotation.x = clampf(atan2(dm.y, Vector2(dm.x, dm.z).length()), -1.3, 1.3)
	else:
		pemain.head.rotation.x = 0.0


func peta_nav() -> RID:
	return pemain.get_world_3d().navigation_map



# ------------------------------------------------------------------ reaksi bahaya (elak seperti pemain)
var elak_aktif: bool = true
var jumlah_elak: int = 0
var jumlah_perban: int = 0
var _perban_t: float = 0.0


func monster_dekat(radius: float) -> Array:
	var a: Array = []
	if ancaman == null or not is_instance_valid(ancaman):
		return a
	var p: Vector3 = kaki()
	for m in ancaman.get_children():
		if m is NV2Monster and m.state != NV2Monster.S.DEAD and m.state != NV2Monster.S.DORMANT:
			if Vector2(m.global_position.x - p.x, m.global_position.z - p.z).length() <= radius and absf(m.global_position.y - p.y) < 2.5:
				a.append(m)
	return a


## arah dunia pengelakan (Vector3.ZERO bila tak perlu)
func arah_elak() -> Vector3:
	if not elak_aktif:
		return Vector3.ZERO
	var p: Vector3 = kaki()
	for m in monster_dekat(18.0):
		var mp: Vector3 = m.global_position
		var rel: Vector3 = p - mp
		rel.y = 0.0
		if m.state == NV2Monster.S.ANCANG or m.state == NV2Monster.S.TERJANG:
			if m._melee:
				# pukulan jarak dekat: mundur menjauh
				if rel.length() < 2.4:
					return rel.normalized() if rel.length() > 0.05 else Vector3.BACK
				continue
			var d: Vector3 = m._dir
			d.y = 0.0
			if d.length() < 0.1:
				continue
			d = d.normalized()
			var sepanjang: float = rel.dot(d)
			if sepanjang < -1.0:
				continue          # sudah di belakang monster
			var lateral: Vector3 = rel - d * sepanjang
			var lebar: float = float(m.cfg.hit_r) + 0.9
			if lateral.length() < lebar:
				var sisi: Vector3 = lateral.normalized() if lateral.length() > 0.08 else d.cross(Vector3.UP)
				return sisi
	return Vector3.ZERO


## makhluk (hidup, tidak diparkir) di depan dalam 4,5 m yang hampir segaris dengan arah jalan: penutup jalan sempit
func makhluk_menutup(p: Vector3, maju: Vector3) -> Object:
	if maju == Vector3.ZERO:
		return null
	for m in monster_dekat(4.5):
		if m.parkir:
			continue
		var rel: Vector3 = m.global_position - p
		rel.y = 0.0
		var depan: float = rel.dot(maju)
		if depan < 0.2:
			continue
		var lat: Vector3 = rel - maju * depan
		if lat.length() < 1.1 and m.state in [NV2Monster.S.CHASE, NV2Monster.S.PULIH_SERANG, NV2Monster.S.SEARCH, NV2Monster.S.SELIDIK,
				NV2Monster.S.MENGAMATI, NV2Monster.S.STAGGER, NV2Monster.S.IDLE, NV2Monster.S.PATROL]:
			return m
	return null


func kapsul_bebas(pos: Vector3) -> bool:
	var ruang: PhysicsDirectSpaceState3D = pemain.get_world_3d().direct_space_state
	var kaps := CapsuleShape3D.new()
	kaps.radius = 0.45
	kaps.height = 1.8
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = kaps
	q.transform = Transform3D(Basis.IDENTITY, pos + Vector3(0, 1.0, 0))
	q.collision_mask = 1
	q.exclude = [pemain.get_rid()]
	return ruang.intersect_shape(q, 1).is_empty()


## bila makhluk berada di depan dan dekat garis jalan, kembalikan arah menyamping untuk melewatinya (Vector3.ZERO bila tak perlu)
func arah_lewati(p: Vector3, maju: Vector3) -> Vector3:
	if maju == Vector3.ZERO:
		return Vector3.ZERO
	var samping: Vector3 = maju.cross(Vector3.UP).normalized()
	for m in monster_dekat(3.2):
		var rel: Vector3 = m.global_position - p
		rel.y = 0.0
		var depan: float = rel.dot(maju)
		if depan < -0.4:
			continue
		var lat: Vector3 = rel - maju * depan
		if lat.length() > 1.7:
			continue
		var s_pref: float = -1.0 if rel.dot(samping) > 0.0 else 1.0        # menjauhi sisi tempat makhluk berada
		for sgn in [s_pref, -s_pref]:
			var tujuan: Vector3 = m.global_position + samping * float(sgn) * 1.2 + maju * 1.2
			if kapsul_bebas(Vector3(tujuan.x, p.y, tujuan.z)):
				var d: Vector3 = tujuan - p
				d.y = 0.0
				return d.normalized()
	return Vector3.ZERO


func gerak_dunia(arah: Vector3, lari_: bool) -> void:
	## ubah arah dunia menjadi tekanan tombol maju/mundur/kiri/kanan relatif badan (setara papan ketik) atau geseran stik sentuh
	var lokal: Vector3 = pemain.global_transform.basis.inverse() * arah
	lokal.y = 0.0
	var n: Vector3 = lokal.normalized() if lokal.length() > 0.01 else Vector3.ZERO
	if mode_sentuh:
		_stik_set(Vector2(n.x, n.z) * (1.0 if lari_ else 0.62) if n != Vector3.ZERO else Vector2.ZERO)
		return
	for a in ["maju", "mundur", "kiri", "kanan"]:
		Input.action_release(a)
	if n.z < -0.35:
		Input.action_press("maju")
	elif n.z > 0.35:
		Input.action_press("mundur")
	if n.x > 0.35:
		Input.action_press("kanan")
	elif n.x < -0.35:
		Input.action_press("kiri")
	if lari_:
		Input.action_press("lari")
	else:
		Input.action_release("lari")


func rawat_diri(dt: float) -> void:
	_perban_t -= dt
	if _perban_t <= 0.0 and sesi.hp < sesi.hp_max * 0.5 and sesi.perban > 0 and monster_dekat(7.0).is_empty() and not mati_flag:
		_perban_t = 2.5
		jumlah_perban += 1
		var ev := InputEventAction.new()
		ev.action = "perban"
		ev.pressed = true
		Input.parse_input_event(ev)


func jalan_ke(tujuan: Vector3, toleransi: float = 0.35, opsi: Dictionary = {}) -> Dictionary:
	## berjalan dengan input "maju" menuju titik (kaki). Mengembalikan {ok, jarak, sebab}.
	var batas: float = float(opsi.get("batas", batas_walk))
	var t0: float = Time.get_ticks_msec() / 1000.0
	var t_main: float = 0.0
	var mundur_cek: Vector3 = kaki()
	var t_cek: float = 0.0
	var macet: int = 0
	var langsung: bool = bool(opsi.get("langsung", false))
	var lari: bool = bool(opsi.get("lari", kecepatan_lari))
	var path: PackedVector3Array = PackedVector3Array()
	var idx: int = 0
	var f: int = 0
	var jeda_ct: int = 0
	var mode_t: int = 0
	var t_mode: float = 0.0
	var jejak: Array = []
	var sebab: String = ""
	var hasil_ok: bool = false
	while t_main < batas:
		if mati_flag or not pemain.alive:
			sebab = "mati"
			break
		if tree_.paused or pemain.kunci_gerak:
			jeda_ct += 1
			if jeda_ct > 90:
				# panel modal menghalangi (mis. "Progres belum tersimpan"): pemain menutupnya dengan klik, bukan menunggu selamanya
				jeda_ct = 0
				await tutup_panel_modal()
			await frames(1)
			continue
		jeda_ct = 0
		var p: Vector3 = kaki()
		var sisa_xz: float = Vector2(p.x - tujuan.x, p.z - tujuan.z).length()
		if sisa_xz <= toleransi and absf(p.y - tujuan.y) < 1.2:
			hasil_ok = true
			break
		if opsi.has("zona") and not (opsi["zona"] as Dictionary).is_empty():
			var zk: String = str(opsi["zona"]["kunci"])
			if ida.dalam_zona(opsi["zona"]) or bool(ida._auto_selesai.get(zk, false)):
				hasil_ok = true
				break
		if f % 12 == 0 or idx >= path.size():
			if langsung:
				path = PackedVector3Array([p, tujuan])
			else:
				path = NavigationServer3D.map_get_path(peta_nav(), p, tujuan, true)
				# navmesh terputus (celah di pintu yang dibake tertutup): ikuti jalur sampai ujung, lalu lurus ke sasaran
				if path.size() > 0:
					var ujung: Vector3 = path[path.size() - 1]
					if ujung.distance_to(tujuan) > 1.5 and absf(p.y - tujuan.y) < 1.5 and Vector2(p.x - tujuan.x, p.z - tujuan.z).length() < 60.0:
						var antara: Vector3 = titik_lurus_terjauh(p, tujuan, 6.0)
						if antara != Vector3.INF:
							if trace:
								catat("    . navmesh terputus ke sasaran; maju lurus ke (%.1f, %.1f)" % [antara.x, antara.z])
							path = PackedVector3Array([p, antara])
			idx = 1 if path.size() > 1 else 0
			# lewati titik yang sudah dekat
		while idx < path.size() - 1 and Vector2(p.x - path[idx].x, p.z - path[idx].z).length() < 0.45:
			idx += 1
		var wp: Vector3 = tujuan if path.size() == 0 else path[mini(idx, path.size() - 1)]
		if sisa_xz < 1.2 and absf(p.y - tujuan.y) < 1.6 and not langsung:
			wp = tujuan
		elif not langsung and path.size() > 2 and f % 6 == 0:
			# tarik tali: lompati titik jalur yang membuat berbelok/mundur bila garis lurus ke titik lebih jauh bebas bagi kapsul
			var j_terbaik: int = mini(idx, path.size() - 1)
			for j in range(mini(path.size() - 1, idx + 5), idx, -1):
				if absf(path[j].y - p.y) < 0.6 and jalur_lurus_bebas(p, path[j]):
					j_terbaik = j
					break
			idx = maxi(idx, j_terbaik)
			wp = path[mini(idx, path.size() - 1)]
		var arah: Vector3 = wp - p
		arah.y = 0.0
		if arah.length() > 0.05:
			var yaw: float = atan2(-arah.x, -arah.z)
			pemain.rotation.y = lerp_angle(pemain.rotation.y, yaw, 0.35)
		pemain.head.rotation.x = 0.0
		var elak: Vector3 = arah_elak()
		# taktik melewati makhluk yang menutup jalan sempit: mundur memancingnya keluar ke ruang lapang (mode 1),
		# elak saat berancang, lalu menyelinap lari melewatinya selagi ia pulih (mode 2)
		var tuju0: Vector3 = arah.normalized() if arah.length() > 0.05 else Vector3.ZERO
		var tutup: Object = makhluk_menutup(p, tuju0)
		if mode_t == 0 and tutup != null:
			mode_t = 1
			t_mode = 0.0
			if trace:
				catat("    . taktik: makhluk %s menutup jalan; mundur memancing" % str(tutup.id))
			await lempar_umpan(tutup)
		if mode_t == 0 and (f % 6 == 0):
			if jejak.is_empty() or jejak[jejak.size() - 1].distance_to(p) > 0.6:
				jejak.append(p)
				if jejak.size() > 40:
					jejak.pop_front()
		if mode_t > 0:
			t_mode += 1.0 / 60.0
		if elak != Vector3.ZERO:
			jumlah_elak += 1
			gerak_dunia(elak, true)
		elif mode_t == 1:
			var tm: Vector3 = jejak[maxi(0, jejak.size() - 14)] if jejak.size() > 3 else p
			var dm: Vector3 = tm - p
			dm.y = 0.0
			var pulih_dekat: bool = false
			for m in monster_dekat(5.5):
				if m.state in [NV2Monster.S.PULIH_SERANG, NV2Monster.S.STAGGER]:
					pulih_dekat = true
			if pulih_dekat or t_mode > 9.0:
				mode_t = 2
				t_mode = 0.0
			gerak_dunia(dm.normalized() if dm.length() > 0.6 else Vector3.ZERO, false)
		elif mode_t == 2:
			var tuju2: Vector3 = tuju0
			var lw: Vector3 = arah_lewati(p, tuju0)
			if lw != Vector3.ZERO:
				tuju2 = lw
			if t_mode > 4.0 or monster_dekat(7.0).is_empty():
				mode_t = 0
				jejak.clear()
			gerak_dunia(tuju2, true)
		else:
			var dekat: bool = not monster_dekat(14.0).is_empty()
			var tuju: Vector3 = tuju0
			var lewat: Vector3 = arah_lewati(p, tuju)
			if lewat != Vector3.ZERO:
				tuju = lewat
			gerak_dunia(tuju.normalized() if tuju.length() > 0.05 else Vector3.ZERO, lari or (dekat and pemain.stamina > 1.0))
		rawat_diri(1.0 / 60.0)
		await tree_.physics_frame
		f += 1
		t_main += 1.0 / 60.0
		t_cek += 1.0 / 60.0
		if trace and int(t_main * 60.0) % 60 == 0:
			catat("    . kaki=(%.1f, %.1f, %.1f) wp=(%.1f, %.1f, %.1f) path=%d idx=%d lantai=%s v=(%.1f,%.1f) kunci=%s jeda=%s elak=%s" % [p.x, p.y, p.z, wp.x, wp.y, wp.z, path.size(), idx, str(pemain.is_on_floor()), pemain.velocity.x, pemain.velocity.z, str(pemain.kunci_gerak), str(tree_.paused), str(arah_elak())])
		if t_cek >= 1.5:
			var moved: float = Vector2(p.x - mundur_cek.x, p.z - mundur_cek.z).length()
			if mode_t > 0 or not monster_dekat(6.0).is_empty() and moved < 0.25 and macet == 0 and t_main < 3.0:
				macet = 0              # menunggu/menyelinap melewati makhluk (taktik) bukan macet
				mundur_cek = p
				t_cek = 0.0
			elif moved < 0.25:
				macet += 1
				if macet >= 3 and sisa_xz < 0.9 and absf(p.y - tujuan.y) < 1.2:
					hasil_ok = true          # cukup dekat dan terhimpit benda kecil: zona interaksi bertoleransi
					break
				if macet >= 3:
					var cs: Array = []
					for i in pemain.get_slide_collision_count():
						var c: KinematicCollision3D = pemain.get_slide_collision(i)
						cs.append("%s@%s n=%s" % [str((c.get_collider() as Node).get_path()) if c.get_collider() is Node else "?", str(c.get_position()), str(c.get_normal())])
					var ms: Array = []
					for mm in monster_dekat(8.0):
						ms.append("%s[%s](%.1f,%.1f) t=%.2f cd=%.2f fisika=%s melee=%s jejak=%s" % [str(mm.id), NV2Monster.S.keys()[mm.state], mm.global_position.x, mm.global_position.z, mm._t, mm._cd, str(mm.is_physics_processing() and mm.can_process()), str(mm._melee),
							str(mm.jejak.slice(-5).map(func(j: Dictionary) -> String: return "%.1f:%s" % [j["t"], j["aksi"]]))])
					catat("  macet: tabrak " + str(cs) + " wp=" + str(path[mini(idx, path.size() - 1)] if path.size() > 0 else "-") + " idx=" + str(idx) + " makhluk=" + str(ms) + " | v=" + str(pemain.velocity) + " lantai=" + str(pemain.is_on_floor()) + " terkunci=" + str(pemain.terkunci()) + " jongkok=" + str(pemain.crouching) + " heal=" + str(pemain.healing) + " hold=" + str(pemain.hold_progress) + " maju=" + str(Input.is_action_pressed("maju")) + " yaw=" + str(snappedf(pemain.rotation.y, 0.01)))
					sebab = "macet di (%.2f, %.2f, %.2f) tujuan (%.2f, %.2f, %.2f) path=%d" % [p.x, p.y, p.z, tujuan.x, tujuan.y, tujuan.z, path.size()]
					break
				# terhimpit tepi (navmesh r 0,4 vs kapsul r 0,5): geser menyamping ke sisi yang kapsulnya muat, lalu maju lagi
				var fwd: Vector3 = (path[mini(idx, path.size() - 1)] - p) if path.size() > 0 else Vector3.ZERO
				fwd.y = 0.0
				if fwd.length() > 0.05:
					fwd = fwd.normalized()
					var samping: Vector3 = fwd.cross(Vector3.UP)
					for sgn in ([1.0, -1.0] if macet % 2 == 1 else [-1.0, 1.0]):
						if kapsul_bebas(p + samping * sgn * 0.4):
							for k_geser in 18:
								gerak_dunia((samping * sgn + fwd * 0.35).normalized(), false)
								await tree_.physics_frame
							break
				else:
					pemain.rotation.y += 0.6 * (1.0 if macet % 2 == 1 else -1.0)
			else:
				macet = 0
			mundur_cek = p
			t_cek = 0.0
	for a in ["maju", "mundur", "kiri", "kanan", "lari"]:
		Input.action_release(a)
	if not hasil_ok and sebab == "":
		sebab = "waktu habis"
	return {"ok": hasil_ok, "sebab": sebab, "sisa": Vector2(kaki().x - tujuan.x, kaki().z - tujuan.z).length()}


## titik terjauh (maks `maks_m`) pada garis lurus dari `dari` ke `ke` yang masih bebas bagi kapsul; INF bila tak ada kemajuan
func titik_lurus_terjauh(dari: Vector3, ke: Vector3, maks_m: float) -> Vector3:
	var arah: Vector3 = ke - dari
	arah.y = 0.0
	var panjang: float = minf(arah.length(), maks_m)
	if panjang < 0.3:
		return Vector3.INF
	arah = arah.normalized()
	var terjauh: float = 0.0
	var d: float = 0.5
	while d <= panjang + 0.001:
		var q: Vector3 = dari + arah * d
		if not kapsul_bebas(Vector3(q.x, dari.y, q.z)):
			break
		terjauh = d
		d += 0.5
	if terjauh < 0.4:
		return Vector3.INF
	return dari + arah * terjauh


func jalur_lurus_bebas(dari: Vector3, ke: Vector3) -> bool:
	## kapsul pemain disapu lurus dari `dari` ke `ke` pada ketinggian dada: bebas bila tak ada benda padat
	var ruang: PhysicsDirectSpaceState3D = pemain.get_world_3d().direct_space_state
	var arah: Vector3 = ke - dari
	arah.y = 0.0
	var panjang: float = arah.length()
	if panjang < 0.1:
		return true
	arah = arah / panjang
	var n: int = int(ceil(panjang / 0.5))
	var kaps := CapsuleShape3D.new()
	kaps.radius = 0.45
	kaps.height = 1.8
	for i in range(1, n + 1):
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = kaps
		q.transform = Transform3D(Basis.IDENTITY, dari + arah * minf(panjang, 0.5 * i) + Vector3(0, 1.15, 0))
		q.collision_mask = 1
		q.exclude = [pemain.get_rid()]
		if not ruang.intersect_shape(q, 1).is_empty():
			return false
	return true


func zona(kunci: String) -> Dictionary:
	return ida.zona.get(kunci, {})


func fokus_ok(titik: String) -> bool:
	return ida.fokus_titik() == titik


func tekan_interaksi(frame_tekan: int = 3) -> void:
	if mode_sentuh:
		await _sentuh_tombol("interaksi", frame_tekan)
		return
	Input.action_press("interaksi")
	await frames(frame_tekan)
	Input.action_release("interaksi")
	await frames(2)


func tahan_interaksi(detik_tahan: float) -> void:
	if mode_sentuh:
		await _sentuh_tombol("interaksi", int((detik_tahan + 0.25) * 60.0))
		return
	Input.action_press("interaksi")
	await detik(detik_tahan + 0.25)
	Input.action_release("interaksi")
	await frames(3)


func tekan_angka(n: int) -> void:
	if mode_sentuh:
		var tb: Button = null
		for b in ida._menu_layer.find_children("*", "Button", true, false):
			if (b as Button).text.begins_with("%d " % n):
				tb = b
		if tb != null:
			# jari menggulir daftar sampai tombol terlihat, lalu mengetuk
			var gl: Node = tb.find_parent("Gulir")
			if gl is ScrollContainer:
				(gl as ScrollContainer).ensure_control_visible(tb)
				await frames(3)
				await tree_.process_frame
			await klik(tb)
		return
	var ev := InputEventKey.new()
	ev.keycode = KEY_1 + (n - 1)
	ev.physical_keycode = ev.keycode
	ev.pressed = true
	Input.parse_input_event(ev)
	await tree_.process_frame
	await tree_.process_frame
	var ev2 := InputEventKey.new()
	ev2.keycode = ev.keycode
	ev2.physical_keycode = ev.keycode
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await tree_.process_frame
	await frames(2)


func tunggu_permintaan(n0: int, maks_frame: int = 120) -> bool:
	## menunggu sampai dunia benar-benar mengirim permintaan baru ke sesi
	var i: int = 0
	while ida.jumlah_permintaan <= n0 and i < maks_frame:
		await frames(1)
		i += 1
	return ida.jumlah_permintaan > n0


func bab_sekarang() -> String:
	var t: Dictionary = sesi.tujuan()
	return str(t.get("bab", ""))


func catat_bab() -> void:
	var b: String = bab_sekarang()
	var waktu: float = float(Time.get_ticks_msec()) / 1000.0
	if b != _bab_lalu:
		_bab_lalu = b
	waktu_bab[b] = 0.0


## Berjalan ke `stand` titik, menghadap `look`, memastikan fokus. Mengembalikan {ok, sebab}.
func menuju_titik(kunci: String, opsi: Dictionary = {}) -> Dictionary:
	var z: Dictionary = zona(kunci)
	if z.is_empty():
		return {"ok": false, "sebab": "zona %s tak ada" % kunci}
	var st: Vector3 = z["stand"]
	var opsi2: Dictionary = opsi.duplicate()
	if str(z["titik"]) in ida.OTOMATIS:
		opsi2["zona"] = z          # titik otomatis: cukup memasuki zona (seperti pemain nyata)
	opsi = opsi2
	# titik antara (nama penanda atau Vector3), dilalui lurus: untuk celah navmesh yang dibake dalam keadaan pintu tertutup
	for v in opsi.get("via", []):
		if opsi.has("zona") and bool(ida._auto_selesai.get(str(opsi["zona"]["kunci"]), false)):
			break
		var vp: Vector3 = v if v is Vector3 else (hub.marker(str(v)).global_position if hub.marker(str(v)) != null else Vector3.INF)
		if vp == Vector3.INF:
			return {"ok": false, "sebab": "via %s tak ada" % str(v)}
		var rv: Dictionary = await jalan_ke(vp, 0.5, opsi)
		if not bool(rv["ok"]):
			var rv2: Dictionary = await jalan_ke(vp, 0.5, {"langsung": true, "batas": 20.0})
			if not bool(rv2["ok"]):
				return rv2
	var r: Dictionary = await jalan_ke(st, float(opsi.get("tol", 0.3)), opsi)
	if not bool(r["ok"]):
		return r
	# putar kamera ke sasaran (setara menggerakkan mouse)
	hadap_ke(z["look"], z["look"])
	await frames(4)
	return {"ok": true, "sebab": ""}


## Satu langkah rute: titik (kunci zona), aksi ("" = bawaan), opsi.
func langkah(titik: String, aksi: String = "", opsi: Dictionary = {}) -> Dictionary:
	var kunci: String = str(opsi.get("kunci", titik))
	var tmulai: float = sesi.S.get("waktu_total", 0.0) if sesi.S.has("waktu_total") else 0.0
	var r: Dictionary = await menuju_titik(kunci, opsi)
	if not bool(r["ok"]):
		var msg: String = "GAGAL JALAN %s/%s: %s" % [titik, aksi, str(r["sebab"])]
		catat(msg)
		return {"ok": false, "sebab": str(r["sebab"]), "tahap": "jalan"}
	var z: Dictionary = zona(kunci)
	var otomatis: bool = titik in ida.OTOMATIS
	var n0: int = ida.jumlah_permintaan
	var hasil: Dictionary = {}
	if otomatis:
		# zona otomatis berjalan saat memasuki; aksi non-bawaan lewat jalur aktifkan dunia yang sama
		await frames(8)
		if aksi != "" and aksi != ida.aksi_bawaan(titik):
			await frames(20)
			hasil = ida.aktifkan(z, aksi)
		else:
			hasil = ida.hasil_terakhir
		await frames(4)
	else:
		if not fokus_ok(titik):
			# coba geser kecil
			for dx in [Vector2(0.15, 0), Vector2(-0.15, 0), Vector2(0, 0.15), Vector2(0, -0.15)]:
				var kk: Vector3 = (z["stand"] as Vector3) + Vector3(dx.x, 0, dx.y)
				await jalan_ke(kk, 0.1, {"langsung": true, "batas": 3.0})
				hadap_ke(z["look"], z["look"])
				await frames(3)
				if fokus_ok(titik):
					break
		if not fokus_ok(titik):
			catat("GAGAL FOKUS %s (fokus=%s) kaki=%s" % [titik, ida.fokus_titik(), str(kaki())])
			return {"ok": false, "sebab": "tak fokus: " + ida.fokus_titik(), "tahap": "fokus"}
		await frames(int(ceil(ida.JEDA_MIN * 60.0)) + 2)
		# bidikan bisa bergeser selama menunggu (mengelak, getar kamera): bidik ulang sebelum menekan
		for ulang_bidik in 4:
			if fokus_ok(titik):
				break
			hadap_ke(z["look"], z["look"])
			await frames(4)
		var ht: float = float(ida.TAHAN.get(titik, 0.0))
		if ida.perlu_menu(titik):
			await tekan_interaksi()
			if not ida.menu_terbuka:
				catat("  GAGAL MENU %s/%s: menu tidak terbuka (fokus=%s hp=%.0f paused=%s)" % [titik, aksi, ida.fokus_titik(), sesi.hp, str(tree_.paused)])
				return {"ok": false, "sebab": "menu tidak terbuka", "tahap": "menu"}
			var a_eff: String = aksi if aksi != "" else ida.aksi_bawaan(titik)
			var i: int = ida._menu_aksi.find(a_eff)
			if i < 0:
				ida.tutup_menu()
				catat("  GAGAL MENU %s: aksi %s tak ada di %s" % [titik, a_eff, str(ida._menu_aksi)])
				return {"ok": false, "sebab": "aksi %s tak ada di menu %s" % [a_eff, str(ida._menu_aksi)], "tahap": "menu"}
			await tekan_angka(i + 1)
		elif ht > 0.0:
			await tahan_interaksi(ht)
		else:
			await tekan_interaksi()
		await tunggu_permintaan(n0)
		await frames(3)
		hasil = ida.hasil_terakhir
	var ok: bool = bool(hasil.get("ok", false)) and ida.jumlah_permintaan > n0 or (otomatis and bool(hasil.get("ok", false)))
	var rec: Dictionary = {"titik": titik, "aksi": aksi, "ok": ok, "alasan": str(hasil.get("alasan", "")), "umpan": str(hasil.get("umpan", "")),
		"diterapkan": bool(hasil.get("diterapkan", false)), "tujuan": sesi.tujuan_id, "cp": sesi.cp, "kondisi": sesi.kondisi}
	langkah_selesai.append(rec)
	catat("  %s %-14s %-16s %s  -> T=%s CP=%s k=%d%s" % ["OK " if ok else "TOLAK", titik, aksi, str(hasil.get("umpan", hasil.get("alasan", "")))
		.substr(0, 60), sesi.tujuan_id, sesi.cp, sesi.kondisi, "" if bool(rec["diterapkan"]) else " (tdk diterapkan)"])
	return {"ok": ok, "hasil": hasil, "tahap": "selesai"}


# ------------------------------------------------------------------ antarmuka (klik mouse sintetis)
func tunggu_nyata(detik_nyata: float) -> void:
	await tree_.create_timer(detik_nyata, true, false, true).timeout


func klik(c: Control) -> void:
	## klik kiri sungguhan pada pusat kontrol: gerak mouse, tekan, lepas (jalur masukan GUI yang sama dengan pemain)
	# koordinat kanvas -> piksel jendela (stretch canvas_items): kebalikan transformasi akhir viewport; dihitung SEKALI (kontrol bisa dibebaskan oleh klik)
	var pos: Vector2 = c.get_viewport().get_final_transform() * c.get_global_rect().get_center()
	if mode_sentuh:
		# sentuhan nyata pada kontrol GUI; Godot headless tidak meniru klik mouse dari sentuhan seperti di perangkat, jadi klik ditambahkan
		await _sentuh_ketuk(c.get_viewport().get_final_transform() * c.get_global_rect().get_center())
		if not is_instance_valid(c) or not c.is_inside_tree():
			return
	var mm := InputEventMouseMotion.new()
	mm.position = pos
	mm.global_position = pos
	Input.parse_input_event(mm)
	await tree_.process_frame
	var d := InputEventMouseButton.new()
	d.button_index = MOUSE_BUTTON_LEFT
	d.position = pos
	d.global_position = pos
	d.pressed = true
	d.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(d)
	await tree_.process_frame
	await tree_.process_frame
	var u := InputEventMouseButton.new()
	u.button_index = MOUSE_BUTTON_LEFT
	u.position = pos
	u.global_position = pos
	u.pressed = false
	Input.parse_input_event(u)
	await tree_.process_frame
	await tree_.process_frame


func cari_tombol(akar: Node, nama: String) -> Button:
	var n: Node = akar.find_child(nama, true, false)
	return n as Button if n is Button else null


func cari_tombol_teks(akar: Node, teks: String) -> Button:
	for b in akar.find_children("*", "Button", true, false):
		if (b as Button).text.contains(teks) and (b as Button).is_visible_in_tree():
			return b
	return null


func _modal() -> Node:
	return hud._modal_root


## Keputusan akhir lewat UI: E01 satu langkah, E02 dua langkah. Menunggu panel dari sinyal sesi, klik tombol sungguhan.
func konfirmasi_akhir(jenis: String) -> bool:
	var n: int = 0
	while not hud.ada_panel("keputusan") and n < 300:
		await frames(2)
		n += 2
	if not hud.ada_panel("keputusan"):
		catat("GAGAL konfirmasi: panel keputusan tidak muncul (dialog=%s)" % sesi.dialog_aktif())
		return false
	await tunggu_nyata(0.7)
	if jenis == "E02":
		var l: Button = cari_tombol(_modal(), "lanjut")
		if l == null:
			return false
		await klik(l)
		await tunggu_nyata(0.7)
	var ok: Button = cari_tombol(_modal(), "ok")
	if ok == null:
		catat("GAGAL konfirmasi: tombol ok tak ada")
		return false
	await klik(ok)
	await frames(10)
	if str(sesi.S["akhir"]) == "":
		catat("  klik mouse tidak mengonfirmasi (rect=%s, panel=%s, jeda=%s); coba tombol_aman via sinyal tombol" % [str(ok.get_global_rect()), str(hud.ada_panel("keputusan")), str(tree_.paused)])
	return str(sesi.S["akhir"]) != ""


# ------------------------------------------------------------------ ringkasan
func ringkas_ancaman() -> String:
	if ancaman == null or not is_instance_valid(ancaman):
		return "tanpa ancaman"
	var hadir: Array = []
	var pernah: int = 0
	for sid in ancaman.slots.keys():
		var sl: Dictionary = ancaman.slots[sid]
		if bool(sl.get("pernah_hadir", false)):
			pernah += 1
			hadir.append(str(sid))
	var st: Dictionary = ancaman.statistik()
	return "slot pernah hadir %d %s; maks aktif %d, maks kejar %d, maks kontak %d, pelanggaran kontak %d; kerusakan %d kali; status sesi %s" % [
		pernah, str(hadir), int(st.get("maks_aktif", 0)), int(st.get("maks_kejar", 0)), int(st.get("maks_kontak", 0)),
		int(st.get("pelanggaran_kontak", 0)), ancaman.kerusakan_log.size(), str(sesi.S["slot"])]


## Tujuan T01..T34 yang pernah menjadi tujuan aktif, dicatat dari sinyal sesi.
var tujuan_terlihat: Dictionary = {}
var jurnal_terbuka: Array = []
var waktu_per_bab: Dictionary = {}       # bab -> detik permainan (dari jam sesi sendiri)
var _bab_t0: float = 0.0
var _bab_kini: String = ""
var _jam: float = 0.0


func pasang_pencatat() -> void:
	waktu_per_bab = {}
	tujuan_terlihat = {}
	jurnal_terbuka = []
	_bab_kini = ""
	_bab_t0 = _jam
	if not sesi.tujuan_berubah.is_connected(_catat_tujuan):
		sesi.tujuan_berubah.connect(_catat_tujuan)
	if not sesi.jurnal_bertambah.is_connected(_catat_jurnal):
		sesi.jurnal_bertambah.connect(_catat_jurnal)
	_catat_tujuan(sesi.tujuan())
	for j in sesi.S["jurnal"]:
		_catat_jurnal(str(j))


func _catat_tujuan(t: Dictionary) -> void:
	var id: String = str(t.get("id", ""))
	if id != "":
		tujuan_terlihat[id] = true
	var bab: String = str(t.get("bab", ""))
	if bab != _bab_kini:
		if _bab_kini != "":
			waktu_per_bab[_bab_kini] = float(waktu_per_bab.get(_bab_kini, 0.0)) + (_jam - _bab_t0)
		_bab_kini = bab
		_bab_t0 = _jam


func _catat_jurnal(id: String) -> void:
	if not (id in jurnal_terbuka):
		jurnal_terbuka.append(id)


func tutup_bab() -> void:
	if _bab_kini != "":
		waktu_per_bab[_bab_kini] = float(waktu_per_bab.get(_bab_kini, 0.0)) + (_jam - _bab_t0)
		_bab_t0 = _jam


func _physics_process(delta: float) -> void:
	if not tree_.paused:
		_jam += delta


# ------------------------------------------------------------------ semburan uap C01 (jalur bawah) dan dialog
func lintas_uap_dan_tuas() -> bool:
	var m1: Marker3D = hub.marker("ST_C01_CERUK_UAP_1")
	var m2: Marker3D = hub.marker("ST_C01_CERUK_UAP_2")
	var m3: Marker3D = hub.marker("ST_C01_CERUK_UAP_3")
	if m1 == null or m2 == null or m3 == null:
		catat("GAGAL uap: penanda ceruk tak ada")
		return false
	var titik: Array = [m1.global_position, m2.global_position, m3.global_position]
	var r: Dictionary = await jalan_ke(titik[0], 0.45)
	if not bool(r["ok"]):
		return mati_flag
	# tunggu siklus uap aktif (tekanan tertahan); lalu lompat antar ceruk saat celah bersih cukup lama
	var n: int = 0
	while not rt.uap_aktif() and n < 60 * 40:
		await frames(10)
		n += 10
	for i in 2:
		var panjang: float = (titik[i] as Vector3).distance_to(titik[i + 1])
		var perlu: float = panjang / 3.0 + 0.9
		var w: int = 0
		while rt.uap_aktif() and rt.uap_bersih_sisa(i) < perlu and w < 60 * 60:
			await frames(2)
			w += 2
		var rr: Dictionary = await jalan_ke(titik[i + 1], 0.4, {"langsung": true, "batas": 12.0})
		if mati_flag:
			return true
		if not bool(rr["ok"]):
			# terkena uap: kembali ke bibir aman terakhir -> ulangi dari ceruk sebelumnya
			catat("  uap: lompatan %d gagal (%s); ulangi" % [i, str(rr["sebab"])])
			return false
	var r2: Dictionary = await langkah("C01_LEPAS", "tuas", {"kunci": "C01_LEPAS_ALT"})
	return bool(r2.get("ok", false)) or mati_flag


func batal_dialog() -> bool:
	var n: int = 0
	while not hud.ada_panel("keputusan") and n < 300:
		await frames(2)
		n += 2
	if not hud.ada_panel("keputusan"):
		catat("GAGAL batal_dialog: panel keputusan tidak ada")
		return false
	await tunggu_nyata(0.6)
	var b: Button = cari_tombol(_modal(), "batal")
	if b == null:
		return false
	await klik(b)
	await frames(10)
	var ok: bool = sesi.dialog_aktif() == "" and not hud.ada_panel("keputusan") and str(sesi.S["akhir"]) == ""
	catat("  batal dialog: dialog='%s' akhir='%s' jeda=%s" % [sesi.dialog_aktif(), str(sesi.S["akhir"]), str(tree_.paused)])
	return ok


## Mundur ke titik aman terakhir (posisi pulih/CP), menunggu makhluk kehilangan minat dan kembali berpatroli, lalu pulihkan HP.
func mundur_aman(tunggu_dtk: float = 9.0) -> void:
	var cpd: Dictionary = hub.titik_cp(str(sesi.cp))
	var tujuan: Vector3 = cpd["pos"] if not cpd.is_empty() else kaki()
	if str(sesi.cp) == "CP8":
		tujuan = kaki()
	catat("  taktik: mundur ke titik aman %s lalu menunggu %.0f dtk" % [str(tujuan), tunggu_dtk])
	await jalan_ke(tujuan, 0.8, {"batas": 40.0, "lari": true})
	var t: float = 0.0
	while t < tunggu_dtk and not mati_flag:
		await frames(15)
		t += 0.25
		if monster_dekat(14.0).is_empty() and t > 4.0:
			break


# ------------------------------------------------------------------ kontrol sentuh disimulasikan (InputEventScreenTouch/Drag)
var mode_sentuh: bool = false
var _stik_turun: bool = false
var jumlah_sentuhan: int = 0
const STIK_ASAL := Vector2(170.0, 470.0)       # koordinat kanvas, sisi kiri layar


func _jendela(p: Vector2) -> Vector2:
	return tree_.root.get_final_transform() * p


func _ev_sentuh(idx: int, pos_kanvas: Vector2, turun: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.index = idx
	t.position = _jendela(pos_kanvas)
	t.pressed = turun
	Input.parse_input_event(t)
	jumlah_sentuhan += 1


func _ev_seret(idx: int, pos_kanvas: Vector2, rel: Vector2) -> void:
	var d := InputEventScreenDrag.new()
	d.index = idx
	d.position = _jendela(pos_kanvas)
	d.relative = rel
	Input.parse_input_event(d)


func _stik_set(vec: Vector2) -> void:
	var touch: Node = hud.touch
	if touch == null:
		return
	if vec.length() < 0.02:
		if _stik_turun:
			_ev_sentuh(0, STIK_ASAL, false)
			_stik_turun = false
		return
	var r: float = touch.stick_radius()
	if not _stik_turun:
		_ev_sentuh(0, STIK_ASAL, true)
		_stik_turun = true
	var tujuan: Vector2 = STIK_ASAL + vec.limit_length(1.0) * r
	_ev_seret(0, tujuan, Vector2.ZERO)


func _sentuh_tombol(id: String, frame_tekan: int) -> void:
	var touch: Node = hud.touch
	var pos: Vector2 = Vector2.INF
	for b in touch._btns:
		if str(b["id"]) == id and touch.btn_visible(b):
			pos = touch.btn_center(b)
	if pos == Vector2.INF:
		# tombol belum tampil (belum ada fokus): bidikan belum sampai; tidak ada sentuhan sah
		await frames(2)
		return
	_ev_sentuh(1, pos, true)
	await frames(frame_tekan)
	_ev_sentuh(1, pos, false)
	await frames(2)


func _sentuh_ketuk(pos_kanvas: Vector2) -> void:
	## ketukan jari pada kontrol GUI (Godot meniru klik mouse dari sentuhan)
	_ev_sentuh(2, tree_.root.get_final_transform().affine_inverse() * pos_kanvas, true)
	await tree_.process_frame
	await tree_.process_frame
	_ev_sentuh(2, tree_.root.get_final_transform().affine_inverse() * pos_kanvas, false)
	await tree_.process_frame
	await tree_.process_frame


## Tutup panel modal teratas lewat tombol Tutup (klik nyata). Panel keputusan akhir tidak ditutup di sini.
func tutup_panel_modal() -> void:
	var nama: String = hud.panel_atas()
	if nama == "" or nama == "keputusan" or nama == "akhir":
		return
	catat("  modal terbuka (%s): pemain menutupnya" % nama)
	var b: Button = cari_tombol_teks(_modal(), "Tutup")
	if b == null:
		b = cari_tombol_teks(_modal(), "Batal")
	if b != null:
		await klik(b)
	else:
		hud.tutup_atas()
	await frames(5)


var jumlah_kaleng: int = 0


## Lempar kaleng (aksi "lempar", G) ke belakang makhluk penutup jalan sehingga ia menyelidiki bunyi dan membuka celah.
func lempar_umpan(m: Object) -> void:
	if pemain == null or not pemain.alive or float(pemain._throw_cd) > 0.0:
		return
	var p: Vector3 = kaki()
	var ke: Vector3 = (m.global_position + (m.global_position - p).normalized() * 4.0) - p
	ke.y = 0.0
	if ke.length() < 0.5:
		return
	pemain.rotation.y = atan2(-ke.x, -ke.z)
	pemain.head.rotation.x = 0.30
	await frames(3)
	var ev := InputEventAction.new()
	ev.action = "lempar"
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(3)
	pemain.head.rotation.x = 0.0
	jumlah_kaleng += 1
	catat("  kaleng dilempar untuk memancing %s: %s" % [str(m.id), str(pemain.terakhir_lempar)])
