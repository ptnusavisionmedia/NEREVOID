"""Benda melayang di dek H/R/M: tiap benda harus tersambung (celah <= 3 cm) lewat benda lain ke lantai, dinding, atau plafon,
dan perabot lantai harus punya tumpuan <= 3 cm di bawah kakinya.
pakai: python audit_melayang.py <dump tanpa ekstensi dari dump_benda_v3.gd>     keluar 1 bila ada yang melayang"""
import json, sys
from collections import defaultdict, deque
import numpy as np

sys.stdout.reconfigure(encoding='utf-8')
B = sys.argv[1]
BATAS = .03
P = np.fromfile(B + ".bin", np.float32).reshape(-1, 3).astype(np.float64)
M = json.load(open(B + ".json", encoding="utf8"))
STRUKTUR = ("Piso", "Teto", "Dinding", "DasarKolam", "SisiKolam", "LerengKolam")
ABAI = ("K3_AIR",)
ben = []
for ruang, nama, jalur, a, b, modul in M:
    if b - a < 3 or nama.startswith(ABAI):
        continue
    t = P[a:b].reshape(-1, 3, 3)
    ben.append(dict(r=ruang, n=nama, j=jalur, t=t, lo=t.min((0, 1)), hi=t.max((0, 1)), modul=modul, s=nama.startswith(STRUKTUR)))


def sampel(t, jarak=.05, maks=6000):
    out = [t.reshape(-1, 3)]
    e = np.linalg.norm(t - np.roll(t, 1, 1), axis=2).max(1)
    for n in (2, 4, 8, 16, 32, 64):
        p = t[(e > jarak * n / 2) & (e <= jarak * n)] if n < 64 else t[e > jarak * n / 2]
        if len(p):
            g = [(i / n, j / n) for i in range(n + 1) for j in range(n + 1 - i)]
            g = np.array([(u, v, 1 - u - v) for u, v in g])
            out.append(np.einsum("gk,tkc->tgc", g, p).reshape(-1, 3))
    return np.concatenate(out)


def jarak_titik_segitiga(p, t):
    """jarak terkecil kumpulan titik p ke kumpulan segitiga t"""
    best = np.inf
    a, ab, ac = t[:, 0], t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]
    n = np.cross(ab, ac)
    nn = np.einsum("ij,ij->i", n, n)
    ok = nn > 1e-16
    a, ab, ac, n, nn, t = a[ok], ab[ok], ac[ok], n[ok], nn[ok], t[ok]
    for i in range(0, len(p), 400):
        q = p[i:i + 400][:, None] - a[None]
        d = np.einsum("pti,ti->pt", q, n)
        w = np.einsum("pti,ti->pt", np.cross(ab[None], q), n) / nn
        v = np.einsum("pti,ti->pt", np.cross(q, ac[None]), n) / nn
        dalam = (v >= 0) & (w >= 0) & (v + w <= 1)
        dd = np.where(dalam, np.abs(d) / np.sqrt(nn), np.inf)
        for u, x in ((0, 1), (1, 2), (2, 0)):
            e = t[:, x] - t[:, u]
            r = p[i:i + 400][:, None] - t[None, :, u]
            k = np.clip(np.einsum("pti,ti->pt", r, e) / np.maximum(np.einsum("ti,ti->t", e, e), 1e-12), 0, 1)
            dd = np.minimum(dd, np.linalg.norm(r - k[..., None] * e[None], axis=2))
        best = min(best, dd.min())
        if best <= BATAS * .5:
            return best
    return best


def dekat(A, C):
    lo, hi = np.maximum(A["lo"], C["lo"]) - BATAS, np.minimum(A["hi"], C["hi"]) + BATAS
    if (lo > hi + 1e-9).any():
        return False
    def pilih(t):
        return t[((t.min(1) <= hi) & (t.max(1) >= lo)).all(1)]
    ta, tc = pilih(A["t"]), pilih(C["t"])
    if not len(ta) or not len(tc):
        return False
    for x, y in ((ta, tc), (tc, ta)):
        s = sampel(x)
        s = s[((s >= lo) & (s <= hi)).all(1)]
        if len(s) > 4000:
            s = s[::len(s) // 4000 + 1]
        if len(s) and jarak_titik_segitiga(s, y) <= BATAS:
            return True
    return False


ruang = defaultdict(list)
for i, b in enumerate(ben):
    ruang[b["r"]].append(i)
lo = np.array([b["lo"] for b in ben]); hi = np.array([b["hi"] for b in ben])
sambung = np.array([b["s"] for b in ben])
q = deque(np.nonzero(sambung)[0])
struktur = [i for i in range(len(ben)) if ben[i]["s"]]
while q:                                             # merambat dari struktur ke benda yang menyentuhnya
    i = q.popleft()
    k = np.nonzero(~sambung & (lo <= hi[i] + BATAS).all(1) & (hi >= lo[i] - BATAS).all(1))[0]
    for j in k:
        if dekat(ben[i], ben[j]):
            sambung[j] = True
            q.append(j)
gagal = []
for i in np.nonzero(~sambung)[0]:
    b = ben[i]
    gagal.append(("melayang", b))
# perabot lantai: titik terendah harus dekat lantai atau benda di bawahnya
for i, b in enumerate(ben):
    if not b["modul"] or b["n"].startswith(("lamp_", "sarang_dinding", "sarang_kantong", "rak_dinding", "wastafel", "med_box", "fire_ext", "valve_wheel")):
        continue
    kaki = b["t"].reshape(-1, 3)
    kaki = kaki[kaki[:, 1] < b["lo"][1] + .02]
    kotak = (lo[:, 0] <= kaki[:, 0].max()) & (hi[:, 0] >= kaki[:, 0].min()) & (lo[:, 2] <= kaki[:, 2].max()) & (hi[:, 2] >= kaki[:, 2].min()) & (hi[:, 1] >= b["lo"][1] - .5) & (lo[:, 1] <= b["lo"][1] + .02)
    kotak[i] = False
    tengah = (b["lo"][1] + b["hi"][1]) / 2
    if any(ben[k]["s"] and b["lo"][1] < hi[k][1] < tengah for k in np.nonzero((lo <= b["hi"]).all(1) & (hi >= b["lo"]).all(1))[0]):
        continue                                     # tertanam di lantai (sarang organik)
    s = kaki[:: max(1, len(kaki) // 60)]
    if not any(jarak_titik_segitiga(s, ben[k]["t"][ben[k]["t"][:, :, 1].min(1) <= b["lo"][1] + .1]) <= BATAS for k in np.nonzero(kotak)[0]):
        gagal.append(("kaki tanpa tumpuan", b))
print("benda diperiksa %d di %d ruang" % (len(ben), len(ruang)))
for s, b in gagal:
    print("  %s: %s %s%s  %s .. %s" % (s, b["r"], b["n"], " (" + b["j"] + ")" if b["j"] else "", np.round(b["lo"], 2), np.round(b["hi"], 2)))
print("MELAYANG:", "LULUS" if not gagal else "GAGAL %d" % len(gagal))
sys.exit(1 if gagal else 0)
