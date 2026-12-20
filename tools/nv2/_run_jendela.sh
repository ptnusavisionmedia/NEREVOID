#!/bin/sh
# pembantu: jalankan skrip dengan JENDELA nyata (bukan headless) untuk kinerja/render: _run_jendela.sh <res://skrip> <log>
D="D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe"
SV="C:/Users/USER/AppData/Local/Temp/claude/s/662705538383/scratchpad/svw_$$"
mkdir -p "$SV"
NV2_SAVE_DIR="$SV" timeout ${NV2_TIMEOUT:-900} "$D" --path . --resolution 1280x720 --script "$1" > "$2" 2>&1
echo "exit $?" >> "$2"
rm -rf "$SV"
