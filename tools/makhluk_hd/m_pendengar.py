"""Pendengar: lamprey laut dalam berkaki jangkung. Tanpa mata, mulut cakram bergigi melingkar, tujuh lubang insang,
dua sirip kipas raksasa sebagai telinga, tangan sirip panjang untuk meraba."""
import numpy as np
from medan import V, satuan, putar, fbm, punggung, halus
from tubuh import makhluk, Bagian, taburan, teritip
from laut import (cermin, urat, gumpal, kutil, dekat_ruas, sirip, gigi, sepanjang, insang, fotofor, kaki_selaput, tangan_sirip, ruas_tangan, tulang_sirip,
                  rangka_jinjit, rantai_tulang)

EKOR = [V(0, 0.91, 0.20), V(0, 0.80, 0.42), V(0, 0.64, 0.60), V(0, 0.54, 0.82), V(0, 0.55, 1.06)]
MULUT, R_MULUT = V(0, 1.475, -0.315), 0.128            # pusat cakram mulut
TELINGA = [V(0.130, 1.52, -0.02), V(0.330, 1.58, 0.02), V(0.545, 1.66, 0.07)]


def titik():
    J = {"pinggul": V(0, 0.91, 0.11), "badan": V(0, 1.03, 0.10), "dada": V(0, 1.18, 0.08), "kepala": V(0, 1.34, 0.04), "tengkorak": V(0, 1.45, -0.02), "rahang": V(0, 1.41, -0.12)}
    for S, x in (("L", -1), ("R", 1)):
        J["lengan" + S] = V(x * 0.200, 1.245, 0.06)
        J["hasta" + S] = V(x * 0.365, 0.980, 0.09)
        J["pgl" + S] = V(x * 0.355, 0.760, -0.130)
        J["paha" + S] = V(x * 0.115, 0.890, 0.10)
        J["betis" + S] = V(x * 0.235, 0.590, -0.120)
        J["mata" + S] = V(x * 0.200, 0.260, 0.165)
        J["bola" + S] = V(x * 0.225, 0.034, 0.00)
    return J


def _maju(J, S):
    return satuan(satuan(J["pgl" + S] - J["hasta" + S]) + V(0, -0.45, -0.05))


def _cincin(r, a0, a1, n, z=0.0):
    """titik di cakram mulut; sudut 0 = atas"""
    return [MULUT + V(np.sin(a) * r, np.cos(a) * r, z) for a in np.radians(np.linspace(a0, a1, n))]


@makhluk("pendengar", 1.9, 10500, h=0.0042, ulur=0.018)
def pendengar():
    J = titik()
    KL, SR, GG = "kulit_gua", "sirip_gua", "gigi_kaca"

    def f_pinggul(b):
        F = b.lapis(KL, 0.06)
        F.el((0, 0.93, 0.105), (0.125, 0.095, 0.120))
        for S in "LR":
            F.el(J["paha" + S], (0.072, 0.080, 0.078))
        urat(F, (0, 1, 0), 3)

    def f_badan(b):
        F = b.lapis(KL, 0.07)
        F.rantai([V(0, 0.93, 0.11), V(0, 1.06, 0.085), V(0, 1.20, 0.075), V(0, 1.33, 0.045), V(0, 1.42, 0.0)], (0.115, 0.118, 0.155, 0.118, 0.115), n=8, pipih=((1, 0, 0), 0.92))
        for S in "LR":
            F.el(J["lengan" + S], (0.062, 0.070, 0.066), k=0.04)
        for i in range(6):                                     # ruas otot belut di dada dan perut
            F.rantai([V(x, 1.22 - 0.052 * i, -0.075 + 0.004 * i * i) for x in (-0.085, 0, 0.085)], (0.008, 0.016, 0.008), k=0.012, n=5)
        g = []
        for x in (-1, 1):                                      # tujuh lubang insang lamprey
            for i in range(7):
                p = V(x * (0.108 + 0.006 * min(i, 6 - i)), 1.375 - 0.030 * i, -0.045 + 0.022 * i)
                F.el(p, (0.026, 0.012, 0.022), putar(x=25), k=0.008, op="-")
                g.append((p + V(0, 0, -0.008), p + V(0, 0, 0.008), 0.012, 0.030))
        F.tanda(dekat_ruas(*g))
        gumpal(F, 5, 0.010, 9)
        urat(F, (0, 1, 0.2), 5)
        rng = np.random.default_rng(3)
        fotofor(b, [V(x * (0.075 + 0.02 * np.sin(i)), 1.20 - 0.047 * i, 0.19 - 0.006 * i) for x in (-1, 1) for i in range(5)], 0.009)
        teritip(b.lapis("teritip"), rng, taburan(F, rng, (-0.08, 1.24, 0.22), (-0.6, 0.3, 1), 0.09, 10), 0.008, 0.018)
        q = sepanjang([V(0, 1.36, 0.135), V(0, 1.18, 0.205), V(0, 0.99, 0.19)], 6)
        sirip(b, q, [p + V(0, (0.17, 0.20, 0.15, 0.17, 0.10, 0.04)[i], (0.13, 0.19, 0.19, 0.17, 0.15, 0.10)[i]) for i, p in enumerate(q)], bahan=SR, taji=0.14, robek=(13, 7, 0.66))

    def f_ekor(b):
        F = b.lapis(KL, 0.04)
        F.rantai([V(0, 0.95, 0.12)] + EKOR, (0.092, 0.085, 0.064, 0.046, 0.030, 0.016), n=8, pipih=((1, 0, 0), 0.80))
        for i, p in enumerate(sepanjang(EKOR, 9, 0.05, 0.85)):
            F.el(p, ((0.080 - 0.0075 * i), 0.012 + 0.0, 0.012), k=0.014)
        urat(F, (0, 0, 1), 7)
        q = sepanjang(EKOR, 6, 0.28, 1.0)
        up = [p + V(0, 0.13 - 0.012 * i, 0.075) for i, p in enumerate(q)]
        sirip(b, q, up, bahan=SR, robek=(13, 11, 0.66))
        sirip(b, q[2:], [p + V(0, -0.125, 0.085) for p in q[2:]], bahan=SR, robek=(13, 12, 0.66))

    def f_kepala(b):
        F = b.lapis(KL, 0.055)
        F.el((0, 1.490, -0.085), (0.150, 0.155, 0.175), putar(x=6))
        F.rantai([V(0, 1.45, -0.02), V(0, 1.475, -0.20), MULUT + V(0, 0, 0.04)], (0.125, 0.135, 0.135), n=6)
        F.rantai(_cincin(R_MULUT, -100, 100, 13), [0.034] * 13, k=0.022, n=5)            # bibir atas
        F.el(MULUT + V(0, 0, -0.01), (0.108, 0.108, 0.135), k=0.018, op="-")
        F.tanda(dekat_ruas((MULUT + V(0, 0, -0.02), MULUT + V(0, 0, 0.09), 0.105, 0.155)))
        for i in range(4):                                     # lipatan tengkorak
            F.rantai([V(-0.09, 1.585 - 0.012 * i, -0.15 + 0.055 * i), V(0, 1.645 - 0.014 * i, -0.14 + 0.058 * i), V(0.09, 1.585 - 0.012 * i, -0.15 + 0.055 * i)], (0.010, 0.020, 0.010), k=0.016, n=5)
        for x in (-1, 1):                                      # bekas mata yang tertutup kulit
            F.el((x * 0.108, 1.545, -0.185), (0.034, 0.030, 0.034), k=0.012)
            F.el((x * 0.128, 1.548, -0.208), (0.026, 0.005, 0.014), putar(y=-x * 40), k=0.006, op="-")
        gumpal(F, 2, 0.012, 10)
        urat(F, (0, 0.2, 1), 2, 0.006)
        fotofor(b, [V(x * 0.142, 1.47 - 0.004 * i, -0.17 + 0.042 * i) for x in (-1, 1) for i in range(5)], 0.0085)
        T = b.lapis(GG, 0.002)                                 # gigi: tiga cincin
        rng = np.random.default_rng(12)
        for r, n, L, z, a, rr in ((0.126, 13, 0.070, -0.040, 92, 0.0120), (0.094, 10, 0.052, -0.004, 86, 0.0100), (0.064, 7, 0.036, 0.040, 82, 0.0080)):
            q = _cincin(r, -a, a, n, z)
            gigi(T, q, [satuan((MULUT + V(0, 0, z - 0.11)) - p) for p in q], L, rr, (0, 0, 0), rng, 0.12)
        q = sepanjang([V(0, 1.64, -0.10), V(0, 1.63, 0.02), V(0, 1.56, 0.09)], 5)
        sirip(b, q, [p + V(0, 0.20 - 0.012 * i, 0.09 + 0.035 * i) for i, p in enumerate(q)], bahan=SR, taji=0.16, robek=(13, 9, 0.67))

    def f_rahang(b):
        F = b.lapis(KL, 0.035)
        F.rantai(_cincin(R_MULUT, 92, 268, 13), [0.035] * 13, k=0.022, n=5)              # bibir bawah
        F.el((0, 1.362, -0.19), (0.105, 0.055, 0.125))
        F.el(MULUT + V(0, 0, -0.01), (0.104, 0.104, 0.130), k=0.016, op="-")
        F.tanda(dekat_ruas((MULUT + V(0, -0.05, -0.02), MULUT + V(0, -0.05, 0.08), 0.085, 0.130)))
        urat(F, (0, 0.2, 1), 6, 0.006)
        T = b.lapis(GG, 0.002)
        rng = np.random.default_rng(14)
        for r, n, L, z, a, rr in ((0.126, 12, 0.070, -0.040, 80, 0.0120), (0.094, 9, 0.052, -0.004, 74, 0.0100), (0.064, 6, 0.036, 0.040, 68, 0.0080)):
            q = _cincin(r, 180 - a, 180 + a, n, z)
            gigi(T, q, [satuan((MULUT + V(0, 0, z - 0.11)) - p) for p in q], L, rr, (0, 0, 0), rng, 0.12)
        S = b.lapis(KL, 0.012)                                 # sungut peraba di bawah mulut
        for i, a in enumerate((118, 142, 166, 194, 218, 242)):
            p = _cincin(R_MULUT + 0.015, a, a, 1)[0]
            d = satuan(p - MULUT)
            l = (0.11, 0.17, 0.22, 0.20, 0.15, 0.12)[i]
            S.rantai([p, p + d * l * 0.45 + V(0, -l * 0.25, -0.03), p + d * l * 0.60 + V(0, -l * 0.85, -0.01)], (0.017, 0.010, 0.0042), n=6)
        G = b.lapis("daging", 0.015)                           # lidah parut
        G.rantai([MULUT + V(0, -0.045, 0.085), MULUT + V(0, -0.055, 0.025), MULUT + V(0, -0.062, -0.035)], (0.045, 0.034, 0.016), n=5)

    def f_telinga(b, S):
        x = 1 if S == "R" else -1
        F = b.lapis(KL, 0.02)
        F.rantai([cermin((0.100, 1.52, -0.02), x), cermin((0.170, 1.535, -0.01), x)], (0.052, 0.030), k=0.015)
        pangkal = [cermin(p, x) for p in ((0.125, 1.585, -0.03), (0.150, 1.560, -0.015), (0.170, 1.535, -0.005), (0.170, 1.505, 0.0), (0.155, 1.470, -0.005), (0.130, 1.435, -0.015))]
        ujung = [cermin(p, x) for p in ((0.270, 1.875, 0.04), (0.450, 1.835, 0.06), (0.575, 1.680, 0.085), (0.565, 1.495, 0.08), (0.455, 1.335, 0.04), (0.285, 1.255, 0.0))]
        sirip(b, pangkal, ujung, tebal=0.0062, jari=0.017, bahan=SR, taji=0.26, pendar=0.08, lekuk=0.62, robek=(12, 4 + x, 0.68))

    def f_lengan(b, S):
        x = 1 if S == "R" else -1
        F = b.lapis(KL, 0.025)
        a, e = J["lengan" + S], J["hasta" + S]
        F.rc(a, e, 0.052, 0.032)
        F.otot(a, e, 0.056, k=0.025)
        F.el(e, (0.036,) * 3)
        urat(F, e - a, 11)
        q = [a + (e - a) * u + V(x * 0.025, 0.0, 0.025) for u in (0.45, 0.72, 0.98)]
        sirip(b, q, [p + V(x * 0.055, -0.04, 0.10) for p in q], bahan=SR)

    def f_hasta(b, S):
        F = b.lapis(KL, 0.02)
        e, w = J["hasta" + S], J["pgl" + S]
        x = 1 if S == "R" else -1
        F.rc(e, w, 0.034, 0.025)
        F.otot(e, w, 0.040, k=0.018)
        tangan_sirip(b, F, w, _maju(J, S), (-x, 0, 0.3), s=1.1, pjg=0.36, cakar=0.055, selaput=SR)
        urat(F, w - e, 12)
        q = [e + (w - e) * u + V(x * 0.015, 0, 0.022) for u in (0.05, 0.38, 0.72)]
        sirip(b, q, [p + V(x * 0.06, 0.02, 0.095 - 0.02 * i) for i, p in enumerate(q)], bahan=SR)

    def f_paha(b, S):
        F = b.lapis(KL, 0.025)
        a, e = J["paha" + S], J["betis" + S]
        F.rc(a, e, 0.074, 0.038)
        F.otot(a, e, 0.082, k=0.035, puncak=0.35)
        F.el(e, (0.042,) * 3)
        urat(F, e - a, 14)

    def f_betis(b, S):
        x = 1 if S == "R" else -1
        F = b.lapis(KL, 0.02)
        a, e = J["betis" + S], J["mata" + S]
        F.rc(a, e, 0.036, 0.022)
        F.otot(a + V(0, 0, 0.015), e, 0.040, k=0.02, puncak=0.35)
        kaki_selaput(b, F, e, J["bola" + S], -x * 18, 3, 0.235, 62, 0.0185, 0.045, SR)
        urat(F, e - a, 15)
        q = [a + (e - a) * u + V(0, 0, 0.022) for u in (0.45, 0.72, 1.0)]
        sirip(b, q, [p + V(x * 0.02, 0.03, 0.095) for p in q], bahan=SR)

    d = [Bagian("pinggul", None, J["pinggul"], f_pinggul, 0.6), Bagian("badan", "pinggul", J["badan"], f_badan, 1.7), Bagian("ekor", "pinggul", EKOR[0], f_ekor, 1.2),
         Bagian("kepala", "badan", J["kepala"], f_kepala, 3.0, h=0.0034), Bagian("rahang", "kepala", J["rahang"], f_rahang, 1.8, h=0.0034)]
    for S, x in (("L", -1), ("R", 1)):
        d += [Bagian("telinga" + S, "kepala", cermin(TELINGA[0], x), lambda b, S=S: f_telinga(b, S), 0.8, h=0.0038),
              Bagian("lengan" + S, "badan", J["lengan" + S], lambda b, S=S: f_lengan(b, S), 0.5), Bagian("hasta" + S, "lengan" + S, J["hasta" + S], lambda b, S=S: f_hasta(b, S), 1.3, h=0.0034),
              Bagian("paha" + S, "pinggul", J["paha" + S], lambda b, S=S: f_paha(b, S), 0.5), Bagian("betis" + S, "paha" + S, J["betis" + S], lambda b, S=S: f_betis(b, S), 1.1, h=0.0036)]
    return d


def rangka():
    from rupa_data import T
    J = titik()
    kaki = {S: (J["mata" + S], J["bola" + S], (18 if S == "L" else -18), 0.25) for S in "LR"}
    d = rangka_jinjit(J, J["dada"], J["tengkorak"], V(0, 1.66, -0.08), (J["rahang"], V(0, 1.34, -0.32)), kaki, 1.0)
    for t in d:
        if t["n"] == "kepala":
            t["seg"] = [(V(-0.09, 1.50, -0.08), V(0.09, 1.50, -0.08)), (V(0, 1.50, -0.02), MULUT), (V(0, 1.64, -0.08), V(0, 1.60, 0.08))]
        if t["n"] == "leher":
            t["seg"] = [(V(0, 1.33, 0.05), V(0, 1.42, 0.02))]
    rantai_tulang(d, "ekor", "pinggul", "ekor", EKOR, 0.030)
    for S, x in (("L", -1), ("R", 1)):
        a, m, e = (cermin(p, x) for p in TELINGA)
        d.append(T("telinga" + S, "kepala", "telinga" + S, a, m, 0.02, [(a, m), (a + V(0, 0.07, 0), a - V(0, 0.07, 0))]))
        d.append(T("daun" + S, "telinga" + S, "telinga" + S, m, e, 0.02, [(m, e), (m + V(0, 0.22, 0), m - V(0, 0.26, 0)), (e + V(0, 0.15, 0), e - V(0, 0.2, 0))]))
        w = J["pgl" + S]
        r = ruas_tangan(w, _maju(J, S), (-x, 0, 0.3), s=1.1, pjg=0.36)
        tulang_sirip(d, T, S, "hasta" + S, w, r, 0.055)
    return d, []
