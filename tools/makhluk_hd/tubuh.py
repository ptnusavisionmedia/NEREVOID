"""Potongan tubuh yang dipakai bersama: anggota badan berbaju, tangan, kaki bersepatu, kepala, karang, teritip."""
import numpy as np
from medan import V, satuan, basis, putar, lengkung, derau, fbm, punggung, halus

MAKHLUK = {}


class Bagian:
    def __init__(self, nama, induk, sendi, fn, bobot=1.0, h=None, bahan="bahan"):
        self.nama, self.induk, self.sendi, self.fn, self.bobot, self.h, self.bahan = nama, induk, V(sendi), fn, bobot, h, bahan


def makhluk(nama, tinggi, batas, tekstur=2048, h=0.004, jarak=3.0, pita=0.03, ulur=0.02):
    def f(fn):
        MAKHLUK[nama] = dict(tinggi=tinggi, batas=batas, tekstur=tekstur, h=h, jarak=jarak, pita=pita, ulur=ulur, fn=fn)
        return fn
    return f


# ---------------------------------------------------------------- pola permukaan
def lipat(ax, f_al, f_te, amp, benih=0, liuk=0.35):
    """lipatan kain melintang sumbu ax"""
    B = basis(ax, (0.13, 0.2, 1))

    def f(P):
        u, v, t = (P[0] * B[0, i] + P[1] * B[1, i] + P[2] * B[2, i] for i in range(3))
        w = fbm(P, 9, 2, benih + 40) - 0.5
        q = (u * f_te, v * f_te, (t + w * liuk * 0.2) * f_al)
        return amp * (punggung(q, 1.0, 3, benih) - 0.42)
    return f


def robek(ambang, skala, benih, daerah=None, lereng=0.05):
    """lubang kain di tempat derau tinggi; daerah(P) 0..1 menguatkan"""
    def f(P):
        n = fbm(P, skala, 4, benih, 0.55)
        if daerah is not None:
            n = n * daerah(P)
        return (n - ambang) * lereng
    return f


def compang(y0, amp, skala, benih, atas=False):
    """tepi bawah (atau atas) compang-camping"""
    def f(P):
        e = y0 + amp * (fbm((P[0], P[1] * 0.15, P[2]), skala, 3, benih) - 0.5) * 2
        return (P[1] - e) if atas else (e - P[1])
    return f


def pita(n, c, lebar):
    n = satuan(n)
    return lambda P: np.abs(P[0] * n[0] + P[1] * n[1] + P[2] * n[2] - c) - lebar / 2


def dekat(c, r0, r1):
    c = V(c)
    return lambda P: 1 - halus(np.sqrt((P[0] - c[0]) ** 2 + (P[1] - c[1]) ** 2 + (P[2] - c[2]) ** 2), r0, r1)


def bintik(P, benih=3):
    return halus(fbm(P, 9, 4, benih), 0.52, 0.68)


# ---------------------------------------------------------------- menempel di permukaan
def tempel(F, p, arah, jauh=0.25):
    """titik permukaan dan normalnya bila datang dari p + arah menuju p - arah"""
    p, arah = V(p), satuan(arah)
    pb = F.pb
    if pb.ukur:
        pb.catat(p - 0.02, p + 0.02)
        return p, arah
    s = np.arange(jauh, -jauh, -pb.h * 0.7)
    q = p + s[:, None] * arah
    i = np.clip(np.round((q - pb.lo) / pb.h).astype(int), 1, pb.dim - 2)
    d = F.D[i[:, 0], i[:, 1], i[:, 2]]
    k = np.nonzero(d < 0)[0]
    if not len(k):
        return None, arah
    a, b, c = i[k[0]]
    g = V(F.D[a + 1, b, c] - F.D[a - 1, b, c], F.D[a, b + 1, c] - F.D[a, b - 1, c], F.D[a, b, c + 1] - F.D[a, b, c - 1])
    return q[k[0]], satuan(g) if np.abs(g).max() < 1 else arah


def taburan(F, rng, pusat, arah, radius, n, jauh=0.25):
    B = basis(arah, (0.1, 1, 0.2))
    out = []
    for _ in range(n):
        a, r = rng.random() * 6.283, radius * np.sqrt(rng.random())
        p, nn = tempel(F, V(pusat) + (B[:, 0] * np.cos(a) + B[:, 1] * np.sin(a)) * r, arah, jauh)
        if p is not None:
            out.append((p, nn, r / radius))
    return out


def tumbuh_karang(F, rng, akar, panjang, jari, tingkat=2, naik=0.5, sebar=0.55, runcing=0.45):
    """koloni bercabang; tanda m = 1 di ujung"""
    ujung = []

    def cabang(p, d, L, r, t):
        d2 = satuan(d + rng.normal(0, 0.3, 3) + V(0, naik * 0.3, 0))
        q = p + d * L * 0.5
        e = q + d2 * L * 0.5
        F.rc(p, q, r, r * 0.86, k=r * 0.8)
        F.rc(q, e, r * 0.86, r * (runcing if t == 0 else 0.7), k=r * 0.5)
        if t == 0:
            F.el(e, (r * 0.62,) * 3, k=r * 0.4)
            ujung.append(e)
            return
        for _ in range(2 if rng.random() < 0.65 else 3):
            cabang(e, satuan(d2 + rng.normal(0, sebar, 3) + V(0, naik * 0.35, 0)), L * rng.uniform(0.6, 0.85), r * 0.78, t - 1)
    for p, n, w in akar:
        s = rng.uniform(0.75, 1.15) * (1.1 - 0.5 * w)
        F.el(p, (jari * 1.7, jari * 1.7, jari * 1.7), k=jari)
        cabang(p - n * jari * 0.5, satuan(n + V(0, naik, 0)), panjang * s, jari * s, tingkat)
    U = np.array(ujung) if ujung else np.zeros((1, 3))

    def m(P):
        d = np.full(len(P[0]), 1e9, np.float32)
        for u in U:
            d = np.minimum(d, (P[0] - u[0]) ** 2 + (P[1] - u[1]) ** 2 + (P[2] - u[2]) ** 2)
        return np.clip(1 - np.sqrt(d) / (panjang * 0.75), 0, 1) ** 1.3
    F.tanda(m)
    return F


def teritip(F, rng, titik, r0, r1):
    """kerucut berlubang seperti teritip"""
    for p, n, _ in titik:
        r = rng.uniform(r0, r1)
        n = satuan(n + rng.normal(0, 0.18, 3))
        F.rc(p - n * r * 0.4, p + n * r * 0.95, r, r * 0.52, k=r * 0.25)
        F.el(p + n * r * 1.45, (r * 0.36,) * 3, k=r * 0.1, op="-")
        F.el(p + n * r * 1.15, (r * 0.3,) * 3, k=r * 0.1, op="-")
    F.riak(lambda P: 0.0012 * punggung(P, 260, 2, 9))
    return F


def selubung(F, rng, titik, r, k=None):
    """kerak tipis yang menyatukan pangkal karang dengan tubuh"""
    for p, n, w in titik:
        a = r * rng.uniform(0.6, 1.2) * (1.15 - 0.6 * w)
        F.el(p, (a, a * 0.42, a), basis(np.cross(n, (0.3, 0.2, 1)), n), k=k or r * 0.7)
    return F


# ---------------------------------------------------------------- tangan dan kaki
def tangan(F, w, maju, telapak, s=1.0, tekuk=0.5, sisi=1, cakar=0.0, jari=4, k=0.007, pjg=1.0, buka=0.0):
    """w = pergelangan, maju = arah jari, telapak = arah muka telapak, sisi = +1/-1 letak ibu jari"""
    w = V(w)
    f = satuan(maju)
    n = satuan(V(telapak) - f * np.dot(telapak, f))
    t = np.cross(f, n) * sisi          # ke arah ibu jari
    B = np.stack([t, n, f], 1)
    F.el(w + f * 0.05 * s, (0.041 * s, 0.017 * s, 0.056 * s), B, k=0.018 * s)
    F.rc(w - f * 0.01 * s, w + f * 0.03 * s, 0.025 * s, 0.023 * s, k=0.02 * s)
    ujung = []
    lebar = 0.066 * s
    for i in range(jari):
        u = (0.5 - i / (jari - 1)) if jari > 1 else 0
        p = w + f * (0.094 - abs(u - 0.12) * 0.02) * s + t * u * lebar
        d = satuan(f + t * u * (0.25 + buka))
        L = V(0.044, 0.028, 0.022) * s * pjg * (1 - abs(u - 0.1) * 0.34)
        r = 0.0092 * s
        F.el(p - n * 0.004 * s, (0.0105 * s,) * 3, k=k)
        a = 0.0
        tk = tekuk * (0.85 + 0.3 * ((i * 7) % 3) / 2)
        for j in range(3):
            a += tk * (0.6, 0.9, 0.7)[j]
            dd = satuan(d * np.cos(a) + n * np.sin(a))
            q = p + dd * L[j]
            F.rc(p, q, r, r * 0.88, k=k * 0.6)
            F.el(q, (r * 0.98,) * 3, k=k * 0.4)
            p, r = q, r * 0.88
        ujung.append((p, dd, r))
    # ibu jari
    p = w + f * 0.03 * s + t * 0.03 * s
    d = satuan(f * 0.75 + t * 0.7 + n * 0.35)
    r = 0.0115 * s
    for j, L in enumerate((0.036, 0.028, 0.022)):
        q = p + d * L * s * pjg
        F.rc(p, q, r, r * 0.88, k=k)
        p, r = q, r * 0.88
        d = satuan(d + n * 0.3 * tekuk + f * 0.25)
    ujung.append((p, d, r))
    return ujung


def cakaran(F, ujung, L, n=None):
    for p, d, r in ujung:
        q = p + d * L * 0.55
        e = q + satuan(d + (V(n) * 0.6 if n is not None else 0)) * L * 0.5
        F.rc(p - d * r * 0.4, q, r * 0.95, r * 0.6, k=0.002)
        F.rc(q, e, r * 0.6, r * 0.12, k=0.002)
    return F


def sepatu_bot(b, ank, arah=0.0, s=1.0, tinggi=0.14, bahan="sepatu", sol="karet"):
    """sepatu bot kerja; ank = mata kaki, arah = putaran ujung kaki (derajat)"""
    R = putar(y=arah)
    f = R @ V(0, 0, -1)
    x = R @ V(1, 0, 0)
    a = V(ank)
    lt = V(a[0], 0, a[2])
    F = b.lapis(bahan, 0.02 * s)
    F.rc(a + V(0, tinggi, 0.004), a + V(0, 0.0, 0.005), 0.057 * s, 0.05 * s)
    F.el(lt - f * 0.05 * s + V(0, 0.05 * s, 0), (0.043 * s, 0.047 * s, 0.05 * s), k=0.03 * s)
    F.rc(lt + V(0, 0.062 * s, 0) + f * 0.0, lt + f * 0.115 * s + V(0, 0.043 * s, 0), 0.048 * s, 0.043 * s, k=0.03 * s, pipih=(x, 1.02))
    F.el(lt + f * 0.14 * s + V(0, 0.04 * s, 0), (0.049 * s, 0.037 * s, 0.056 * s), np.stack([x, V(0, 1, 0), f], 1), k=0.02 * s)
    F.riak(lambda P: lipat((0, 1, 0), 34, 9, 0.007 * s, 5)(P) * halus(P[1], 0.06 * s, 0.11 * s), detail=False)
    F.potong(lambda P: 0.014 - P[1])
    F.tr(a + V(0, tinggi - 0.002, 0.003), (0, 1, 0), 0.054 * s, 0.008 * s, k=0.006)
    S = b.lapis(sol)
    S.salin(F, 0.006 * s, lambda P: P[1] - 0.034 * s)
    S.potong(lambda P: -P[1] + 0.0)
    S.riak(lambda P: -0.006 * (np.sin((P[0] * f[0] + P[2] * f[2]) * 330) > 0.2) * (P[1] < 0.012))
    T = b.lapis("tali")
    T.salin(F, 0.004, lambda P: np.maximum(np.maximum(np.abs(((P[1] - 0.075 * s) % (0.02 * s)) - 0.01 * s) - 0.0035 * s, np.abs(P[1] - 0.115 * s) - 0.05 * s),
                                           np.abs((P[0] - a[0]) * x[0] + (P[2] - a[2]) * x[2]) - 0.024 * s))
    T.potong(lambda P: 0.03 * s + ((P[0] - a[0]) * -f[0] + (P[2] - a[2]) * -f[2]))
    return F


# ---------------------------------------------------------------- kepala manusia
def kepala_manusia(b, c, R, kulit, s=1.0, mulut=0.6, kurus=0.5, benih=1, telinga=(1, 1), leher=None, mata_hx="mata"):
    """c = tengah kepala setinggi mata, R = arah. Kembali: (medan kulit, fungsi titik lokal -> dunia, fungsi dunia -> lokal)"""
    c = V(c)

    def T(*p):
        return c + R @ (V(*p) * s)

    def L(P):
        q = [P[i] - c[i] for i in range(3)]
        return tuple((q[0] * R[0, j] + q[1] * R[1, j] + q[2] * R[2, j]) / s for j in range(3))

    F = b.lapis(kulit, 0.02 * s)
    F.el(T(0, 0.04, 0.018), V(0.076, 0.083, 0.097) * s, R)
    F.el(T(0, 0.045, -0.035), V(0.064, 0.062, 0.055) * s, R, k=0.03 * s)
    F.rc(T(0, -0.005, -0.045), T(0, -0.075, -0.052), 0.05 * s, 0.033 * s, k=0.025 * s)
    buka = 0.022 * mulut
    for x in (-1, 1):
        F.rc(T(x * 0.06, -0.03, 0.008), T(x * 0.05, -0.08 - buka * 0.6, -0.012), 0.017 * s, 0.014 * s, k=0.022 * s)
        F.rc(T(x * 0.05, -0.08 - buka * 0.6, -0.012), T(x * 0.014, -0.106 - buka, -0.072), 0.014 * s, 0.0145 * s, k=0.022 * s)
        F.el(T(x * 0.05, -0.02, -0.058), V(0.021, 0.0125, 0.027) * s, R @ putar(y=x * 28), k=0.018 * s)
        F.rc(T(x * 0.012, 0.025, -0.088), T(x * 0.054, 0.021, -0.062), 0.0115 * s, 0.0125 * s, k=0.016 * s)
        # pipi dan pelipis cekung
        F.el(T(x * 0.066, -0.055, -0.05), V(0.02, 0.026, 0.026) * s * (0.8 + 0.5 * kurus), R, k=0.022 * s, op="-")
        F.el(T(x * 0.085, 0.03, -0.045), V(0.014, 0.026, 0.026) * s, R, k=0.02 * s, op="-")
        F.el(T(x * 0.0315, -0.001, -0.094), V(0.0215, 0.0155, 0.021) * s, R @ putar(z=x * -8), k=0.012 * s, op="-")
    F.rc(T(0, 0.012, -0.09), T(0, -0.026, -0.109), 0.0085 * s, 0.0115 * s, k=0.012 * s)
    for x in (-1, 1):
        F.el(T(x * 0.0125, -0.031, -0.1), V(0.0085, 0.0075, 0.0095) * s, R, k=0.007 * s)
        F.el(T(x * 0.0065, -0.039, -0.106), V(0.0035, 0.004, 0.005) * s, R, k=0.003 * s, op="-")
    # mulut menganga
    ym = -0.06 - buka * 0.55
    F.el(T(0, ym, -0.081), V(0.037, 0.016 + buka * 0.8, 0.027) * s, R, k=0.016 * s)
    F.el(T(0, ym + buka * 0.25, -0.1), V(0.0285, 0.0035 + buka * 0.62, 0.036) * s, R, k=0.005 * s, op="-")
    F.el(T(0, ym - buka * 0.35, -0.1), V(0.0215, 0.003 + buka * 0.72, 0.034) * s, R, k=0.007 * s, op="-")
    # kelopak
    for x in (-1, 1):
        F.el(T(x * 0.0315, 0.0005, -0.0745), V(0.0148, 0.0135, 0.0138) * s, R, k=0.004 * s)
        F.el(T(x * 0.0315, -0.0015, -0.0885), V(0.0125, 0.0052, 0.0085) * s, R @ putar(z=x * -10), k=0.002 * s, op="-")
    for x, ada in zip((-1, 1), telinga):
        if ada:
            Re = R @ putar(y=x * -22, z=x * -8)
            F.el(T(x * 0.081, -0.006, 0.012), V(0.0065, 0.031, 0.018) * s, Re, k=0.007 * s)
            F.el(T(x * 0.088, -0.003, 0.008), V(0.006, 0.02, 0.0105) * s, Re, k=0.005 * s, op="-")
    if leher is not None:
        nb = V(leher)
        F.rc(nb, T(0, -0.045, 0.03), 0.062 * s, 0.05 * s, k=0.03 * s)
        for x in (-1, 1):       # urat leher
            F.rc(nb + V(x * 0.028, 0.0, -0.035) * s, T(x * 0.058, -0.04, 0.018), 0.013 * s, 0.012 * s, k=0.014 * s)
        F.rc(nb + V(0, 0.01, -0.052) * s, T(0, -0.1 - buka * 0.4, -0.02), 0.014 * s, 0.016 * s, k=0.02 * s)
    F.riak(lambda P: 0.0045 * s * (fbm(L(P), 38, 3, benih) - 0.5), detail=False)

    def keriput(P):
        q = L(P)
        g = punggung((q[0] * 0.5, q[1] * 1.6, q[2] * 0.6), 62, 3, benih + 5) - 0.4
        dahi = halus(q[1], 0.03, 0.06) + 1 - halus(q[1], -0.04, -0.01)
        pori = (fbm(q, 420, 2, benih) - 0.5) * 0.0007
        return s * (0.0016 * g * (0.35 + 0.65 * np.clip(dahi, 0, 1)) + pori)
    F.riak(keriput)

    def gelap(P):
        q = L(P)
        o = np.zeros(len(P[0]), np.float32)
        for x in (-1, 1):
            d = np.sqrt(((q[0] - x * 0.0315) / 1.25) ** 2 + (q[1] + 0.001) ** 2 + (q[2] + 0.088) ** 2)
            o = np.maximum(o, 0.85 * (1 - halus(d, 0.012, 0.033)))
        d = np.sqrt((q[0] / 1.3) ** 2 + (q[1] - ym) ** 2 + (q[2] + 0.092) ** 2)
        o = np.maximum(o, 1.0 * (1 - halus(d, 0.016 + buka * 0.5, 0.036 + buka)))
        bawah = (1 - halus(np.abs(q[0]) + 0.02 * fbm(P, 60, 2, 3), 0.018, 0.034)) * halus(-q[1], 0.05, 0.075) * (q[2] < -0.03) * 0.75
        return np.clip(np.maximum(o, bawah) * (0.75 + 0.5 * fbm(P, 45, 3, 2)), 0, 1)
    F.tanda(gelap)
    G = b.lapis("gigi", 0.0008)
    for i in range(-4, 5):
        x = i * 0.0056
        z = -0.0965 + 14 * x * x
        for y, a in ((ym + 0.006 + buka * 0.70, -1), (ym - 0.004 - buka * 0.92, 1)):
            if (i * 5 + a + benih) % 6 == 0:
                continue
            xx = x * (1 if a < 0 else 0.8)
            pj = 0.0052 + 0.0012 * ((i * 3 + benih) % 3)
            G.rc(T(xx, y - a * 0.003, z + 0.002), T(xx * 1.03, y + a * pj, z), 0.0036 * s, 0.0022 * s)
    M = b.lapis(mata_hx)
    for x in (-1, 1):
        M.el(T(x * 0.0315, -0.0005, -0.0745), V(0.0128, 0.0125, 0.0128) * s, R)
    D = b.lapis("rambut")            # rongga mulut gelap
    D.el(T(0, ym, -0.055), V(0.026, 0.012 + buka, 0.02) * s, R)
    return F, T, L


# ---------------------------------------------------------------- kaki telanjang
def kaki_telanjang(F, ank, arah=0.0, s=1.0, jari=5, pjg=1.0, cakar=0.0, lebar=1.0, k=0.012):
    """telapak kaki berjari; ank = mata kaki. kembali daftar ujung (titik, arah, jari-jari)"""
    R = putar(y=arah)
    f, x = R @ V(0, 0, -1), R @ V(1, 0, 0)
    a = V(ank)
    lt = V(a[0], 0, a[2])
    sisi = np.sign(a[0]) or 1
    F.el(lt - f * 0.035 * s + V(0, 0.032 * s, 0), (0.032 * s, 0.034 * s, 0.040 * s), k=0.03 * s)
    F.rc(a, lt - f * 0.015 * s + V(0, 0.045 * s, 0), 0.034 * s, 0.036 * s, k=0.03 * s)
    F.rc(lt + V(0, 0.055 * s, 0) + f * 0.01 * s, lt + f * 0.115 * s + V(0, 0.026 * s, 0), 0.036 * s, 0.026 * s, k=0.03 * s, pipih=(x, 1.25 * lebar))
    for q in (-1, 1):
        F.el(a + x * q * 0.024 * s + V(0, 0.002, 0.004), (0.014 * s,) * 3, k=0.014 * s)
    uj = []
    for i in range(jari):
        u = i / max(jari - 1, 1) - 0.5                        # -0.5 = ibu jari (sisi dalam)
        o = x * u * sisi * 0.078 * s * lebar
        p = lt + f * (0.128 - 0.022 * (u + 0.5)) * s + o + V(0, 0.018 * s, 0)
        d = satuan(f + x * u * sisi * 0.45 * lebar)
        r = (0.0145 if i == 0 else 0.0105) * s
        L = (0.040 - 0.006 * i * 0.6) * s * pjg
        q = p + d * L * 0.55 + V(0, 0.010 * s, 0)
        e = q + d * L * 0.55 + V(0, -0.013 * s, 0)
        F.rc(lt + f * 0.09 * s + o * 0.7 + V(0, 0.026 * s, 0), p, r * 1.15, r * 1.1, k=k)
        F.rc(p, q, r, r * 0.95, k=k * 0.6)
        F.rc(q, e, r * 0.95, r * 0.8, k=k * 0.5)
        uj.append((e, satuan(d + V(0, -0.35, 0)), r * 0.8))
    F.potong(lambda P: 0.0 - P[1])
    return uj


def duri(F, p, arah, L, r, liuk=(0, 0, 0), k=0.01, n=4, pipih=None):
    """duri melengkung"""
    p, a, l = V(p), satuan(arah), V(liuk)
    return F.rantai([p - a * r * 0.4, p + a * L * 0.5 + l * 0.4, p + a * L + l], (r, r * 0.65, r * 0.12), k=k, n=n, pipih=pipih)
