# Optimasi Stasiun Nadir

Semua optimasi dijalankan otomatis oleh generator (`tools/nadir/build_nadir.gd`), jadi aman diulang.

| Teknik | Di mana | Efek |
|---|---|---|
| Ratakan instance prop | `tools/nadir/batch.gd` | scene tidak lagi memuat ratusan sub-scene saat load |
| Gabung mesh statis per material per chunk | `batch.gd` | draw call: 5.179 -> 478 pada titik terburuk |
| Ubin kotak besar (maks 3,2 m) | `batch.gd` | culling per chunk bekerja; lampu per mesh <= 8 |
| Chunk sadar-lampu (batas Mobile: 8 Omni + 8 Spot per mesh) | `batch.gd` | pencahayaan konsisten di mobile |
| Decal berbagi material lalu digabung | `kit.gd` | ratusan quad transparan -> puluhan mesh |
| Occlusion culling (OccluderInstance3D per ruangan) | `rooms.gd` + project.godot | ruangan di balik dinding tidak digambar |
| Jarak pudar lampu dan label | `kit.gd` | lampu jauh dimatikan, teks jauh disembunyikan |
| Tekstur VRAM terkompresi: S3TC/BPTC (desktop) + ETC2/ASTC (mobile) | import + project.godot | memori GPU kecil, mipmap + anisotropik |
| Atlas bayangan 2048, hanya 5 lampu bayangan | project.godot | bayangan murah |
| Profil kualitas (AUTO/TINGGI/SEIMBANG/RINGAN) | `scripts/nadir/nadir_station.gd` | RINGAN: render 75% + FSR 1.0, tanpa MSAA/glow/bayangan |

Pilih profil di Inspector node `StasiunNadir` (properti `Kualitas`). AUTO memilih RINGAN di Android/iOS/Web.

## Mengukur
```
godot --path . --resolution 1920x1080 --script res://tools/nadir/perf_test.gd -- 1   # 1 TINGGI, 2 SEIMBANG, 3 RINGAN
```
## Membangun ulang
```
python tools/nadir/gen_textures.py
godot --headless --path . --import
godot --headless --path . --script res://tools/nadir/build_nadir.gd
```
Set `OPTIMIZE := false` di `build_nadir.gd` untuk scene tanpa penggabungan (debug/edit mudah).
