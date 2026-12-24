#!/bin/sh
# Membuat ulang seluruh pipa: tekstur -> model Blender -> impor Godot -> bahan.
# pakai: sh tools/pipa_hd/pasang_pipa.sh <folder kerja>     (setelah itu jalankan generator V1/V2 dan navmesh)
SRC=$1
D="${GODOT:-D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe}"
B="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
cd "$(dirname "$0")/../.." || exit 1
T=assets/nadir/textures/pipa; M=assets/nadir/models/pipa
mkdir -p "$SRC" $T $M
[ -f "$SRC/tex/karat_n.jpg" ] && [ "$SRC/tex/karat_n.jpg" -nt tools/pipa_hd/tekstur.py ] || python tools/pipa_hd/tekstur.py "$SRC/tex" || exit 1
rm -rf "$SRC/glb"
"$B" -b --factory-startup -P tools/pipa_hd/bangun.py -- "$SRC/glb" "$SRC/manifes.json" "$SRC/pipa.blend" "$SRC/tex" 2>&1 | grep -aE "Error|SEGITIGA|line [0-9]"
[ -f "$SRC/glb/modul.glb" ] || exit 1
rm -f $M/*.glb
cp "$SRC"/glb/*.glb $M/ && cp "$SRC/manifes.json" $M/ && cp "$SRC"/tex/*.jpg $T/
for f in $M/*.glb.import; do [ -f "${f%.import}" ] || rm -f "$f"; done
timeout 900 "$D" --headless --path . --import >/dev/null 2>&1
if grep -lq "compress/mode=0" $T/*.import; then      # kompresi VRAM + mipmap
  sed -i 's/compress\/mode=0/compress\/mode=2/; s/mipmaps\/generate=false/mipmaps\/generate=true/' $T/*.jpg.import
  sed -i 's/compress\/normal_map=0/compress\/normal_map=1/' $T/*_n.jpg.import
  timeout 900 "$D" --headless --path . --import >/dev/null 2>&1
fi
timeout 300 "$D" --headless --path . --script res://tools/pipa_hd/bahan_pipa.gd 2>&1 | grep -a "BAHAN PIPA\|ERROR"
