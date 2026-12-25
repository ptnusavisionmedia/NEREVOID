"""Selam Berat: awak yang menyatu dengan baju selam dalam. Titik lemah = dua tabung kuning di punggung."""
import numpy as np
from medan import V, satuan, basis, putar, fbm, punggung, halus
from tubuh import (makhluk, Bagian, lipat, robek, compang, pita, dekat, tempel, taburan, tumbuh_karang, teritip, selubung, tangan)


@makhluk("selam_berat", 2.0, 9000, h=0.0045)
def selam_berat():
    J = {"pinggul": V(0, 1.0, 0.03), "badan": V(0, 1.10, 0.03), "kepala": V(0, 1.58, -0.07)}
    for s, x in (("L", -1), ("R", 1)):
        J["lengan" + s] = V(x * 0.272, 1.475 - (0.02 if x > 0 else 0), -0.005)
        J["hasta" + s] = V(x * 0.352, 1.15, 0.02 - (0.05 if x > 0 else 0))
        J["pgl" + s] = V(x * 0.335, 0.895, -0.10 - (0.06 if x > 0 else 0))
        J["paha" + s] = V(x * 0.128, 0.955, 0.03)
        J["betis" + s] = V(x * 0.150, 0.525, -0.02)
        J["mata" + s] = V(x * 0.158, 0.125, 0.04)
    KS, HC = "kanvas_selam", V(0, 1.785, -0.12)
    HR = putar(x=4, z=-5)

    def kanvas(b, F, ax, benih, tebal=0.02):
        F.riak(lipat(ax, 11, 5, tebal, benih), detail=False)
        F.riak(lipat(ax, 30, 10, 0.010, benih + 3))
        F.tanda(lambda P: 0.7 * halus(fbm(P, 9, 4, benih), 0.5, 0.66))
        return F

    def cincin(b, c, ax, R, lebar=0.03, bahan="tembaga", baut=10):
        ax = satuan(ax)
        F = b.lapis(bahan, 0.004)
        F.sl(V(c) - ax * lebar / 2, V(c) + ax * lebar / 2, R, r=0.007)
        F.tr(V(c) - ax * lebar * 0.42, ax, R, 0.0075)
        F.tr(V(c) + ax * lebar * 0.42, ax, R, 0.0075)
        B = basis(ax, (0.1, 0.2, 1))
        for i in range(baut):
            a = i * 6.2832 / baut
            p = V(c) + (B[:, 0] * np.cos(a) + B[:, 1] * np.sin(a)) * R
            F.el(p, (0.0085,) * 3)
        return F

    def f_pinggul(b):
        F = b.lapis(KS, 0.05)
        F.el((0, 1.02, 0.03), (0.215, 0.125, 0.165))
        for s in "LR":
            F.el(J["paha" + s], (0.122, 0.125, 0.125))
        kanvas(b, F, (0, 1, 0.1), 3)
        S = b.lapis("tali")
        S.salin(F, 0.014, pita((0, 1, 0.05), 1.065, 0.05))
        T = b.lapis("baja:timah", 0.004)            # pemberat timah di sabuk
        for a in (-62, -31, 0, 31, 62, 118, 150, 210, 242):
            R = putar(y=-a)
            p, n = tempel(F, V(0, 1.06, 0.03) + R @ V(0, 0, -0.17), R @ V(0, 0, -1))
            if p is not None:
                T.kt(p + n * 0.02, (0.066, 0.078, 0.036), 0.008, R)

    def f_badan(b):
        F = b.lapis(KS, 0.06)
        F.el((0, 1.15, 0.02), (0.205, 0.15, 0.165))
        F.el((0, 1.33, -0.005), (0.235, 0.21, 0.175), putar(x=-8))
        for s, x in (("L", -1), ("R", 1)):
            F.rc(J["lengan" + s] + V(-x * 0.03, 0, 0), (0, 1.47, 0.0), 0.112, 0.12)
        kanvas(b, F, (0.2, 1, 0), 6, 0.022)
        K = b.lapis("tembaga", 0.02)                 # pelat dada
        K.salin(F, 0.017, lambda P: np.maximum(1.355 - 0.5 * np.clip(np.abs(P[0]) - 0.05, 0, 0.12) * (1 + 0 * P[1]) - P[1], np.abs(P[0]) - 0.235))
        K.rc((-0.13, 1.495, -0.03), (0.13, 1.495, -0.03), 0.11, k=0.05)
        K.riak(lambda P: 0.006 * (fbm(P, 14, 3, 5) - 0.5), detail=False)
        cincin(b, J["kepala"] + V(0, 0.0, 0), (0, 1, 0.05), 0.158, 0.05, "tembaga", 12)
        B = b.lapis("baja:kuningan", 0.002)          # baut tepi pelat dada
        for z in (-1, 1):
            for i in range(9):
                x = -0.2 + i * 0.05
                p, n = tempel(K, (x, 1.395 - 0.5 * np.clip(abs(x) - 0.05, 0, 0.12), z * 0.18), (0, 0.1, z))
                if p is not None:
                    B.sl(p - n * 0.004, p + n * 0.012, 0.0115, 0.009, 0.002)
        S = b.lapis("tali")
        S.salin(F, 0.016, lambda P: np.minimum(pita((0, 1, 0), 1.165, 0.04)(P), np.maximum(np.abs(np.abs(P[0]) - 0.115) - 0.02, P[1] - 1.42)))
        W = b.lapis("baja:timah", 0.004)             # pemberat dada
        W.kt((0, 1.27, -0.182), (0.17, 0.12, 0.05), 0.014, putar(x=-4))
        W.kt((0, 1.27, -0.21), (0.10, 0.012, 0.02), 0.004, putar(x=-4), op="-")
        # tabung punggung = titik lemah
        T = b.lapis("tabung", 0.004)
        Hh = b.lapis("cat:hitam")
        M = b.lapis("baja:tua", 0.004)
        Cu = b.lapis("baja:kuningan", 0.004)
        for x in (-0.098, 0.098):
            T.rc((x, 1.06, 0.285), (x, 1.46, 0.27), 0.084)
            T.rc((x, 1.46, 0.27), (x, 1.535, 0.267), 0.05, 0.026, k=0.03)
            Cu.sl((x, 1.54, 0.266), (x, 1.60, 0.264), 0.024, r=0.004)
            for y in (1.12, 1.40):
                M.sl((x, y - 0.018, 0.281), (x, y + 0.018, 0.28), 0.091, r=0.004)
        T.riak(lambda P: 0.007 * (fbm(P, 12, 3, 9) - 0.5), detail=False)
        Hh.salin(T, 0.0016, lambda P: np.maximum(np.abs(((P[0] + P[1]) % 0.07) - 0.035) - 0.0165, np.abs(P[1] - 1.26) - 0.055))
        M.kt((0, 1.26, 0.215), (0.24, 0.42, 0.05), 0.012)
        for y in (1.12, 1.40):
            M.kt((0, y, 0.33), (0.05, 0.05, 0.06), 0.006)
        Cu.rc((-0.098, 1.585, 0.264), (0.098, 1.585, 0.264), 0.0175)
        Cu.sl((0, 1.585, 0.264), (0, 1.585, 0.335), 0.026, r=0.004)
        Rm = b.lapis("cat:merah", 0.003)              # roda katup merah
        Rm.tr((0, 1.585, 0.342), (0, 0, 1), 0.047, 0.0098)
        for a in (0, 60, 120):
            v = V(np.cos(np.radians(a)), np.sin(np.radians(a)), 0) * 0.047
            Rm.rc(V(0, 1.585, 0.342) - v, V(0, 1.585, 0.342) + v, 0.0065)
        L = b.lapis("lampu_merah")                    # ukuran tekanan menyala
        M.sl((0, 1.485, 0.29), (0, 1.485, 0.365), 0.036, r=0.004)
        L.sl((0, 1.485, 0.33), (0, 1.485, 0.369), 0.027, r=0.004)
        G = b.lapis("karet:", 0.006)                  # selang ke pelat dada
        for x in (-1, 1):
            G.rantai([(x * 0.10, 1.585, 0.26), (x * 0.19, 1.63, 0.23), (x * 0.235, 1.60, 0.08), (x * 0.18, 1.52, -0.07), (x * 0.12, 1.455, -0.135)], (0.021,) * 5, k=0, n=8)
        G.riak(lambda P: 0.0022 * np.sin((P[2] + 0.6 * P[1]) * 520))
        Cu.sl((-0.12, 1.455, -0.12), (-0.12, 1.45, -0.165), 0.028, r=0.004)
        Cu.sl((0.12, 1.455, -0.12), (0.12, 1.45, -0.165), 0.028, r=0.004)
        rng = np.random.default_rng(4)
        tk = taburan(K, rng, (0.17, 1.52, 0.02), (0.5, 0.85, 0.0), 0.10, 34)
        X = b.lapis("karang_b", 0.014)
        selubung(X, rng, tk[:18], 0.036)
        tumbuh_karang(X, rng, tk[18:31], 0.055, 0.0165, 1, 0.7, 0.5)
        teritip(b.lapis("teritip"), rng, taburan(K, rng, (0.12, 1.42, -0.15), (0.2, 0.3, -1), 0.08, 11), 0.01, 0.02)
        teritip(b.lapis("teritip"), rng, taburan(F, rng, (-0.14, 1.12, -0.1), (-0.6, 0, -1), 0.09, 9), 0.01, 0.018)

    def f_kepala(b):
        H = b.lapis("tembaga", 0.012)
        H.el(HC, (0.178, 0.188, 0.184), HR)
        H.rc(J["kepala"] + V(0, 0.0, 0.01), HC + V(0, -0.06, 0.01), 0.112, 0.15, k=0.03)
        H.sl(J["kepala"] + V(0, 0.018, 0), J["kepala"] + V(0, 0.05, -0.006), 0.15, r=0.008, k=0.02)
        H.riak(lambda P: 0.010 * (fbm(P, 11, 3, 2) - 0.5), detail=False)
        # penyok besar
        H.el(HC + HR @ V(-0.178, 0.11, 0.03), (0.03, 0.06, 0.06), k=0.05, op="-")

        def jendela(arah, r, jeruji=True):
            d = satuan(HR @ V(arah))
            c = HC + d * 0.165
            H.sl(c - d * 0.03, c + d * 0.03, r + 0.022, r + 0.016, 0.006, k=0.012)
            H.sl(c - d * 0.05, c + d * 0.06, r, r=0.002, k=0.003, op="-")
            H.tr(c + d * 0.028, d, r + 0.01, 0.0095)
            B = basis(d)
            for i in range(8):
                a = i * 0.7854 + 0.39
                H.el(c + d * 0.03 + (B[:, 0] * np.cos(a) + B[:, 1] * np.sin(a)) * (r + 0.012), (0.0095,) * 3, k=0.002)
            return c, d, B
        c0, d0, B0 = jendela((0, 0.0, -1), 0.078)
        ks = b.lapis("kaca_helm")
        for x in (-1, 1):
            c, d, B = jendela((x * 0.93, 0.06, -0.38), 0.045)
            ks.el(c + d * 0.002, (0.049, 0.049, 0.016), B)
            for t in (-0.017, 0.017):
                H.rc(c + B[:, 0] * t - B[:, 1] * 0.05 + d * 0.026, c + B[:, 0] * t + B[:, 1] * 0.05 + d * 0.026, 0.0055, k=0.003)
        jendela((0, 0.80, -0.55), 0.03)
        ks.el(HC + satuan(HR @ V(0, 0.80, -0.55)) * 0.166, (0.034, 0.034, 0.034))
        # jeruji depan: dua utuh, satu patah
        for t, a, e in ((-0.03, -0.088, 0.088), (0.034, 0.02, 0.088)):
            p, q = c0 + B0[:, 0] * t + B0[:, 1] * a + d0 * 0.037, c0 + B0[:, 0] * t + B0[:, 1] * e + d0 * 0.037
            H.rc(p, q, 0.0072, k=0.003)
        H.rc(c0 - B0[:, 0] * 0.088 - B0[:, 1] * 0.018 + d0 * 0.036, c0 + B0[:, 0] * 0.088 - B0[:, 1] * 0.026 + d0 * 0.036, 0.0072, k=0.003)
        # retak di sisi kanan helm, karang menerobos keluar
        rt = [HC + HR @ V(*v) for v in ((0.07, 0.19, -0.07), (0.11, 0.15, -0.09), (0.125, 0.12, -0.045), (0.16, 0.08, -0.07), (0.165, 0.03, 0.0), (0.18, -0.03, 0.02))]
        for p, q in zip(rt[:-1], rt[1:]):
            H.rc(p, q, 0.012, 0.009, k=0.002, op="-")
        D = b.lapis("rambut")
        D.el(HC, (0.155, 0.165, 0.16), HR)
        D.potong(lambda P: -0.128 - (P[2] - HC[2]))
        H.rc(HC + HR @ V(0, 0.155, 0.09), HC + HR @ V(0, 0.165, 0.13), 0.03, 0.026, k=0.01)       # katup buang
        H.sl(HC + HR @ V(-0.12, 0.0, 0.13), HC + HR @ V(-0.155, 0.0, 0.168), 0.03, r=0.004)
        rng = np.random.default_rng(14)
        tk = taburan(H, rng, HC + HR @ V(0.12, 0.12, -0.02), HR @ V(0.85, 0.7, -0.1), 0.095, 46)
        X = b.lapis("karang_b", 0.012)
        selubung(X, rng, tk[:22], 0.028)
        tumbuh_karang(X, rng, tk[22:40], 0.048, 0.0145, 1, 0.6, 0.55)
        teritip(b.lapis("teritip"), rng, taburan(H, rng, HC + HR @ V(-0.1, -0.09, -0.1), HR @ V(-0.8, -0.3, -0.7), 0.06, 10), 0.008, 0.017)
        teritip(b.lapis("teritip"), rng, taburan(H, rng, HC + HR @ V(0.02, 0.1, 0.12), HR @ V(0, 0.5, 1), 0.10, 14), 0.009, 0.02)

    dl = satuan(HR @ V(0, 0, -1))
    LC = HC + dl * 0.160

    def f_lampu(b):
        K = b.lapis("kaca_helm")
        B = basis(dl)
        K.el(LC, (0.0785, 0.0785, 0.026), B)

        def wajah(P):
            q = [P[i] - LC[i] for i in range(3)]
            x = q[0] * HR[0, 0] + q[1] * HR[1, 0] + q[2] * HR[2, 0]
            y = q[0] * HR[0, 1] + q[1] * HR[1, 1] + q[2] * HR[2, 1]
            kep = 1 - halus(np.sqrt((x / 0.044) ** 2 + ((y + 0.006) / 0.062) ** 2), 0.72, 1.12)
            mt = sum(1 - halus(np.sqrt(((x - s * 0.018) / 0.0115) ** 2 + ((y - 0.014) / 0.0085) ** 2), 0.5, 1.2) for s in (-1, 1))
            ml = 1 - halus(np.sqrt((x / 0.012) ** 2 + ((y + 0.034) / 0.02) ** 2), 0.6, 1.2)
            return np.clip(0.6 * kep + 0.55 * np.clip(mt + ml, 0, 1), 0, 1)
        K.tanda(wajah)

    def f_lengan(b, s):
        x = 1 if s == "R" else -1
        a, e = J["lengan" + s], J["hasta" + s]
        F = b.lapis(KS, 0.03)
        F.rc(a, e, 0.112, 0.082)
        F.el(a, (0.118, 0.122, 0.12))
        kanvas(b, F, e - a, 20 + x, 0.024)
        P1 = b.lapis("tembaga", 0.01)               # pelat bahu bertumpuk
        for i, (t, r) in enumerate(((0.02, 0.137), (0.27, 0.124), (0.48, 0.113))):
            c = a + (e - a) * t
            G = b.bantu()
            G.el(c, (r, r * 1.02, r))
            P1.salin(G, 0.0, lambda P, c=c, r=r: np.maximum(np.maximum((c[1] - r * 0.28) - P[1], -(x * (P[0] - c[0]) + r * 0.35)), np.abs(P[2] - c[2]) - r * 0.93))
        P1.riak(lambda P: 0.006 * (fbm(P, 15, 3, 3) - 0.5), detail=False)
        cincin(b, e - (e - a) * 0.1, e - a, 0.090, 0.028, "tembaga", 8)
        rng = np.random.default_rng(60 + x)
        if s == "R":
            tk = taburan(P1, rng, a + V(0.06, 0.06, 0.0), (0.8, 0.7, 0), 0.1, 34)
            X = b.lapis("karang_b", 0.012)
            selubung(X, rng, tk[:18], 0.034)
            tumbuh_karang(X, rng, tk[18:29], 0.055, 0.0165, 1, 0.7, 0.5)
        teritip(b.lapis("teritip"), rng, taburan(P1, rng, a + V(x * 0.1, 0.0, -0.05), (x, 0.2, -0.6), 0.09, 10), 0.01, 0.02)

    def f_hasta(b, s):
        x = 1 if s == "R" else -1
        e, w = J["hasta" + s], J["pgl" + s]
        d = satuan(w - e)
        F = b.lapis(KS, 0.02)
        F.rc(e, w, 0.081, 0.058)
        kanvas(b, F, d, 30 + x, 0.02)
        cincin(b, e + d * 0.20, d, 0.071, 0.034, "tembaga", 8)
        A = b.lapis("baja:tua", 0.008)              # pelat lengan bawah
        A.salin(F, 0.015, lambda P: np.maximum(np.abs((P[0] - e[0]) * d[0] + (P[1] - e[1]) * d[1] + (P[2] - e[2]) * d[2] - 0.11) - 0.062,
                                               -(x * (P[0] - (e[0] + w[0]) / 2) + 0.012)))
        T = b.lapis("karet:abu", 0.02)
        T.rc(w - d * 0.03, w + d * 0.02, 0.058, 0.05)
        mj = satuan(d + V(0, -0.4, 0.05))
        uj = tangan(T, w, mj, (-x, 0, 0.35), 1.62, 0.6, sisi=x, jari=3, k=0.014, pjg=1.0, buka=0.15)
        T.riak(lipat(d, 34, 14, 0.006, 5))
        P2 = b.lapis("baja:tua", 0.004)             # pelat punggung tangan dan ujung jari
        P2.kt(w + mj * 0.085 + V(x * 0.034, 0, 0), (0.022, 0.10, 0.095), 0.01, basis(V(x, 0, 0), mj)[:, [2, 1, 0]])
        for p, dd, r in uj:
            P2.rc(p - dd * 0.024, p + dd * 0.022, r * 1.25, r * 0.5)

    def f_paha(b, s):
        a, e = J["paha" + s], J["betis" + s]
        F = b.lapis(KS, 0.03)
        F.rc(a, e, 0.118, 0.092)
        kanvas(b, F, e - a, 40 + ord(s), 0.026)
        S = b.lapis("tali")
        S.salin(F, 0.012, pita(e - a, np.dot(satuan(e - a), a + (e - a) * 0.38), 0.038))
        K = b.lapis("tembaga", 0.01)                 # pelat lutut
        K.el(e + V(0, 0.01, -0.055), (0.078, 0.098, 0.05))
        K.tr(e + V(0, 0.01, -0.085), (0, 0.05, -1), 0.045, 0.008, k=0.006)

    def f_betis(b, s):
        x = 1 if s == "R" else -1
        e, m = J["betis" + s], J["mata" + s]
        F = b.lapis(KS, 0.025)
        F.rc(e, m + V(0, 0.08, 0), 0.090, 0.082)
        kanvas(b, F, m - e, 50 + x, 0.026)
        G = b.lapis("baja:tua", 0.01)               # pelindung tulang kering
        G.salin(F, 0.018, lambda P: np.maximum(np.maximum(np.abs(P[1] - 0.34) - 0.095, P[2] - e[2] + 0.02), np.abs(P[0] - (e[0] + m[0]) / 2) - 0.07))
        G.riak(lambda P: 0.006 * (fbm(P, 14, 3, 3) - 0.5), detail=False)
        R = putar(y=-x * 12)
        f, q = R @ V(0, 0, -1), V(m[0], 0, m[2])
        B = b.lapis("karet:", 0.03)                 # sepatu timbal
        B.rc(m + V(0, 0.07, 0), m, 0.092, 0.084)
        B.rc(q + V(0, 0.075, 0) - f * 0.03, q + f * 0.13 + V(0, 0.068, 0), 0.078, 0.076)
        B.potong(lambda P: 0.02 - P[1])
        L = b.lapis("baja:timah", 0.006)
        L.kt(q + f * 0.055 + V(0, 0.021, 0), (0.185, 0.042, 0.345), 0.016, R)
        T = b.lapis("tembaga", 0.004)
        T.salin(B, 0.009, lambda P: 0.135 - ((P[0] - q[0]) * f[0] + (P[2] - q[2]) * f[2]))
        S = b.lapis("tali")
        S.salin(B, 0.008, lambda P: np.minimum(np.abs(P[1] - 0.165), np.maximum(np.abs((P[0] - q[0]) * f[0] + (P[2] - q[2]) * f[2] - 0.065), 0.04 - P[1])) - 0.014)
        cincin(b, m + V(0, 0.095, 0), (0, 1, 0), 0.096, 0.026, "tembaga", 8)
        rng = np.random.default_rng(70 + x)
        teritip(b.lapis("teritip"), rng, taburan(B, rng, q + V(x * 0.05, 0.09, 0), (x, 0.3, 0.1), 0.08, 12), 0.009, 0.018)

    d = [Bagian("pinggul", None, J["pinggul"], f_pinggul, 0.9), Bagian("badan", "pinggul", J["badan"], f_badan, 2.7),
         Bagian("kepala", "badan", J["kepala"], f_kepala, 2.3, h=0.0035), Bagian("lampu", "kepala", LC, f_lampu, 0.16, h=0.0035, bahan="menyala")]
    for s in "LR":
        d += [Bagian("lengan" + s, "badan", J["lengan" + s], lambda b, s=s: f_lengan(b, s), 0.9 if s == "L" else 1.1),
              Bagian("hasta" + s, "lengan" + s, J["hasta" + s], lambda b, s=s: f_hasta(b, s), 1.1, h=0.0036),
              Bagian("paha" + s, "pinggul", J["paha" + s], lambda b, s=s: f_paha(b, s), 0.6),
              Bagian("betis" + s, "paha" + s, J["betis" + s], lambda b, s=s: f_betis(b, s), 1.0)]
    return d
