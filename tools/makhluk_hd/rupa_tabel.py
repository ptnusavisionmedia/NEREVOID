"""laporan/*.json -> scripts/nv3/rupa_tabel.gd. pakai: python rupa_tabel.py <folder kerja>"""
import glob, io, json, os, sys
K = sys.argv[1]
o = ["extends RefCounted", "## Dibuat oleh tools/makhluk_hd/rupa_tabel.py, jangan disunting tangan.",
     "## KLIP[nama][klip] = [lama detik, pecahan klip saat pukulan mendarat (-1 = bukan serangan), laju m/s tanpa selip kaki (0 = di tempat), berulang]", ""]
d = {os.path.basename(f)[:-5]: json.load(open(f)) for f in sorted(glob.glob(os.path.join(K, "laporan", "*.json")))}
o.append("const TINGGI := {" + ", ".join('"%s": %s' % (n, r["tinggi"]) for n, r in d.items()) + "}")
o.append("const TRI := {" + ", ".join('"%s": %d' % (n, r["tri"]) for n, r in d.items()) + "}")
o.append("const KLIP := {")
for n, r in d.items():
    o.append('\t"%s": {' % n)
    for k, c in r["klip"].items():
        o.append('\t\t"%s": [%s, %s, %s, %s],' % (k, c["lama"], -1.0 if c["kena"] is None else c["kena"], float(c["laju"] or 0), "true" if c["ulang"] else "false"))
    o.append("\t},")
o.append("}")
io.open("scripts/nv3/rupa_tabel.gd", "w", encoding="utf-8", newline="\n").write("\n".join(o) + "\n")
print("TABEL", len(d))
