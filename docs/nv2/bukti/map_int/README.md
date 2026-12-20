# Bukti integrasi dan QA peta gabungan NV2 (INT-PETA)

Laporan: `docs/nv2/peta_int.md`. Keputusan dan permintaan: `docs/nv2/KONFLIK.md` (I1–I7, P1–P6).
Status: **Lulus / Gagal / Terhalang / Belum diuji**. "Lulus" hanya pada cakupan yang tertulis. Tidak ada pemain manusia, tidak ada Android fisik.

## Identitas build dan perangkat
| Butir | Nilai |
|---|---|
| Build | kanonik (tanpa `NV2_WORK`), dua kali berturut-turut identik: `tanda_tangan_1.txt` = `tanda_tangan_2.txt` (6657 baris, sha256 `77fa9747f9d42f1985d93d9954f592be137d8d35d8ed6659cb006eaebccb6a9d`) |
| Mesin | Godot 4.8-stable (konsol), Windows 11 Pro 10.0.22631, NVIDIA GeForce GTX 1050 Ti (D3D12), renderer Mobile, Jolt |
| Tangkapan layar | 1280×720, jendela nyata (bukan headless), ambient 0,55, kabut menyala, FOV 75 (60 untuk tampilan landai), tinggi mata 1,6 m dari lantai setempat, `kond` 4 kecuali tertulis, keadaan MECH di JSON (`views_int.json`) |
| Kapsul uji | r 0,5, t 2,0; 3,0 m/s (2,7 berkoper), sudut lantai maks 46°, snap 0,35 m |

## Isi folder
| Jalur | Isi |
|---|---|
| `gambar/` | 43 tangkapan layar titik pemain (`tools/nadir_v2/views/views_int.json`) |
| `v1_pembanding/` | 6 tangkapan layar scene V1 dengan kamera yang sama (A01, A04, B01, B03, C01, C03) |
| `lintasan/`, `lintasan_ringkasan.txt` | lintasan kamera bergerak 9 segmen × 4 mode (19 972 bingkai berurutan): bingkai awal/tengah dan peta panas kedipan terburuk tiap segmen+mode |
| `lintasan_v1/ringkasan_v1.txt` | kontrol: alat yang sama pada scene V1 (segmen A01–A03, A03–A04, B02–B03, C01–C03) |
| `log/` | semua log (build, bake, audit, uji navigasi, rute, kinerja) |
| `tanda_tangan_1.txt`, `tanda_tangan_2.txt` | G08 gabungan |

## Status per ruang
Legenda kolom — **Audit**: G01–G08 (`audit_a/b/c`, `audit_int`); **Fisik**: `route_*` (kapsul pemain); **Penanda**: `audit_penanda`; **Nav**: `uji_nav_pintu`/`uji_nav_jarak`; **Visual**: gambar diam yang saya lihat sendiri (nama berkas); **Gerak**: alat otomatis (bukan penilaian manusia).

| Ruang | Audit | Fisik | Penanda | Nav | Visual (ditinjau) | Gerak | Status |
|---|---|---|---|---|---|---|---|
| A00 transfer | Lulus | Lulus (3 sudut: tidak bisa dimasuki) | Lulus | n/a (tanpa navigasi) | `A00_visor_k0` | – | **Lulus** (cakupan) |
| A01 dok | Lulus | Lulus | Lulus | Lulus | `A01_CP0_timur`, V1 `V1_A01_CP0_timur` | seg 0 | **Lulus**; minor: huruf "A02" di papan atas pintu A01→A02 terpotong plat (tidak diperbaiki) |
| A02 pos jaga | Lulus | Lulus | Lulus | Lulus | Belum ditinjau satu per satu (terlihat di `A01_CP0_timur`) | seg 0 | Lulus (visual terbatas) |
| A03a pendekatan + sekat | Lulus | Lulus (terbuka/tertutup) | Lulus | Lulus (tautan SEKAT_A03A) | `A03a_sekat_dari_barat` | seg 0 | **Lulus** |
| A03 simpang, A03s | Lulus | Lulus | Lulus | Lulus | Belum ditinjau (`A03_simpang` diambil) | seg 1 | Lulus (visual Belum) |
| A03r + leher A03n | Lulus | Lulus dua arah | Lulus | Lulus | Belum ditinjau (`A03r_lorong` diambil) | – | Lulus (visual Belum) |
| A04 kontrol | Lulus | Lulus | Lulus | Lulus | `A04_kontrol_dari_pintu`, V1 pembanding | seg 1 | **Lulus** |
| A05a, A05, A05b | Lulus | Lulus | Lulus | Lulus | Belum ditinjau (`A05a_koridor` diambil) | seg 2 | Lulus (visual Belum) |
| AB poros | Lulus | Lulus naik/turun | Lulus | Lulus | `AB_B01_sambungan_dari_B01` | seg 2–3 | **Lulus** |
| B01 + B01s karet | Lulus | Lulus (kisi, karet) | Lulus | Lulus | `B01_dari_bordes`, V1 pembanding | seg 3 | **Lulus** |
| B02 distribusi | Lulus | Lulus | Lulus | Lulus (PINTU_LAB) | Belum ditinjau (`B02_kisi`, `B02_pintu_lab` diambil) | seg 4 | Lulus (visual Belum) |
| B03 lab | Lulus | Lulus | Lulus | Lulus | `B03_galeri`, `B03_kaca_B06`, V1 pembanding | seg 4 | **Lulus** |
| B04 arsip | Lulus | Lulus | Lulus | Lulus (PINTU_B04) | `B04_arsip` | seg 5 | **Lulus** |
| B05 gudang | Lulus | Lulus | Lulus | Lulus (PINTU_GUDANG) | `B05_gudang` | seg 5 | **Lulus** |
| B06 sel berat (+B06T) | Lulus | Lulus: tidak bisa dimasuki (3 celah) | Lulus | tidak terjangkau (disengaja) | `B03_kaca_B06` (dari B03) | – | **Lulus** untuk pandangan; jalur makhluk B06→C05 **Terhalang** (B5) |
| BC poros | Lulus | Lulus | Lulus | Lulus (PINTU_BC) | `BC_jendela_C01` (jendela baru) | seg 6 | **Lulus** |
| C01 pompa | Lulus | Lulus | Lulus | Lulus | `C01_catwalk` | seg 6–7 | **Lulus** |
| C02 drainase | Lulus | Lulus (segel tertutup menahan, terbuka melewatkan) | Lulus (`Sweep` ditambah) | Lulus (SEGEL_C02) | `C02_segel_terbuka_kering` | seg 7 | **Lulus**; air `AIR_C01` 0–2: Belum ditinjau ulang pada build ini |
| C03 hanggar | Lulus | Lulus (tengah, utara, selatan, rel awal/maju, jalur tepi ke palka; waktu antar-pelindung ≤ 5,3 s) | Lulus | Lulus (REL_C03, PINTU_SERVIS_C03) | `C03_dari_ceruk_barat`, V1 pembanding | seg 7–8 | **Lulus** |
| C04 + kabin | Lulus | Lulus (palka, ambang; CP8 bebas) | Lulus | Lulus (PALKA_C04) | `C04_ambang_kapal`, `kabin_CP8` | seg 8 | **Lulus**; animasi luncur Belum diuji |
| C05 | Lulus | Lulus: tertutup bagi pemain (`tertutup` dan `melengkung`) | Lulus | Lulus (tautan berat PINTU_C05) | `C05_pintu_berat` | – | **Lulus** |

## Status per kategori cacat M06
| Kategori | Bukti | Status |
|---|---|---|
| Celah ke laut | G04 (`audit_b`, `audit_c`, `audit_a`), G04-lite sambungan antar-dek di `route_all`, gambar | Lulus pada bukaan yang diuji; pemeriksaan seluruh kulit luar Belum |
| Dinding ganda | G04 kulit ganda (audit per dek), `audit_int` (duplikat 0) | Lulus |
| Melayang | G03 (LampFix 0 tanpa permukaan; titik tumpu 21/21 dek B; 50/50 dek C; dek A) | Lulus (benda non-lampu: pemeriksaan segitiga penuh pipa/rak Belum) |
| Terbalik | G01 (`audit_int`: skala terbalik 0; model impor kapal V1 memuat 26 segitiga normal terbalik, tidak diubah) | Lulus (kecuali impor V1) |
| Berpotongan | G02 kolisi tumpuk dan `audit_int`; G06 (sapuan MECH) | Lulus pada sampel; pipa↔palka penuh Belum |
| Tangga buntu | `route_a/c/all` (AB dua lintasan, C01 dua tangga, BC) naik dan turun | Lulus |
| Kolisi tak terlihat | `qa_shots.gd` dengan env `NV2_KOLISI=1` tersedia; tidak dijalankan pada seluruh peta | **Belum diuji** (alat siap) |
| UV meregang | bahan bertekstur memakai proyeksi triplanar ruang dunia (`kit.gd` TEXMATS), bahan lain warna polos; tidak diperiksa per mesh | Lulus pada sampel visual (tidak ada peregangan terlihat); pemeriksaan otomatis Belum |
| Berkedip (z-fighting) | G02 = 0 sebidang searah pada seluruh stasiun; `lintasan/` (di bawah) | Lulus (otomatis); penilaian manusia Belum |
| Decal bertumpuk | dekal 5 mm per lapis, G02 dekal/transparan | Lulus (decal–decal sebidang: 0 pada `audit_int`) |
| Normal terbalik | G01 `audit_int` | Lulus |
| Kaca salah urut | gambar `B03_kaca_B06`, `BC_jendela_C01`, `A04_kontrol_dari_pintu`: siluet di balik kaca terbaca | Lulus pada tiga gambar; sudut miring/dua sisi Belum |
| Bayangan bocor | gambar diam; tidak ada celah cahaya terlihat pada bukaan yang diambil | Belum diuji sistematis |
| Detail hilang saat jarak berubah | `lintasan/` (mundur/maju), oklusor berhenti di bukaan; tidak ada pop terlihat pada gambar | Belum diuji sistematis (tidak ada penilai manusia) |

## Gerak: alat dan angka (`lintasan/`)
`lintasan_kamera.gd`: kamera setinggi mata sepanjang rute fisik yang sama dengan `route_all.gd`; tiga bingkai A, B, C berurutan (320×180 abu-abu): piksel dengan |B−A| > 40, |B−C| > 40 dan |A−C| < 14 dihitung "kedipan". Kamera di dalam kolisi dilewati (0 bingkai pada build akhir). 19 972 bingkai.
| Mode | Rata-rata kedipan (36 segmen+mode, V2) | Terburuk satu bingkai |
|---|---|---|
| pelan (0,04 m/bingkai) | 0,34 % | 3,13 % |
| lari (0,17 m/bingkai) | 0,84 % | 7,07 % (B03–B05, langkah besar) |
| mundur | 0,36 % | 2,33 % |
| menoleh (±65°) | 0,67 % | 5,29 % |
Kontrol V1 (scene V1, kamera yang sama; `lintasan_v1/ringkasan_v1.txt`): A01–A03 pelan 0,59 % / lari 0,90 % / menoleh 0,81 % (V2: 0,45 % / 0,92 % / 0,73 %); A03–A04 pelan 0,26 % / lari 0,88 % / menoleh 0,78 % (V2: 0,24 % / 0,81 % / 0,78 %). V2 setara V1; tidak ada bingkai tunggal berpola kilat (satu temuan awal 20 % ternyata alat: jalur kamera menembus benda dan bingkai setengah jadi; keduanya diperbaiki di alat). Angka ini mengukur osilasi piksel antar-bingkai, bukan kenyamanan; kilau kisi/baut dari jauh tetap perlu mata manusia.

## Kinerja (`log/perf_v2.log`, `log/perf_v1.log`)
`perf_test.gd`, 1280×720, profil TINGGI (desktop), vsync mati, tanpa makhluk, titik kamera sama pada V1 dan V2.
| Titik | V2 FPS (ms) | draw | V1 FPS (ms) | draw |
|---|---|---|---|---|
| A01 dok (CP0) | 292,6 (3,42) | 250 | 209,6 (4,77) | 250 |
| A03 simpang | 316,5 (3,16) | 177 | 255,9 (3,91) | 200 |
| A04 kontrol | 190,6 (5,25) | 176 | 187,1 (5,34) | 183 |
| A05a koridor | 304,0 (3,29) | 130 | 317,8 (3,15) | 133 |
| AB poros atas | 276,2 (3,62) | 95 | 249,1 (4,01) | 116 |
| B01 bengkel | 207,9 (4,81) | 576 | 229,3 (4,36) | 475 |
| **B03 galeri (terburuk V1)** | **128,0 (7,81)** → ulang 137,0 (7,30) | 758 | 124,2 (8,05) | 624 |
| B03 sisi tangki | 182,0 (5,50) | 316 | 138,7 (7,21) | 322 |
| B04 arsip | 249,6 (4,01) | 100 | 254,3 (3,93) | 108 |
| C01 pompa catwalk | 167,0 (5,99) | 594 | 165,7 (6,03) | 502 |
| C01 pompa lantai | 193,6 (5,17) | 564 | 190,0 (5,26) | 473 |
| C03 hanggar barat | 308,7 (3,24) | 529 | 271,8 (3,68) | 436 |
| C03 hanggar timur | 233,4 (4,28) | 847 | 163,7 (6,11) | 537 |
| C04 peluncuran + kapal | 231,9 (4,31) | 192 | 629,5 (1,59)* | 12 |
| **Rata-rata** | **219,3–219,5** | | **207,6–207,7** | |
| **Terburuk** | **128,0–137,0 (B03 galeri)** | | **123,6–124,2 (B03 galeri)** | |
\* titik C04 pada V1 berada di geometri yang berbeda (hampir kosong); abaikan.
Angka acuan tugas (V1 ≈ 250 rata-rata, ≈ 150 terburuk di B03) berasal dari pengukuran lain; pada mesin ini dengan titik kamera yang sama V1 = 207,6 / 124 FPS. Terhadap angka acuan itu V2 = −12 % rata-rata / −9 … −15 % terburuk; terhadap kontrol terukur V2 = +5,7 % / +3 … +10 %. Tidak ada regresi pada kontrol yang sama, sehingga tidak ada perbaikan kinerja yang diperlukan (ambang 15 %).
Memori (monitor Performance sesudah semua titik): V2 statis 322 MB, tekstur 182 MB, buffer render 21 MB, memori video 1143 MB, 12 394 objek, 6650 simpul; V1 statis 276 MB, tekstur 157 MB, buffer 18 MB, video 951 MB, 10 103 objek, 5007 simpul (V2 +17 % statis). Muat+instansiasi: V2 2,73 dtk, V1 2,66 dtk.
Belum diuji: profil Ringan/Seimbang, Android fisik, suhu, persentil 99 lintas tiga lintasan, populasi makhluk aktif.
