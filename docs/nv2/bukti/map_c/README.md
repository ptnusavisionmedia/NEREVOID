# Bukti Dek C V2 (C01–C05) · pekerja MAP-C

Build pribadi: `NV2_WORK=mapc godot --headless --path . --script res://tools/nadir_v2/build_nadir.gd`, lalu `bake_nav.gd` (env sama). Mesin: Godot 4.8-stable, Windows 11, renderer Mobile (gambar diambil di jendela 1280×720, GPU lokal, profil TINGGI). Subfolder `mapc` (scenes/levels/nadir_v2, data/nav_v2, assets/nadir_v2/materials_mapc) sudah dihapus sesudah bukti diambil; bangun ulang dengan perintah di atas untuk mengulang.

## Berkas bukti di folder ini
| Berkas | Isi |
|---|---|
| `route_c.log` | `route_c.gd` · 41 rute LULUS, 0 gagal, termasuk tabel waktu antar pelindung (kapsul r 0,5 t 2,0; 2,7 m/s = jalan berkoper; 3,0 m/s = WALK) dan kapsul Penghantam r 0,65 t 2,3 |
| `audit_c.log` | `audit_c.gd` · audit M06 G01–G08 pada scene yang disimpan lalu dibuka ulang |
| `build_c.log` | log build (LampFix, optimasi, jumlah simpul) |
| `bake_nav.log` | navmesh kondisi 0–4 |
| `c01_*`, `c02_*`, `c03_*`, `c04_*`, `cabin_*` | 53 tangkapan layar eye-level (tinggi mata 1,6 m dari lantai setempat) per keadaan MECH; nama memuat keadaan (mis. `c01_16_segel_air0..3`, `c03_20/21` rel awal/maju, `c03_08/09` kait macet/bebas, `c03_18/19` aktuator kosong/terpasang) |
| `denah_*` | pandangan atas ortografis (kamera di atas, plafon dipotong near-plane, oklusi dimatikan) |
| `v1_*` | tiga pembanding V1 dari scene V1 (kamera sama) untuk menilai kesamaan gaya |
| `views_final.json` | daftar kamera dan keadaan MECH (jalankan `qa_shots_c.gd`) |

Perintah ulang: `NV2_WORK=mapc godot --path . --resolution 1280x720 --script res://tools/nadir_v2/qa_shots_c.gd -- docs/nv2/bukti/map_c/views_final.json docs/nv2/bukti/map_c` · `NV2_WORK=mapc godot --headless --path . --script res://tools/nadir_v2/route_c.gd` · `NV2_WORK=mapc godot --headless --path . --script res://tools/nadir_v2/audit_c.gd -- digest.txt build.log`.

## Status per ruang (jujur; pemisahan jenis bukti)
Legenda: Lulus / Gagal / Terhalang / Belum diuji. "Otomatis" = skrip pada badan fisik; "Visual" = inspeksi tangkapan layar diam saya; tidak ada uji pemain, tidak ada Android fisik.

| Ruang | Geometri dan rute (otomatis) | Interaksi, keadaan MECH (otomatis) | Visual (inspeksi diam) | Catatan / Belum diuji |
|---|---|---|---|---|
| **C01** pompa | Lulus: BC → catwalk → cabang utara → tangga BARAT • POROS → CP5B; cabang selatan → tangga TIMUR; naik dari kedua kaki; jalur kering selatan menuju poros; kolong ramp tertutup kisi; jalur uap 3 ceruk (1,3/1,7 s; maks 2,2 s) + jalur balik kering; gerbang satu arah menahan dari luar | Lulus G05 (semua `I_C01_*` dan `_ALT` terjangkau dari tinggi mata, tidak terhalang), G06 | Lulus 17 sudut (catwalk, panel atas, poros dengan roda kosong/lorong/bak, jalur uap, tuas tertahan/lepas, pompa, kolong, jendela segel pada air 0–3) | Siklus uap, tween air/roda/tuas, diagram siku, penyimpanan CP5B: Belum diuji (runtime milik pekerja lain) |
| **C02** drainase | Lulus: segel TERTUTUP menahan, TERBUKA melewatkan (C01→C02→C03 dan kembali), CP6 di ambang | Lulus G04/G05 (`I_C02_SEGEL`, `I_C02_KAMERA`, `_ALT`) | Lulus: air penuh/garis putih/kering, garis putih relief 3 mm, kamera muat dan denah | Gerak dua sekat terkoordinasi, "Ambang terhalang": Belum diuji (Sweep dan NavBlock disediakan) |
| **C03** hanggar | Lulus: tiga rute ke CP7 (tengah, utara, selatan); sesudah rel maju: tengah terblokir, **dua tepi tetap lulus** pergi-pulang; jalur tepi ke palka barat daya; titik umpan K-2 utara/selatan terjangkau; Penghantam (kapsul 0,65) C05 → pita utara/selatan → dua lingkar putar → target K-2 lulus dengan rel naik. Waktu antar pelindung (2,7 m/s): maks 4,4 s (batas 6 s, cadangan ≥3,6 s dari 8 s) | Lulus G05 (`I_C03_AKTUATOR/REL/PALKA/KAIT`), G06 | Lulus: ambang barat, ceruk barat (denah + dua tombol), lintasan utara, bak + P-03, K-2, peti 2 (kait macet/bebas), palka, pintu C05 (tertutup/melengkung/terbuka), ceruk timur, aktuator, rel awal/maju | Angka "2" pada peti 2 dari panel timur terbaca samar (jarak ≈16 m, cahaya redup): **Belum diuji oleh pemain**; gerak rel/pemukul K-2, serangan terpisah, perilaku makhluk: Belum diuji; navmesh Penghantam (r 0,65) terpisah: Terhalang (bake_nav.gd satu agen r 0,4, milik bersama) |
| **C04** + kabin | Lulus: palka tertutup menahan, terbuka melewatkan; ambang kabin dapat dinaiki (ramp 29°); tidak ada jalan ke laut; hanya makhluk melewati C05 | Lulus G05 (`I_C04_AMBANG/RAK/KUNCI/LUNCUR/DARURAT` dan CP8 di kabin lokal) | Lulus: kapal NADIR-2 haluan timur, gerbang laut, ambang, kabin, rak terbuka/terkunci, panel luncur, pintu balik | Perpindahan pendek ambang→kabin, animasi keberangkatan dan E01–E03: Belum diuji (runtime); kabin lokal di (19,6/−40/27,6), tidak terlihat dari jendela |
| **C05** | Lulus (tertutup bagi pemain; terbuka bagi makhluk) | – | Lulus | Tidak pernah rute pemain |

## Audit otomatis M06 (ringkas; rincian `audit_c.log`)
| ID | Hasil | Angka |
|---|---|---|
| G01 | **Lulus** | 1576 mesh, 15 MECH, 180 penanda NV2; 0 ID ganda, indeks keluar rentang, skala terbalik, tanpa material; 26 segitiga normal terbalik hanya pada GLB kapal bersama V1 (`ModelBlender`, tidak diubah) |
| G02 | **Gagal** (warisan) | 0 duplikat; 2342 pasangan segitiga searah, sebidang ≤2,5 mm, tumpang tindih ≥4 cm² di ruang pemain (baseline V1 dengan metode sama: 2578). Pemicu dominan: bingkai pintu/jendela/sambungan dan trim dinding dari `rooms.gd` (kode bersama, tidak diubah), bagian kecil lis dan pipa. Pasangan berlawanan arah (13423), terkubur (1135), di luar ruang (2532), dan dekal 4 mm (591) dikecualikan dengan alasan |
| G03 | **Lulus** (53/53 lampu menemukan tumpuan fisik; LampFix: 0 tanpa permukaan) | tanpa lampu melayang; 2 sangkar C02 awalnya di bukaan pintu, dipindah |
| G04 | **Lulus** (10/10 ambang × keadaan) | segel, palka (tertutup/terbuka/tersegel), pintu C05 |
| G05 | **Lulus** (28/28) | lantai ada, kapsul muat, sinar mata pertama = sasaran (≤2,6 m, kecuali pemicu catwalk) |
| G06 | **Lulus** | 15 MECH × semua keadaan × 1672 titik berdiri/ceruk/CP: 0 tabrakan; tepat satu `S_*` tampil dan kolisi sinkron |
| G07 | **Lulus** pada batas renderer Mobile | maks 8 omni dan 2 spot per mesh (batas 8/8); ambang konservatif gabungan (>8 omni+spot) masih terlampaui pada 22 mesh (log build: 2 chunk) |
| G08 | **Lulus** untuk struktur | dua build berturut-turut: ringkasan simpul/transform/bahan/penanda (2573 baris) **identik**, `mech_c.json` dan `titik_c.json` identik. Berkas `.scn` biner berbeda md5 (serialisasi Godot), bukan isi |

## Regresi dan perbaikan selama pengerjaan (penyebab → perbaikan)
* Pagar samping tangga menjepit pemain di kaki tangga → kolisi dipendekkan 1 m di ujung bawah.
* Bollard di mulut bay dan sudut peti 2 menyempitkan lintasan → dihapus di sisi terbuka, bumper rendah pada peti.
* Pipa/flensa pompa non-solid tembus → dibuat solid; riser P-03 dipindah ke atas tepi pelat poros agar lorong utara-selatan bebas.
* Panel poros menyempitkan akses dari timur → dipindah ke barat pelat poros.
* Penahan timur (pelat 2,6 m) menutup pandangan ke panel → deretan tiang baja 1,3 m (pandangan di atas dan di sela tiang).
* Puing di lingkar putar Penghantam, deretan slat C05 bertumpuk, marka lantai bersilang, label bertabrakan, air C02 memicu >8 lampu per mesh (dibuat tak berpengaruh lampu), pipa/duct panjang dipecah ruas 4,3 m.
* Arah panah roda: pemain menghadap selatan melihat timur (bak) di kiri layar → papan dan panah mengikuti.
