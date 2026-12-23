#!/bin/sh
# Menyalin hasil ekspor ke proyek, mengimpor, dan membuat bahan.
# pakai: sh tools/item_hd/pasang_item.sh <folder berisi glb/ dan tex/>
SRC=$1
D="${GODOT:-D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe}"
cd "$(dirname "$0")/../.." || exit 1
mkdir -p assets/nadir/textures/item assets/nadir/models/item
cp "$SRC"/glb/*.glb assets/nadir/models/item/
# JPEG polos tanpa profil ICC (Godot gagal memuat yang berprofil)
python - "$SRC/tex" <<'P'
import sys, glob, os
from PIL import Image
for f in glob.glob(os.path.join(sys.argv[1], "*.png")):
    Image.open(f).convert("RGB").save("assets/nadir/textures/item/" + os.path.basename(f)[:-4] + ".jpg", quality=92)
P
timeout 900 "$D" --headless --path . --import >/dev/null 2>&1
# kompresi VRAM + mipmap (impor headless tidak mendeteksinya sendiri)
python - <<'P'
import glob, io, re
for f in glob.glob("assets/nadir/textures/item/*.jpg.import"):
    s = io.open(f, encoding="utf-8").read()
    s = re.sub(r"compress/mode=\d", "compress/mode=2", s)
    s = s.replace("mipmaps/generate=false", "mipmaps/generate=true")
    if f.endswith("_n.jpg.import"):
        s = re.sub(r"compress/normal_map=\d", "compress/normal_map=1", s)
    io.open(f, "w", encoding="utf-8", newline="").write(s)
P
timeout 900 "$D" --headless --path . --import >/dev/null 2>&1
timeout 300 "$D" --headless --path . --script res://tools/item_hd/bahan_item.gd 2>&1 | grep -a "BAHAN ITEM\|ERROR"
