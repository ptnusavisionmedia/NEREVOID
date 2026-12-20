#!/bin/bash
# Build kanonik DUA kali + bake + tanda tangan (G08 gabungan); bandingkan docs/nv2/bukti/map_int/tanda_tangan_1.txt dan _2.txt
cd "$(dirname "$0")/../.."
L=docs/nv2/bukti/map_int
for i in 1 2; do
  tools/nadir_v2/jalankan_godot.sh $L/log/build_kanonik_$i.log res://tools/nadir_v2/build_nadir.gd
  tools/nadir_v2/jalankan_godot.sh $L/log/bake_kanonik_$i.log res://tools/nadir_v2/bake_nav.gd
  tools/nadir_v2/jalankan_godot.sh $L/log/tt_$i.log res://tools/nadir_v2/tanda_tangan.gd -- $L/tanda_tangan_$i.txt
done
