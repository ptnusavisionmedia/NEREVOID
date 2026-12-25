"""Pemburu, subjek N-07: jangkung, tanpa mata, mahkota tulang mengipas, lengan panjang bertaji."""
import numpy as np
from medan import V, satuan, basis, putar, lengkung, fbm, derau, punggung, halus
from tubuh import makhluk, Bagian, lipat, robek, compang, pita, dekat, tempel, taburan, teritip, tangan, cakaran


@makhluk("pemburu", 2.35, 9000, h=0.0042)
def pemburu():
    J = {"pinggul": V(0, 1.19, 0.07), "badan": V(0, 1.27, 0.06), "kepala": V(0, 1.80, -0.13)}
    for s, x in (("L", -1), ("R", 1)):
        J["lengan" + s] = V(x * 0.235, 1.735 + (0.015 if x < 0 else 0), -0.03)
        J["hasta" + s] = V(x * 0.350, 1.315, 0.075)
        J["pgl" + s] = V(x * 0.325, 0.905, -0.10)
        J["paha" + s] = V(x * 0.105, 1.15, 0.06)
        J["betis" + s] = V(x * 0.150, 0.655, -0.085)
        J["tumit" + s] = V(x * 0.150, 0.285, 0.135)
        J["bola" + s] = V(x * 0.158, 0.045, -0.005)
    KL, TL = "licin", "tulang"

    def urat(F, ax, benih, a=0.006):
        """serat otot sejajar anggota badan"""
        B = basis(ax, (0.2, 0.1, 1))

        def f(P):
            u, v, t = (P[0] * B[0, i] + P[1] * B[1, i] + P[2] * B[2, i] for i in range(3))
            return a * (punggung((u * 26, v * 26, t * 4), 1.0, 3, benih) - 0.45)
        F.riak(f)
        F.riak(lambda P: 0.0012 * (fbm(P, 150, 2, benih) - 0.5))
        return F

    def tulangan(G, benih=1, a=0.005):
        G.riak(lambda P: a * (fbm(P, 20, 3, benih) - 0.5), detail=False)
        G.riak(lambda P: 0.0035 * (punggung(P, 55, 3, benih) - 0.45))
        return G

    def f_pinggul(b):
        F = b.lapis(KL, 0.05)
        F.el((0, 1.19, 0.06), (0.125, 0.085, 0.095))
        for s, x in (("L", -1), ("R", 1)):
            F.el(J["paha" + s], (0.082, 0.09, 0.085))
        urat(F, (1, 0.3, 0), 2)
        T = tulangan(b.lapis(TL, 0.012), 4)
        for x in (-1, 1):                   # tulang pinggul menonjol
            T.rantai([(x * 0.03, 1.245, 0.145), (x * 0.115, 1.26, 0.09), (x * 0.145, 1.225, 0.0), (x * 0.115, 1.165, -0.05)], (0.018, 0.024, 0.026, 0.010), pipih=((x, 0, 0), 0.6))
        S = b.lapis("tali")
        S.salin(F, 0.022, pita((0, 1, 0.12), 1.205, 0.045))
        K = b.lapis("jas")                  # sisa kain pengikat, menutup depan dan belakang

        def kain(P):
            t = np.clip(1.22 - P[1], 0, 1)
            g = 0.016 * np.sin(P[0] * 75 + 3 * derau(P, 6, 1)) * np.clip(t * 5, 0, 1)
            zd = -0.055 - 0.10 * t + g
            zb = 0.165 + 0.13 * t + g
            return np.minimum(np.abs(P[2] - zd), np.abs(P[2] - zb)) * 0.8 - 0.0065
        K.pakai(kain, (-0.13, 0.60, -0.22), (0.13, 1.235, 0.33))
        K.potong(lambda P: np.abs(P[0] - 0.01 * np.sin(P[1] * 20)) - (0.105 - 0.05 * np.clip(1.2 - P[1], 0, 1) + 0.03 * (fbm(P, 14, 3, 6) - 0.5)))
        K.potong(lambda P: np.maximum(np.where(P[2] > 0.05, compang(0.72, 0.10, 16, 4)(P), compang(0.80, 0.09, 16, 7)(P)), P[1] - 1.225))
        K.potong(robek(0.63, 8, 5))
        K.riak(lipat((1, 0, 0.1), 20, 5, 0.006, 4))
        K.tanda(lambda P: 0.9 * (1 - halus(P[1] + 0.15 * fbm(P, 9, 3, 3), 0.85, 1.05)))

    def f_badan(b):
        F = b.lapis(KL, 0.045)
        F.el((0, 1.30, 0.055), (0.098, 0.10, 0.08))
        F.el((0, 1.42, 0.035), (0.088, 0.14, 0.072))
        F.el((0, 1.62, -0.01), (0.145, 0.175, 0.125), putar(x=-22))
        F.el((0, 1.735, 0.045), (0.14, 0.085, 0.09), putar(x=-30))
        for s, x in (("L", -1), ("R", 1)):
            F.rc(J["lengan" + s] + V(-x * 0.02, 0, 0), (x * 0.04, 1.755, 0.02), 0.058, 0.07)
            F.otot((x * 0.02, 1.62, -0.115), J["lengan" + s] + V(-x * 0.02, -0.01, -0.03), 0.045, k=0.03)
        F.rc((0, 1.72, 0.0), J["kepala"], 0.075, 0.056)
        urat(F, (0.3, 1, 0), 5, 0.007)
        T = tulangan(b.lapis(TL, 0.010), 6)
        for x in (-1, 1):                   # rusuk pelat melingkar
            for i in range(6):
                y = 1.70 - i * 0.055
                lb = 0.148 - 0.006 * i - 0.004 * i * i * 0.6
                zz = -0.02 + 0.009 * i
                T.rantai([(x * 0.025, y + 0.03, 0.128 - 0.006 * i), (x * lb * 0.8, y + 0.018, 0.09), (x * lb, y - 0.012, zz), (x * lb * 0.78, y - 0.045, zz - 0.095),
                          (x * 0.022, y - 0.05 - 0.004 * i, zz - 0.128 + 0.004 * i)], (0.010, 0.0125, 0.0135, 0.0105, 0.005), k=0.006, n=5, pipih=((0, 1, 0.2), 1.2))
        T.rantai([(0, 1.70, -0.135), (0, 1.58, -0.152), (0, 1.40, -0.118)], (0.026, 0.022, 0.009), pipih=((0, 0, 1), 0.7))
        for i in range(11):                 # duri tulang belakang
            t = i / 10
            y = 1.28 + 0.50 * t
            z = 0.115 + 0.065 * np.sin(t * 2.6)
            pj = 0.045 + 0.085 * np.sin(np.clip(t * 1.15, 0, 1) * 3.0)
            T.el((0, y, z), (0.02, 0.022, 0.024), k=0.012)
            T.rantai([(0, y, z), (0, y + pj * 0.25, z + pj * 0.6), (0, y + pj * 0.75, z + pj)], (0.016, 0.011, 0.003), k=0.01, n=4)
        S = b.lapis("tali")                  # sisa tali penahan
        S.salin(F, 0.030, pita((0.5, 0.86, 0.0), 1.40, 0.04))
        M = b.lapis("baja:tua", 0.003)
        p, n = tempel(F, (-0.062, 1.655, -0.14), (-0.1, 0.0, -1))
        if p is not None:                   # pelat nomor subjek N-07
            Rz = putar(z=14)
            q = p + V(0, 0, -0.043)
            M.kt(q, (0.105, 0.062, 0.010), 0.004, Rz)
            H = b.lapis("cat:hitam")
            huruf = {"N": [(0, 0, 0, 1), (0, 1, 1, 0), (1, 0, 1, 1)], "-": [(0, .5, .8, .5)], "0": [(0, 0, 0, 1), (0, 1, 1, 1), (1, 1, 1, 0), (1, 0, 0, 0)], "7": [(0, 1, 1, 1), (1, 1, .35, 0)]}
            for i, c in enumerate("N-07"):
                for x0, y0, x1, y1 in huruf[c]:
                    f = lambda u, v: q + Rz @ V((0.036 - i * 0.0225) - u * 0.0145, -0.015 + v * 0.03, -0.005)
                    H.rc(f(x0, y0), f(x1, y1), 0.0026)
        C = b.lapis("baja:tua", 0.004)      # kalung penahan dan rantai putus
        c = V(0, 1.785, -0.105)
        C.sl(c - V(0, 0.022, -0.012), c + V(0, 0.022, -0.012), 0.093, r=0.006)
        C.kt(c + V(0, -0.005, -0.098), (0.045, 0.05, 0.03), 0.006)
        q = c + V(0.012, -0.045, -0.113)
        for i in range(6):
            C.tr(q, (1, 0, 0) if i % 2 else (0, 0.2, 1), 0.0135, 0.0052)
            q = q + V(0.012, -0.018, 0.0045 if i < 3 else 0.001)

    def f_kepala(b):
        a = J["kepala"]
        F = b.lapis(KL, 0.03)
        F.rantai([a, (0, 1.875, -0.15), (0, 1.945, -0.185)], (0.055, 0.052, 0.06), n=4)
        F.el((0, 1.965, -0.20), (0.075, 0.075, 0.115), putar(x=16))
        F.rc((0, 1.93, -0.24), (0, 1.885, -0.345), 0.055, 0.038)
        F.rantai([(0.0, 1.885, -0.18), (0, 1.822, -0.27), (0, 1.778, -0.375)], (0.042, 0.03, 0.021), n=4)       # rahang bawah
        F.el((0, 1.850, -0.345), (0.034, 0.026, 0.085), putar(x=24), k=0.012, op="-")
        F.el((0, 1.860, -0.28), (0.07, 0.014, 0.07), putar(x=24), k=0.012, op="-")
        urat(F, (0, 1, 0.3), 8, 0.006)

        def insang(P):                       # celah insang berpendar di leher
            t = np.abs(((P[1] + 0.35 * P[2]) / 0.026) % 1 - 0.5)
            return (1 - halus(t, 0.05, 0.16)) * (1 - halus(np.abs(P[1] - 1.862), 0.02, 0.042)) * halus(np.abs(P[0]), 0.026, 0.04) * (P[2] > -0.215)
        F.riak(lambda P: -0.009 * insang(P))
        F.tanda(insang)
        T = tulangan(b.lapis(TL, 0.014), 3, 0.006)
        G = b.bantu(0.03)                    # topeng tulang tanpa mata
        G.el((0, 1.982, -0.205), (0.083, 0.062, 0.125), putar(x=20))
        G.rc((0, 1.968, -0.27), (0, 1.888, -0.425), 0.054, 0.021, k=0.035)
        T.salin(G, 0.0, lambda P: 0.85 * ((1.932 + 0.36 * (P[2] + 0.23)) - P[1]) + 0.010 * np.sin(P[2] * 90))
        for x in (-1, 1):                    # rongga mata yang tertutup tulang, tulang pipi
            T.el((x * 0.056, 1.968, -0.300), (0.026, 0.017, 0.036), putar(y=x * 28, x=26), k=0.010, op="-")
            T.el((x * 0.0125, 1.925, -0.425), (0.006, 0.010, 0.022), putar(x=35), k=0.004, op="-")
            T.rc((x * 0.018, 2.008, -0.315), (x * 0.088, 2.002, -0.232), 0.013, 0.017, k=0.010)
            T.rc((x * 0.03, 1.995, -0.325), (x * 0.082, 1.985, -0.225), 0.012, 0.018)
            T.rantai([(x * 0.082, 1.955, -0.225), (x * 0.075, 1.915, -0.24), (x * 0.048, 1.885, -0.30)], (0.02, 0.014, 0.006), k=0.01, n=4)
        T.rc((0, 2.032, -0.24), (0, 1.925, -0.40), 0.012, 0.007)
        # mahkota mengipas; satu bilah patah
        for sd, pj, r in ((-74, 0.25, 0.024), (-44, 0.36, 0.028), (-15, 0.415, 0.031), (15, 0.40, 0.031), (44, 0.17, 0.028), (74, 0.27, 0.024)):
            q = np.radians(sd)
            ar = satuan(V(np.sin(q), np.cos(q) * 0.92, 0.42))
            pk = V(np.sin(q) * 0.052, 1.985 + np.cos(q) * 0.036, -0.165)
            n = satuan(np.cross(ar, (np.cos(q), -np.sin(q), 0.0)))
            patah = sd == 44
            T.rantai([pk, pk + ar * pj * 0.45 + V(0, 0, 0.03), pk + ar * pj + V(0, 0, -0.035)], (r, r * 0.86, r * (0.62 if patah else 0.10)), k=0.018, n=7, pipih=(n, 0.34))
            for k in (0.42, 0.66):           # gerigi tepi
                if not patah:
                    p = pk + ar * pj * k + V(0, 0, 0.02)
                    sm = np.cross(ar, n)
                    T.rc(p, p + sm * np.sign(sd) * 0.045 + ar * 0.03, r * 0.42, 0.003, k=0.012)
        D = b.lapis("gigi", 0.001)
        for x in (-1, 1):                    # gigi jarum
            for i in range(7):
                z = -0.262 - i * 0.0225
                xx = x * (0.044 - 0.0041 * i)
                D.rc((xx, 1.892 - 0.0 + (z + 0.30) * 0.30, z), (xx * 0.94, 1.892 + (z + 0.30) * 0.30 - 0.040 - 0.020 * (i % 2), z - 0.007), 0.0062, 0.0014)
                if i < 6:
                    D.rc((xx * 0.66, 1.812 + (z + 0.30) * 0.44, z), (xx * 0.75, 1.812 + (z + 0.30) * 0.44 + 0.036 + 0.014 * (i % 2), z - 0.006), 0.005, 0.0012)

    def f_lengan(b, s):
        x = 1 if s == "R" else -1
        a, e = J["lengan" + s], J["hasta" + s]
        F = b.lapis(KL, 0.02)
        F.rc(a, e, 0.05, 0.037)
        F.el(a, (0.06, 0.066, 0.062))
        F.otot(a, e + V(0, 0.04, -0.01), 0.05, k=0.03, puncak=0.3)
        F.otot(a + V(0, -0.06, 0.02), e, 0.04, k=0.03, puncak=0.5)
        F.el(e, (0.043, 0.045, 0.045))
        urat(F, e - a, 11)
        T = tulangan(b.lapis(TL, 0.008), 7)  # pelat bahu bersusun dan duri
        for i in range(3):
            c = a + (e - a) * (0.02 + 0.15 * i) + V(x * 0.022, 0.012, 0.004)
            r = 0.074 - 0.009 * i
            T.el(c, (r * 0.62, r * 1.0, r), putar(z=x * -28))
            T.rantai([c + V(x * 0.02, 0.02, 0.01), c + V(x * 0.075, 0.075 - 0.02 * i, 0.03), c + V(x * 0.085, 0.145 - 0.045 * i, 0.055)], (0.02, 0.013, 0.003), k=0.015, n=5)

    def f_hasta(b, s):
        x = 1 if s == "R" else -1
        e, w = J["hasta" + s], J["pgl" + s]
        d = satuan(w - e)
        F = b.lapis(KL, 0.018)
        F.rc(e, w, 0.038, 0.025)
        F.otot(e, e + d * 0.24, 0.041, puncak=0.35)
        uj = tangan(F, w, satuan(d + V(0, -0.5, 0.1)), (-x, 0, 0.3), 1.28, 0.42, sisi=x, k=0.007, pjg=1.75, buka=0.2)
        urat(F, d, 13)
        T = tulangan(b.lapis(TL, 0.008), 9, 0.003)
        cakaran(T, uj, 0.085, (-x, 0, 0.3))
        for p, dd, r in uj:                  # ruas jari berpelat
            T.el(p - dd * 0.05, (r * 1.15, r * 1.15, 0.02), basis(dd), k=0.002)
        # taji sabit dari siku ke belakang-atas
        T.rantai([e + d * 0.20 + V(x * 0.026, 0, 0.012), e + d * 0.05 + V(x * 0.036, 0, 0.055), e + d * -0.14 + V(x * 0.05, 0, 0.115), e - d * 0.30 + V(x * 0.055, 0, 0.115)],
                 (0.022, 0.032, 0.021, 0.003), k=0.01, n=7, pipih=((1, 0, 0), 0.42))
        T.rantai([e + d * 0.10 + V(x * 0.03, 0, -0.005), e + d * 0.24 + V(x * 0.03, 0, 0.0), e + d * 0.38 + V(x * 0.02, 0, 0)], (0.014, 0.026, 0.008), n=5, pipih=((1, 0, 0), 0.5))
        C = b.lapis("baja:tua", 0.003)       # borgol
        c = w - d * 0.045
        C.sl(c - d * 0.02, c + d * 0.02, 0.041, r=0.005)
        if s == "R":
            q = c + V(0, -0.01, 0.052)
            for i in range(4):
                C.tr(q, (1, 0, 0) if i % 2 else (0, 0.2, 1), 0.0125, 0.0048)
                q = q + V(0, -0.0195, 0.002)

    def f_paha(b, s):
        x = 1 if s == "R" else -1
        a, e = J["paha" + s], J["betis" + s]
        F = b.lapis(KL, 0.03)
        F.rc(a, e, 0.07, 0.043)
        F.el(a, (0.078, 0.085, 0.082))
        F.otot(a + V(x * 0.012, -0.03, -0.03), e + V(0, 0.04, -0.01), 0.064)
        F.otot(a + V(0, -0.02, 0.04), e + V(0, 0.02, 0.025), 0.055)
        F.el(e, (0.05, 0.054, 0.052))
        urat(F, e - a, 15, 0.008)
        T = tulangan(b.lapis(TL, 0.01), 11)
        T.el(e + V(0, 0.01, -0.042), (0.04, 0.062, 0.022), putar(x=-12))
        T.rantai([e + V(0, 0.045, -0.05), e + V(0, 0.09, -0.085), e + V(0, 0.14, -0.10)], (0.018, 0.012, 0.003), k=0.012, n=4)
        T.rantai([a + V(x * 0.066, -0.03, -0.01), a + (e - a) * 0.35 + V(x * 0.072, 0, -0.01), a + (e - a) * 0.72 + V(x * 0.05, 0, -0.01)], (0.014, 0.034, 0.008), n=6, pipih=((1, 0, 0), 0.4))

    def f_betis(b, s):
        x = 1 if s == "R" else -1
        e, t, q = J["betis" + s], J["tumit" + s], J["bola" + s]
        F = b.lapis(KL, 0.022)
        F.rc(e, t, 0.044, 0.026)
        F.otot(e + V(0, -0.01, 0.02), e + (t - e) * 0.62 + V(0, 0, 0.018), 0.052, puncak=0.4)
        F.rc(t, t + V(0, 0.055, 0.045), 0.026, 0.017)
        F.rc(t, q, 0.030, 0.032)
        T = b.lapis(TL, 0.006)
        for i, a in enumerate((-26, 2, 30)):
            f = putar(y=-x * 6 + a) @ V(0, 0, -1)
            m = q + f * 0.085 + V(0, 0.022, 0)
            F.rc(q, m, 0.027, 0.021)
            F.rc(m, q + f * 0.15 + V(0, -0.022, 0), 0.021, 0.016)
            T.rantai([q + f * 0.135 + V(0, -0.006, 0), q + f * 0.19 + V(0, 0.0, 0), q + f * 0.245 + V(0, -0.042, 0)], (0.0165, 0.012, 0.0028), k=0.002, n=4)
        f = putar(y=180) @ V(0, 0, -1)
        F.rc(q, q + f * 0.06 + V(0, -0.018, 0), 0.025, 0.016)
        T.rc(q + f * 0.055 + V(0, -0.014, 0), q + f * 0.10 + V(0, -0.04, 0), 0.013, 0.003, k=0)
        F.potong(lambda P: -P[1])
        T.potong(lambda P: -P[1])
        urat(F, t - e, 17)
        T.rantai([e + V(0, -0.05, -0.036), e + (t - e) * 0.35 + V(0, 0, -0.044), e + (t - e) * 0.8 + V(0, 0, -0.026)], (0.012, 0.029, 0.007), k=0.008, n=6, pipih=((0, 0.5, 1), 0.45))
        T.rantai([t + V(0, -0.02, 0.022), t + V(0, 0.03, 0.06), t + V(0, 0.11, 0.085)], (0.014, 0.012, 0.003), k=0.01, n=4)
        tulangan(T, 13, 0.003)

    d = [Bagian("pinggul", None, J["pinggul"], f_pinggul, 1.1), Bagian("badan", "pinggul", J["badan"], f_badan, 3.0),
         Bagian("kepala", "badan", J["kepala"], f_kepala, 2.5, h=0.0032)]
    for s in "LR":
        d += [Bagian("lengan" + s, "badan", J["lengan" + s], lambda b, s=s: f_lengan(b, s), 0.85),
              Bagian("hasta" + s, "lengan" + s, J["hasta" + s], lambda b, s=s: f_hasta(b, s), 1.55, h=0.0032),
              Bagian("paha" + s, "pinggul", J["paha" + s], lambda b, s=s: f_paha(b, s), 0.7),
              Bagian("betis" + s, "paha" + s, J["betis" + s], lambda b, s=s: f_betis(b, s), 1.1, h=0.0036)]
    return d
