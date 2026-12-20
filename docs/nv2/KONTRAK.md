# NEREVOID V2.2 · Kontrak implementasi (dibaca semua pekerja)

Sumber kebenaran desain: vault `D:\MAGANG\jibril\NEREVOID\NEREVOID Game` (catatan NV2 00–18, M00–M06, 4 JSON, Canvas, 3 SVG).
**Catatan desain TIDAK boleh diubah untuk menutupi kekurangan kode.** Bila kode dan catatan bertentangan, tulis di `docs/nv2/KONFLIK.md` (butir, sumber, keputusan sementara) dan tetap ikuti catatan.
Proyek Godot: `D:\MAGANG\jibril\NEREVOID\nerevoid` (Godot 4.8, renderer Mobile, Jolt). Exe konsol: `D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe`.

## 1. Isolasi V1 dan V2
V1 TETAP bisa dimainkan. DILARANG mengubah/menghapus: `scenes/main.tscn`, `scenes/levels/nadir/**`, `scripts/game/**`, `scripts/player.gd`, `scripts/nadir/**`, `tools/gameplay/**`, `tools/nadir/**`, `data/nav/**`, `assets/nadir/**`, `project.godot`. Dilarang commit, push, reset, atau menghapus pekerjaan pengguna. Jangan menghentikan proses Godot editor milik pengguna (hanya proses yang Anda mulai sendiri).

Milik V2 (boleh diubah):
| Wilayah | Jalur |
|---|---|
| generator peta | `tools/nadir_v2/**` (salinan V1; jalur keluaran lewat `paths.gd`) |
| scene peta hasil | `scenes/levels/nadir_v2/**` (kanonik) — **build pribadi pakai env `NV2_WORK=<nama>`** (semua keluaran ke subfolder `<nama>`, hapus saat selesai) |
| navmesh | `data/nav_v2/**` |
| bahan | `assets/nadir_v2/**` |
| skrip gameplay | `scripts/nv2/**` |
| scene masuk | `scenes/nv2/main_v2.tscn` (dijalankan: `godot --path . res://scenes/nv2/main_v2.tscn`) |
| data paket | `data/nv2/*.json` (salinan 4 JSON; paket harus jalan tanpa vault) |
| alat uji | `tools/nv2/**` |
| bukti | `docs/nv2/bukti/<area>/` (png, log), laporan `docs/nv2/*.md` |
| simpanan | `user://nv2/` (override uji: env `NV2_SAVE_DIR=<jalur absolut>`; di mesin ini `user://` TIDAK bisa dibuat, jadi semua uji simpan memakai NV2_SAVE_DIR) |

Autoload V1 (`Game`, `Sfx`) selalu ada. V2 boleh MEMBACA/memakainya (mis. InputMap, Sfx) tetapi tidak boleh menaruh status V2 di `Game` dan tidak boleh memanggil `scripts/game/level.gd`. Jangan menambah autoload baru (project.godot dilindungi): V2 memakai node sesi di scene `main_v2`.

## 2. Aturan bersama
- Teks pemain bahasa Indonesia. Komentar kode bahasa Indonesia seperti V1.
- GDScript: tanpa `:=` pada ekspresi tak terketik (array literal, Variant) → tulis tipe eksplisit. Skrip yang butuh `class_name` baru perlu `godot --headless --path . --import`. Mode `--script` tak melihat autoload sebagai global: pakai `root.get_node("Game")`.
- Jalankan Godot lama: pakai `run_in_background` / batas waktu; keluaran ke file log; `ERROR: ... user://` adalah derau.
- File bersama generator (`kit.gd`, `rooms.gd`, `props.gd`, `dress.gd`, `batch.gd`, `weather.gd`, `lampfix.gd`, `build_nadir.gd`): hanya tambahan kecil dengan alat Edit (fungsi baru, nama modul baru berawalan `nv2_`). Jangan menulis ulang seluruh file. File dek (`deck_a.gd`, `deck_b.gd`, `deck_c.gd`) dimiliki satu pekerja. `deck_poros.gd`: fungsi AB milik pekerja dek A, fungsi BC milik pekerja dek B (edit per fungsi dengan Edit).
- Jangan melemahkan pemeriksaan agar lulus. Laporan jujur: tandai **Lulus / Gagal / Terhalang / Belum diuji**.
- Akhiri dengan laporan ringkas: berkas dibuat/diubah, perintah uji persis + hasil, bukti (jalur gambar/log), masalah terbuka, konflik catatan.

## 3. Kontrak penanda peta (generator → gameplay)
Semua penanda di bawah simpul `Marcadores/NV2` pada scene stasiun, tipe `Marker3D`, posisi DUNIA, ditulis lewat helper `Rm.nv2_marker(nama, pos, meta: Dictionary)` (tambahkan ke rooms.gd bila belum ada: membuat Marker3D di daftar `Rm.MARKERS_NV2`, dipasang oleh build_nadir ke `Marcadores/NV2`).
- `I_<titik>` untuk tiap 34 titik semantik di `interaksi_nv2.json` (mis. `I_A02_POS`, `I_B01_MODUL`). Posisi = pusat benda/zona sasaran. Meta wajib: `stand` (Vector3 kaki pemain), `look` (Vector3 titik bidik), `room` (kode orientasi), `radius` (m, zona dekat; default 1.6). Titik yang punya dua akses (T03 panel timur, T19 dst) → `I_<titik>` utama + `I_<titik>_ALT` (meta sama).
- `CP0…CP8`, `CP5B`: posisi kaki + yaw (rotasi Y marker) menghadap arah awal, meta `room`.
- `SP_<idslot>` (mis. `SP_A03-01`) untuk 26 slot di `spawn_nv2.json`: posisi kaki di relung asal; meta `room`, `patrol` = Array[Vector3] (titik patroli berurutan, ≥2), `escape` = Vector3 (jalur mundur).
- `ST_<nama>` titik berdiri/penting lain (ceruk aman, titik umpan, pemukul K-2 `ST_K2_A03R`, `ST_K2_B01`, `ST_K2_C03_UTARA`, `ST_K2_C03_SELATAN`, titik transduser B03, titik investigasi).
- Marker lama V1 (`Marker_*`) boleh tetap bila berguna.

## 4. Kontrak mekanisme (generator → gameplay)
Benda yang berubah keadaan dibuat sebagai simpul `MECH_<ID>` (Node3D, di bawah dek-nya) dengan anak `S_<keadaan>`; tiap `S_*` memuat visual + `StaticBody3D` kolisinya sendiri; runtime hanya menampakkan satu `S_*` dan mematikan kolisi lainnya. Meta pada `MECH_<ID>`: `states` (Array[String]), `default` (String), `room`. Opsional anak `NavBlock_<keadaan>` (NavigationObstacle/volume) bila perlu. Untuk bagian yang bergerak (sekat, rel, palka) `S_*` boleh berupa pose awal/akhir; animasi dilakukan runtime (Tween antar pose) — sediakan juga `Sweep` (Area3D volume sapuan) untuk cek terhalang.
ID baku (tambah bila perlu, catat di manifes): `SEKAT_A03A`, `SEKAT_KONTROL`, `PINTU_A04_TIMUR`, `PINTU_LAB` (B02→B03), `SEKAT_LAB` (pulau alat, orientasi `A`/`B`), `PINTU_B04`, `PINTU_GUDANG`, `PINTU_BC`, `AIR_C01` (tinggi air `0..3`), `UAP_C01` (off/on), `SEGEL_C02`, `REL_C03` (`awal`/`maju`), `KAIT_PETI2` (`macet`/`bebas`), `PALKA_C04`, `RAK_KABIN` (`terbuka`/`terkunci`), `PINTU_C05` (khusus makhluk).
Setiap pekerja dek menulis manifes `data/nv2/mech_<dek>.json`: daftar `{id, jenis, room, states, node, keterangan}` dan `data/nv2/titik_<dek>.json`: `{titik: {stand, look, room}}` untuk titik/CP/SP yang ia buat.

## 5. Kontrak API sesi (gameplay)
`scripts/nv2/session.gd`, `class_name NV2Session extends Node`, masuk grup `nv2_session`, satu-satunya pemilik status perjalanan.
Properti: `mode:int` (0 Cerita, 1 Normal, 2 Sulit), `kondisi:int` 0–4, `hp:float`, `hp_max:float`, `peluru:int`, `perban:int`, `cp:String` ("CP0"…"CP8","CP5B"), `revisi:int`, `tujuan_id:String`.
Sinyal: `tujuan_berubah(t: Dictionary)` (kunci: id, bab, ruang, tujuan, bantuan Array[3], kode_ruang, patokan, proses), `jurnal_bertambah(id: String)`, `toast(teks: String, jenis: String)`, `takarir(teks: String, sumber: Vector3, jenis: String)`, `cp_tersimpan(cp: String)`, `kondisi_berubah(k: int)`, `barang_berubah(nama: String, lokasi: String)`, `mesin_berubah(id: String, keadaan: String)`, `hp_berubah(hp: float)`, `mati()`, `akhir(id: String)`, `simpan_gagal(pesan: String)`.
Metode: `baru(mode:int, slot:int=0) -> bool`, `muat(slot:int=0) -> Dictionary` (ok, pesan), `simpan(cp_baru:String="") -> bool`, `minta_interaksi(titik_id: String, aksi: String="") -> Dictionary` (ok:bool, alasan:String, umpan:String, pilihan:Array), `tujuan() -> Dictionary`, `minta_bantuan() -> String` (tingkat berikut 1..3), `jurnal() -> Array` (entri yang sudah terbuka), `jurnal_dibaca(id)`, `sudah_punya(barang)->bool`, `lokasi_barang(nama)->String`, `keadaan_mesin(id)->String`, `set_mesin(id, keadaan)` (internal bagi runtime dunia), `terima_kerusakan(jumlah:float, sumber:String)`, `ancaman_diizinkan(id_slot)->bool`, `catat(aksi:String, rinci:Dictionary)` (log uji). Semua perubahan lewat transaksi tunggal (NV2 17 §2).
`scripts/nv2/data_nv2.gd` (`class_name NV2Data`): pemuat statis 4 JSON dari `res://data/nv2/` + validasi (jumlah, ID unik, hubungan tujuan↔interaksi↔jurnal) dengan `validasi() -> Array[String]` (kosong = valid).
Antarmuka ancaman: `scripts/nv2/threat.gd` (`class_name NV2Threat extends Node`), `siapkan(session, station_root, player)`; mendengarkan sesi, memunculkan makhluk di `SP_*`.
Antarmuka UI: `scripts/nv2/ui/hud_v2.gd` (`class_name NV2Hud extends CanvasLayer`), `pasang(session, player)`; semua teks dari sesi; peta/jurnal/bantuan/jeda/pengaturan/layar akhir; mendukung sentuh.
