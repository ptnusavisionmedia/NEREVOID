"""Perayap: udang mantis raksasa. Badan depan tegak, sepasang gada pemukul terlipat di bawah kepala, mata bertangkai,
enam kaki jalan, perut beruas dengan kipas ekor."""
import numpy as np
from medan import V, satuan, putar, fbm, punggung, halus
from tubuh import makhluk, Bagian, taburan, teritip
from laut import cermin, urat, gumpal, berbutir, dekat_ruas, segitiga, sirip, gigi, kaki_kitin, ruas_kitin, rangka_enam, rantai_tulang

EKOR = [V(0, 0.70, 0.33), V(0, 0.655, 0.56), V(0, 0.575, 0.76), V(0, 0.490, 0.93), V(0, 0.455, 1.07)]
LEHER, KEPALA = V(0, 1.24, -0.17), V(0, 1.34, -0.23)
MATA = [V(x * 0.165, 1.635, -0.345) for x in (-1, 1)]
RAHANG = (V(0, 1.255, -0.25), V(0, 1.11, -0.37))


def titik():
    J = {"badan": V(0, 0.70, 0.12), "dada": V(0, 0.78, 0.02)}
    kaki = []
    for x in (-1, 1):
        for k in range(3):
            a = V(x * 0.135, 0.685, (-0.04, 0.13, 0.29)[k])
            l = V(x * (0.400, 0.430, 0.390)[k], (0.83, 0.85, 0.82)[k], (-0.04, 0.17, 0.43)[k])
            s = V(x * (0.500, 0.540, 0.480)[k], 0.42, (-0.07, 0.21, 0.56)[k])
            u = V(x * (0.470, 0.510, 0.455)[k], 0.0, (-0.09, 0.23, 0.63)[k])
            kaki.append((a, l, s, u))
    J["kaki"] = kaki
    for S, x in (("L", -1), ("R", 1)):
        J["lengan" + S] = V(x * 0.165, 1.085, -0.165)
        J["hasta" + S] = V(x * 0.365, 0.885, -0.330)
        J["pgl" + S] = V(x * 0.285, 1.165, -0.500)
        J["gada" + S] = V(x * 0.245, 0.945, -0.625)
    return J


@makhluk("perayap", 1.8, 11000, h=0.0042, ulur=0.018)
def perayap():
    J = titik()
    KT, KM, DG, SR = "kitin_udang", "kitin_udang_b", "daging", "sirip_udang"

    def ruas(C, p, w, h, t, miring, duri=0.05):
        """satu ruas zirah: kubah dengan bibir belakang menonjol dan duri di kedua sudut"""
        C.el(p, (w, h, t), putar(x=miring), k=0.006)
        R = putar(x=miring)
        for x in (-1, 1):
            q = p + R @ V(x * w * 0.86, 0, 0.01)
            C.rantai([q, q + R @ V(x * duri * 0.7, -duri * 0.25, duri * 0.5), q + R @ V(x * duri * 0.9, -duri * 0.7, duri * 1.4)], (duri * 0.5, duri * 0.30, duri * 0.07), k=0.01, n=4)

    def f_badan(b):
        F = b.lapis(DG, 0.05)
        F.el((0, 0.68, 0.14), (0.135, 0.095, 0.245))
        for a, *_ in J["kaki"]:
            F.el(a, (0.050, 0.048, 0.050))
        urat(F, (0, 0, 1), 3)
        C = b.lapis(KT, 0.015)
        for i, (z, w) in enumerate(((-0.01, 0.150), (0.11, 0.166), (0.22, 0.160), (0.32, 0.150))):
            ruas(C, V(0, 0.735 - 0.004 * i, z), w, 0.092, 0.078, 6, 0.045)
        C.rantai([V(0, 0.73, -0.02), V(0, 0.82, -0.04)], (0.125, 0.115))
        berbutir(C, 4, 0.004)
        rng = np.random.default_rng(3)
        teritip(b.lapis("teritip"), rng, taburan(C, rng, (0.06, 0.82, 0.16), (0.3, 1, 0), 0.11, 14), 0.010, 0.022)

    def f_ekor(b):
        C = b.lapis(KT, 0.012)
        for i, (p, w, m) in enumerate(((V(0, 0.700, 0.44), 0.158, 10), (V(0, 0.665, 0.56), 0.166, 16), (V(0, 0.615, 0.68), 0.160, 22), (V(0, 0.555, 0.80), 0.148, 27), (V(0, 0.500, 0.915), 0.132, 24))):
            ruas(C, p, w, 0.085 - 0.004 * i, 0.082, m, 0.040 + 0.006 * i)
        # telson berduri dan uropod
        C.el((0, 0.465, 1.04), (0.115, 0.045, 0.090), putar(x=18), k=0.008)
        for x in (-0.085, -0.03, 0.03, 0.085):
            C.rantai([(x, 0.455, 1.09), (x * 1.25, 0.440, 1.15), (x * 1.4, 0.415, 1.20)], (0.022, 0.013, 0.003), k=0.01, n=4)
        berbutir(C, 6, 0.004)
        for x in (-1, 1):
            C.rantai([(x * 0.09, 0.47, 1.00), (x * 0.20, 0.455, 1.06)], (0.035, 0.024), k=0.01)
            q = [V(x * 0.19, 0.462, 1.03), V(x * 0.21, 0.455, 1.07), V(x * 0.20, 0.450, 1.11)]
            sirip(b, q, [V(x * 0.37, 0.455, 1.05), V(x * 0.38, 0.415, 1.18), V(x * 0.29, 0.400, 1.29)], tebal=0.008, jari=0.014, bahan=SR, taji=0.14, pendar=0.0)
        F = b.lapis(DG, 0.02)
        F.rantai([EKOR[0] + V(0, -0.035, -0.04), EKOR[1] + V(0, -0.035, 0), EKOR[2] + V(0, -0.02, 0), EKOR[3] + V(0, 0, 0)], (0.105, 0.095, 0.080, 0.055))
        for i in range(4):                                     # kaki renang berbentuk dayung di bawah perut
            p = V(0, 0.600 - 0.040 * i, 0.46 + 0.125 * i)
            for x in (-1, 1):
                a = p + V(x * 0.070, 0, 0)
                F.rantai([a, a + V(x * 0.040, -0.075, 0.020), a + V(x * 0.055, -0.140, 0.055)], (0.026, 0.018, 0.010), k=0.008, n=4)
                e = a + V(x * 0.055, -0.140, 0.055)
                sirip(b, [a + V(x * 0.03, -0.06, 0.0), e + V(0, 0.01, -0.01), e], [a + V(x * 0.09, -0.11, -0.03), e + V(x * 0.04, -0.09, 0.0), e + V(x * 0.0, -0.085, 0.07)], tebal=0.006, jari=0.0075, bahan=SR, pendar=0.0)

    def f_dada(b):
        F = b.lapis(DG, 0.05)
        F.rantai([V(0, 0.77, 0.0), V(0, 0.98, -0.08), V(0, 1.15, -0.13), V(0, 1.26, -0.17)], (0.118, 0.115, 0.105, 0.082), n=6)
        for S in "LR":
            F.el(J["lengan" + S], (0.068, 0.072, 0.070))
        urat(F, (0, 1, 0), 5)
        C = b.lapis(KT, 0.015)
        for i, (y, z, w) in enumerate(((0.84, 0.015, 0.152), (0.93, -0.015, 0.158), (1.02, -0.050, 0.162), (1.11, -0.085, 0.160), (1.195, -0.115, 0.146))):
            ruas(C, V(0, y, z), w, 0.074, 0.096, -72, 0.036)
        C.potong(lambda P: -(P[2] - (-0.155 + 0.02 * np.sin(P[0] * 50) - 0.33 * np.clip(1.20 - P[1], 0, 0.5))), 0.5, 0.012)      # sisi depan tetap daging beruas
        berbutir(C, 7, 0.004)
        for x in (-1, 1):                                      # pangkal gada
            C.el(J["lengan" + ("L" if x < 0 else "R")] + V(x * 0.012, 0, 0.01), (0.062, 0.076, 0.066), k=0.01)
        for i in range(4):                                     # ruas pucat di dada depan
            C.el((0, 0.90 + 0.085 * i, -0.165 - 0.022 * i), (0.072, 0.030, 0.035), putar(x=-18), k=0.006)
        rng = np.random.default_rng(8)
        teritip(b.lapis("teritip"), rng, taburan(C, rng, (-0.08, 1.06, 0.03), (-0.5, 0.2, 1), 0.10, 14), 0.009, 0.020)

    def f_kepala(b):
        F = b.lapis(DG, 0.03)
        F.el((0, 1.335, -0.245), (0.110, 0.100, 0.105))
        F.el((0, 1.255, -0.335), (0.078, 0.062, 0.070), k=0.012, op="-")
        F.tanda(dekat_ruas(((-0.03, 1.255, -0.32), (0.03, 1.255, -0.32), 0.062, 0.10)))
        urat(F, (0, 1, 0), 6)
        C = b.lapis(KT, 0.018)
        G = b.bantu(0.02)
        G.el((0, 1.385, -0.235), (0.150, 0.110, 0.150), putar(x=20))
        C.salin(G, 0.0, lambda P: (1.335 - 0.35 * np.clip(P[2] + 0.22, 0, 1) - 0.25 * np.abs(P[0])) - P[1])
        C.rantai([(0, 1.475, -0.27), (0, 1.480, -0.40), (0, 1.525, -0.53)], (0.040, 0.024, 0.004), n=6, pipih=((1, 0, 0), 0.6))            # rostrum
        for x in (-1, 1):
            C.rantai([(x * 0.10, 1.41, -0.30), (x * 0.155, 1.44, -0.40), (x * 0.170, 1.49, -0.47)], (0.030, 0.017, 0.003), n=5)
            C.rantai([(x * 0.11, 1.37, -0.14), (x * 0.19, 1.43, -0.08), (x * 0.22, 1.52, -0.03)], (0.032, 0.018, 0.003), n=5)
        for m, x in zip(MATA, (-1, 1)):                        # tangkai mata
            C.rantai([(x * 0.065, 1.44, -0.28), V(x * 0.115, 1.53, -0.31), m + V(-x * 0.012, -0.040, 0.012)], (0.036, 0.028, 0.040), n=6)
            K = b.lapis("mata_hitam")
            K.el(m, (0.056, 0.070, 0.056), putar(z=-x * 24))
        berbutir(C, 8, 0.003, 46)
        A = b.lapis(KM)
        for x in (-1, 1):                                      # antena bercabang tiga
            a = V(x * 0.035, 1.455, -0.345)
            A.rantai([a, V(x * 0.075, 1.56, -0.47), V(x * 0.11, 1.70, -0.50)], (0.022, 0.016, 0.012), n=6)
            for q in ([V(x * 0.11, 1.70, -0.50), V(x * 0.17, 1.80, -0.56), V(x * 0.27, 1.79, -0.66), V(x * 0.34, 1.70, -0.71)],
                      [V(x * 0.11, 1.70, -0.50), V(x * 0.11, 1.80, -0.48), V(x * 0.15, 1.84, -0.37), V(x * 0.21, 1.79, -0.27)],
                      [V(x * 0.075, 1.56, -0.47), V(x * 0.11, 1.57, -0.62), V(x * 0.19, 1.54, -0.72), V(x * 0.27, 1.45, -0.74)]):
                A.rantai(q, (0.011, 0.0085, 0.0065, 0.0040), n=7)
            # sisik antena: dayung lebar berbulu di samping kepala
            p = V(x * 0.135, 1.345, -0.29)
            A.rantai([V(x * 0.09, 1.355, -0.28), p + V(x * 0.03, 0, -0.02)], (0.028, 0.019), k=0.01)
            sirip(b, [p, p + V(x * 0.025, -0.012, -0.03), p + V(x * 0.045, -0.03, -0.06)], [p + V(x * 0.19, 0.085, -0.03), p + V(x * 0.21, -0.005, -0.12), p + V(x * 0.12, -0.085, -0.17)], tebal=0.008, jari=0.014, bahan=SR, taji=0.08, pendar=0.0, lekuk=0.1)
        T = b.lapis("gigi_kaca", 0.002)                        # taring atas
        rng = np.random.default_rng(12)
        q = [V(np.sin(a) * 0.068, 1.292 - 0.022 * (1 - np.cos(a)), -0.338 + 0.035 * (1 - np.cos(a))) for a in np.linspace(-1.15, 1.15, 9)]
        gigi(T, q, [V(-p[0] * 2.5, -1, -0.2) for p in q], [0.042, 0.060, 0.045, 0.070, 0.050, 0.070, 0.045, 0.060, 0.042], 0.0085, (0, 0, -0.5), rng, 0.1)

    def f_rahang(b):
        F = b.lapis(DG, 0.02)
        F.el((0, 1.165, -0.295), (0.082, 0.050, 0.075), putar(x=-30))
        F.el((0, 1.205, -0.335), (0.055, 0.035, 0.055), k=0.012, op="-")
        F.tanda(dekat_ruas(((-0.02, 1.19, -0.32), (0.02, 1.19, -0.32), 0.040, 0.075)))
        T = b.lapis("gigi_kaca", 0.002)
        rng = np.random.default_rng(13)
        q = [V(np.sin(a) * 0.062, 1.190 + 0.020 * (1 - np.cos(a)), -0.355 + 0.040 * (1 - np.cos(a))) for a in np.linspace(-1.1, 1.1, 8)]
        gigi(T, q, [V(-p[0] * 2.5, 1, -0.2) for p in q], [0.040, 0.055, 0.042, 0.064, 0.064, 0.042, 0.055, 0.040], 0.0080, (0, 0, -0.5), rng, 0.1)
        C = b.lapis(KM, 0.008)
        for x in (-1, 1):                                      # kaki rahang: tiga pasang berkait
            for i, (u, y, z, L) in enumerate(((0.100, 1.195, -0.285, 0.210), (0.070, 1.150, -0.315, 0.175), (0.040, 1.125, -0.335, 0.135))):
                p = V(x * u, y, z)
                q_ = p + V(x * 0.035, -L * 0.45, -0.075)
                e = p + V(-x * u * 0.30, -L * 0.90, -0.085)
                C.rantai([p, q_], (0.020 - 0.002 * i, 0.017 - 0.002 * i), k=0.008)
                C.el(q_, (0.022 - 0.002 * i,) * 3, k=0.005)
                C.rantai([q_, (q_ + e) / 2 + V(x * 0.012, 0, -0.024), e], (0.016 - 0.0015 * i, 0.013 - 0.0015 * i, 0.004), k=0.004, n=5)

    def f_lengan(b, S):
        x = 1 if S == "R" else -1
        a, e = J["lengan" + S], J["hasta" + S]
        F = b.lapis(DG, 0.02)
        F.el(a, (0.055,) * 3)
        F.el(e, (0.052,) * 3)
        C = b.lapis(KT, 0.012)
        ruas_kitin(C, a, e, 0.056, 0.060, 10, 3, (x, -0.3, 0.3))
        berbutir(C, 11, 0.004)

    def f_hasta(b, S):
        x = 1 if S == "R" else -1
        e, w, g = J["hasta" + S], J["pgl" + S], J["gada" + S]
        F = b.lapis(DG, 0.02)
        F.el(w, (0.050,) * 3)
        C = b.lapis(KT, 0.014)                                 # ruas merus: batang tebal bergaris
        C.rantai([e, (e + w) / 2 + V(x * 0.018, 0, -0.015), w], (0.060, 0.076, 0.052), n=8)
        C.el(e, (0.058,) * 3, k=0.01)
        berbutir(C, 13, 0.004)
        K = b.lapis(KM, 0.016)                                 # gada: propodus membengkak dan daktil pemukul
        d = satuan(g - w)
        K.rantai([w, w + d * 0.09, g], (0.050, 0.078, 0.062), n=8)
        K.el(g + d * 0.020, (0.088, 0.092, 0.088), k=0.02)
        K.el(g + V(0, -0.030, -0.052), (0.062, 0.070, 0.060), k=0.018)
        K.rantai([g + V(0, 0.045, -0.050), g + V(0, -0.050, -0.125), g + V(-x * 0.01, -0.160, -0.095), g + V(-x * 0.02, -0.215, -0.010)], (0.044, 0.040, 0.026, 0.005), k=0.012, n=7)
        for i, (u, v) in enumerate(((0.070, 0.02), (0.060, -0.045), (-0.070, 0.02))):
            p = g + V(x * u, v, -0.01)
            K.rantai([p - V(x * u * 0.3, 0, 0), p + V(x * u * 0.45, 0.012, -0.012), p + V(x * u * 0.65, 0.035, -0.008)], (0.028, 0.015, 0.003), k=0.012, n=4)
        berbutir(K, 15, 0.005, 30)
        T = b.lapis("gigi_kaca", 0.002)
        q = [w + (g - w) * u + V(0, -0.052, 0.028) for u in (0.15, 0.34, 0.53, 0.72, 0.90)]
        gigi(T, q, V(0, -0.75, 0.65), [0.045, 0.060, 0.050, 0.068, 0.048], 0.0090, (0, 0, -0.4))

    d = [Bagian("badan", None, J["badan"], f_badan, 1.3), Bagian("ekor", "badan", EKOR[0], f_ekor, 2.2), Bagian("dada", "badan", J["dada"], f_dada, 1.7),
         Bagian("kepala", "dada", LEHER, f_kepala, 2.6, h=0.0034), Bagian("rahang", "kepala", RAHANG[0], f_rahang, 1.0, h=0.0034)]
    for S in "LR":
        d += [Bagian("lengan" + S, "dada", J["lengan" + S], lambda b, S=S: f_lengan(b, S), 0.5), Bagian("hasta" + S, "lengan" + S, J["hasta" + S], lambda b, S=S: f_hasta(b, S), 1.5, h=0.0036)]
    for i, q in enumerate(J["kaki"]):
        d.append(Bagian("kaki%d" % (i + 1), "badan", q[0], lambda b, q=q, i=i: kaki_kitin(b, *q, 0.036, KT, DG, i * 7, 2), 0.55, h=0.0036))
    return d


def rangka():
    from rupa_data import T
    J = titik()
    d = rangka_enam((J["badan"], V(0, 0.73, -0.02)), J["dada"], LEHER, KEPALA, V(0, 1.45, -0.29), J["kaki"], RAHANG, 1.0,
                    seg_badan=[(V(0, 0.70, -0.02), V(0, 0.70, 0.34)), (V(-0.13, 0.70, 0.12), V(0.13, 0.70, 0.12))],
                    seg_dada=[(V(0, 0.82, -0.02), V(0, 1.20, -0.15))],
                    seg_kepala=[(V(-0.10, 1.37, -0.25), V(0.10, 1.37, -0.25)), (V(0, 1.47, -0.28), V(0, 1.52, -0.52))])
    for t in d:
        if t["n"].startswith("kaki") or t["n"].startswith("betis"):
            t["r"] = 0.012
    rantai_tulang(d, "ekor", "badan", "ekor", EKOR, 0.035)
    for i, (S, x) in enumerate((("L", -1), ("R", 1))):
        m = MATA[i]
        d.append(T("tangkai" + S, "kepala", "kepala", (x * 0.065, 1.45, -0.28), m, 0.010, [(V(x * 0.115, 1.53, -0.31), m)]))
        d.append(T("sungut" + S, "kepala", "kepala", (x * 0.035, 1.455, -0.345), (x * 0.20, 1.80, -0.55), 0.012,
                   [(V(x * 0.075, 1.56, -0.47), V(x * 0.11, 1.70, -0.50)), (V(x * 0.11, 1.70, -0.50), V(x * 0.34, 1.70, -0.71)), (V(x * 0.11, 1.80, -0.48), V(x * 0.21, 1.79, -0.27)), (V(x * 0.11, 1.57, -0.62), V(x * 0.27, 1.45, -0.74))]))
        d.append(T("lengan" + S, "dada", "lengan" + S, J["lengan" + S], J["hasta" + S], 0.022))
        d.append(T("hasta" + S, "lengan" + S, "hasta" + S, J["hasta" + S], J["pgl" + S], 0.020))
        g = J["gada" + S]
        d.append(T("tangan" + S, "hasta" + S, "hasta" + S, J["pgl" + S], g, 0.016, [(J["pgl" + S], g), (g, g + V(0, -0.14, -0.08)), (g, g + V(0, -0.05, -0.12))]))
    return d, [("tangkai" + S, MATA[i] + V(x * 0.010, 0.006, -0.016), 0.056, satuan(V(x * 0.40, 0.10, -1)), 1.15) for i, (S, x) in enumerate((("L", -1), ("R", 1)))]
