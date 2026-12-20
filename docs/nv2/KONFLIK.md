
## Dari pekerja UI (antarmuka V2)
| Butir | Sumber | Keputusan sementara |
|---|---|---|
| KONTRAK §5 tidak menyebut kunci penanda dunia pada `tujuan_berubah` | NV2 08 (penanda arah di peta/layar mengikuti bantuan) vs KONTRAK §5 | UI membaca `t["penanda"]: Vector3` atau `sesi.penanda_tujuan()`; tampil hanya pada petunjuk ≥ 2 |
| KONTRAK tidak menetapkan id/keadaan indikator K-2 dan tekanan | NV2 11 (indikator TERPIKAT dst.) | id `K2`, keadaan `menuju/terpikat[:detik]/pulih/siap/menunggu/aman`; `TEKANAN_C01` (`nol`/lainnya) |
| Nama aksi konfirmasi akhir | NV2 12 vs KONTRAK `minta_interaksi(titik, aksi)` | UI memanggil `minta_interaksi("C04_LUNCUR"\|"C04_DARURAT", "konfirmasi"\|"tinjau"\|"batal")`; CORE perlu menangani |
| `minta_bantuan() -> String` ambigu (teks atau nomor tingkat) | KONTRAK §5 | UI menerima keduanya; teks petunjuk diambil dari `tujuan.bantuan[tingkat-1]` |
| Mode kesulitan diubah di tengah permainan | NV2 11/12 hanya menyebut pilihan mode | UI menulis `sesi.mode`; efek hanya untuk bahaya berikutnya (CORE harus mengizinkan) |
| Layar kematian | NV2 12 (pemulihan otomatis) | UI membuka panel "Anda gugur" dengan Muat titik pulih bila sinyal `mati` datang; bila CORE memuat sendiri, panel tertutup lewat `tujuan_berubah` tidak otomatis—CORE sebaiknya memanggil `tutup_semua()` |

## Inti logika (pekerja CORE) · butir keputusan sementara
Semua butir mengikuti catatan; tidak ada catatan yang diubah. Hanya celah atau tumpang tindih yang diputuskan sementara di kode.

| # | Butir | Sumber | Keputusan sementara di `scripts/nv2/session.gd` |
|---|---|---|---|
| C1 | CP4: NV2 12 "B04, tiga jejak lengkap dan pintu aman" vs NV2 04 "semua data ada dan ambang B04 aman" | NV2 12, NV2 04, T13 | CP4 dicatat saat pemain berinteraksi di B04 (`B04_AMBANG`/kartu/jam/sebab/ekspor) dengan J06–J08 lengkap. Tidak turun bila kunjungan ulang. |
| C2 | Pilihan daya: NV2 16 T08 "dikunci di CP3" vs NV2 17 "jangan meminta pengaliran ulang" | NV2 12, 16, 17 | Setelah `alirkan`, panel hanya-baca (bantuan tetap). Bendera `daya_terkunci` ikut CP3 (masuk galeri B03). Sebelum alirkan, rancangan tersimpan walau roda tertinggal. |
| C3 | Pemulihan minimal 60% HP hanya disebut untuk Normal | NV2 12 | Diterapkan sama pada Cerita dan Sulit (asumsi). Nilai ada di `PULIH_MATI_MIN`. |
| C4 | Siklus pemukul C03 "8 detik pada Normal"; mode lain tidak disebut | NV2 06, 10 | 8 dtk TERPIKAT + 2 dtk PULIH untuk semua mode (konstanta `T_TERPIKAT`, `T_PULIH`). |
| C5 | Tujuan di kabin saat "kembali ke peti 2": NV2 08 "T31 menang" vs NV2 17 §5 "arahkan ke pintu keluar kabin terlebih dahulu, T30 saat dimuat" | NV2 08, 17 | Di dalam kabin tujuan tetap T30; setelah keluar (niat tersimpan) menjadi T31; masuk lagi atau kait bebas menghapus niat. Niat tidak pernah disimpan ke berkas. |
| C6 | `tujuan_nv2.json` T25 `ruang`=C02, `interaksi_nv2.json` T25 `lokasi` mulai "C01 · jendela sekat" | JSON | Tidak ada perubahan perilaku. Kode ruang tujuan dipakai untuk `kode_ruang`; patokan diambil dari teks lokasi interaksi. |
| C7 | Kontrak §5 `terima_kerusakan(jumlah, sumber)` tidak menyebut angka persen | KONTRAK, NV2 10 | `jumlah<=0` dan `sumber` = jenis makhluk memakai tabel 20/25/30/40% (Cerita separuh). Parameter ke-3 opsional `id_serang` mencegah korban terkena dua kali. |
| C8 | Kontrak §5 `minta_interaksi(titik_id, aksi)` tidak menyebut konteks | KONTRAK, NV2 17 | Parameter ke-3 opsional `ctx`: `pesan_id`, `sesi_id`, `jangkauan`, `penghalang`, `dunia`, `token`. Tanpa `ctx` perilaku sama dengan kontrak. |
| C9 | Titik di luar 34 titik semantik (surat, sekat, pemukul C03, transduser B03, ambang, perban, keluar kabin) | NV2 09, 15, 16 | Ditambahkan di `NV2Session.AKSI` (lihat `docs/nv2/core.md`). Pekerja peta perlu marker `I_<titik>` untuk titik tambahan yang punya benda fisik. |
| C10 | Tombol konfirmasi darurat "ketuk ganda tidak mengonfirmasi" | NV2 11, 12, 17 | Konfirmasi (E01 dan E02) wajib membawa `ctx.token` yang dikeluarkan saat dialog dibuka. Sentuhan lama atau pesan tanpa token ditolak. |

## Peta dek B + poros BC (pekerja MAP-B)
Tidak ada catatan yang diubah. Butir di bawah adalah selisih antara catatan dan ukuran model/kapsul nyata, atau celah catatan.

| # | Butir | Sumber | Keputusan sementara di `tools/nadir_v2/deck_b.gd` / `deck_poros.gd` |
|---|---|---|---|
| B1 | Tangki pecah "bagian depan di (−11, 9.5) menghadap selatan": tangki besar V1 `tank_l_broken` berjari-jari 2.0 (alas 2.25) tidak muat di antara dinding utara Z 6 dan Z 9.5 | M02 §3 | Tangki pecah dibangun ulang berjari-jari 1.5 (alas 1.75) berpusat (−11, 7.8); tepi alas selatan Z 9.55; pelat perekam J07 di Z 9.8. Kaki yang terguling bertumpu pada lantai (tepi) dan ganjal. |
| B2 | "Geser sumbu sedikit ke selatan bila perlu" garis Penyelam Z 14.2 | M02 §3 | Sumbu lintasan = Z 14.8 (−20…−7.6); tepi utara pulau Z 11.7..13.7 memberi sapuan badan penuh; ST_B03_LINTASAN_* dan SP_B03-01 memakai Z 14.8. Penahan benturan di X −6.5 (muka X −6.65, sebelum partisi X −5.8); garis demonstrasi dari X −21.0 sampai muka penahan = 14.3 m pada sumbu yang sama. |
| B3 | Celah partisi Z 12..16 dengan deflektor X −4.4 Z 13..15: sisa lorong ujung deflektor hanya 1.0 m (kapsul 1.0 m) | M02 §1, §3 | Pemain memutari deflektor dari timur lalu masuk celah partisi 4.0 m (bukan lewat sisa 1.0 m). Rute dibuktikan di `route_b.gd` (kisi dan karet berakhir di CP3, LAB_UTARA lewat X −4.4 Z 12.4). |
| B4 | Waypoint BC bordes tengah (−29.05, −8, 11.2): lantai bordes tengah mulai Z 10.9 (`Rm.flight_len(2.0)` = 2.70 + awal 8.2) | M02 §5 | Titik tersebut tetap berada di atas bordes; 11 kenaikan visual 0.18 m dipertahankan (rampa sama dengan V1 yang lulus). |
| B5 | "Terowongan ke C05" dari B06: C05 jauh di timur laut hanggar (X ≈ +20, Y −14) | M00, NV2 09 | Dimodelkan hanya ruang `B06T` (X −37..−33) sebagai tunggul buntu di balik lubang dinding barat B06; jalur makhluk lengkap menuju C05 tidak dimodelkan dan tidak terlihat pemain. Penanda `ST_B06_TEROWONGAN`. |
| B6 | Penanda titik tambahan `NV2Session.AKSI` (KONFLIK CORE C9) untuk B | core.md | Dibuat: `I_B01_LABEL`, `I_B01_SAKELAR`, `I_B03_PULAU`, `I_B03_SEKAT` (+`_ALT` tuas selatan), `I_B03_TRANSDUSER`, `I_B04_AMBANG`, `I_B05_AMBANG`, `I_B05_SURAT`, `I_B05_PERBAN`. |
| B7 | `SP_` slot sektor B01 bernomor -04 dan -06 beralaskan B02 ("balik kisi", "kisi luar rak") | spawn_nv2.json | `room` meta = B02, nama slot tetap `SP_B01-04`/`SP_B01-06`. BC dan B04 tanpa slot (aman). |
| B8 | Pintu: kontrak hanya `MECH_PINTU_*` dengan S_tertutup/S_terbuka | KONTRAK §4 | Daun ada di `S_tertutup`; `Sweep` (Area3D) mencakup bukaan. B05–BC juga `arch` di `deck_poros.gd` (diubah dari pintu bawaan V1 menjadi bingkai) karena daun-nya kini `MECH_PINTU_BC`. |
| B9 | AB (milik pekerja dek A): tiang pagar `Rm.rail` dan `Rm.hand_slope` di (27.5, 0, 12.2) berimpit (tutup silinder kuning bersebidang) terdeteksi audit G02 saat cakupan penuh `PorosTangga` | M06 G02 | Bukan bagian dek B; dicatat untuk pekerja A. Audit B dibatasi pada ruang B01–B06, B06T, BC. |
| B10 | `dress.gd::nv2_pipe` (pekerja C) memecah pipa plafon per 4.5 m; `batch.gd` kini mengabaikan lampu pada node tak terlihat (keadaan S_* tak aktif) | tool bersama | Tidak ada perubahan perilaku untuk B selain pengurangan kelompok >8 lampu. `audit_b.gd` memeriksa kasus terburuk (semua S_* menyala) terpisah. |
| B11 | `weather.gd::_stencil` kini membaca `R.st.stencil` bila ada | M05/M06 (stensil tak boleh tampil di ruang salah) | Tiap ruang B membawa kosakata stensil sendiri (`deck_b.gd::_stt`). Ruang lain tidak berubah. |
| B12 | `props.gd::nv2_shards` baru menggantikan `shards` untuk B03/B06 (serpihan V1 saling tumpang tindih sebidang 6-8 mm) | M05 §5 | `shards` V1 tetap ada untuk dek lain. |

## Permintaan WORLD (pekerja WORLD, lapisan dunia)
Permintaan perubahan pada berkas milik pekerja lain. WORLD tidak mengedit berkas itu; tiap butir punya jalan sementara di sisi dunia.

| # | Untuk | Permintaan | Jalan sementara di dunia |
|---|---|---|---|
| W1 | CORE | `daftar_mesin()`/`keadaan_mesin()` belum memuat `K2` dan `TEKANAN_C01` yang dibaca HUD (`keadaan_mesin("TEKANAN_C01")` kosong, indikator tekanan tak tampil). | `penghubung.gd` memancarkan `mesin_berubah("K2", "menuju|terpikat:8|pulih|siap|menunggu")` dari status ancaman. Indikator tekanan belum tersambung. |
| W2 | CORE | Tempat ekspor/impor status ancaman di simpanan sesi (`NV2Threat.ekspor_status()` menghasilkan Dictionary). | Berkas pendamping `slot<N>_ancaman.json` di folder simpanan (`NV2_SAVE_DIR` atau `user://nv2`), ditulis setelah tiap revisi sesi, dibaca bila `trip_id` dan `percobaan` cocok. Belum atomik bersama berkas sesi: sesi lama + ancaman baru mungkin terjadi bila proses mati di antara dua tulis. |
| W3 | CORE/THREAT | `NV2Threat` memanggil `session.set_mesin("PINTU_C05", "terbuka"/"tertutup")` tetapi `set_mesin` menolak id itu (sesi memakai `S["c05_dibuka"]`, keadaan `dibuka`/`tertutup`). | Dunia hanya menampilkan `PINTU_C05` dari status sesi; penutupan ulang oleh Penghantam tidak berpengaruh pada dunia. |
| W4 | CORE | `_h_sekat` (A03_SEKAT, A04_SEKAT) tidak memeriksa `ctx.penghalang` seperti `B03_SEKAT`. | `interaksi_dunia.gd` menolak "tutup" lebih dulu bila Sweep terisi (tanpa transaksi) dan `mech_runtime.gd` mengembalikan status lewat `set_mesin` bila terjadi balapan. |
| W5 | CORE | `A03_PILAR` aksi `a03a/a03r/ambang/hindari/tertabrak` tidak punya pemicu dunia yang jelas (catatan hanya menyebut pilihan jalur dan tabrakan). | Dunia mengirim `dekati` otomatis saat memasuki zona `I_A03_PILAR`; `tertabrak` belum dikirim (butuh kontak Perayap dari ancaman). |
| W6 | THREAT | Ancaman tidak memanggil `session.set_mengejar/minta_hak_serang/lepas_hak_serang`; aturan batas aktif/pengejar/hak serang ada di dua tempat. | Penghubung hanya menyalin `slot_berubah` ancaman -> `tandai_slot` sesi dan memanggil `tarik_penjaga_c03` kedua sisi saat `C03-03` hadir. |
| W7 | THREAT | `ancaman.umpan_b03()` tidak memberi tahu sesi bila ditolak ("Jalur aman"/rute) padahal sesi sudah menandai jatah B03 terpakai. | Penghubung memicu `umpan_b03()` dari takarir "Ketukan di sisi pintu lab"; hasil penolakan hanya dicatat di `log_hubung`. |
| W8 | MAP | `NavBlock_<keadaan>` berupa `NavigationObstacle3D` tidak memotong navmesh saat runtime (hanya saat bake). | `mech_runtime.gd susun_navigasi()` membuang poligon navmesh kondisi yang berpotongan dengan jejak penghalang aktif (poligon > 12 m² dilewati). Sebaiknya peta menyediakan `NavigationLink3D` pada tiap pintu (meta `aktif` = keadaan yang menyambung) dan bake dalam keadaan tertutup. |
| W9 | MAP | `SEGEL_C02` tanpa `Sweep` (runtime memakai `ambang_bebas`); `ST_K2_B03_TRANSDUSER`, `I_A03_SEKAT_JAUH`, `I_C04_AMBANG` tidak punya padanan (titik ke-2 tidak ada di `NV2Session.AKSI`); manifes `mech_a.json` belum di `data/nv2/`. | smoke_v2 mencatat TERHALANG. |
| W10 | UI | HUD membuka jeda sendiri saat fokus hilang; `penghubung.hilang_fokus()` hanya memanggil `sesi.hilang_fokus()` dan membersihkan masukan (tidak menggandakan jeda). | – |


## Peta Dek A + AB (pekerja MAP-A) · butir keputusan sementara dan perubahan berkas bersama
Tidak ada catatan yang diubah. Butir di bawah adalah penafsiran M01 dan perubahan kode yang menyentuh pekerja lain.

| # | Butir | Sumber | Keputusan sementara |
|---|---|---|---|
| A1 | **Link B01–AB dipindah dari Z 11,2 ke Z 11,0** (satu bukaan bersama dengan A05b–AB). Pekerja Dek B: dinding timur B01 kini terbuka pada Z 10,1…11,9 (Y −6, tinggi 2,6); jangan menaruh benda di jalur itu. | M01 §4 (Z 11), `deck_poros.gd` define | Dipakai Z 11,0. |
| A2 | Leher A03r→A02 "Z 16…18,6 sepanjang 2,6 m, satu leher kontinu" vs sistem dinding berpasangan 0,6 m | M01 §1–2 | Ruang `A03n` (X −21,6…−19,6, Z 16,6…18,0, lebar bersih 2,0) + dua bukaan 0,6 m = 2,6 m total. Tiap ujung punya satu bingkai bersama (jenis arch); tidak ada ambang di atas lantai leher. |
| A3 | A01–A00 "visor saja" vs pintu kedap V1 | M01 §2 | Pintu kedap V1 dihapus; satu visor 1,4 × 1,0 (Y 0,95…1,95) di Z 12. Dinding kedap tetap solid; cincin dok R 1,3 mengelilingi visor. |
| A4 | Konsol A04 "X −6,4…−0,4" tetapi fokus T03 di (−2,2; 6,7) dan berdiri (−2,2; 7,9) bukan pusat | M01 §1, §3 | Tapal kuda berpusat X −3,4 (rentang −6,4…−0,4) + panel status dok bertumpu di X −2,2 (muka Z 6,7) sebagai sasaran I_A04_KONTROL. |
| A5 | Tombol uji di (−18,1; 18,75) padahal dinding utara A03r di Z 18,6 | M01 §3 langkah 5 | Pelat menempel pada muka dinding (Z 18,6); titik tekan Z 18,63; berdiri (−18,1; 20,1) menghadap utara. |
| A6 | Bordes tengah AB "Z 16,5…18,4" dan 17 kenaikan sama tinggi pada 4,5 m | M01 §4 | Kolisi rampa berakhir tepat Z 16,5 pada Y −3. Pijakan ke-17 (setingkat bordes) mulai Z 16,235; bordes kolisi mulai Z 16,5. |
| A7 | "Kisi pandang atas" A01–A03r "bila perlu" | M01 §1 | Tidak dibangun; tembusan lama ditutup dinding solid + panel servis seragam. |
| A8 | Ceruk A05 "memperlihatkan lorong melalui kisi samping": sisi samping ceruk menghadap laut, bukan lorong | M01 §2 | Satu jendela timur (Z 9,7, 0,8 m) ke laut; jalur pandang ke lorong lewat mulut ceruk. |
| A9 | Relung `A03-02` "sisi kisi" | spawn_nv2.json, NV2 15 | Relung 1,16 × 1,25 m di balik panel kisi baru `MECH_KISI_A03R` (tertutup/terbuka); bilik pemukul K-2 dipisah partisi dan kisi tetap. MECH ini tambahan di luar ID baku (tercatat di `mech_a.json`). |
| A10 | `PINTU_A04_TIMUR` default `terkunci`: navmesh yang dibake dari scene akan memutus A04–A05a | KONTRAK §4, M01 §2 | Meta `bake="terbuka"` pada tiap MECH dek A; `bake_nav.gd` memaksa pose itu saat bake. Runtime tetap wajib NavBlock/tautan per keadaan. |

Perubahan pada berkas bersama generator (semua kecil, lihat tanda `nv2_`):
`rooms.gd` (`MARKERS_NV2`, `nv2_marker`, liner atas/bawah jendela dipindah ke dalam bukaan agar tidak sebidang dengan potongan dinding: 40 segitiga identik pada V1), `build_nadir.gd` (penanda `Marcadores/NV2`, panggilan `nv2_manifest`), `batch.gd` (simpul `MECH_*` tidak digabung), `kit.gd` (decal sebidang dinaikkan 3 mm per lapis), `dress.gd` (`nv2_pipe`: pipa plafon dipecah ≤ 4,5 m agar satu chunk tidak terkena > 8 lampu; `corridor_story` menghindari bukaan dan `R["nv2_keep"]`), `bake_nav.gd` (meta `bake`), `qa_shots.gd` (kunci `mech`).

## Ancaman (pekerja THREAT)
Tidak ada catatan yang diubah. Butir di bawah adalah celah/pertentangan antar-sumber dan keputusan sementara di `scripts/nv2/threat.gd` / `monster_v2.gd`.

| # | Butir | Sumber | Keputusan sementara |
|---|---|---|---|
| T1 | Nama penanda slot: KONTRAK §3 `SP_A03-01` vs NV2 15 "SP_B03_04" (tanda hubung menjadi garis bawah) | KONTRAK, NV2 15 | Keduanya diterima (nama dinormalisasi `-`→`_`). Peta boleh memakai salah satu. |
| T2 | "Aktif di sekitar pemain" tanpa radius | NV2 10, 15 | Statistik memakai radius 45 m (vertikal ≤ 6 m); gerbang kemunculan memakai 55 m; makhluk yang tertinggal > 55 m di luar pandangan ≥ 8 dtk dipensiunkan (status `selesai`, alasan `ditinggalkan`). Kandidat lebih jauh dari 55 m ditunda (`terlalu_jauh`). |
| T3 | Pukulan kontak langsung (tubuh bersentuhan) vs batas pengejar 1/2/3 | NV2 15 tabel | Pukulan kontak memakai hak serang tunggal, tidak dihitung sebagai pengejar; terjangan (Perayap/Penyelam/Penghantam) dihitung pengejar. |
| T4 | Jendela K-2 B01 "enam detik pertama setelah daya mengalir" (NV2 10/15) vs "menahan perhatian enam detik" (NV2 03) | NV2 03, 10, 15 | Enam detik dihitung sejak aktivasi (daya atau sakelar uji); Pendengar yang tiba terlambat ditahan sisa jendela, paling sedikit 2 dtk. Kandidat B01-05/B01-06 ditunda selama jendela. Sakelar uji memakai jendela yang sama. |
| T5 | TERPIKAT "8 detik pada Normal"; mode lain tidak disebut | NV2 06, 10 | 8 dtk TERPIKAT + 2 dtk PULIH untuk semua mode (sama dengan keputusan CORE C4). |
| T6 | Radius dengar hanya 1/5/12 m (karet jalan, kisi jalan, kisi lari) | NV2 10 | Tabel `RADIUS_LANGKAH` melengkapi pelat (3/8) dan lari karet (3) sebagai interpolasi yang dapat disetel; jongkok ×0,6; Perayap/Penyelam/Penghantam mendengar langkah ×0,6/×0,6/×0,5 (Pendengar ×1). |
| T7 | Ancang Perayap dan pukulan kontak (angka tidak diberikan) | NV2 10 | Perayap: bahu turun 0,6 dtk, lompatan 3,4 m, tersangkut 1,4 dtk bila meleset; pukulan kontak 0,45 (Pendengar 0,5, Penghantam 0,7) dtk. Cerita ×1,5. |
| T8 | Penarikan penjaga C03: "tunggu mati atau mundur ke kantong tertutup" tetapi jalur mundur bisa macet | NV2 17 §4, M04 | Penghantam menunggu penjaga mati/selesai. Bila mundur gagal 10 dtk: hak serang dicabut permanen, perlindungan alternatif; bila masih macet 20 dtk dan diam, penjaga dianggap dinonaktifkan secara fungsi (tak dapat menyerang) dan Penghantam dilanjutkan. Peringatan baut minimal 3 dtk sebelum tubuh maju. |
| T9 | `ST_K2_*` dan penanda ruang (`ST_RUANG_*`, `ST_TRIG_*`) tidak ada di KONTRAK §3 | KONTRAK §3 | Ditambahkan sebagai penanda opsional/dianjurkan (lihat `docs/nv2/threat.md` §4). Tanpa `ST_RUANG_*` sektor aman memakai meta `room` penanda terdekat. |
| T10 | KONTRAK §5 menulis `session.takarir/toast` sebagai sinyal, tugas menyebut metode | KONTRAK, tugas | Pengelola memanggil metode bila ada, jika tidak mengemisi sinyal sesi. |
| T11 | Sesi (CORE) menolak `set_mesin("PINTU_C05", ...)` dan menyimpan jatah B03/ siklus C03 sendiri (lihat W3, W7) | KONFLIK W3, W7 | Pengelola tetap pemilik waktu K-2 dan jatah B03 (`status_k2()`, `jatah_b03_terpakai`, `ekspor_status`); sesi sebaiknya hanya membaca hasil `umpan_*()`. Panggilan `set_mesin` bersifat duck-typed dan aman bila ditolak. |
| T12 | Pukulan Penghantam saat TERPIKAT/MENUJU terhadap pemain yang menghalangi | NV2 10 "tubuhnya tetap bisa melukai" | Pukulan kontak berancang 0,7 dtk (tanda `ancang_melee`), 40% HP maks, sekali per ID serangan; siklus K-2 tidak terganggu. |

## Peta Dek C (pekerja MAP-C) · butir dan keputusan sementara
Tidak ada catatan yang diubah. Semua keputusan di bawah ada di `tools/nadir_v2/deck_c*.gd`; bukti di `docs/nv2/bukti/map_c/`.

| # | Butir | Sumber | Keputusan sementara |
|---|---|---|---|
| M1 | Bukaan BC–C01 di `deck_poros.gd` memakai Z 7,1 (lebar 1,8) sedangkan M03 menyebut Z 6,3…8,1 (pusat 7,2) | M03 §1 vs deck_poros (milik pekerja dek B) | Sisi C01 (catwalk, pembaca gelang, pagar) tidak bergantung pada selisih 0,1 m; tidak diubah |
| M2 | M03: 23 kenaikan, 22 injakan total 6 m; `Rm.flight` membulatkan 22 kenaikan | M03 §1 | Memakai fungsi tangga sendiri `Nb.stair` (23 kenaikan, injakan 6/22 m, satu bidang miring 33,7°) hanya untuk Dek C |
| M3 | "Kecepatan jalan terendah" untuk waktu antar pelindung | M04 §3 vs `scripts/player.gd` (WALK 3,0; jongkok 1,5; koper ×0,9) | Dipakai 2,7 m/s (berjalan membawa koper); jongkok dianggap pilihan sadar. Hasil juga dilaporkan @3,0 |
| M4 | Kabin: "ruang kabin V2 ... transformasi lokal stabil" tetapi kapal V1 tidak bisa dimasuki | M04 §5 | Kabin lokal 3,0×2,4×2,1 m di (19,6 / −40 / 27,6), terpisah dari C04; ambang kering berbingkai di sisi utara lambung (`I_C04_AMBANG`); CP8 dan semua `I_C04_*` memakai posisi kabin; runtime memindahkan pemain pendek |
| M5 | Penghantam r 0,65 muat di setiap celah yang cukup bagi pemain (celah ceruk ≥1,8 m) | M04 §3, §4.4 | Penahan dan pelat menghentikan terjangan lurus; larangan masuk ceruk CP7, ceruk barat dan kantong servis diberikan sebagai penanda `ST_C03_LARANG_*` (kotak) untuk pembuat rute runtime, bukan geometri |
| M6 | Jalur dari kaki tangga TIMUR ke poros: sisi selatan motor tertutup pipa/plinto | M03 §2 | Jalur kering: timur → di bawah lengan catwalk selatan (Z ≈18,2) → barat → mendekati poros dari tenggara; diuji di `route_c.gd` |
| M7 | Air C01: M03 menyebut air di balik jendela C02, kontrak menamai mekanisme `AIR_C01` | M03, KONTRAK §4 | `MECH_AIR_C01` (0..3) berada di dalam C02 (room=C02); permukaan 0/1/2 = Y −10,95/−11,85/−12,75, 3 = kering; garis putih relief 3 mm tetap |
| M8 | Sekat C02 butuh tempat menarik daun, dinding V1 solid 0,3+0,3 | M03 §3 | Daun masuk ke massa dinding C01 (barat) dan C03 (timur) saat terbuka; tertutup 4 cm di belakang muka dinding |
| M9 | Jumlah lampu per mesh | M05 §6 (ambang 8) vs batas renderer Mobile 8 omni + 8 spot | Audit memakai batas per jenis (lulus, maks 8); ambang gabungan konservatif masih terlampaui (lihat README bukti) |
| M10 | Bingkai pintu/jendela/trim bersama menghasilkan lapisan sebidang searah (G02 gagal pada V1 dan V2) | M06 G02, `rooms.gd` bersama | Tidak diubah (kode bersama); dicatat sebagai warisan dengan angka perbandingan |
| M11 | Jendela BC–C01 (`deck_poros.gd`, Y −7,1…−5,7) memotong 0,3 m ke dalam ruang C01 di bawah plafon −6,8 | deck_poros (milik dek B) | Tidak diubah; dicatat untuk pekerja dek B |
| M12 | Navmesh: `bake_nav.gd` memakai satu agen (r 0,4); Penghantam r 0,65 | NV2 17 §4 ("jangan mengandalkan satu jaring") | Tidak diubah (file bersama); `NavBlock_*` disediakan pada MECH; navmesh khusus Penghantam Terhalang |


## Permintaan INT-GAME (dari INT-GAME untuk INT-PETA)
Tidak ada catatan yang diubah. Dibuat saat memainkan peta kanonik `scenes/levels/nadir_v2/stasiun_nadir.tscn` dengan pemain nyata (`tools/nv2/playtest_v2.gd`). Tiap butir punya jalan sementara di sisi game (kolom kanan) sehingga main tidak terhalang; peta sebaiknya memenuhi butir agar jalan sementara dapat dibuang.

| # | Untuk | Permintaan | Jalan sementara di game |
|---|---|---|---|
| P1 | peta C/poros | Navmesh kondisi 4 (dan 3) terputus di bukaan `MECH_SEGEL_C02` (celah x −4,1 … −2,8 pada z 11): navmesh dibake dengan segel tertutup walau runtime membuangnya hanya lewat NavBlock. Mohon bake dengan meta `bake="terbuka"` pada SEGEL_C02, PALKA_C04 dan PINTU_C05 (seperti dek A, KONFLIK A10) atau sediakan `NavigationLink3D` bermeta `aktif`. | Pemain otomatis berjalan lurus melewati celah (sapuan kapsul bebas); makhluk tidak melewati C02/C04 menurut desain, jadi tidak mempengaruhi AI. |
| P2 | peta B/C | Penanda `I_BC_BORDES` (stand/look/room/radius), `I_C03_AMBANG` (ambang barat C03; aksi bawaan `ceruk_barat`), `I_C03_PEMUKUL` (dua tombol umpan, saat ini `ST_K2_C03_TOMBOL_UTARA/SELATAN` berimpit di (16,4; −14; 11)) dan `I_C04_KELUAR` (pintu balik kabin). Keempat titik ada di `NV2Session.AKSI` dan dipakai catatan NV2 16 tetapi tidak punya `I_<titik>`. | `interaksi_dunia.gd` membuat zona turunan dari `CP5`, `ST_C03_CERUK_BARAT`, `ST_K2_C03_TOMBOL_UTARA`, `ST_C04_KABIN_MASUK` (hanya pada peta lengkap). |
| P3 | peta A | `ST_K2_B03_TRANSDUSER` bernama `ST_B03_TRANSDUSER` di peta. | `threat.gd` menerima alias; tidak perlu diubah di peta. |
| P4 | peta C | `MECH_SEGEL_C02` memakai `Sweep_barat`/`Sweep_timur` (bukan `Sweep`). | `mech_runtime.gd` menerima banyak volume `Sweep_*` (semuanya harus kosong). |
| P5 | peta C | Kabin: tidak ada penanda `I_C04_KELUAR` dan titik kembali ke ambang; `ST_C04_AMBANG_MASUK` dipakai sebagai tujuan kembali. | `penghubung.gd pindah_ke()` memindahkan pemain: ambang→kabin (`CP8`) dan kabin→`ST_C04_PALKA_DALAM` (`ST_C04_AMBANG_MASUK` berimpit dengan landasan miring sehingga kapsul terdorong ke sisi lambung). |
| P6 | peta C | `ST_K2_C03_TOMBOL_UTARA` dan `…_SELATAN` di posisi yang sama: menu "utara/selatan" dipilih pemain, tetapi catatan NV2 06 menyebut tombol di dua ceruk ujung. | Satu zona dengan menu dua aksi. |

## Keputusan INT-GAME untuk butir lintas-pekerja (hasil integrasi)
| Butir | Keputusan dan kode |
|---|---|
| K-2/B03 satu pemilik | Pengelola ancaman memegang waktu siklus C03 dan jatah B03. `NV2Session.pemilik_ancaman` diisi penghubung: `_h_transduser` memanggil `umpan_b03()` dan mencatat jatah hanya bila hasilnya `ok` (balasan `jalur_aman`/`rute` tidak memakai jatah); siklus TERPIKAT/PULIH sesi adalah cermin `status_k2()`; umpan lab yang menunggu lintasan bebas dicatat lewat `jatah_b03_dipakai()` saat pengelola menjalankannya. Tanpa pemilik (uji logika murni) perilaku lama tetap. Duplikasi dihapus: pemicu `umpan_b03` dari teks takarir di penghubung dibuang. |
| Batas aktif/pengejar/hak serang | Satu sumber = sesi. `NV2Threat._batas_aktif()` membaca `session.batas_aktif()`; `minta_kejar` memanggil `session.set_mengejar` (setelah menyegarkan hitungan makhluk lain); `minta_hak/lepas_hak` memanggil `session.minta_hak_serang/lepas_hak_serang`. |
| `PINTU_C05` | Sesi menerima `set_mesin("PINTU_C05", tertutup\|melengkung\|terbuka)` (`S.c05_fisik`); `daftar_mesin()` memuat keadaan itu. |
| `TEKANAN_C01`, `K2` | Ditambahkan ke `daftar_mesin()` (`TEKANAN_C01`: ""/tertahan/nol/lepas; `K2`: menuju/terpikat/pulih/siap/menunggu). Detik K-2 dikirim penghubung lewat `mesin_berubah("K2","terpikat:8")`. |
| `A03_PILAR` `tertabrak` | `NV2Threat.terapkan_kerusakan` mengirim `minta_interaksi("A03_PILAR","tertabrak")` untuk Perayap pembuka bila simpang belum dilewati. |
| Status ancaman atomik | Blok `ancaman` ada di dalam payload simpanan sesi (`_ke_dict`), tervalidasi, dan dipulihkan lewat `ancaman_tersimpan` oleh penghubung. Berkas pendamping dihapus. `test_dunia.gd` diperbarui (kontrak berubah sengaja). |
| `penanda_tujuan()` | `NV2Session.penanda_tujuan()` memakai `penyedia_penanda` yang dipasang penghubung (jalur navmesh sekitar 8 m di depan, bukan garis lurus). |
| Konfirmasi akhir | HUD mendengar `dialog_berubah(jenis, token)`, membuka panel keputusan, menyimpan token dan mengirim `minta_interaksi(titik, "konfirmasi"\|"luncurkan_tanpa_pengikat", {token})`; ditolak → panel dibuka kembali, bukan akhir palsu. Tombol Batal mengirim `batal`. |
| Nama aksi menu | `interaksi_dunia.gd LABEL_AKSI` memakai teks desain NV2 16 per aksi. |
| `I_A03_SEKAT_JAUH`, `I_C04_AMBANG` | `NV2Session.AKSI`: `A03_SEKAT_JAUH` (sama dengan sekat A03A), `C04_AMBANG` (masuk kabin). |
| `focus.prompt/look_by/alive` | `player_v2.gd` sudah menyediakan `interact_prompt`, `look_by`, `alive` (HUD membaca `interact_prompt`); tidak ada perubahan. |


## Integrasi peta gabungan (pekerja INT-PETA) · butir keputusan dan permintaan
Tidak ada catatan yang diubah. Bukti dan angka: `docs/nv2/peta_int.md`, `docs/nv2/bukti/map_int/`.

| # | Butir | Sumber | Keputusan di `tools/nadir_v2/**` |
|---|---|---|---|
| I1 | Link B01–AB (A1) dan A05b–AB: satu pemilik bukaan | A1, M01 §4 | Bukaan B01–AB dan A05b–AB didefinisikan HANYA di `deck_poros.gd::define` (Z 11,0; lebar 1,8). Dek B tidak membuat bukaan lain di dinding timur B01; `route_all.gd` menguji kapsul pada Z 10,2 dan 11,8 dua arah dan menolak Z 9,4. |
| I2 | M11: jendela BC–C01 memotong 0,3 m ke dalam C01 di bawah plafon −6,8 | KONFLIK M11, M02 §5 | Sill jendela diturunkan dari Y −7,1 menjadi −8,25 (tinggi tetap 1,4): puncak −6,85, 5 cm di bawah plafon C01. Catatan M02 tetap (jendela BC–C01 setinggi 1,4 m); hanya posisi Y yang bergeser 1,15 m agar bukaan tidak memotong plafon. Pandangan dari bordes tengah BC (Y −8) ke C01 tetap lewat jendela. |
| I3 | G02 (2342 pasangan sebidang searah, baseline V1 2578) | M06 G02, M10 | Diperbaiki di sumber, metode audit tidak diubah (`audit_int.gd` memakai metode `audit_c.gd`, seluruh stasiun): (a) bingkai pintu/jendela: batente tidak tumpang tindih dengan verga/moldura, lis dinding berhenti di bingkai dan di sudut, lis dan rusuk tertanam dengan kedalaman berbeda; (b) pipa plafon bersambung butt (tanpa tumpang tindih 3 cm); (c) tangga: injakan tanpa tumpang tindih dan longarina menonjol 3 mm; (d) `Batch.optimize` kini membuang muka tersembunyi (menempel pada permukaan benda padat dan menghadap ke dalamnya) dan memisahkan muka kotak sebidang searah dengan mengangkat muka kotak yang lebih kecil 3,5 mm (sama dengan keluarga `Kit.decal`); (e) dekal 5 mm per lapis. Hasil: lihat `peta_int.md`. |
| I4 | Lampu > 8 per chunk pada C04 (2 chunk) | M05 §6, M9 | Jangkauan lampu strip C04 5,0 → 4,2 m (sama dengan dek A). LampFix: 0 lampu tanpa permukaan; chunk > 8 lampu: 0. |
| I5 | Navigasi: `NavBlock_*` (NavigationObstacle3D) tidak memutus navmesh saat runtime | W8, M12 | `bake_nav.gd` memakai pose PEMBLOKIR (meta `bake` pada MECH: pintu/sekat/segel tertutup, rel maju) dan `nv2_int.gd` menambah `NavigationLink3D` anak `MECH_<ID>`: `NavLink_<n>` (layer 1, agen biasa) dan `NavLink_<n>_berat` (layer 2, Penghantam), meta `aktif` (PackedStringArray keadaan yang MENYAMBUNG). Tautan hanya enabled pada keadaan itu (sudah ditulis `enabled` awal sesuai keadaan bawaan). Pose bake = keadaan pemblokir (SEKAT_A03A/SEKAT_KONTROL dibake tertutup walau bawaan terbuka; REL_C03 dibake `maju`), jadi navmesh sengaja memutus semua pintu. SEKAT_LAB dan KISI_A03R tanpa tautan. |
| I6 | Penghantam (r 0,65) butuh jaring sendiri | M12, NV2 17 §4 | `data/nav_v2/nadir_v2_nav_<k>_berat.res` (agen r 0,95 / t 2,4, sel 0,1 m, galat tepi 0,15). |
| I7 | Poligon navmesh > 12 m² dilewati pemotong runtime | W8 | Tidak lagi diperlukan untuk pintu (diputus lewat bake tertutup + tautan). `NavBlock_*` tetap ada tetapi hasil bake sudah memutus; pemotongan runtime tidak merusak tautan. |

### Permintaan INT-PETA untuk INT-GAME (berkas `scripts/nv2/**`, `scenes/nv2/**`, `tools/nv2/**`)
| # | Untuk | Permintaan | Catatan |
|---|---|---|---|
| P1 | `mech_runtime.gd` | Tautan `NavLink_*` sudah ada sebagai anak `MECH_<ID>` dengan meta `aktif` (PackedStringArray). `_navigasi_mech` sudah membacanya; pastikan `enabled` diterapkan juga saat `tampil()` pertama dan setelah muat ulang. Tautan baru terhubung setelah ≥ 2 iterasi peta (sampai ~6 bingkai fisika); jalur AI tepat setelah pintu dibuka dapat tertunda ±0,1 dtk. | `tools/nadir_v2/uji_nav_pintu.gd` meniru aturan ini dan lulus. |
| P2 | `NavigationRegion3D` kondisi | Pasang `nadir_v2_nav_<k>.res` pada region layer 1 dan atur peta: `map_set_cell_size(0.2)`, `map_set_cell_height(0.15)` (sama dengan sel bake; ketidakcocokan menimbulkan galat penggabungan tepi). | Jaring biasa saja pada peta bawaan. |
| P3 | Penghantam | Jaring berat TIDAK boleh berbagi peta dengan jaring biasa: `NavigationLink3D` terikat ke poligon terdekat tanpa melihat layer, sehingga tautan layer 2 jatuh ke poligon jaring biasa dan tak terpakai agen berat (terukur). Pakai peta kedua: `tools/nadir_v2/nav_berat.gd` (`NavBerat.buat(station, kondisi)`, `sinkron(info)` setiap keadaan MECH berubah, `jalur(info, dari, ke)`), atau salin logikanya. Penghantam mencari jalur dengan `NavBerat.jalur`. | Dibuktikan `uji_nav_pintu.gd` (agen berat) dan `uji_nav_jarak.gd` (jarak ≥ 0,8 m). |
| P4 | `penghubung.gd`/`threat.gd` | Penanda baru: `ST_RUANG_<kode>` (26 ruang, meta min/max), `ST_TRIG_*` (9), `ST_CERUK_*`/`ST_LINDUNG_*`, `ST_PINTU_LAB`, `ST_K2_B03_TRANSDUSER`, grup `sekat` pada pintu/sekat/segel/rel/palka (meta `pintu`), meta lantai `permukaan` (karet/kisi/pelat), meta `kaca`, kamera `KameraMuat_C02` (grup `nv2_kamera_muat`), `MECH_SEGEL_C02/Sweep` (gabungan dua daun). | `audit_penanda.gd` memeriksa semuanya. |
| P5 | `NV2Session.daftar_mesin()` | `RODA_C01` dan `POMPA_C01` tidak punya simpul `MECH_RODA_C01`/`MECH_POMPA_C01`; peta menyediakan `MECH_RODA_POROS` dan `MECH_INDIKATOR_C01`/`PELEPAS_*` (pemetaan di `world.md`). `audit_penanda.gd` memakai pemetaan itu. | Tidak ada perubahan peta. |
| P6 | Penghantam | `PINTU_C05` keadaan `melengkung` dan `terbuka` menyambung tautan berat dan biasa; `tertutup` memutus. Penghantam tidak ke C04 (tautan berat PALKA_C04 tidak dibuat). | Sesuai sektor C03/C05 di `threat.gd`. |
