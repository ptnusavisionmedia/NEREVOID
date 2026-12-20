#!/bin/sh
# pembantu: _run.sh <skrip res://...> <log> [env...]; folder simpan sementara otomatis
D="D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe"
SV="C:/Users/USER/AppData/Local/Temp/claude/s/662705538383/scratchpad/sv_$$"
mkdir -p "$SV"
NV2_SAVE_DIR="$SV" timeout ${NV2_TIMEOUT:-1500} "$D" --headless --path . --script "$1" -- $3 > "$2" 2>&1
echo "exit $?" >> "$2"
rm -rf "$SV"
