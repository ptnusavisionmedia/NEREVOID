# Ancaman V2 (pekerja THREAT)

Sistem ancaman NEREVOID V2.2: 26 individu unik, empat jenis makhluk, hak serang tunggal, aturan kemunculan adil, K-2 (A03r, B01, B03, C03), kaleng, bunyi, pemulihan dan ekspor/impor status. V1 (`scripts/game/**`, `monster.gd`, `level.gd`) tidak disentuh. Tidak ada autoload baru, commit atau push.

## 1. Berkas

| Berkas | Isi |
|---|---|
| `scripts/nv2/monster_v2.gd` (`NV2Monster`) | Perayap, Pendengar, Penyelam, Penghantam. Turunan `scripts/game/monster.gd` (visual primitif disalin; logika ditulis ulang). |
| `scripts/nv2/threat.gd` (`NV2Threat extends Node`) | Pengelola: jadwal 26 ID, batas, hak serang, bunyi, K-2, Penghantam, pemulihan, ekspor/impor. |
| `scripts/nv2/kaleng_v2.gd` (`NV2Kaleng`) | Kaleng lempar V2 (benturan pertama saja). |
| `tools/nv2/test_threat.gd` | Uji headless (lihat bagian 7). |
| `tools/nv2/lantai_uji_threat.gd`, `pemain_uji.gd`, `sesi_uji_threat.gd` | Lantai uji sintetis (NavigationRegion3D, kapsul pemain, sesi tiruan, penanda `SP_*` tiruan). |
| `docs/nv2/bukti/threat/` | Log uji (`test_threat_mentah.log`, `test_threat.log`). |

## 2. Antarmuka

```gdscript
var ancaman := NV2Threat.new(); add_child(ancaman)
ancaman.siapkan(session, station_root, player)       # KONTRAK §5
ancaman.pemicu("PINTU_BERAT")                         # peristiwa sesi/dunia (juga lewat sinyal sesi, lihat 5)
ancaman.bunyi(pos, radius, jenis, sumber)             # satu-satunya jalan bunyi -> AI. Latar/musik/menu tidak pernah memanggilnya
ancaman.lempar_kaleng(asal, arah, 10.0) -> {ok, jatuh|alasan}   # alasan: belum_siap (3 dtk) | tanpa_sasaran (batal tanpa biaya)
ancaman.perkiraan_jatuh(asal, arah, 10.0) -> {ok, pos, normal}
ancaman.umpan_b03() -> {ok, alasan, teks}             # sekali pakai; jalur_aman | menunggu | antre_penuh | jatah_habis | rute
ancaman.umpan_c03("utara"|"selatan") -> {ok, ...}     # berulang; siklus bersama MENUJU→TERPIKAT 8 dtk→PULIH 2 dtk→SIAP
ancaman.umpan_a03r(); ancaman.umpan_b01()             # tidak memakai jatah B03
ancaman.tarik_penjaga_c03()                           # dipanggil otomatis oleh PINTU_BERAT
ancaman.ekspor_status() -> Dictionary / impor_status(d) -> bool   # JSON-aman; satu tubuh per ID
ancaman.pulih_setelah_mati() / pulih_setelah_muat()   # sinyal sesi `mati` memanggil yang pertama
ancaman.status_k2(), statistik(), profil(), laporan_marker(), ancaman_aktif (false = uji "tanpa AI")
```

Sinyal pengelola: `slot_berubah(id, status, alasan)`, `penghantam_tahap_berubah(t)`, `k2_berubah(nama, fase, sisa)`, `denyut_lampu(pos, jumlah)`.
Status slot: `belum → menunggu → hadir → mundur → mati | selesai` (mati/selesai tidak pernah kembali aktif). Riwayat per ID (tunda dan alasan) ada di `slots[id].riwayat` dan `log_peristiwa`.

## 3. Pemetaan catatan → kode

| Catatan | Kode |
|---|---|
| NV2 10 empat cara selamat | `monster_v2.gd`: Perayap `_mulai_terjang_ancang` (bahu turun 0,6 dtk → lompatan 3,4 m yang bisa meleset → cakar tersangkut 1,4 dtk); Pendengar `dengar`/`_mulai_selidik` (menoleh 0,7 dtk lalu menuju bunyi, `sight`=0, sentuhan tetap berbahaya); Penyelam ancang 1,2 dtk, arah terkunci sejak ancang, lurus, berhenti di pelindung solid atau ujung 16 m, jeda 2,5 dtk; Penghantam ancang 1,8 dtk, jeda 3 dtk, `hit()` memantul ("Peluru memantul • Cari perlindungan"), serbuk `CPUParticles3D` dan marka lantai. |
| NV2 10 pelacakan | `_lihat_pemain` (fov, jarak, senter ×1,3, jongkok ×0,65, garis pandang), `_chase` (hilang kontak → periksa posisi terakhir → `SEARCH` 4 dtk, 6 dtk pada Sulit → patroli), tak mengikuti posisi di balik dinding, `_pantau_buntu` (jalan memutar, lalu patroli, tidak menembus), `dengar` hanya bila sektor sumber terjangkau lewat jalur navigasi. |
| NV2 10 radius dengar | `RADIUS_LANGKAH` di `threat.gd`: karet 1, kisi 5, lari kisi 12 m (pelat dan lari karet/pelat adalah interpolasi yang dapat disetel); diam tidak memicu; Sulit kisi ×1,2; kaleng 14 m, tembakan 22 m. |
| NV2 10 mode | Cerita ancang ×1,5 dan cedera ×0,5; Sulit pencarian 6 dtk dan kisi ×1,2 (`mode_ancang`, `mode_search`, `skala`). |
| NV2 15 batas | `slots` per mode (12/20/26), `GERBANG_RADIUS` (aktif 2/3/4), `minta_kejar` (1/2/3), `minta_hak` (satu kontak), `aktif_saat_penghantam`. |
| NV2 15 aturan kemunculan | `cek_spawn()`: sektor aman, sesi, total, pembuka, Penghantam, lintasan Penyelam, jendela K-2, batas aktif, jarak ≥ 6 m, kamera (frustum + garis pandang, kaca tembus pandang, kamera muat), ≥ 3 m dari titik pulih dan interaksi, kapsul bebas, navigasi ke titik selidik, tidak mengapit, tidak menutup jalur keluar. Ditunda dan dicatat; kandidat dipensiunkan bila pemain melewati sektor (`_pensiun_menunggu`). |
| NV2 15 giliran | `minta_hak`/`lepas_hak`/`_pantau_hak`, ID serangan `id#n`, `_kena` (pasangan serangan-korban sekali), `grace_sisa` 1,5 dtk (2 dtk setelah insiden pembuka A03), 0,5 dtk setelah antarmuka ditutup (`NOTIFICATION_UNPAUSED`). |
| NV2 17 §4 Penghantam, K-2, serangan tertunda | `_mulai_urutan_penghantam`, `tarik_penjaga_c03`, `_penjaga_c03_aman`, `penghantam_tahap` 0–3, `umpan_b03` (antrean ≤ 1, "Menunggu lintasan bebas", "Jalur aman"), siklus C03 (`_perbarui_k2`), `_gagal_c03` (lepas kunci, catat). |
| NV2 12 pulih | `pulih_setelah_mati`: epoch baru, serangan dibatalkan, hak kosong, antrean/siklus dibersihkan, makhluk ke posisi patroli aman di luar pandangan titik pulih (`_posisi_aman_patroli`, `pindahkan`). `impor_status` membangun ulang satu tubuh per ID di posisi aman (`_pos_muat`). |
| NV2 11 penyajian | `tanda()`: bunyi (`Sfx.play_at` bila ada, juga `sfx_log`), takarir dan toast lewat `session.takarir/toast` dari peristiwa yang sama, visual di makhluk (animasi merunduk, marka, serbuk). |
| NV2 02–06 | A03: Perayap + `umpan_a03r`; B01: dua Pendengar + `umpan_b01` (jendela 6 dtk) + penundaan B01-05/06; B03: Penyelam tunggal + B03-07 hanya bila lintasan kosong; B05; C03: penjaga → Penghantam; C01/C02/C04 tanpa slot. |
| M04 hanggar | Penghantam hanya di C03 (`ruang_di`/sektor aman), lintasan lurus dihentikan kolom, pemukul `ST_K2_C03_UTARA/SELATAN`. |

## 4. Penanda yang diharapkan dari peta (di bawah `Marcadores/NV2`, `Marker3D`, posisi dunia)

| Penanda | Meta | Catatan |
|---|---|---|
| `SP_<idslot>` untuk 26 ID (`SP_A03-01`; `SP_A03_01` juga diterima) | `room` (kode ruang, wajib), `patrol` Array[Vector3] ≥ 2 (titik pertama bukan titik awal), `escape` Vector3 | Posisi = kaki di relung asal, di balik pelindung solid. `SP_C03-03` berada di balik pintu C05 (tubuh hanya muncul setelah sesi membuka `PINTU_C05`). `escape` penjaga C03 harus kantong tertutup yang berjarak ≥ 6 m dari asal dan terlihat bila pemain mengamati. |
| `ST_K2_A03R`, `ST_K2_B01` | – | Titik bunyi pemukul (sisi dok / dinding barat). |
| `ST_K2_B03_TRANSDUSER` | – | Sisi dalam lab dari pintu. Bila jalur Penyelam ke titik ini melewati `ST_PINTU_LAB` (meta `radius`, bawaan 1,2) perintah ditolak. |
| `ST_K2_C03_UTARA`, `ST_K2_C03_SELATAN` | – | Titik berdiri/bunyi pemukul. |
| `ST_RUANG_<kode>` | `min` Vector3, `max` Vector3 (AABB dunia) | Dianjurkan untuk 23 kode ruang. Dipakai untuk sektor aman (`aman`), sektor pemain dan penempatan. Tanpa penanda ini pengelola memakai meta `room` penanda terdekat (≤ 10 m, ≤ 3,5 m vertikal) yang lebih kasar. |
| `ST_TRIG_<PEMICU>[_sufiks]` | `radius` (bawaan 3 m) | Zona pemicu ruang untuk `POS_DILEWATI`, `SIMPANG_DITINGGALKAN`, `LORONG_DIMASUKI`, `CERUK_DILEWATI`, `BENGKEL_TERLIHAT`, `GALERI_AMAN`, `LAB_DILALUI`, `GUDANG_DIMASUKI`, `PINTU_BERAT`. Pemicu dari sesi tidak perlu zona. |
| `ST_CERUK*`, `ST_LINDUNG*`, `ST_PERLINDUNGAN*`, `ST_KELUAR*`, `ST_AMAN*` | – | Perlindungan/jalan keluar pemain (uji "tidak menutup jalur keluar"). Tanpa penanda ini uji itu dilewati (tercatat). |
| `I_<titik>`, `CP0…CP8`, `CP5B` | sesuai KONTRAK §3 | Jarak ≥ 3 m dari `I_*` dan dari CP aktif untuk kemunculan. |
| Badan lantai | meta `permukaan` ∈ `karet|kisi|pelat` pada StaticBody3D lantai (atau induk ≤ 2 tingkat) | Menentukan radius langkah. Tanpa meta: `pelat`. |
| Kaca (StaticBody3D) | meta `kaca` | Tembus pandang untuk uji kamera; menghalangi gerak dan serangan. |
| Pintu/sekat | grup `sekat` atau meta `pintu` | Makhluk yang menabrak ini berhenti mengejar (V1). Pintu tertutup harus juga memutus navmesh (NavigationLink/bake per keadaan). |
| Kamera muat | grup `nv2_kamera_muat` (Camera3D) | Ikut dihitung "terlihat". |
| `MECH_PINTU_C05` | – | Pengelola memanggil `session.set_mesin("PINTU_C05", "terbuka"/"tertutup")` bila ada. |

Navigasi: peta navigasi bawaan `World3D` (satu peta, jarak jalur bersih ≥ radius kapsul Penghantam 0,65 m dari tepi solid). Fixture uji menambah margin 0,8 m di sekitar benda solid; peta V2 asli harus memberi jarak yang sama atau makhluk akan macet di sudut (dinyatakan buntu setelah 3 dtk, lalu memutar).

## 5. Yang dibaca dari sesi (duck-typing; tidak bergantung pada `session.gd`)

Properti: `mode`, `hp`, `hp_max`, `cp`. Metode bila ada: `terima_kerusakan(jumlah, sumber[, id_serang])` (jumlah = persen × `hp_max` × skala mode; pengelola memakai nilai balik bool), `ancaman_diizinkan(id)`, `set_mesin(id, keadaan)`, `catat(aksi, rinci)`, `ruang_pemain()`. `takarir`/`toast` dipanggil sebagai metode atau diemisi sebagai sinyal. Sinyal yang didengar bila ada: `jurnal_bertambah` (J02→INSIDEN_SELESAI, J03→KAPAL_DITANDAI, J06–J08→JEJAK_SATU/DUA/TIGA menurut jumlah ID unik, J10→KOPER_DIAMBIL, J14→KAMERA_MUAT), `barang_berubah` (modul/roda dibawa→BARANG_PERTAMA, modul terpasang→MODUL_TERPASANG, koper dibawa→KOPER_DIAMBIL, aktuator dibawa→AKTUATOR_DIAMBIL), `mesin_berubah` (id memuat `DAYA` selain mati/padam/off→DAYA_AKTIF; keadaan memuat `K-2` memulai jendela 6 dtk), `kondisi_berubah(4)`→KAMERA_MUAT, `cp_tersimpan`, `mati`, `pemicu_ancaman(nama)` (opsional, langsung).

Bunyi pemain: pengelola menghitung langkah dari `player.velocity` dan permukaan (pemain tidak perlu memanggil). Tembakan: `bunyi(pos, 22, "tembakan")`; sinyal `Game.noise_made` bila ada hanya diteruskan untuk `tembakan`/`benda`/`mesin`/`getar` (langkah V1 diabaikan).

## 6. Angka yang dapat disetel

Konstanta di awal `threat.gd` (`AKTIF_RADIUS` 45, `GERBANG_RADIUS` 55, `PENSIUN_JAUH` 55, `JARAK_SPAWN_MIN` 6, `JARAK_CP_MIN` 3, `GRACE_CEDERA` 1,5, `GRACE_PEMBUKA` 2, `K2_C03_TERPIKAT` 8, `K2_C03_PULIH` 2, `K2_B01_JENDELA` 6, `KALENG_RADIUS` 14, `TEMBAKAN_RADIUS` 22, `KALENG_ULANG` 3, `RADIUS_LANGKAH`) dan tabel `CFG` di `monster_v2.gd` (HP, kecepatan, ancang, jeda, persen cedera 20/25/30/40).

## 7. Pengujian

Perintah: `godot --headless --path . --script res://tools/nv2/test_threat.gd` (semua bagian) atau `... -- <bagian ...>`; `NV2_ESKALA=1` mematikan percepatan (bawaan 4×: `Engine.time_scale`=4 dan `physics_ticks_per_second`=240 sehingga langkah tetap 1/60 dtk permainan; semua pengukuran memakai waktu permainan). Kode keluar 1 bila ada GAGAL.

Terakhir dijalankan: Godot 4.8-stable (Windows, headless, Jolt), lantai uji sintetis, percepatan 4×. Hasil: **LULUS=216, GAGAL=0, TERHALANG=2** (kode keluar 0, ±217 dtk nyata). Bukti: `docs/nv2/bukti/threat/test_threat.log` (ringkas) dan `test_threat_mentah.log` (mentah, memuat derau `user://` dan galat penutupan dunia "space is null" saat dunia uji dibuang).

| Bagian | Lulus | Gagal | Terhalang | Cakupan |
|---|---:|---:|---:|---|
| `data` | 8 | 0 | 0 | 26 ID unik, satu Penghantam, 12/20/26 slot per mode |
| `total` | 11 | 0 | 0 | total individu per mode 12/20/26 sepanjang perjalanan penuh; batas total ditegakkan walau data berlebih |
| `aktif` | 12 | 0 | 0 | batas aktif 2/3/4 dan pengejar 1/2/3 (dipakai penuh) |
| `kontak` | 7 | 0 | 0 | satu hak serang, jeda cedera 1,5/2 dtk, kena sekali per ID serangan, 20% HP maks |
| `spawn` | 17 | 0 | 0 | tidak muncul di kamera/titik pulih/interaksi/jalur keluar/mengapit/<6 m/dinding; tunda lalu muncul; pensiun bila dilewati; sektor aman; sesi menolak |
| `tanda` | 19 | 0 | 0 | tanda ancang (bunyi+takarir) sebelum setiap cedera pada keempat jenis; ancang >= NV2 10 |
| `penyelam` | 7 | 0 | 0 | ancang 1,2 dtk, lurus (simpangan 0), tak berbelok, berhenti di pelindung solid, jeda 2,5 dtk |
| `penghantam` | 6 | 0 | 0 | tak mati oleh 200 peluru, teks pantulan, ancang 1,8 dtk, lurus, jeda 3 dtk |
| `c03` | 25 | 0 | 0 | penarikan penjaga, Penghantam tunggal, siklus K-2 8,0/2,0 dtk, siklus bersama, jeda mempertahankan sisa, gagal rute, antrean, pukulan kontak, mati saat siklus, pintu C05 |
| `k2b03` | 14 | 0 | 0 | jatah B03 sekali, Jalur aman, antrean<=1, tanpa melewati pintu, tidak bocor ke C03/B01 |
| `k2lain` | 13 | 0 | 0 | K-2 B01 (jendela 6 dtk, penundaan B01-05/06), A03r berulang, kaleng (3 dtk, tanpa sasaran) |
| `pulih` | 14 | 0 | 0 | mati/muat: epoch, antrean kosong, posisi aman, tanpa duplikasi, ekspor/impor JSON, mati tetap mati, data rusak ditolak |
| `pendengar` | 8 | 0 | 0 | radius karet 1/kisi 5/lari kisi 12, diam tak memicu, buta, sentuhan berbahaya, menoleh |
| `sektor` | 3 | 0 | 0 | monster tak pernah masuk AB (sektor aman), tak ada slot di sektor aman |
| `mode` | 5 | 0 | 0 | Cerita ancang x1,5 dan cedera x0,5; Sulit pencarian 6 dtk dan kisi x1,2 |
| `lacak` | 10 | 0 | 0 | hilang kontak -> cari 4/6 dtk -> patroli, tak mengikuti di balik dinding, tanpa teleport |
| `jeda` | 3 | 0 | 0 | dunia dijeda: AI dan penghitung beku; 0,5 dtk tanpa serangan sesudahnya; pengaturan tanpa AI |
| `rute` | 4 | 0 | 1 | cara lolos tanpa membunuh/menembak (Perayap mengelak, Penghantam lewat K-2); rute nyata TERHALANG |
| `marker` | 1 | 0 | 1 | fixture lengkap; peta V2 nyata TERHALANG |
| `buntu` | 4 | 0 | 0 | buntu -> jalan memutar/patroli tanpa menembus dinding dan tanpa teleport |
| `kaleng` | 6 | 0 | 0 | kaleng sungguhan, benturan pertama saja, tak membatalkan terjangan, tak mengalahkan K-2, suara latar tak menggerakkan AI |
| `b03_7` | 4 | 0 | 0 | B03-07 hanya bila lintasan kosong, satu Penyelam |
| `muat` | 6 | 0 | 0 | simpan/muat di tengah pertemuan C03: satu Penghantam, posisi aman, penjaga tak dibangun ulang |
| `c03b` | 6 | 0 | 0 | penjaga yang mundurnya terlihat: hak serang dicabut, tak menyerang, Penghantam tetap maju |
| `perf` | 3 | 0 | 0 | biaya skrip ancaman 0,4 ms/langkah (4 aktif, Sulit) |

Pengukuran biaya (`profil()`, 4 makhluk aktif, Sulit, 1.201 langkah fisika): pengelola rata-rata ±0,14 ms, makhluk ±0,25 ms per langkah (total ±0,4 ms dari anggaran 16,6 ms), puncak pengelola 1,6 ms, puncak satu makhluk ≤ 1 ms. Monitor mesin `TIME_PHYSICS_PROCESS` pada mesin yang sedang dibebani pekerja lain berfluktuasi 3–24 ms per bingkai (4 langkah), jadi hanya dicatat sebagai informasi, bukan syarat. Memori statis ±94 MB (seluruh proses uji), 1.897 objek.

Pemeriksaan penting yang gagal lalu diperbaiki selama pengembangan (bukti sebelum/sesudah di riwayat uji, tidak ada pemeriksaan yang dilemahkan): batas aktif terlampaui oleh kandidat jauh (gerbang kemunculan + pensiun ditinggalkan), pukulan kontak dihitung sebagai pengejar (kini terpisah), hak serang basi saat `set_state` dipaksa (kini dilepas otomatis), penjaga macet yang tak pernah menonaktifkan (kini hak dicabut + parkir), pemuatan yang ditolak sesi karena status `hadir` (kini dilewati saat membangun ulang).


## 8. Belum diuji / Terhalang

- **Terhalang**: rute nyata CP0→C04 di peta V2 (A03r, kedua rute B01, kaca B06, jalur tepi C03, hanggar saat ramai, lintasan Penyelam B03 sebenarnya, jarak aman ≥ 6 m terhadap relung nyata): peta V2 final belum menyediakan semua penanda `SP_*`/`ST_*`; semua bukti di atas adalah lantai sintetis.
- **Belum diuji**: inspeksi visual (marka lantai, serbuk, animasi merunduk, takarir di layar), bunyi sebenarnya (`Sfx` tidak aktif di mode `--script`; yang diuji adalah `sfx_log`), kontrol sentuh, perangkat Android fisik, profil bingkai pada GPU, uji pemain baru 60–80 menit, tembak sungguhan lewat `Player.shoot` V1/V2, jeda UI nyata (`get_tree().paused` diuji langsung).
- Keterbatasan: profil biaya diukur di headless pada mesin yang dipakai bersama proses lain.


## Pembaruan integrasi (INT-GAME)
Kontrak berubah sengaja saat semua bagian disatukan dan dimainkan pada peta kanonik; ringkasan, alasan, bukti dan hasil uji ulang ada di `docs/nv2/integrasi.md` (bagian "Penyelesaian butir lintas-pekerja") dan `docs/nv2/KONFLIK.md` ("Keputusan INT-GAME"). Cara menjalankan: `docs/nv2/CARA_MAIN.md`.
