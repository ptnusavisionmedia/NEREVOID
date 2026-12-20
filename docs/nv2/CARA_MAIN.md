# Cara menjalankan NEREVOID (V1 dan V2.2)

Godot 4.8 (renderer Mobile, Jolt). Di mesin pengembangan ini: `D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe` (konsol) atau editor. Semua perintah dijalankan dari folder proyek `D:\MAGANG\jibril\NEREVOID\nerevoid`.

## Memainkan
| Game | Perintah | Keterangan |
|---|---|---|
| V1 (tidak berubah) | `godot --path .` | scene utama proyek `scenes/main.tscn` |
| V2.2 "Stasiun Nadir" | `godot --path . res://scenes/nv2/main_v2.tscn` | menu: Permainan baru (Cerita / Normal / Sulit), Lanjutkan, Pratinjau peta bebas |

Kontrol V2 (papan ketik, dapat dipetakan ulang di Jeda → Pengaturan): W A S D jalan, Shift lari, Ctrl jongkok, E interaksi (tahan untuk tuas), 1–9 memilih aksi pada menu aksi titik, F senter, G lempar kaleng, H perban, klik kiri tembak, Esc jeda, Tab Buku (tujuan), M peta, J catatan/jurnal, B petunjuk bertingkat 1–3. Kontrol sentuh muncul otomatis di Android/iOS atau dengan opsi "Paksa kontrol sentuh".

Argumen uji (lingkungan atau setelah `--`): `NV2_AUTOSTART=1`/`--autostart`, `NV2_MODE=0|1|2|cerita|normal|sulit`/`--mode=1`, `NV2_CONTINUE=1`/`--continue`, `NV2_PRATINJAU=1`/`--pratinjau`, `NV2_SAVE_DIR=<jalur absolut>` (simpanan ke folder lain), `NV2_PETA=res://…tscn` (peta lain), `NV2_TANPA_TANGKAP=1` (kursor tidak ditangkap).

Simpanan V2 ada di `user://nv2/`. **Di mesin ini `user://` tidak dapat dibuat**: jalankan V2 dengan `NV2_SAVE_DIR=<folder yang dapat ditulis>` (mis. `set NV2_SAVE_DIR=C:\Temp\nv2_simpan`), kalau tidak, simpanan gagal dan HUD menampilkan "Progres belum tersimpan".

## Menguji V2 (semua headless; `NV2_SAVE_DIR` wajib, folder sementara)
Pembantu: `sh tools/nv2/_run.sh <res://skrip> <berkas log> [argumen setelah --]` (membuat dan menghapus folder simpanan sementara).

| Uji | Perintah | Keluaran |
|---|---|---|
| Inti logika (538) | `godot --headless --path . --script res://tools/nv2/test_core.gd` | LULUS/GAGAL |
| Antarmuka (274) | `… --script res://tools/nv2/test_ui.gd` | |
| Dunia dummy (125) | `… --script res://tools/nv2/test_dunia.gd` | |
| Ancaman (216) | `… --script res://tools/nv2/test_threat.gd` (±4 menit) | |
| Smoke peta kanonik | `… --script res://tools/nv2/smoke_v2.gd` | 34 `I_`, MECH, CP, SP_, navmesh |
| Uji main nyata | `… --script res://tools/nv2/playtest_v2.gd -- A B C D pecah lab simpan kendali mode opsi sentuh` | rute dari dok sampai akhir dengan pemain berfisika kapsul; `NV2_ESKALA=3` (percepatan), `NV2_TRACE=1` (jejak jalan) |
| Kinerja | `… --path . --resolution 1280x720 --script res://tools/nv2/perf_v2.gd` (jendela nyata) atau `--headless` | frame time, biaya skrip, memori di B03, C01, hanggar |
| Tangkapan layar | `… --resolution 1280x720 --script res://tools/nv2/shots_v2.gd` (bukan headless) | |

Ringkasan hasil terakhir dan bukti: `docs/nv2/integrasi.md`, `docs/nv2/bukti/integrasi/`.

## Memeriksa V1 tetap berjalan (tidak diubah)
```
godot --headless --path . --script res://tools/gameplay/smoke.gd
godot --headless --path . --script res://tools/gameplay/playtest.gd -- semua
godot --headless --path . --script res://tools/gameplay/touchtest.gd
godot --headless --path . --script res://tools/nadir/route_test.gd
```
Cek cepat V2 tanpa galat skrip dari menu sampai Permainan baru: `NV2_SAVE_DIR=<folder> godot --headless --path . res://scenes/nv2/main_v2.tscn --quit-after 300 -- --autostart --mode=1`.
