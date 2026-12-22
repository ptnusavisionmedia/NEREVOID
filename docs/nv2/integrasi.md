# NEREVOID V2.2 · Integrasi (INT-GAME)

Tanggal: 2026-12-22 · Godot 4.8-stable (Windows 11, GTX 1050 Ti, renderer Mobile, Jolt) · peta kanonik `scenes/levels/nadir_v2/stasiun_nadir.tscn`.
Cara menjalankan: `docs/nv2/CARA_MAIN.md`. Konflik/keputusan: `docs/nv2/KONFLIK.md` ("Permintaan INT-GAME", "Keputusan INT-GAME"). Bukti: `docs/nv2/bukti/integrasi/`.

Status jujur: V2 dapat dimainkan dari dok sampai E01, E02, E03 oleh pemain otomatis berfisika kapsul pada peta nyata dengan ancaman aktif. **Belum ada** uji pemain manusia, Android fisik, inspeksi visual/gerak, atau hasil audio; semuanya **Belum diuji**. Pemain otomatis bukan pemain manusia: ia belum mencoba membunuh, menembak atau mengandalkan bunyi.

## 1. Perintah uji persis dan hasil
Semua dengan `NV2_SAVE_DIR=<folder sementara>` (pembantu `sh tools/nv2/_run.sh <res://skrip> <log> "<argumen>"`). `godot` = `D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe`.

| Uji | Perintah | Hasil | Log |
|---|---|---|---|
| Inti | `godot --headless --path . --script res://tools/nv2/test_core.gd` | **Lulus** 538/0 | `regresi/test_core_final.log` |
| Antarmuka | `… --script res://tools/nv2/test_ui.gd` | **Lulus** 274/0 | `regresi/test_ui_final.log` |
| Dunia dummy | `… --script res://tools/nv2/test_dunia.gd` | **Lulus** 125/0 (kontrak diubah sengaja, lihat §4) | `regresi/test_dunia_final.log` |
| Ancaman | `… --script res://tools/nv2/test_threat.gd` | **Lulus** 216/0, 2 Terhalang (rute nyata, kini dibuktikan di playtest) | `regresi/test_threat_final.log` |
| Smoke peta kanonik | `… --script res://tools/nv2/smoke_v2.gd` | **Lulus** 13/0, Terhalang 0: 34 `I_`, 41 MECH bergerak, 10 CP, 26 `SP_`, 5 navmesh | `smoke_2.log` |
| Rute A–D | `… --script res://tools/nv2/playtest_v2.gd -- "A B C D"` | **Lulus** 42/0 | `final_ABCD.log` |
| Mati-lalu-muat tiap CP, J06–J08, simpan gagal/rusak, kendali | `… -- "pecah lab simpan kendali"` | **Lulus** 445/0, 1 Belum (Android) | `final_pecah_lab_simpan_kendali.log` |
| Tiga mode, tanpa senjata/suara, sentuh simulasi | `… -- "mode opsi sentuh"` | **Lulus** 40/0, 1 Belum (Android) | `final_mode_opsi_sentuh.log` |
| Kinerja (jendela nyata) | `godot --path . --resolution 1280x720 --script res://tools/nv2/perf_v2.gd` | lihat §5 | `perf_jendela.log`, `perf_headless.log` |
| V2 menu→baru tanpa galat skrip | `godot --headless --path . res://scenes/nv2/main_v2.tscn --quit-after 400 -- --autostart --mode=1` (dan tanpa argumen untuk menu) | 0 SCRIPT ERROR, kode keluar 0 | `quit_after_v2.log`, `quit_after_menu.log` |
| V1 smoke | `godot --headless --path . --script res://tools/gameplay/smoke.gd` | **Lulus** | `v1/smoke.log` |
| V1 playtest | `… --script res://tools/gameplay/playtest.gd -- semua` | **Lulus** (126 ok) | `v1/playtest_semua.log` |
| V1 sentuh | `… --script res://tools/gameplay/touchtest.gd` | **Lulus** | `v1/touchtest.log` |
| V1 rute | `… --script res://tools/nadir/route_test.gd` | **Lulus** 0 kegagalan | `v1/route_test.log` |

Regresi V1: tidak ada berkas V1/`project.godot` yang lebih baru dari `docs/nv2/KONTRAK.md` (`find … -newer`), jadi V1 tidak berubah; keempat uji V1 lulus.

## 2. Cakupan uji main nyata (`tools/nv2/playtest_v2.gd`)
Pemain `player_v2.gd` berjalan dengan fisika kapsul; sasaran jalan dari navmesh dunia; aksi lewat tombol interaksi nyata (`Input.action_press("interaksi")`), angka menu, klik mouse GUI, atau `InputEventScreenTouch/Drag` (mode sentuh). Sesi hanya dibaca. Ancaman nyata (12/20/26 slot menurut mode).

| Skenario | Hasil |
|---|---|
| Rute A (A03r, lampu, sekat lab dua sisi, bypass atas, pancing C03 utara, kait saat pergi, kunci koper) → E01 | Lulus |
| Rute B (balas, tiga surat, K-2, pengalihan lab, semburan bawah, tanpa kait, darurat J17) → E02 + E03 | Lulus |
| Rute C (soket dulu/roda belakangan, kartu dini, rekonstruksi terpandu, atas→bawah, batal darurat, kait setelah keluar kabin, S04a/S04b mati terkendali) → E01 + E03 | Lulus |
| Rute D (Sulit, dua surat, kait saat pulang, koper belum terkunci, darurat setelah membatalkan) → E02 saja | Lulus |
| Tujuan T01–T34 | 34/34 pernah aktif (gabungan A–D) |
| Jurnal | 23/23 pernah terbuka (J01–J17, P01–P03, E01–E03) |
| Waktu permainan per bab (detik, pemain otomatis, bukan manusia; Normal rute A) | bab1 15 · bab2 36 · bab3 36 · bab4 66 · bab5 55 (≈3,6 menit; sasaran manusia 60–80 menit **Belum diuji**) |
| Mati-lalu-muat CP0–CP8 + CP5B (muat, mati terkendali dua kali, pulih) tanpa menggandakan barang/makhluk/akhir; S02, S03 (kait bebas dan macet), S05 | Lulus |
| Enam urutan J06–J08 × lampu/K-2 (12), kartu mengikuti J06, S01, sekat lab terhalang tubuh | Lulus |
| Simpan gagal (direktori diganti berkas), pesan HUD, Coba lagi, pulih; generasi rusak → cadangan; dua generasi rusak → berkas dipertahankan; S07 laporan terputus | Lulus |
| Dua input serentak + 10 ketukan cepat = satu transaksi; tombol ditahan tidak mengulang; sekat dok dan rel terhalang tubuh; klik keputusan terlalu cepat; hilang fokus saat dialog; dunia beku saat jurnal | Lulus |
| Tiga mode (batas slot 12/20/26, aktif 2/3/4, pengejar 1/2/3, satu jendela kontak) | Lulus |
| Tanpa senjata dan tanpa suara: tamat E01, peluru tidak terpakai, takarir tersedia | Lulus (audio **tidak** didengar; hanya diperiksa tidak menjadi syarat jalur) |
| Sentuh disimulasikan: rute A penuh dengan stik, tombol Interaksi, ketukan menu dan konfirmasi | Lulus (Android fisik **Belum diuji**) |

## 3. Pemetaan catatan → hasil per bab
| Bab (tujuan) | Catatan | Hasil integrasi |
|---|---|---|
| 1 Dok (T01–T04, CP0–CP1) | NV2 02, 14 A/D, R01 | Insiden A03 dua jalur (A03r dengan tombol uji; tertabrak dikirim dunia saat Perayap pembuka mengenai pemain), sekat dok dua kontrol + terhalang tubuh, CP1; **Lulus** |
| 2 Bengkel dan daya (T05–T09, CP2–CP3) | NV2 03, R02 | Modul/roda/soket tiga urutan, panel 9 aksi (menu dua kolom dapat digulir), daya lampu dan K-2, CP3; **Lulus** |
| 3 Arsip (T10–T18, CP4–CP5) | NV2 04, R03–R05 | 12 urutan jejak, pindai dini, jam stasiun, rekonstruksi terpandu, ekspor, koper, gudang, aktuator, bordes BC; **Lulus** |
| 4 Pompa (T19–T26, CP5B–CP6) | NV2 05, R06–R07 | Roda/aliran/motor, pelepas atas (siku+bypass), pelepas bawah dengan siklus semburan nyata (AKAN 1,5 · uap 2 · bersih 5/7 dtk), C02 terbuka otomatis, J14/J15; **Lulus** |
| 5 Hanggar dan kabin (T27–T34, CP7–CP8) | NV2 06, R08–R09 | Aktuator, rel (terhalang awal/tengah gerak), kait tiga waktu, palka, kabin (perpindahan ambang↔kabin), rak, konfirmasi E01 dan dua langkah E02, laporan E03; **Lulus** |

## 4. Penyelesaian butir lintas-pekerja dan perbaikan sumber cacat
Rinci di KONFLIK "Keputusan INT-GAME". Ringkas:
- Waktu K-2 dan jatah B03 satu pemilik (ancaman); sesi memakai `pemilik_ancaman` (`umpan_b03` dibaca hasilnya, siklus C03 dicerminkan dari `status_k2`). Batas aktif/pengejar/hak serang satu sumber (sesi) dan benar-benar dipanggil ancaman.
- `PINTU_C05`, `TEKANAN_C01`, mesin `K2` di `daftar_mesin()`; `penanda_tujuan()` untuk UI; `A03_SEKAT_JAUH`, `C04_AMBANG` di `AKSI`.
- Status ancaman satu transaksi dengan simpanan sesi (berkas pendamping dihapus). **Kontrak berubah → `test_dunia.gd` diperbarui** (3 pemeriksaan berkas pendamping diganti 2 pemeriksaan blok ancaman; siklus uap: +1 pemeriksaan; total 125).
- Konfirmasi akhir: HUD tidak pernah membuka panel keputusan dan tidak mengirim token; kini mendengar `dialog_berubah`, mengirim `token`, aksi E02 benar (`luncurkan_tanpa_pengikat`), tolakan tidak menjadi akhir palsu.
- Menu aksi memakai teks desain; titik tahan (rel/kait/sekat lab) tidak membuka menu setelah tahan; menu 9 aksi sebelumnya meluap keluar layar (aksi "Alirkan daya" tak terjangkau jari) → dua kolom + gulir (ditemukan lewat simulasi sentuh).
- Semburan uap C01: volume tidak pernah terdeteksi (nama anak `Sweep_1/2`) dan tidak siklik → siklus NV2 05 dengan peringatan "AKAN MENYEMBUR".
- Kabin tak punya perpindahan → `penghubung.pindah_ke` (ambang ↔ kabin; kembali ke `ST_C04_PALKA_DALAM`).
- Titik tanpa `I_<titik>` di peta (`BC_BORDES`, `C03_AMBANG`, `C03_PEMUKUL`, `C04_KELUAR`) → zona turunan sementara dari `CP5`, `ST_C03_CERUK_BARAT`, `ST_K2_C03_TOMBOL_UTARA`, `ST_C04_KABIN_MASUK` (hanya pada peta lengkap). `SEGEL_C02` memakai `Sweep_barat/timur`; alias `ST_B03_TRANSDUSER`.
- Simpan berhasil lagi tidak menghapus pesan "belum tersimpan" → sinyal `simpan_pulih`.
- INT-PETA P1–P6: tautan pintu diterapkan di setiap `tampil` (P1); sel peta navmesh = sel bake (P2); Penghantam memakai peta kedua (`scripts/nv2/world/nav_berat.gd`, `NavigationAgent3D.navigation_layers=2`, `jalur_sah(..., berat)`) (P3). P4–P6: marker/metadata dipakai tanpa perubahan kode.

Cacat peta/desain yang ditemukan (bukan disembunyikan):
1. **Navmesh terputus pada pintu/segel yang dibake tertutup** (mis. C02 sisi barat→timur): pemain otomatis menutupnya dengan berjalan lurus; dikirim ke INT-PETA (P1 mereka).
2. **Perayap A05a-01 menutup celah x≈18** (lebar bebas kapsul 0,8 m, tubuh makhluk 0,8 m): tanpa trik, pemain yang berjalan lurus mati berulang (sampai ratusan kali dalam satu uji lama). Penyebab = **bot**, bukan jalan buntu: dengan melempar kaleng (aksi `lempar`) ke belakang makhluk agar menyelidiki bunyi, 3 dari 3 percobaan lolos tanpa mati (HP 60). Tetap catatan keseimbangan: cedera 40–60% untuk melewati A05a pada Normal.
3. Setelah mati di tengah gerak rel, rel kembali ke awal (benar); pemain harus menarik tuas lagi (`@pastikan_rel`). Makhluk yang berdiri di sapuan rel menolak tarikan ("Zona rel terhalang") sampai ia pergi.
4. Spike satu kali ≈410 ms di hanggar pada mode jendela (§5), sumber belum ditelusuri.

## 5. Kinerja (Sulit, ancaman aktif dipaksa sampai batas mode di sekitar titik ukur)
`perf_jendela.log` (jendela 1280×720, GTX 1050 Ti, 15 dtk game per titik; frame 10 ms ≈ 100 fps kemungkinan dibatasi V-sync 100 Hz, sehingga bukan batas atas):

| Titik | Aktif | Frame rata / p95 / maks | Skrip ancaman per langkah fisika (pengelola + makhluk) | Memori statis | Gambar | VRAM |
|---|---|---|---|---|---|---|
| B03 galeri | 4 | 9,99 / 11,65 / 13,67 ms | 0,139 + 0,264 = 0,40 ms | 362 MB | 195 | 1162 MB |
| C01 pompa | 4 (dipaksa; C01 tak punya slot) | 10,00 / 11,41 / 54,80 ms | 0,150 + 0,051 = 0,20 ms | 363 MB | 85 | 1155 MB |
| Hanggar C03 | 3 | 10,26 / 11,40 / **409,63 ms** | 0,117 + 0,198 = 0,32 ms | 365 MB | 859 | 1158 MB |

Headless (`perf_headless.log`, tanpa render): rata 6,9 ms (145 fps), maks 9,5–39 ms, skrip ancaman 0,17–0,34 ms, memori 389 MB. Biaya skrip ancaman ≈ 0,4 ms/langkah (angka sasaran) tercapai pada titik teramai; **spike ≈410 ms di hanggar satu kali per jendela hanya pada mode jendela (dugaan: hitch saat makhluk dipaksa hadir di awal jendela; belum dibuktikan; Belum diselesaikan)**. Perangkat Android: **Belum diuji**.

## 6. Pemisahan bukti
- **Otomatis (dunia nyata, fisika kapsul)**: semua §1–2.
- **Inspeksi visual**: tidak dilakukan pada integrasi ini (tangkapan layar peta/HUD ada dari pekerja sebelumnya; gerak/visual kabin, uap, kamera **Belum diuji**).
- **Simulasi sentuh**: rute A penuh (§2). **Android fisik**: **Belum diuji**.
- **Uji pemain baru / rasa jenuh / waktu 60–80 menit**: **Belum diuji**.
- **Audio**: tidak didengar; bunyi hanya dicatat (`sfx_log`).

## 7. Keterbatasan dan terbuka
- Pemain otomatis tidak menembak/membunuh/mendengar dan tidak melakukan rute D bagian "hentikan Perayap sebelum kontak"; hanya mengelak, mengumpan dengan kaleng, dan merawat diri.
- `NV2_ESKALA=3` (waktu 3×, langkah fisika 1/60 dtk waktu permainan); perilaku pada 1× hanya dibuktikan untuk perf.
- Zona turunan bersifat sementara sampai peta memuat `I_BC_BORDES`, `I_C03_AMBANG`, `I_C03_PEMUKUL`, `I_C04_KELUAR`.
- Pada kondisi acak, rute memerlukan 0–5 kematian bot; kematian dicatat dan tidak disembunyikan (tidak ada kekebalan).
