class_name NV2Data
extends RefCounted
## Pemuat dan validator data NV2 (jurnal, tujuan, interaksi, spawn).
## Data dibaca dari res://data/nv2/ (salinan paket, tidak bergantung pada vault).
## Teks "kondisi" / "pemicu" di JSON hanya penjelasan pengembang: TIDAK pernah dijalankan sebagai kode.

const DIR_DEFAULT := "res://data/nv2/"
const BERKAS := {
	"jurnal": "jurnal_nv2.json",
	"tujuan": "tujuan_nv2.json",
	"interaksi": "interaksi_nv2.json",
	"spawn": "spawn_nv2.json",
}
## 23 kode orientasi peta (NV2 09). A00, B06, C05 khusus pandangan/makhluk.
const KODE_RUANG: Array[String] = [
	"A00", "A01", "A02", "A03a", "A03r", "A03", "A04", "A05a", "A05", "AB",
	"B01", "B01s", "B02", "B03", "B06", "B04", "B05", "BC",
	"C01", "C02", "C03", "C04", "C05",
]
const MODE_NAMA: Array[String] = ["Cerita", "Normal", "Sulit"]
const TOTAL_MODE: Array[int] = [12, 20, 26]
const AKTIF_MODE: Array[int] = [2, 3, 4]
const KEJAR_MODE: Array[int] = [1, 2, 3]
const JENIS_MAKHLUK: Array[String] = ["Perayap", "Pendengar", "Penyelam", "Penghantam"]
## Jumlah individu per sektor per mode (NV2 15) untuk pemeriksaan silang.
const SEKTOR_JUMLAH := {
	"A03": [1, 2, 3], "A05a": [1, 3, 4], "B01": [3, 5, 6],
	"B03": [3, 5, 7], "B05": [2, 3, 3], "C03": [2, 2, 3],
}

static var _cache: Dictionary = {}


## Muat keempat berkas. Hasil: {jurnal, tujuan, interaksi, spawn, galat, dir, idx}.
## Hanya direktori default yang di-cache; direktori lain (uji data cacat) selalu dibaca baru.
static func muat(dir: String = DIR_DEFAULT, paksa: bool = false) -> Dictionary:
	if dir == DIR_DEFAULT and not paksa and not _cache.is_empty():
		return _cache
	var d: Dictionary = {"jurnal": [], "tujuan": [], "interaksi": [], "spawn": {}, "galat": [], "dir": dir}
	var galat: Array = d["galat"]
	var j: Variant = _baca_json(dir, BERKAS["jurnal"], galat)
	if j is Dictionary and (j as Dictionary).get("entri") is Array:
		d["jurnal"] = (j as Dictionary)["entri"]
	elif j != null:
		galat.append("[%s] kunci 'entri' tidak ada atau bukan daftar" % BERKAS["jurnal"])
	var t: Variant = _baca_json(dir, BERKAS["tujuan"], galat)
	if t is Dictionary and (t as Dictionary).get("tujuan") is Array:
		d["tujuan"] = (t as Dictionary)["tujuan"]
	elif t != null:
		galat.append("[%s] kunci 'tujuan' tidak ada atau bukan daftar" % BERKAS["tujuan"])
	var i: Variant = _baca_json(dir, BERKAS["interaksi"], galat)
	if i is Dictionary and (i as Dictionary).get("interaksi") is Array:
		d["interaksi"] = (i as Dictionary)["interaksi"]
	elif i != null:
		galat.append("[%s] kunci 'interaksi' tidak ada atau bukan daftar" % BERKAS["interaksi"])
	var s: Variant = _baca_json(dir, BERKAS["spawn"], galat)
	if s is Dictionary:
		d["spawn"] = s
	elif s != null:
		galat.append("[%s] isi bukan objek" % BERKAS["spawn"])
	d["idx"] = _indeks(d)
	if dir == DIR_DEFAULT:
		_cache = d
	return d


static func _baca_json(dir: String, nama: String, galat: Array) -> Variant:
	var p: String = dir.path_join(nama)
	if not FileAccess.file_exists(p):
		galat.append("[%s] berkas tidak ditemukan di %s" % [nama, dir])
		return null
	var teks: String = FileAccess.get_file_as_string(p)
	if teks.is_empty():
		galat.append("[%s] berkas kosong atau tak terbaca" % nama)
		return null
	var h: Variant = JSON.parse_string(teks)
	if h == null:
		galat.append("[%s] JSON tidak valid" % nama)
		return null
	return h


## Indeks per ID. Toleran terhadap data cacat (ID ganda: kemunculan pertama dipakai).
static func _indeks(d: Dictionary) -> Dictionary:
	var idx: Dictionary = {"jurnal": {}, "tujuan": {}, "interaksi": {}, "titik": {}, "slot": {}}
	for e in d["jurnal"]:
		if e is Dictionary and e.has("id") and not (idx["jurnal"] as Dictionary).has(e["id"]):
			idx["jurnal"][e["id"]] = e
	for e in d["tujuan"]:
		if e is Dictionary and e.has("id") and not (idx["tujuan"] as Dictionary).has(e["id"]):
			idx["tujuan"][e["id"]] = e
	for e in d["interaksi"]:
		if e is Dictionary and e.has("id") and not (idx["interaksi"] as Dictionary).has(e["id"]):
			idx["interaksi"][e["id"]] = e
			if e.has("titik") and not (idx["titik"] as Dictionary).has(e["titik"]):
				idx["titik"][e["titik"]] = e["id"]
	var sp: Dictionary = d["spawn"]
	if sp.get("slot") is Array:
		for e in sp["slot"]:
			if e is Dictionary and e.has("id") and not (idx["slot"] as Dictionary).has(e["id"]):
				idx["slot"][e["id"]] = e
	return idx


# --- akses cepat (data default) ---

static func jurnal_by_id(id: String) -> Dictionary:
	return (muat()["idx"]["jurnal"] as Dictionary).get(id, {})


static func tujuan_by_id(id: String) -> Dictionary:
	return (muat()["idx"]["tujuan"] as Dictionary).get(id, {})


static func interaksi_by_id(id: String) -> Dictionary:
	return (muat()["idx"]["interaksi"] as Dictionary).get(id, {})


## ID tujuan/interaksi untuk titik semantik ("A02_POS" -> "T01"), "" bila tak dikenal.
static func id_dari_titik(titik: String) -> String:
	return str((muat()["idx"]["titik"] as Dictionary).get(titik, ""))


static func slot_by_id(id: String) -> Dictionary:
	return (muat()["idx"]["slot"] as Dictionary).get(id, {})


static func semua_slot() -> Array:
	var sp: Dictionary = muat()["spawn"]
	return sp.get("slot", [])


## Peringkat mode minimum: Cerita 0, Normal 1, Sulit 2 (-1 bila tak dikenal).
static func peringkat_mulai(mulai: String) -> int:
	return MODE_NAMA.find(mulai)


## Slot yang ada pada mode tertentu (0 Cerita, 1 Normal, 2 Sulit).
static func slot_untuk_mode(mode: int) -> Array:
	var hasil: Array = []
	for s in semua_slot():
		if peringkat_mulai(str(s.get("mulai", ""))) <= mode and peringkat_mulai(str(s.get("mulai", ""))) >= 0:
			hasil.append(s)
	return hasil


# --- validasi ---

## Kosong = valid. d kosong -> data default. Tiap galat: "[berkas] ID: sebab".
static func validasi(d: Dictionary = {}) -> Array[String]:
	var g: Array[String] = []
	var data: Dictionary = d if not d.is_empty() else muat()
	for e in data.get("galat", []):
		g.append(str(e))
	_val_jurnal(data, g)
	_val_tujuan(data, g)
	_val_interaksi(data, g)
	_val_spawn(data, g)
	return g


static func _id_wajib_jurnal() -> Array[String]:
	var a: Array[String] = []
	for n in range(1, 18):
		a.append("J%02d" % n)
	for n in range(1, 4):
		a.append("P%02d" % n)
	for n in range(1, 4):
		a.append("E%02d" % n)
	return a


static func _id_wajib_tujuan() -> Array[String]:
	var a: Array[String] = []
	for n in range(1, 35):
		a.append("T%02d" % n)
	return a


static func _kosong(v: Variant) -> bool:
	return not (v is String) or (v as String).strip_edges().is_empty()


static func _val_jurnal(data: Dictionary, g: Array[String]) -> void:
	var f: String = BERKAS["jurnal"]
	var arr: Array = data.get("jurnal", [])
	if arr.size() != 23:
		g.append("[%s] jumlah entri %d, seharusnya 23" % [f, arr.size()])
	var terlihat: Dictionary = {}
	for e in arr:
		if not (e is Dictionary):
			g.append("[%s] entri bukan objek" % f)
			continue
		var id: String = str(e.get("id", ""))
		if id.is_empty():
			g.append("[%s] entri tanpa id" % f)
			continue
		if terlihat.has(id):
			g.append("[%s] %s: ID ganda" % [f, id])
		terlihat[id] = true
		for k in ["jenis", "judul", "lokasi", "sumber", "pemicu", "ringkas", "teks"]:
			if _kosong(e.get(k)):
				g.append("[%s] %s: bidang '%s' kosong" % [f, id, k])
		var jenis_ok: String = {"J": "utama", "P": "pribadi", "E": "epilog"}.get(id.substr(0, 1), "")
		if jenis_ok != "" and str(e.get("jenis", "")) != jenis_ok:
			g.append("[%s] %s: jenis '%s' seharusnya '%s'" % [f, id, str(e.get("jenis", "")), jenis_ok])
	for w in _id_wajib_jurnal():
		if not terlihat.has(w):
			g.append("[%s] %s: ID wajib tidak ada" % [f, w])
	for id in terlihat.keys():
		if not (id in _id_wajib_jurnal()):
			g.append("[%s] %s: ID tidak dikenal" % [f, id])


static func _val_tujuan(data: Dictionary, g: Array[String]) -> void:
	var f: String = BERKAS["tujuan"]
	var arr: Array = data.get("tujuan", [])
	if arr.size() != 34:
		g.append("[%s] jumlah tujuan %d, seharusnya 34" % [f, arr.size()])
	var terlihat: Dictionary = {}
	var total_bantuan: int = 0
	for e in arr:
		if not (e is Dictionary):
			g.append("[%s] entri bukan objek" % f)
			continue
		var id: String = str(e.get("id", ""))
		if terlihat.has(id):
			g.append("[%s] %s: ID ganda" % [f, id])
		terlihat[id] = true
		for k in ["kondisi", "tujuan", "ruang"]:
			if _kosong(e.get(k)):
				g.append("[%s] %s: bidang '%s' kosong" % [f, id, k])
		var ruang: String = str(e.get("ruang", ""))
		if ruang != "" and not (ruang in KODE_RUANG):
			g.append("[%s] %s: kode ruang '%s' tidak ada di 23 kode orientasi" % [f, id, ruang])
		var bab: int = int(e.get("bab", 0))
		if bab < 1 or bab > 5:
			g.append("[%s] %s: bab %d di luar 1..5" % [f, id, bab])
		var b: Variant = e.get("bantuan")
		if not (b is Array) or (b as Array).size() != 3:
			g.append("[%s] %s: bantuan harus tepat 3 tingkat" % [f, id])
		else:
			for n in 3:
				if _kosong((b as Array)[n]):
					g.append("[%s] %s: bantuan tingkat %d kosong" % [f, id, n + 1])
				else:
					total_bantuan += 1
	for w in _id_wajib_tujuan():
		if not terlihat.has(w):
			g.append("[%s] %s: ID wajib tidak ada" % [f, w])
	if total_bantuan != 102:
		g.append("[%s] total bantuan terisi %d, seharusnya 102" % [f, total_bantuan])


static func _val_interaksi(data: Dictionary, g: Array[String]) -> void:
	var f: String = BERKAS["interaksi"]
	var arr: Array = data.get("interaksi", [])
	if arr.size() != 34:
		g.append("[%s] jumlah interaksi %d, seharusnya 34" % [f, arr.size()])
	var ids: Dictionary = {}
	var titik: Dictionary = {}
	var tujuan_idx: Dictionary = data.get("idx", {}).get("tujuan", {})
	var jurnal_idx: Dictionary = data.get("idx", {}).get("jurnal", {})
	var rx := RegEx.new()
	rx.compile("\\b([JPE]\\d\\d)\\b")
	for e in arr:
		if not (e is Dictionary):
			g.append("[%s] entri bukan objek" % f)
			continue
		var id: String = str(e.get("id", ""))
		if ids.has(id):
			g.append("[%s] %s: ID ganda" % [f, id])
		ids[id] = true
		if not tujuan_idx.has(id):
			g.append("[%s] %s: tidak punya pasangan di tujuan_nv2.json" % [f, id])
		for k in ["titik", "lokasi", "aksi", "umpan_balik", "pemulihan"]:
			if _kosong(e.get(k)):
				g.append("[%s] %s: bidang '%s' kosong" % [f, id, k])
		var t: String = str(e.get("titik", ""))
		if t != "":
			if titik.has(t):
				g.append("[%s] %s: titik semantik '%s' ganda (juga di %s)" % [f, id, t, titik[t]])
			titik[t] = id
		var lj: Variant = e.get("lanjut")
		if not (lj is Array) or (lj as Array).is_empty():
			g.append("[%s] %s: 'lanjut' kosong" % [f, id])
		else:
			for r in lj:
				var rs: String = str(r)
				var sah: bool = rs == "JEJAK" or tujuan_idx.has(rs) or jurnal_idx.has(rs)
				if not sah:
					g.append("[%s] %s: referensi lanjut '%s' tidak valid" % [f, id, rs])
		for fld in ["aksi", "umpan_balik"]:
			for m in rx.search_all(str(e.get(fld, ""))):
				var rid: String = m.get_string(1)
				if not jurnal_idx.has(rid):
					g.append("[%s] %s: %s menyebut %s yang tidak ada di jurnal" % [f, id, fld, rid])
	for tid in tujuan_idx.keys():
		if not ids.has(tid):
			g.append("[%s] %s: tujuan tanpa interaksi" % [f, tid])
	if titik.size() != 34 and arr.size() == 34:
		g.append("[%s] titik semantik unik %d, seharusnya 34" % [f, titik.size()])


static func _val_spawn(data: Dictionary, g: Array[String]) -> void:
	var f: String = BERKAS["spawn"]
	var sp: Dictionary = data.get("spawn", {})
	var slots: Array = sp.get("slot", []) if sp.get("slot") is Array else []
	if slots.size() != 26:
		g.append("[%s] jumlah slot %d, seharusnya 26" % [f, slots.size()])
	var ids: Dictionary = {}
	var hitung: Array[int] = [0, 0, 0]
	var sektor: Dictionary = {}
	var penghantam: int = 0
	var aman: Array = sp.get("pengecualian", {}).get("aman", []) if sp.get("pengecualian") is Dictionary else []
	for e in slots:
		if not (e is Dictionary):
			g.append("[%s] slot bukan objek" % f)
			continue
		var id: String = str(e.get("id", ""))
		if ids.has(id):
			g.append("[%s] %s: ID slot ganda" % [f, id])
		ids[id] = true
		for k in ["sektor", "mulai", "jenis", "asal", "pemicu", "tanda", "patroli", "respons"]:
			if _kosong(e.get(k)):
				g.append("[%s] %s: bidang '%s' kosong" % [f, id, k])
		var jn: String = str(e.get("jenis", ""))
		if not (jn in JENIS_MAKHLUK):
			g.append("[%s] %s: jenis '%s' tidak dikenal" % [f, id, jn])
		if jn == "Penghantam":
			penghantam += 1
		var r: int = peringkat_mulai(str(e.get("mulai", "")))
		if r < 0:
			g.append("[%s] %s: mode mulai '%s' tidak dikenal" % [f, id, str(e.get("mulai", ""))])
		else:
			for m in range(r, 3):
				hitung[m] += 1
		var sk: String = str(e.get("sektor", ""))
		if sk in aman:
			g.append("[%s] %s: sektor '%s' termasuk ruang aman bebas musuh" % [f, id, sk])
		if not sektor.has(sk):
			sektor[sk] = [0, 0, 0]
		if r >= 0:
			for m in range(r, 3):
				sektor[sk][m] += 1
	if penghantam != 1:
		g.append("[%s] jumlah Penghantam %d, seharusnya tepat 1" % [f, penghantam])
	var modes: Array = sp.get("mode", []) if sp.get("mode") is Array else []
	if modes.size() != 3:
		g.append("[%s] daftar mode harus 3 entri" % f)
	for m in modes:
		if not (m is Dictionary):
			continue
		var nm: String = str(m.get("id", ""))
		var mi: int = MODE_NAMA.find(nm)
		if mi < 0:
			g.append("[%s] mode '%s' tidak dikenal" % [f, nm])
			continue
		if int(m.get("total", -1)) != TOTAL_MODE[mi]:
			g.append("[%s] mode %s: total %d, seharusnya %d" % [f, nm, int(m.get("total", -1)), TOTAL_MODE[mi]])
		if hitung[mi] != int(m.get("total", -1)):
			g.append("[%s] mode %s: hitung ulang dari 'mulai' = %d, tertulis %d" % [f, nm, hitung[mi], int(m.get("total", -1))])
		if int(m.get("aktif", -1)) != AKTIF_MODE[mi]:
			g.append("[%s] mode %s: batas aktif %d, seharusnya %d" % [f, nm, int(m.get("aktif", -1)), AKTIF_MODE[mi]])
		if int(m.get("mengejar", -1)) != KEJAR_MODE[mi]:
			g.append("[%s] mode %s: batas pengejar %d, seharusnya %d" % [f, nm, int(m.get("mengejar", -1)), KEJAR_MODE[mi]])
		if int(m.get("kontak", -1)) != 1:
			g.append("[%s] mode %s: kontak serangan harus 1" % [f, nm])
	for m in 3:
		if slots.size() == 26 and hitung[m] != TOTAL_MODE[m]:
			g.append("[%s] hitung ulang mode %s = %d, seharusnya %d" % [f, MODE_NAMA[m], hitung[m], TOTAL_MODE[m]])
	for sk in SEKTOR_JUMLAH.keys():
		if not sektor.has(sk):
			g.append("[%s] sektor %s tidak punya slot" % [f, sk])
			continue
		for m in 3:
			if sektor[sk][m] != SEKTOR_JUMLAH[sk][m]:
				g.append("[%s] sektor %s mode %s: %d individu, tabel NV2 15 menyebut %d" % [f, sk, MODE_NAMA[m], sektor[sk][m], SEKTOR_JUMLAH[sk][m]])
