"""awak_a: ikan sungut berkaki dua. Tubuhnya kepala raksasa bermulut menganga, umpan menyala di ujung sungut, ekor ikan di belakang."""
import numpy as np
from medan import V, satuan, putar, fbm, punggung, halus
from tubuh import makhluk, Bagian, tempel, taburan, teritip
from laut import (cermin, urat, gumpal, kutil, dekat_ruas, sirip, gigi, sepanjang, insang, kelopak, kaki_selaput, tangan_sirip, ruas_tangan, tulang_sirip,
                  rangka_jinjit, rantai_tulang)

EKOR = [V(0, 0.90, 0.34), V(0, 0.84, 0.56), V(0, 0.82, 0.76), V(0, 0.86, 1.02)]
UMPAN = [V(0, 1.47, -0.10), V(0, 1.66, -0.24), V(0, 1.69, -0.46), V(0, 1.50, -0.62)]
SUDUT = V(0.272, 1.085, -0.02)                          # sudut mulut kanan
ATAS = [V(-0.272, 1.085, -0.02), V(-0.255, 1.17, -0.22), V(-0.15, 1.235, -0.375), V(0, 1.255, -0.425), V(0.15, 1.235, -0.375), V(0.255, 1.17, -0.22), V(0.272, 1.085, -0.02)]
BAWAH = [V(-0.272, 1.065, -0.02), V(-0.275, 0.945, -0.26), V(-0.165, 0.905, -0.455), V(0, 0.900, -0.525), V(0.165, 0.905, -0.455), V(0.275, 0.945, -0.26), V(0.272, 1.065, -0.02)]
MATA = (V(0.185, 1.392, -0.235), satuan(V(0.80, 0.34, -0.60)), 0.033)


def titik():
    J = {"pinggul": V(0, 0.79, 0.12), "badan": V(0, 0.88, 0.14), "dada": V(0, 0.98, 0.15), "kepala": V(0, 1.10, 0.16), "tengkorak": V(0, 1.14, 0.12), "rahang": V(0, 1.075, 0.0)}
    for S, x in (("L", -1), ("R", 1)):
        J["lengan" + S] = V(x * 0.275, 1.00, 0.10)
        J["hasta" + S] = V(x * 0.435, 0.74, 0.17)
        J["pgl" + S] = V(x * 0.415, 0.50, -0.03)
        J["paha" + S] = V(x * 0.165, 0.77, 0.12)
        J["betis" + S] = V(x * 0.315, 0.52, -0.10)
        J["mata" + S] = V(x * 0.275, 0.215, 0.165)
        J["bola" + S] = V(x * 0.300, 0.034, 0.01)
    return J


def _maju(J, S):
    return satuan(satuan(J["pgl" + S] - J["hasta" + S]) + V(0, -0.35, -0.1))


@makhluk("awak_a", 1.75, 10500, h=0.0042, ulur=0.018)
def awak_a():
    J = titik()
    KL, SR, GG = "kulit_sungut", "sirip_sungut", "gigi_kaca"

    def f_pinggul(b):
        F = b.lapis(KL, 0.06)
        F.el((0, 0.80, 0.13), (0.185, 0.115, 0.165))
        for S in "LR":
            F.el(J["paha" + S], (0.105, 0.115, 0.11))
        gumpal(F, 3)
        urat(F, (0, 1, 0), 3)

    def f_badan(b):
        F = b.lapis(KL, 0.10)
        F.el((0, 0.98, 0.15), (0.275, 0.215, 0.235))
        F.el((0, 0.90, 0.08), (0.235, 0.155, 0.225))              # perut menggantung
        F.rc((0, 0.95, 0.25), EKOR[0] + V(0, 0, 0.05), 0.175, 0.125)
        for S in "LR":
            F.el(J["lengan" + S], (0.082, 0.095, 0.095), k=0.05)
        gumpal(F, 5, 0.020, 7)
        g = insang(F, [[V(x * 0.235, 1.085 - 0.02 * i, 0.10 + 0.055 * i), V(x * 0.278, 0.995, 0.155 + 0.052 * i), V(x * 0.245, 0.885 + 0.01 * i, 0.12 + 0.052 * i)] for x in (-1, 1) for i in range(3)], 0.015)
        F.tanda(dekat_ruas(*g, ((0, 1.08, -0.02), (0, 1.02, -0.12), 0.17, 0.22)))
        urat(F, (0, 0.4, 1), 5)
        rng = np.random.default_rng(3)
        kutil(b.lapis(KL, 0.01), rng, taburan(F, rng, (0, 1.05, 0.38), (0, 0.6, 1), 0.2, 16), 0.008, 0.020)
        teritip(b.lapis("teritip"), rng, taburan(F, rng, (-0.2, 1.02, 0.30), (-0.8, 0.4, 0.8), 0.09, 11), 0.009, 0.019)

    def f_ekor(b):
        F = b.lapis(KL, 0.05)
        F.rantai([V(0, 0.93, 0.24)] + EKOR[:3] + [V(0, 0.83, 0.84)], (0.145, 0.120, 0.082, 0.050, 0.030), n=8, pipih=((1, 0, 0), 0.82))
        gumpal(F, 8, 0.012)
        urat(F, (0, 0, 1), 7)
        q = [V(0, 0.83 + 0.022 * i, 0.80) for i in (-2, -1, 0, 1, 2)]
        sirip(b, q, [V(0.02 * (-1) ** i, 0.83 + y, z) for i, (y, z) in enumerate(((-0.20, 1.02), (-0.105, 1.10), (0.0, 1.10), (0.115, 1.12), (0.215, 1.05)))], bahan=SR, lekuk=0.35, robek=(13, 4, 0.66))
        q = sepanjang([V(0, 1.06, 0.36), V(0, 0.955, 0.52), V(0, 0.895, 0.66)], 4)
        sirip(b, q, [p + V(0, 0.115 - 0.02 * i, 0.085) for i, p in enumerate(q)], bahan=SR, robek=(13, 6, 0.66))

    def f_kepala(b):
        F = b.lapis(KL, 0.07)
        F.el((0, 1.26, -0.02), (0.292, 0.225, 0.315), putar(x=8))
        F.el((0, 1.14, 0.12), (0.255, 0.215, 0.215))
        F.el((0, 1.355, -0.12), (0.205, 0.125, 0.225))
        # bibir atas menebal
        F.rantai(ATAS, (0.042, 0.042, 0.037, 0.034, 0.037, 0.042, 0.042), k=0.05, n=7)
        for x in (-1, 1):                                         # alis berduri dan kantong mata
            F.rantai([cermin((0.10, 1.40, -0.31), x), cermin((0.19, 1.455, -0.22), x), cermin((0.25, 1.435, -0.05), x)], (0.030, 0.045, 0.024), k=0.035)
        F.el((0, 1.050, -0.26), (0.222, 0.165, 0.330), k=0.035, op="-")
        F.el((0, 1.055, -0.05), (0.190, 0.120, 0.170), k=0.05, op="-")
        gumpal(F, 2, 0.022, 8)
        F.riak(lambda P: 0.016 * (punggung((P[0] * 1.0, P[1] * 0.45, P[2] * 1.0), 15, 3, 21) - 0.45), detail=False)
        c, d, r = MATA
        for x in (-1, 1):
            kelopak(F, cermin(c, x), cermin(d, x), r)
        for x in (-1, 1):                                         # lubang hidung dan duri sfenotik
            F.rantai([cermin((0.20, 1.445, -0.12), x), cermin((0.255, 1.535, -0.10), x), cermin((0.275, 1.60, -0.05), x)], (0.036, 0.020, 0.004), k=0.02)
            F.rantai([cermin((0.27, 1.33, 0.05), x), cermin((0.345, 1.375, 0.10), x), cermin((0.375, 1.41, 0.17), x)], (0.036, 0.019, 0.004), k=0.02)
        urat(F, (0, 0.2, 1), 2, 0.008)
        F.tanda(dekat_ruas(((-0.10, 1.06, -0.22), (0.10, 1.06, -0.22), 0.13, 0.215), ((0, 1.10, -0.02), (0, 1.12, -0.25), 0.15, 0.22)))
        rng = np.random.default_rng(1)
        kutil(b.lapis(KL, 0.01), rng, taburan(F, rng, (0, 1.42, 0.02), (0, 1, 0.1), 0.24, 26), 0.007, 0.019)
        T = b.lapis(GG, 0.002)
        q = sepanjang(ATAS, 15, 0.10, 0.90)
        L = [0.075, 0.115, 0.070, 0.140, 0.085, 0.120, 0.160, 0.075, 0.165, 0.110, 0.090, 0.145, 0.065, 0.110, 0.080]
        gigi(T, q + V(0, -0.022, 0.012), [satuan(V(-p[0] * 0.5, -1, 0.10)) for p in q], L, 0.0125, (0, 0, -0.5), rng, 0.12)
        q = sepanjang(ATAS, 11, 0.16, 0.84)                      # baris dalam
        gigi(T, q * V(0.86, 1, 1) + V(0, -0.025, 0.060), [satuan(V(-p[0] * 0.6, -1, 0.5)) for p in q], 0.065, 0.0085, (0, 0, -0.4), rng)

    def f_rahang(b):
        F = b.lapis(KL, 0.05)
        F.rantai(BAWAH, (0.044, 0.056, 0.050, 0.046, 0.050, 0.056, 0.044), n=7)
        F.el((0, 0.895, -0.22), (0.235, 0.080, 0.265), putar(x=-3))
        F.el((0, 0.905, -0.03), (0.225, 0.095, 0.150))
        F.el((0, 0.995, -0.25), (0.185, 0.085, 0.225), k=0.03, op="-")
        gumpal(F, 6, 0.020, 8)
        F.riak(lambda P: 0.016 * (punggung((P[0] * 1.0, P[1] * 0.45, P[2] * 1.0), 15, 3, 23) - 0.45), detail=False)
        urat(F, (0, 0.2, 1), 6, 0.007)
        F.tanda(dekat_ruas(((-0.09, 0.965, -0.24), (0.09, 0.965, -0.24), 0.10, 0.165), ((0, 0.96, -0.05), (0, 0.96, -0.36), 0.09, 0.15)))
        G = b.lapis("daging", 0.02)                              # lidah
        G.rantai([(0, 0.93, -0.06), (0, 0.965, -0.22), (0, 0.955, -0.38)], (0.075, 0.070, 0.030), pipih=((0, 1, 0), 0.5))
        rng = np.random.default_rng(4)
        T = b.lapis(GG, 0.002)
        q = sepanjang(BAWAH, 14, 0.12, 0.88)
        L = [0.080, 0.130, 0.090, 0.165, 0.100, 0.190, 0.120, 0.110, 0.185, 0.095, 0.170, 0.085, 0.140, 0.075]
        gigi(T, q + V(0, 0.030, 0.010), [satuan(V(-p[0] * 0.55, 1, 0.12)) for p in q], L, 0.0135, (0, 0, -0.55), rng, 0.1)
        S = b.lapis(KL, 0.012)                                   # umbai kulit di dagu
        for i, p in enumerate(sepanjang(BAWAH, 9, 0.14, 0.86)):
            l = (0.10, 0.17, 0.12, 0.21, 0.15, 0.19, 0.11, 0.16, 0.09)[i]
            S.rantai([p + V(0, -0.035, 0.02), p + V(p[0] * 0.10, -0.04 - l * 0.5, 0.01), p + V(p[0] * 0.05, -0.05 - l, 0.045)], (0.016, 0.0095, 0.004), n=5)

    def f_umpan(b):
        F = b.lapis(KL, 0.012)
        F.rantai([V(0, 1.42, -0.07)] + UMPAN, (0.032, 0.020, 0.0135, 0.0105, 0.0095), n=8)
        U = b.lapis("umpan", 0.012)
        e = UMPAN[3]
        U.el(e + V(0, -0.045, 0), (0.044, 0.056, 0.044))
        for i in range(5):
            a = i * 1.257
            d = V(np.cos(a), 0, np.sin(a))
            U.rantai([e + V(0, -0.075, 0) + d * 0.02, e + V(0, -0.115, 0) + d * 0.05, e + V(0, -0.175 - 0.02 * (i % 2), 0) + d * 0.038], (0.012, 0.0075, 0.005), n=4)
        K = b.lapis(KL, 0.006)
        K.el(e + V(0, 0.002, 0), (0.034, 0.028, 0.034))
        q = [V(0, 1.475, 0.02), V(0, 1.455, 0.10), V(0, 1.40, 0.18), V(0, 1.32, 0.25)]
        sirip(b, q, [p + V(0, 0.15 - 0.012 * i, 0.10 + 0.02 * i) for i, p in enumerate(q)], bahan=SR, taji=0.18, robek=(13, 9, 0.67))

    def f_lengan(b, S):
        x = 1 if S == "R" else -1
        F = b.lapis(KL, 0.03)
        a, e = J["lengan" + S], J["hasta" + S]
        F.rc(a, e, 0.066, 0.044)
        F.otot(a, e, 0.074, k=0.03)
        F.el(e, (0.047,) * 3)
        urat(F, e - a, 11)
        q = [a + (e - a) * u + V(x * 0.035, 0.0, 0.035) for u in (0.45, 0.72, 0.98)]
        sirip(b, q, [p + V(x * 0.055, -0.03, 0.105) for p in q], bahan=SR)

    def f_hasta(b, S):
        F = b.lapis(KL, 0.025)
        e, w = J["hasta" + S], J["pgl" + S]
        x = 1 if S == "R" else -1
        F.rc(e, w, 0.046, 0.031)
        F.otot(e, w, 0.056, k=0.02)
        tangan_sirip(b, F, w, _maju(J, S), (-x, 0, 0.3), s=1.15, pjg=0.225, cakar=0.075, selaput=SR)
        urat(F, w - e, 12)
        q = [e + (w - e) * u + V(x * 0.02, 0, 0.03) for u in (0.05, 0.38, 0.72)]
        sirip(b, q, [p + V(x * 0.07, 0.015, 0.09 - 0.02 * i) for i, p in enumerate(q)], bahan=SR)

    def f_paha(b, S):
        F = b.lapis(KL, 0.03)
        a, e = J["paha" + S], J["betis" + S]
        F.rc(a, e, 0.112, 0.058)
        F.otot(a, e, 0.130, k=0.05, puncak=0.35)
        F.el(e, (0.062,) * 3)
        gumpal(F, 14, 0.010)
        urat(F, e - a, 14)

    def f_betis(b, S):
        x = 1 if S == "R" else -1
        F = b.lapis(KL, 0.025)
        a, e = J["betis" + S], J["mata" + S]
        F.rc(a, e, 0.054, 0.029)
        F.otot(a + V(0, 0, 0.02), e, 0.062, k=0.03, puncak=0.35)
        kaki_selaput(b, F, e, J["bola" + S], -x * 20, 3, 0.215, 70, 0.0215, 0.05, SR)
        urat(F, e - a, 15)
        q = [a + (e - a) * u + V(0, 0, 0.03) for u in (0.45, 0.72, 1.0)]
        sirip(b, q, [p + V(x * 0.02, 0.02, 0.085) for p in q], bahan=SR)

    d = [Bagian("pinggul", None, J["pinggul"], f_pinggul, 0.7), Bagian("badan", "pinggul", J["badan"], f_badan, 1.5), Bagian("ekor", "pinggul", EKOR[0], f_ekor, 1.0),
         Bagian("kepala", "badan", J["kepala"], f_kepala, 3.4, h=0.0034), Bagian("rahang", "kepala", J["rahang"], f_rahang, 2.6, h=0.0034), Bagian("umpan", "kepala", UMPAN[0], f_umpan, 1.0, h=0.0034)]
    for S in "LR":
        d += [Bagian("lengan" + S, "badan", J["lengan" + S], lambda b, S=S: f_lengan(b, S), 0.6), Bagian("hasta" + S, "lengan" + S, J["hasta" + S], lambda b, S=S: f_hasta(b, S), 1.25, h=0.0034),
              Bagian("paha" + S, "pinggul", J["paha" + S], lambda b, S=S: f_paha(b, S), 0.6), Bagian("betis" + S, "paha" + S, J["betis" + S], lambda b, S=S: f_betis(b, S), 1.2, h=0.0036)]
    return d


def rangka():
    from rupa_data import T
    J = titik()
    kaki = {S: (J["mata" + S], J["bola" + S], (20 if S == "L" else -20), 0.25) for S in "LR"}
    d = rangka_jinjit(J, J["dada"], J["tengkorak"], V(0, 1.45, -0.05), (J["rahang"], V(0, 0.92, -0.48)), kaki, 1.0)
    for t in d:
        if t["n"] == "kepala":
            t["seg"] = [(V(-0.2, 1.3, 0), V(0.2, 1.3, 0)), (V(0, 1.2, 0.05), V(0, 1.25, -0.4))]
        if t["n"] == "leher":
            t["seg"] = [(V(-0.15, 1.08, 0.24), V(0.15, 1.08, 0.24))]
    rantai_tulang(d, "umpan", "kepala", "umpan", UMPAN, 0.012)
    for t in d:
        if t["n"] == "umpan1":
            t["seg"] = [(UMPAN[0], UMPAN[1]), (V(0, 1.45, 0.0), V(0, 1.35, 0.25))]
        if t["n"] == "umpan3":
            t["seg"] = [(UMPAN[2], UMPAN[3]), (UMPAN[3], UMPAN[3] - V(0, 0.18, 0))]
    rantai_tulang(d, "ekor", "pinggul", "ekor", EKOR, 0.045)
    for S, x in (("L", -1), ("R", 1)):
        w = J["pgl" + S]
        r = ruas_tangan(w, _maju(J, S), (-x, 0, 0.3), s=1.15, pjg=0.225)
        tulang_sirip(d, T, S, "hasta" + S, w, r, 0.075)
    c, n, r = MATA
    return d, [("kepala", cermin(c, x) + cermin(n, x) * 0.004, r, cermin(n, x), 0.85) for x in (-1, 1)]
