# Bukti peta dek B + poros BC (NV2 V2.2) · pekerja MAP-B

Build: `NV2_WORK=mapb godot --headless --path . --script res://tools/nadir_v2/build_nadir.gd` (Godot 4.8 stable, renderer Mobile, Jolt).
Perangkat uji: Windows 11, NVIDIA GeForce GTX 1050 Ti (D3D12), 1280×720, profil kualitas TINGGI (bawaan desktop). Tidak ada Android fisik.
Benih generator tetap (seed per modul dari nama; `Kit.rng`), tanpa benih acak antar-build.
Keluaran build pribadi (`scenes/levels/nadir_v2/mapb`, `data/nav_v2/mapb`, `assets/nadir_v2/materials_mapb`) dihapus setelah semua bukti dibuat; berkas bukti di folder ini tetap.

## Cara mengulang
| Langkah | Perintah | Hasil |
|---|---|---|
| Build | `NV2_WORK=mapb godot --headless --path . --script res://tools/nadir_v2/build_nadir.gd > build_utama.log` | `build_utama.log` (lampu dek B 40, maks 8/kelompok, kelompok >8 = 0) |
| Bake navmesh | `NV2_WORK=mapb godot --headless --path . --script res://tools/nadir_v2/bake_nav.gd` | `bake_nav.log` (5 navmesh kondisi; pintu MECH dibake terbuka lewat meta `bake`) |
| Uji rute fisika + navmesh | `NV2_WORK=mapb godot --headless --path . --script res://tools/nadir_v2/route_b.gd` | `route_b.log`: 0 kegagalan (18 rute kapsul + 9 jalur navmesh) |
| Audit M06 | `NV2_WORK=mapb godot --headless --path . --script res://tools/nadir_v2/audit_b.gd` | `audit_b_stdout.log` / `audit_b_mapb.log`: 3831 diperiksa, 0 gagal |
| Dua build identik | `... audit_b.gd -- manifest <berkas>` setelah masing-masing build | `manifest_build1.txt` = `manifest_build2.txt` (425 baris; `manifest_diff.txt` kosong); `data/nv2/mech_b.json` dan `titik_b.json` identik byte per byte |
| Tangkapan layar | `NV2_WORK=mapb godot --path . --resolution 1280x720 --script res://tools/nadir_v2/qa_shots.gd -- tools/nadir_v2/views/views_b.json docs/nv2/bukti/map_b/gambar` | 46 PNG di `gambar/` (kamera setinggi mata 1.6 m dari tempat berdiri pemain; keadaan MECH diset per tangkapan lewat kunci `mech`) |
| Pembanding V1 | `godot --path . --script res://tools/nadir/qa_shots.gd -- <views> v1_pembanding` | 7 PNG `v1_pembanding/` (kamera sama, scene V1) |
| Kinerja | `NV2_WORK=mapb godot --path . --resolution 1280x720 --script res://tools/nadir_v2/perf_test.gd` | `perf_test.log`: B01 255 FPS (3.9 ms), B03 galeri 155 FPS (6.5 ms, 773 draw), B04 296 FPS; tanpa makhluk, desktop |
| Regresi V1 | `godot --headless --path . --script res://tools/nadir/route_test.gd` | `v1_route_test.log`: 0 kegagalan (V1 tidak disentuh) |

## Status per ruang
Pemisahan bukti: **O** = otomatis (route_b/audit_b/build), **V** = inspeksi visual tangkapan layar oleh pekerja (bukan pemain), **B** = belum diuji. Pembanding gaya V1: `v1_pembanding/V1_*.png` lawan `gambar/B0*`.

| Ruang | Bentuk/koordinat | Jalur fisika | Penanda dan MECH | Visual (gambar) | Status |
|---|---|---|---|---|---|
| B01 bengkel | O: ruang 9.4–25.4 × 8–20, motor di X 14.8–18/Z 12.6–15.4 pada dudukan + 2 braket rel + 2 kaki | O: rute kisi (permukaan `grate`) dan karet (`rubber`) AB→B02 dan balik; sakelar J04 (22.3,10.9) terjangkau | O: I_B01_MODUL/RODA/LABEL/SAKELAR, ST_K2_B01, SP_B01-01/02/03/05, MECH_DUDUKAN_MODUL/RODA, SAKELAR_K2, PEMUKUL_K2_B01 | V: `B01_01…B01_09`, `B01s_01/02` | **Lulus** (O+V). Minor V: pose pemukul `diam` vs `ketuk` hanya selisih 0.22 m (kecil terlihat dari jauh). |
| B01s karet | O: permukaan karet (Z 14.7–18.2) lewat roda/modul ke bukaan Z 15.7 | O: `route_b` KARET melewati kedua stand (20.5,17.2) dan (18.4,17.2) | O: material `rubber` pada kolisi `Pijak_B01_KARET_*` | V: `B01s_01`, `B01s_02`, `B01_03/04` | **Lulus** |
| B02 distribusi | O: dua bukaan X 8.8–9.4 (Z 12.3 kisi, Z 15.7 karet) 2.0 m; pemisah dengan celah pandang 0.9 m (kolisi menahan, `tembus_pandang`) | O: kedua lajur sampai area gabung dan pintu lab (terbuka); pintu lab tertutup memblokir | O: I_B02_SOKET/PANEL, SP_B01-04/06, MECH_SOKET_B02, PANEL_B02, PINTU_LAB (+Sweep, NavBlock_tertutup) | V: `B02_01…B02_06` | **Lulus** |
| B03 lab | O: partisi X −5.8 celah Z 12–16, deflektor X −4.4 Z 13–15, tangki pecah (tumpuan lantai + ganjal), pulau alat + sekat putar, penahan X −6.5, kaca B06 satu bidang di barat Z 16–20 | O: galeri→lab→arsip dan balik; jalur utara/selatan dengan sekat A dan B; B06 tidak dapat dimasuki (3 percobaan) | O: I_B03_GALERI/MOTOR/TANGKI/KACA/PULAU/SEKAT(+ALT)/TRANSDUSER, CP3, ST_B03_*, SP_B03-01…07, MECH_SEKAT_LAB (A/B + Sweep sektor), PEREKAM_MOTOR/TANGKI/KACA, DUDUKAN_KARTU, LAMPU_KERJA_B03 | V: `B03_01…B03_11` | **Lulus** (O+V). B (belum): Penyelam nyata menabrak penahan, sapuan K-2, kerumunan terberat. |
| B04 arsip | O: panel tetap (pembaca −18.9, pemutar −17.7), brankas geser dengan rel/rumah, dudukan koper −16.5 | O: CP4, stand T13–T17 bebas kolisi, jalur ke gudang | O: I_B04_KARTU/JAM/SEBAB/EKSPOR/KOPER/AMBANG, CP4, MECH_PINTU_B04, BRANKAS, KUNCI_KOPER, DUDUKAN_KOPER, PEMBACA_KARTU, JAM_B04 | V: `B04_01…B04_05` | **Lulus** |
| B05 gudang | O: dudukan aktuator (−26.2,3.7), dua lorong rak utara, P03 di sisi barat peti, perban timur | O: pintu timur→aktuator (utara dan barat)→BC | O: I_B05_AKTUATOR(+ALT)/AMBANG/SURAT/PERBAN, SP_B05-01/02/03, MECH_PINTU_GUDANG, DUDUKAN_AKTUATOR, PINTU_BC | V: `B05_01…B05_05` | **Lulus**. Minor V: dudukan kosong aktuator tampak kasar (tiga rahang kuning di cakram hitam + noda cuaca). |
| B06 sel berat | O: hanya terlihat dari B03; tidak ada lantai penghubung; kaca satu bidang 0.08 m + retak radial dari dalam (decal 4 mm) | O: tiga uji jalan ke B06 diblokir; navmesh tidak menjangkau | O: ST_B06_TEROWONGAN, B06T (tunggul terowongan) | V: `B06_01`, `B06_02`, `B03_08/09` | **Lulus** untuk pandangan. **Terhalang**: jalur terowongan penuh ke C05 tidak dimodelkan (hanya tunggul buntu di balik lubang barat B06). |
| BC poros | O: bordes −6/−8/−10, 11 kenaikan 0.18 m, pipa P-03 bercincin dua lewat selongsong, pintu servis MECH_PINTU_BC, ambang C01 Z 7.2 | O: B05→BC→catwalk C01 dan balik; navmesh BC→C01 | O: CP5, MECH_PINTU_BC | V: `BC_01…BC_06` | **Lulus**. Catatan: lantai bordes tengah mulai Z 10.9 (M02 menulis titik 11.2, titik itu tetap di bordes). |

## Audit M06 (audit_b.gd, scene disimpan lalu dibuka ulang)
| ID | Hasil | Catatan |
|---|---|---|
| G01 | **Lulus** 3029 pemeriksaan, 0 gagal | ID penanda/MECH unik; 15 I_ + 10 tambahan + CP3/4/5 + 16 SP; keadaan awal S_*; transform terhingga/positif; indeks segitiga sah; segitiga luas nol berbeda-titik 0 (360 segitiga kutub primitif berimpit tidak dirender, dikecualikan dengan alasan) |
| G02 | **Lulus** | 104 410 segitiga opak: segitiga ganda searah 0. 248 pasangan muka berlawanan = muka dalam ubin Batch (tersembunyi). Audit awal menemukan pelapis ganda di BC (tiang pagar) dan serpihan kaca V1; keduanya diperbaiki di sumber |
| G03 | **Lulus** 21/21 titik tumpu | uji kontak padat atas+bawah 2 cm; lampu dek B/BC: 0 tanpa permukaan (LampFix). Pemeriksaan segitiga-ke-segitiga penuh untuk pipa/rak: **Belum** |
| G04 | **Lulus** 671 sampel | kedua kulit dinding terbuka sama persis pada 11 bukaan, dinding di samping utuh, kaca B06 tepat 1 bidang, pintu tertutup menutup penuh |
| G05 | **Lulus** | 21 interaksi: tempat berdiri bebas kapsul, sinar dari mata 1.6 m ke titik bidik tanpa halangan lain (koper dicek setelah brankas dibuka) |
| G06 | **Lulus** | sapuan sekat 792 sampel tanpa benda statis; hanya 1 badan kolisi aktif per keadaan. Tabrakan dengan pemain/makhluk di busur: dilakukan runtime (Sweep Area3D) = **Belum diuji** |
| G07 | **Lulus** | 0 pasangan transparan sebidang; stensil per ruang (9 stensil, 0 salah ruang); lampu: kelompok >8 = 0; kasus terburuk semua S_* menyala: maks spot 3 per mesh. UV meregang dan decal bertumpuk: **Belum** otomatis (hanya V) |
| G08 | **Lulus** | dua build identik (manifes 425 baris, JSON manifes identik) |

## Temuan dan perbaikan selama pengujian (sumber kesalahan diperbaiki, uji tidak dilemahkan)
1. Audit G07: 27 kelompok >8 lampu akibat tiga spot lampu kerja → jangkauan diperkecil, `batch.gd` tidak menghitung lampu pada keadaan tak aktif dan `audit_b` memeriksa kasus terburuk terpisah; omni 13 m dan lampu merah plafon di galeri dikurangi.
2. Audit G07: serpihan kaca V1 sebidang 6–8 mm → modul baru `nv2_shards` tanpa tumpang tindih (B03/B06); sisa kaca bergerigi disambung tanpa lapis ganda.
3. Audit G02: tiang pagar ganda di BC → tiang awal dibuat satu kali.
4. Audit G03/G05: jawaban awal salah karena ukuran uji (ray dari dalam benda); uji diganti kontak padat dan toleransi sasaran (bukan dilonggarkan: ambang 2 cm / 0.3 m dari titik bidik).
5. Visual: kotak J08 menghadap kaca (bukan pemain) → muka dibalik ke sisi pemain; kait/LED sesuai; lubang terowongan di B06 kini bukaan nyata ke B06T.
6. Rute: penahan Penyelam memotong jalur selatan sempit → rute selatan dibuktikan lewat utara penahan (celah partisi 4 m).

## Belum diuji / Terhalang (tidak ada bukti)
- **Belum diuji**: Android fisik; uji pemain baru; kedipan saat bergerak/sudut landai (hanya gambar diam); rekaman gerak V01–V12 dek B; makhluk nyata (Penyelam, Pendengar) di slot SP_*; animasi MECH runtime dan pembatalan/terhalang; profil Ringan/Seimbang; memori puncak; suhu.
- **Terhalang**: jalur terowongan B06→C05 penuh (jalur makhluk).
- Navmesh: dibake dengan pintu MECH terbuka; penutupan runtime memakai `NavBlock_tertutup` (NavigationObstacle3D, tanpa memotong bake) — perilaku AI di pintu tertutup **Belum diuji**.
- Catatan desain tidak diubah. Selisih/kerapatan ukuran dicatat di `docs/nv2/KONFLIK.md` (butir B1–B12).
