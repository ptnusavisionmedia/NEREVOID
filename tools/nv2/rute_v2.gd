extends RefCounted
## Rute NV2 14 (A-D) dan variasi NV2 18 sebagai daftar langkah untuk playtest_v2.gd.
## Langkah: [titik, aksi, {opsi}] atau ["@khusus", ...]. Opsi: kunci (zona ALT), via (penanda antara), langsung, boleh_tolak.
## Setiap langkah dijalankan oleh pemain nyata: berjalan ke `stand`, menghadap `look`, menekan tombol interaksi.

const PALKA_C04 := ["ST_C04_PALKA_DALAM", "ST_C04_AMBANG_MASUK"]


static func rute_dok(via: String, surat: bool, balas: bool, sekat: bool) -> Array:
	var a: Array = []
	if balas:
		a.append(["A02_BALAS", "balas"])
	if surat:
		a.append(["A02_SURAT", "baca"])
	a.append(["A02_POS", ""])
	if via == "a03r":
		a.append(["@ke", "ST_A03R_INVESTIGASI"])
		a.append(["A03_UJI", "tes"])
	elif sekat:
		a.append(["A03_SEKAT_JAUH", "tutup"])
		a.append(["A03_SEKAT_JAUH", "buka"])
	a.append(["A03_PILAR", "dekati"])
	if sekat and via == "a03r":
		a.append(["A03_SEKAT", "tutup"])
	a.append(["A04_KONTROL", "tampilkan_kendaraan"])
	return a


static func rute_bengkel(urut: String, bantuan: String, label: bool, uji_k2: bool, perban: bool) -> Array:
	var a: Array = [["A05A_AMBANG", ""]]
	if perban:
		a.append(["A04_PERBAN", "ambil"])
	a.append(["AB_BAWAH", ""])
	if label:
		a.append(["B01_LABEL", "baca_balik"])
	if uji_k2:
		a.append(["B01_SAKELAR", "uji"])
	match urut:
		"modul_dulu":
			a += [["B01_MODUL", ""], ["B01_RODA", ""], ["B02_SOKET", ""]]
		"roda_dulu":
			a += [["B01_RODA", ""], ["B01_MODUL", ""], ["B02_SOKET", ""]]
		"soket_dulu":
			# modul masuk soket sebelum roda; panel diatur, alirkan ditolak sampai roda dibawa
			a += [["B01_MODUL", ""], ["B02_SOKET", ""], ["B02_PANEL", "pintu"], ["B02_PANEL", bantuan], ["B02_PANEL", "alirkan", {"boleh_tolak": true}], ["B01_RODA", ""]]
	if urut != "soket_dulu":
		a += [["B02_PANEL", "pintu"], ["B02_PANEL", bantuan]]
	a += [["B02_PANEL", "alirkan"], ["B03_GALERI", ""]]
	return a


static func rute_lab(urut: Array, sekat: bool, transduser: bool) -> Array:
	var a: Array = []
	if sekat:
		# putar ke sisi B lalu kembali ke A (kedua sisi dipakai; daun tidak ditinggalkan di jalur ke lab barat)
		a += [["B03_SEKAT", ""], ["B03_SEKAT", ""]]
	for t in urut:
		match str(t):
			"J06": a.append(["B03_MOTOR", "salin"])
			"J07": a.append(["B03_TANGKI", "salin"])
			"J08": a.append(["B03_KACA", "salin"])
	if transduser:
		a.append(["@tunggu_slot", "B03-01"])
		a.append(["B03_TRANSDUSER", "alihkan", {"boleh_tolak": true}])
		a.append(["B03_TRANSDUSER", "alihkan", {"boleh_tolak": true}])
	return a


static func rute_arsip(kartu_dini: bool, terpandu: bool) -> Array:
	var a: Array = [["B04_AMBANG", ""], ["B04_KARTU", ""], ["B04_JAM", "pakai_stasiun"]]
	if terpandu:
		a += [["B04_SEBAB", "k2", {"boleh_tolak": true}], ["B04_SEBAB", "k2", {"boleh_tolak": true}], ["B04_SEBAB", "terpandu"]]
	else:
		a.append(["B04_SEBAB", "pompa"])
	a += [["B04_EKSPOR", "salin"], ["B04_KOPER", ""]]
	return a


static func rute_gudang(surat: bool, perban: bool) -> Array:
	var a: Array = [["B05_AMBANG", ""]]
	if surat:
		a.append(["B05_SURAT", "baca"])
	if perban:
		a.append(["B05_PERBAN", "ambil"])
	a += [["B05_AKTUATOR", ""], ["BC_BORDES", ""]]
	return a


static func rute_pompa(metode: String) -> Array:
	var a: Array = [["C01_CATWALK", ""], ["C01_POROS", ""], ["C01_ALIRAN", "ke_bak"], ["C01_MOTOR", ""], ["@tunggu", 14.0]]
	match metode:
		"atas":
			a += [["C01_LEPAS", "siku1"], ["C01_LEPAS", "siku2"], ["C01_LEPAS", "bypass"], ["@snapshot", "s02_sebelum_pintu"]]
		"bawah":
			a += [["@uap_tuas"]]
		"siku_lalu_bawah":
			a += [["C01_LEPAS", "siku1"], ["@uap_tuas"]]
		"salah_dulu":
			a += [["C01_LEPAS", "siku2"], ["C01_LEPAS", "siku1"], ["C01_LEPAS", "siku2"], ["C01_LEPAS", "bypass"]]
	a += [["@tunggu_kondisi", 4]]
	return a


static func rute_hanggar(kait: String, pemukul: String) -> Array:
	var a: Array = [["C02_SEGEL", "periksa"], ["C02_KAMERA", "lihat"], ["C03_AMBANG", ""], ["C03_AKTUATOR", ""]]
	if kait == "pergi":
		a.append(["C03_KAIT", ""])
	if pemukul != "":
		a.append(["C03_PEMUKUL", pemukul, {"boleh_tolak": true}])
		a.append(["@tunggu", 11.0])
	a += [["C03_REL", ""], ["@tunggu", 4.0], ["@pastikan_rel"], ["@snapshot", "cp7_{kait}"]]
	if kait == "pulang":
		a.append(["C03_KAIT", ""])
	a.append(["C03_PALKA", ""])
	return a


## masuk kabin lewat ambang C04 (zona otomatis memindahkan pemain pendek ke kabin)
static func kabin_masuk() -> Array:
	return [["C04_AMBANG", "", {"via": PALKA_C04, "langsung": true}]]


static func akhir_e01() -> Array:
	return [["C04_KUNCI", "kunci"], ["@snapshot", "cp8_kunci"], ["C04_LUNCUR", "luncurkan"], ["@konfirmasi_akhir", "E01"]]


static func akhir_e02(batal_dulu: bool) -> Array:
	var a: Array = []
	if batal_dulu:
		a += [["C04_RAK", "tinjau_darurat"], ["@batal_dialog"]]
	a += [["C04_RAK", "tinjau_darurat"], ["@konfirmasi_akhir", "E02"]]
	return a


## bebaskan kait sesudah keluar kabin: niat kembali, keluar, tarik pembuka di peti 2, masuk kabin lagi
static func kait_setelah_keluar() -> Array:
	var via: Dictionary = {"via": ["ST_C04_PALKA_DALAM", "ST_C03_CERUK_PALKA"], "langsung": true}
	return [["C04_RAK", "kembali_peti"], ["C04_KELUAR", ""], ["@mati_uji", "S04a mati sebelum menarik pembuka", "T30", "CP8"],
		["C04_RAK", "kembali_peti"], ["C04_KELUAR", ""], ["C03_KAIT", "", via], ["@mati_uji", "S04b mati sesudah menarik pembuka", "T32", "CP8"]]


static func lengkap(o: Dictionary) -> Array:
	var a: Array = []
	a += rute_dok(str(o.get("via", "a03a")), bool(o.get("surat_p01", false)), bool(o.get("balas", false)), bool(o.get("sekat_dok", false)))
	a += rute_bengkel(str(o.get("bengkel", "modul_dulu")), str(o.get("bantuan", "lampu")), bool(o.get("surat_p02", false)), bool(o.get("uji_k2", false)), bool(o.get("perban", false)))
	a += rute_lab(o.get("jejak", ["J06", "J07", "J08"]), bool(o.get("sekat_lab", false)), bool(o.get("transduser", false)))
	a += rute_arsip(bool(o.get("kartu_dini", false)), bool(o.get("terpandu", false)))
	a += rute_gudang(bool(o.get("surat_p03", false)), bool(o.get("perban", false)))
	a += rute_pompa(str(o.get("pompa", "atas")))
	a += rute_hanggar(str(o.get("kait", "pergi")), str(o.get("pemukul", "")))
	a += kabin_masuk()
	match str(o.get("akhir", "E01")):
		"E01":
			if str(o.get("kait", "pergi")) == "setelah_keluar":
				a += [["C04_RAK", "tinjau_darurat"], ["@batal_dialog"]]
				a += kait_setelah_keluar()
			a += akhir_e01()
		"E02":
			a += akhir_e02(bool(o.get("batal_darurat", false)))
	return a


static func rute(nama: String) -> Array:
	match nama:
		"A":
			# tanpa tembakan: A03r, lampu, sekat lab, bypass atas, pancing utara, kait selatan saat pergi, kunci koper
			return lengkap({"perban": true, "via": "a03r", "bantuan": "lampu", "sekat_lab": true, "pompa": "atas", "kait": "pergi", "pemukul": "utara", "akhir": "E01"})
		"B":
			# tanpa suara: balas, tiga surat, K-2, pengalihan lab, semburan bawah, lewati kait, darurat sadar
			return lengkap({"perban": true, "balas": true, "surat_p01": true, "surat_p02": true, "surat_p03": true, "bantuan": "k2", "uji_k2": true,
				"transduser": true, "pompa": "bawah", "kait": "tidak", "akhir": "E02"})
		"C":
			# berubah pikiran: tiga surat, soket dulu, kartu/B04 dini, terpandu, atas->bawah, batal darurat, kait setelah keluar kabin
			return lengkap({"perban": true, "surat_p01": true, "surat_p02": true, "surat_p03": true, "bengkel": "soket_dulu", "bantuan": "lampu",
				"kartu_dini": true, "terpandu": true, "pompa": "siku_lalu_bawah", "kait": "setelah_keluar", "akhir": "E01"})
		"D":
			# melawan ancaman (Sulit): dua surat, K-2 tanpa dipakai, bypass, hanggar berjalan, kait saat pulang, koper belum terkunci, darurat
			return lengkap({"perban": true, "surat_p01": true, "surat_p02": true, "bantuan": "k2", "pompa": "atas", "kait": "pulang", "akhir": "E02", "batal_darurat": true})
	return []
