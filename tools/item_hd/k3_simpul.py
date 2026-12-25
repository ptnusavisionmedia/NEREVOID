"""Menaruh simpul bagian pada porosnya di dalam GLB k3 dan menambah salinan (sakelar2, sakelar3, ...) yang berbagi mesh.
ItemModel.pasang() memakai mesh saja (asal tetap di poros); pemuat yang memakai letak simpul langsung mendapat benda utuh.
Boleh dijalankan berulang.   pakai: python k3_simpul.py folder_glb"""
import sys, os, json, struct, glob, re
P = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "k3_poros.json")))
n = 0
for f in sorted(glob.glob(os.path.join(sys.argv[1], "k3_*.glb"))):
    poros = P.get(os.path.basename(f)[:-4], {}).get("poros", {})
    b = open(f, "rb").read()
    pj = struct.unpack("<I", b[12:16])[0]
    j, sisa = json.loads(b[20:20 + pj]), b[20 + pj:]
    dasar = [s for s in j["nodes"] if s["name"].split("__")[0] in poros or s["name"].split("__")[0] == "utuh"]
    baru = []
    for s in dasar:
        bg, bahan = s["name"].split("__")
        for i, p in enumerate(poros.get(bg, [[0, 0, 0]])):
            t = {"mesh": s["mesh"], "name": "%s%s__%s" % (bg, i + 1 if i else "", bahan)}
            if any(p):
                t["translation"] = p
            baru.append(t)
    j["nodes"] = baru
    j["scenes"][j.get("scene", 0)]["nodes"] = list(range(len(baru)))
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    open(f, "wb").write(struct.pack("<4sII", b"glTF", 2, 20 + len(t) + len(sisa)) + struct.pack("<I4s", len(t), b"JSON") + t + sisa)
    n += 1
print("SIMPUL", n)
