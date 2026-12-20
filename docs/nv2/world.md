# NV2 lapisan DUNIA (pekerja WORLD)

Menyambung peta V2, sesi (logika), antarmuka dan ancaman menjadi permainan yang bisa dijalankan. V1 tidak disentuh.

## Menjalankan
```
godot --path .                                           # V1 (scenes/main.tscn, tidak berubah)
godot --path . res://scenes/nv2/main_v2.tscn             # V2: menu (Permainan baru Cerita/Normal/Sulit, Lanjutkan, Pratinjau peta bebas)
```
Argumen uji (env atau setelah `--`): `NV2_AUTOSTART=1`/`--autostart`, `NV2_MODE=0|1|2|cerita|normal|sulit`/`--mode=1`, `NV2_CONTINUE=1`/`--continue`, `NV2_PRATINJAU=1`/`--pratinjau`, `NV2_SAVE_DIR=<jalur absolut>`, `NV2_PETA=res://...tscn` (peta lain, mis. build pribadi), `NV2_TANPA_TANGKAP=1` (kursor tidak ditangkap).
Uji:
```
NV2_SAVE_DIR=<folder> godot --headless --path . --script res://tools/nv2/test_dunia.gd     # dunia dummy
NV2_SAVE_DIR=<folder> godot --headless --path . --script res://tools/nv2/smoke_v2.gd       # peta sungguhan (NV2_PETA opsional)
NV2_SAVE_DIR=<folder> godot --path . --resolution 1280x720 --script res://tools/nv2/shots_v2.gd   # tangkapan layar (bukan headless)
```
Pembantu: `tools/nv2/_jalankan_dunia.sh <log>` dan `_jalankan_smoke.sh <log> [peta]` (folder simpan sementara otomatis).

## Berkas
| Berkas | Isi |
|---|---|
| `scenes/nv2/main_v2.tscn`, `scripts/nv2/main_v2.gd` | Scene masuk: menu, peta, pemain di titik CP sesi, `NV2Session`, `NV2Hud.pasang`, `NV2Threat.siapkan`, runtime, interaksi, penghubung, pratinjau bebas. |
| `scripts/nv2/player_v2.gd` | Turunan `Player` V1 (kapsul sama): gerak 3/5/1,5 m/s, jongkok, lari bertenaga, senter, pistol dan perban lewat sesi, kaleng G dengan cincin titik jatuh (`NV2Threat.lempar_kaleng/perkiraan_jatuh`), `alive`, `look_by`, `interact_prompt`, `gugur()/bangkit()`. Tidak memakai `Game.health/mag/level`. |
| `scripts/nv2/world/mech_runtime.gd` | Semua `MECH_<ID>`: satu `S_*` tampak + kolisi lainnya mati, Tween antar-pose, `Sweep`, laporan fisik (`set_mesin`, `rel_tiba`, `rel_gagal`, `ambang_bebas`, `rel_terhalang`), jam pompa/air/C02, uap, kondisi + navmesh, muat ulang. |
| `scripts/nv2/world/interaksi_dunia.gd` | Zona fokus `I_<titik>`, prompt, tahan/tekan, menu aksi, ctx ke `minta_interaksi`, umpan lewat `toast`. |
| `scripts/nv2/world/penghubung.gd` | Sesi <-> ancaman <-> dunia: K-2, slot, kematian/pulih, hilang fokus, jeda, penempatan CP, berkas pendamping ancaman. |
| `scripts/nv2/world/kamera_bebas.gd` | Kamera pratinjau peta. |
| `tools/nv2/dunia_dummy.gd`, `ancaman_tiruan.gd`, `test_dunia.gd`, `smoke_v2.gd`, `shots_v2.gd` | Alat uji. |

## Pemetaan
**Peta -> runtime**: `Marcadores/NV2/I_<titik>` (meta `stand/look/room/radius`; `_ALT` = akses kedua, titik sama); `CP*` (posisi kaki + yaw marker); `MECH_<ID>` (`S_<keadaan>`, `Sweep`, `NavLink`/`NavBlock_<keadaan>`, meta `states/default/room`); `Volume` pada `MECH_UAP_C01`.
**Keadaan sesi -> keadaan peta** (`MechRuntime.keadaan_sesi`): 18 id dari `daftar_mesin()` langsung (alias `terkunci<->tertutup`, `dibuka->terbuka`), ditambah turunan dari barang/jurnal/bendera: `DUDUKAN_*` (barang di rak = terisi), `SOKET_B02`, `DUDUKAN_AKTUATOR_C03`, `RODA_POROS`, `SAKELAR_K2` (J04), `PANEL_B02`, `PEREKAM_*` (J06/J07/J08), `LAMPU_KERJA_B03`, `PEMBACA_KARTU`, `JAM_B04`, `BRANKAS`/`KUNCI_KOPER` (ekspor), `PELEPAS_*`, `INDIKATOR_C01`. Keadaan tanpa padanan masuk `runtime.peringatan`.
**Aturan fisik**: sekat A03A/KONTROL/LAB tidak menutup/berputar bila `Sweep` terisi (ditolak sebelum transaksi; bila terlanjur, `set_mesin` mengembalikan keadaan lama dan HUD menampilkan "Ambang terhalang"). Rel: sesi menerima tarik rel, palang bergerak 2,6 dtk (< `T_REL`=3,0), `rel_tiba()` hanya setelah tiba dan sapuan kosong, bila terisi `rel_gagal()` dan palang kembali. Air: dunia memegang jam (`otomatis_mesin=false`), `set_mesin("AIR_C01")` setelah air benar-benar turun, sensor garis putih lewat `minta_interaksi("C01_GARIS","sensor",{dunia:true})`, C02 dibuka lewat sensor ketika air 0 dan ambang kosong. Uap: volume `on` hanya saat `UAP_C01=on`; terkena > 0,6 dtk -> `C01_LEPAS/uap_kena` dan kembali ke bibir aman terakhir.
**Interaksi**: titik otomatis (ambang/turun/amati): `A03_PILAR, A05A_AMBANG, AB_BAWAH, B03_GALERI, B04_AMBANG, B05_AMBANG, BC_BORDES, C01_CATWALK, C01_GARIS, C03_AMBANG` dikirim sekali saat memasuki zona; titik dengan > 1 aksi membuka menu angka 1-9 (aksi dari `NV2Session.AKSI`, label dari nama aksi); tahan: `C03_REL, C03_KAIT, B03_SEKAT`. Satu permintaan per aksi: dua masukan di satu frame fisika digabung, jeda 0,3 dtk, tombol tahan tidak mengulang, `pesan_id` unik, `sesi_id` dari awal masukan.

## Daftar pemeriksaan dan hasil
`docs/nv2/bukti/world/test_dunia.log`: **LULUS=125 GAGAL=0** (dunia dummy, Godot 4.8 headless, ~21 dtk).

| Pemeriksaan | Hasil |
|---|---|
| Boot: simpul, 10 zona I_ (+ALT), I_ tak dikenal dilaporkan, MECH terbaca, tepat satu S_*, kolisi per keadaan, pemain di CP0 | Lulus |
| Pemain: jalan 3 / lari 5 m/s, tenaga, jongkok, kapsul V1, `look_by`, senter, peluru dan perban via sesi | Lulus |
| Keadaan sesi -> visual + kolisi + navigasi serempak (pintu terkunci memutus/terbuka menyambung NavLink) | Lulus |
| Sekat via menu (fokus, prompt, menu, transaksi, kolisi, jalur AI putus, tubuh tak tembus) | Lulus |
| Ambang terhalang tubuh (ditolak lokal, tanpa transaksi; balapan dikembalikan lewat set_mesin; laporan fisik) | Lulus |
| `ambang_bebas` mengikuti Sweep C02 | Lulus |
| Rel: terhalang awal ditolak; lancar -> `rel_tiba` setelah fisik, palka terbuka; terhalang di tengah -> `rel_gagal`, tetap awal | Lulus |
| Sekat lab A/B, terhalang benda lepas | Lulus |
| Air/pompa/uap: air turun dilaporkan setelah fisik, garis putih, bahaya uap + bibir aman, tuas melepas, uap nol, C02 terbuka, kondisi 4 | Lulus |
| Masukan: dua serentak, klik ulang idempoten, tahan tidak mengulang, tekan baru, sesi lama ditolak | Lulus |
| Muat: dunia dibangun ulang dari sesi, barang tidak kembali ke lokasi awal dan tidak ganda, CP, kondisi/navigasi, jalur putus | Lulus |
| Mati -> gugur -> `pulih_setelah_mati` (HP >= 60%, peluru/perban tak naik, sekali), titik pulih bebas dari geometri | Lulus |
| Penghubung: umpan C03, kedatangan K-2, gagal rute tidak macet, slot, penjaga C03, berkas pendamping ancaman | Lulus (ancaman tiruan + ancaman nyata tanpa sasaran) |
| Hilang fokus, jeda membekukan sesi dan masukan | Lulus |

Peta sungguhan (`tools/nv2/smoke_v2.gd`):
- Peta kanonik `scenes/levels/nadir_v2/stasiun_nadir.tscn` (saat ini masih peta berisi marker lama V1 hasil salinan, belum ada `Marcadores/NV2`/`MECH_*`): **Belum diuji (menunggu peta)** (`smoke_v2.log`, kode keluar 3).
- Uji percobaan pada build pribadi `scenes/levels/nadir_v2/mapc/stasiun_nadir.tscn` (bukan keluaran final, bisa berubah): `smoke_v2_mapc_privat.log` LULUS=11 GAGAL=0 TERHALANG=2 (41 MECH terbaca dan bergerak, 64 zona I_ + 34 titik semantik semuanya ada dan terjangkau dari `stand` dengan kapsul, 10 CP dapat ditempati, 26 SP_ ada, 5 navmesh). Terhalang: `mech_a.json` belum di `data/nv2/`, `SEGEL_C02` tanpa `Sweep`. Tangkapan layar: `v2_cp0.png`, `v2_b01_modul.png`, `v2_b02_panel.png`, `v2_c03_rel.png` (HUD, prompt "[E] Ambil modul daya."). Ini bukan bukti untuk peta final.
- Penghalang navigasi `NavBlock_*` pada build pribadi (mengamati jalur): PINTU_B04 dan PINTU_BC tertutup memutus jalur, PINTU_LAB/PINTU_GUDANG tidak terbukti (navmesh kondisi 0 tidak memuat sisi itu). **Belum diuji** sistematis pada kondisi 4.

## Belum diuji / Terhalang / keterbatasan
- Belum diuji: peta kanonik final (smoke); permainan penuh 60-80 menit; sentuh di perangkat fisik; performa/memori; jendela nyata selain tangkapan layar; AI makhluk bergerak melewati pintu per kondisi; muat ulang CP satu per satu dengan status penuh (hanya penempatan; status per CP diuji pekerja CORE).
- Terhalang: `user://` tidak bisa dibuat di mesin ini (semua uji pakai `NV2_SAVE_DIR`).
- Keterbatasan: menu pilihan aksi memakai nama aksi dari `NV2Session.AKSI` (belum teks desain per aksi); `tertabrak` A03 dan indikator `TEKANAN_C01` belum tersambung (KONFLIK W1, W5); status ancaman disimpan di berkas pendamping (W2); pemotongan navmesh per poligon (W8); aksi umpan K-2 dari `B01_SAKELAR`/`A03_UJI` hanya bila transaksi diterapkan pertama kali; tombol tembak mouse kiri atau aksi `tembak`; tidak ada isi ulang peluru (sesi menyimpan satu jumlah).
- Permintaan perubahan untuk pekerja lain: lihat `docs/nv2/KONFLIK.md` bagian "Permintaan WORLD" (W1-W10).


## Pembaruan integrasi (INT-GAME)
Kontrak berubah sengaja saat semua bagian disatukan dan dimainkan pada peta kanonik; ringkasan, alasan, bukti dan hasil uji ulang ada di `docs/nv2/integrasi.md` (bagian "Penyelesaian butir lintas-pekerja") dan `docs/nv2/KONFLIK.md` ("Keputusan INT-GAME"). Cara menjalankan: `docs/nv2/CARA_MAIN.md`.
