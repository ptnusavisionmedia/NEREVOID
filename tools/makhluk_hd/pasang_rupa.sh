#!/bin/sh
# Memasang makhluk berangka: tekstur 1024, bahan, GLB, setelan impor (klip berulang, fps), tabel klip, lalu uji.
# pakai: sh tools/makhluk_hd/pasang_rupa.sh <folder kerja> nama,nama
K=$1; N=$2
D="${GODOT:-D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe}"
export APPDATA="$K/simpan" NV2_SAVE_DIR="$K/simpan"
cd "$(dirname "$0")/../.." || exit 1
T=assets/nadir/textures/makhluk; M=assets/nadir/models/makhluk
mkdir -p $T $M
python - "$K" "$N" <<'P'
import sys, os, io, json
from PIL import Image
K, N = sys.argv[1], sys.argv[2].split(",")
T, M = "assets/nadir/textures/makhluk/", "assets/nadir/models/makhluk/"
for n in N:
    uk = 2048 if n == "induk" else 1024
    for k in "anoe":
        im = Image.open("%s/tex/%s_%s.png" % (K, n, k)).convert("RGB")
        u = uk // 2 if k == "e" else uk
        if im.size[0] != u:
            im = im.resize((u, u), Image.LANCZOS)
        im.save("%s%s_%s.jpg" % (T, n, k), quality=93)
        f = "%s%s_%s.jpg.import" % (T, n, k)
        if not os.path.exists(f):                      # setelan sejak impor pertama
            io.open(f, "w", encoding="utf-8", newline="\n").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\ncompress/normal_map=%d\nmipmaps/generate=true\n' % (1 if k == "n" else 0))
P
impor() { timeout 1200 "$D" --headless --path . --import 2>&1 | grep -a "makhluk\|rupa" | grep -ai "error"; }
impor
timeout 300 "$D" --headless --path . --script res://tools/makhluk_hd/bahan_rupa.gd -- "$N" 2>&1 | grep -a "BAHAN\|ERROR"
python - "$K" "$N" <<'P'
import sys, os, io, json, re, shutil
K, N = sys.argv[1], sys.argv[2].split(",")
M = "assets/nadir/models/makhluk/"
for n in N:
    lp = json.load(open("%s/laporan/%s.json" % (K, n)))
    shutil.copyfile("%s/glb/%s.glb" % (K, n), M + n + ".glb")
    mt = {n + "_bahan": n + "_bahan"}
    if os.path.exists(M + n + "_menyala_bahan.tres"):
        mt[n + "_menyala"] = n + "_menyala_bahan"
    sub = {"materials": {k: {"use_external/enabled": True, "use_external/path": "res://" + M + v + ".tres"} for k, v in mt.items()},
           "animations": {k: {"settings/loop_mode": 1} for k, c in lp["klip"].items() if c["ulang"]}}
    f = M + n + ".glb.import"
    fps = 60 if n == "anakan" else 30
    if os.path.exists(f):
        s = io.open(f, encoding="utf-8").read()
        s = re.sub(r"_subresources=\{.*?\}\n(?=gltf|\[|$)", lambda m: "_subresources=" + json.dumps(sub) + "\n", s, count=1, flags=re.S)
        s = re.sub(r"animation/fps=\d+", "animation/fps=%d" % fps, s)
        s = s.replace("animation/import=false", "animation/import=true")
    else:
        s = '[remap]\n\nimporter="scene"\nimporter_version=1\ntype="PackedScene"\n\n[params]\n\nanimation/import=true\nanimation/fps=%d\n_subresources=%s\n' % (fps, json.dumps(sub))
    io.open(f, "w", encoding="utf-8", newline="\n").write(s)
P
python tools/makhluk_hd/rupa_tabel.py "$K"
impor
timeout 300 "$D" --headless --path . --script res://tools/makhluk_hd/uji_rupa.gd -- "$N" 2>&1 | grep -a "UJI\|GAGAL\|ERROR\|at: "
