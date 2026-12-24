"""Tabel daftar pipa (Markdown) dari manifes. python tools/pipa_hd/catatan.py <keluaran.md>"""
import json, os, sys
m = json.load(open(os.path.join(os.path.dirname(__file__), "../../assets/nadir/models/pipa/manifes.json")))
WARNA = {"kuning": "kuning", "abu": "abu-abu", "galvanis": "galvanis", "besi": "besi gelap", "karat": "karat"}
UJUNG = {"dinding": "kerah di dinding", "lantai": "kerah di lantai", "plafon": "kerah di plafon", "kotak": "kotak tembus di dinding",
         "mesin": "flensa ke alat", "tee": "cabang las ke pipa induk", "patah": "ujung patah", "bebas": "disambung las/soket"}


def t(p):
    return "(" + "; ".join(("%.2f" % x).replace(".", ",") for x in p) + ")"


o = []
for v in ("v1", "v2"):
    o.append("\n### Peta %s\n" % v.upper())
    ruang = []
    for q in m["ruas"] + m["duct"]:
        if q["v"] == v and q["ruang"] not in ruang:
            ruang.append(q["ruang"])
    for rg in sorted(ruang):
        o += ["\n#### %s %s\n" % (v.upper(), rg), "| Pipa | Bahan | Ø luar | Jalur (x; y; z) | Ujung awal | Ujung akhir |", "|---|---|---|---|---|---|"]
        for q in m["ruas"]:
            if q["v"] == v and q["ruang"] == rg:
                a, b = q["ujung"][0], q["ujung"][-1]
                o.append("| %s | %s | %d cm | %s | %s | %s |" % (q["nama"], WARNA[q["bahan"]], round(q["r"] * 200), " → ".join(t(p) for p in q["titik"]), UJUNG[a["jenis"]], UJUNG[b["jenis"]]))
        for q in m["duct"]:
            if q["v"] == v and q["ruang"] == rg:
                o.append("| Saluran udara | pelat | %d × %d cm | %s → %s | kerah di dinding | %s |" % (round(q["w"] * 100), round(q["h"] * 100), t(q["a"]), t(q["b"]), "kerah di dinding" if q["akhir"] == "dinding" else "kisi udara"))
open(sys.argv[1], "w", encoding="utf-8").write("\n".join(o) + "\n")
print(len(o), "baris")
