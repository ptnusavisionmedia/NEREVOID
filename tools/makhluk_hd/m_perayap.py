"""Perayap: orang tenggelam yang ditunggangi kaki-kaki krustasea dari punggungnya. Bungkuk, lengan hampir menyentuh lantai, terbelit jaring."""
import numpy as np
from medan import V, satuan, basis, putar, fbm, derau, punggung, halus
from tubuh import (makhluk, Bagian, lipat, robek, compang, pita, dekat, tempel, taburan, tumbuh_karang, teritip, selubung, tangan, cakaran, kepala_manusia,
                   kaki_telanjang, duri)
from m_awak import rambut_lepek

C, RK, SK, BUKA = V(0.012, 1.525, -0.405), putar(z=12) @ putar(x=-10, y=5), 1.04, 1.75


def titik():
    J = {"pinggul": V(0, 0.90, 0.11), "badan": V(0, 1.00, 0.10), "dada": V(0, 1.22, 0.05), "kepala": V(0, 1.478, -0.19)}
    for s, x in (("L", -1), ("R", 1)):
        J["lengan" + s] = V(x * 0.205, 1.43 + 0.014 * x, -0.10)
        J["hasta" + s] = V(x * 0.345, 1.055, -0.015)
        J["pgl" + s] = V(x * 0.330, 0.690, -0.235)
        J["paha" + s] = V(x * 0.098, 0.865, 0.10)
        J["betis" + s] = V(x * 0.160, 0.470, -0.075)
        J["mata" + s] = V(x * 0.155, 0.085, 0.115)
    # empat kaki parasit: pangkal, siku, lutut, ujung
    J["par"] = {"1L": [V(-0.06, 1.42, 0.10), V(-0.24, 1.70, 0.20), V(-0.43, 1.745, -0.02), V(-0.50, 1.44, -0.24)],
                "1R": [V(0.05, 1.47, 0.07), V(0.20, 1.745, 0.10), V(0.38, 1.76, -0.13), V(0.43, 1.50, -0.36)],
                "2L": [V(-0.085, 1.22, 0.14), V(-0.33, 1.42, 0.28), V(-0.50, 1.36, 0.10), V(-0.53, 1.08, -0.05)],
                "2R": [V(0.08, 1.26, 0.13), V(0.31, 1.40, 0.31), V(0.52, 1.30, 0.17), V(0.57, 1.02, 0.05)]}
    return J


@makhluk("perayap", 1.8, 9500, h=0.0038)
def perayap():
    J = titik()
    KL, CL, CK = "kulit_hanyut", "celana", "cangkang_kecil"

    def f_pinggul(b):
        F = b.lapis(CL, 0.045)
        F.el((0, 0.925, 0.10), (0.135, 0.088, 0.105))
        for s in "LR":
            F.el(J["paha" + s] + V(0, 0.01, 0), (0.080, 0.086, 0.085))
        F.el((0, 0.99, 0.095), (0.118, 0.04, 0.092))
        F.riak(lipat((0, 1, 0.2), 12, 6, 0.016, 3), detail=False)
        F.riak(lipat((0.3, 1, 0), 34, 11, 0.007, 5))
        F.tanda(lambda P: 0.6 * halus(fbm(P, 12, 4, 2), 0.42, 0.62))
        S = b.lapis("tali", 0.004)                         # tambang di pinggang, ujungnya terseret
        for i, y in enumerate((0.985, 1.012)):
            G = b.bantu()
            G.el((0, y, 0.095), (0.136, 0.5, 0.110))
            S.salin(F, 0.017, pita((0.06 * (-1) ** i, 1, 0.08), y + 0.008, 0.021))
        S.rantai([(0.10, 0.995, 0.00), (0.135, 0.90, -0.03), (0.150, 0.74, -0.035), (0.135, 0.60, -0.02)], (0.012, 0.012, 0.011, 0.014), k=0.004, n=6)
        S.riak(lambda P: 0.003 * np.sin((P[1] + 0.7 * P[0]) * 420))

    def f_badan(b):
        F = b.lapis(KL, 0.035)
        F.el((0, 1.045, 0.075), (0.125, 0.105, 0.110))
        F.el((0, 1.105, 0.018), (0.122, 0.115, 0.115), k=0.05)            # perut kembung menggantung
        F.el((0, 1.285, 0.015), (0.150, 0.165, 0.120), putar(x=-26), k=0.05)
        F.el((0, 1.405, 0.005), (0.145, 0.095, 0.105), putar(x=-40), k=0.05)
        for s, x in (("L", -1), ("R", 1)):
            a = J["lengan" + s]
            F.rc(a + V(-x * 0.02, 0.01, 0.01), (0, 1.455, -0.06), 0.056, 0.066, k=0.05)
            F.otot((x * 0.03, 1.30, -0.105), a + V(-x * 0.02, -0.01, -0.03), 0.034, k=0.03)
            F.rc((x * 0.015, 1.455, -0.150), (x * 0.15, 1.462, -0.125), 0.013, 0.012, k=0.016)       # selangka
        F.rc((0, 1.43, -0.09), J["kepala"], 0.072, 0.058, k=0.04)
        for x in (-1, 1):                                                 # rusuk menonjol
            for i in range(5):
                y = 1.375 - i * 0.046
                F.rantai([(x * 0.03, y - 0.03, -0.118 + 0.022 * i), (x * 0.105, y - 0.012, -0.088 + 0.02 * i), (x * 0.148, y + 0.02, -0.01 + 0.015 * i), (x * 0.125, y + 0.05, 0.075 + 0.008 * i)],
                         (0.005, 0.0085, 0.0085, 0.006), k=0.012, n=5)
        F.riak(lambda P: 0.012 * (fbm(P, 11, 3, 3) - 0.5), detail=False)
        F.riak(lambda P: 0.0024 * (punggung(P, 40, 3, 4) - 0.4))

        def sayat(P):                                                      # sayatan di perut
            t = P[0] - 0.02 - 0.018 * np.sin(P[1] * 34)
            return (1 - halus(np.abs(t), 0.004, 0.017)) * (P[2] < 0.0) * halus(P[1], 1.02, 1.05) * (1 - halus(P[1], 1.17, 1.21))
        F.riak(lambda P: -0.016 * sayat(P), detail=False)
        F.tanda(lambda P: np.maximum(sayat(P), np.maximum(0.7 * halus(fbm(P, 9, 4, 8), 0.52, 0.68), dekat((0, 1.38, 0.10), 0.05, 0.15)(P) * 0.7)))
        T = b.lapis("tulang", 0.008)                                       # ruas punggung menembus kulit
        for i in range(11):
            t = i / 10
            y, z = 1.02 + 0.44 * t, 0.165 + 0.030 * np.sin(t * 3.0) - 0.135 * t ** 2.4
            pj = 0.022 + 0.042 * np.sin(t * 3.0)
            T.el((0, y, z - 0.012), (0.016, 0.017, 0.022), k=0.008)
            duri(T, (0, y, z), (0, 0.25 + t * 0.7, 1), pj, 0.0125, (0, 0.01, 0))
        P_ = b.lapis(CK, 0.012)                                            # pangkal kaki parasit
        for q in J["par"].values():
            P_.el(q[0], (0.036, 0.036, 0.034), k=0.012)
            P_.el(q[0] * 0.75 + V(0, q[0][1] * 0.25, 0.028), (0.030, 0.028, 0.030), k=0.012)
        P_.riak(lambda P: 0.004 * (punggung(P, 70, 3, 5) - 0.45))
        K = b.lapis(CL)                                                    # sisa kaus kerja di satu bahu
        K.salin(F, 0.010, lambda P: np.maximum(0.55 * (P[0] * 0.9 + 0.02 + 0.32 * (1.33 - P[1])), 1.12 - P[1]))
        K.riak(lipat((0.4, 1, 0.1), 16, 7, 0.014, 21), detail=False)
        K.potong(robek(0.575, 8, 31))
        K.potong(lambda P: 0.055 - np.sqrt(P[0] ** 2 + (P[1] - 1.47) ** 2 + (P[2] + 0.12) ** 2))
        N = b.lapis("jaring", 0.0015)                                      # jaring membelit badan
        N.salin(F, 0.0135, lambda P: np.minimum(np.abs(((P[1] + 0.62 * P[0] + 0.25 * P[2]) / 0.052) % 1 - 0.5) * 0.052 - 0.0036,
                                                np.abs(((P[1] - 0.70 * P[0] - 0.2 * P[2]) / 0.052) % 1 - 0.5) * 0.052 - 0.0036))
        N.potong(lambda P: np.maximum(1.045 + 0.06 * np.sin(P[0] * 20) - P[1], P[1] - 1.31 + 0.5 * P[0]))
        N.potong(robek(0.62, 9, 12))
        rng = np.random.default_rng(6)
        teritip(b.lapis("teritip"), rng, taburan(F, rng, (0.10, 1.36, 0.09), (0.4, 0.5, 1), 0.10, 20), 0.008, 0.018)
        X = b.lapis("karang_b", 0.01)
        tk = taburan(F, rng, (-0.09, 1.31, 0.12), (-0.5, 0.4, 1), 0.08, 24)
        selubung(X, rng, tk[:14], 0.024)
        tumbuh_karang(X, rng, tk[14:22], 0.036, 0.011, 1, 0.7)

    def f_kepala(b):
        F, T, L = kepala_manusia(b, C, RK, KL, SK, BUKA, 1.0, 9, (1, 0), J["kepala"])
        rambut_lepek(b, F, T, L, "rambut", SK, 23, 0.050, 0.25, 40, 0.0085, botak=lambda q, P: 0.10 * (q[0] - 0.040 + 0.05 * (fbm(P, 28, 3, 2) - 0.5)) * (q[1] > -0.01))
        rng = np.random.default_rng(19)
        teritip(b.lapis("teritip"), rng, taburan(F, rng, T(0.040, 0.012, -0.075), RK @ V(0.5, 0.1, -1), 0.030, 20), 0.005, 0.0105)     # mata kanan tertutup teritip
        teritip(b.lapis("teritip"), rng, taburan(F, rng, T(0.066, 0.045, -0.01), RK @ V(1, 0.6, -0.1), 0.05, 16), 0.005, 0.012)
        D = b.lapis("gigi", 0.0008)                                        # deret gigi kedua di dalam tenggorok
        ym = -0.06 - 0.022 * BUKA * 0.55
        for i in range(9):
            q = i / 9 * 6.283
            c = V(np.cos(q) * 0.018, ym + np.sin(q) * 0.030, -0.066)
            D.rc(T(*c), T(c[0] * 0.45, ym + (c[1] - ym) * 0.45, -0.082), 0.0036, 0.0009)
        U = b.lapis(KL, 0.006)                                             # sulur lendir dari rahang
        for x, pj in ((-0.022, 0.075), (0.004, 0.115), (0.024, 0.055)):
            p = T(x, -0.106 - 0.022 * BUKA, -0.070)
            U.rantai([p, p + V(0.004, -pj * 0.5, -0.006), p + V(-0.003, -pj, 0.002)], (0.0055, 0.0032, 0.0048), n=4)

    def f_lengan(b, s):
        x = 1 if s == "R" else -1
        a, e = J["lengan" + s], J["hasta" + s]
        F = b.lapis(KL, 0.022)
        F.rc(a, e, 0.044, 0.033)
        F.el(a, (0.056, 0.062, 0.058))
        F.otot(a, e + V(0, 0.05, -0.01), 0.043, k=0.03, puncak=0.32)
        F.otot(a + V(0, -0.08, 0.018), e, 0.036, k=0.03, puncak=0.5)
        F.el(e, (0.037, 0.040, 0.041))
        F.riak(lambda P: 0.008 * (fbm(P, 16, 3, 5) - 0.5), detail=False)
        F.riak(lambda P: 0.0028 * (punggung((P[0], P[1] * 0.4, P[2]), 48, 3, 5) - 0.4))
        F.tanda(lambda P: 0.6 * halus(fbm(P, 11, 4, 12 + x), 0.5, 0.66))
        if s == "L":
            K = b.lapis(CL)
            K.salin(F, 0.010)
            K.riak(lipat(e - a, 17, 6, 0.018, 8), detail=False)
            K.potong(compang(1.21, 0.03, 26, 7))
            K.potong(robek(0.60, 10, 9))
        else:
            rng = np.random.default_rng(3)
            teritip(b.lapis("teritip"), rng, taburan(F, rng, a + V(0.03, 0.0, 0.02), (1, 0.4, 0.5), 0.07, 16), 0.007, 0.015)

    def f_hasta(b, s):
        x = 1 if s == "R" else -1
        e, w = J["hasta" + s], J["pgl" + s]
        d = satuan(w - e)
        F = b.lapis(KL, 0.018)
        F.rc(e, w, 0.034, 0.023)
        F.otot(e, e + d * 0.24, 0.038, puncak=0.3)
        F.el(w + V(x * 0.012, 0.004, 0.012), (0.012, 0.014, 0.012), k=0.012)
        uj = tangan(F, w, satuan(d + V(0, -0.45, 0)), (-x, 0, 0.35), 1.26, 0.5, sisi=x, k=0.008, pjg=1.55, buka=0.35)
        F.riak(lambda P: 0.0026 * (punggung((P[0], P[1] * 0.4, P[2]), 52, 3, 15) - 0.4))
        F.riak(lambda P: 0.0014 * (punggung(P, 130, 2, 1) - 0.4))
        F.tanda(lambda P: 0.8 * (1 - halus(P[1], 0.42, 0.66)) + 0.35 * halus(fbm(P, 18, 4, 2), 0.5, 0.66))
        cakaran(b.lapis("cangkang_kecil", 0.002), uj, 0.040, (-x, 0, 0.3))
        S = b.lapis("tali", 0.003)                                          # lilitan tali di pergelangan
        if s == "R":
            for i in range(3):
                S.salin(F, 0.0085, pita(d + V(0.12 * (-1) ** i, 0, 0), float(np.dot(satuan(d + V(0.12 * (-1) ** i, 0, 0)), w - d * (0.05 + 0.02 * i))), 0.012))

    def f_paha(b, s):
        a, e = J["paha" + s], J["betis" + s]
        F = b.lapis(KL, 0.03)
        F.rc(a, e, 0.072, 0.046)
        F.otot(a + V(0, -0.02, -0.02), e + V(0, 0.05, -0.012), 0.060)
        F.el(e + V(0, 0.005, -0.018), (0.040, 0.046, 0.036))
        F.riak(lambda P: 0.0026 * (punggung(P, 46, 3, 15) - 0.4))
        K = b.lapis(CL)
        K.salin(F, 0.012)
        K.riak(lipat(e - a, 11, 4.5, 0.022, 13 + ord(s)), detail=False)
        K.riak(lipat(e - a, 34, 9, 0.008, 16))
        K.potong(robek(0.60, 8, 4 + ord(s)))
        K.tanda(lambda P: 0.5 * halus(fbm(P, 10, 4, 3), 0.45, 0.62))

    def f_betis(b, s):
        x = 1 if s == "R" else -1
        e, m = J["betis" + s], J["mata" + s]
        F = b.lapis(KL, 0.022)
        F.rc(e, m, 0.046, 0.030)
        F.otot(e + V(0, -0.02, 0.022), m + V(0, 0.13, 0.008), 0.047, puncak=0.32)
        uj = kaki_telanjang(F, m, -x * 16, 1.12, 5, 1.15)
        F.riak(lambda P: 0.0026 * (punggung(P, 46, 3, 25) - 0.4))
        F.tanda(lambda P: 0.75 * (1 - halus(P[1], 0.03, 0.20)) + 0.4 * halus(fbm(P, 12, 4, 6), 0.5, 0.66))
        U = b.lapis("rambut")
        for p, dd, r in uj:
            U.el(p + dd * r * 0.7 + V(0, r * 0.4, 0), (r * 0.8, r * 0.55, r * 1.2), basis(dd), k=0)
        K = b.lapis(CL)
        K.salin(F, 0.013)
        K.riak(lipat(m - e, 13, 5, 0.022, 33 + ord(s)), detail=False)
        K.potong(compang(0.34 if s == "L" else 0.25, 0.055, 20, 5 + ord(s)))
        K.potong(robek(0.58, 9, 14))

    def f_par(b, n):
        p = J["par"][n]
        x = -1 if n[1] == "L" else 1
        F = b.lapis("licin_kecil", 0.008)
        for q, r in zip(p[:3], (0.024, 0.019, 0.0155)):
            F.el(q, (r,) * 3)
        G = b.lapis(CK, 0.006)
        for (a, e, r0, r1) in ((p[0], p[1], 0.0235, 0.0175), (p[1], p[2], 0.0195, 0.0135)):
            d = satuan(e - a)
            G.rc(a + d * 0.012, e - d * 0.010, r0 * 0.8, r1 * 0.8)
            G.otot(a + d * 0.012, e - d * 0.008, r0 * 1.12, k=0.01, puncak=0.62)
            for w in (0.35, 0.62, 0.86):
                q = a + (e - a) * w
                duri(G, q, V(x * 0.3, 0.9, 0.35), 0.030, 0.0085, tuple(d * 0.012), k=0.006, n=3)
        m = (p[2] + p[3]) / 2 + V(x * 0.022, 0.02, -0.01)
        G.rantai([p[2], m, p[3]], (0.0145, 0.0115, 0.0022), n=7, pipih=((1, 0, 0), 0.75))
        G.riak(lambda P: 0.0032 * (punggung(P, 85, 3, 7) - 0.45))
        F.tanda(lambda P: 0 * P[0])

    d = [Bagian("pinggul", None, J["pinggul"], f_pinggul, 0.7), Bagian("badan", "pinggul", J["badan"], f_badan, 2.0),
         Bagian("kepala", "badan", J["kepala"], f_kepala, 2.6, h=0.0026)]
    for s in "LR":
        d += [Bagian("lengan" + s, "badan", J["lengan" + s], lambda b, s=s: f_lengan(b, s), 0.55), Bagian("hasta" + s, "lengan" + s, J["hasta" + s], lambda b, s=s: f_hasta(b, s), 1.15, h=0.0028),
              Bagian("paha" + s, "pinggul", J["paha" + s], lambda b, s=s: f_paha(b, s), 0.5), Bagian("betis" + s, "paha" + s, J["betis" + s], lambda b, s=s: f_betis(b, s), 0.95, h=0.003)]
    for n in J["par"]:
        d.append(Bagian("par" + n, "badan", J["par"][n][0], lambda b, n=n: f_par(b, n), 0.42, h=0.0028))
    return d
