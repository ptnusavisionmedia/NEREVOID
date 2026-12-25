class_name K3Data
extends RefCounted
## Data kampanye penuh V3 "Gema Nadir": barang, senjata, racikan, pintu, penempatan, musuh, catatan, tujuan.
## Nama penanda (P_, K_, D_, S_, L_, T_) mengikuti docs/nv3/KONTRAK.md. Aturan yang memakainya ada di kampanye.gd.

## jenis: senjata | peluru | bahan | obat | kunci | tingkat
const BARANG := {
	"pisau": {"nama": "Pisau selam", "jenis": "senjata", "tumpuk": 1, "model": "k3_pisau", "ket": "Baja tahan karat. Senyap, tetapi kau harus dekat."},
	"p9": {"nama": "Pistol P-9", "jenis": "senjata", "tumpuk": 1, "model": "k3_p9", "ket": "Pistol dinas 9 mm. Bidik kepala, hemat peluru."},
	"sg4": {"nama": "Senapan SG-4", "jenis": "senjata", "tumpuk": 1, "model": "k3_sg4", "ket": "Senapan pompa penjaga karantina. Mendorong mundur dari jarak dekat. Sangat bising."},
	"tb1": {"nama": "Pelontar tombak TB-1", "jenis": "senjata", "tumpuk": 1, "model": "k3_tb1", "ket": "Alat kerja penyelam. Hampir tanpa suara, isi ulangnya lambat."},
	"peluru_p9": {"nama": "Peluru 9 mm", "jenis": "peluru", "tumpuk": 40, "model": "k3_peluru_p9", "ket": "Untuk Pistol P-9."},
	"peluru_sg4": {"nama": "Selongsong isi", "jenis": "peluru", "tumpuk": 16, "model": "k3_peluru_sg4", "ket": "Untuk Senapan SG-4."},
	"tombak": {"nama": "Tombak baja", "jenis": "peluru", "tumpuk": 9, "model": "k3_tombak3", "ket": "Untuk Pelontar TB-1."},
	"mesiu": {"nama": "Mesiu", "jenis": "bahan", "tumpuk": 4, "model": "k3_mesiu", "ket": "Gabungkan dua untuk peluru pistol, atau dengan selongsong kosong."},
	"selongsong": {"nama": "Selongsong kosong", "jenis": "bahan", "tumpuk": 4, "model": "k3_selongsong", "ket": "Dengan mesiu jadi peluru senapan. Dengan besi jadi tombak."},
	"besi": {"nama": "Batang besi", "jenis": "bahan", "tumpuk": 4, "model": "k3_besi", "ket": "Dengan selongsong kosong jadi tiga tombak."},
	"kain": {"nama": "Kain bersih", "jenis": "bahan", "tumpuk": 4, "model": "k3_kain", "ket": "Dengan antiseptik jadi perban."},
	"antiseptik": {"nama": "Antiseptik", "jenis": "bahan", "tumpuk": 4, "model": "k3_antiseptik", "ket": "Dengan kain jadi perban. Dengan perban jadi kotak P3K."},
	"perban": {"nama": "Perban", "jenis": "obat", "tumpuk": 3, "model": "perban", "pulih": 0.4, "ket": "Memulihkan 40 persen."},
	"p3k": {"nama": "Kotak P3K", "jenis": "obat", "tumpuk": 1, "model": "k3_p3k", "pulih": 1.0, "ket": "Memulihkan penuh."},
	"kantong": {"nama": "Kantong pinggang", "jenis": "tingkat", "tumpuk": 1, "model": "k3_kantong", "ket": "Menambah dua slot tas."},
	"magasin": {"nama": "Magasin panjang P-9", "jenis": "tingkat", "tumpuk": 1, "model": "k3_magasin", "ket": "Isi pistol naik dari 10 menjadi 15."},
	"popor": {"nama": "Popor SG-4", "jenis": "tingkat", "tumpuk": 1, "model": "k3_popor", "ket": "Senapan lebih stabil dan butirnya lebih rapat."},
	"pegas": {"nama": "Pegas TB-1", "jenis": "tingkat", "tumpuk": 1, "model": "k3_pegas", "ket": "Isi ulang pelontar tombak lebih cepat."},
	"sekering": {"nama": "Sekering konsol", "jenis": "kunci", "model": "k3_sekering", "ket": "Cocok dengan soket konsol di ruang kontrol A04."},
	"kunci_dapur": {"nama": "Kunci dapur", "jenis": "kunci", "model": "k3_kunci_dapur", "ket": "Gantungan kayu bertuliskan DAPUR."},
	"kunci_senjata": {"nama": "Kunci gudang senjata", "jenis": "kunci", "model": "k3_kunci_senjata", "ket": "Lama terendam di dasar kolam R04."},
	"kunci_ratih": {"nama": "Kunci kamar Ratih", "jenis": "kunci", "model": "k3_kunci_ratih", "ket": "Kunci kamar H07 di Sayap Hunian."},
	"kunci_lift": {"nama": "Kunci lift mesin", "jenis": "kunci", "model": "k3_kunci_lift", "ket": "Membuka tujuan Dek Mesin pada panel lift."},
	"kunci_aki": {"nama": "Kunci akumulator", "jenis": "kunci", "model": "k3_kunci_aki", "ket": "Untuk pintu berat M06."},
	"kunci_kecil": {"nama": "Kunci kecil", "jenis": "kunci", "model": "k3_kunci_kecil", "banyak": true, "ket": "Membuka satu loker kecil, lalu patah."},
	"pelarut": {"nama": "Pelarut karang", "jenis": "kunci", "model": "k3_pelarut", "ket": "Empat liter tepat. Melarutkan karang di pintu R04."},
	"sabuk": {"nama": "Sabuk turbin", "jenis": "kunci", "model": "k3_sabuk", "ket": "Sabuk penggerak untuk turbin M02."},
	"pelumas": {"nama": "Pelumas", "jenis": "kunci", "model": "k3_pelumas", "ket": "Tanpa ini poros turbin macet."},
	"segel_aman": {"nama": "Segel Keamanan", "jenis": "kunci", "model": "k3_segel_aman", "ket": "Lempeng perisai. Satu dari tiga segel koper."},
	"segel_ratih": {"nama": "Segel Peneliti", "jenis": "kunci", "model": "k3_segel_ratih", "ket": "Lempeng gelombang milik Ratih. Satu dari tiga segel koper."},
	"segel_teknik": {"nama": "Segel Teknik", "jenis": "kunci", "model": "k3_segel_teknik", "ket": "Lempeng roda gigi. Satu dari tiga segel koper."},
}

const SENJATA := {
	"pisau": {"dmg": 14.0, "jeda": 0.55, "jangkau": 1.9, "mag": 0, "bunyi": 3.0, "sebar": 0.0, "butir": 1, "dorong": 0.4, "isi": 0.0, "kepala": 1.3},
	"p9": {"dmg": 20.0, "jeda": 0.32, "jangkau": 60.0, "mag": 10, "bunyi": 22.0, "sebar": 0.6, "butir": 1, "dorong": 0.8, "isi": 1.6, "kepala": 2.4, "peluru": "peluru_p9"},
	"sg4": {"dmg": 13.0, "jeda": 0.95, "jangkau": 22.0, "mag": 5, "bunyi": 30.0, "sebar": 4.2, "butir": 8, "dorong": 3.0, "isi": 0.65, "kepala": 1.5, "peluru": "peluru_sg4", "satuan": true},
	"tb1": {"dmg": 120.0, "jeda": 0.5, "jangkau": 45.0, "mag": 1, "bunyi": 6.0, "sebar": 0.0, "butir": 1, "dorong": 2.2, "isi": 2.2, "kepala": 2.0, "peluru": "tombak"},
}
const URUT_SENJATA: Array[String] = ["pisau", "p9", "sg4", "tb1"]

## [bahan a, bahan b, hasil, jumlah]
const RACIK := [
	["mesiu", "mesiu", "peluru_p9", 10], ["mesiu", "selongsong", "peluru_sg4", 4], ["selongsong", "besi", "tombak", 3],
	["kain", "antiseptik", "perban", 1], ["perban", "antiseptik", "p3k", 1],
]

## cara: terbuka | kunci | fakta | palang (dibuka dari ruang `sisi`)
const PINTU := {
	"D_A02_H01": {"a": "A02", "b": "H01", "cara": "fakta", "fakta": "insiden", "pesan": "Pintu Sayap Hunian terkunci dari pos jaga. Lanjutkan ke simpang A03."},
	"D_H01_H02": {"a": "H01", "b": "H02", "cara": "terbuka"},
	"D_H01_H03": {"a": "H01", "b": "H03", "cara": "terbuka"},
	"D_H03_H04": {"a": "H03", "b": "H04", "cara": "kunci", "kunci": "kunci_dapur"},
	"D_H01_H05": {"a": "H01", "b": "H05", "cara": "terbuka"},
	"D_H01_H06": {"a": "H01", "b": "H06", "cara": "fakta", "fakta": "daya_klinik", "pesan": "Kunci listrik klinik mati. Alirkan daya dari panel beban di dapur H04."},
	"D_H05_H06": {"a": "H05", "b": "H06", "cara": "palang", "sisi": "H06"},
	"D_H01_H07": {"a": "H01", "b": "H07", "cara": "kunci", "kunci": "kunci_ratih"},
	"D_H01_LFH": {"a": "H01", "b": "LFH", "cara": "fakta", "fakta": "daya_lift", "pesan": "Lift tidak berdaya. Alirkan daya dari panel B02."},
	"D_R01_LFR": {"a": "R01", "b": "LFR", "cara": "terbuka"},
	"D_R01_R02": {"a": "R01", "b": "R02", "cara": "terbuka"},
	"D_R02_R03": {"a": "R02", "b": "R03", "cara": "terbuka"},
	"D_R01_R03": {"a": "R01", "b": "R03", "cara": "palang", "sisi": "R03"},
	"D_R01_R04": {"a": "R01", "b": "R04", "cara": "kunci", "kunci": "pelarut", "karang": true},
	"D_R04_R07": {"a": "R04", "b": "R07", "cara": "fakta", "fakta": "kolam_surut", "pesan": "Tekanan air menahan pintu. Surutkan kolam R04 dengan tiga katup."},
	"D_R07_R06": {"a": "R07", "b": "R06", "cara": "kunci", "kunci": "kunci_senjata"},
	"D_R01_R06": {"a": "R01", "b": "R06", "cara": "palang", "sisi": "R06"},
	"D_R01_R05": {"a": "R01", "b": "R05", "cara": "terbuka"},
	"D_R05_B05": {"a": "R05", "b": "B05", "cara": "palang", "sisi": "R05"},
	"D_M01_LFM": {"a": "M01", "b": "LFM", "cara": "terbuka"},
	"D_M01_M02": {"a": "M01", "b": "M02", "cara": "terbuka"},
	"D_M01_M03": {"a": "M01", "b": "M03", "cara": "terbuka"},
	"D_M01_M04": {"a": "M01", "b": "M04", "cara": "terbuka"},
	"D_M04_M05": {"a": "M04", "b": "M05", "cara": "palang", "sisi": "M05"},
	"D_M01_M05": {"a": "M01", "b": "M05", "cara": "terbuka"},
	"D_M01_M06": {"a": "M01", "b": "M06", "cara": "kunci", "kunci": "kunci_aki", "berat": true},
	"D_M01_C01": {"a": "M01", "b": "C01", "cara": "palang", "sisi": "M01", "mesin": "PINTU_BC", "pesan": "Palang ditahan kunci pompa. Lepaskan aktuator di gudang B05 dulu."},
}
const RUANG_AMAN: Array[String] = ["H02", "R05", "M03", "LFH", "LFR", "LFM"]
const NAMA_RUANG := {
	"H01": "Koridor Hunian", "H02": "Ruang Aman Hunian", "H03": "Kantin", "H04": "Dapur", "H05": "Kamar Awak", "H06": "Klinik", "H07": "Kamar Ratih", "LFH": "Lift Hunian",
	"R01": "Koridor Karantina", "R02": "Dekontaminasi", "R03": "Lab Basah", "R04": "Kolam Biak", "R05": "Ruang Aman Karantina", "R06": "Gudang Senjata", "R07": "Kamar Jenazah", "LFR": "Lift Karantina",
	"M01": "Koridor Turbin", "M02": "Ruang Turbin", "M03": "Ruang Aman Mesin", "M04": "Gudang Kimia", "M05": "Kendali Tekanan", "M06": "Sarang", "LFM": "Lift Mesin",
}

## penanda -> [id, jumlah] atau [id, jumlah, fakta yang disyaratkan]. "c:" = catatan, "pita" = pita awak.
const TARUH := {
	"P_A01_1": ["peluru_p9", 8], "P_A01_2": ["c:N01", 1], "P_A03r_1": ["kunci_kecil", 1], "P_A04_1": ["pita", 1], "P_A05a_1": ["mesiu", 1],
	"P_H01_1": ["c:N02", 1], "P_H01_2": ["peluru_p9", 6],
	"P_H02_1": ["c:N03", 1], "P_H02_2": ["perban", 1], "P_H02_3": ["mesiu", 2],
	"P_H03_1": ["c:N04", 1], "P_H03_2": ["pita", 1], "P_H03_3": ["peluru_p9", 8], "P_H03_4": ["kain", 1], "P_H03_5": ["antiseptik", 1],
	"P_H04_1": ["c:N05", 1], "P_H04_2": ["antiseptik", 1], "P_H04_3": ["mesiu", 1], "P_H04_4": ["kunci_kecil", 1], "P_H04_5": ["pita", 1],
	"P_H05_1": ["kunci_dapur", 1], "P_H05_2": ["c:N06", 1], "P_H05_3": ["peluru_p9", 8], "P_H05_4": ["kain", 1], "P_H05_5": ["kantong", 1], "P_H05_6": ["pita", 1],
	"P_H06_1": ["perban", 1], "P_H06_2": ["c:N07", 1], "P_H06_3": ["antiseptik", 1], "P_H06_4": ["kain", 1], "P_H06_5": ["mesiu", 1],
	"P_H07_1": ["c:N08", 1], "P_H07_2": ["peluru_sg4", 4], "P_H07_3": ["pita", 1], "P_H07_4": ["mesiu", 1],
	"P_B01_1": ["mesiu", 1], "P_B01_2": ["peluru_p9", 8], "P_B01_3": ["kunci_kecil", 1], "P_B02_1": ["c:N09", 1],
	"P_B03_1": ["antiseptik", 1], "P_B03_2": ["peluru_p9", 8], "P_B03_3": ["pita", 1],
	"P_R01_1": ["c:N10", 1], "P_R01_2": ["selongsong", 1],
	"P_R02_1": ["peluru_p9", 10], "P_R02_2": ["antiseptik", 1], "P_R02_3": ["c:N11", 1],
	"P_R03_1": ["c:N12", 1], "P_R03_2": ["selongsong", 1], "P_R03_3": ["mesiu", 2], "P_R03_4": ["kain", 1], "P_R03_5": ["pita", 1],
	"P_R04_1": ["c:N13", 1], "P_R04_2": ["peluru_p9", 10], "P_R04_3": ["pita", 1], "P_R04_4": ["kunci_senjata", 1, "kolam_surut"],
	"P_R05_1": ["perban", 1], "P_R05_2": ["mesiu", 1], "P_R05_3": ["c:N14", 1],
	"P_R06_1": ["sg4", 1], "P_R06_2": ["segel_aman", 1], "P_R06_3": ["peluru_sg4", 6], "P_R06_4": ["popor", 1], "P_R06_5": ["besi", 1], "P_R06_6": ["c:N15", 1],
	"P_R07_1": ["kunci_ratih", 1], "P_R07_2": ["c:N16", 1], "P_R07_3": ["c:N17", 1], "P_R07_4": ["antiseptik", 1], "P_R07_5": ["pita", 1],
	"P_M01_1": ["c:N18", 1], "P_M01_2": ["besi", 1],
	"P_M02_1": ["mesiu", 1], "P_M02_2": ["selongsong", 1], "P_M02_3": ["c:N19", 1], "P_M02_4": ["pita", 1], "P_M02_5": ["peluru_p9", 10],
	"P_M03_1": ["perban", 1], "P_M03_2": ["peluru_sg4", 4], "P_M03_3": ["c:N20", 1],
	"P_M04_1": ["tb1", 1], "P_M04_2": ["tombak", 3], "P_M04_3": ["sabuk", 1], "P_M04_4": ["antiseptik", 1], "P_M04_5": ["kunci_kecil", 1], "P_M04_6": ["pita", 1],
	"P_M05_1": ["pelumas", 1, "tekanan"], "P_M05_2": ["c:N21", 1], "P_M05_3": ["selongsong", 2], "P_M05_4": ["besi", 1],
	"P_B05_1": ["kantong", 1], "P_B05_2": ["peluru_sg4", 4], "P_B05_3": ["selongsong", 1],
	"P_C01_1": ["mesiu", 2], "P_C01_2": ["tombak", 3], "P_C01_3": ["pita", 1],
	"P_C03_1": ["peluru_sg4", 6], "P_C03_2": ["p3k", 1], "P_C03_3": ["mesiu", 2], "P_C03_4": ["c:N22", 1],
}
const LOKER := {"L_H05": [["magasin", 1]], "L_R02": [["p3k", 1], ["peluru_p9", 10]], "L_M04": [["pegas", 1]], "L_B01": [["peluru_p9", 15]]}
const ISI_BRANKAS := [["sekering", 1], ["perban", 1]]
const PITA_TOTAL := 12

## penanda -> [jenis, mode minimum (0 Cerita), fakta yang memunculkan ("" = sejak awal)]
const MUSUH := {
	"S_H01_1": ["awak", 0, ""], "S_H01_2": ["anakan", 0, "sekering_pasang"], "S_H01_3": ["awak", 1, "koper"],
	"S_H03_1": ["awak", 0, ""], "S_H03_2": ["awak", 0, ""], "S_H03_3": ["awak", 2, ""], "S_H03_4": ["selam_berat", 1, "segel_aman"],
	"S_H04_1": ["awak", 0, ""], "S_H04_2": ["anakan", 1, "daya_klinik"],
	"S_H05_1": ["awak", 0, ""], "S_H05_2": ["awak", 1, ""], "S_H05_3": ["anakan", 0, "daya_klinik"],
	"S_H06_1": ["awak", 0, ""], "S_H06_2": ["awak", 2, "brankas"],
	"S_R01_1": ["awak", 0, ""], "S_R01_2": ["anakan", 0, "pelarut_jadi"], "S_R01_3": ["awak", 1, "segel_aman"],
	"S_R02_1": ["awak", 0, ""], "S_R02_2": ["awak", 1, ""],
	"S_R03_1": ["awak", 0, ""], "S_R03_2": ["anakan", 1, ""], "S_R03_3": ["anakan", 0, "pelarut_jadi"],
	"S_R04_1": ["selam_berat", 0, ""], "S_R04_2": ["anakan", 0, "kolam_surut"], "S_R04_3": ["anakan", 1, "kolam_surut"], "S_R04_4": ["awak", 2, "kolam_surut"],
	"S_R06_1": ["awak", 0, ""], "S_R06_2": ["awak", 2, ""],
	"S_R07_1": ["awak", 0, ""], "S_R07_2": ["awak", 0, ""], "S_R07_3": ["awak", 1, "bangkit_r07"], "S_R07_4": ["awak", 0, "bangkit_r07"],
	"S_M01_1": ["selam_berat", 0, ""], "S_M01_2": ["anakan", 0, "tekanan"], "S_M01_3": ["awak", 1, "turbin"],
	"S_M02_1": ["awak", 0, ""], "S_M02_2": ["anakan", 0, ""], "S_M02_3": ["selam_berat", 1, "turbin"], "S_M02_4": ["anakan", 0, "turbin"],
	"S_M04_1": ["awak", 0, ""], "S_M04_2": ["anakan", 1, ""], "S_M04_3": ["awak", 2, ""],
	"S_M05_1": ["awak", 0, ""], "S_M05_2": ["anakan", 1, "tekanan"],
}
## Kemunculan Pemburu: fakta -> ruang-ruang calon (penanda S_<ruang>_*), dipilih yang jauh dan tak terlihat.
const PEMBURU := [
	{"id": "h1", "fakta": "sekering", "ruang": ["H01", "H03", "H05"], "wilayah": "H"},
	{"id": "r1", "fakta": "segel_aman", "ruang": ["R01", "R04", "R07"], "wilayah": "R"},
	{"id": "h2", "fakta": "segel_ratih", "ruang": ["H01", "H03", "H04"], "wilayah": "H"},
	{"id": "m1", "fakta": "segel_teknik", "ruang": ["M01", "M04", "M05"], "wilayah": "M"},
]

const KODE_BRANKAS := "1408"
const BEBAN := [["Kompor", 4], ["Pendingin", 6], ["Klinik", 9], ["Penerangan", 12], ["Ventilasi", 15]]
const BEBAN_TEPAT := 34
const GELAS := [8, 5, 3]
const GELAS_TEPAT := 4
const URUT_KATUP: Array[String] = ["kuning", "merah", "biru"]
const WARNA_KATUP := {"K_KATUP1_R04": "merah", "K_KATUP2_R04": "biru", "K_KATUP3_R04": "kuning"}
const POLA_KETUKAN := "PppPp"        # P panjang, p pendek
const TEKANAN_AWAL := [1, 4, 2, 5]
const TEKANAN_HIJAU := 3

const CATATAN := {
	"N01": ["Perintah tugas", "Ambil koper arsip Proyek Nereid. Awak dinyatakan gugur saat evakuasi, sembilan hari sebelum kedatanganmu.\n\nTidak perlu mencari korban selamat."],
	"N02": ["Tulisan di barikade", "Hari ke-3.\n\nKami bersebelas. Pintu ke pos jaga kami kunci dari luar supaya mereka tidak ikut masuk. Kalau kau datang dari permukaan: maaf soal mejanya."],
	"N03": ["Aturan ruang aman", "1. Tutup pintu.\n2. Catat keadaanmu di perekam.\n3. Barang lebih masuk peti. Semua peti terhubung jalur kirim, isinya sama di tiap dek.\n4. Jangan membalas ketukan dari dinding."],
	"N04": ["Papan pengumuman kantin", "KANTIN NADIR\nPertama kali dibuka 14 Agustus.\n\nMenu hari ini: sup.\nMenu besok: sup.\n\nDi bawahnya, tulisan tangan: Bayu tidak kembali dari dapur. Kuncinya ada di laci tempat tidur Sena."],
	"N05": ["Kartu panel beban", "Panel dapur memasok klinik, tetapi pemutusnya hanya menutup bila beban tepat 34 ampere.\n\nLebih, jatuh. Kurang, tidak terkunci.\nKlinik harus ikut menyala. Hitung dulu, baru tekan."],
	"N06": ["Buku harian Sena", "Hari ke-5.\n\nBayu mendengar istrinya mengetuk dari balik lambung. Istrinya di Surabaya. Aku bilang begitu.\n\nDia mengetuk balik.\n\nMalamnya, ada yang mengetuk dari dalam dapur."],
	"N07": ["Memo dr. Laksmi", "Sekering cadangan konsol kusimpan di brankas klinik supaya tidak ada yang memanggil lift saat panik.\n\nKodenya hari kantin dibuka. Tanggal dulu, baru bulan.\n\nPasien tidak mati. Denyutnya berhenti, lalu mulai lagi mengikuti ketukan."],
	"N08": ["Surat Ratih yang tidak dikirim", "Aku menyegel arsip dengan tiga lempeng: milikku, milik kepala keamanan, dan milik kepala teknik. Tidak seorang pun boleh menghapusnya sendirian. Termasuk aku.\n\nSegelku ada di balik kunci ketukan. Polanya hanya ada di satu pita, dan pita itu kutaruh di tempat yang tidak ingin didatangi siapa pun."],
	"N09": ["Label lift barang", "LIFT BARANG\nHunian, Karantina: ikut daya panel B02.\nMesin: perlu kunci kepala peneliti."],
	"N10": ["Perintah karantina", "Mulai hari ke-6 semua yang membalas ketukan dipindahkan ke sini. Mereka tidak melawan. Mereka hanya berdiri menghadap dinding yang sama."],
	"N11": ["Prosedur dekontaminasi", "Karang tumbuh ke arah sumber getaran. Pintu kolam R04 sudah tertutup penuh. Hanya pelarut dari lab basah yang bisa membukanya, dan hanya dengan takaran yang tepat."],
	"N12": ["Resep pelarut", "Takaran: tepat EMPAT liter.\n\nGelas yang tersisa hanya 8, 5, dan 3 liter, tanpa garis ukur. Tuang dari satu gelas ke gelas lain sampai yang dituang kosong atau yang diisi penuh."],
	"N13": ["Diagram katup, sobekan atas", "URUTAN SURUT KOLAM\n\n1. KUNING\n2. ...\n\nBagian bawahnya hilang. Pinggir kertasnya digigit."],
	"N14": ["Diagram katup, sobekan bawah", "... 2. MERAH\n3. BIRU\n\nSalah urutan, tekanan kembali ke awal. Tidak merusak apa pun, hanya membuang waktu."],
	"N15": ["Catatan kepala keamanan", "Subjek N-07 kami sebut Pemburu. Ia tidak bisa dibunuh dengan yang kami punya. Kalau cukup terluka ia mundur, dan sering menjatuhkan barang yang tersangkut di tubuhnya.\n\nIa tidak masuk ke ruang berlampu hangat. Kami tidak tahu sebabnya. Kami tidak bertanya."],
	"N16": ["Daftar kamar jenazah", "Sebelas nama. Sepuluh laci terisi.\n\nDi baris terakhir: Ratih Anindya, turun ke Dek Mesin atas kemauan sendiri. Kunci kamarnya ditinggalkan di sini."],
	"N17": ["Label pita ketukan", "Pita 7, sumber: dinding barat M06.\n\nPANJANG, pendek, pendek, PANJANG, pendek.\n\nIni bukan sandi kami. Ini cara dia memanggil."],
	"N18": ["Perintah teknik", "Turbin berhenti sejak sabuknya putus. Sabuk baru di gudang kimia. Pelumas terkunci di lemari kendali tekanan sampai semua jarum hijau.\n\nJangan lewat pintu barat."],
	"N19": ["Kartu turbin", "1. Pasang sabuk.\n2. Beri pelumas.\n3. Nyalakan.\n\nLaci segel teknik terbuka setelah turbin stabil. Bunyinya terdengar ke seluruh dek. Siapkan dirimu."],
	"N20": ["Pesan terakhir di ruang aman", "Dia bukan subjek pertama yang kami buat. Dia sudah ada di dasar laut sebelum stasiun ini. Kami membangun di atasnya, lalu mulai mengetuk.\n\nR."],
	"N21": ["Kartu regulator", "Tiap tuas menaikkan jarumnya sendiri dan jarum di sebelah kanannya satu garis. Tuas keempat kembali ke jarum pertama. Lewat garis lima, jarum jatuh ke nol.\n\nSemua harus berhenti di garis tiga."],
	"N22": ["Status rel hanggar", "Rel peluncuran memakai tekanan akumulator Dek Mesin. Akumulator dimatikan dari M06.\n\nKunci cadangan tergantung di dekat tuas rel."],
}
const PITA := [
	["Bayu, teknisi pipa", "Bilang ke Dinda, lampu teras jangan dimatikan."], ["Sena, juru muat", "Aku simpan kuncinya. Kalau aku lupa kenapa, jangan kasih ke aku."],
	["dr. Laksmi", "Saya masih mencatat. Selama saya mencatat, saya masih saya."], ["Yusuf, juru masak", "Persediaan sup cukup empat puluh hari. Orangnya yang tidak cukup."],
	["Maya, operator", "Ada irama di pompa. Aku menghafalnya tanpa sengaja."], ["Arif, penyelam", "Helmnya tidak mau lepas. Tidak apa. Di dalam sini lebih sepi."],
	["Rendra, keamanan", "Tembakan ke-31. Dia menoleh, seperti orang dipanggil."], ["Tiwi, analis", "Datanya cocok. Aku berharap datanya tidak cocok."],
	["Gilang, teknisi turbin", "Kalau turbin hidup lagi, berarti ada yang masih mau pulang."], ["Hasan, mekanik", "Aku mengelas pintu barat. Lasnya dibuka dari dalam."],
	["Nadia, magang", "Hari ini ulang tahunku. Mereka mengetuk dua puluh dua kali."], ["Ratih Anindya", "Kalau kau mendengar ini, jangan turun untukku. Bawa arsipnya naik."],
]

## Tujuan kampanye: [bab, ruang, tujuan, penanda sasaran, [bantuan 1..3]]
const TUJUAN := {
	"K01": [1, "H05", "Cari sekering konsol di Sayap Hunian.", "P_H05_1", ["Konsol A04 mati karena sekeringnya putus.", "Pintu utara pos jaga A02 menuju Sayap Hunian.", "Ambil kunci dapur di kamar awak H05."]],
	"K02": [1, "H04", "Alirkan daya ke klinik dari dapur H04.", "K_BEBAN_H04", ["Sekering cadangan ada di klinik, tetapi pintunya tidak berdaya.", "Panel beban ada di dapur H04, lewat kantin H03.", "Hidupkan semua kecuali Penerangan. Jumlahnya 34."]],
	"K03": [1, "H06", "Buka brankas klinik H06.", "K_BRANKAS_H06", ["Dokter menyimpan sekering di brankas.", "Kodenya hari kantin dibuka. Lihat papan di kantin H03.", "Masukkan 1408."]],
	"K04": [1, "A04", "Pasang sekering di konsol A04.", "K_SEKERING_A04", ["Konsol bisa menunjukkan jalan keluar yang tersisa.", "Kembali lewat pos jaga A02 ke ruang kontrol A04.", "Pasang sekering pada soket di dekat konsol."]],
	"K05": [3, "R03", "Racik pelarut di lab basah R03.", "K_TAKARAN_R03", ["Koper terkunci tiga segel. Yang pertama ada di karantina.", "Naik lift barang di ujung H01, atau dari Karantina langsung ke lab basah lewat R02.", "Tuang 8 ke 5, 5 ke 3, 3 ke 8, 5 ke 3, 8 ke 5, lalu 5 ke 3. Gelas 5 berisi empat liter."]],
	"K06": [3, "R04", "Surutkan kolam R04.", "K_KATUP3_R04", ["Kunci gudang senjata tenggelam di dasar kolam.", "Tiga katup di dinding R04. Urutannya ada di dua sobekan diagram, R04 dan R05.", "Putar kuning, merah, lalu biru."]],
	"K07": [3, "R06", "Ambil Segel Keamanan di R06.", "P_R06_2", ["Segel kepala keamanan disimpan bersama senjatanya.", "Ambil kunci di dasar kolam, lalu lewat kamar jenazah R07.", "Buka pintu timur R07 dengan kunci gudang senjata."]],
	"K08": [3, "R07", "Cari kunci kamar Ratih di R07.", "P_R07_1", ["Segel kedua ada di kamar Ratih.", "Kuncinya ditinggalkan di kamar jenazah R07.", "Ambil kunci dan dengarkan label pita di R07."]],
	"K09": [3, "H07", "Ambil Segel Peneliti di kamar Ratih H07.", "K_KETUKAN_H07", ["Ratih menyembunyikan segelnya di balik kunci ketukan.", "Kamarnya di ujung utara Sayap Hunian, H07.", "Ketuk panjang, pendek, pendek, panjang, pendek."]],
	"K10": [3, "M05", "Setimbangkan tekanan di M05.", "K_TEKANAN_M05", ["Pelumas turbin terkunci di lemari kendali tekanan.", "Naik lift ke Dek Mesin, lalu ke M05 di barat koridor.", "Tekan Atur ulang, lalu tarik tuas 1 dua kali, tuas 2 tiga kali, dan tuas 3 empat kali."]],
	"K11": [3, "M04", "Ambil sabuk turbin di M04.", "P_M04_3", ["Turbin tidak berputar tanpa sabuk.", "Gudang kimia M04 di barat koridor turbin.", "Ambil sabuk dari rak M04."]],
	"K12": [3, "M02", "Nyalakan turbin di M02.", "K_TURBIN_M02", ["Laci segel teknik terbuka setelah turbin stabil.", "Ruang turbin M02 di timur koridor.", "Pasang sabuk, beri pelumas, lalu nyalakan."]],
	"K13": [3, "B04", "Pasang tiga segel di B04.", "K_SEGEL_B04", ["Dengan tiga segel, koper bisa dilepas.", "Kembali ke ruang arsip B04 di sebelah laboratorium.", "Pasang ketiga lempeng pada soket di dekat koper."]],
	"K14": [5, "C03", "Ambil kunci akumulator di C03.", "K_KUNCIAKI_C03", ["Rel tidak bertekanan karena akumulator Dek Mesin mati.", "Kunci cadangan tergantung di dekat tuas rel hanggar.", "Ambil kunci di dekat tuas rel C03."]],
	"K15": [5, "M06", "Hidupkan akumulator di sarang M06.", "K_AKUMULATOR_M06", ["Sumber ketukan ada di ruang yang sama.", "Lewat ruang pompa C01 utara atau lift ke Dek Mesin. Pintu berat ada di barat M01.", "Buka tiga katup uap, tembak inti saat terbuka, lalu tarik tuas akumulator."]],
}
