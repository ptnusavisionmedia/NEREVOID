# Antarmuka V2 (NV2Hud)

Kode: `scripts/nv2/ui/hud_v2.gd` (`NV2Hud`), `touch_v2.gd` (`NV2Touch`), `denah_v2.gd` (`NV2Denah`). Alat uji: `tools/nv2/fake_session.gd`, `test_ui.gd`, `shots_ui.gd`.
Pemakaian: `var h := NV2Hud.new(); add_child(h); h.pasang(sesi, pemain)`. Sentuh dibuat otomatis oleh `pasang` (aktif di Android/iOS, `--touch`, atau opsi "Paksa kontrol sentuh").
V1 tidak disentuh. Aksi InputMap `nv2_jeda/peta/jurnal/buku/bantuan` didaftarkan UI saat `pasang` (menyalin pemetaan V1 `jeda`/`peta`/`tujuan` bila ada); aksi V1 yang belum ada (maju, interaksi, lempar, senter, tembak, dst.) didaftarkan dengan tombol bawaan V1.

## API publik tambahan (dipanggil dunia/sesi)
| Metode | Fungsi |
|---|---|
| `buka_keputusan("E01"/"E02")` | panel keputusan CP8 (E02 dua langkah). Mengonfirmasi lewat `sesi.minta_interaksi("C04_LUNCUR"/"C04_DARURAT", "konfirmasi")`; peninjauan J17: aksi `"tinjau"`; batal: `"batal"` |
| `ambang_terhalang()`, `peluru_memantul()` | pesan tengah-bawah |
| `lapor_gagal(kunci)` | dua gagal pada mekanik sama memunculkan ikon buku sekali |
| `buka_buku(tab)`, `buka_jeda()`, `buka_pengaturan()`, `tutup_semua()`, `is_modal()` | panel; `is_modal()` dipakai sentuh |
| `tujuan_dict["penanda"]: Vector3` atau `sesi.penanda_tujuan()` | titik dunia pintu/tangga yang bisa dicapai (tampil hanya sesudah petunjuk tingkat 2) |

Asumsi duck-typing di luar KONTRAK §5 (semua opsional, UI tidak gagal bila tak ada): `sesi.bantuan_tingkat`, `sesi.ruang_dilewati: Array`, id mesin `K2` (keadaan `menuju|terpikat[:detik]|pulih|siap|menunggu|aman`), `TEKANAN_C01`, `AIR_C01`, `UAP_C01`, `REL_C03`, `KAIT_PETI2`, `RAK_KABIN`; `pemain.focus.prompt` atau `pemain.interact_prompt`, `pemain.look_by(Vector2)`, `pemain.alive`. Entri `jurnal()` boleh berupa ID atau Dictionary (field `dibaca` opsional). Tabel di KONFLIK.md.

## Pemetaan catatan → kode
| Catatan | Kode |
|---|---|
| NV2 08 satu tujuan, kode ruang, tiga petunjuk berurutan, ikon buku 90 d / dua gagal, penanda arah mengikuti tingkat | `_render_tujuan`, `minta_bantuan`, `_teks_bantuan`, `_process` (hitung 90 d hanya saat dunia berjalan), `penanda_dunia`, `_gambar_overlay` |
| NV2 11 satu aksi dua kendali | `_daftarkan_aksi`, `touch_v2.gd` mengirim `InputEventAction` yang sama dengan papan ketik; teks layar memakai `_nama_tombol` |
| NV2 11 dunia berhenti saat membaca | `_sinkron_modal` (`get_tree().paused`, kursor bebas, sentuhan dilepas) |
| NV2 11 takarir + arah relatif kamera, tanpa suara | `_pada_takarir`, `arah_takarir`, tepi bahaya (`_tepi`), opsi takarir/kilatan |
| NV2 11 membaca: Tujuan/Peta/Catatan, REKAMAN, skala teks 150 %, tombol kembali tetap | `buka_buku`, `_isi_tujuan/_isi_peta/_isi_catatan`, `opsi.teks` |
| NV2 07 jurnal, surat P01–P03 | `_isi_catatan`, `_pilih_entri` → `jurnal_dibaca`; judul belum terbuka tidak pernah dibaca dari basis data |
| NV2 12/17 §6 pesan simpan gagal | `_pada_simpan_gagal`, banner + panel + tombol Coba lagi |
| NV2 12/17 §5 keputusan akhir, laporan | `buka_keputusan`, `_bangun_keputusan`, `_pada_akhir`, `_bangun_akhir`, `_dialog_permainan_baru` |
| NV2 09/M-denah peta pemain | `denah_v2.gd` (koordinat dari Nadir-A/B/C.svg; ruang berpagar hanya tampak sesudah tetangga dilewati) |

## Pemeriksaan dan hasil
Ukuran uji layar: 1280×720 dan 720×360, skala konten dimatikan (kasus terburuk piksel nyata).
| Pemeriksaan | Bukti | Hasil |
|---|---|---|
| Satu tujuan tampil, kode ruang, reset per tujuan | `test_ui.gd` | Lulus |
| Bantuan 3 tingkat berurutan, tidak otomatis, tingkat 4 tak ada, ikon buku 90 d sekali | `test_ui.gd` | Lulus |
| Semua panel (buku×3, jeda, pengaturan) buka/tutup, tumpukan, dunia beku/lanjut, kehilangan fokus → jeda | `test_ui.gd` | Lulus |
| Jurnal tidak membocorkan judul; P01 ditandai dibaca; Bacaan terakhir; label REKAMAN | `test_ui.gd` | Lulus |
| Takarir (arah kiri/depan/belakang, maks, matikan), antre saat jeda, toast ditunda saat bahaya, tepi bahaya saat suara 0 | `test_ui.gd` | Lulus |
| Indikator K-2 (6 keadaan), mesin lokal, pesan Ambang terhalang / Peluru memantul, status HP/peluru/perban | `test_ui.gd` | Lulus |
| Pemetaan ulang tombol + benturan ditolak, alias V1 `peta` dihormati | `test_ui.gd` | Lulus |
| Konfirmasi E02: fokus awal Batal, klik basi/terlalu cepat ditolak, dua langkah, Esc & fokus hilang membatalkan, tak ada akhir ganda | `test_ui.gd` | Lulus |
| E01 satu langkah; layar akhir tiga pilihan terpisah; laporan E02 + enam nama; E03 hanya bila P01–P03 dibaca; penggantian slot meminta konfirmasi | `test_ui.gd` | Lulus |
| Simpan gagal: pesan persis, tetap tampil bila gagal lagi, hilang saat berhasil | `test_ui.gd` | Lulus |
| Sentuh: stik+pandang+interaksi bersamaan, jari pandang melintasi Tembak tidak menembak, fokus hilang & buka panel membersihkan masukan, sasaran ≥ 48 px, sela ≥ 8 px, di dalam layar | `test_ui.gd` (peristiwa sentuh sintetis) | Lulus |
| Tidak ada simpul kontrol keluar layar (HUD, semua panel, teks 100 % dan 150 %) pada kedua ukuran | `test_ui.gd` | Lulus |
| Inspeksi visual tangkapan layar (HUD, bantuan+penanda, peta A/B/C, buku, jurnal, jeda, pengaturan, konfirmasi 1/2, simpan gagal, laporan, teks 150 %, sentuh) | `bukti/ui/*.png` (dilihat langsung) | Lulus; cacat yang ditemukan sudah diperbaiki (lihat bawah) |
| Sentuh pada Android fisik | – | **Belum diuji** |
| Uji pemain / komprehensi petunjuk | – | **Belum diuji** |
| Integrasi dengan sesi/dunia asli (CORE), nama tombol nyata dari pemain V2, penanda dunia nyata, kamera nyata | – | **Belum diuji** (hanya `NV2FakeSession` + pemain tiruan) |
| Jeda saat Penghantam sibuk mempertahankan sisa waktu; "tunggu tombol pemicu dilepas" setelah menu ditutup | – | **Belum diuji** (menyangkut dunia; UI hanya melepas aksi `nv2_*` dan membekukan pohon) |

Perintah: `godot --headless --path . --script res://tools/nv2/test_ui.gd` (log `bukti/ui/test_ui.log`: 274 lulus, 0 gagal); `godot --path . --resolution 1280x720 --script res://tools/nv2/shots_ui.gd` dan `--resolution 720x360`.
Perangkat: Windows 11, GPU GTX 1050 Ti (D3D12, Mobile renderer), Godot 4.8.

## Cacat ditemukan dan diperbaiki
- Footer panel melebar melewati layar 720×360 pada teks 150 % → diganti `HFlowContainer`.
- Kolom takarir/prompt bawah keluar layar bawah di 720×360 → tumbuh ke atas dari tepi bawah.
- Mode sentuh: status/toast menimpa tombol Interaksi/Tembak → dipindah ke kolom kiri; prompt HUD disembunyikan (tombol sudah menampilkannya).
- Label ruang di peta tertimpa penanda pemain → kode ruang di pojok kiri atas.
- Akses `freed instance` saat skala teks diubah → dicek `is_instance_valid`.

## Keterbatasan terbuka
- Sisi tombol sentuh (kiri/kanan) belum bisa dipilih; hanya ukuran, sensitivitas, getar.
- Lempar kaleng: ketuk saja (pratinjau tahan/batal belum ada).
- Peta tidak menampilkan alasan kunci/penghalang per pintu (butuh data dunia; `ruang_dilewati` dan tujuan dipakai).
- Ruang "dilewati" dilacak lokal dari posisi pemain + `sesi.ruang_dilewati` bila ada; tidak disimpan sendiri.
- Tombol Tab (V1 `tujuan`) hanya membuka Buku bila tak ada panel (di panel dipakai untuk pindah fokus).
- Pada layar 720×360 dengan banyak bahaya serentak, kolom kiri (tujuan + status) dan kolom bawah bisa berdekatan; belum ada tabrakan pada tangkapan layar uji.


## Pembaruan integrasi (INT-GAME)
Kontrak berubah sengaja saat semua bagian disatukan dan dimainkan pada peta kanonik; ringkasan, alasan, bukti dan hasil uji ulang ada di `docs/nv2/integrasi.md` (bagian "Penyelesaian butir lintas-pekerja") dan `docs/nv2/KONFLIK.md` ("Keputusan INT-GAME"). Cara menjalankan: `docs/nv2/CARA_MAIN.md`.
