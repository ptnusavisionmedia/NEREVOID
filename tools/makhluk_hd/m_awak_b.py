"""awak_b: kepiting kenari raksasa. Enam kaki, satu capit penghancur, mata bertangkai, alat mulut bergerak, karang tumbuh di cangkang."""
import numpy as np
from medan import V, satuan, putar, fbm, punggung, halus
from tubuh import makhluk, Bagian, taburan, teritip, tumbuh_karang, selubung
from laut import cermin, urat, gumpal, berbutir, dekat_ruas, sepanjang, kaki_kitin, ruas_kitin, capit, rangka_enam, rantai_tulang

EKOR = [V(0, 0.93, 0.36), V(0, 0.84, 0.55), V(0, 0.66, 0.66), V(0, 0.50, 0.60)]
MATA = [V(-0.155, 1.665, -0.330), V(0.165, 1.600, -0.355)]
LEHER, KEPALA = V(0, 1.14, -0.20), V(0, 1.16, -0.27)


def titik():
    J = {"badan": V(0, 0.88, 0.14), "dada": V(0, 0.98, 0.02)}
    kaki = []
    for x in (-1, 1):
        for k in range(3):
            a = V(x * (0.215, 0.245, 0.215)[k], 0.86, (-0.07, 0.10, 0.27)[k])
            l = V(x * (0.470, 0.470, 0.400)[k], (0.99, 1.05, 1.02)[k], (-0.05, 0.13, 0.42)[k])
            s = V(x * (0.585, 0.560, 0.480)[k], (0.52, 0.52, 0.51)[k], (-0.09, 0.17, 0.58)[k])
            u = V(x * (0.570, 0.530, 0.460)[k], 0.0, (-0.11, 0.19, 0.66)[k])
            kaki.append((a, l, s, u))
    J["kaki"] = kaki
    J["lenganR"], J["hastaR"], J["pglR"] = V(0.285, 1.05, -0.16), V(0.420, 0.80, -0.20), V(0.375, 0.635, -0.385)
    J["lenganL"], J["hastaL"], J["pglL"] = V(-0.275, 1.04, -0.16), V(-0.385, 0.80, -0.19), V(-0.335, 0.655, -0.345)
    return J


CAPIT = {"R": (V(-0.10, -0.50, -0.80), V(0.25, 0.75, -0.50), 0.62, 0.150), "L": (V(0.12, -0.55, -0.75), V(-0.2, 0.75, -0.55), 0.36, 0.064)}


@makhluk("awak_b", 1.75, 11500, h=0.0044, ulur=0.018)
def awak_b():
    J = titik()
    KT, DG = "kitin_kepiting", "kulit_umang"

    def f_badan(b):
        F = b.lapis(DG, 0.05)
        F.el((0, 0.85, 0.13), (0.225, 0.095, 0.275))
        for a, *_ in J["kaki"]:
            F.el(a, (0.075, 0.068, 0.072))
        urat(F, (1, 0, 0), 3)
        C = b.lapis(KT, 0.035)
        for i in range(4):                                     # ruas perut kitin di bawah
            C.el((0, 0.785 + 0.008 * i, -0.04 + 0.10 * i), (0.150 - 0.012 * i, 0.034, 0.058), putar(x=-8), k=0.008)
        C.rantai([V(0, 0.95, 0.28), EKOR[0]], (0.175, 0.150))
        berbutir(C, 4, 0.004)

    def f_ekor(b):
        C = b.lapis(KT, 0.012)
        for i, (p, w) in enumerate(((V(0, 0.925, 0.40), 0.168), (V(0, 0.895, 0.49), 0.155), (V(0, 0.835, 0.565), 0.140), (V(0, 0.755, 0.615), 0.124), (V(0, 0.670, 0.635), 0.108))):
            C.el(p, (w, w * 0.62, 0.066), putar(x=-14 - 26 * i))
            for x in (-1, 1):
                q = p + V(x * w * 0.85, -0.01, 0.015)
                C.rantai([q, q + V(x * 0.05, -0.01, 0.035), q + V(x * 0.065, -0.03, 0.085)], (0.030, 0.018, 0.004), k=0.015, n=4)
        for a in (-52, -26, 0, 26, 52):                        # kipas ekor terlipat ke bawah
            d = putar(z=a) @ V(0, -1, 0)
            C.el(V(0, 0.60, 0.60) + d * 0.125, (0.052, 0.115, 0.017), putar(z=a) @ putar(x=8), k=0.006)
        berbutir(C, 6, 0.005)
        F = b.lapis(DG, 0.02)
        F.rantai([V(0, 0.92, 0.36), V(0, 0.84, 0.51), V(0, 0.70, 0.57), V(0, 0.60, 0.57)], (0.13, 0.115, 0.09, 0.05))

    def f_dada(b):
        C = b.lapis(KT, 0.05)
        G = b.bantu(0.09)                                      # cangkang utama: kubah lebar, tepi depan bergerigi
        G.el((0, 1.075, 0.075), (0.375, 0.225, 0.345), putar(x=13))
        G.el((0, 1.165, -0.055), (0.285, 0.165, 0.235), putar(x=16))
        G.riak(lambda P: 0.030 * (fbm(P, 6, 3, 3) - 0.5), detail=False)
        G.riak(lambda P: -0.020 * (1 - halus(np.abs(np.abs(P[0]) - 0.115 - 0.10 * (P[2] - 0.05) ** 2 * 6), 0.004, 0.028)), detail=False)       # alur H cangkang kepiting
        G.riak(lambda P: -0.018 * (1 - halus(np.abs(P[2] - 0.055 - 0.35 * P[0] ** 2), 0.004, 0.026)) * (np.abs(P[0]) < 0.30), detail=False)
        C.salin(G, 0.0, lambda P: 0.955 - 0.18 * (P[2] - 0.1) + 0.014 * np.sin(P[0] * 60) - P[1])
        for x in (-1, 1):
            for i in range(6):                                 # duri tepi cangkang
                a = np.radians(-62 + i * 27)
                p = V(x * np.cos(a) * 0.350, 1.035 - 0.055 * np.sin(a), 0.075 + np.sin(a) * 0.315)
                o = V(x * np.cos(a), 0.28, np.sin(a) * 0.9)
                L = (0.13, 0.11, 0.10, 0.10, 0.09, 0.075)[i]
                C.rantai([p, p + o * L * 0.5, p + o * L + V(0, 0.018, -0.03)], (0.040, 0.024, 0.005), k=0.02, n=4)
        berbutir(C, 5, 0.0055, 30)
        F = b.lapis(DG, 0.05)
        F.el((0, 1.00, 0.02), (0.285, 0.125, 0.265))
        for S in "LR":
            F.el(J["lengan" + S], (0.092, 0.092, 0.092))
        urat(F, (1, 0, 0), 5)
        rng = np.random.default_rng(11)
        tk = taburan(C, rng, (-0.13, 1.30, 0.16), (-0.25, 1, 0.45), 0.15, 34)
        X = b.lapis("karang_b", 0.014)
        selubung(X, rng, tk[:18], 0.042)
        tumbuh_karang(X, rng, tk[18:29], 0.095, 0.0185, 2, 0.8, 0.5)
        teritip(b.lapis("teritip"), rng, taburan(C, rng, (0.18, 1.25, 0.10), (0.5, 1, 0.2), 0.15, 20) + taburan(C, rng, (-0.27, 1.12, -0.05), (-1, 0.5, -0.4), 0.09, 9), 0.011, 0.024)

    def f_kepala(b):
        F = b.lapis(DG, 0.03)
        F.el((0, 1.085, -0.27), (0.155, 0.125, 0.105))
        F.el((0, 1.045, -0.375), (0.070, 0.062, 0.040), k=0.015, op="-")
        F.tanda(dekat_ruas(((-0.03, 1.045, -0.36), (0.03, 1.045, -0.36), 0.055, 0.095)))
        urat(F, (0, 1, 0), 6)
        C = b.lapis(KT, 0.018)
        C.rantai([(0, 1.255, -0.20), (0, 1.262, -0.36), (0, 1.300, -0.50)], (0.085, 0.045, 0.006), n=6, pipih=((0, 1, 0), 0.7))        # moncong berduri
        for x in (-1, 1):
            C.rantai([(x * 0.085, 1.235, -0.28), (x * 0.115, 1.275, -0.39), (x * 0.120, 1.315, -0.445)], (0.042, 0.024, 0.005), n=5)
            for i in range(2):
                C.rantai([(x * 0.02, 1.275 + 0.01 * i, -0.34 - 0.06 * i), (x * 0.04, 1.315 + 0.012 * i, -0.36 - 0.065 * i), (x * 0.042, 1.345 + 0.01 * i, -0.38 - 0.07 * i)], (0.019, 0.011, 0.002), k=0.008, n=3)
        for m, x in zip(MATA, (-1, 1)):                        # tangkai mata
            C.rantai([(x * 0.115, 1.225, -0.27), V(x * 0.150, (1.225 + m[1]) / 2, -0.315), m + V(0, -0.045, 0.01)], (0.037, 0.026, 0.036), n=6)
            K = b.lapis("mata_hitam")
            K.el(m, (0.046, 0.052, 0.046))
        for x in (-1, 1):                                      # rahang kunyah berlapis: tiga pasang kaki rahang
            for i, (u, y, z, L) in enumerate(((0.120, 1.115, -0.335, 0.235), (0.083, 1.105, -0.365, 0.195), (0.045, 1.090, -0.385, 0.150))):
                p = V(x * u, y, z)
                q = p + V(x * 0.030, -L * 0.42, -0.050)
                e = p + V(-x * u * 0.35, -L * 0.86, -0.065)
                C.rantai([p, q], (0.030 - 0.004 * i, 0.027 - 0.004 * i), k=0.01)
                C.el(q, (0.030 - 0.004 * i,) * 3, k=0.006)
                C.rantai([q, (q + e) / 2 + V(x * 0.012, 0, -0.022), e], (0.025 - 0.003 * i, 0.021 - 0.003 * i, 0.006), k=0.004, n=5)
            T = b.lapis("tulang", 0.003)
            T.rantai([(x * 0.062, 1.075, -0.362), (x * 0.052, 1.030, -0.405), (x * 0.010, 1.022, -0.415)], (0.025, 0.022, 0.006), n=5)
        berbutir(C, 8, 0.003, 46)
        A = b.lapis(KT)
        for x in (-1, 1):                                      # sungut panjang
            A.rantai([(x * 0.060, 1.185, -0.345), (x * 0.150, 1.330, -0.520), (x * 0.300, 1.460, -0.560), (x * 0.440, 1.420, -0.460)], (0.020, 0.0125, 0.0085, 0.0045), n=7)

    def f_lengan(b, S):
        g = 1.0 if S == "R" else 0.66
        F = b.lapis(DG, 0.02)
        a, e = J["lengan" + S], J["hasta" + S]
        F.el(a, (0.082 * g,) * 3)
        F.el(e, (0.074 * g,) * 3)
        C = b.lapis(KT, 0.015)
        x = 1 if S == "R" else -1
        ruas_kitin(C, a, e, 0.088 * g, 0.082 * g, 10, 3, (x, 0.4, -0.3))
        berbutir(C, 11, 0.0045)

    def f_hasta(b, S):
        g = 1.0 if S == "R" else 0.62
        x = 1 if S == "R" else -1
        e, w = J["hasta" + S], J["pgl" + S]
        F = b.lapis(DG, 0.02)
        F.el(w, (0.070 * g,) * 3)
        C = b.lapis(KT, 0.015)
        ruas_kitin(C, e, w, 0.086 * g, 0.078 * g, 12, 2, (x, 0.5, 0))
        berbutir(C, 13, 0.0045)
        d, n, L, t = CAPIT[S]
        capit(b, w, d, n, L, t, KT, gerigi=6 if S == "R" else 5)
        if S == "R":
            rng = np.random.default_rng(7)
            teritip(b.lapis("teritip"), rng, taburan(C, rng, w + satuan(d) * 0.16 + V(0.16, 0, 0), (1, 0.2, 0), 0.08, 10, 0.12), 0.010, 0.020)

    d = [Bagian("badan", None, J["badan"], f_badan, 1.0), Bagian("ekor", "badan", EKOR[0], f_ekor, 0.9), Bagian("dada", "badan", J["dada"], f_dada, 2.6), Bagian("kepala", "dada", LEHER, f_kepala, 2.6, h=0.0034)]
    for S in "LR":
        d += [Bagian("lengan" + S, "dada", J["lengan" + S], lambda b, S=S: f_lengan(b, S), 0.6), Bagian("hasta" + S, "lengan" + S, J["hasta" + S], lambda b, S=S: f_hasta(b, S), 2.0 if S == "R" else 1.0, h=0.0038)]
    for i, q in enumerate(J["kaki"]):
        d.append(Bagian("kaki%d" % (i + 1), "badan", q[0], lambda b, q=q, i=i: kaki_kitin(b, *q, 0.050, KT, DG, i * 7, 2, (0.0, 1, 0.0)), 0.75, h=0.0038))
    return d


def tulang_capit(d, T, S, b, w, spek, r=0.03):
    """tangan (telapak capit) + jepit (rahang gerak; x+ = menutup)"""
    ar, bk, L, t = spek
    ar = satuan(ar)
    n = satuan(V(bk) - ar * (V(bk) @ ar))
    e = w + ar * L * 0.47 + n * t * 0.55
    um = w + ar * L * 0.97 + n * t * 0.42
    uf = w + ar * L * 0.98 - n * t * 0.12
    d.append(T("tangan" + S, "hasta" + S, b, w, w + ar * L * 0.45, r * 0.6, [(w, w + ar * L * 0.42), (w + ar * L * 0.44 - n * t * 0.5, w + ar * L * 0.74 - n * t * 0.7), (w + ar * L * 0.74 - n * t * 0.7, uf)]))
    j = T("jepit" + S, "tangan" + S, b, e, um, r * 0.4, [(e + ar * L * 0.04 + n * t * 0.1, w + ar * L * 0.72 + n * t * 1.0), (w + ar * L * 0.72 + n * t * 1.0, um)])
    j["sb"] = np.stack([np.cross(ar, -n), ar, -n], 1)
    d.append(j)


def rangka():
    from rupa_data import T
    J = titik()
    d = rangka_enam((J["badan"], V(0, 0.92, -0.02)), J["dada"], LEHER, KEPALA, V(0, 1.26, -0.42), J["kaki"], None, 1.0,
                    seg_badan=[(V(0, 0.86, -0.02), V(0, 0.86, 0.30)), (V(-0.2, 0.86, 0.1), V(0.2, 0.86, 0.1))], seg_dada=[(V(-0.25, 1.05, 0.1), V(0.25, 1.05, 0.1)), (V(0, 1.05, 0.3), V(0, 1.2, -0.15))],
                    seg_kepala=[(V(-0.12, 1.08, -0.33), V(0.12, 1.08, -0.33)), (V(0, 1.26, -0.25), V(0, 1.30, -0.5)), (V(-0.1, 0.95, -0.4), V(0.1, 0.95, -0.4))])
    rantai_tulang(d, "ekor", "badan", "ekor", EKOR, 0.03)
    for i, (S, x) in enumerate((("L", -1), ("R", 1))):
        m = MATA[i]
        d.append(T("tangkai" + S, "kepala", "kepala", (x * 0.12, 1.26, -0.28), m, 0.010, [(V(x * 0.135, 1.31, -0.29), m)]))
        d.append(T("sungut" + S, "kepala", "kepala", (x * 0.060, 1.185, -0.345), (x * 0.440, 1.420, -0.460), 0.012,
                   [(V(x * 0.09, 1.235, -0.41), V(x * 0.15, 1.33, -0.52)), (V(x * 0.15, 1.33, -0.52), V(x * 0.30, 1.46, -0.56)), (V(x * 0.30, 1.46, -0.56), V(x * 0.44, 1.42, -0.46))]))
        d.append(T("lengan" + S, "dada", "lengan" + S, J["lengan" + S], J["hasta" + S], 0.022))
        d.append(T("hasta" + S, "lengan" + S, "hasta" + S, J["hasta" + S], J["pgl" + S], 0.020))
        tulang_capit(d, T, S, "hasta" + S, J["pgl" + S], CAPIT[S], 0.03 if S == "R" else 0.018)
    return d, [("tangkai" + S, MATA[i] + V(x * 0.012, 0.004, -0.012), 0.044, satuan(V(x * 0.45, 0.10, -1)), 1.0) for i, (S, x) in enumerate((("L", -1), ("R", 1)))]
