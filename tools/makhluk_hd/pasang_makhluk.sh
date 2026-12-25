#!/bin/sh
# Menyalin hasil ekspor ke proyek, mengimpor, membuat bahan, lalu menguji.
# pakai: sh tools/makhluk_hd/pasang_makhluk.sh <folder berisi glb/ dan tex/>
SRC=$1
D="${GODOT:-D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe}"
cd "$(dirname "$0")/../.." || exit 1
mkdir -p assets/nadir/textures/makhluk assets/nadir/models/makhluk
python - "$SRC/tex" <<'P'
import sys, glob, os
from PIL import Image
for f in glob.glob(os.path.join(sys.argv[1], "*.png")):
    Image.open(f).convert("RGB").save("assets/nadir/textures/makhluk/" + os.path.basename(f)[:-4] + ".jpg", quality=92)
P
impor() { timeout 900 "$D" --headless --path . --import 2>&1 | grep -a "makhluk" | grep -ai "error"; }
impor
# kompresi VRAM + mipmap (impor headless tidak mendeteksinya sendiri)
python - <<'P'
import glob, io, re
for f in glob.glob("assets/nadir/textures/makhluk/*.jpg.import"):
    s = io.open(f, encoding="utf-8").read()
    s = re.sub(r"compress/mode=\d", "compress/mode=2", s)
    s = s.replace("mipmaps/generate=false", "mipmaps/generate=true")
    if f.endswith("_n.jpg.import"):
        s = re.sub(r"compress/normal_map=\d", "compress/normal_map=1", s)
    io.open(f, "w", encoding="utf-8", newline="").write(s)
P
impor
timeout 300 "$D" --headless --path . --script res://tools/makhluk_hd/bahan_makhluk.gd 2>&1 | grep -a "BAHAN MAKHLUK\|ERROR"
cp "$SRC"/glb/*.glb assets/nadir/models/makhluk/
impor
# bahan .tres dipasang langsung lewat pengaturan impor GLB
python - <<'P'
import glob, io, json, os, re
D = "res://assets/nadir/models/makhluk/"
for f in glob.glob("assets/nadir/models/makhluk/*.glb.import"):
    nm = os.path.basename(f)[:-11]
    d = {nm + "_bahan": nm + "_bahan"}
    if nm in ("selam_berat", "induk"):
        d[nm + "_menyala"] = nm + ("_lampu_bahan" if nm == "selam_berat" else "_inti_bahan")
    sub = {"materials": {k: {"use_external/enabled": True, "use_external/path": D + v + ".tres"} for k, v in d.items()}}
    s = io.open(f, encoding="utf-8").read()
    s = re.sub(r"_subresources=\{.*?\}\n(?=gltf|\[|$)", lambda m: "_subresources=" + json.dumps(sub) + "\n", s, count=1, flags=re.S)
    io.open(f, "w", encoding="utf-8", newline="").write(s)
P
impor
timeout 300 "$D" --headless --path . --script res://tools/makhluk_hd/uji_makhluk.gd 2>&1 | grep -a "UJI\|GAGAL\|tinggi"
