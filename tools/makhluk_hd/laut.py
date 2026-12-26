"""Anatomi makhluk laut: sirip berjari-jari, gigi jarum, insang, batil isap, kaki dan capit krustasea, fotofor."""
import numpy as np
from medan import V, satuan, basis, putar, lengkung, derau, fbm, punggung, halus


def cermin(p, x):
    """titik sisi kanan -> sisi x"""
    return V(p[0] * x, p[1], p[2])


def urat(F, ax, benih, a=0.006, s=1.0):
    """kulit basah: lipatan memanjang + pori"""
    B = basis(ax, (0.2, 1, 0.1))

    def f(P):
        u, v, t = (P[0] * B[0, i] + P[1] * B[1, i] + P[2] * B[2, i] for i in range(3))
        return a * (punggung((u * 22 * s, v * 22 * s, t * 6 * s), 1.0, 3, benih) - 0.45)
    F.riak(f)
    F.riak(lambda P: 0.0014 / s * (fbm(P, 140 * s, 2, benih) - 0.5))
    return F


def gumpal(F, benih, a=0.014, s=9.0):
    F.riak(lambda P: a * 2 * (fbm(P, s, 3, benih) - 0.5), detail=False)
    return F


def berbutir(F, benih, a=0.004, s=38.0):
    """kitin: butir dan lekuk"""
    F.riak(lambda P: a * (punggung(P, s, 3, benih) - 0.45))
    F.riak(lambda P: a * 0.7 * halus(derau(P, s * 1.9, benih + 3), 0.6, 0.85))
    return F


def kutil(F, rng, titik, r0, r1):
    for p, n, _ in titik:
        r = rng.uniform(r0, r1)
        F.el(p + n * r * 0.1, (r,) * 3, k=r * 0.8)
    return F


def dekat_ruas(*ruas):
    """tanda 0..1 di dekat ruas garis: (a, b, r penuh, r habis[, kuat])"""
    R = [(V(q[0]), V(q[1]), q[2], q[3], q[4] if len(q) > 4 else 1.0) for q in ruas]

    def f(P):
        o = np.zeros(len(P[0]), np.float32)
        for a, b, r0, r1, w in R:
            ab = b - a
            L = max(ab @ ab, 1e-9)
            q = [P[i] - a[i] for i in range(3)]
            t = np.clip((q[0] * ab[0] + q[1] * ab[1] + q[2] * ab[2]) / L, 0, 1)
            d = np.sqrt(sum((q[i] - t * ab[i]) ** 2 for i in range(3)))
            o = np.maximum(o, w * (1 - halus(d, r0, r1)))
        return o
    return f


def segitiga(F, a, b, c, r, k=None):
    """lembar segitiga setebal 2r"""
    a, b, c = V(a), V(b), V(c)
    ba, cb, ac = b - a, c - b, a - c
    n = np.cross(ba, ac)
    if n @ n < 1e-14:
        return F
    s = [np.cross(e, n) for e in (ba, cb, ac)]

    def f(P):
        q = [[P[i] - t[i] for i in range(3)] for t in (a, b, c)]
        dt = lambda u, v: u[0] * v[0] + u[1] * v[1] + u[2] * v[2]
        dalam = (np.sign(dt(q[0], s[0])) + np.sign(dt(q[1], s[1])) + np.sign(dt(q[2], s[2]))) < 2
        d2 = None
        for e, p in zip((ba, cb, ac), q):
            t = np.clip(dt(p, e) / (e @ e), 0, 1)
            w = sum((p[i] - e[i] * t) ** 2 for i in range(3))
            d2 = w if d2 is None else np.minimum(d2, w)
        bd = dt(q[0], n) ** 2 / (n @ n)
        return np.sqrt(np.where(dalam, d2, bd)) - r
    lo, hi = np.min([a, b, c], 0) - r, np.max([a, b, c], 0) + r
    return F.pakai(f, lo, hi, k)


def sirip(b, pangkal, ujung, tebal=0.0062, jari=0.0115, bahan="sirip", lekuk=0.25, lengkung_=0.0, arah=(0, 0, 1), k=0.006, pendar=0.10, taji=0.10, robek=None):
    """selaput di antara jari-jari sirip. pangkal/ujung = daftar titik; taji = ujung jari menonjol melewati selaput"""
    F = b.lapis(bahan, k)
    B, U = [V(p) for p in pangkal], [V(p) for p in ujung]
    ar = V(arah)
    M = [(p + q) / 2 + ar * lengkung_ * np.linalg.norm(q - p) for p, q in zip(B, U)]
    for p, m, q in zip(B, M, U):
        F.rantai([p, m, q + (q - m) * taji], (jari, jari * 0.8, jari * 0.22), n=4)
    for i in range(len(B) - 1):
        v = (U[i] + U[i + 1]) / 2
        w = (M[i] + M[i + 1]) / 2
        v = v + (w - v) * lekuk * 2 * 0.5
        for t in ((B[i], B[i + 1], M[i]), (B[i + 1], M[i + 1], M[i]), (M[i], M[i + 1], v), (M[i], v, U[i]), (M[i + 1], U[i + 1], v)):
            segitiga(F, *t, tebal, k=0.004)
    if robek is not None:
        F.potong(lambda P: (fbm(P, robek[0], 4, robek[1]) - robek[2]) * 0.05)
    if pendar:
        F.tanda(dekat_ruas(*[(q, q, pendar * 0.2, pendar) for q in U]))
    return F


def gigi(T, titik, arah, L, r, tekuk=(0, 0, 0), rng=None, acak=0.25, n=4):
    """gigi jarum: titik gusi, arah tiap gigi (satu atau daftar), L panjang (angka/daftar)"""
    ujung = []
    for i, p in enumerate(titik):
        p = V(p)
        d = satuan(arah[i] if np.ndim(arah) > 1 else arah)
        l = L[i] if np.ndim(L) else L
        if rng is not None:
            l *= 1 + rng.uniform(-acak, acak)
            d = satuan(d + rng.normal(0, 0.07, 3))
        q = p + d * l
        t = V(tekuk[i] if np.ndim(tekuk) > 1 else tekuk) * l
        T.rantai([p - d * r * 0.8, p + d * l * 0.5 - t * 0.35, q + t * 0.3], (r, r * 0.72, r * 0.16), n=n)
        ujung.append(q)
    return ujung


def sepanjang(pts, n, u0=0.0, u1=1.0):
    """n titik berjarak sama di sepanjang lengkung"""
    q, _ = lengkung(pts, 14)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
    t = np.linspace(u0, u1, n) * s[-1]
    return np.stack([np.interp(t, s, q[:, i]) for i in range(3)], 1)


def fotofor(b, titik, r, bahan="fotofor"):
    """titik cahaya di sepanjang badan"""
    F = b.lapis(bahan)
    for i, p in enumerate(titik):
        F.el(p, (r[i] if np.ndim(r) else r,) * 3)
    return F


def insang(F, garis, r=0.011, dalam=0.7):
    """celah insang: tiap garis = daftar titik melengkung di permukaan"""
    for g in garis:
        F.rantai(g, [r * 0.35] + [r] * (len(g) - 2) + [r * 0.35], k=r * 0.7, op="-", n=6)
    return [(p, q, r * 0.9, r * 1.9) for g in garis for p, q in zip(g[:-1], g[1:])]


def batil(b, pts, jr, n=9, dalam=(0, -1, 0), mulai=4, akhir=2, langkah=2, bahan="batil", besar=0.30, daftar_=None):
    """dua baris batil isap di sisi `dalam` tentakel"""
    q, r = lengkung(pts, n, jr)
    S = b.lapis(bahan)
    for k in range(mulai, len(q) - akhir, langkah):
        t = satuan(q[k + 1] - q[k - 1])
        da = V(dalam(q[k]) if callable(dalam) else dalam)
        bw = satuan(da - t * (da @ t))
        sp = np.cross(t, bw)
        for sg in (-1, 1):
            nn = satuan(bw + sp * sg * 0.55)
            p = q[k] + nn * r[k] * 0.90
            R = r[k] * besar
            S.tr(p + nn * R * 0.25, nn, R * 0.85, R * 0.38)
            S.el(p, (R * 0.85,) * 3)
    return S


def ruas_kitin(C, a, b, ra, rb, benih=0, duri=0, sisi=(0, 1, 0), k=0.008):
    """satu ruas kaki: tabung kitin menebal di pangkal, bibir di sendi"""
    a, b = V(a), V(b)
    d = satuan(b - a)
    L = np.linalg.norm(b - a)
    C.rc(a + d * ra * 0.45, b - d * rb * 0.35, ra * 0.92, rb * 0.92, k=k)
    C.otot(a + d * ra * 0.3, a + d * L * 0.8, ra * 1.16, k=ra * 0.4, puncak=0.35)
    C.el(b - d * rb * 0.5, (rb * 1.2,) * 3, k=rb * 0.5)
    n = satuan(V(sisi) - d * (V(sisi) @ d))
    for i in range(duri):
        u = (i + 0.7) / (duri + 0.4)
        p = a + d * L * u + n * (ra + (rb - ra) * u) * 0.8
        h = (ra + rb) * 0.62
        C.rantai([p - n * h * 0.2, p + n * h * 0.45 + d * h * 0.15, p + n * h + d * h * 0.55], (h * 0.34, h * 0.22, h * 0.04), k=h * 0.2, n=3)


def kaki_kitin(b, a, lutut, siku, ujung, r, kitin, daging, benih=0, duri=2, sisi=(0, 1, 0)):
    """kaki krustasea empat ruas: pangkal, lutut, siku, ujung runcing di lantai"""
    a, l, s, u = V(a), V(lutut), V(siku), V(ujung)
    F = b.lapis(daging, r * 0.3)
    F.el(a, (r * 1.15,) * 3)
    c = a + (l - a) * 0.22
    F.rc(a, c, r * 0.95, r * 0.85)
    F.el(l, (r * 0.78,) * 3)
    F.el(s, (r * 0.55,) * 3)
    C = b.lapis(kitin, r * 0.2)
    ruas_kitin(C, c, l, r, r * 0.80, benih, duri, sisi)
    ruas_kitin(C, l, s, r * 0.82, r * 0.52, benih + 1, max(duri - 1, 0), sisi)
    m = (s + u) / 2 + (s - l) * 0.05
    C.rantai([s, m, u], (r * 0.56, r * 0.42, r * 0.10), n=6)
    berbutir(C, benih + 5, r * 0.07, 1.6 / r)
    C.potong(lambda P: -P[1])
    return C


def capit(b, w, d, buka, L, tebal, kitin, gigi_="tulang", gerigi=5, tiga=0.42):
    """capit: w pergelangan, d arah, buka = arah rahang gerak. kembali titik (engsel, ujung gerak, ujung tetap)"""
    w, d = V(w), satuan(d)
    n = satuan(V(buka) - d * (V(buka) @ d))
    t = np.cross(d, n)
    C = b.lapis(kitin, tebal * 0.25)
    B = np.stack([t, n, d], 1)
    p = w + d * L * 0.27
    C.el(p, (tebal * 0.74, tebal * 1.08, L * 0.31), B)
    C.el(w + d * L * 0.10, (tebal * 0.50, tebal * 0.55, L * 0.14), B)
    e = w + d * L * 0.47 + n * tebal * 0.55                     # engsel rahang gerak
    f0 = w + d * L * 0.44 - n * tebal * 0.48
    uf = w + d * L * 0.98 - n * tebal * 0.12
    um = w + d * L * 0.97 + n * tebal * 0.42
    C.rantai([f0, w + d * L * 0.74 - n * tebal * 0.72, uf], (tebal * 0.55, tebal * 0.40, tebal * 0.07), n=7)
    G = b.lapis(kitin, tebal * 0.1)
    G.rantai([e - d * L * 0.03, w + d * L * 0.72 + n * tebal * 1.02, um], (tebal * 0.42, tebal * 0.36, tebal * 0.07), n=7)
    T = b.lapis(gigi_, 0.002)
    for i in range(gerigi):
        u = (i + 0.6) / gerigi
        r = tebal * (0.20 - 0.10 * u)
        q = f0 + (uf - f0) * (0.12 + 0.8 * u) + n * tebal * (0.10 + 0.18 * np.sin(u * 3.1) * -1 + 0.22)
        T.rc(q, q + n * r * 1.5, r, r * 0.35)
        q = e + (um - e) * (0.22 + 0.72 * u) - n * tebal * (0.12 - 0.40 * np.sin(u * 3.1)) * 0.6
        T.rc(q, q - n * r * 1.3, r * 0.9, r * 0.3)
    for i in range(4):                                             # benjol di punggung capit
        q = w + d * L * (0.14 + 0.11 * i) + t * tebal * 0.0 + n * tebal * (0.62 + 0.42 * np.sin((i + 0.6) / 4 * 3))
        C.rc(q, q + n * tebal * 0.32 - d * tebal * 0.12, tebal * 0.17, tebal * 0.04, k=tebal * 0.1)
    berbutir(C, 7, tebal * 0.05, 2.4 / tebal)
    berbutir(G, 8, tebal * 0.05, 2.4 / tebal)
    return e, um, uf


def kaki_selaput(b, F, ank, bola, arah, jari=3, pjg=0.17, lebar=62, r=0.020, cakar=0.05, selaput="sirip", kuku="tulang", tumit=True):
    """telapak jinjit: jari menyebar bercakar dengan selaput. arah = putaran (derajat)"""
    a, q = V(ank), V(bola)
    F.rc(a, q + V(0, r * 0.4, 0), r * 1.7, r * 1.45, k=r)
    uj, pg = [], []
    for i in range(jari):
        s = (i / (jari - 1) - 0.5) * lebar if jari > 1 else 0
        f = putar(y=arah + s) @ V(0, 0, -1)
        L = pjg * (1 - 0.18 * abs(s) / max(lebar / 2, 1) * 1.0)
        m, e = q + f * L * 0.5 + V(0, r * 0.75, 0), q + f * L + V(0, -q[1] + r * 0.62, 0)
        F.rantai([q, m, e], (r * 1.15, r * 0.92, r * 0.66), k=r * 0.7, n=5)
        uj.append(e)
        pg.append(q + f * L * 0.12)
        K = b.lapis(kuku, 0.003)
        K.rantai([e - f * r * 0.4 + V(0, r * 0.15, 0), e + f * cakar * 0.55 + V(0, r * 0.35, 0), e + f * cakar + V(0, -r * 0.5, 0)], (r * 0.6, r * 0.42, r * 0.08), n=4)
    S = b.lapis(selaput, 0.006)
    for i in range(jari - 1):
        v = (uj[i] + uj[i + 1]) / 2 * 0.62 + q * 0.38
        v[1] = r * 0.5
        segitiga(S, q, uj[i] * 0.9 + q * 0.1, v, 0.0058)
        segitiga(S, q, uj[i + 1] * 0.9 + q * 0.1, v, 0.0058)
    if tumit:
        f = putar(y=arah) @ V(0, 0, 1)
        F.rc(q, q + f * pjg * 0.35 + V(0, -q[1] + r * 0.5, 0), r * 0.9, r * 0.45, k=r * 0.6)
    F.potong(lambda P: 0.001 - P[1])
    S.potong(lambda P: -P[1])
    return uj


def ruas_tangan(w, maju, telapak, s=1.0, jari=3, pjg=0.22, sebar=26, tekuk=22, **_):
    """titik ruas yang sama dengan laut.tangan_sirip"""
    w, f = V(w), satuan(maju)
    n = satuan(V(telapak) - f * (V(telapak) @ f))
    t = np.cross(f, n)
    out = []
    for i in range(jari):
        u = (i / (jari - 1) - 0.5) * 2 if jari > 1 else 0
        a = np.radians(u * sebar)
        d = f * np.cos(a) + t * np.sin(a)
        L = pjg * s * (1 - 0.16 * abs(u))
        p0 = w + f * 0.045 * s + t * u * 0.026 * s
        p1 = p0 + d * L * 0.5
        out.append((p0, p1, p1 + (d * np.cos(np.radians(tekuk)) + n * np.sin(np.radians(tekuk))) * L * 0.5))
    return out


def tangan_sirip(b, F, w, maju, telapak, S=1, s=1.0, jari=3, pjg=0.22, sebar=26, r=0.013, cakar=0.06, tekuk=22, selaput="sirip", kuku="tulang", isi=0.55):
    """tangan laut: jari panjang berselaput, tanpa bentuk tangan manusia. kembali daftar ruas [(p0, p1, p2)] dari sisi dalam ke luar"""
    w, f = V(w), satuan(maju)
    n = satuan(V(telapak) - f * (V(telapak) @ f))
    t = np.cross(f, n)
    B = np.stack([t, n, f], 1)
    F.el(w + f * 0.03 * s, (0.034 * s, 0.021 * s, 0.05 * s), B, k=0.02 * s)
    out = ruas_tangan(w, maju, telapak, s, jari, pjg, sebar, tekuk)
    for p0, p1, p2 in out:
        F.rantai([p0, p1, p2], (r * s, r * 0.95 * s, r * 0.62 * s), k=0.010 * s, n=5)
        F.el(p1, (r * 1.12 * s,) * 3, k=0.004)
        K = b.lapis(kuku, 0.002)
        g = satuan(p2 - p1)
        K.rantai([p2 - g * r * 0.3 * s, p2 + g * cakar * 0.55 * s, p2 + (g + n * 0.7) * cakar * 0.8 * s], (r * 0.62 * s, r * 0.42 * s, r * 0.07 * s), n=4)
    if selaput:
        M = b.lapis(selaput, 0.005)
        for x, y in zip(out[:-1], out[1:]):
            v = (x[1] + y[1]) / 2 * 1.0 + ((x[2] + y[2]) / 2 - (x[1] + y[1]) / 2) * (isi * 2 - 1)
            for tr in ((x[0], y[0], x[1]), (y[0], y[1], x[1]), (x[1], y[1], v), (x[1], v, x[1] + (x[2] - x[1]) * isi), (y[1], v, y[1] + (y[2] - y[1]) * isi)):
                segitiga(M, *tr, 0.0052)
    return out


def tulang_sirip(d, T, S, b, w, ruas, cakar, r=0.009):
    """tulang untuk tangan_sirip: tangan, jari1/ruas1 (separuh pertama), jari2/ruas2"""
    w = V(w)
    pk = np.mean([q[0] for q in ruas], 0)
    f = satuan(pk - w)
    n = satuan(np.mean([q[2] - q[1] for q in ruas], 0) - f * (np.mean([q[2] - q[1] for q in ruas], 0) @ f))
    awal = len(d)
    d.append(T("tangan" + S, "hasta" + S, b, w, pk, r * 1.8, [(w, q[0]) for q in ruas]))
    h = (len(ruas) + 1) // 2
    for i, g in enumerate((ruas[:h], ruas[h:])):
        a, m, e = (np.mean([q[j] for q in g], 0) for j in range(3))
        d.append(T("jari%d%s" % (i + 1, S), "tangan" + S, b, a, m, r, [(q[0], q[1]) for q in g]))
        d.append(T("ruas%d%s" % (i + 1, S), "jari%d%s" % (i + 1, S), b, m, e, r, [(q[1], q[2] + satuan(q[2] - q[1]) * cakar) for q in g]))
    for t in d[awal:]:                # x+ = mengepal ke telapak
        t["sb"] = np.stack([np.cross(f, n), f, n], 1)
    return d


def kelopak(F, c, d, r, k=None, tebal=0.32):
    """rongga mata ikan dengan bibir kulit; bola matanya dipasang di rangka"""
    c, d = V(c), satuan(d)
    F.el(c, (r * 1.45,) * 3, k=r * 0.9)
    F.el(c + d * r * 0.95, (r * 1.02,) * 3, k=r * 0.12, op="-")
    F.tr(c + d * r * 0.62, d, r * 1.0, r * tebal * 0.75, k=r * 0.2)
    return F


# ---------------------------------------------------------------- rangka bersama
def rangka_jinjit(J, dada, kepala, puncak, rahang, kaki, r=1.0):
    """dua kaki jinjit bertubuh ikan (tanpa tangan; tangan ditambah tulang_sirip). bagian: pinggul badan kepala rahang lengan hasta paha betis"""
    from rupa_data import T
    d = [T("akar", None, "pinggul", (0, 0, 0), (0, 0.15, 0), 0.05, bobot=False),
         T("pinggul", "akar", "pinggul", J["pinggul"], J["badan"], 0.05 * r),
         T("perut", "pinggul", "badan", J["badan"], dada, 0.06 * r),
         T("dada", "perut", "badan", dada, J["kepala"], 0.055 * r),
         T("leher", "dada", "kepala", J["kepala"], kepala, 0.03 * r),
         T("kepala", "leher", "kepala", kepala, puncak, 0.014 * r)]
    if rahang:
        d.append(T("rahang", "kepala", "rahang", rahang[0], rahang[1], 0.012 * r))
    for S, x in (("L", -1), ("R", 1)):
        a = J["lengan" + S]
        d.append(T("bahu" + S, "dada", "badan", V(a[0] * 0.3, a[1], a[2]), a, 0.05 * r))
        d.append(T("lengan" + S, "bahu" + S, "lengan" + S, a, J["hasta" + S], 0.035 * r))
        d.append(T("hasta" + S, "lengan" + S, "hasta" + S, J["hasta" + S], J["pgl" + S], 0.03 * r))
        m, bl, ar, pj = kaki[S]
        f = lambda s: putar(y=ar + s) @ V(0, 0, -1)
        d.append(T("paha" + S, "pinggul", "paha" + S, J["paha" + S], J["betis" + S], 0.045 * r))
        d.append(T("betis" + S, "paha" + S, "betis" + S, J["betis" + S], m, 0.035 * r))
        d.append(T("kaki" + S, "betis" + S, "betis" + S, m, bl, 0.022 * r))
        d.append(T("ujung" + S, "kaki" + S, "betis" + S, bl, bl + f(0) * pj, 0.015 * r, [(bl, bl + f(s) * pj) for s in (-30, 0, 30)] + [(bl, bl - f(0) * pj * 0.3 - V(0, 0.02, 0))]))
    return d


def rantai_tulang(d, nama, induk, bagian, pts, r=0.02, awal=1):
    """rantai tulang nama1, nama2, ... lewat titik-titik"""
    from rupa_data import T
    n = len(pts) - 1
    for i in range(n):
        nm = "%s%d" % (nama, awal + i)
        d.append(T(nm, induk if i == 0 else "%s%d" % (nama, awal + i - 1), bagian, pts[i], pts[i + 1], r))
    return d


def rangka_enam(badan, dada, leher, kepala, puncak, kaki, rahang=None, r=1.0, bagian_leher="kepala", bagian_dada="dada", seg_badan=None, seg_dada=None, seg_kepala=None):
    """tubuh berkaki enam: badan -> dada -> leher -> kepala. kaki = [(pangkal, lutut, siku, ujung)] x 6 (1-3 kiri depan ke belakang, 4-6 kanan)"""
    from rupa_data import T
    d = [T("akar", None, "badan", (0, 0, 0), (0, 0.15, 0), 0.05, bobot=False),
         T("badan", "akar", "badan", badan[0], badan[1], 0.06 * r, seg_badan),
         T("dada", "badan", bagian_dada, dada, leher, 0.05 * r, seg_dada),
         T("leher", "dada", bagian_leher, leher, kepala, 0.035 * r),
         T("kepala", "leher", "kepala", kepala, puncak, 0.020 * r, seg_kepala)]
    if rahang:
        d.append(T("rahang", "kepala", "rahang", rahang[0], rahang[1], 0.012 * r))
    for i, (a, l, s, u) in enumerate(kaki):
        n = str(i + 1)
        d.append(T("kaki" + n, "badan", "kaki" + n, a, l, 0.018 * r))
        d.append(T("betis" + n, "kaki" + n, "kaki" + n, l, u, 0.014 * r, [(l, s), (s, u)]))
    return d
