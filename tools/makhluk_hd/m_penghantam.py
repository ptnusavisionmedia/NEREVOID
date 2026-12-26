"""Penghantam: hiu martil raksasa berkaki. Kepala martil melebar dengan mata di kedua ujung, rahang bergerigi di bawahnya,
sirip punggung tinggi, ekor sabit, satu lengan menjadi gada karang dan teritip."""
import numpy as np
from medan import V, satuan, putar, fbm, punggung, halus
from tubuh import makhluk, Bagian, taburan, teritip
from laut import (cermin, urat, gumpal, kutil, dekat_ruas, sirip, gigi, sepanjang, insang, kelopak, kaki_selaput, tangan_sirip, ruas_tangan, tulang_sirip,
                  rangka_jinjit, rantai_tulang)

EKOR = [V(0, 1.10, 0.36), V(0, 0.92, 0.64), V(0, 0.78, 0.92), V(0, 0.74, 1.18), V(0, 0.77, 1.40)]
MATA = (V(0.612, 1.855, -0.445), satuan(V(0.90, 0.05, -0.42)), 0.046)
ENGSEL = V(0, 1.735, -0.20)
MARTIL = [V(-0.605, 1.850, -0.415), V(-0.40, 1.860, -0.455), V(-0.19, 1.865, -0.465), V(0, 1.860, -0.485), V(0.19, 1.865, -0.465), V(0.40, 1.860, -0.455), V(0.605, 1.850, -0.415)]


def titik():
    J = {"pinggul": V(0, 1.08, 0.22), "badan": V(0, 1.26, 0.19), "dada": V(0, 1.48, 0.11), "kepala": V(0, 1.74, -0.01), "tengkorak": V(0, 1.82, -0.16), "rahang": ENGSEL}
    for S, x in (("L", -1), ("R", 1)):
        J["lengan" + S] = V(x * 0.440, 1.600, 0.040)
        J["hasta" + S] = V(x * 0.700, 1.170, 0.060)
        J["pgl" + S] = V(x * 0.700, 0.775, -0.180)
        J["paha" + S] = V(x * 0.235, 1.060, 0.215)
        J["betis" + S] = V(x * 0.390, 0.660, -0.120)
        J["mata" + S] = V(x * 0.355, 0.285, 0.240)
        J["bola" + S] = V(x * 0.385, 0.062, 0.030)
    return J


def _maju(J, S):
    return satuan(satuan(J["pgl" + S] - J["hasta" + S]) + V(0, -0.45, -0.1))


def _gada(J):
    w = J["pglR"]
    return w, w + satuan(w - J["hastaR"] + V(0, -0.20, -0.02)) * 0.30


@makhluk("penghantam", 2.3, 12000, h=0.0055, ulur=0.020)
def penghantam():
    J = titik()
    KL, SR, GG = "kulit_hiu", "sirip_hiu", "gigi_kaca"

    def f_pinggul(b):
        F = b.lapis(KL, 0.09)
        F.el((0, 1.10, 0.21), (0.265, 0.185, 0.225))
        for S in "LR":
            F.el(J["paha" + S], (0.15, 0.16, 0.155))
        urat(F, (0, 1, 0), 3)

    def f_badan(b):
        F = b.lapis(KL, 0.11)
        F.rantai([V(0, 1.10, 0.21), V(0, 1.29, 0.17), V(0, 1.49, 0.12), V(0, 1.66, 0.04), V(0, 1.76, -0.06)], (0.235, 0.265, 0.330, 0.245, 0.185), n=8)
        F.el((0, 1.55, 0.09), (0.415, 0.265, 0.285), putar(x=-14))              # bongkok bahu
        for S in "LR":
            F.el(J["lengan" + S], (0.155, 0.165, 0.160), k=0.07)
        for x in (-1, 1):                                        # ruas otot dada
            for i in range(3):
                F.el((x * 0.14, 1.52 - 0.13 * i, -0.135 + 0.055 * i), (0.135 - 0.018 * i, 0.075 - 0.008 * i, 0.070), putar(x=-16, z=-x * 10), k=0.025)
        g = insang(F, [[V(x * (0.235 + 0.008 * i), 1.79 - 0.012 * i, -0.085 + 0.056 * i), V(x * (0.262 + 0.010 * i), 1.69 - 0.010 * i, -0.060 + 0.056 * i), V(x * (0.245 + 0.010 * i), 1.60 - 0.012 * i, -0.085 + 0.056 * i)]
                        for x in (-1, 1) for i in range(5)], 0.017)
        F.tanda(dekat_ruas(*g))
        gumpal(F, 5, 0.018, 6)
        urat(F, (0, 1, 0.3), 5, 0.007)
        rng = np.random.default_rng(3)
        teritip(b.lapis("teritip"), rng, taburan(F, rng, (-0.26, 1.80, 0.20), (-0.7, 0.7, 0.6), 0.16, 26), 0.014, 0.034)
        teritip(b.lapis("teritip"), rng, taburan(F, rng, (0.22, 1.36, 0.33), (0.5, 0.1, 1), 0.11, 11), 0.011, 0.024)
        K = b.lapis("tulang", 0.008)                             # mata kail dan tulang patah tertancap di punggung
        for p, q in (((0.20, 1.74, 0.20), (0.33, 1.95, 0.32)), ((0.12, 1.55, 0.34), (0.20, 1.66, 0.55)), ((-0.17, 1.45, 0.33), (-0.30, 1.52, 0.52))):
            p, q = V(p), V(q)
            K.rantai([p, (p + q) / 2 + V(0, 0.03, 0), q], (0.030, 0.020, 0.004), n=5)
        # sirip punggung tinggi: tebal berdaging di pangkal
        U = b.lapis(KL, 0.035)
        U.rantai([V(0, 1.72, 0.14), V(0, 1.96, 0.27), V(0, 2.12, 0.37), V(0, 2.28, 0.49)], (0.090, 0.055, 0.034, 0.008), n=6, pipih=((1, 0, 0), 0.38))
        q = [V(0, 1.70, 0.30), V(0, 1.82, 0.31), V(0, 1.96, 0.33), V(0, 2.10, 0.40), V(0, 2.22, 0.46)]
        sirip(b, q, [V(0, 1.55, 0.60), V(0, 1.72, 0.52), V(0, 1.89, 0.49), V(0, 2.05, 0.50), V(0, 2.23, 0.53)], tebal=0.014, jari=0.022, bahan=SR, taji=0.05, pendar=0.0, lekuk=0.3, robek=(9, 5, 0.69))
        q = [V(0, 1.30, 0.42), V(0, 1.24, 0.41), V(0, 1.18, 0.40)]
        sirip(b, q, [V(0, 1.45, 0.60), V(0, 1.34, 0.63), V(0, 1.22, 0.58)], tebal=0.010, jari=0.017, bahan=SR, pendar=0.0)

    def f_ekor(b):
        F = b.lapis(KL, 0.06)
        F.rantai([V(0, 1.14, 0.24)] + EKOR, (0.200, 0.185, 0.128, 0.084, 0.056, 0.042), n=8, pipih=((1, 0, 0), 0.78))
        urat(F, (0, 0, 1), 7)
        e = EKOR[-1]
        U = b.lapis(KL, 0.02)
        atas = [e, e + V(0, 0.22, 0.14), e + V(0, 0.45, 0.24), e + V(0, 0.66, 0.29)]
        bawah = [e, e + V(0, -0.16, 0.11), e + V(0, -0.32, 0.18), e + V(0, -0.46, 0.21)]
        U.rantai(atas, (0.055, 0.035, 0.022, 0.006), n=6, pipih=((1, 0, 0), 0.4))
        U.rantai(bawah, (0.050, 0.032, 0.018, 0.005), n=6, pipih=((1, 0, 0), 0.4))
        sirip(b, atas, [e + V(0, 0.02, 0.17), e + V(0, 0.16, 0.30), e + V(0, 0.36, 0.33), e + V(0, 0.63, 0.31)], tebal=0.011, jari=0.016, bahan=SR, taji=0.03, pendar=0.0, lekuk=0.3, robek=(10, 8, 0.68))
        sirip(b, bawah, [e + V(0, -0.02, 0.17), e + V(0, -0.13, 0.25), e + V(0, -0.27, 0.27), e + V(0, -0.44, 0.23)], tebal=0.011, jari=0.016, bahan=SR, taji=0.03, pendar=0.0, lekuk=0.3)
        for x in (-1, 1):
            q = [V(x * 0.11, 0.98, 0.56), V(x * 0.09, 0.90, 0.68), V(x * 0.07, 0.83, 0.80)]
            sirip(b, q, [V(x * 0.34, 0.80, 0.68), V(x * 0.29, 0.73, 0.83), V(x * 0.18, 0.72, 0.93)], tebal=0.010, jari=0.017, bahan=SR, pendar=0.0)

    def f_kepala(b):
        F = b.lapis(KL, 0.07)
        F.el((0, 1.815, -0.175), (0.205, 0.155, 0.215), putar(x=12))
        F.el((0, 1.850, -0.33), (0.215, 0.100, 0.175))
        F.rantai(MARTIL, (0.092, 0.092, 0.125, 0.145, 0.125, 0.092, 0.092), n=8, pipih=((0, 1, 0), 0.52), k=0.05)
        for x in (-1, 1):                                        # bonggol ujung martil
            F.el((x * 0.585, 1.850, -0.405), (0.085, 0.064, 0.105), putar(y=x * 14))
        F.el((0, 1.705, -0.345), (0.175, 0.088, 0.170), k=0.022, op="-")
        F.tanda(dekat_ruas(((-0.07, 1.74, -0.33), (0.07, 1.74, -0.33), 0.095, 0.155)))
        c, d, r = MATA
        for x in (-1, 1):
            kelopak(F, cermin(c, x), cermin(d, x), r, tebal=0.45)
            F.el((x * 0.29, 1.858, -0.565), (0.055, 0.012, 0.030), putar(y=-x * 16), k=0.012, op="-")          # lubang hidung memanjang
        for i in range(3):                                       # bekas luka di dahi
            F.rantai([V(-0.30 + 0.05 * i, 1.93, -0.50 + 0.07 * i), V(-0.15 + 0.05 * i, 1.945, -0.42 + 0.07 * i)], (0.006, 0.006), k=0.006, op="-", n=3)
        urat(F, (1, 0, 0.1), 2, 0.006)
        rng = np.random.default_rng(1)
        teritip(b.lapis("teritip"), rng, taburan(F, rng, (0.37, 1.93, -0.42), (0.2, 1, 0), 0.11, 14), 0.011, 0.026)
        T = b.lapis(GG, 0.0022)
        q = [V(np.sin(a) * 0.170, 1.755 - 0.012 * np.cos(a), -0.305 - np.cos(a) * 0.175) for a in np.radians(np.linspace(-100, 100, 19))]
        gigi(T, q, [satuan(V(-p[0] * 0.35, -1, 0.05)) for p in q], [0.052, 0.070, 0.056, 0.080, 0.062, 0.088, 0.066, 0.092, 0.072, 0.096, 0.072, 0.092, 0.066, 0.088, 0.062, 0.080, 0.056, 0.070, 0.052], 0.0175, (0, 0, 0.18), rng, 0.08)
        q = [V(np.sin(a) * 0.125, 1.758, -0.295 - np.cos(a) * 0.135) for a in np.radians(np.linspace(-85, 85, 13))]
        gigi(T, q, (0, -1, 0.35), 0.050, 0.012, (0, 0, 0.2), rng)

    def f_rahang(b):
        F = b.lapis(KL, 0.055)
        F.el((0, 1.685, -0.175), (0.175, 0.105, 0.145))
        F.rantai([V(-0.150, 1.66, -0.20), V(-0.115, 1.585, -0.36), V(0, 1.555, -0.425), V(0.115, 1.585, -0.36), V(0.150, 1.66, -0.20)], (0.062, 0.050, 0.048, 0.050, 0.062), k=0.04, n=8)
        F.el((0, 1.60, -0.27), (0.135, 0.052, 0.155), putar(x=-18))
        F.el((0, 1.665, -0.31), (0.110, 0.060, 0.140), putar(x=-18), k=0.022, op="-")
        F.tanda(dekat_ruas(((-0.05, 1.64, -0.30), (0.05, 1.64, -0.30), 0.075, 0.125)))
        urat(F, (0, 0.2, 1), 6, 0.006)
        G = b.lapis("daging", 0.02)
        G.rantai([(0, 1.655, -0.18), (0, 1.625, -0.28), (0, 1.60, -0.36)], (0.060, 0.052, 0.024), pipih=((0, 1, 0), 0.5))
        T = b.lapis(GG, 0.0022)
        rng = np.random.default_rng(4)
        q = sepanjang([V(-0.150, 1.70, -0.24), V(-0.112, 1.625, -0.385), V(0, 1.595, -0.452), V(0.112, 1.625, -0.385), V(0.150, 1.70, -0.24)], 17, 0.04, 0.96)
        L = [0.045, 0.060, 0.050, 0.072, 0.055, 0.080, 0.062, 0.086, 0.070, 0.086, 0.062, 0.080, 0.055, 0.072, 0.050, 0.060, 0.045]
        gigi(T, q, [satuan(V(-p[0] * 0.35, 1, 0.18)) for p in q], L, 0.0160, (0, 0, 0.15), rng, 0.08)

    def f_lengan(b, S):
        x = 1 if S == "R" else -1
        F = b.lapis(KL, 0.05)
        a, e = J["lengan" + S], J["hasta" + S]
        F.rc(a, e, 0.135, 0.090)
        F.otot(a, e, 0.155, k=0.06, puncak=0.35)
        F.el(e, (0.096,) * 3)
        gumpal(F, 11 + x, 0.012)
        urat(F, e - a, 11)
        rng = np.random.default_rng(20 + x)
        teritip(b.lapis("teritip"), rng, taburan(F, rng, a + V(x * 0.11, 0.05, 0), (x, 0.6, 0), 0.10, 12), 0.012, 0.028)

    def f_hasta(b, S):
        e, w = J["hasta" + S], J["pgl" + S]
        x = 1 if S == "R" else -1
        F = b.lapis(KL, 0.04)
        F.el(e, (0.090,) * 3)
        F.rc(e, w, 0.092, 0.070)
        F.otot(e, w, 0.120, k=0.05, puncak=0.45)
        urat(F, w - e, 12)
        q = [e + (w - e) * u + V(x * 0.06, 0, 0.05) for u in (0.0, 0.3, 0.6)]
        sirip(b, q, [e + V(x * 0.26, 0.09, 0.30), e + (w - e) * 0.34 + V(x * 0.24, -0.03, 0.30), e + (w - e) * 0.66 + V(x * 0.17, -0.06, 0.22)], tebal=0.011, jari=0.019, bahan=SR, pendar=0.0, robek=(10, 15 + x, 0.69))
        if S == "L":
            tangan_sirip(b, F, w, _maju(J, S), (-x, 0, 0.35), s=2.2, pjg=0.26, r=0.015, cakar=0.07, selaput=SR)
            return
        a, c = _gada(J)                                        # gada: gumpalan karang, teritip, dan tulang
        K = b.lapis("karang", 0.03)
        K.rantai([a + (a - e) * 0.02, (a + c) / 2, c], (0.085, 0.135, 0.175), n=6)
        K.el(c + V(0.02, -0.02, -0.02), (0.185, 0.175, 0.195))
        K.riak(lambda P: 0.050 * (punggung(P, 11, 3, 21) - 0.45), detail=False)
        K.riak(lambda P: 0.014 * (punggung(P, 34, 2, 5) - 0.45))
        rng = np.random.default_rng(31)
        T = b.lapis("tulang", 0.008)
        for i in range(11):
            d = satuan(V(rng.uniform(-0.3, 1), rng.uniform(-1, 0.3), rng.uniform(-1, 0.6)))
            p = c + d * 0.155
            T.rantai([p, p + d * 0.085, p + d * 0.155 + V(0, -0.02, -0.01)], (0.038, 0.020, 0.003), n=4)
        teritip(b.lapis("teritip"), rng, taburan(K, rng, c + V(0.05, 0.08, -0.08), (0.5, 0.5, -0.7), 0.17, 30), 0.014, 0.034)

    def f_paha(b, S):
        F = b.lapis(KL, 0.05)
        a, e = J["paha" + S], J["betis" + S]
        F.rc(a, e, 0.160, 0.095)
        F.otot(a, e, 0.185, k=0.07, puncak=0.35)
        F.el(e, (0.102,) * 3)
        gumpal(F, 14, 0.012)
        urat(F, e - a, 14)

    def f_betis(b, S):
        x = 1 if S == "R" else -1
        F = b.lapis(KL, 0.04)
        a, e = J["betis" + S], J["mata" + S]
        F.rc(a, e, 0.094, 0.060)
        F.otot(a + V(0, 0, 0.03), e, 0.112, k=0.05, puncak=0.35)
        kaki_selaput(b, F, e, J["bola" + S], -x * 14, 3, 0.30, 70, 0.038, 0.075, SR)
        urat(F, e - a, 15)
        q = [a + (e - a) * u + V(0, 0, 0.05) for u in (0.3, 0.6, 0.9)]
        sirip(b, q, [p + V(x * 0.05, 0.08, 0.17) for p in q], tebal=0.010, jari=0.017, bahan=SR, pendar=0.0)

    d = [Bagian("pinggul", None, J["pinggul"], f_pinggul, 0.7), Bagian("badan", "pinggul", J["badan"], f_badan, 2.0), Bagian("ekor", "pinggul", EKOR[0], f_ekor, 1.3),
         Bagian("kepala", "badan", J["kepala"], f_kepala, 2.6, h=0.0044), Bagian("rahang", "kepala", ENGSEL, f_rahang, 1.5, h=0.0044)]
    for S in "LR":
        d += [Bagian("lengan" + S, "badan", J["lengan" + S], lambda b, S=S: f_lengan(b, S), 0.7), Bagian("hasta" + S, "lengan" + S, J["hasta" + S], lambda b, S=S: f_hasta(b, S), 1.3, h=0.0048),
              Bagian("paha" + S, "pinggul", J["paha" + S], lambda b, S=S: f_paha(b, S), 0.6), Bagian("betis" + S, "paha" + S, J["betis" + S], lambda b, S=S: f_betis(b, S), 1.0, h=0.0048)]
    return d


def rangka():
    from rupa_data import T
    J = titik()
    kaki = {S: (J["mata" + S], J["bola" + S], (14 if S == "L" else -14), 0.32) for S in "LR"}
    d = rangka_jinjit(J, J["dada"], J["tengkorak"], V(0, 1.92, -0.34), (ENGSEL, V(0, 1.56, -0.43)), kaki, 1.7)
    for t in d:
        if t["n"] == "kepala":
            t["seg"] = [(MARTIL[0], MARTIL[-1]), (V(0, 1.82, -0.10), V(0, 1.86, -0.45))]
        if t["n"] == "leher":
            t["seg"] = [(V(-0.1, 1.73, -0.02), V(0.1, 1.73, -0.02))]
        if t["n"] == "dada":
            t["seg"] = [(V(0, 1.48, 0.10), V(0, 1.70, 0.03)), (V(-0.25, 1.56, 0.08), V(0.25, 1.56, 0.08)), (V(0, 1.72, 0.20), V(0, 2.26, 0.49))]
    rantai_tulang(d, "ekor", "pinggul", "ekor", EKOR, 0.07)
    for t in d:
        if t["n"] == "ekor4":
            e = EKOR[-1]
            t["seg"] = [(EKOR[-2], e), (e, e + V(0, 0.66, 0.29)), (e, e + V(0, -0.46, 0.21))]
    w = J["pglL"]
    tulang_sirip(d, T, "L", "hastaL", w, ruas_tangan(w, _maju(J, "L"), (1, 0, 0.35), s=2.2, pjg=0.26), 0.07, 0.016)
    a, c = _gada(J)
    d.append(T("tanganR", "hastaR", "hastaR", a, c, 0.10, [(a, c), (c, c + satuan(c - a) * 0.12)]))
    ct, n, r = MATA
    return d, [("kepala", cermin(ct, x) + cermin(n, x) * 0.006, r, cermin(n, x), 0.9, 1.8) for x in (-1, 1)]
