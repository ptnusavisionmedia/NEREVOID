# Bukti peta Dek A + poros AB · NEREVOID V2.2 (pekerja MAP-A)

Sumber: M01 (koordinat, bukaan, posisi berdiri, uji), M05 (perakitan), M06 (inspeksi), denah `Nadir-A.svg` (teks), NV2 02/09/15/16/17/18, `interaksi_nv2.json`, `spawn_nv2.json`.
Penafsiran dan perubahan berkas bersama: `docs/nv2/KONFLIK.md` (bagian "Peta Dek A + AB").

## Identitas build dan perangkat
| Butir | Nilai |
|---|---|
| Generator | `tools/nadir_v2/` (V2), `deck_a.gd` (dek A), fungsi AB di `deck_poros.gd` |
| Build | pribadi `NV2_WORK=mapa` (keluaran ke subfolder `mapa`, sudah dihapus setelah uji). Scene kanonik belum dibangun oleh saya; jalankan `godot --headless --path . --script res://tools/nadir_v2/build_nadir.gd` tanpa `NV2_WORK` |
| Mesin | Godot 4.8-stable (konsol), Windows 11 Pro 10.0.22631, renderer Mobile proyek, Jolt |
| Layar tangkapan | 1280 × 720, non-headless, `ambient 0,55`, kabut menyala, FOV 75, tinggi mata 1,6 m |
| Kapsul uji | pemain aktual: r 0,5, tinggi 2,0, jalan 3 m/s, lari 5 m/s, sudut lantai maks 46°, snap 0,35 m |

## Perintah uji persis
```
NV2_WORK=mapa godot --headless --path . --script res://tools/nadir_v2/build_nadir.gd
NV2_WORK=mapa godot --headless --path . --script res://tools/nadir_v2/audit_a.gd -- sig=<berkas>
NV2_WORK=mapa godot --headless --path . --script res://tools/nadir_v2/route_a.gd
NV2_WORK=mapa godot --headless --path . --script res://tools/nadir_v2/bake_nav.gd
NV2_WORK=mapa godot --path . --resolution 1280x720 --script res://tools/nadir_v2/qa_shots.gd -- <views.json> docs/nv2/bukti/map_a
```
Log: `log_build_mapa.txt`, `log_audit_a.txt`, `log_route_a.txt`, `log_bake_nav.txt` (derau `user://` dibuang).

## Bukti otomatis (data, scene tersimpan lalu dimuat ulang)
| Uji | Hasil yang diharapkan | Hasil aktual | Status |
|---|---|---|---|
| Build ulang dua kali dari masukan sama (G08) | daftar node, transformasi, bentuk kolisi, penanda + meta, manifes identik | `sha256` tanda tangan 1858 baris sama pada kedua build; `mech_a.json` dan `titik_a.json` identik byte per byte | Lulus |
| `audit_a.gd` (G01–G08 dek A + AB) | semua pemeriksaan lulus | 26 pemeriksaan, 0 gagal (rincian di bawah) | Lulus |
| `route_a.gd` jalan fisik kapsul | 22 rute | 22 lulus, 0 gagal | Lulus |
| LampFix (build) | 0 lampu tanpa permukaan | `tanpa permukaan 0`; dek A 38 lampu, 0 chunk > 8 lampu (maks 8) | Lulus |
| `bake_nav.gd` (lima kondisi) | berhasil | berhasil, 1105 poligon per kondisi (seluruh stasiun, bukan hanya dek A). Keterhubungan A04–A05a pada navmesh **Belum diuji** | Lulus (bake), Belum diuji (rute AI) |

Rincian `audit_a.gd`: penanda wajib (17 `I_`, CP0/CP1/CP2, 7 `SP_`) ada dengan meta `stand/look/room/radius`, `patrol ≥ 2`, `escape`; ID unik; koordinat CP persis (CP0 (−27,0,12) timur, CP1 (1,0,5,5) timur, CP2 (27,8,−6,11) barat); 71 titik (CP, stand, SP, patrol, escape) punya lantai ±6 cm dan kapsul bebas; 28 titik berdiri → garis bidik dari mata 1,6 m mencapai sasaran tanpa penghalang; 13 bukaan terbuka ditembus 117 garis tanpa penghalang kolisi; bidang kedap A00/tembusan lama A01–A03r terblokir; 1036 sinar horizontal/vertikal dari 14 ruang semuanya terhenti (tanpa celah ke laut); 8068 titik sampel pada 16 transek dinding tanpa kolisi bertumpuk; 4 MECH (struktur, default, Sweep, tombol di luar sapuan, daun bebas pada semua pose); rampa AB bidang tunggal 33,69° (42 sampel ±4 cm), bordes Y 0/−3/−6 datar ±2 cm (termasuk X 27,5…28,1), ruang kepala ≥ 2,15 m, 16 muka pijakan antara + bordes = 17 kenaikan 0,1765 m (simpangan 0,9 mm) dibaca dari mesh gabungan; transformasi 1959 node terhingga tanpa skala nol/negatif; ±120 ribu segitiga gabungan tanpa indeks salah/titik tak hingga/segitiga identik; decal sebidang < 2 mm yang saling menutupi: 0 (dari 121 sebelum perbaikan); lampu per chunk ≤ 8.
Pengecualian tercatat: 1120 segitiga bersisi runtuh pada kutub `SphereMesh` (helm selam, gelembung) dibuat mesin, luas nol, tidak tergambar. Segaris dengan titik berbeda tetap dihitung gagal.

`route_a.gd` mencakup: CP0→CP2 lewat A03a (jalan dan lari) dan balik; CP0→A04 lewat leher + A03r dan balik; CP1→CP2 lewat A05a/A05b/AB dan balik (kedua lintasan tangga); ceruk A05 masuk-keluar; mulut A03s; tombol uji (−18,1; 20,1) dan titik investigasi (−26,6; 20,1); dengan sekat A03a TERTUTUP: A03a↔A03 terblokir sedangkan jalan A03r dua arah (kembali ke dok) tetap lulus; sekat kontrol tertutup memblokir kedua arah; pintu timur A04 terkunci memblokir kedua arah (terbuka: lulus); relung Perayap dan bilik pemukul K-2 tidak dapat dimasuki.

## Inspeksi visual (gambar diam, bukan gerak)
Pembanding gaya V1 (`v1_pembanding/`, kamera sama): `v1_a04_konsol_dari_pintu`, `v1_a01_menghadap_pos`, `v1_a05a_lorong_dari_CP1`, `v1_ab_atas_turun`, `v1_a02_dua_jalan`, `v1_a03_pilar_sumbu15`. Palet putih kebiruan, panel abu dingin, bingkai tebal, lampu kerja, tekstur triplanar dan kerapatan baut sama dengan V1; merah hanya di titik gagal (lampu sangkar K-2/dok).

Gambar yang saya tinjau langsung pada hasil akhir: `a03r_tombol_tes`, `a05_ceruk_tinjau`, `a04_panel_status`, `a03_pintu_kontrol`, `ab_bordes_tengah`, `a04_pintu_timur_terkunci`, `a03r_kisi_terbuka`, `ab_lintasan_timur`. Gambar yang ditinjau pada iterasi sebelumnya lalu dibuat ulang setelah perbaikan kecil (tanda, decal, kisi, partisi) dan **belum ditinjau ulang satu per satu**: `a01_visor_k0/k1/dekat`, `a01_klem_serong`, `a02_meja_p01`, `a03r_leher_selatan`, `a03_sekat_*`, `a03_pilar_sumbu15`, `a04_konsol_dari_pintu`, `a05a_*`, `a05b_belokan`, `ab_atas_turun`, `ab_bawah_CP2_barat`, `ab_papan_bengkel`. Sisanya (`a02_dua_jalan`, `a02_pipa_ketukan`, `a03_pilar_selatan`, `a03r_leher_balik/serong`, `a03s_mulut`, `a04_jendela_laut`, `a04_terminal_timur`, `a04_pintu_timur_terbuka`, `a05_ceruk_panah/jendela_timur`, `ab_dari_pintu_barat`, `ab_dari_bawah_rampa`) diambil tetapi belum saya tinjau.

Cacat yang ditemukan lewat gambar dan sudah diperbaiki di sumber: layar panel status dan terminal hitam (kaca layar terbenam dalam bingkai) · tanda pintu bertumpuk (tanda simpang/kontrol vs tanda pintu otomatis, tanda A04 timur) · tanda melayang di bukaan A05b dan di atas pintu A02 · panel terkelupas acak menutup jendela A05a (kini menghindari bukaan dan wilayah benda) · kisi relung tampil sebagai pelat solid (kini batang bergaris, kolisi tetap solid) · partisi hitam tak terbaca (kini panel + dudukan pipa) · kabel poros melintas di depan papan BENGKEL · tanda kedalaman A00 terpotong bingkai visor (dipindah ke daun pintu).

## Status per ruang
Keterangan kolom: **Geo** = audit data/kolisi, **Jalan** = `route_a.gd`, **Visual** = gambar diam, **Gerak** = kedipan/sentakan saat berjalan, berlari, mundur.

| Ruang | Geo | Jalan | Visual | Gerak | Status |
|---|---|---|---|---|---|
| A00 transfer (visor saja) | Lulus (kedap, visor, tanpa navigasi) | tidak dilalui (sesuai catatan) | Lulus (visor, tanda kedalaman, klem) | Belum diuji | Lulus pada cakupan; air/kedalaman bergerak Belum diuji |
| A01 dok | Lulus | Lulus (CP0, titik visor) | Lulus (klem miring menempel, cincin tidak menyentuh lantai) | Belum diuji | Lulus pada cakupan |
| A02 pos jaga | Lulus | Lulus | Lulus (meja, P01, pipa) | Belum diuji | Lulus pada cakupan |
| A03a pendekatan + sekat | Lulus | Lulus (terbuka/tertutup) | Lulus | Belum diuji | Lulus pada cakupan; animasi daun Belum diuji (pose awal/akhir saja) |
| A03r lorong + leher A03n | Lulus | Lulus dua arah, sekat tertutup | Lulus | Belum diuji | Lulus pada cakupan |
| A03 simpang + A03s | Lulus | Lulus | Lulus | Belum diuji | Lulus pada cakupan |
| A04 kontrol | Lulus | Lulus | Lulus | Belum diuji | Lulus pada cakupan |
| A05a + A05 + A05b | Lulus | Lulus | Lulus | Belum diuji | Lulus pada cakupan |
| AB poros | Lulus | Lulus (naik/turun, jalan dan lari) | Lulus | Belum diuji (kamera turun/kepala saat gerak) | Lulus pada cakupan |

## Belum diuji / Terhalang (tidak boleh dibaca sebagai lulus)
- **Kedipan/sentakan saat bergerak, lari, mundur, menoleh** (M06 §3): hanya gambar diam; tidak ada rekaman gerak. Belum diuji.
- **Animasi dan Sweep runtime** sekat, pintu timur, kisi: hanya pose dan volume tersedia; animasi (Tween), pembatalan, terhalang dan muat ulang adalah tugas gameplay. Belum diuji.
- **Navmesh/AI**: bake berhasil, keterhubungan dek A per kondisi dan per keadaan MECH, jarak aman SP, pandangan SP, ancaman fisik: Belum diuji (menunggu pekerja ancaman).
- **Kemunculan makhluk**: hanya posisi kapsul (r 0,4 t 1,8/1,9) yang diuji bebas; tidak ada uji pandang dari dua arah atau muat ulang. Belum diuji.
- **Profil Ringan/Seimbang/Tinggi, waktu bingkai, draw call, memori, Android fisik, sentuh simulasi, uji pemain**: Belum diuji. Hanya jumlah lampu per chunk (≤ 8) yang diukur.
- **Senter mati/lampu padam/kualitas Mobile** pada gambar: Belum diuji.
- **Lampu dek A**: tumpuan diperiksa oleh LampFix (0 tanpa permukaan; 54 dirapatkan pada build terakhir); pandangan serong tiap penyangga: Belum diuji.
- **Hasil ekspor (scene ekspor)**: Belum diuji.

## Masalah terbuka
1. Jangkauan lampu strip dek A dikecilkan 5,0 → 4,2 m dan lampu sangkar 4,6 → 2,8 m agar tidak ada chunk > 8 lampu; kecerahan relatif V1 belum dibandingkan dengan senter menyala.
2. Kolisi tangga hanya satu bidang; bagian bawah tangga (kolong rampa X 26…27,5 dan 28,1…29,6, Z 12…16,5) dapat dimasuki dari lantai bawah (tinggi bebas 2,7–6 m, tanpa isi). Belum ada dinding penutup kolong.
3. Decal sebidang kini dipisah 3 mm per lapis (maks 6 lapis) lewat `Kit.decal`; ini juga mengubah tata decal dek lain secara deterministik.
4. `PINTU_A04_TIMUR` default `terkunci`; navmesh dibake dengan pose `terbuka` (meta `bake`). Gameplay wajib menyediakan NavBlock/tautan per keadaan.
5. Dek C pada build terakhir masih melaporkan 10 chunk > 8 lampu (di luar cakupan saya).
