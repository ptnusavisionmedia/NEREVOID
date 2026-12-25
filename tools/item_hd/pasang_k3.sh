#!/bin/sh
# Memasang benda k3_* saja; benda lama (GLB, .import, .tres) tidak ditulis ulang.
# Hanya benda yang ada di folder sumber yang dipasang.
# pakai: sh tools/item_hd/pasang_k3.sh <folder berisi glb/ dan tex/>
SRC=$1
D="${GODOT:-D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe}"
cd "$(dirname "$0")/../.." || exit 1
python tools/item_hd/k3_simpul.py "$SRC/glb" || exit 1
cp "$SRC"/glb/k3_*.glb assets/nadir/models/item/
python - "$SRC/tex" <<'P'
import sys, glob, os
from PIL import Image
for f in glob.glob(os.path.join(sys.argv[1], "k3_*.png")):
    Image.open(f).convert("RGB").save("assets/nadir/textures/item/" + os.path.basename(f)[:-4] + ".jpg", quality=92)
P
timeout 900 "$D" --headless --path . --import >/dev/null 2>&1
python - <<'P'
import glob, io, re
for f in glob.glob("assets/nadir/textures/item/k3_*.jpg.import"):
    s = io.open(f, encoding="utf-8", newline="").read()
    t = re.sub(r"compress/mode=\d", "compress/mode=2", s).replace("mipmaps/generate=false", "mipmaps/generate=true")
    if f.endswith("_n.jpg.import"):
        t = re.sub(r"compress/normal_map=\d", "compress/normal_map=1", t)
    if t != s:
        io.open(f, "w", encoding="utf-8", newline="").write(t)
P
timeout 900 "$D" --headless --path . --import >/dev/null 2>&1
timeout 300 "$D" --headless --path . --script res://tools/item_hd/bahan_k3.gd -- $(cd "$SRC/glb" && ls k3_*.glb | sed "s/\.glb//") 2>&1 | grep -a "BAHAN\|ERROR"
