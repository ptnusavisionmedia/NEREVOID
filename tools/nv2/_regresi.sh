#!/bin/sh
# jalankan keempat uji bawaan pekerja (core, ui, dunia, ancaman) berurutan; log ke docs/nv2/bukti/integrasi/regresi/
# pemakaian: sh tools/nv2/_regresi.sh [akhiran]
D="D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe"
OUT="docs/nv2/bukti/integrasi/regresi"
SV="C:/Users/USER/AppData/Roaming/../Local/Temp/claude/s/662705538383/scratchpad/reg_$$"
mkdir -p "$SV" "$OUT"
for t in core ui dunia threat; do
  NV2_SAVE_DIR="$SV" timeout 900 "$D" --headless --path . --script res://tools/nv2/test_$t.gd > "$OUT/test_${t}${1}.log" 2>&1
  echo "exit $?" >> "$OUT/test_${t}${1}.log"
  grep -E "LULUS=|GAGAL=|^exit" "$OUT/test_${t}${1}.log" | tail -3
done
rm -rf "$SV"
