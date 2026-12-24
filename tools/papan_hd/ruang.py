"""Data ruangan, bukaan, dan alat keselamatan dibaca langsung dari generator, jadi denah selalu cocok dengan peta."""
import glob, re, os
AKAR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")


def baca(versi):
    d = os.path.join(AKAR, "nadir_v2" if versi == "v2" else "nadir")
    s = "\n".join(open(f, encoding="utf8").read() for f in sorted(glob.glob(d + "/deck_*.gd")))
    angka = lambda t: float(t.replace("Y", "0").strip())
    R, L, P = {}, [], []
    for a, b, x, z, w, h in re.findall(r'Rm\.room\("(\w+)", "([^"]*)", ([-\d.]+), ([-\d.]+), ([-\d.]+), ([-\d.]+)', s):
        R[a] = dict(nama=b, x=float(x), z=float(z), w=float(w), d=float(h))
    for a, b, at, sisa in re.findall(r'Rm\.link\("(\w+)", "(\w+)", ([-\d.]+)([^\n]*)', s):
        lb = re.match(r", ([\d.]+)", sisa)
        L.append((a, b, float(at), float(lb.group(1)) if lb else 1.8, "window" if '"window"' in sisa else ("tutup" if '"sealed"' in sisa else "pintu")))
    for a, b, x, y, z in re.findall(r'Rm\.put\("(\w+)", "(fire_ext|med_box)", Vector3\(([-\d.]+), (?:Y \+ )?([-\d.]+), ([-\d.]+)\)', s):
        P.append((a, b, float(x), float(z)))
    return R, L, P


def titik_bukaan(R, a, b, at):
    """(x, z, 'x'|'z') di tengah dinding bersama; huruf = arah dinding memanjang"""
    A, B = R[a], R[b]
    for u, v in ((A, B), (B, A)):
        if -.1 < v["x"] - (u["x"] + u["w"]) < 1.3:
            return (u["x"] + u["w"] + v["x"]) / 2, at, "z"
        if -.1 < v["z"] - (u["z"] + u["d"]) < 1.3:
            return at, (u["z"] + u["d"] + v["z"]) / 2, "x"
    return None
