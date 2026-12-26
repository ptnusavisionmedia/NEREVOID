"""Penyelam: belut moray raksasa. Tubuh panjang menyusur lantai, leher terangkat berbentuk S, rahang menganga bergigi jarum,
rahang kedua di kerongkongan yang bisa menyembul, sirip punggung menerus."""
import numpy as np
from medan import V, satuan, putar, fbm, punggung, halus
from tubuh import makhluk, Bagian, taburan, teritip
from laut import cermin, urat, gumpal, kutil, dekat_ruas, sirip, gigi, sepanjang, insang, fotofor, kelopak

# sumbu tubuh dari tengkuk ke ujung ekor: (y, z) dan jari-jari
SUMBU = [V(0, y, z) for y, z in ((0.69, -0.53), (0.615, -0.42), (0.41, -0.31), (0.215, -0.20), (0.158, -0.01), (0.145, 0.25), (0.135, 0.52), (0.118, 0.82), (0.098, 1.10), (0.078, 1.37), (0.062, 1.62))]
JR = [0.108, 0.122, 0.140, 0.152, 0.152, 0.140, 0.122, 0.098, 0.072, 0.046, 0.018]
MATA = (V(0.078, 0.768, -0.705), satuan(V(0.82, 0.28, -0.50)), 0.026)
ENGSEL = V(0, 0.672, -0.565)
FARING = V(0, 0.668, -0.55)
SUDUT_SIRIP = V(0.125, 0.235, -0.22)


def _di_sumbu(z):
    """titik, jari-jari, arah ke ekor, dan arah punggung pada sumbu di posisi z"""
    zs = [p[2] for p in SUMBU]
    y = np.interp(z, zs, [p[1] for p in SUMBU])
    r = np.interp(z, zs, JR)
    d = 0.03
    t = satuan(V(0, np.interp(z + d, zs, [p[1] for p in SUMBU]) - np.interp(z - d, zs, [p[1] for p in SUMBU]), 2 * d))
    return V(0, y, z), r, t, V(0, t[2], -t[1])


@makhluk("penyelam", 1.0, 11000, h=0.0042, ulur=0.018)
def penyelam():
    KL, SR, GG = "kulit_belut", "sirip_belut", "gigi_kaca"

    def f_badan(b):
        F = b.lapis(KL, 0.035)
        F.rantai(SUMBU, JR, n=8, pipih=((1, 0, 0), 0.90))
        F.el((0, 0.175, -0.07), (0.148, 0.150, 0.165), k=0.07)           # dada membusung
        for i, z in enumerate(np.linspace(-0.44, 1.30, 24)):             # ruas otot
            p, r, t, n = _di_sumbu(z)
            for x in (-1, 1):
                q = [p + n * r * 0.72 + V(x * r * 0.62, 0, 0) - t * 0.02, p + V(x * r * 0.93, 0, 0) + t * 0.022, p - n * r * 0.62 + V(x * r * 0.70, 0, 0) - t * 0.02]
                F.rantai(q, (r * 0.07, r * 0.13, r * 0.07), k=r * 0.12, n=4)
        g = []
        for x in (-1, 1):                                                # lubang insang bulat khas moray
            p = V(x * 0.122, 0.475, -0.345)
            F.el(p, (0.034, 0.030, 0.022), putar(x=-52), k=0.012, op="-")
            g.append((p, p + V(0, 0.001, 0), 0.022, 0.045))
        F.tanda(dekat_ruas(*g))
        urat(F, (0, 0, 1), 3)
        gumpal(F, 5, 0.010, 9)
        F.potong(lambda P: 0.001 - P[1])
        # sirip punggung menerus
        q, u = [], []
        for i, z in enumerate(np.linspace(-0.50, 1.56, 19)):
            p, r, t, n = _di_sumbu(z)
            h = np.interp(z, [-0.50, -0.30, 0.0, 0.45, 1.0, 1.45, 1.56], [0.085, 0.175, 0.190, 0.160, 0.145, 0.110, 0.045]) * (1.0 if i % 2 == 0 else 0.80)
            a = p + n * r * 0.82
            q.append(a)
            u.append(a + n * h + t * h * 0.75)
        sirip(b, q, u, tebal=0.0062, jari=0.0115, bahan=SR, taji=0.16, pendar=0.0, lekuk=0.4, robek=(12, 3, 0.68))
        rng = np.random.default_rng(3)
        K = b.lapis("tulang", 0.006)                                     # duri tulang menembus kulit
        for i, z in enumerate((-0.27, -0.12, 0.04, 0.22, 0.42, 0.66)):
            p, r, t, n = _di_sumbu(z)
            for x in (-1, 1):
                d = satuan(V(x * 0.75, 0, 0) + n * 0.7)
                a = p + d * r * 0.82
                K.rantai([a, a + d * 0.055 + t * 0.02, a + d * 0.085 + t * 0.085], (0.022 - 0.0018 * i, 0.012, 0.002), n=5)
        fotofor(b, [V(x * _di_sumbu(z)[1] * 0.90, _di_sumbu(z)[0][1] - 0.012, z) for x in (-1, 1) for z in np.linspace(-0.05, 1.05, 9)], 0.011)
        teritip(b.lapis("teritip"), rng, taburan(F, rng, (0.10, 0.22, 0.34), (1, 0.6, 0), 0.11, 14), 0.010, 0.022)
        teritip(b.lapis("teritip"), rng, taburan(F, rng, (-0.09, 0.45, -0.22), (-1, 0.6, 0.3), 0.09, 9), 0.008, 0.018)

    def f_kepala(b):
        F = b.lapis(KL, 0.045)
        F.el((0, 0.722, -0.545), (0.108, 0.115, 0.135), putar(x=-20))
        F.rantai([V(0, 0.735, -0.55), V(0, 0.735, -0.72), V(0, 0.715, -0.85), V(0, 0.695, -0.945)], (0.100, 0.072, 0.052, 0.036), n=7, pipih=((1, 0, 0), 0.82))
        F.el((0, 0.640, -0.77), (0.105, 0.052, 0.225), putar(x=8), k=0.016, op="-")
        F.el((0, 0.650, -0.585), (0.072, 0.052, 0.100), k=0.02, op="-")
        F.tanda(dekat_ruas(((0, 0.66, -0.56), (0, 0.65, -0.90), 0.062, 0.095)))
        c, d, r = MATA
        for x in (-1, 1):
            kelopak(F, cermin(c, x), cermin(d, x), r, tebal=0.40)
            F.rantai([V(x * 0.030, 0.745, -0.845), V(x * 0.082, 0.832, -0.73), V(x * 0.085, 0.842, -0.62), V(x * 0.055, 0.83, -0.52)], (0.012, 0.022, 0.019, 0.008), k=0.022, n=6)   # tonjolan alis
            F.rantai([V(x * 0.022, 0.720, -0.930), V(x * 0.042, 0.745, -0.985), V(x * 0.050, 0.778, -0.995)], (0.017, 0.013, 0.010), k=0.010, n=5)                                   # tabung hidung
            F.el((x * 0.052, 0.782, -1.0), (0.0055,) * 3, k=0.003, op="-")
        urat(F, (0, 0.2, 1), 2, 0.006)
        rng = np.random.default_rng(1)
        fotofor(b, [V(x * (0.088 - 0.009 * i), 0.705 - 0.004 * i, -0.60 - 0.062 * i) for x in (-1, 1) for i in range(5)], 0.0065)
        T = b.lapis(GG, 0.0018)
        for x in (-1, 1):
            q = sepanjang([V(x * 0.074, 0.672, -0.60), V(x * 0.060, 0.672, -0.76), V(x * 0.036, 0.667, -0.90), V(x * 0.010, 0.665, -0.945)], 11)
            L = [0.032, 0.050, 0.036, 0.060, 0.040, 0.066, 0.044, 0.062, 0.042, 0.078, 0.050]
            gigi(T, q, [satuan(V(-x * 0.12, -1, 0.12)) for _ in q], L, 0.0078, (0, 0, 0.35), rng, 0.12)
        gigi(T, [V(0, 0.690, -z) for z in (0.66, 0.74, 0.82)], (0, -1, 0.3), 0.045, 0.0065, (0, 0, 0.4), rng)
        sirip(b, [V(0, 0.838, -0.60), V(0, 0.835, -0.54), V(0, 0.812, -0.48)], [V(0, 0.930, -0.545), V(0, 0.955, -0.46), V(0, 0.925, -0.385)], bahan=SR, taji=0.16, pendar=0.0)

    def f_rahang(b):
        F = b.lapis(KL, 0.035)
        F.el((0, 0.625, -0.585), (0.086, 0.062, 0.095))
        F.rantai([V(0, 0.625, -0.57), V(0, 0.562, -0.73), V(0, 0.525, -0.84), V(0, 0.510, -0.915)], (0.078, 0.052, 0.038, 0.026), n=7, pipih=((0, 1, 0), 0.78))
        F.el((0, 0.625, -0.76), (0.060, 0.050, 0.180), putar(x=19), k=0.018, op="-")
        F.el((0, 0.665, -0.59), (0.055, 0.045, 0.085), k=0.02, op="-")
        F.tanda(dekat_ruas(((0, 0.625, -0.60), (0, 0.545, -0.88), 0.040, 0.072)))
        urat(F, (0, 0.2, 1), 6, 0.006)
        T = b.lapis(GG, 0.0018)
        rng = np.random.default_rng(4)
        for x in (-1, 1):
            q = sepanjang([V(x * 0.062, 0.628, -0.63), V(x * 0.046, 0.580, -0.76), V(x * 0.028, 0.548, -0.86), V(x * 0.008, 0.532, -0.915)], 9)
            L = [0.034, 0.048, 0.038, 0.058, 0.040, 0.060, 0.044, 0.072, 0.052]
            gigi(T, q, [satuan(V(-x * 0.10, 1, 0.18)) for _ in q], L, 0.0075, (0, 0, 0.30), rng, 0.12)

    def f_faring(b):
        F = b.lapis("daging", 0.014)
        F.rantai([V(0, 0.700, -0.47), FARING, V(0, 0.655, -0.66)], (0.030, 0.026, 0.020), n=5)
        for y, d in ((0.668, -1), (0.640, 1)):
            F.rantai([V(0, 0.660, -0.63), V(0, y + 0.012 * -d, -0.685), V(0, y, -0.735)], (0.022, 0.017, 0.010), k=0.008, n=5)
        T = b.lapis(GG, 0.0016)
        rng = np.random.default_rng(9)
        for y, d in ((0.672, -1), (0.636, 1)):
            q = [V(x, y, z) for x, z in ((-0.014, -0.70), (0.014, -0.70), (-0.007, -0.73), (0.007, -0.73))]
            gigi(T, q, (0, d, -0.25), 0.028, 0.0055, (0, 0, 0.3), rng)

    def f_sirip(b, S):
        x = 1 if S == "R" else -1
        a = cermin(SUDUT_SIRIP, x)
        F = b.lapis(KL, 0.02)
        F.rantai([a + V(-x * 0.03, 0, 0), a + V(x * 0.045, -0.02, 0)], (0.050, 0.032), k=0.015)
        pangkal = [a + V(x * u, v, w) for u, v, w in ((0.025, 0.035, -0.055), (0.045, 0.015, -0.02), (0.045, -0.015, 0.015), (0.030, -0.045, 0.045))]
        ujung = [V(x * u, v, w) for u, v, w in ((0.345, 0.300, -0.355), (0.425, 0.160, -0.235), (0.390, 0.052, -0.075), (0.265, 0.028, 0.065))]
        sirip(b, pangkal, ujung, tebal=0.0062, jari=0.015, bahan=SR, taji=0.14, pendar=0.0, lekuk=0.45)

    d = [Bagian("badan", None, V(0, 0.15, 0.20), f_badan, 3.6), Bagian("kepala", "badan", SUMBU[0], f_kepala, 2.6, h=0.0032), Bagian("rahang", "kepala", ENGSEL, f_rahang, 1.6, h=0.0032),
         Bagian("faring", "kepala", FARING, f_faring, 0.5, h=0.003)]
    for S in "LR":
        d.append(Bagian("sirip" + S, "badan", cermin(SUDUT_SIRIP, -1 if S == "L" else 1), lambda b, S=S: f_sirip(b, S), 0.7, h=0.0036))
    return d


# tulang tubuh: (nama, induk, dari z, ke z); depan menjalar dari badan ke kepala, ekor ke belakang
RUAS = (("perut", "badan", 0.04, -0.19), ("dada", "perut", -0.19, -0.31), ("leher", "dada", -0.31, -0.53),
        ("ekor1", "badan", 0.24, 0.47), ("ekor2", "ekor1", 0.47, 0.70), ("ekor3", "ekor2", 0.70, 0.93), ("ekor4", "ekor3", 0.93, 1.16), ("ekor5", "ekor4", 1.16, 1.39), ("ekor6", "ekor5", 1.39, 1.62))


def rangka():
    from rupa_data import T
    p = lambda z: _di_sumbu(z)[0]
    d = [T("akar", None, "badan", (0, 0, 0.14), (0, 0.15, 0.14), 0.05, bobot=False),
         T("badan", "akar", "badan", p(0.24), p(0.04), 0.06)]
    for n, i, a, b in RUAS:
        k, e = p(a), (V(0, 0.41, -0.31) if b == -0.31 else p(b))
        if a == -0.31:
            k = V(0, 0.41, -0.31)
        d.append(T(n, i, "badan", k, e, 0.05, [(k, SUMBU[1]), (SUMBU[1], e)] if n == "leher" else None))
    d += [T("kepala", "leher", "kepala", SUMBU[0], (0, 0.70, -0.96), 0.02),
          T("rahang", "kepala", "rahang", ENGSEL, (0, 0.51, -0.92), 0.012),
          T("faring", "kepala", "faring", FARING, (0, 0.65, -0.74), 0.01)]
    for S, x in (("L", -1), ("R", 1)):
        d.append(T("sirip" + S, "perut", "sirip" + S, cermin(SUDUT_SIRIP, x), (x * 0.40, 0.13, -0.17), 0.02))
    c, n, r = MATA
    return d, [("kepala", cermin(c, x) + cermin(n, x) * 0.004, r, cermin(n, x), 0.8, 2.4) for x in (-1, 1)]
