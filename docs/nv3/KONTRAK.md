# Kontrak V3 "Gema Nadir" (kampanye penuh)

Rancangan: vault `Gameplay/01 NEREVOID V3/NV3 00..04`. Dokumen ini mengikat peta, model, dan skrip.

## 1. Aturan umum
- V1 dan V2 tidak boleh berubah hasil keluarannya. Berkas kanonik `scenes/levels/nadir_v2/*`, `data/nav_v2/*.res`, `data/nv2/*` tidak ditulis ulang.
- Jangan sentuh `project.godot`, jangan tambah autoload, jangan commit, jangan tutup Godot/Blender milik pengguna. Hentikan hanya proses yang dijalankan sendiri.
- Tidak mengunduh aset, tidak memakai generator berbayar. Semua model dibuat sendiri dengan Blender (latar belakang, `blender -b`).
- Teks dalam permainan berbahasa Indonesia.

## 2. Peta V3
- Generator sama (`tools/nadir_v2`), dijalankan dengan `NV2_WORK=v3`. Keluaran: `scenes/levels/nadir_v2/v3/`, `assets/nadir_v2/materials_v3/`, `data/nav_v2/v3/`.
- Dek tambahan `deck_h.gd` (y 0), `deck_r.gd` (y -6), `deck_m.gd` (y -14) hanya dimuat bila `Paths.work()` diawali `v3`.
- Kode ruang, posisi dan ukuran: tabel di NV3 01. Celah antarruang 0,6 m (aturan `Rm.link`).
- Bukaan (lebar 1,8–2,0; tinggi 2,6; M06 lebar 3,0 tinggi 3,0). `D_` = nama pintu, dan di setiap pintu bukaannya KOSONG (tanpa daun): daun dipasang saat main oleh skrip.

| Pintu | Antara | Awal |
|---|---|---|
| D_A02_H01 | A02 utara – H01 selatan (x -21.9) | terkunci sampai insiden |
| D_H01_H02 | H01 – H02 | terbuka |
| D_H01_H03 | H01 – H03 | terbuka |
| D_H03_H04 | H03 – H04 | kunci dapur |
| D_H01_H05 | H01 – H05 | terbuka |
| D_H01_H06 | H01 – H06 | daya klinik |
| D_H05_H06 | H05 – H06 | palang dari sisi H06 |
| D_H01_H07 | H01 – H07 | kunci Ratih |
| D_H01_LFH | H01 – LFH | daya B02 |
| D_R01_LFR | R01 – LFR | terbuka |
| D_R01_R02 | R01 – R02 | terbuka |
| D_R02_R03 | R02 – R03 | terbuka |
| D_R01_R03 | R01 – R03 | palang dari sisi R03 |
| D_R01_R04 | R01 – R04 | karang (pelarut) |
| D_R04_R07 | R04 – R07 | kolam surut |
| D_R07_R06 | R07 – R06 | kunci gudang senjata |
| D_R01_R06 | R01 – R06 | palang dari sisi R06 |
| D_R01_R05 | R01 – R05 | terbuka |
| D_R05_B05 | R05 selatan – B05 utara | palang dari sisi R05 |
| D_M01_LFM | M01 – LFM | terbuka |
| D_M01_M02 | M01 – M02 | terbuka |
| D_M01_M03 | M01 – M03 | terbuka |
| D_M01_M04 | M01 – M04 | terbuka |
| D_M04_M05 | M04 – M05 | palang dari sisi M05 |
| D_M01_M05 | M01 – M05 | terbuka |
| D_M01_M06 | M01 – M06 | kunci akumulator |
| D_M01_C01 | M01 selatan – C01 utara (x -21.9) | palang dari sisi M01 |

### Penanda (Marker3D, `Marcadores/NV3`)
Dibuat lewat `Rm.nv3_marker(nama, pos, meta)`. `pos` = titik benda bertumpu (permukaan meja/rak/lantai/dinding), sumbu -Z penanda menghadap ke arah pemain berdiri. Meta wajib: `room`, `yaw`, `stand` (Vector3 kaki pemain, bebas halangan), `pasang` ("meja" | "lantai" | "dinding"). Penanda dinding menempel tepat di muka dinding.
- Pintu: nama `D_*`; `pos` = tengah ambang di lantai, meta `lebar`, `tinggi`, `sumbu` ("x" bila pintu membentang sepanjang x), `a`, `b` (kode ruang).
- Stasiun: `K_PETI_H02 K_LOG_H02 K_PETI_R05 K_LOG_R05 K_PETI_M03 K_LOG_M03`; `K_BEBAN_H04` (dinding), `K_BRANKAS_H06` (lantai/dinding), `K_TAKARAN_R03` (meja), `K_KATUP1_R04 K_KATUP2_R04 K_KATUP3_R04` (dinding), `K_KETUKAN_H07` (dinding), `K_TEKANAN_M05` (dinding), `K_TURBIN_M02` (dinding), `K_AKUMULATOR_M06` (lantai), `K_UAP1_M06 K_UAP2_M06 K_UAP3_M06` (dinding/lantai), `K_LIFT_LFH K_LIFT_LFR K_LIFT_LFM` (dinding), `K_SEGEL_B04` (dinding/meja dekat koper B04, tidak menutup titik V2), `K_SEKERING_A04` (dinding dekat konsol A04), `K_KUNCIAKI_C03` (dinding dekat tuas rel C03).
- Titik barang `P_<ruang>_<n>`: tempat benda kecil diambil. Paling sedikit: H02:3 H03:5 H04:5 H05:6 H06:5 H07:4 R02:3 R03:5 R04:4 R05:3 R06:6 R07:5 M01:2 M02:5 M03:3 M04:6 M05:4 M06:6 H01:2 R01:2. Juga di ruang V2: A01:2 A03r:1 A04:1 A05a:1 B01:3 B02:1 B03:3 B05:3 C01:3 C03:4 (jangan menutup titik `I_*`, jarak ≥ 1,2 m dari `stand` titik `I_*`).
- Loker kecil: `L_H05 L_R02 L_M04 L_B01` (dinding atau lantai).
- Musuh: `S_<ruang>_<n>` di lantai bebas (≥ 0,7 m dari halangan, di navmesh). H01:3 H03:4 H04:2 H05:3 H06:2 H07:1 R01:3 R02:2 R03:3 R04:4 R06:2 R07:4 M01:3 M02:4 M04:3 M05:2 M06:8.
- Titik muncul pemain di ruang aman `T_H02 T_R05 T_M03`, lift `T_LFH T_LFR T_LFM`.
- Air kolam R04: node `K3_AIR_R04` (mesh permukaan air tersendiri, tidak digabung Batch, tidak berkolisi). Cekungan kolam di tengah R04 dangkal (≤ 0,35 m) atau berpagar; jalan pinggir selalu bisa dilewati.
- Arena M06: lapang ≥ 14 × 13 m, 6 pilar/penghalang pelindung di pinggir, titik `T_INDUK` di tengah-barat menghadap timur (ke pintu).

### Suasana
Sayap Hunian: bekas tempat tinggal (ranjang, meja makan, dapur, klinik), barikade. Karantina: ubin, tirai plastik, kaca, tangki, drainase. Dek Mesin: turbin, pipa, tangki, uap. Sarang: struktur sama tetapi tertutup jaringan organik. Ruang aman: lampu hangat, rapi. Gaya, bahan, papan, lampu menempel dan pelapukan mengikuti V2.

### Lulus bila
Bangun tanpa galat; tidak ada benda atau lampu melayang; audit sebidang (G02) bersih di ruang baru; navmesh 0..4 biasa dan berat dibuat; semua `stand`, `S_*`, `T_*` di navmesh dan bebas tabrakan; semua ruang baru terjangkau dari A02/lift/C01 dengan pintu terbuka; hasil V2 kanonik tetap sama.

## 3. Model benda (Blender) → `assets/nadir/models/item/<nama>.glb`
Kerangka `tools/item_hd` (mesh `<bagian>__<bahan>`, bahan panggang). Satuan meter, asal di titik tumpu, depan menghadap -Z Godot. Bagian bergerak dipisah dengan asal di porosnya.

| Nama | Bagian | Catatan |
|---|---|---|
| k3_pisau, k3_p9, k3_sg4, k3_tb1 | utuh; p9: `slide`; sg4: `pompa`; tb1: `tombak` | Dipakai juga di tangan pemain: asal di gagang, laras ke -Z. Mutu terbaik |
| k3_tangan | `kanan`, `kiri` | Sarung tangan dan lengan prajurit, menggenggam |
| k3_peluru_p9, k3_peluru_sg4, k3_tombak3, k3_mesiu, k3_selongsong, k3_besi, k3_kain, k3_antiseptik, k3_p3k | utuh | |
| k3_kantong, k3_magasin, k3_popor, k3_pegas | utuh | Peningkatan |
| k3_sekering, k3_sabuk, k3_pelumas, k3_pelarut, k3_pita | utuh | |
| k3_kunci_dapur, k3_kunci_senjata, k3_kunci_ratih, k3_kunci_lift, k3_kunci_aki, k3_kunci_kecil | utuh | Gantungan berbeda warna dan bentuk |
| k3_segel_aman, k3_segel_ratih, k3_segel_teknik | utuh | Lempeng logam 9 cm, lambang berbeda |
| k3_peti | utuh, `tutup` | Peti barang ruang aman 1,0 × 0,55 × 0,6 |
| k3_log | utuh, `rol` | Perekam log |
| k3_brankas | utuh, `daun`, `putar` | |
| k3_loker | utuh, `daun` | 0,35 × 0,3 × 0,45 |
| k3_beban, k3_ketukan, k3_tekanan, k3_turbin_panel, k3_lift_panel, k3_segel_soket, k3_sekering_soket | utuh; beban: `sakelar`; tekanan: `tuas`, `jarum`; ketukan: `palu` | Panel dinding, muka jelas |
| k3_takaran | utuh | Tiga gelas ukur di alas |
| k3_katup_merah, k3_katup_biru, k3_katup_kuning | utuh, `roda` | |
| k3_akumulator | utuh, `tuas` | 1,2 × 0,9 × 1,8 |
| k3_pintu | `daun` | Daun pintu sayap 1,8 × 2,6 × 0,08; asal di tengah bawah |
| k3_pintu_berat | `daun` | 3,0 × 3,0 × 0,14 |
| k3_palang | utuh | Palang melintang 1,8 m |
| k3_karang | utuh | Pertumbuhan karang menutup bukaan 1,9 × 2,6 |

## 4. Model makhluk → `assets/nadir/models/makhluk/<nama>.glb`
Bagian kaku bertingkat (tanpa kerangka), tiap bagian Node3D berasal di sendinya, supaya digerakkan skrip. Kaki di y = 0, wajah ke -Z. Bahan panggang `<nama>_bahan.tres`. Tanpa ketelanjangan dan tanpa gore berlebihan.
- Humanoid (`awak_a`, `awak_b`, `awak_c`, `selam_berat`, `pemburu`): `pinggul` > `badan` > `kepala`, `lenganL/R` > `hastaL/R`; `pinggul` > `pahaL/R` > `betisL/R`.
- `anakan`: `badan` > `kepala`, `kaki1..6`.
- `induk`: `badan` > `kepala`, `cangkangL`, `cangkangR`, `inti` (menyala), `lenganL/R` > `hastaL/R`, `tentakel1..6`.
- Tinggi: awak 1,75; selam_berat 2,0; pemburu 2,35; anakan 0,5; induk 4,5. Batas segitiga: awak ≤ 6.000, selam_berat/pemburu ≤ 9.000, anakan ≤ 2.500, induk ≤ 20.000. Tekstur ≤ 2048.
