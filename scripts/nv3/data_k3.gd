class_name K3Data
extends RefCounted
## Data kampanye penuh V3 (rancangan NV3 05: cari enam dokumen, lalu kabur): barang, senjata, pintu, penempatan, musuh, catatan, tujuan.
## Nama penanda (P_, K_, D_, S_, L_, T_) mengikuti docs/nv3/KONTRAK.md. Aturan yang memakainya ada di kampanye.gd.

## jenis: senjata | peluru | bahan | obat | kunci | tingkat
const BARANG := {
	"pisau": {"nama": "Pisau selam", "jenis": "senjata", "tumpuk": 1, "model": "k3_pisau", "ket": "Baja tahan karat. Senyap, tetapi kau harus dekat."},
	"p9": {"nama": "Pistol P-9", "jenis": "senjata", "tumpuk": 1, "model": "k3_p9", "ket": "Pistol dinas 9 mm. Bidik kepala, hemat peluru."},
	"sg4": {"nama": "Senapan SG-4", "jenis": "senjata", "tumpuk": 1, "model": "k3_sg4", "ket": "Senapan pompa penjaga karantina. Mendorong mundur dari jarak dekat. Sangat bising."},
	"ar7": {"nama": "Senapan serbu AR-7", "jenis": "senjata", "tumpuk": 1, "model": "k3_ar7", "ket": "Senapan otomatis regu pengawal. Tahan tombol tembak untuk memberondong. Senjata terbaik di stasiun."},
	"tb1": {"nama": "Pelontar tombak TB-1", "jenis": "senjata", "tumpuk": 1, "model": "k3_tb1", "ket": "Alat kerja penyelam. Hampir tanpa suara, isi ulangnya lambat."},
	"peluru_p9": {"nama": "Peluru 9 mm", "jenis": "peluru", "tumpuk": 40, "model": "k3_peluru_p9", "ket": "Untuk Pistol P-9."},
	"peluru_sg4": {"nama": "Selongsong isi", "jenis": "peluru", "tumpuk": 16, "model": "k3_peluru_sg4", "ket": "Untuk Senapan SG-4."},
	"peluru_ar7": {"nama": "Peluru 5,7 mm", "jenis": "peluru", "tumpuk": 120, "model": "k3_peluru_ar7", "ket": "Untuk Senapan serbu AR-7."},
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
	"kunci_ratih": {"nama": "Kunci Kamar Peneliti", "jenis": "kunci", "model": "k3_kunci_ratih", "ket": "Kunci kamar H07 di Sayap Hunian."},
	"kunci_lift": {"nama": "Kunci lift mesin", "jenis": "kunci", "model": "k3_kunci_lift", "ket": "Membuka tujuan Dek Mesin pada panel lift."},
	"kunci_aki": {"nama": "Kunci akumulator", "jenis": "kunci", "model": "k3_kunci_aki", "ket": "Untuk pintu berat M06."},
	"kunci_kecil": {"nama": "Kunci kecil", "jenis": "kunci", "model": "k3_kunci_kecil", "banyak": true, "ket": "Membuka satu loker kecil, lalu patah."},
	"pelarut": {"nama": "Pelarut karang", "jenis": "kunci", "model": "k3_pelarut", "ket": "Melarutkan karang di pintu kolam R04."},
	"sabuk": {"nama": "Sabuk turbin", "jenis": "kunci", "model": "k3_sabuk", "ket": "Sabuk penggerak untuk turbin M02."},
	"pelumas": {"nama": "Pelumas", "jenis": "kunci", "model": "k3_pelumas", "ket": "Tanpa ini poros turbin macet."},
	"segel_aman": {"nama": "Dokumen Keamanan", "jenis": "kunci", "dokumen": true, "model": "k3_dokumen_aman", "ket": "Dokumen Nereid milik kepala keamanan."},
	"segel_ratih": {"nama": "Dokumen Penelitian", "jenis": "kunci", "dokumen": true, "model": "k3_dokumen_ratih", "ket": "Dokumen Nereid milik kepala peneliti."},
	"segel_teknik": {"nama": "Dokumen Teknik", "jenis": "kunci", "dokumen": true, "model": "k3_dokumen_teknik", "ket": "Dokumen Nereid milik kepala teknik."},
}

const SENJATA := {
	"pisau": {"dmg": 14.0, "jeda": 0.55, "jangkau": 1.9, "mag": 0, "bunyi": 3.0, "sebar": 0.0, "butir": 1, "dorong": 0.4, "isi": 0.0, "kepala": 1.3},
	"p9": {"dmg": 20.0, "jeda": 0.32, "jangkau": 60.0, "mag": 10, "bunyi": 22.0, "sebar": 0.6, "butir": 1, "dorong": 0.8, "isi": 1.6, "kepala": 2.4, "peluru": "peluru_p9"},
	"sg4": {"dmg": 13.0, "jeda": 0.95, "jangkau": 22.0, "mag": 5, "bunyi": 30.0, "sebar": 4.2, "butir": 8, "dorong": 3.0, "isi": 0.65, "kepala": 1.5, "peluru": "peluru_sg4", "satuan": true},
	"ar7": {"dmg": 21.0, "jeda": 0.105, "jangkau": 70.0, "mag": 40, "bunyi": 28.0, "sebar": 1.0, "butir": 1, "dorong": 0.9, "isi": 2.1, "kepala": 2.0, "peluru": "peluru_ar7", "otomatis": true},
	"tb1": {"dmg": 120.0, "jeda": 0.5, "jangkau": 45.0, "mag": 1, "bunyi": 6.0, "sebar": 0.0, "butir": 1, "dorong": 2.2, "isi": 2.2, "kepala": 2.0, "peluru": "tombak"},
}
const URUT_SENJATA: Array[String] = ["pisau", "p9", "sg4", "ar7", "tb1"]

## Bahan racikan dari simpanan lama langsung menjadi barang jadi: bahan -> [barang, jumlah per bahan]
const UBAH_BAHAN := {"mesiu": ["peluru_p9", 6], "selongsong": ["peluru_sg4", 2], "besi": ["tombak", 2], "kain": ["peluru_p9", 4], "antiseptik": ["perban", 1]}
## kunci -> tempat menemukannya, untuk pesan pintu terkunci
const SUMBER_KUNCI := {
	"kunci_dapur": "Kamar Awak", "kunci_ratih": "Kamar Jenazah", "pelarut": "Lab Basah", "kunci_senjata": "dasar Kolam Biak setelah airnya surut",
	"kunci_aki": "Hanggar, dekat tuas rel",
}

## cara: terbuka | kunci | fakta | palang (dibuka dari ruang `sisi`)
const PINTU := {
	"D_A02_H01": {"a": "A02", "b": "H01", "cara": "fakta", "fakta": "insiden", "pesan": "Terkunci. Lanjutkan ke Simpang dulu."},
	"D_H01_H02": {"a": "H01", "b": "H02", "cara": "terbuka"},
	"D_H01_H03": {"a": "H01", "b": "H03", "cara": "terbuka"},
	"D_H03_H04": {"a": "H03", "b": "H04", "cara": "kunci", "kunci": "kunci_dapur"},
	"D_H01_H05": {"a": "H01", "b": "H05", "cara": "terbuka"},
	"D_H01_H06": {"a": "H01", "b": "H06", "cara": "fakta", "fakta": "daya_klinik", "pesan": "Klinik tidak berlistrik. Nyalakan dari panel di Dapur."},
	"D_H05_H06": {"a": "H05", "b": "H06", "cara": "palang", "sisi": "H06"},
	"D_H01_H07": {"a": "H01", "b": "H07", "cara": "kunci", "kunci": "kunci_ratih"},
	"D_H01_LFH": {"a": "H01", "b": "LFH", "cara": "fakta", "fakta": "daya_lift", "pesan": "Lift belum berdaya. Nyalakan panel di Ruang Daya, dek B."},
	"D_R01_LFR": {"a": "R01", "b": "LFR", "cara": "terbuka"},
	"D_R01_R02": {"a": "R01", "b": "R02", "cara": "terbuka"},
	"D_R02_R03": {"a": "R02", "b": "R03", "cara": "terbuka"},
	"D_R01_R03": {"a": "R01", "b": "R03", "cara": "palang", "sisi": "R03"},
	"D_R01_R04": {"a": "R01", "b": "R04", "cara": "kunci", "kunci": "pelarut", "karang": true},
	"D_R04_R07": {"a": "R04", "b": "R07", "cara": "fakta", "fakta": "kolam_surut", "pesan": "Tertahan air. Buka tiga katup kolam dulu."},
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
	"D_M01_C01": {"a": "M01", "b": "C01", "cara": "palang", "sisi": "M01", "mesin": "PINTU_BC", "pesan": "Palang masih terkunci. Ambil aktuator di Gudang dulu."},
}
const RUANG_AMAN: Array[String] = ["H02", "R05", "M03", "LFH", "LFR", "LFM"]
const NAMA_RUANG := {
	"H01": "Koridor Hunian", "H02": "Ruang Aman Hunian", "H03": "Kantin", "H04": "Dapur", "H05": "Kamar Awak", "H06": "Klinik", "H07": "Kamar Peneliti", "LFH": "Lift Hunian",
	"R01": "Koridor Karantina", "R02": "Dekontaminasi", "R03": "Lab Basah", "R04": "Kolam Biak", "R05": "Ruang Aman Karantina", "R06": "Gudang Senjata", "R07": "Kamar Jenazah", "LFR": "Lift Karantina",
	"M01": "Koridor Turbin", "M02": "Ruang Turbin", "M03": "Ruang Aman Mesin", "M04": "Gudang Kimia", "M05": "Kendali Tekanan", "M06": "Sarang", "LFM": "Lift Mesin",
}

## penanda -> [id, jumlah] atau [id, jumlah, fakta yang disyaratkan]. "c:" = catatan, "pita" = pita awak.
const TARUH := {
	"P_A01_1": ["peluru_p9", 8], "P_A01_2": ["c:N01", 1], "P_A03r_1": ["kunci_kecil", 1], "P_A04_1": ["pita", 1], "P_A05a_1": ["peluru_p9", 8],
	"P_H01_1": ["c:N02", 1], "P_H01_2": ["peluru_p9", 6],
	"P_H02_1": ["c:N03", 1], "P_H02_2": ["perban", 1], "P_H02_3": ["peluru_p9", 12],
	"P_H03_1": ["c:N04", 1], "P_H03_2": ["pita", 1], "P_H03_3": ["peluru_p9", 8], "P_H03_4": ["peluru_p9", 6], "P_H03_5": ["perban", 1],
	"P_H04_1": ["c:N05", 1], "P_H04_2": ["perban", 1], "P_H04_3": ["peluru_p9", 8], "P_H04_4": ["kunci_kecil", 1], "P_H04_5": ["pita", 1],
	"P_H05_1": ["kunci_dapur", 1], "P_H05_2": ["c:N06", 1], "P_H05_3": ["peluru_p9", 8], "P_H05_4": ["peluru_p9", 6], "P_H05_5": ["p3k", 1], "P_H05_6": ["pita", 1],
	"P_H06_1": ["perban", 1], "P_H06_2": ["c:N07", 1], "P_H06_3": ["p3k", 1], "P_H06_4": ["peluru_p9", 8], "P_H06_5": ["peluru_p9", 8],
	"P_H07_1": ["c:N08", 1], "P_H07_2": ["peluru_sg4", 4], "P_H07_3": ["pita", 1], "P_H07_4": ["peluru_ar7", 40],
	"P_B01_1": ["peluru_p9", 8], "P_B01_2": ["peluru_p9", 8], "P_B01_3": ["kunci_kecil", 1], "P_B02_1": ["c:N09", 1],
	"P_B03_1": ["perban", 1], "P_B03_2": ["peluru_p9", 8], "P_B03_3": ["pita", 1],
	"P_R01_1": ["c:N10", 1], "P_R01_2": ["peluru_p9", 8],
	"P_R02_1": ["peluru_p9", 10], "P_R02_2": ["perban", 1], "P_R02_3": ["c:N11", 1],
	"P_R03_1": ["c:N12", 1], "P_R03_2": ["peluru_p9", 8], "P_R03_3": ["peluru_sg4", 6], "P_R03_4": ["perban", 1], "P_R03_5": ["pita", 1],
	"P_R04_1": ["c:N13", 1], "P_R04_2": ["peluru_p9", 10], "P_R04_3": ["pita", 1], "P_R04_4": ["kunci_senjata", 1, "kolam_surut"],
	"P_R05_1": ["sg4", 1], "P_R05_2": ["peluru_p9", 12], "P_R05_3": ["c:N14", 1],
	"P_R06_1": ["ar7", 1], "P_R06_2": ["segel_aman", 1], "P_R06_3": ["peluru_ar7", 60], "P_R06_4": ["popor", 1], "P_R06_5": ["peluru_ar7", 40], "P_R06_6": ["c:N15", 1],
	"P_R07_1": ["kunci_ratih", 1], "P_R07_2": ["c:N16", 1], "P_R07_3": ["c:N17", 1], "P_R07_4": ["perban", 1], "P_R07_5": ["pita", 1],
	"P_M01_1": ["c:N18", 1], "P_M01_2": ["peluru_sg4", 4],
	"P_M02_1": ["peluru_p9", 10], "P_M02_2": ["peluru_sg4", 4], "P_M02_3": ["c:N19", 1], "P_M02_4": ["pita", 1], "P_M02_5": ["peluru_ar7", 40],
	"P_M03_1": ["perban", 1], "P_M03_2": ["peluru_sg4", 4], "P_M03_3": ["c:N20", 1],
	"P_M04_1": ["tb1", 1], "P_M04_2": ["tombak", 3], "P_M04_3": ["sabuk", 1], "P_M04_4": ["perban", 1], "P_M04_5": ["kunci_kecil", 1], "P_M04_6": ["pita", 1],
	"P_M05_1": ["pelumas", 1, "tekanan"], "P_M05_2": ["c:N21", 1], "P_M05_3": ["peluru_sg4", 5], "P_M05_4": ["peluru_ar7", 40],
	"P_B05_1": ["p3k", 1], "P_B05_2": ["peluru_sg4", 4], "P_B05_3": ["peluru_ar7", 40],
	"P_C01_1": ["peluru_ar7", 40], "P_C01_2": ["tombak", 3], "P_C01_3": ["pita", 1],
	"P_C03_1": ["peluru_sg4", 6], "P_C03_2": ["p3k", 1], "P_C03_3": ["peluru_ar7", 60], "P_C03_4": ["c:N22", 1],
}
const LOKER := {"L_H05": [["magasin", 1]], "L_R02": [["p3k", 1], ["peluru_p9", 10]], "L_M04": [["pegas", 1]], "L_B01": [["peluru_p9", 15]]}
const ISI_BRANKAS := [["sekering", 1], ["perban", 1]]
const PITA_TOTAL := 12

## penanda -> [jenis, mode minimum (0 Cerita), fakta yang memunculkan ("" = sejak awal)]
const MUSUH := {
	"S_H01_1": ["awak", 0, "daya_klinik"], "S_H01_2": ["anakan", 1, "sekering_pasang"], "S_H01_3": ["awak", 1, "koper"],
	"S_H03_1": ["awak", 0, ""], "S_H03_2": ["awak", 2, ""], "S_H03_3": ["awak", 2, "daya_klinik"], "S_H03_4": ["selam_berat", 1, "segel_aman"],
	"S_H04_1": ["awak", 2, ""], "S_H04_2": ["anakan", 1, "segel_aman"],
	"S_H05_1": ["awak", 0, ""], "S_H05_2": ["awak", 2, ""], "S_H05_3": ["anakan", 1, "segel_aman"],
	"S_H06_1": ["awak", 1, ""], "S_H06_2": ["awak", 2, "brankas"],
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
## Musuh kampanye di ruang lama dek A, B, C. Titiknya dicari dunia3 di dalam ruang itu (tanpa penanda peta).
const MUSUH_LAMA := {
	"S_A05a_1": ["awak", 2, "sekering_pasang"], "S_A05a_2": ["anakan", 1, "sekering_pasang"],
	"S_B01_1": ["awak", 2, "ditandai"], "S_B01_2": ["anakan", 1, "daya_lift"], "S_B01_3": ["awak", 0, "segel_aman"],
	"S_B02_1": ["awak", 0, "segel_aman"], "S_B02_2": ["anakan", 2, "daya_lift"],
	"S_B04_1": ["awak", 0, "segel_teknik"], "S_B04_2": ["awak", 0, "segel_teknik"], "S_B04_3": ["selam_berat", 1, "segel_teknik"],
	"S_B05_1": ["awak", 0, "koper"], "S_B05_2": ["anakan", 0, "koper"],
	"S_C02_1": ["awak", 0, "kering"], "S_C02_2": ["awak", 0, "kering"],
}
## Makhluk rute dasar yang tidak muncul di kampanye, supaya awal permainan tenang: pemain belajar dulu, pertarungan memuncak dari Karantina.
const SLOT_SEPI := ["A03-02", "A03-03", "A05a-02", "A05a-03", "A05a-04", "B01-02", "B01-03", "B01-04", "B01-06"]
## Sarang yang wajib dihancurkan di tiap sayap: penanda sarang -> penanda peta tempatnya. Tumbuh setelah fakta di SARANG_SYARAT.
const SARANG := {
	"N_H01_1": "S_H01_3", "N_H03_1": "S_H03_3", "N_H05_1": "S_H05_2",
	"N_R01_1": "S_R01_3", "N_R02_1": "S_R02_2", "N_R03_1": "S_R03_2",
	"N_M01_1": "S_M01_3", "N_M02_1": "S_M02_4", "N_M04_1": "S_M04_3", "N_M05_1": "S_M05_2",
}
## sayap -> fakta yang menumbuhkan sarangnya
const SARANG_SYARAT := {"H": "daya_klinik", "R": "pelarut_jadi", "M": ""}
## Bertahan: mesin -> [detik, kalimat, jenis musuh yang datang berulang]. Selama itu musuh berdatangan; selesai = mesin menyala.
const BERTAHAN := {
	"K_BEBAN": [18.0, "Listrik Klinik", ["anakan"]], "K_TAKARAN": [40.0, "Pelarut", ["anakan", "awak", "anakan"]],
	"K_KETUKAN": [35.0, "Kotak dokumen", ["awak", "awak"]], "K_TEKANAN": [35.0, "Tekanan", ["anakan", "awak"]],
	"K_TURBIN": [60.0, "Turbin", ["awak", "anakan", "selam_berat", "awak"]], "K_SEGEL": [50.0, "Koper", ["awak", "anakan", "awak"]],
}
## Musuh yang bangkit lagi saat kemajuan besar, supaya jalan balik tidak kosong: fakta -> ruang.
const BANGKIT := {
	"segel_aman": ["R01", "R02", "R04", "H01"], "kunci_ratih": ["R01", "H01", "H03"], "segel_ratih": ["H01", "H05", "M01"],
	"sabuk": ["M01"], "tekanan": ["M04", "M01"], "segel_teknik": ["M01", "R01", "R03"], "kunci_aki": ["M01", "M02", "M04"], "akumulator": ["M01", "M05", "R01"],
}
## Menyalakan sesuatu memancing serangan: fakta -> jenis yang datang, berurutan. Jumlahnya mengikuti mode (Cerita dikurangi satu, Sulit ditambah satu).
const GELOMBANG := {
	"kolam_surut": ["awak", "anakan", "awak"], "sekering": ["awak"], "segel_aman": ["awak", "awak"], "sabuk": ["anakan", "awak"],
}
## Kemunculan Pemburu: fakta -> ruang-ruang calon (penanda S_<ruang>_*), dipilih yang jauh dan tak terlihat.
const PEMBURU := [
	{"id": "r1", "fakta": "segel_aman", "ruang": ["R01", "R04", "R07"], "wilayah": "R"},
	{"id": "h2", "fakta": "segel_ratih", "ruang": ["H01", "H03", "H04"], "wilayah": "H"},
	{"id": "m1", "fakta": "segel_teknik", "ruang": ["M01", "M04", "M05"], "wilayah": "M"},
]

const WARNA_KATUP := {"K_KATUP1_R04": "merah", "K_KATUP2_R04": "biru", "K_KATUP3_R04": "kuning"}

## [judul, isi, jenis]. Hanya tiga jenis: fasilitas (cara kerja tempat), jejak (kegiatan yang tersisa), makhluk (bentuk dan cara melawan).
const CATATAN := {
	"N01": ["Tugas", "TUJUAN\nAmbil enam Dokumen Nereid, lalu keluar dengan kapal selam NADIR-2 di Hanggar.\n\nLETAK DOKUMEN\n1-3: Laboratorium, dek B.\n4: Gudang Senjata, Sayap Karantina.\n5: Kamar Peneliti, Sayap Hunian.\n6: Ruang Turbin, Dek Mesin.", "fasilitas"],
	"N02": ["Sayap Hunian", "Tempat tinggal awak: Kantin, Dapur, Kamar Awak, Klinik, dan Kamar Peneliti.\n\nPintu ke Pos Jaga dipalang dengan meja dan ranjang. Bekas cakaran ada di sisi dalam.", "fasilitas"],
	"N03": ["Ruang aman", "Lampu hangat menandai ruang aman. Makhluk tidak masuk ke sini.\n\nPerekam: menyimpan permainan.\nPeti: mengisi ulang bekal.", "fasilitas"],
	"N04": ["Kegiatan di Kantin", "Kursi ditumpuk di depan pintu Dapur. Piring masih berisi. Jejak seret mengarah ke Kamar Awak.\n\nPetugas dapur terakhir terlihat di Kamar Awak. Kunci Dapur ada padanya.", "jejak"],
	"N05": ["Panel listrik Dapur", "Panel ini memasok listrik ke Klinik. Tekan sekali, lalu bertahan sampai listriknya menyala. Bunyinya memancing makhluk.\n\nSARANG\nGumpalan karang dengan telur menyala. Melahirkan Anakan dan melilit mesin. Tembak sampai pecah.", "fasilitas"],
	"N06": ["Awak Terinfeksi", "Bentuk: awak stasiun yang tubuhnya ditumbuhi karang.\nGerak: lambat, menyerang dari dekat.\n\nCARA MELAWAN\nTembak kepala. Mundur saat lengannya terangkat.", "makhluk"],
	"N07": ["Kegiatan di Klinik", "Tiga ranjang kosong. Tali pengikatnya putus dari dalam.\n\nSekering cadangan untuk konsol Ruang Kontrol disimpan di brankas ruang ini.", "jejak"],
	"N08": ["Dokumen Nereid", "Dokumen Nereid mencatat asal makhluk dan cara membiakkannya. Dokumen dibagi enam dan disimpan di tempat berbeda.\n\nDokumen Penelitian ada di kotak terkunci di kamar ini.", "fasilitas"],
	"N09": ["Lift barang", "Lift memakai listrik dari Ruang Daya.\n\nSayap Hunian dan Karantina: terbuka setelah listrik menyala.\nDek Mesin: terbuka setelah Dokumen Penelitian diambil.", "fasilitas"],
	"N10": ["Sayap Karantina", "Tempat menahan dan meneliti makhluk hidup.\n\nIsinya Lab Basah, Kolam Biak, Gudang Senjata, dan Kamar Jenazah.", "fasilitas"],
	"N11": ["Karang di pintu Kolam", "Karang menutup pintu Kolam Biak dalam empat hari. Alat potong tidak mempan.\n\nHanya pelarut dari Lab Basah yang bisa membukanya.", "jejak"],
	"N12": ["Mesin pelarut", "Bahan sudah terpasang. Tekan sekali untuk membuat pelarut.\n\nPERINGATAN: bunyinya memancing makhluk.", "fasilitas"],
	"N13": ["Kolam Biak", "Tempat membiakkan Anakan. Kolam dikuras dengan tiga katup.\n\nBuka ketiganya. Urutannya bebas.", "fasilitas"],
	"N14": ["Kegiatan penjaga", "Penjaga terakhir mundur lewat jembatan kolam. Kunci Gudang Senjata jatuh ke dasar kolam.\n\nAmbil setelah airnya surut.", "jejak"],
	"N15": ["Pemburu", "Bentuk: tinggi, kurus, lengan panjang.\nGerak: cepat, mengejar antar-ruang.\n\nCARA MELAWAN\nTembak kepala sampai ia mundur. Ia menjatuhkan barang saat mundur. Ia tidak masuk ke ruang aman.", "makhluk"],
	"N16": ["Kegiatan di Kamar Jenazah", "Sebelas laci terpakai. Sebagian terbuka dari dalam.\n\nBarang milik kepala peneliti ditaruh di sini, termasuk kunci Kamar Peneliti.", "jejak"],
	"N17": ["Penyelam Berat", "Bentuk: awak dalam baju selam logam.\nGerak: lambat, pukulannya keras.\n\nCARA MELAWAN\nBagian depannya kebal peluru. Putari badannya, lalu tembak tabung di punggung.", "makhluk"],
	"N18": ["Dek Mesin", "Sumber tenaga stasiun: Ruang Turbin, Kendali Tekanan, dan Gudang Kimia.\n\nSabuk turbin ada di Gudang Kimia. Pelumas ada di Kendali Tekanan.", "fasilitas"],
	"N19": ["Turbin", "Perlu sabuk dan pelumas. Tekan sekali, lalu bertahan satu menit sampai putarannya penuh. Bunyinya memancing makhluk.\n\nLaci Dokumen Teknik terbuka saat turbin hidup.", "fasilitas"],
	"N20": ["Induk", "Bentuk: makhluk besar bercangkang di Sarang, barat Dek Mesin. Semua Anakan berasal darinya.\n\nCARA MELAWAN\n1. Buka tiga katup uap untuk memecahkan cangkangnya.\n2. Hindari tanda serangan di lantai.\n3. Tembak inti yang menyala setelah ia menyerang.", "makhluk"],
	"N21": ["Regulator tekanan", "Menyetimbangkan tekanan di Dek Mesin. Tekan sekali.\n\nLemari pelumas terbuka saat semua jarum hijau.", "fasilitas"],
	"N22": ["Rel kapal selam", "Rel memakai tekanan dari akumulator di Sarang, Dek Mesin.\n\nKunci akumulator tergantung di dekat tuas rel.", "fasilitas"],
}
## Rekaman kegiatan stasiun, terbuka berurutan: [hari dan tempat, isi]
const PITA := [
	["Hari 1, Ruang Kontrol", "Getaran tercatat dari dasar laut. Polanya berulang setiap enam detik."],
	["Hari 2, Kantin", "Dua awak meninggalkan meja dan berdiri menghadap dinding selama satu jam."],
	["Hari 3, Dapur", "Suara cakaran terdengar dari saluran udara. Saluran ditutup pelat baja."],
	["Hari 3, Kamar Awak", "Karang tumbuh di kulit awak yang sakit. Penyebaran dari luka ke dada: sembilan jam."],
	["Hari 4, Kamar Peneliti", "Makhluk bergerak ke arah getaran. Mesin yang menyala selalu didatangi lebih dulu."],
	["Hari 4, Laboratorium", "Kaca tangki uji retak dari dalam. Empat makhluk lepas ke dek B."],
	["Hari 5, Lab Basah", "Pelarut menghancurkan karang dalam dua menit. Persediaan dibuat untuk pintu Kolam Biak."],
	["Hari 5, Kolam Biak", "Anakan menetas berkelompok. Satu tembakan cukup, tetapi jumlahnya banyak."],
	["Hari 6, Kamar Jenazah", "Jenazah yang ditumbuhi karang bergerak lagi setelah enam jam."],
	["Hari 7, Ruang Turbin", "Turbin dimatikan supaya makhluk berhenti berdatangan. Sabuknya dilepas."],
	["Hari 8, Gudang Kimia", "Pintu Sarang dilas. Lasnya terbuka keesokan harinya."],
	["Hari 9, Ruang Pompa", "Lorong ke Hanggar terendam. NADIR-2 masih utuh dan belum pernah diluncurkan."],
]

## Tujuan kampanye: [bab, ruang, tujuan, penanda sasaran, [bantuan 1..3]]. Kalimat pendek, satu tindakan, ruang disebut dengan namanya.
const TUJUAN := {
	"K01": [1, "H05", "Ambil kunci dapur di Kamar Awak.", "P_H05_1", ["Konsol mati karena sekeringnya putus.", "Sekering cadangan ada di Klinik, dan listriknya dari Dapur.", "Ikuti cahaya di lantai ke Kamar Awak."]],
	"K02": [1, "H04", "Nyalakan listrik Klinik dari Dapur.", "K_BEBAN_H04", ["Pintu Klinik tidak berdaya.", "Panelnya di Dapur, lewat Kantin.", "Tekan panel di Dapur."]],
	"K03": [1, "H06", "Ambil sekering di brankas Klinik.", "K_BRANKAS_H06", ["Dokter menyimpan sekering di brankas.", "Klinik di sisi barat Koridor Hunian.", "Tekan brankas."]],
	"K18": [1, "H01", "Hancurkan 3 sarang di Sayap Hunian.", "S_H01_3", ["Brankas Klinik terlilit karang yang tumbuh dari sarang.", "Sarangnya ada di Koridor, Kantin, dan Kamar Awak.", "Tembak kantung telur yang menyala."]],
	"K04": [1, "A04", "Pasang sekering di Ruang Kontrol.", "K_SEKERING_A04", ["Konsol bisa menemukan jalan keluar.", "Kembali ke Ruang Kontrol lewat pos jaga.", "Tekan soket di dekat konsol."]],
	"K05": [4, "R03", "Racik pelarut di Lab Basah.", "K_TAKARAN_R03", ["Tiga dokumen lain dipegang pejabat stasiun. Yang pertama di Karantina.", "Naik lift barang ke Sayap Karantina.", "Tekan meja racik di Lab Basah."]],
	"K19": [4, "R01", "Hancurkan 3 sarang di Sayap Karantina.", "S_R01_3", ["Karang menahan katup Kolam Biak.", "Sarangnya ada di Koridor, Dekontaminasi, dan Lab Basah.", "Tembak kantung telur yang menyala."]],
	"K06": [4, "R04", "Buka tiga katup di Kolam Biak.", "K_KATUP1_R04", ["Kunci gudang senjata tenggelam di kolam.", "Pelarut membuka karang di pintunya.", "Buka ketiga katup. Urutannya bebas."]],
	"K16": [4, "R04", "Ambil kunci di dasar kolam.", "P_R04_4", ["Airnya sudah surut.", "Kuncinya tergeletak di dasar kolam.", "Ambil kuncinya."]],
	"K07": [4, "R06", "Ambil Dokumen Keamanan di Gudang Senjata.", "P_R06_2", ["Kepala keamanan menyimpan dokumen bersama senjatanya.", "Lewat Kamar Jenazah.", "Ambil dokumennya, dan senapannya juga."]],
	"K08": [4, "R07", "Ambil kunci Kamar Peneliti di Kamar Jenazah.", "P_R07_1", ["Dokumen kelima ada di Kamar Peneliti.", "Kuncinya ditinggalkan di Kamar Jenazah.", "Ambil kuncinya."]],
	"K09": [4, "H07", "Ambil Dokumen Penelitian di Kamar Peneliti.", "K_KETUKAN_H07", ["Dokumennya ada di kotak terkunci di kamar itu.", "Kamarnya di ujung utara Sayap Hunian.", "Tekan kotak di mejanya."]],
	"K11": [4, "M04", "Ambil sabuk turbin di Gudang Kimia.", "P_M04_3", ["Dokumen Teknik terkunci di laci turbin.", "Naik lift ke Dek Mesin.", "Ambil sabuk dari rak."]],
	"K10": [4, "M05", "Buka lemari pelumas di Kendali Tekanan.", "K_TEKANAN_M05", ["Turbin macet tanpa pelumas.", "Kendali Tekanan di barat koridor.", "Tekan regulatornya."]],
	"K17": [4, "M05", "Ambil pelumas di Kendali Tekanan.", "P_M05_1", ["Lemarinya sudah terbuka.", "Pelumas ada di lemari itu.", "Ambil pelumasnya."]],
	"K20": [4, "M01", "Hancurkan 4 sarang di Dek Mesin.", "S_M01_3", ["Karang melilit poros turbin.", "Sarangnya ada di Koridor, Ruang Turbin, Gudang Kimia, dan Kendali Tekanan.", "Tembak kantung telur yang menyala."]],
	"K12": [4, "M02", "Nyalakan turbin di Ruang Turbin.", "K_TURBIN_M02", ["Laci dokumen terbuka setelah turbin hidup.", "Ruang Turbin di timur koridor.", "Tekan panel turbin."]],
	"K13": [5, "B04", "Masukkan dokumen ke koper di Ruang Arsip.", "K_SEGEL_B04", ["Enam dokumen sudah lengkap.", "Kembali ke Ruang Arsip di dek B.", "Tekan soket di dekat koper."]],
	"K14": [7, "C03", "Ambil kunci akumulator di Hanggar.", "K_KUNCIAKI_C03", ["Rel kapal tidak bertekanan.", "Kuncinya tergantung di dekat tuas rel.", "Ambil kuncinya."]],
	"K15": [7, "M06", "Kalahkan Induk di Sarang.", "K_AKUMULATOR_M06", ["Akumulator rel ada di sarang Induk, di barat Dek Mesin.", "Buka tiga katup uap untuk memecahkan cangkangnya.", "Tembak inti yang menyala, lalu tarik tuas akumulator."]],
}
## Tujuan rute dasar yang ditulis ulang untuk kampanye: id -> [bab, ruang, kalimat, titik sasaran ("" = bawaan)]
const DASAR := {
	"T01": [1, "A02", "Lewati Pos Jaga.", ""],
	"T02": [1, "A03", "Masuk lebih dalam ke stasiun.", "A03_PILAR"],
	"T03": [1, "A04", "Periksa konsol di Ruang Kontrol.", "A04_KONTROL"],
	"T04": [2, "B01", "Turun ke Bengkel.", ""],
	"T05": [2, "B01", "Ambil modul daya di Bengkel.", ""],
	"T06": [2, "B01", "Ambil roda katup di Bengkel.", ""],
	"T07": [2, "B02", "Pasang modul di Ruang Daya.", ""],
	"T08": [2, "B02", "Nyalakan panel daya.", ""],
	"T09": [3, "B03", "Masuk ke Laboratorium.", ""],
	"T10": [3, "B03", "Ambil dokumen: rekaman motor.", ""],
	"T11": [3, "B03", "Ambil dokumen: rekaman tangki.", ""],
	"T12": [3, "B03", "Ambil dokumen: rekaman kaca sel.", ""],
	"T16": [3, "B04", "Simpan tiga rekaman di Ruang Arsip.", ""],
	"T17": [5, "B04", "Ambil koper.", ""],
	"T18": [6, "B05", "Ambil aktuator di Gudang.", ""],
	"T19": [6, "C01", "Turun ke Ruang Pompa.", ""],
	"T20": [6, "C01", "Pasang roda pada pompa.", ""],
	"T21": [6, "C01", "Putar roda pompa ke arah bak.", ""],
	"T22": [6, "C01", "Nyalakan pompa.", ""],
	"T23": [6, "C01", "Bertahan sampai air surut.", "C01_LEPAS"],
	"T24": [6, "C01", "Tarik tuas pelepas tekanan.", ""],
	"T25": [6, "C02", "Tunggu lorong kering, lalu lewat.", ""],
	"T26": [6, "C02", "Lewati Lorong Bawah menuju Hanggar.", ""],
	"T27": [6, "C03", "Pasang aktuator di Hanggar.", ""],
	"T28": [8, "C03", "Tarik tuas rel kapal.", ""],
	"T29": [8, "C04", "Masuk ke kapal selam NADIR-2.", ""],
	"T30": [8, "C04", "Masuk ke kapal selam NADIR-2.", ""],
	"T31": [8, "C03", "Lepas kait kapal.", ""],
	"T32": [8, "C04", "Kunci koper di rak kapal.", ""],
	"T33": [8, "C04", "Luncurkan kapal. Kabur!", ""],
}
const BAB := ["", "Stasiun yang diam", "Bengkel", "Tiga rekaman", "Tiga dokumen", "Koper", "Air naik", "Induk", "Kabur"]
## pintu mekanik dek lama: "ruang_ruang" -> mesin yang menguncinya
const PINTU_LAMA := {"A04_A05a": "PINTU_A04_TIMUR", "B02_B03": "PINTU_LAB", "B03_B04": "PINTU_B04", "B04_B05": "PINTU_GUDANG", "B05_BC": "PINTU_BC", "C01_C02": "SEGEL_C02"}
const DOKUMEN_TOTAL := 6
const NAMA_LAMA := {
	"A01": "Dok", "A02": "Pos Jaga", "A03": "Simpang", "A03r": "Lorong Dok", "A03a": "Jalur Servis", "A03n": "Jalur Servis", "A05": "Lorong Timur", "A05b": "Ujung Lorong Timur", "A04": "Ruang Kontrol", "A05a": "Lorong Timur", "AB": "Tangga ke Bengkel",
	"B01": "Bengkel", "B02": "Ruang Daya", "B03": "Laboratorium", "B04": "Ruang Arsip", "B05": "Gudang", "BC": "Tangga ke Pompa",
	"C01": "Ruang Pompa", "C02": "Lorong Bawah", "C03": "Hanggar", "C04": "NADIR-2", "C05": "Galeri",
}


static func nama_ruang(kode: String) -> String:
	return str(NAMA_RUANG.get(kode, NAMA_LAMA.get(kode, kode)))
