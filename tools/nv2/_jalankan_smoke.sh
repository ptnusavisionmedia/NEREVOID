#!/bin/sh
# pembantu: jalankan smoke_v2 ($1 = berkas log, $2 = peta opsional)
D="D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe"
SV="C:/Users/USER/AppData/Local/Temp/claude/s/662705538383/scratchpad/svs_$$"
mkdir -p "$SV"
if [ -n "$2" ]; then export NV2_PETA="$2"; fi
NV2_SAVE_DIR="$SV" timeout 560 "$D" --headless --path . --script res://tools/nv2/smoke_v2.gd > "$1" 2>&1
echo "exit $?" >> "$1"
rm -rf "$SV"
