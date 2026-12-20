# NV2 · Integrasi dan QA peta gabungan (pekerja INT-PETA)

Peta kanonik: `scenes/levels/nadir_v2/stasiun_nadir.tscn` (+ `dek_a/b/c.scn`, `poros_tangga.scn`, `modules/`), navmesh `data/nav_v2/nadir_v2_nav_<k>.res` dan `..._<k>_berat.res` (k = 0..4), manifes `data/nv2/mech_{a,b,c}.json`, `titik_{a,b,c,int}.json`, `nav_int.json`.
Mesin uji: Godot 4.8-stable (konsol), Windows 11 Pro 10.0.22631, NVIDIA GeForce GTX 1050 Ti (D3D12), renderer Mobile proyek, Jolt. Kapsul pemain aktual (r 0,5, t 2,0; jalan 3,0 / jalan berkoper 2,7 / lari 5,0 m/s). Tidak ada Android fisik dan tidak ada pemain manusia: gambar diam saya tinjau sendiri; hasil "gerak" memakai alat otomatis (lihat §6).
V1 tidak disentuh (`scenes/main.tscn`, `scenes/levels/nadir/**`, `scripts/game/**`, `scripts/player.gd`, `scripts/nadir/**`, `tools/gameplay/**`, `tools/nadir/**`, `data/nav/**`, `assets/nadir/**`, `project.godot`).

## 1. Ringkasan perubahan
| Area | Perubahan (semua di `tools/nadir_v2/**` kecuali dicatat) |
|---|---|
| Sambungan antar-dek | Bukaan B01–AB dan A05b–AB hanya didefinisikan di `deck_poros.gd` (Z 11,0; lebar 1,8; satu pemilik); jendela BC–C01 diturunkan (Y −8,25…−6,85) agar tidak memotong plafon C01 (M11). Rincian: `KONFLIK.md` I1, I2. |
| G02 (lapisan sebidang searah) | Diperbaiki di sumber: bingkai pintu/jendela (`rooms.gd`), lis dinding/rusuk (tertanam, berhenti di bingkai dan sudut), pipa plafon (`dress.gd`), tangga (`rooms.gd`, `deck_poros.gd`, `nv2_build.gd`), liner bukaan, soleira, dekal 5 mm per lapis (`kit.gd`), serta `batch.gd`: (a) muka tersembunyi (menempel pada permukaan benda padat, menghadap ke dalamnya) dibuang saat penggabungan, (b) muka kotak sebidang searah dipisahkan 3,5 mm (kotak lebih kecil diangkat; registri lintas dek; juga kotak di dalam `MECH_*`). Beberapa koreksi kecil di `props.gd`, `deck_a.gd`, `deck_b.gd`, `deck_c.gd`, `deck_c01.gd`, `deck_c03.gd`. Metode audit tidak diubah. |
| Lampu | Lampu strip C04 5,0 → 4,2 m (`deck_c.gd`): chunk > 8 lampu = 0, LampFix: 0 lampu tanpa permukaan. |
| Penanda dan mekanisme | `nv2_int.gd` (baru): `ST_RUANG_*` (26), `ST_TRIG_*` (9), `ST_CERUK_*`/`ST_LINDUNG_*`, `ST_PINTU_LAB`, `ST_K2_B03_TRANSDUSER`, grup `sekat` + meta `pintu`, `MECH_SEGEL_C02/Sweep`, kamera `KameraMuat_C02`; `Kit` memberi badan kolisi terpisah bermeta `kaca` / `permukaan` (kisi, karet, pelat); manifes `titik_int.json`. `audit_penanda.gd` memeriksa semuanya. |
| Navigasi | `bake_nav.gd`: pose bake = keadaan PEMBLOKIR tiap MECH; dua jaring per kondisi (biasa r 0,4; berat r 0,95 / t 2,4 / sel 0,1 untuk Penghantam). `nv2_int.gd`: `NavigationLink3D` `NavLink_<n>` (layer 1) dan `NavLink_<n>_berat` (layer 2) anak `MECH_<ID>` dengan meta `aktif`. `nav_berat.gd`: peta navigasi kedua untuk jaring berat. Permintaan ke INT-GAME: `KONFLIK.md` P1–P6. Catatan: pose bake adalah keadaan yang MEMBLOKIR, tidak selalu keadaan bawaan manifes: `SEKAT_A03A` dan `SEKAT_KONTROL` (bawaan `terbuka`) dibake `tertutup`, `REL_C03` (bawaan `awal`) dibake `maju`; `PINTU_*`/`SEGEL_C02`/`PALKA_C04`/`PINTU_C05` dibake sesuai bawaan (tertutup/terkunci). Alasan: setiap bukaan harus dapat diputus dan disambung hanya lewat tautan. `SEKAT_LAB` (daun putar di ruang terbuka) dan `KISI_A03R` (relung 1,2 m) tidak diberi tautan (navmesh tetap tersambung di sekitarnya). |
| Alat uji baru | `audit_int.gd`, `audit_penanda.gd`, `uji_nav_pintu.gd`, `uji_nav_jarak.gd`, `route_all.gd`, `lintasan_kamera.gd`, `tanda_tangan.gd`, `audit_semua.sh`, `bangun_dua_kali.sh`; diperbarui: `perf_test.gd` (titik V2), `qa_shots.gd` (`NV2_KOLISI`), `route_b.gd`, `audit_b.gd`. Alat diagnosis: `diag_g02_sumber.gd`, `diag_g02_segitiga.gd`, `jalankan_godot.sh`. |
| Manifes | Dek A kini menulis ke `data/nv2/` dengan struktur sama dengan B dan C (`{versi, dek, mekanisme|titik}`); `node` dek B = nama simpul saja. Folder `scenes/levels/nadir_v2/manifest/` lama dihapus. |

## 2. Perintah uji persis (urutan; semua dari akar proyek; tanpa `NV2_WORK` = kanonik)
```
G=D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe
$G --headless --path . --script res://tools/nadir_v2/build_nadir.gd            # build (±25 dtk)
$G --headless --path . --script res://tools/nadir_v2/bake_nav.gd               # 5 kondisi x (biasa, berat)
$G --headless --path . --script res://tools/nadir_v2/tanda_tangan.gd -- <keluaran.txt>   # G08; ulangi build+bake lalu bandingkan
tools/nadir_v2/bangun_dua_kali.sh                                               # = dua kali (build, bake, tanda tangan)
tools/nadir_v2/audit_semua.sh                                                   # audit_a/b/c, audit_int, audit_penanda, uji_nav_pintu, uji_nav_jarak, route_a/b/c/all
$G --path . --resolution 1280x720 --script res://tools/nadir_v2/qa_shots.gd -- tools/nadir_v2/views/views_int.json docs/nv2/bukti/map_int/gambar
$G --path . --resolution 1280x720 --script res://tools/nadir_v2/lintasan_kamera.gd -- docs/nv2/bukti/map_int/lintasan
$G --path . --resolution 1280x720 --script res://tools/nadir_v2/perf_test.gd
```
Log: `docs/nv2/bukti/map_int/log/`.

## 3. Hasil (build kanonik terakhir; sha256 tanda tangan 6657 baris = dua build identik)
| Uji | Hasil | Status |
|---|---|---|
| Dua build berturut-turut (G08 gabungan) | `tanda_tangan_1.txt` = `tanda_tangan_2.txt` (node, transform, mesh, bahan, penanda+meta, MECH, tautan, navmesh 0..4 biasa/berat, JSON manifes) | Lulus |
| `audit_a.gd` (G01–G08 dek A+AB) | 0 gagal dari 26 | Lulus |
| `audit_b.gd` (dek B+BC) | 0 gagal dari 3891 | Lulus |
| `audit_c.gd` (dek C) | 0 kegagalan; **G02: 0 duplikat, 0 sebidang searah** (awal 2342) | Lulus |
| `audit_int.gd` (G01+G02 seluruh stasiun, 26 AABB `ST_RUANG`) | 462 336 segitiga, 3 979 885 pasangan kandidat: **duplikat 0, sebidang searah di ruang pemain 0** (sebelum perbaikan, pada build tanpa optimasi: 238 duplikat dan 10 326 sebidang); G01: tak terhingga/tanpa bahan/skala terbalik/normal terbalik = 0 | Lulus |
| LampFix / lampu per chunk | 133 lampu, 0 tanpa permukaan; maks 8 lampu per chunk (awal 2 chunk > 8 di C04) | Lulus |
| `audit_penanda.gd` | 39 butir LULUS, 0 GAGAL: 34 `I_`, CP0..CP8+CP5B, 26 `SP_` (patrol ≥ 2, escape), K-2, `ST_RUANG_*`, `ST_TRIG_*`, perlindungan per sektor, meta `permukaan`/`kaca`, grup `sekat`, kamera muat, 18 ID mesin, Sweep, manifes dua arah | Lulus |
| `uji_nav_pintu.gd` | 99 LULUS, 0 GAGAL: tiap tautan × tiap keadaan MECH × agen biasa/berat: jalur melewati daun saat terbuka, tidak melewati saat tertutup. 6 titik uji (SEGEL_C02 tautan 3 berat, PINTU_SERVIS_C03 berat) berada di luar jaring berat: **tidak dinilai** (INFO) | Lulus (cakupan: lihat INFO) |
| `uji_nav_jarak.gd` | Jaring biasa: sudut/pusat poligon yang tercapai dari CP0 ≥ 0,30 m dari kolisi (0 pelanggaran dari 5307 sudut). Jaring berat (dari `SP_C03-03`): ≥ 0,80 m (0 pelanggaran dari 2427 sudut) dan 4 jalur Penghantam (C05 → kaki K-2 utara/selatan, lingkar barat/timur) ada, minimum sepanjang jalur 0,80 m | Lulus |
| `route_a.gd` | 22 rute, 0 gagal | Lulus |
| `route_b.gd` | 0 kegagalan (rute fisik + navmesh dengan pintu dibuka lewat tautan) | Lulus |
| `route_c.gd` | 0 kegagalan | Lulus |
| `tools/nv2/smoke_v2.gd` (milik INT-GAME, dijalankan hanya-baca pada peta kanonik) | LULUS=13 GAGAL=0 TERHALANG=0 (sebelumnya TERHALANG=2: `Sweep` SEGEL_C02 dan manifes mech_a); `laporan marker ancaman: hilang=[] ruang=26` (`log/smoke_v2_kanonik.log`) | Lulus |
| `route_all.gd` | 51 LULUS, 0 GAGAL (107 dtk nyata, simulasi 4x): CP0→CP1→CP2→CP3→CP4→CP5→CP5B→CP6→CP7→palka→ambang C04 + kembali; A03r kembali; dua rute B01; B03↔B04; BC↔C01; rel awal dan maju; bukti negatif A00 (3 sudut), B06 (3 celah), C05 (tertutup dan `melengkung`); pintu tertutup menahan tiap tahap; sambungan B01↔AB (jarak jamb 0,52 m) dan BC↔C01; waktu antar-pelindung hanggar @2,7 m/s: tengah 3,8 s, utara 4,7 s, selatan 5,3 s (batas 6,0 s) | Lulus |

## 4. Cacat yang ditemukan dan diperbaiki (sumber → perbaikan)
1. **G02 gagal (2342 sebidang searah pada dek C; 10 326 pada seluruh stasiun, build tanpa optimasi)**: bingkai pintu (batente setinggi verga), moldura jendela, lis dinding saling menimpa di sudut dan pada bingkai, rusuk/lis dengan bidang belakang sama, pipa plafon bertumpang 3 cm, injakan tangga dan longarina sebidang, liner bukaan dan soleira sebidang dengan lantai/dinding, dekal 3 mm tidak cukup, alas lampu strip sebidang dengan plafon, alas kecil sebidang di mana-mana (kisi, papan, panel). → lihat §1.
2. **Kotak diperbesar 3,5 mm menimbulkan tumpang tindih baru dengan tetangga** (percobaan awal) → iterasi pemeriksaan ulang muka tegak lurus dan registri lintas dek.
3. **Dua chunk C04 > 8 lampu** → jangkauan lampu strip C04.
4. **Navmesh dibake dengan pintu terbuka** (A10) sehingga pintu tertutup tidak memutus jalur AI (W8) → bake tertutup + `NavigationLink3D` per MECH.
5. **Satu navmesh untuk Penghantam** (M12) → jaring berat terpisah; tautan layer 2 pada peta bersama jatuh ke poligon jaring biasa (terukur) → peta kedua (`nav_berat.gd`).
6. **Jarak ke benda padat**: galat tepi 1,3 memotong sudut ±0,26 m pada jaring biasa dan Penghantam akan macet → jaring berat r 0,95, sel 0,1, galat tepi 0,15 (≥ 0,80 m terukur); jaring biasa galat 0,5.
7. **audit_b.gd gagal membaca `mech_b.json` format baru** (skrip tergantung, bukan peta) → `audit_b.gd` menerima array atau kamus.
8. **Alat gerak**: bingkai setengah jadi terbaca sesekali (panel biru/hitam) → baca ulang sesudah `frame_post_draw`.
9. **Sinyal pintu A02**: huruf "A02" pada papan di atas pintu A01→A02 terpotong plat atas (terlihat di `A01_CP0_timur.png`): **belum diperbaiki**, minor (V2 asli).

## 5. Inspeksi visual (`bukti/map_int/README.md`)
43 tangkapan layar dari titik pemain nyata (1280×720, ambient 0,55, kabut) di `bukti/map_int/gambar/`; enam pembanding V1 dengan kamera sama di `v1_pembanding/` (A01, A04, B01, B03, C01, C03). Gambar yang saya lihat langsung dan nilai: A00 visor, A01, A03a, A04, B01, B03 galeri, kaca B06, B04, B05, sambungan B01↔AB, jendela BC→C01, C01 catwalk, C02, C03, C04 + kapal, kabin, C05 dan dua pembanding V1 (B03, C03): tidak ada celah ke laut, dinding ganda, benda melayang, tangga buntu, atau kedip terlihat; gaya sama dengan V1. Status per ruang dan per kategori cacat (termasuk yang Belum): README folder itu.

## 6. Inspeksi gerak (`bukti/map_int/lintasan/`, `lintasan_ringkasan.txt`)
`lintasan_kamera.gd` menggerakkan kamera setinggi mata sepanjang 9 segmen rute utama (rute fisik yang sama dengan `route_all.gd`) pada empat mode (pelan 0,04 m/bingkai, lari 0,17, mundur 0,05, menoleh ±65°): 19 972 bingkai berurutan, tiga bingkai berdekatan dibandingkan; piksel yang berubah banyak di tengah tetapi sama di kedua sisi dihitung kedipan. Rata-rata 0,34 % (pelan), 0,84 % (lari), 0,36 % (mundur), 0,67 % (menoleh); kontrol V1 pada segmen yang sama 0,26–0,59 % (pelan), 0,88–0,90 % (lari), 0,78–0,81 % (menoleh): V2 setara. Bingkai terburuk 7,07 % (lari, langkah 17 cm). Ini ukuran otomatis, bukan penilaian manusia.

## 7. Kinerja (`bukti/map_int/README.md` §Kinerja, `log/perf_v2.log`, `log/perf_v1.log`)
Titik kamera sama, 1280×720 TINGGI: V2 rata-rata 219,4 FPS, terburuk 128–137 FPS (B03 galeri, 7,3–7,8 ms, 758 draw); V1 pada mesin dan titik yang sama 207,6 FPS rata-rata, terburuk 124 FPS (B03). Terhadap angka acuan tugas (V1 ≈ 250 / ≈ 150) V2 −12 % / −9…−15 %; terhadap kontrol terukur +5,7 % / +3…+11 %: tidak ada regresi pada kontrol, tidak ada perbaikan kinerja yang diperlukan. Memori: statis 322 MB (V1 276 MB, +17 %), tekstur 182 MB, video 1143 MB (V1 951 MB), 12 394 objek (V1 10 103). Lampu: 133, maks 8 per chunk.

## 8. Belum diuji / Terhalang
- **Belum diuji**: Android fisik, perangkat sentuh, pemain manusia, profil Ringan/Seimbang, suhu, memori pada perangkat mobile, makhluk bergerak di peta (AI mengikuti tautan di runtime — hanya data/peta navigasi dan peta kedua yang diuji), animasi Tween MECH di runtime (hanya pose dan Sweep), muat ulang dengan status penuh, kedipan saat senter/lampu padam, kecerahan relatif V1 dengan senter menyala.
- **Terhalang**: jalur makhluk B06→C05 penuh tidak dimodelkan (B5); `user://` tidak bisa dibuat di mesin ini (semua uji memakai berkas keluaran proyek).
- **Tidak dinilai (INFO)**: 6 uji tautan berat (lihat §3).
- Peta kedua untuk Penghantam harus dipasang oleh INT-GAME (P3); hingga itu jalur Penghantam di runtime memakai jaring biasa.
