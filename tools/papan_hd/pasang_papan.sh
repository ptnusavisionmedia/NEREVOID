#!/bin/sh
# Membuat ulang semua papan: model Blender -> catat papan yang dipakai V1/V2 -> atlas cetakan -> impor -> bahan.
# pakai: sh tools/papan_hd/pasang_papan.sh <folder kerja> [catat]
#   "catat" menjalankan generator lebih dulu bila tulisan, ukuran, atau warna papan berubah.
# Setelah itu jalankan generator V1/V2 dan navmesh seperti biasa.
W=$1
D="${GODOT:-D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe}"
B="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
F="${FONT:-/c/Program Files/Blender Foundation/Blender 5.3/5.3/datafiles/fonts}"
cd "$(dirname "$0")/../.." || exit 1
T=assets/nadir/textures/papan; M=assets/nadir/models/papan
mkdir -p "$W/cetak" $T $M
"$B" -b --factory-startup -P tools/papan_hd/bangun.py -- "$W/papan.glb" "$W/bentuk.json" 2>&1 | grep -aE "Error|SEGITIGA|line [0-9]"
cp "$W/papan.glb" $M/ || exit 1
if [ "$2" = catat ]; then
  for d in nadir nadir_v2; do NV_PAPAN_CATAT="$W" "$D" --headless --path . --script res://tools/$d/build_nadir.gd > "$W/catat_$d.log" 2>&1 & done; wait
fi
[ -f "$W/Inter.ttf" ] || python -c "
import sys
from fontTools.ttLib import TTFont
for a, b in (('Inter.woff2', 'Inter.ttf'), ('DejaVuSansMono.woff2', 'Mono.ttf')):
    f = TTFont(sys.argv[1] + '/' + a); f.flavor = None; f.save(sys.argv[2] + '/' + b)" "$F" "$W"
python tools/papan_hd/cetak.py "$W/catat_v1.json" "$W/catat_v2.json" "$W/bentuk.json" "$W/cetak" "$W/Inter.ttf" "$W/Mono.ttf" "$FOTO" || exit 1
cp "$W/cetak/atlas.json" $M/ && cp "$W"/cetak/*.png $T/
timeout 900 "$D" --headless --path . --import >/dev/null 2>&1
if grep -lq "compress/mode=0" $T/*.import; then      # kompresi VRAM + mipmap
  sed -i 's/compress\/mode=0/compress\/mode=2/; s/mipmaps\/generate=false/mipmaps\/generate=true/' $T/*.png.import
  timeout 900 "$D" --headless --path . --import >/dev/null 2>&1
fi
timeout 300 "$D" --headless --path . --script res://tools/papan_hd/bahan_papan.gd 2>&1 | grep -a "BAHAN PAPAN\|ERROR" | grep -v "user:"
# berkas kerja Blender berisi semua papan yang sudah tercetak
"$B" -b --factory-startup -P tools/papan_hd/bangun.py -- "$W/papan.glb" "$W/bentuk.json" "$W/papan.blend" "$W/cetak/atlas.json" "$W/cetak/cetak_a.png" "$W/cetak/cetak_e.png" "$W/catat_v1.json" "$W/catat_v2.json" 2>&1 | grep -aE "Error|line [0-9]"
