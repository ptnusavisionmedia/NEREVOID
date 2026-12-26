"""Pemburu, subjek N-07: ikan viper yang belajar berdiri. Taring bening melewati mata, deret fotofor biru, layar punggung, ekor panjang."""
import numpy as np
from medan import V, satuan, putar, fbm, punggung, halus
from tubuh import makhluk, Bagian, tempel, taburan
from laut import (cermin, urat, gumpal, dekat_ruas, sirip, gigi, sepanjang, insang, kelopak, fotofor, kaki_selaput, tangan_sirip, ruas_tangan, tulang_sirip,
                  rangka_jinjit, rantai_tulang)

EKOR = [V(0, 1.07, 0.30), V(0, 0.96, 0.52), V(0, 0.83, 0.74), V(0, 0.75, 0.95), V(0, 0.78, 1.18)]
MATA = (V(0.079, 1.905, -0.425), satuan(V(0.80, 0.16, -0.58)), 0.046)
ATAS = [V(-0.092, 1.795, -0.270), V(-0.088, 1.812, -0.430), V(-0.060, 1.822, -0.580), V(0, 1.826, -0.650), V(0.060, 1.822, -0.580), V(0.088, 1.812, -0.430), V(0.092, 1.795, -0.270)]
BAWAH = [V(-0.090, 1.765, -0.265), V(-0.090, 1.660, -0.420), V(-0.064, 1.590, -0.600), V(0, 1.565, -0.690), V(0.064, 1.590, -0.600), V(0.090, 1.660, -0.420), V(0.090, 1.765, -0.265)]
TG = dict(s=1.30, pjg=0.30, sebar=24, tekuk=24)


def titik():
    J = {"pinggul": V(0, 1.10, 0.15), "badan": V(0, 1.19, 0.12), "dada": V(0, 1.40, 0.03), "kepala": V(0, 1.66, -0.10), "tengkorak": V(0, 1.78, -0.20), "rahang": V(0, 1.775, -0.255)}
    for S, x in (("L", -1), ("R", 1)):
        J["lengan" + S] = V(x * 0.160, 1.545, -0.040)
        J["hasta" + S] = V(x * 0.310, 1.215, 0.115)
        J["pgl" + S] = V(x * 0.290, 0.860, -0.105)
        J["paha" + S] = V(x * 0.100, 1.075, 0.145)
        J["betis" + S] = V(x * 0.195, 0.735, -0.105)
        J["mata" + S] = V(x * 0.170, 0.345, 0.215)
        J["bola" + S] = V(x * 0.185, 0.038, 0.000)
    return J


def _maju(J, S):
    return satuan(satuan(J["pgl" + S] - J["hasta" + S]) + V(0, -0.45, 0))


@makhluk("pemburu", 2.35, 11500, h=0.0044, ulur=0.018)
def pemburu():
    J = titik()
    KL, SR, GG = "kulit_viper", "sirip_viper", "gigi_kaca"

    def deret(b, F, asal, n, r, sisi, turun=0.0, bahan="fotofor"):
        """fotofor berbingkai di permukaan F"""
        t = []
        for i, p in enumerate(sepanjang(asal, n)):
            q, m = tempel(F, p, sisi, 0.16)
            if q is not None:
                t.append((q, m))
        B = b.lapis(KL, 0.006)
        for q, m in t:
            B.tr(q, m, r * 1.35, r * 0.45, k=0.004)
        fotofor(b, [q + m * r * 0.1 for q, m in t], r, bahan)

    def f_pinggul(b):
        F = b.lapis(KL, 0.05)
        F.el((0, 1.10, 0.15), (0.118, 0.105, 0.130))
        for S in "LR":
            F.el(J["paha" + S], (0.088, 0.098, 0.098))
        urat(F, (0, 1, 0), 2, 0.009)
        for x in (-1, 1):
            deret(b, F, [V(x * 0.10, 1.045, 0.05), V(x * 0.115, 1.03, 0.20)], 3, 0.0105, (x, -0.35, -0.2))

    def f_ekor(b):
        F = b.lapis(KL, 0.05)
        F.rantai([V(0, 1.10, 0.18)] + EKOR[:4] + [V(0, 0.755, 1.03)], (0.112, 0.092, 0.070, 0.052, 0.036, 0.024), n=8, pipih=((1, 0, 0), 0.80))
        urat(F, (0, 0, 1), 7, 0.008)
        q = [V(0, 0.755 + 0.012 * i, 1.00) for i in (-2, -1, 0, 1, 2)]
        sirip(b, q, [V(0, 0.755 + y, z) for y, z in ((-0.25, 1.22), (-0.125, 1.17), (0.0, 1.13), (0.13, 1.19), (0.27, 1.27))], bahan=SR, lekuk=0.4, jari=0.010)
        q = sepanjang([V(0, 1.195, 0.26), V(0, 1.045, 0.52), V(0, 0.885, 0.76), V(0, 0.795, 0.92)], 8)
        sirip(b, q, [p + V(0, 0.150 - 0.012 * i, 0.10) for i, p in enumerate(q)], bahan=SR, jari=0.0095, robek=(11, 6, 0.67))
        q = sepanjang([V(0, 0.90, 0.52), V(0, 0.775, 0.74), V(0, 0.715, 0.90)], 4)
        sirip(b, q, [p + V(0, -0.115 + 0.012 * i, 0.10) for i, p in enumerate(q)], bahan=SR, jari=0.0095)
        for x in (-1, 1):
            deret(b, F, [V(x * 0.07, 1.02, 0.30), V(x * 0.06, 0.90, 0.54), V(x * 0.045, 0.785, 0.76), V(x * 0.03, 0.735, 0.93)], 9, 0.0095, (x, -0.35, 0))

    def f_badan(b):
        F = b.lapis(KL, 0.05)
        F.rantai([V(0, 1.12, 0.14), V(0, 1.26, 0.085), V(0, 1.42, 0.015), V(0, 1.56, -0.045), J["kepala"] + V(0, 0.02, -0.01)], (0.108, 0.098, 0.132, 0.128, 0.098), n=8)
        for S, x in (("L", -1), ("R", 1)):
            F.el(J["lengan" + S] + V(-x * 0.03, 0, 0), (0.078, 0.080, 0.082))
            F.otot(V(x * 0.03, 1.40, -0.095), J["lengan" + S] + V(0, -0.02, -0.03), 0.050, k=0.03)
        for x in (-1, 1):                                      # iga menonjol di kulit tipis
            for i in range(6):
                y = 1.51 - i * 0.047
                F.rantai([V(x * 0.040, y + 0.035, 0.115 + 0.006 * i), V(x * 0.128, y, 0.045 + 0.008 * i), V(x * 0.090, y - 0.040, -0.075 + 0.012 * i)], (0.010, 0.0145, 0.008), k=0.014, n=5)
        g = insang(F, [[V(x * 0.062, 1.690 - 0.012 * i, -0.055 + 0.042 * i), V(x * 0.108, 1.625 - 0.008 * i, -0.055 + 0.036 * i), V(x * 0.090, 1.555, -0.080 + 0.036 * i)] for x in (-1, 1) for i in range(3)], 0.0105)
        F.tanda(dekat_ruas(*g))
        urat(F, (0, 1, 0), 5, 0.009)
        q = sepanjang([V(0, 1.72, 0.015), V(0, 1.56, 0.090), V(0, 1.40, 0.155), V(0, 1.25, 0.195)], 8)
        L = (0.36, 0.30, 0.25, 0.21, 0.19, 0.17, 0.16, 0.15)
        sirip(b, q, [p + satuan(V(0, 0.75 - 0.05 * i, 1.0)) * L[i] for i, p in enumerate(q)], bahan=SR, taji=0.16, jari=0.0105, robek=(11, 9, 0.67))
        for x in (-1, 1):
            deret(b, F, [V(x * 0.075, 1.50, -0.11), V(x * 0.075, 1.38, -0.075), V(x * 0.070, 1.24, -0.005)], 6, 0.0115, (x * 0.8, -0.1, -1))
            deret(b, F, [V(x * 0.10, 1.46, 0.02), V(x * 0.10, 1.34, 0.06), V(x * 0.09, 1.20, 0.10)], 5, 0.0095, (x, 0, 0))

    def f_kepala(b):
        F = b.lapis(KL, 0.045)
        F.rantai([J["kepala"], V(0, 1.75, -0.15), V(0, 1.845, -0.235)], (0.092, 0.090, 0.098), n=6)
        F.rantai([V(0, 1.860, -0.215), V(0, 1.885, -0.340), V(0, 1.868, -0.480), V(0, 1.842, -0.620)], (0.102, 0.098, 0.074, 0.038), n=8, pipih=((0, 1, 0), 0.92))
        F.rantai(ATAS, (0.024, 0.026, 0.022, 0.020, 0.022, 0.026, 0.024), k=0.025, n=6)
        F.el((0, 1.772, -0.440), (0.062, 0.038, 0.180), k=0.02, op="-")
        for x in (-1, 1):
            F.rantai([V(x * 0.030, 1.955, -0.48), V(x * 0.082, 1.972, -0.40), V(x * 0.100, 1.945, -0.27)], (0.014, 0.027, 0.018), k=0.022)      # alis bertulang
        c, d, r = MATA
        for x in (-1, 1):
            kelopak(F, cermin(c, x), cermin(d, x), r, tebal=0.30)
        gumpal(F, 3, 0.009, 14)
        urat(F, (0, 0, 1), 9, 0.007)
        F.tanda(dekat_ruas(((0, 1.775, -0.30), (0, 1.780, -0.56), 0.040, 0.075)))
        rng = np.random.default_rng(2)
        T = b.lapis(GG, 0.0015)
        q = sepanjang(ATAS, 14, 0.10, 0.90)
        L = [0.050, 0.095, 0.060, 0.115, 0.070, 0.155, 0.130, 0.130, 0.155, 0.070, 0.115, 0.060, 0.095, 0.050]
        gigi(T, q + V(0, -0.012, 0), [satuan(V(p[0] * 1.2, -1, -0.10)) for p in q], L, 0.0092, (0, 0, -0.5), rng, 0.08)
        for x in (-1, 1):                                      # fotofor bawah mata
            deret(b, F, [V(x * 0.095, 1.835, -0.47), V(x * 0.102, 1.825, -0.38), V(x * 0.10, 1.835, -0.28)], 4, 0.0105, (x, -0.2, 0))
        # sungut punggung panjang berujung cahaya
        D = b.lapis(KL, 0.012)
        D.rantai([V(0, 1.930, -0.20), V(0, 2.120, -0.100), V(0, 2.270, 0.020), V(0, 2.310, 0.200)], (0.022, 0.0135, 0.0095, 0.0075), n=8)
        U = b.lapis("fotofor", 0.006)
        U.el((0, 2.305, 0.225), (0.022, 0.024, 0.032))
        for x in (-1, 1):                                      # duri tutup insang
            for i in range(3):
                p = V(x * 0.095, 1.80 - 0.045 * i, -0.17 + 0.01 * i)
                D.rantai([p, p + V(x * 0.045, 0.004, 0.05), p + V(x * 0.060, 0.012, 0.115 - 0.02 * i)], (0.020, 0.011, 0.002), k=0.012, n=4)

    def f_rahang(b):
        F = b.lapis(KL, 0.022)
        F.rantai(BAWAH, (0.028, 0.031, 0.026, 0.026, 0.026, 0.031, 0.028), n=7)
        F.rantai([V(0, 1.725, -0.275), V(0, 1.640, -0.420), V(0, 1.578, -0.610)], (0.066, 0.052, 0.034), n=7, pipih=((0, 1, 0.5), 0.55))
        F.el((0, 1.705, -0.435), (0.056, 0.050, 0.175), putar(x=-24), k=0.02, op="-")
        gumpal(F, 5, 0.008, 14)
        urat(F, (0, 0, 1), 10, 0.006)
        F.tanda(dekat_ruas(((0, 1.710, -0.32), (0, 1.630, -0.56), 0.036, 0.066)))
        rng = np.random.default_rng(6)
        T = b.lapis(GG, 0.0015)
        q = sepanjang(BAWAH, 14, 0.12, 0.88)
        L = [0.060, 0.120, 0.075, 0.160, 0.095, 0.270, 0.215, 0.215, 0.270, 0.095, 0.160, 0.075, 0.120, 0.060]
        gigi(T, q + V(0, 0.012, 0.004), [satuan(V(p[0] * 1.6, 1, 0.02)) for p in q], L, 0.0110, (0, 0, -0.55), rng, 0.06, n=6)
        S = b.lapis(KL, 0.008)                                 # umbai dagu panjang
        S.rantai([V(0, 1.565, -0.655), V(0, 1.470, -0.690), V(0.010, 1.360, -0.650), V(0, 1.270, -0.690)], (0.016, 0.0095, 0.0075, 0.006), n=7)
        U = b.lapis("fotofor", 0.004)
        U.el((0, 1.250, -0.695), (0.018, 0.026, 0.018))

    def f_lengan(b, S):
        x = 1 if S == "R" else -1
        F = b.lapis(KL, 0.025)
        a, e = J["lengan" + S], J["hasta" + S]
        F.rc(a, e, 0.056, 0.036)
        F.otot(a, e, 0.066, k=0.025)
        F.el(e, (0.041,) * 3)
        urat(F, e - a, 11, 0.008)
        q = [a + (e - a) * u + V(x * 0.028, 0.0, 0.030) for u in (0.40, 0.68, 0.98)]
        sirip(b, q, [p + V(x * 0.040, -0.01, 0.120) for p in q], bahan=SR)

    def f_hasta(b, S):
        x = 1 if S == "R" else -1
        F = b.lapis(KL, 0.022)
        e, w = J["hasta" + S], J["pgl" + S]
        F.rc(e, w, 0.039, 0.027)
        F.otot(e, w, 0.050, k=0.02)
        tangan_sirip(b, F, w, _maju(J, S), (-x, 0, 0.3), r=0.0125, cakar=0.115, selaput=SR, isi=0.45, **TG)
        urat(F, w - e, 12, 0.007)
        q = [e + (w - e) * u + V(x * 0.018, 0, 0.026) for u in (0.03, 0.32, 0.62)]
        sirip(b, q, [p + V(x * 0.050, 0.045, 0.130 - 0.03 * i) for i, p in enumerate(q)], bahan=SR, taji=0.25)
        deret(b, F, [e + (w - e) * 0.2 + V(x * 0.03, 0, 0), e + (w - e) * 0.85 + V(x * 0.02, 0, 0)], 4, 0.0080, (x, 0, 0))

    def f_paha(b, S):
        x = 1 if S == "R" else -1
        F = b.lapis(KL, 0.03)
        a, e = J["paha" + S], J["betis" + S]
        F.rc(a, e, 0.086, 0.046)
        F.otot(a, e, 0.104, k=0.04, puncak=0.35)
        F.el(e, (0.048,) * 3)
        urat(F, e - a, 14, 0.009)
        deret(b, F, [a + (e - a) * 0.25 + V(x * 0.05, 0, 0), a + (e - a) * 0.9 + V(x * 0.03, 0, 0)], 4, 0.0095, (x, 0, 0.1))

    def f_betis(b, S):
        x = 1 if S == "R" else -1
        F = b.lapis(KL, 0.022)
        a, e = J["betis" + S], J["mata" + S]
        F.rc(a, e, 0.043, 0.026)
        F.otot(a, e, 0.056, k=0.025, puncak=0.32)
        kaki_selaput(b, F, e, J["bola" + S], -x * 8, 3, 0.235, 58, 0.0205, 0.070, SR)
        urat(F, e - a, 15, 0.007)
        q = [a + (e - a) * u + V(0, 0, 0.026) for u in (0.45, 0.72, 1.0)]
        sirip(b, q, [p + V(x * 0.01, 0.035, 0.110) for p in q], bahan=SR)

    d = [Bagian("pinggul", None, J["pinggul"], f_pinggul, 0.6), Bagian("ekor", "pinggul", EKOR[0], f_ekor, 1.5), Bagian("badan", "pinggul", J["badan"], f_badan, 2.0),
         Bagian("kepala", "badan", J["kepala"], f_kepala, 2.6, h=0.0032), Bagian("rahang", "kepala", J["rahang"], f_rahang, 1.9, h=0.0030)]
    for S in "LR":
        d += [Bagian("lengan" + S, "badan", J["lengan" + S], lambda b, S=S: f_lengan(b, S), 0.5), Bagian("hasta" + S, "lengan" + S, J["hasta" + S], lambda b, S=S: f_hasta(b, S), 1.25, h=0.0034),
              Bagian("paha" + S, "pinggul", J["paha" + S], lambda b, S=S: f_paha(b, S), 0.55), Bagian("betis" + S, "paha" + S, J["betis" + S], lambda b, S=S: f_betis(b, S), 1.0, h=0.0036)]
    return d


def rangka():
    from rupa_data import T
    J = titik()
    kaki = {S: (J["mata" + S], J["bola" + S], (8 if S == "L" else -8), 0.27) for S in "LR"}
    d = rangka_jinjit(J, J["dada"], J["tengkorak"], V(0, 1.92, -0.35), (J["rahang"], V(0, 1.57, -0.66)), kaki, 0.85)
    for t in d:
        if t["n"] == "kepala":
            t["seg"] = [(V(0, 1.86, -0.24), V(0, 1.84, -0.62)), (V(-0.08, 1.9, -0.35), V(0.08, 1.9, -0.35)), (V(-0.12, 1.77, -0.13), V(0.12, 1.77, -0.13))]
        if t["n"] == "leher":
            t["seg"] = [(J["kepala"], V(0, 1.76, -0.16))]
    d.append(T("layar1", "kepala", "kepala", V(0, 1.96, -0.19), V(0, 2.18, -0.06), 0.012))
    d.append(T("layar2", "layar1", "kepala", V(0, 2.18, -0.06), V(0, 2.30, 0.22), 0.012, [(V(0, 2.18, -0.06), V(0, 2.27, 0.02)), (V(0, 2.27, 0.02), V(0, 2.31, 0.23))]))
    d.append(T("janggut", "rahang", "rahang", V(0, 1.530, -0.675), V(0, 1.24, -0.695), 0.010))
    rantai_tulang(d, "ekor", "pinggul", "ekor", EKOR, 0.045)
    for S, x in (("L", -1), ("R", 1)):
        w = J["pgl" + S]
        tulang_sirip(d, T, S, "hasta" + S, w, ruas_tangan(w, _maju(J, S), (-x, 0, 0.3), **TG), 0.115)
    c, n, r = MATA
    return d, [("kepala", cermin(c, x) + cermin(n, x) * 0.006, r, cermin(n, x), 0.88) for x in (-1, 1)]
