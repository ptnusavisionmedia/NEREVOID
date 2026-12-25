"""Awak Gema: tiga awak stasiun yang terpapar. a = operator berwearpak, b = teknisi kekar berompi, c = petugas medis kurus berjas."""
import numpy as np
from medan import V, satuan, basis, putar, fbm, derau, punggung, halus
from tubuh import (makhluk, Bagian, lipat, robek, compang, pita, dekat, tempel, taburan, tumbuh_karang, teritip, selubung, tangan,
                   sepatu_bot, kepala_manusia)


def rangka(g=1.0, bungkuk=0.0, tangan_l=(0, 0), tangan_r=(0, 0)):
    """titik sendi; g = lebar badan. tangan_* = (maju siku, maju tangan)"""
    J = {"pinggul": V(0, 0.93, 0.03), "badan": V(0, 1.03, 0.03), "kepala": V(0, 1.468 - bungkuk * 0.012, -0.075 - bungkuk * 0.055)}
    for s, x, tg in (("L", -1, tangan_l), ("R", 1, tangan_r)):
        J["lengan" + s] = V(x * 0.178 * g, 1.392 - (0.018 if x < 0 else 0), -0.02 - bungkuk * 0.03)
        J["hasta" + s] = V(x * 0.242 * g, 1.115, 0.012 - tg[0] - bungkuk * 0.02)
        J["pgl" + s] = V(x * 0.236 * g, 0.885, -0.085 - tg[1] - bungkuk * 0.03)
        J["paha" + s] = V(x * 0.093 * g, 0.89, 0.03)
        J["betis" + s] = V(x * 0.112 * g, 0.492, -0.022 - (0.012 if x < 0 else 0))
        J["mata" + s] = V(x * 0.118 * g, 0.088, 0.045)
    return J


def torso(F, J, g, perut=0.0, dada=0.0, bungkuk=0.0):
    F.el((0, 1.045, 0.028), (0.142 * g, 0.105, 0.108 * g), k=0.05)
    F.el((0, 1.14, 0.0 - perut * 0.03), (0.135 * g + perut * 0.02, 0.13, 0.098 * g + perut * 0.035), k=0.06)
    F.el((0, 1.285, -0.005 - bungkuk * 0.012), (0.152 * g, 0.15, 0.108 * g + dada * 0.02), putar(x=-14 - bungkuk * 5), k=0.05)
    F.el((0, 1.385, 0.045 - bungkuk * 0.012), (0.135 * g, 0.085, 0.078 * g), putar(x=-25), k=0.05)
    a, b = J["lenganL"], J["lenganR"]
    F.rc(a + V(0.02, 0.012, 0.012), V(0, 1.425, 0.012), 0.056 * g, 0.066, k=0.05)
    F.rc(b + V(-0.02, 0.012, 0.012), V(0, 1.425, 0.012), 0.056 * g, 0.066, k=0.05)
    F.rc((0, 1.40, 0.01), J["kepala"] + V(0, 0.012, 0), 0.075, 0.062, k=0.05)
    for x in (-1, 1):
        F.el((x * 0.07 * g, 1.315, -0.092 - dada * 0.012), (0.066 * g, 0.045, 0.03), putar(x=-14), k=0.03)
        F.el((x * 0.075 * g, 1.345, 0.085), (0.06 * g, 0.075, 0.03), putar(x=-22, z=x * 12), k=0.03)
    for i in range(7):             # ruas tulang belakang
        y = 1.12 + i * 0.05
        F.el((0, y, 0.108 + 0.018 * np.sin((y - 1.1) * 8) + (0.012 if y > 1.3 else 0)), (0.012, 0.016, 0.012), k=0.014)


def lengan_atas(b, J, s, kulit, baju, g, benih, robekan=0.62, gulung=None, jari2=(0.057, 0.047)):
    a, e = J["lengan" + s], J["hasta" + s]
    F = b.lapis(kulit, 0.025)
    F.rc(a, e, jari2[0] * g, jari2[1] * g * 0.94)
    F.el(a + (e - a) * 0.12, (0.06 * g, 0.075 * g, 0.062 * g), k=0.03)
    F.otot(a + (e - a) * 0.2 + V(0, 0, -0.018), e + V(0, 0, -0.008), 0.042 * g)
    F.otot(a + (e - a) * 0.15 + V(0, 0, 0.02), e + V(0, 0, 0.012), 0.043 * g)
    if baju:
        C = b.lapis(baju)
        C.salin(F, 0.0125)
        C.riak(lipat(e - a, 15, 5, 0.026, benih), detail=False)
        C.riak(lipat(e - a, 42, 13, 0.006, benih + 3))
        if gulung is not None:
            y = a[1] + (e[1] - a[1]) * gulung
            C.potong(compang(y, 0.022, 26, benih))
        if robekan:
            C.potong(robek(robekan, 10, benih))
    return F


def hasta(b, J, s, kulit, baju, g, benih, telapak, maju=None, gulung=0.8, robekan=0.62, sarung=None, tekuk=0.55, buka=0.1):
    e, w = J["hasta" + s], J["pgl" + s]
    x = 1 if s == "R" else -1
    d = satuan(w - e)
    F = b.lapis(kulit, 0.02)
    F.rc(e, w, 0.0455 * g, 0.027 * g)
    F.otot(e + d * 0.0 + V(x * 0.012, 0, 0), e + d * 0.19, 0.045 * g, k=0.025, puncak=0.35)
    F.el(w + V(x * 0.012, 0.004, 0.012), (0.012, 0.013, 0.012), k=0.012)
    mj = satuan(d + V(0, -0.35, 0)) if maju is None else satuan(maju)
    T = b.lapis(sarung, 0.018) if sarung else F
    uj = tangan(T, w, mj, telapak, (1.12 if sarung else 1.03) * g, tekuk, sisi=x, k=0.008, pjg=1.12, buka=buka)
    F.riak(lambda P: 0.0022 * (punggung(P, 45, 3, benih) - 0.4))
    F.riak(lambda P: 0.0016 * (punggung((P[0], P[1] * 2, P[2]), 130, 2, benih + 1) - 0.4))
    if sarung:
        T.rc(e + (w - e) * 0.72, w, 0.05 * g, 0.036 * g, k=0.012)
        T.riak(lipat(d, 40, 14, 0.006, benih))
        T.tanda(lambda P: 0.6 * halus(fbm(P, 22, 4, benih), 0.45, 0.65))
    else:
        U = b.lapis("rambut")
        for p, dd, r in uj:        # kuku menghitam
            U.el(p + dd * r * 0.75 - V(0, 0, 0), (r * 0.8, r * 0.8, r * 1.5), basis(dd), k=0)
        F.tanda(lambda P: 0.7 * (1 - halus((P[0] - w[0]) * mj[0] * -1 + (P[1] - w[1]) * mj[1] * -1 + (P[2] - w[2]) * mj[2] * -1, -0.18, -0.06))
                + 0.35 * halus(fbm(P, 18, 4, benih + 2), 0.55, 0.7))
    if baju:
        C = b.lapis(baju)
        C.salin(F, 0.0085)
        C.riak(lipat(d, 19, 6, 0.017, benih + 11), detail=False)
        C.riak(lipat(d, 46, 13, 0.006, benih + 13))
        yy = e[1] + (w[1] - e[1]) * gulung
        C.potong(compang(yy, 0.02, 30, benih + 2))
        if robekan:
            C.potong(robek(robekan, 11, benih + 6))
    return F


def paha(b, J, s, kulit, celana, g, benih, robekan=0.64, lutut=None):
    a, e = J["paha" + s], J["betis" + s]
    F = b.lapis(kulit, 0.03)
    F.rc(a, e, 0.079 * g, 0.054 * g)
    F.otot(a + V(0, -0.02, -0.02), e + V(0, 0.05, -0.012), 0.066 * g)
    C = b.lapis(celana)
    C.salin(F, 0.012)
    C.riak(lipat(e - a, 11, 4.5, 0.021, benih), detail=False)
    C.riak(lipat(e - a, 34, 9, 0.008, benih + 3))
    if robekan:
        C.potong(robek(robekan, 8, benih))
    if lutut:
        K = b.lapis(lutut)
        K.el(e + V(0, 0.004, -0.044 * g), (0.05 * g, 0.066, 0.03), k=0)
        K.riak(lambda P: -0.004 * (np.abs(((P[1] - e[1]) / 0.026) % 1 - 0.5) < 0.09))
    else:                    # tambalan lutut
        K = b.lapis(celana)
        K.salin(C, 0.005, lambda P: np.maximum(np.maximum(np.abs(P[1] - e[1] - 0.05) - 0.06, np.abs(P[0] - e[0]) - 0.05), P[2] - e[2] + 0.01))
        K.potong(robek(0.6, 14, benih + 8))
    return F, C


def betis(b, J, s, kulit, celana, g, benih, bawah=0.17, robekan=0.62, putar_kaki=0.0, bot="sepatu", sol="karet", sbot=1.0):
    e, m = J["betis" + s], J["mata" + s]
    F = b.lapis(kulit, 0.025)
    F.rc(e, m, 0.053 * g, 0.036 * g)
    F.otot(e + V(0, -0.02, 0.018), m + V(0, 0.12, 0.012), 0.05 * g, puncak=0.35)
    C = b.lapis(celana)
    C.salin(F, 0.0125)
    C.riak(lipat(m - e, 12, 5, 0.022, benih), detail=False)
    C.riak(lipat(m - e, 36, 10, 0.008, benih + 3))
    C.potong(compang(bawah, 0.03, 26, benih))
    if robekan:
        C.potong(robek(robekan, 9, benih + 1))
    C.tanda(lambda P: 0.75 * (1 - halus(P[1], 0.14, 0.36)))
    sepatu_bot(b, m, putar_kaki, sbot, 0.12, bot, sol)
    return F, C


def pinggul(b, J, kulit, celana, g, benih, sabuk=True):
    F = b.lapis(celana, 0.045)
    F.el((0, 0.955, 0.03), (0.146 * g, 0.092, 0.108 * g))
    for s, x in (("L", -1), ("R", 1)):
        F.el(J["paha" + s] + V(0, 0.01, 0), (0.084 * g, 0.088, 0.088 * g))
        F.el(J["paha" + s] + V(0, 0.02, 0.05), (0.075 * g, 0.085, 0.06 * g))
    F.el((0, 1.03, 0.028), (0.135 * g, 0.04, 0.102 * g))
    F.riak(lipat((0, 1, 0.2), 12, 6, 0.016, benih), detail=False)
    F.riak(lipat((0.3, 1, 0), 34, 11, 0.007, benih + 2))
    F.tanda(lambda P: 0.45 * halus(fbm(P, 12, 4, benih), 0.45, 0.65))
    if sabuk:
        S = b.lapis("tali")
        S.salin(F, 0.012, pita((0, 1, 0.06), 1.012, 0.036))
        S = b.lapis("baja:tua")
        S.kt((0.0, 1.012, -0.092 * g), (0.05, 0.04, 0.03), 0.004)
        S.kt((0.0, 1.012, -0.108 * g), (0.032, 0.022, 0.03), 0.003, op="-")
    return F


def susun(J, fn, bobot=None):
    """sebelas bagian humanoid sesuai kontrak"""
    w = dict(pinggul=0.8, badan=1.9, kepala=2.4, lengan=0.62, hasta=1.15, paha=0.62, betis=0.95)
    w.update(bobot or {})
    d = [Bagian("pinggul", None, J["pinggul"], fn["pinggul"], w["pinggul"]),
         Bagian("badan", "pinggul", J["badan"], fn["badan"], w["badan"]),
         Bagian("kepala", "badan", J["kepala"], fn["kepala"], w["kepala"], h=fn.get("h_kepala", 0.0026))]
    for s in "LR":
        d += [Bagian("lengan" + s, "badan", J["lengan" + s], fn["lengan" + s], w["lengan"]),
              Bagian("hasta" + s, "lengan" + s, J["hasta" + s], fn["hasta" + s], w["hasta"], h=fn.get("h_hasta", 0.0028)),
              Bagian("paha" + s, "pinggul", J["paha" + s], fn["paha" + s], w["paha"]),
              Bagian("betis" + s, "paha" + s, J["betis" + s], fn["betis" + s], w["betis"])]
    return d


def baju_badan(b, F, bahan, benih, robekan=0.63, tebal=0.0165):
    C = b.lapis(bahan)
    C.salin(F, tebal)
    C.riak(lipat((0.25, 1, 0.1), 8, 4, 0.03, benih), detail=False)
    C.riak(lipat((-0.5, 1, 0.2), 22, 8, 0.013, benih + 4))
    C.riak(lipat((0.6, 1, -0.2), 46, 14, 0.005, benih + 7))
    if robekan:
        C.potong(robek(robekan, 7.5, benih))
    return C


def rambut_lepek(b, F, T, L, bahan, s, benih, garis=0.052, panjang=0.0, n=0, tebal=0.0065, botak=None):
    """rambut basah menempel di tengkorak, dengan gumpalan terjurai"""
    H = b.lapis(bahan, 0.006)

    def daerah(P):
        q = L(P)
        g = garis + 0.02 * (fbm(P, 40, 2, benih) - 0.5) - 1.15 * np.clip(q[2] + 0.05, 0, 0.08)
        d = (g - q[1]) * 0.6
        if botak is not None:
            d = np.maximum(d, botak(q, P))
        return d
    H.salin(F, tebal * s, daerah)

    def helai(P):
        q = L(P)
        a = np.arctan2(q[0], q[2] + 0.02)
        return 0.006 * s * (punggung((a * 9 + 3 * derau(P, 25, 3), q[1] * 5, q[2] * 5), 1.0, 3, benih) - 0.45)
    H.riak(helai, detail=False)
    rng = np.random.default_rng(benih)
    for i in range(n):
        a = rng.uniform(-2.25, 2.25)          # 0 = belakang
        r = V(np.sin(a) * 0.081, 0.018 + 0.02 * (abs(a) > 1.6), 0.018 + np.cos(a) * 0.098)
        pj = panjang * rng.uniform(0.55, 1.15)
        lk = rng.normal(0, 0.012, 3)
        pts = [T(*(r * V(0.93, 1, 0.93) + V(0, 0.03, 0))), T(*r), T(*(r * V(1.08, 1, 1.06) + V(0, -pj * 0.45, 0) + lk)),
               T(*(r * V(0.98, 1, 1.0) + V(0, -pj, -0.012) + lk * 1.5))]
        H.rantai(pts, V(0.009, 0.0125, 0.0095, 0.003) * s, k=0.006, n=5, pipih=(R_radial(r, T), 0.6))
    H.riak(lambda P: 0.0022 * (punggung((P[0] * 1.0, P[1] * 0.08, P[2] * 1.0), 210, 2, benih + 2) - 0.45))
    return H


def R_radial(r, T):
    return satuan(T(r[0], 0, r[2]) - T(0, 0, 0))


# ================================================================ awak_a
@makhluk("awak_a", 1.75, 6000)
def awak_a():
    g, kl, bj = 1.0, "kulit_a", "wearpak"
    J = rangka(g, 1.0, (0.0, 0.02), (0.05, 0.1))
    fn = {}
    fn["pinggul"] = lambda b: pinggul(b, J, kl, bj, g, 3)

    def badan(b):
        F = b.lapis(kl, 0.03)
        torso(F, J, g, 0.0, 0.0, 1.0)
        C = baju_badan(b, F, bj, 21, 0.605)
        C.tanda(lambda P: 0.8 * dekat((0.13, 1.42, 0.0), 0.06, 0.2)(P) * halus(fbm(P, 16, 4, 6), 0.3, 0.6))
        K = b.lapis(bj, 0.0)                  # kerah terbuka
        K.tr((0, 1.445, -0.045), (0, 1, -0.45), 0.074, 0.017)
        K.riak(lipat((1, 0, 0), 26, 14, 0.008, 8), detail=False)
        Z = b.lapis("baja:tua")               # ritsleting
        Z.salin(C, 0.003, lambda P: np.maximum(np.abs(P[0] - 0.004) - 0.005, np.maximum(P[2], np.abs(P[1] - 1.22) - 0.2)))
        Z.riak(lambda P: -0.0025 * (np.sin(P[1] * 1100) > 0))
        Q = b.lapis(bj)                       # saku dada bertutup
        for x in (-1, 1):
            Q.salin(C, 0.006, lambda P, x=x: np.maximum(np.maximum(np.abs(P[0] - x * 0.08) - 0.043, np.abs(P[1] - 1.285) - 0.05), P[2]))
            Q.salin(C, 0.011, lambda P, x=x: np.maximum(np.maximum(np.abs(P[0] - x * 0.08) - 0.046, np.abs(P[1] - 1.325) - 0.017), P[2]))
        S = b.lapis("tali")                   # tali pengaman menyilang dan melingkar
        S.salin(C, 0.0055, lambda P: np.maximum(pita((0.78, 0.62, 0.0), 0.79, 0.034)(P), 1.06 - P[1]))
        S.salin(C, 0.0055, lambda P: pita((0, 1, 0.12), 1.165, 0.036)(P))
        M = b.lapis("baja:tua")
        M.kt((0.022, 1.248, -0.137), (0.046, 0.05, 0.014), 0.004, putar(x=-12, z=-38))
        M.kt((0.022, 1.248, -0.146), (0.028, 0.03, 0.014), 0.004, putar(x=-12, z=-38), op="-")
        N = b.lapis("kanvas")                 # lambang nama di dada kiri
        N.salin(C, 0.005, lambda P: np.maximum(np.maximum(np.abs(P[0] + 0.08) - 0.036, np.abs(P[1] - 1.365) - 0.013), P[2]))
        rng = np.random.default_rng(5)
        tk = taburan(C, rng, (0.10, 1.42, 0.015), (0.3, 0.9, 0.2), 0.085, 26)
        X = b.lapis("karang", 0.012)
        selubung(X, rng, tk[:15], 0.032)
        tumbuh_karang(X, rng, tk[15:23], 0.036, 0.0115, 1, 0.6)
        teritip(b.lapis("teritip"), rng, taburan(C, rng, (0.10, 1.34, 0.10), (0.2, 0.3, 1), 0.075, 12), 0.009, 0.018)
        teritip(b.lapis("teritip"), rng, taburan(C, rng, (0.115, 1.36, -0.10), (0.2, 0.3, -1), 0.05, 8), 0.008, 0.014)
    fn["badan"] = badan

    def kepala(b):
        R = putar(z=-10) @ putar(x=-4, y=8)
        F, T, L = kepala_manusia(b, (0.006, 1.588, -0.205), R, kl, 1.0, 1.0, 0.8, 4, (1, 0), J["kepala"])
        rambut_lepek(b, F, T, L, "rambut", 1.0, 12, 0.073, 0.03, 0, 0.0038, botak=lambda q, P: 0.10 * (q[0] - 0.012 + 0.05 * (fbm(P, 28, 3, 2) - 0.5)))
        rng = np.random.default_rng(11)
        tk = taburan(F, rng, T(0.05, 0.05, 0.0), R @ V(1, 0.55, 0.05), 0.075, 40)
        X = b.lapis("karang", 0.008)
        selubung(X, rng, tk[:24], 0.0185)
        tumbuh_karang(X, rng, tk[24:36], 0.03, 0.0095, 1, 0.55, 0.6)
        selubung(X, rng, taburan(F, rng, T(0.045, 0.022, -0.07), R @ V(0.6, 0.3, -1), 0.024, 7), 0.013)      # merambat ke alis kanan
        teritip(b.lapis("teritip"), rng, taburan(F, rng, T(0.062, -0.035, -0.045), R @ V(1, -0.1, -0.6), 0.034, 10), 0.0045, 0.0085)
    fn["kepala"] = kepala

    def lengan_a(b, s):
        F = lengan_atas(b, J, s, kl, bj, g, 31 + ord(s), 0.61)
        if s == "R":
            rng = np.random.default_rng(43)
            a, e = J["lenganR"], J["hastaR"]
            tk = taburan(b.lapisan[1], rng, a + (e - a) * 0.12, (1, 0.6, 0.2), 0.07, 20)
            X = b.lapis("karang", 0.01)
            selubung(X, rng, tk[:12], 0.026)
            tumbuh_karang(X, rng, tk[12:18], 0.034, 0.0105, 1, 0.6)
            teritip(b.lapis("teritip"), rng, taburan(b.lapisan[1], rng, a + (e - a) * 0.5, (1, 0, 0.2), 0.05, 7), 0.007, 0.014)
    for s in "LR":
        x = 1 if s == "R" else -1
        fn["lengan" + s] = lambda b, s=s: lengan_a(b, s)
        fn["hasta" + s] = lambda b, s=s, x=x: hasta(b, J, s, kl, bj, g, 51 + ord(s), (-x, 0, 0.35), None, 0.62 if s == "L" else 0.84, 0.6,
                                                   tekuk=0.62 if s == "L" else 0.45, buka=0.35)
        fn["paha" + s] = lambda b, s=s: paha(b, J, s, kl, bj, g, 71 + ord(s), 0.62)
        fn["betis" + s] = lambda b, s=s, x=x: betis(b, J, s, kl, bj, g, 91 + ord(s), 0.16, 0.6, -x * (8 if s == "R" else 24))
    return susun(J, fn)


# ================================================================ awak_b
@makhluk("awak_b", 1.75, 6000)
def awak_b():
    g, kl, bj = 1.17, "kulit_b", "teknisi"
    J = rangka(g, 1.2, (0.02, 0.05), (0.0, 0.03))
    fn = {}
    fn["pinggul"] = lambda b: pinggul_b(b)

    def pinggul_b(b):
        F = pinggul(b, J, kl, "celana", g, 5)
        K = b.lapis("kulit:")                   # kantong alat di sabuk
        for x, w in ((0.15, 0.075), (-0.16, 0.06)):
            K.kt((x, 0.955, 0.0), (0.05, 0.115, w * 1.2), 0.014, putar(z=x * 40))
            K.kt((x * 1.05, 0.99, 0.0), (0.056, 0.05, w * 1.28), 0.012, putar(z=x * 40))
        A = b.lapis("baja:tua")
        A.rc((0.168, 0.93, -0.018), (0.165, 1.075, -0.022), 0.0075)
        A.kt((0.165, 1.085, -0.022), (0.018, 0.034, 0.04), 0.005)
        A.rc((0.172, 0.93, 0.022), (0.168, 1.05, 0.02), 0.011)

    def badan(b):
        F = b.lapis(kl, 0.03)
        torso(F, J, g, 1.0, 0.6, 1.2)
        C = baju_badan(b, F, bj, 24, 0.66)
        W = b.lapis("rompi")                    # rompi apung berisi
        W.salin(F, 0.03, lambda P: np.maximum(np.maximum(1.075 - P[1], P[1] - 1.40 - 0.10 * np.clip(np.abs(P[0]) * 5, 0, 1)),
                                              np.maximum(np.abs(P[0]) - 0.168 * g - 0.01, -(np.abs(P[0] + 0.004) - 0.012 - 0.35 * np.clip(P[1] - 1.30, 0, 1)) - 9 * (P[2] > -0.02))))
        W.riak(lambda P: 0.013 * (np.abs(np.sin((P[1] - 1.075) * 41)) ** 0.5 - 0.7), detail=False)
        W.riak(lipat((0, 1, 0), 26, 16, 0.009, 14))
        W.potong(robek(0.64, 9, 33))
        W.tanda(lambda P: 0.7 * halus(fbm(P, 10, 4, 6), 0.48, 0.64))
        S = b.lapis("tali")
        S.salin(W, 0.004, lambda P: np.minimum(np.abs(P[1] - 1.135), np.abs(P[1] - 1.275)) - 0.014)
        M = b.lapis("baja:tua")
        for y in (1.135, 1.275):
            p, n = tempel(W, (0.0, y, -0.1), (0, 0.1, -1))
            if p is not None:
                M.kt(p + V(0, 0, 0.003), (0.05, 0.036, 0.018), 0.004)
        Rf = b.lapis("cat:putih")               # pita pemantul
        Rf.salin(W, 0.0025, lambda P: np.maximum(np.abs(P[1] - 1.205) - 0.011, -(np.abs(P[0]) - 0.03)))
        Rf.potong(robek(0.56, 20, 4))
        K = b.lapis(bj)
        K.tr((0, 1.45, -0.05), (0, 1, -0.4), 0.084, 0.018)
        K.riak(lipat((1, 0, 0), 26, 14, 0.008, 8), detail=False)
        rng = np.random.default_rng(15)
        tk = taburan(W, rng, (-0.15, 1.42, 0.01), (-0.55, 0.85, 0.1), 0.10, 44)
        X = b.lapis("karang_b", 0.012)
        selubung(X, rng, tk[:22], 0.032)
        tumbuh_karang(X, rng, tk[22:36], 0.055, 0.0165, 1, 0.8, 0.5)
        teritip(b.lapis("teritip"), rng, taburan(W, rng, (-0.10, 1.34, 0.13), (-0.2, 0.3, 1), 0.10, 15), 0.012, 0.024)
        teritip(b.lapis("teritip"), rng, taburan(W, rng, (-0.13, 1.36, -0.13), (-0.2, 0.3, -1), 0.06, 9), 0.01, 0.018)
    fn["badan"] = badan

    def kepala(b):
        R = putar(z=9) @ putar(x=2, y=-6)
        F, T, L = kepala_manusia(b, (0.012, 1.588, -0.215), R, kl, 1.05, 0.55, 0.35, 7, (0, 1), J["kepala"])
        H = b.lapis("helm", 0.004)        # helm kerja pecah sebelah
        H.el(T(0, 0.052, 0.012), V(0.099, 0.093, 0.118) * 1.05, R)
        H.potong(lambda P: 0.046 + 0.25 * np.clip(L(P)[2] + 0.02, -0.1, 0) * 0 - L(P)[1])
        H.el(T(0, 0.047, -0.02), V(0.106, 0.0075, 0.135) * 1.05, R, k=0.006)
        H.riak(lambda P: 0.006 * (1 - halus(np.abs(np.abs(np.abs(L(P)[0]) - 0.0145) - 0.0145), 0.004, 0.008)) * halus(L(P)[1], 0.075, 0.09) * (np.abs(L(P)[2] - 0.01) < 0.092), detail=False)
        H.riak(lambda P: 0.004 * (fbm(P, 24, 3, 5) - 0.5))
        H.potong(lambda P: -(L(P)[0] + 0.062 + 0.05 * (fbm(P, 30, 3, 9) - 0.5) + 0.35 * np.clip(0.075 - L(P)[1], -0.1, 0.1)))
        B = b.lapis("baja:tua")                 # lampu kepala mati
        B.sl(T(0, 0.088, -0.112), T(0, 0.085, -0.142), 0.026, 0.028)
        B2 = b.lapis("karet:")
        B2.sl(T(0, 0.0848, -0.137), T(0, 0.0845, -0.1435), 0.022)
        S = b.lapis("tali")
        S.salin(F, 0.004, lambda P: np.maximum(np.abs(L(P)[2] - 0.012 + 0.45 * (L(P)[1] + 0.02)) - 0.008, L(P)[1] - 0.06))
        rng = np.random.default_rng(8)
        tk = taburan(F, rng, T(-0.06, 0.035, -0.005), R @ V(-1, 0.4, 0.0), 0.082, 40)
        X = b.lapis("karang_b", 0.01)
        selubung(X, rng, tk[:24], 0.024)
        tumbuh_karang(X, rng, tk[24:35], 0.045, 0.013, 1, 0.6, 0.55)
        teritip(b.lapis("teritip"), rng, taburan(F, rng, T(-0.05, -0.05, -0.05), R @ V(-1, -0.2, -0.7), 0.04, 12), 0.006, 0.0115)
    fn["kepala"] = kepala

    def lengan(b, s):
        F = lengan_atas(b, J, s, kl, bj, g * 1.04, 33 + ord(s), 0.60 if s == "L" else 0.64)
        if s == "L":
            rng = np.random.default_rng(41)
            a, e = J["lenganL"], J["hastaL"]
            tk = taburan(b.lapisan[1], rng, a + (e - a) * 0.3, (-1, 0.25, 0.1), 0.085, 26)
            X = b.lapis("karang_b", 0.012)
            selubung(X, rng, tk[:16], 0.026)
            tumbuh_karang(X, rng, tk[16:23], 0.045, 0.014, 1, 0.5, 0.5)
            teritip(b.lapis("teritip"), rng, taburan(F, rng, a + (e - a) * 0.72, (-1, 0, -0.3), 0.05, 8), 0.007, 0.014)
    for s in "LR":
        x = 1 if s == "R" else -1
        fn["lengan" + s] = lambda b, s=s: lengan(b, s)
        fn["hasta" + s] = lambda b, s=s, x=x: hasta(b, J, s, kl, bj, g, 53 + ord(s), (-x, 0, 0.4), None, 0.78, 0.63, sarung="karet:abu" if s == "R" else None,
                                                   tekuk=0.6, buka=0.2)
        fn["paha" + s] = lambda b, s=s: paha(b, J, s, kl, "celana", g, 73 + ord(s), 0.64, "karet:")
        fn["betis" + s] = lambda b, s=s, x=x: betis(b, J, s, kl, "celana", g, 93 + ord(s), 0.17, 0.63, -x * 14, sbot=1.1)
    return susun(J, fn)


# ================================================================ awak_c
@makhluk("awak_c", 1.75, 6000)
def awak_c():
    g, kl, bj = 0.88, "kulit_c", "jas"
    J = rangka(g, 1.5, (0.0, 0.0), (0.08, 0.17))
    fn = {}

    def pinggul_c(b):
        F = pinggul(b, J, kl, "medis", g, 6, sabuk=False)
        U = b.lapis(bj)                       # ekor jas compang-camping, terbuka di depan

        def kain_rok(P):
            t = np.clip(1.06 - P[1], 0, 1)
            a = np.arctan2(P[0], P[2] - 0.03)
            gl = 1 + (0.10 * np.sin(a * 7 + 2.2 * derau(P, 5, 2)) + 0.06 * np.sin(a * 15 + 1)) * np.clip(t * 4, 0, 1)
            rx, rz = (0.140 + 0.23 * t) * gl, (0.112 + 0.27 * t) * gl
            d = (np.sqrt((P[0] / rx) ** 2 + ((P[2] - 0.03) / rz) ** 2) - 1) * np.minimum(rx, rz)
            return np.abs(d) - 0.0055
        U.pakai(kain_rok, (-0.27, 0.6, -0.25), (0.27, 1.07, 0.29))
        U.potong(lambda P: np.maximum(compang(0.70, 0.075, 11, 4)(P), P[1] - 1.055))
        U.potong(lambda P: 0.55 * (0.02 + 0.55 * np.clip(1.09 - P[1], 0, 1) - np.abs(P[0] + 0.02)) - 9 * (P[2] > 0.0))
        U.potong(robek(0.66, 7, 12))
        U.riak(lipat((1, 0, 0.3), 16, 5, 0.006, 5))
        U.tanda(lambda P: 0.8 * (1 - halus(P[1] + 0.12 * fbm(P, 12, 3, 4), 0.76, 0.9)))
    fn["pinggul"] = pinggul_c

    def badan(b):
        F = b.lapis(kl, 0.03)
        torso(F, J, g, -0.6, -0.4, 1.5)
        for x in (-1, 1):                     # tulang selangka dan rusuk membayang
            F.rc((x * 0.02, 1.415, -0.085), (x * 0.13 * g, 1.42, -0.045), 0.011, 0.010, k=0.014)
        D = b.lapis("medis")
        D.salin(F, 0.0065, lambda P: P[1] - 1.395 + 0.9 * np.clip(0.045 - np.abs(P[0]), 0, 1) * (P[2] < 0))
        D.riak(lipat((0.2, 1, 0), 16, 8, 0.012, 9), detail=False)
        D.potong(robek(0.66, 9, 5))
        D.tanda(lambda P: 0.8 * halus(fbm(P, 9, 4, 8), 0.45, 0.62) * (P[2] < 0))
        C = b.lapis(bj)
        C.salin(F, 0.016)
        C.riak(lipat((0.2, 1, 0.1), 9, 6, 0.02, 27), detail=False)
        C.riak(lipat((-0.4, 1, 0.2), 25, 10, 0.009, 28))
        C.potong(lambda P: 0.75 * (0.03 + 0.24 * np.clip(P[1] - 1.12, 0, 1) - np.abs(P[0] - 0.006)) - 9 * (P[2] > -0.01))
        C.potong(robek(0.635, 7.5, 22))
        C.tanda(lambda P: 0.85 * np.maximum(dekat((-0.10, 1.38, 0.0), 0.05, 0.17)(P) * halus(fbm(P, 16, 4, 6), 0.3, 0.6),
                                            halus(fbm(P, 7, 4, 15), 0.56, 0.68)))
        K = b.lapis(bj, 0.006)                # kelepak
        for x in (-1, 1):
            K.rantai([(x * 0.062, 1.46, 0.0), (x * 0.068, 1.435, -0.07), (x * 0.05, 1.33, -0.112), (x * 0.03, 1.21, -0.108)],
                     (0.02, 0.026, 0.026, 0.012), k=0.004, pipih=((x * 0.4, 0.1, -1), 0.32))
        K.rantai([(-0.062, 1.46, 0.0), (0, 1.468, 0.035), (0.062, 1.46, 0.0)], (0.02, 0.024, 0.02), k=0.004, pipih=((0, 0.4, 1), 0.4))
        G = b.lapis("plastik:putih")          # kartu nama di saku
        p, n = tempel(C, (0.078, 1.255, -0.1), (0.1, 0, -1))
        if p is not None:
            G.kt(p, (0.052, 0.072, 0.007), 0.003, putar(z=7, x=-6))
            G2 = b.lapis("cat:merah")
            G2.kt(p + V(0.0, 0.018, -0.003), (0.026, 0.008, 0.005), 0.001, putar(z=7, x=-6))
            G2.kt(p + V(0.0, 0.018, -0.003), (0.008, 0.026, 0.005), 0.001, putar(z=7, x=-6))
        rng = np.random.default_rng(25)
        tk = taburan(C, rng, (-0.085, 1.40, 0.05), (-0.45, 0.7, 0.55), 0.08, 28)
        X = b.lapis("karang", 0.008)
        selubung(X, rng, tk[:14], 0.02)
        tumbuh_karang(X, rng, tk[14:25], 0.055, 0.0085, 1, 0.9, 0.4)
        teritip(b.lapis("teritip"), rng, taburan(C, rng, (-0.06, 1.28, 0.10), (0, 0.2, 1), 0.07, 10), 0.007, 0.013)
    fn["badan"] = badan

    def kepala(b):
        R = putar(z=14) @ putar(x=6, y=-4)
        F, T, L = kepala_manusia(b, (-0.012, 1.58, -0.235), R, kl, 0.965, 1.25, 1.0, 2, (1, 1), J["kepala"])
        rambut_lepek(b, F, T, L, "rambut_c", 0.965, 17, 0.056, 0.23, 30, 0.009, botak=lambda q, P: 0.10 * (-q[0] - 0.045 + 0.05 * (fbm(P, 28, 3, 2) - 0.5)) * (q[1] > 0.0))
        M = b.lapis("masker", 0.004)          # masker medis tergantung di dagu
        M.salin(F, 0.006, lambda P: np.maximum(np.abs(L(P)[1] + 0.128 + 0.35 * np.clip(L(P)[2] + 0.06, 0, 1)) - 0.021, L(P)[2] + 0.012))
        M.riak(lambda P: 0.003 * np.sin(L(P)[1] * 700), detail=True)
        M.rc(T(-0.055, -0.125, -0.02), T(-0.082, -0.01, 0.022), 0.0022)
        M.rc(T(0.055, -0.125, -0.02), T(0.082, -0.01, 0.022), 0.0022)
        rng = np.random.default_rng(31)
        tk = taburan(F, rng, T(-0.05, 0.055, 0.01), R @ V(-1, 0.75, 0.1), 0.062, 34)
        X = b.lapis("karang", 0.008)
        selubung(X, rng, tk[:20], 0.016)
        tumbuh_karang(X, rng, tk[20:32], 0.05, 0.0075, 1, 0.9, 0.5, 0.4)
        teritip(b.lapis("teritip"), rng, taburan(F, rng, T(-0.052, -0.0, -0.07), R @ V(-0.8, 0.1, -0.9), 0.026, 8), 0.004, 0.0075)
    fn["kepala"] = kepala
    for s in "LR":
        x = 1 if s == "R" else -1
        fn["lengan" + s] = lambda b, s=s: lengan_atas(b, J, s, kl, bj, g * 1.02, 36 + ord(s), 0.62)
        fn["hasta" + s] = lambda b, s=s, x=x: hasta(b, J, s, kl, bj, g, 56 + ord(s), (-x, 0, 0.4) if s == "L" else (-0.4, -1, 0.2), None if s == "L" else (0, -0.5, -1),
                                                   0.9 if s == "L" else 0.5, 0.6, tekuk=0.5, buka=0.45)
        fn["paha" + s] = lambda b, s=s: paha(b, J, s, kl, "medis", g, 76 + ord(s), 0.6)
        fn["betis" + s] = lambda b, s=s, x=x: betis(b, J, s, kl, "medis", g, 96 + ord(s), 0.20, 0.58, -x * 6 if s == "L" else -26, sbot=0.93)
    return susun(J, fn, dict(kepala=2.6, pinggul=1.15))
