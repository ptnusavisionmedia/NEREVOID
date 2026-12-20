# NV2 inti logika (pekerja CORE)

Logika murni V2.2 tanpa dunia 3D: pemuat data, sesi tunggal, simpanan tahan gangguan, uji headless. Rujukan: KONTRAK §5, vault NV2 01–18.

## Berkas

| Berkas | Isi |
|---|---|
| `scripts/nv2/data_nv2.gd` (`NV2Data`) | Memuat 4 JSON UTF-8 dari `res://data/nv2/`, indeks per ID, `validasi()`. Teks `kondisi`/`pemicu` JSON tidak pernah dijalankan. |
| `scripts/nv2/session.gd` (`NV2Session`) | Satu pemilik status. Transaksi per aksi, tujuan, bantuan, jurnal, 34 interaksi + titik pendukung, mesin C01/C03/C04, jatah B03, siklus K-2 C03, HP/mode, slot ancaman, akhir. |
| `scripts/nv2/simpan_nv2.gd` (`NV2Simpan`) | Berkas simpanan dua generasi, tulis→baca→validasi→terbit, laporan akhir terpisah, validasi invarian (dipakai juga oleh uji). |
| `tools/nv2/test_core.gd` | Uji headless. 538 pemeriksaan LULUS/GAGAL. |
| `docs/nv2/bukti/core/test_core.log` | Keluaran uji terakhir. |
| `docs/nv2/KONFLIK.md` | Butir C1–C10 (keputusan sementara). |

Tidak ada autoload baru, tidak ada perubahan V1 atau `project.godot`. Hanya `godot --headless --import` yang mendaftarkan class_name baru ke cache `.godot/`.

## Menjalankan

```
set NV2_SAVE_DIR=<folder sementara absolut>
godot --headless --path . --script res://tools/nv2/test_core.gd
```
Di mesin ini `user://` tidak bisa dibuat. Tanpa `NV2_SAVE_DIR` uji berhenti (kode 2). Kode keluar 1 bila ada GAGAL. Folder sementara dihapus setelah selesai.

Instansiasi di scene masuk: `NV2Session.new()` sebagai anak node `main_v2` (grup `nv2_session`). `_process` memanggil `tick(delta)`; set `tick_manual=true` bila pemanggil mengatur waktu sendiri. Dunia membekukan waktu dengan `dijeda=true`.

## API tambahan di luar kontrak (kompatibel)

- `minta_interaksi(titik, aksi="", ctx={})`: `ctx` = `pesan_id` (idempotensi), `sesi_id` (tolak sesi lama), `jangkauan` (bool), `penghalang`, `dunia` (laporan sensor fisik), `token` (konfirmasi dialog). Balikan: `ok, alasan, umpan, pilihan, diterapkan, ulang, tujuan_id, revisi`. `ok=true, diterapkan=false` berarti idempoten (sudah selesai). Alasan penolakan selalu satu tindakan + lokasi dari data (`"<tujuan>. Lokasi: <lokasi>."`).
- Penerbitan CP: `auto_cp=true` (bawaan) mencatat CP dalam transaksi. Dunia boleh set `auto_cp=false` lalu memanggil `konfirmasi_aman()` saat ambang aman.
- Dunia melaporkan: `ambang_bebas`, `rel_terhalang`, `penyelam_menerjang`, `penghantam_menerjang`, `terjangan_selesai()`, `rel_tiba()`, `rel_gagal()`, `k2_tiba()`, `k2_gagal()`, `set_mesin()`, `hilang_fokus()`, `tandai_slot(id,status)`, `set_mengejar()`, `minta_hak_serang()/lepas_hak_serang()`, `tarik_penjaga_c03()`, `alasan_ancaman(id)`.
- Hidup: `matikan()`, `pulih_setelah_mati()` (muat titik aman, HP ≥ 60%, peluru/perban tidak bertambah, sekali per kematian), `pakai_perban()`, `pakai_peluru()`.
- Laporan: `laporan_akhir()`, `muat_sebelum_berangkat()` (percobaan baru, laporan lama diarsipkan `slotN_laporan_pK.json`).
- Sinyal tambahan: `dialog_berubah`, `k2_c03_berubah`, `slot_berubah`, `dimuat`.
- `daftar_mesin()` dan `keadaan_mesin(id)`: `SEKAT_A03A, SEKAT_KONTROL, PINTU_A04_TIMUR, PINTU_LAB, SEKAT_LAB, PINTU_B04, PINTU_GUDANG, PINTU_BC, RODA_C01, POMPA_C01, AIR_C01, UAP_C01, SEGEL_C02, REL_C03, KAIT_PETI2, PALKA_C04, RAK_KABIN, PINTU_C05`. `PINTU_LAB` (B02→B03) dan `PINTU_B04` terbuka bersama daya.

### Titik interaksi (`NV2Session.AKSI`)
34 titik semantik JSON (T01–T34), plus pendukung: `A02_BALAS, A02_SURAT (P01), A03_UJI, A03_SEKAT, A03_KEMBALI, A04_SEKAT, A04_PERBAN, A05A_AMBANG, B01_LABEL (J05/P02), B01_SAKELAR (J04), B03_PULAU, B03_SEKAT, B03_TRANSDUSER, B04_AMBANG, B05_AMBANG, B05_SURAT (P03), B05_PERBAN, BC_BORDES (CP5), C03_AMBANG, C03_PEMUKUL (utara/selatan), C04_KELUAR`. Titik berakses ganda (`..._ALT`) dinormalkan ke titik utama dan berbagi satu status.

## Pemetaan catatan → fungsi

| Catatan | Fungsi/area |
|---|---|
| NV2 01, 07 jurnal | `_tambah_jurnal`, `jurnal()`, `jurnal_dibaca`, `jejak_hilang` (tanpa judul), J04 menyisipkan "Tadi aku mengetuk balik" bila `ketukan=="balas"` |
| NV2 08, 12 pemilihan tujuan | `_hitung_tujuan` (akhir→dialog T34→bab terjauh), `_pilih_jejak` (pilihan pemain > jarak > ID), `minta_bantuan`, `_bantuan_untuk` (T29 tanpa anjuran peti 2 bila kait bebas), ikon petunjuk 90 dtk |
| NV2 10 cedera, mode, kaleng | `cedera_untuk`, `terima_kerusakan` (jeda 1,5/2,0 dtk, ID serangan), `pakai_perban`, `batas_aktif`, `batas_mengejar`, `minta_hak_serang` |
| NV2 12 kondisi 0–4, lima benda, CP | `S.barang` (satu lokasi tiap benda), `_set_kondisi`, `_set_cp` (urutan eksplisit, CP8 selalu diperbarui) |
| NV2 15 populasi | `alasan_ancaman`, `ancaman_diizinkan`, `tandai_slot`, `tarik_penjaga_c03` |
| NV2 16 T01–T34 | `_jalankan` + `_h_*` |
| NV2 17 §2 transaksi | `_proses`: validasi awal → handler → `revisi+1` → `_selesai_tx` (tujuan, mesin_berubah, simpan, sinyal). Aksi ditolak yang mengubah status dicatat di `pelanggaran` dan dikembalikan. |
| NV2 17 §4 K-2 | `_h_transduser`, `_pakai_jatah_b03`, `_antri`, `_h_pemukul`, `tick` (MENUJU→TERPIKAT 8 dtk→PULIH 2 dtk→SIAP) |
| NV2 17 §5 CP8 | `_h_palka/_h_rak/_h_kunci/_h_keluar/_buka_dialog/_h_luncur/_h_darurat` (token konfirmasi) |
| NV2 17 §6 simpanan | `NV2Simpan.tulis/pilih_terbaik/periksa/tulis_laporan`, `NV2Session.muat/simpan/muat_sebelum_berangkat` |

## Daftar pemeriksaan (538)

Satu baris per kelompok; tiap butir tercetak LULUS/GAGAL beserta alasan di log.

| Kelompok | Isi |
|---|---|
| D01/D02 | 23/34/102/34/26 data, hitung ulang 12/20/26, UTF-8; 8 data cacat (ID ganda, ruang, bantuan kosong, lanjut putus, titik ganda, total mode, slot ganda, berkas hilang) terdeteksi dengan berkas+ID+sebab dan data utama tak tergantikan |
| Aksi dasar | titik/aksi tak dikenal, jangkauan, sesi lama, alasan = satu tindakan+lokasi, ditolak tidak mengubah revisi |
| NV2 14 rute A–D | A tanpa tembakan E01; B tanpa suara/K-2/jatah lab/J17/E02+E03; C berubah pikiran (modul dulu, B04 dini, terpandu, atas→bawah, batal darurat, kait setelah keluar) E01+E03; D Sulit, darurat sadar, E02 saja |
| Semua mode | Cerita/Normal/Sulit dengan tanpa senjata dan tanpa suara selesai |
| R01–R09 | A03 semua jalur satu J02, tertabrak sekali; urutan roda/modul/soket, beban keempat, pilihan terkunci; 12 urutan J06–J08 × lampu/K-2; B04 dini/terpandu/jam kembali/ekspor/koper; BC/P03/aktuator; C01 arah, 4 kombinasi siku, uap, dua pelepas; C02 ambang terhalang, muat saat air turun; rel terhalang, CP7; kabin dan token |
| D05 | 16 kombinasi surat × akhir: satu hasil utama tiap kombinasi, E03 hanya pada 2 |
| Tujuan/bantuan/jurnal | tiga tingkat, reset, petunjuk 90 dtk sekali, jeda, bantuan T29, tanpa bocor judul |
| HP/mode | 20/25/30/40% (Cerita separuh), jeda beruntun, ID serangan, perlindungan pembuka 2 dtk, perban, mati→pulih 60% sekali |
| Ancaman (M01–M04) | 12/20/26, batas aktif/pengejar, pemicu, satu kontak, penarikan penjaga C03, Penghantam tunggal, jeda K-2 enam detik |
| Pengalihan/K-2 (M04, M05) | antrean satu perintah, mati membatalkan, Penyelam mati, siklus 8+2 dtk dengan jeda |
| CP0–CP8,CP5B | simpan→keluar→muat→mati→pulih untuk 10 titik: fakta sama, tujuan, tanpa duplikasi |
| S01–S07 | skenario NV2 18 dan laporan akhir (terputus, muat sebelum berangkat, percobaan baru) |
| S06/data rusak | simpan gagal (pesan persis), proses putus 3 tahap, generasi atas rusak→cadangan, keduanya rusak→berkas dipertahankan+slot lain, 14 tolak validasi isi (amplop checksum-sah), dua generasi bergilir, revisi usang ditolak |
| D04 | pesan sama, klik ganda, dua alirkan serentak, pesan sesi lama |
| D03 | penelusuran BFS 718 status (tanpa pemotongan) pada 49 aksi: semua punya tujuan, semua punya jalan ke akhir (716 ke E01, 680 ke E02), kedua hasil terjangkau sebelum koper dikunci, E02 tak pernah tersedia setelah terkunci, semua status lolos invarian simpanan |

Uji sanity (mutasi, dibatalkan): menghapus syarat kait pada kunci koper, memberi E03 tanpa surat, dan menghapus syarat rekonstruksi pada ekspor masing-masing menghasilkan GAGAL pada uji terkait.

## Hasil

`docs/nv2/bukti/core/test_core.log`: LULUS=538 GAGAL=0 (43 dtk), Godot 4.8-stable headless, Windows 11. Noise `ERROR: ... user://` dan `Parse JSON failed` pada berkas rusak sengaja adalah derau yang diharapkan.

## Belum diuji / Terhalang

- Terhalang: simpanan nyata di `user://nv2/` (direktori `user://` tak bisa dibuat di mesin ini); semua uji memakai `NV2_SAVE_DIR`.
- Belum diuji: integrasi dengan dunia 3D (kolisi, navmesh, animasi pintu/rel/air, marker `I_*`), perilaku AI makhluk (hanya aturan izin/jatah di sesi), HUD, sentuh, perangkat fisik, performa/memori, pemain baru, durasi 60–80 menit.
- Batas D03: ruang aksi 49 aksi (rancangan panel diperkecil ke 4 beban; surat, sekat, dan kosmetik dikeluarkan dari kunci status). Ia membuktikan ketercapaian logika, bukan keterlaksanaan fisik.
- `ambang tertutup tubuh`, `rel terhalang`, `penyelam menerjang` disimulasikan lewat properti yang dilaporkan dunia; sensor fisik sebenarnya belum ada.

## Konflik catatan
Lihat `docs/nv2/KONFLIK.md`, bagian "Inti logika": butir C1–C10.


## Pembaruan integrasi (INT-GAME)
Kontrak berubah sengaja saat semua bagian disatukan dan dimainkan pada peta kanonik; ringkasan, alasan, bukti dan hasil uji ulang ada di `docs/nv2/integrasi.md` (bagian "Penyelesaian butir lintas-pekerja") dan `docs/nv2/KONFLIK.md` ("Keputusan INT-GAME"). Cara menjalankan: `docs/nv2/CARA_MAIN.md`.
