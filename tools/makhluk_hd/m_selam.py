"""Selam Berat: umang-umang raksasa yang menghuni lonceng selam tua. Kaki dan capit dari bawah, tentakel dan mata dari jendela pecah.
Titik lemah = dua tabung kuning di punggung lonceng."""
import numpy as np
from medan import V, satuan, basis, putar, fbm, punggung, halus
from tubuh import makhluk, Bagian, tempel, taburan, tumbuh_karang, teritip, selubung
from laut import cermin, urat, gumpal, kutil, berbutir, dekat_ruas, kaki_kitin, ruas_kitin, capit, batil, rangka_enam
from m_awak_b import tulang_capit

LC = V(0, 1.44, 0.02)                                          # pusat lonceng
JR = V(0.365, 0.400, 0.365)
JD = V(0, 1.40, -0.335)                                        # jendela utama
LEHER, KEPALA = V(0, 1.38, -0.18), V(0, 1.39, -0.26)
MATA = [V(-0.095, 1.500, -0.470), V(0.075, 1.545, -0.455)]
CAPIT = {"R": (V(-0.12, -0.45, -0.85), V(0.25, 0.8, -0.45), 0.54, 0.135), "L": (V(0.12, -0.50, -0.80), V(-0.2, 0.8, -0.5), 0.42, 0.085)}


def titik():
    J = {"badan": V(0, 0.93, 0.04), "dada": V(0, 1.06, 0.03)}
    J["kaki"] = [(V(x * (0.215, 0.245, 0.215)[k], 0.915, (-0.13, 0.03, 0.19)[k]), V(x * (0.520, 0.515, 0.440)[k], 0.99, (-0.11, 0.06, 0.33)[k]),
                  V(x * (0.625, 0.610, 0.525)[k], 0.52, (-0.16, 0.09, 0.47)[k]), V(x * (0.610, 0.580, 0.505)[k], 0.0, (-0.19, 0.10, 0.54)[k])) for x in (-1, 1) for k in range(3)]
    J["lenganR"], J["hastaR"], J["pglR"] = V(0.235, 0.955, -0.205), V(0.405, 0.735, -0.245), V(0.350, 0.590, -0.440)
    J["lenganL"], J["hastaL"], J["pglL"] = V(-0.230, 0.950, -0.205), V(-0.385, 0.735, -0.240), V(-0.330, 0.600, -0.415)
    s = []
    for x0, y0, x1, L, g in ((-0.115, -0.045, -0.20, 0.50, 1), (-0.045, -0.105, -0.06, 0.62, -1), (0.050, -0.105, 0.09, 0.56, 1), (0.115, -0.040, 0.21, 0.46, -1)):
        p = JD + V(x0, y0, 0.03)
        s.append([p, p + V(x1 * 0.25, -0.01, -0.105), p + V(x1 * 0.55, -L * 0.36, -0.150), p + V(x1 * 0.70 + 0.03 * g, -L * 0.72, -0.110), p + V(x1 * 0.75 - 0.025 * g, -L, -0.165)])
    J["sulur"] = s
    return J


@makhluk("selam_berat", 2.0, 12000, h=0.0048, ulur=0.02)
def selam_berat():
    J = titik()
    KT, DG, TB = "kitin_umang", "kulit_umang", "tembaga"

    def f_badan(b):
        F = b.lapis(DG, 0.06)
        F.el((0, 0.945, 0.03), (0.245, 0.105, 0.265))
        F.el((0, 0.905, 0.25), (0.150, 0.095, 0.130))          # perut lunak umang-umang
        for q in J["kaki"]:
            F.el(q[0], (0.078, 0.070, 0.078))
        gumpal(F, 2, 0.012)
        urat(F, (1, 0, 0), 2, 0.008)
        C = b.lapis(KT, 0.02)
        for i in range(4):
            C.el((0, 0.855 + 0.006 * i, -0.13 + 0.09 * i), (0.165 - 0.014 * i, 0.034, 0.055), putar(x=-6), k=0.008)
        berbutir(C, 3)

    def f_dada(b):
        H = b.lapis(TB, 0.02)
        H.el(LC, JR)
        H.sl((0, 1.055, 0.02), (0, 1.40, 0.02), 0.352, 0.362, 0.01, k=0.03)
        H.riak(lambda P: 0.016 * (fbm(P, 5.5, 3, 2) - 0.5), detail=False)
        for a, y, r in ((V(-0.36, 1.56, 0.10), 0, 0.085), (V(0.24, 1.76, 0.18), 0, 0.075), (V(0.35, 1.20, 0.12), 0, 0.06)):          # penyok
            H.el(a, (r, r, r), k=0.05, op="-")
        for y, R in ((1.075, 0.372), (1.385, 0.366)):          # flensa dan sabuk berpaku keling
            H.sl((0, y - 0.024, 0.02), (0, y + 0.024, 0.02), R + 0.018, r=0.008, k=0.004)
        for i in range(8):                                     # rusuk tegak
            a = (i + 0.5) / 8 * 2 * np.pi
            u = V(np.sin(a), 0, -np.cos(a))
            if u[2] > -0.75:
                H.rantai([V(0, 1.10, 0.02) + u * 0.366, V(0, 1.42, 0.02) + u * 0.372, V(0, 1.67, 0.02) + u * 0.300, V(0, 1.81, 0.02) + u * 0.150], (0.015,) * 4, k=0.004, n=6)
        P_ = b.lapis("baja:kuningan", 0.002)
        for y, R, n in ((1.075, 0.392, 26), (1.385, 0.386, 22)):
            for i in range(n):
                a = i / n * 2 * np.pi
                u = V(np.sin(a), 0, -np.cos(a))
                P_.el(V(0, y, 0.02) + u * R, (0.0125,) * 3)
        # jendela utama: bingkai tebal, lubang tembus
        d0 = V(0, 0, -1)
        H.sl(JD + V(0, 0, 0.09), JD + V(0, 0, -0.045), 0.198, 0.188, 0.008, k=0.02)
        H.tr(JD + V(0, 0, -0.045), d0, 0.180, 0.0185)
        H.el(LC, JR * 0.86, k=0.004, op="-")
        H.sl(JD + V(0, 0, 0.20), JD + V(0, 0, -0.12), 0.158, r=0.004, k=0.004, op="-")
        for i in range(10):
            a = i / 10 * 2 * np.pi + 0.3
            P_.el(JD + V(np.cos(a) * 0.181, np.sin(a) * 0.181, -0.064), (0.0145,) * 3)
        for a0, L in ((0.5, 0.10), (2.2, 0.13), (3.6, 0.08), (5.3, 0.11)):          # jeruji patah
            u = V(np.cos(a0), np.sin(a0), 0)
            H.rantai([JD + u * 0.172 + V(0, 0, -0.055), JD + u * (0.172 - L * 0.6) + V(0, 0, -0.080), JD + u * (0.172 - L) + V(0, 0.01, -0.135)], (0.0125, 0.011, 0.009), k=0.004, n=4)
        K = b.lapis("kaca_helm")
        for x in (-1, 1):                                      # jendela samping masih berlampu
            c = LC + V(x * 0.345, 0.015, -0.085)
            d = satuan(V(x, 0.02, -0.25))
            H.sl(c - d * 0.04, c + d * 0.035, 0.088, 0.080, 0.006, k=0.015)
            H.tr(c + d * 0.034, d, 0.072, 0.0125)
            H.sl(c + d * 0.015, c + d * 0.08, 0.060, r=0.002, op="-")
            K.el(c + d * 0.018, (0.063, 0.063, 0.018), basis(d))
            for t in (-0.022, 0.022):
                B = basis(d)
                H.rc(c + B[:, 0] * t - B[:, 1] * 0.066 + d * 0.040, c + B[:, 0] * t + B[:, 1] * 0.066 + d * 0.040, 0.0075, k=0.003)
        M = b.lapis("baja:tua", 0.004)                         # cincin angkat dan rantai putus
        M.sl((0, 1.80, 0.02), (0, 1.880, 0.02), 0.062, 0.050, 0.006)
        M.tr((0, 1.935, 0.02), (0.15, 0, 1), 0.052, 0.0145)
        q = V(0.052, 1.925, 0.02)
        for i in range(7):
            M.tr(q, (0.4, 0, 1) if i % 2 else (1, 0.3, 0.2), 0.0195, 0.0072)
            q = q + (V(0.026, -0.010, 0.012) if i < 2 else V(0.013 if i > 3 else 0.030, -0.030, 0.012))
        # daging menerobos retak lonceng
        G = b.lapis(DG, 0.03)
        rt = [V(-0.13, 1.79, -0.10), V(-0.22, 1.70, -0.13), V(-0.265, 1.62, -0.17), V(-0.315, 1.545, -0.10), V(-0.335, 1.46, -0.17)]
        H.rantai(rt, (0.010, 0.026, 0.034, 0.026, 0.010), k=0.004, op="-", n=5)
        G.rantai([p * V(0.97, 1, 0.97) for p in rt], (0.018, 0.040, 0.050, 0.042, 0.018), n=5)
        gumpal(G, 4, 0.016, 16)
        urat(G, (0, 1, 0), 4, 0.006)
        # tabung kuning = titik lemah
        T = b.lapis("tabung", 0.004)
        Cu = b.lapis("baja:kuningan", 0.004)
        Hh = b.lapis("cat:hitam")
        for x in (-0.105, 0.105):
            T.rc((x, 1.165, 0.470), (x, 1.560, 0.462), 0.090)
            T.rc((x, 1.560, 0.462), (x, 1.635, 0.458), 0.052, 0.028, k=0.03)
            Cu.sl((x, 1.635, 0.458), (x, 1.695, 0.456), 0.025, r=0.004)
            for y in (1.225, 1.500):
                M.sl((x, y - 0.018, 0.468), (x, y + 0.018, 0.466), 0.097, r=0.004)
        T.riak(lambda P: 0.007 * (fbm(P, 12, 3, 9) - 0.5), detail=False)
        Hh.salin(T, 0.0016, lambda P: np.maximum(np.abs(((P[0] + P[1]) % 0.07) - 0.035) - 0.0165, np.abs(P[1] - 1.36) - 0.055))
        for y in (1.225, 1.500):
            M.kt((0, y, 0.415), (0.30, 0.05, 0.075), 0.008)
        Cu.rc((-0.105, 1.680, 0.456), (0.105, 1.680, 0.456), 0.0175)
        Cu.sl((0, 1.680, 0.456), (0, 1.680, 0.525), 0.026, r=0.004)
        Rm = b.lapis("cat:merah", 0.003)
        Rm.tr((0, 1.680, 0.532), (0, 0, 1), 0.050, 0.0105)
        for a in (0, 60, 120):
            v = V(np.cos(np.radians(a)), np.sin(np.radians(a)), 0) * 0.050
            Rm.rc(V(0, 1.680, 0.532) - v, V(0, 1.680, 0.532) + v, 0.007)
        L = b.lapis("lampu_merah")
        M.sl((0, 1.575, 0.46), (0, 1.575, 0.560), 0.036, r=0.004)
        L.sl((0, 1.575, 0.52), (0, 1.575, 0.564), 0.027, r=0.004)
        S = b.lapis("karet:", 0.006)
        for x in (-1, 1):
            S.rantai([(x * 0.11, 1.690, 0.45), (x * 0.23, 1.745, 0.37), (x * 0.33, 1.66, 0.20), (x * 0.355, 1.52, 0.09)], (0.022,) * 4, k=0, n=8)
        S.riak(lambda P: 0.0022 * np.sin((P[2] + 0.6 * P[1]) * 480))
        rng = np.random.default_rng(4)
        X = b.lapis("karang_b", 0.014)
        tk = taburan(H, rng, (0.20, 1.74, -0.06), (0.6, 0.85, -0.15), 0.17, 44)
        selubung(X, rng, tk[:22], 0.045)
        tumbuh_karang(X, rng, tk[22:35], 0.085, 0.0185, 2, 0.7, 0.5)
        tk = taburan(H, rng, (-0.28, 1.17, 0.05), (-1, 0.1, 0.1), 0.13, 26)
        selubung(X, rng, tk[:14], 0.036)
        tumbuh_karang(X, rng, tk[14:22], 0.055, 0.0165, 1, 0.5, 0.5)
        teritip(b.lapis("teritip"), rng, taburan(H, rng, (0.25, 1.18, -0.26), (0.7, 0, -0.8), 0.13, 26) + taburan(H, rng, (-0.10, 1.76, 0.12), (-0.2, 1, 0.4), 0.14, 20) + taburan(H, rng, (-0.26, 1.20, -0.22), (-0.8, 0, -0.6), 0.10, 14), 0.012, 0.028)

    def f_kepala(b):
        F = b.lapis(DG, 0.04)
        F.el((0, 1.385, -0.185), (0.150, 0.145, 0.115))
        F.el((0, 1.375, -0.285), (0.118, 0.112, 0.075))
        F.el((0, 1.325, -0.360), (0.052, 0.036, 0.055), k=0.015, op="-")
        gumpal(F, 7, 0.014, 14)
        F.tanda(dekat_ruas(((-0.02, 1.325, -0.35), (0.02, 1.325, -0.35), 0.045, 0.080)))
        urat(F, (0, 1, 0), 7, 0.007)
        for m, x in zip(MATA, (-1, 1)):                        # tangkai mata keluar dari jendela
            F.rantai([V(x * 0.062, 1.425, -0.300), V(x * 0.080, (1.425 + m[1]) / 2, -0.395), m + V(0, -0.030, 0.022)], (0.034, 0.025, 0.034), k=0.02, n=6)
            K = b.lapis("mata_hitam")
            K.el(m, (0.044, 0.046, 0.044))
        for x, y, z, r in ((-0.045, 1.460, -0.338, 0.020), (0.010, 1.475, -0.336, 0.024), (0.048, 1.440, -0.348, 0.016), (-0.020, 1.425, -0.356, 0.014)):          # mata kecil bergerombol
            K = b.lapis("mata_hitam")
            K.el((x, y, z), (r,) * 3)
        C = b.lapis(KT, 0.008)
        for x in (-1, 1):                                      # kaki rahang
            for i, (u, L) in enumerate(((0.082, 0.150), (0.048, 0.120))):
                p = V(x * u, 1.345, -0.345)
                q, e = p + V(x * 0.022, -L * 0.42, -0.045), p + V(-x * u * 0.4, -L * 0.90, -0.050)
                C.rantai([p, q], (0.024, 0.021), k=0.01)
                C.rantai([q, (q + e) / 2 + V(x * 0.010, 0, -0.018), e], (0.021, 0.017, 0.005), k=0.004, n=5)
            C.rantai([V(x * 0.075, 1.395, -0.345), V(x * 0.190, 1.470, -0.545), V(x * 0.330, 1.455, -0.640), V(x * 0.430, 1.360, -0.620)], (0.015, 0.0105, 0.0078, 0.0042), n=7)
        berbutir(C, 9, 0.003, 46)

    def f_sulur(b):
        F = b.lapis(DG, 0.018)
        jr = (0.042, 0.038, 0.028, 0.018, 0.006)
        for q in J["sulur"]:
            F.rantai(q, jr, n=7)
        F.riak(lambda P: 0.006 * (fbm(P, 20, 3, 8) - 0.5), detail=False)
        urat(F, (0, 1, 0), 24)
        for q in J["sulur"]:
            batil(b, q, jr, 7, lambda p: V(-np.sign(p[0]) * 0.3, -0.25, 0.8), 5, 4, 2, besar=0.42)

    def f_lengan(b, S):
        g = 1.0 if S == "R" else 0.80
        x = 1 if S == "R" else -1
        F = b.lapis(DG, 0.02)
        a, e = J["lengan" + S], J["hasta" + S]
        F.el(a, (0.084 * g,) * 3)
        F.el(e, (0.070 * g,) * 3)
        C = b.lapis(KT, 0.015)
        ruas_kitin(C, a, e, 0.086 * g, 0.078 * g, 10, 3, (x, 0.4, -0.3))
        berbutir(C, 11, 0.0045)

    def f_hasta(b, S):
        g = 1.0 if S == "R" else 0.76
        x = 1 if S == "R" else -1
        e, w = J["hasta" + S], J["pgl" + S]
        F = b.lapis(DG, 0.02)
        F.el(w, (0.066 * g,) * 3)
        C = b.lapis(KT, 0.015)
        ruas_kitin(C, e, w, 0.082 * g, 0.074 * g, 12, 2, (x, 0.5, 0))
        berbutir(C, 13, 0.0045)
        d, n, L, t = CAPIT[S]
        capit(b, w, d, n, L, t, KT, gerigi=6 if S == "R" else 5)
        rng = np.random.default_rng(7 + x)
        teritip(b.lapis("teritip"), rng, taburan(C, rng, w + satuan(V(d)) * L * 0.25 + V(x * t, 0, 0), (x, 0.2, 0), t * 0.5, 8, 0.12), 0.009, 0.018)

    d = [Bagian("badan", None, J["badan"], f_badan, 0.8), Bagian("dada", "badan", J["dada"], f_dada, 4.6), Bagian("kepala", "dada", LEHER, f_kepala, 1.6, h=0.0034), Bagian("sulur", "kepala", JD, f_sulur, 1.2, h=0.0034)]
    for S in "LR":
        d += [Bagian("lengan" + S, "badan", J["lengan" + S], lambda b, S=S: f_lengan(b, S), 0.55), Bagian("hasta" + S, "lengan" + S, J["hasta" + S], lambda b, S=S: f_hasta(b, S), 1.7 if S == "R" else 1.2, h=0.0038)]
    for i, q in enumerate(J["kaki"]):
        d.append(Bagian("kaki%d" % (i + 1), "badan", q[0], lambda b, q=q, i=i: kaki_kitin(b, *q, 0.054, KT, DG, i * 7, 2), 0.72, h=0.0040))
    return d


def rangka():
    from rupa_data import T
    J = titik()
    d = rangka_enam((J["badan"], V(0, 0.95, -0.1)), J["dada"], LEHER, KEPALA, V(0, 1.42, -0.42), J["kaki"], None, 1.0,
                    seg_badan=[(V(0, 0.92, -0.1), V(0, 0.92, 0.3)), (V(-0.2, 0.92, 0.04), V(0.2, 0.92, 0.04))], seg_dada=[(V(0, 1.1, 0.05), V(0, 1.9, 0.05))],
                    seg_kepala=[(V(0, 1.39, -0.27), V(0, 1.30, -0.42)), (V(-0.08, 1.38, -0.33), V(0.08, 1.38, -0.33))])
    for t in d:
        if t["n"] == "dada":
            t["r"] = 0.012
    for i, (S, x) in enumerate((("L", -1), ("R", 1))):
        d.append(T("tangkai" + S, "kepala", "kepala", (x * 0.066, 1.435, -0.32), MATA[i], 0.010, [(V(x * 0.078, 1.46, -0.38), MATA[i])]))
        d.append(T("sungut" + S, "kepala", "kepala", (x * 0.10, 1.41, -0.39), (x * 0.430, 1.360, -0.620), 0.010, [(V(x * 0.12, 1.425, -0.43), V(x * 0.19, 1.47, -0.545)), (V(x * 0.19, 1.47, -0.545), V(x * 0.33, 1.455, -0.64)), (V(x * 0.33, 1.455, -0.64), V(x * 0.43, 1.36, -0.62))]))
        d.append(T("lengan" + S, "dada", "lengan" + S, J["lengan" + S], J["hasta" + S], 0.022))
        d.append(T("hasta" + S, "lengan" + S, "hasta" + S, J["hasta" + S], J["pgl" + S], 0.020))
        tulang_capit(d, T, S, "hasta" + S, J["pgl" + S], CAPIT[S], 0.026)
    for g, q in enumerate(J["sulur"]):
        n = "sulur%d_" % (g + 1)
        d.append(T(n + "1", "kepala", "sulur", q[0], q[2], 0.018, [(q[0], q[1]), (q[1], q[2])]))
        d.append(T(n + "2", n + "1", "sulur", q[2], q[4], 0.018, [(q[2], q[3]), (q[3], q[4])]))
    return d, [("tangkai" + S, MATA[i] + V(x * 0.008, 0.002, -0.010), 0.042, satuan(V(x * 0.30, 0.05, -1)), 1.0) for i, (S, x) in enumerate((("L", -1), ("R", 1)))]
