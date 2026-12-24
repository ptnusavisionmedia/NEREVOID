"""Menulis scripts/ui/pintu_denah.gd (bukaan pintu untuk peta pemain) dari generator V1/V2.  python tools/ui_hd/pintu.py"""
import os, sys
AKAR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(AKAR, "papan_hd"))
import ruang
T = ("AB", "BC")
o = ["extends RefCounted", "## Bukaan pintu untuk denah pemain: [ruang a, ruang b, x, z, arah dinding, lebar]. Dibuat dari generator oleh tools/ui_hd/pintu.py.", ""]
for v in ("v1", "v2"):
    R, L, _ = ruang.baca(v)
    d = {k: [] for k in "ABC"}
    for a, b, at, lb, jenis in L:
        if jenis != "pintu":
            continue
        x, z, ar = ruang.titik_bukaan(R, a, b, at)
        dek = (b if a in T else a)[0]                    # ruang tangga dipakai dua dek; ikut dek ruang pasangannya
        d[dek].append('["%s", "%s", %.2f, %.2f, "%s", %.1f]' % (a, b, x, z, ar, lb))
    o += ["const %s := {" % v.upper()] + ['	"%s": [%s],' % (k, ", ".join(d[k])) for k in "ABC"] + ["}"]
open(os.path.join(AKAR, "..", "scripts", "ui", "pintu_denah.gd"), "w", encoding="utf8", newline="\n").write("\n".join(o) + "\n")
