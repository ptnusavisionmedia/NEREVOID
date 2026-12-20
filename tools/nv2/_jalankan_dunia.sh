#!/bin/sh
# pembantu: jalankan test_dunia dengan folder simpan sementara
D="D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe"
SV="C:/Users/USER/AppData/Local/Temp/claude/s/662705538383/scratchpad/sv_$$"
mkdir -p "$SV"
NV2_SAVE_DIR="$SV" timeout 400 "$D" --headless --path . --script res://tools/nv2/test_dunia.gd > "$1" 2>&1
echo "exit $?" >> "$1"
rm -rf "$SV"
