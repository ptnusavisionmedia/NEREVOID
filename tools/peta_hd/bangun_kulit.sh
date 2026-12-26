#!/bin/sh
# Model kulit untuk semua ukuran di minta.json (ditulis generator saat build), lalu impor.
# pakai: sh tools/peta_hd/bangun_kulit.sh   (sesudah build V3 dan V2; kemudian build keduanya sekali lagi)
cd "$(dirname "$0")/../.." || exit 1
B="${BLENDER:-C:/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
D="${GODOT:-D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe}"
SUMBER="../ASSET/PETA/kulit_peta.blend"
"$B" -b --factory-startup -P tools/peta_hd/kulit.py -- tools/peta_hd/minta.json assets/nadir/models/peta/kulit.glb assets/nadir/models/peta/kulit.json "$SUMBER" 2>&1 | grep -a "KULIT\|Error\|Traceback\|File " || exit 1
timeout 1200 "$D" --headless --path . --import >/dev/null 2>&1
