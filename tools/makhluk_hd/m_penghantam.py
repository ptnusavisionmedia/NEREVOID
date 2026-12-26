"""Penghantam: raksasa yang menyatu dengan pelat lambung. Kepala kecil terbenam di bawah haluan baja, tinju kanan berupa tonggak tambat, pintu palka di punggung."""
import numpy as np
from medan import V, satuan, basis, putar, fbm, derau, punggung, halus
from tubuh import (makhluk, Bagian, lipat, robek, pita, dekat, tempel, taburan, tumbuh_karang, teritip, selubung, tangan, cakaran, duri)

HK = V(0, 1.560, -0.40)


def titik():
    J = {"pinggul": V(0, 0.93, 0.10), "badan": V(0, 1.06, 0.09), "dada": V(0, 1.34, 0.05), "kepala": V(0, 1.60, -0.20)}
    for s, x in (("L", -1), ("R", 1)):
        J["lengan" + s] = V(x * 0.500, 1.655, 0.0)
        J["hasta" + s] = V(x * 0.690, 1.150, 0.055)
        J["pgl" + s] = V(x * 0.665, 0.700, -0.175)
        J["paha" + s] = V(x * 0.205, 0.90, 0.09)
        J["betis" + s] = V(x * 0.285, 0.495, -0.045)
        J["mata" + s] = V(x * 0.290, 0.140, 0.075)
    return J


@makhluk("penghantam", 2.3, 11500, h=0.0062, pita=0.05, ulur=0.03)
def penghantam():
    J = titik()
    KL, PL, PB = "kulit_badak", "lambung", "lambung_b"

    def kulit(F, ax, benih, a=0.013):
        B = basis(ax, (0.2, 0.1, 1))

        def f(P):
            u, v, t = (P[0] * B[0, i] + P[1] * B[1, i] + P[2] * B[2, i] for i in range(3))
            return a * (punggung((u * 11, v * 11, t * 3), 1.0, 3, benih) - 0.45)
        F.riak(f, detail=False)
        F.riak(lambda P: 0.005 * (punggung(P, 34, 3, benih + 2) - 0.45))
        F.riak(lambda P: 0.002 * (fbm(P, 120, 2, benih) - 0.5))
        F.tanda(lambda P: 0.6 * halus(fbm(P, 7, 4, benih), 0.5, 0.68))
        return F

    def paku(b, F, titik_, r=0.015):
        """deret paku keling; titik_ = [(p, arah)]"""
        K = b.lapis(PB, 0.002)
        for p, a in titik_:
            q, n = tempel(F, p, a, 0.35)
            if q is not None:
                K.el(q, (r, r, r * 0.62), basis(n))
        return K

    def penyok(F, benih, a=0.022):
        F.riak(lambda P: a * (fbm(P, 5, 3, benih) - 0.5), detail=False)
        F.riak(lambda P: 0.003 * (fbm(P, 45, 3, benih) - 0.5))

    def rantai_(b, p, d, n, r=0.026, t=0.0085):
        C = b.lapis("baja:tua", 0.003)
        q = V(p)
        for i in range(n):
            C.tr(q, (1, 0, 0.1) if i % 2 else (0.1, 0.1, 1), r, t)
            q = q + V(d) * r * 1.45
        return C

    def f_pinggul(b):
        F = b.lapis(KL, 0.09)
        F.el((0, 0.95, 0.09), (0.255, 0.17, 0.215))
        for s in "LR":
            F.el(J["paha" + s], (0.170, 0.175, 0.180))
        kulit(F, (1, 0.3, 0), 3)
        S = b.lapis("baja:tua", 0.006)                 # sabuk baja
        S.salin(F, 0.026, pita((0, 1, 0.05), 1.025, 0.085))
        A = b.lapis(PL, 0.01)                          # pelat pelindung menggantung depan dan belakang
        for z, sg, w in ((-0.17, -1, 0.15), (0.335, 1, 0.19)):
            A.kt((0.01, 0.86, z), (w * 2, 0.36, 0.030), 0.012, putar(x=sg * -7, z=2))
        for x in (-1, 1):
            A.kt((x * 0.290, 0.88, 0.08), (0.030, 0.33, 0.27), 0.012, putar(z=x * 14))
        penyok(A, 4)
        paku(b, A, [((x, y, -0.35), (0, 0, -1)) for x in (-0.11, 0.0, 0.12) for y in (0.99, 0.73)] + [((x, y, 0.5), (0, 0, 1)) for x in (-0.15, 0.0, 0.16) for y in (0.99, 0.73)])
        rantai_(b, (0.17, 0.985, -0.165), (0.1, -1, -0.03), 7)

    def f_badan(b):
        F = b.lapis(KL, 0.12)
        F.el((0, 1.12, 0.055), (0.275, 0.19, 0.235))
        F.el((0, 1.22, -0.02), (0.300, 0.21, 0.255))
        F.el((0, 1.50, 0.055), (0.430, 0.30, 0.300), putar(x=-14))
        F.el((0, 1.68, 0.15), (0.390, 0.21, 0.240), putar(x=-24))
        for s, x in (("L", -1), ("R", 1)):
            F.rc(J["lengan" + s] + V(-x * 0.06, 0.02, 0.01), (0, 1.66, 0.08), 0.175, 0.20, k=0.1)
            F.otot((x * 0.05, 1.42, -0.22), J["lengan" + s] + V(-x * 0.04, -0.03, -0.06), 0.12, k=0.08)
        F.rc((0, 1.62, -0.06), J["kepala"] + V(0, 0, 0.02), 0.17, 0.13, k=0.08)
        kulit(F, (0.3, 1, 0), 5, 0.02)
        # pelat dada dan perut bertumpuk
        A = b.lapis(PL, 0.012)
        for i, (y0, y1, w, t) in enumerate(((1.345, 1.535, 0.33, 0.040), (1.185, 1.375, 0.25, 0.030), (1.055, 1.215, 0.21, 0.024))):
            A.salin(F, t, lambda P, y0=y0, y1=y1, w=w: np.maximum(np.maximum(y0 + 0.10 * np.abs(P[0]) - P[1], P[1] - y1), np.maximum(np.abs(P[0]) - w, P[2] + 0.02)))
        A.salin(F, 0.036, lambda P: np.maximum(np.maximum(1.16 - P[1], P[1] - 1.74), np.maximum(np.abs(P[0]) - 0.30, 0.12 - P[2])))
        penyok(A, 7)
        A.tanda(lambda P: ((((P[0] + P[1]) / 0.115) % 1) > 0.5) * (np.abs(P[1] - 1.445) < 0.040) * (P[2] < 0) * halus(fbm(P, 12, 4, 3), 0.40, 0.47) * 1.0)       # sisa garis bahaya
        paku(b, A, [((x, y, -0.6), (0, 0, -1)) for y, n, w in ((1.515, 6, 0.28), (1.385, 5, 0.24), (1.215, 4, 0.19), (1.075, 3, 0.14)) for x in np.linspace(-w, w, n)]
             + [((x, y, 0.7), (0, 0, 1)) for y in np.linspace(1.20, 1.70, 6) for x in (-0.265, 0.265)], 0.0165)
        # pintu palka dengan roda pemutar
        p, n = tempel(A, (0.02, 1.44, 0.6), (0, 0.05, 1), 0.5)
        if p is not None:
            M = b.lapis(PB, 0.008)
            M.sl(p - n * 0.02, p + n * 0.030, 0.185, r=0.010)
            M.tr(p + n * 0.030, n, 0.168, 0.014)
            B = basis(n)
            for i in range(10):
                a = i * 0.6283
                M.el(p + n * 0.036 + (B[:, 0] * np.cos(a) + B[:, 1] * np.sin(a)) * 0.140, (0.013,) * 3, k=0.002)
            W = b.lapis("cat:merah", 0.004)
            c = p + n * 0.085
            W.tr(c, n, 0.088, 0.0125)
            for a in (0.3, 1.35, 2.4):
                v = (B[:, 0] * np.cos(a) + B[:, 1] * np.sin(a)) * 0.088
                W.rc(c - v, c + v, 0.0085)
            W.rc(p, c, 0.020)
        # gading-gading kapal mencuat dari punggung
        G = b.lapis("baja:tua", 0.008)
        for x, y, z, L, m in ((-0.22, 1.80, 0.24, 0.40, -0.35), (0.20, 1.83, 0.22, 0.46, 0.30), (-0.36, 1.68, 0.22, 0.30, -0.75), (0.36, 1.70, 0.20, 0.24, 0.8), (0.02, 1.80, 0.32, 0.32, 0.0)):
            a = satuan(V(m, 1.0, 0.75))
            q = V(x, y, z)
            G.rantai([q - a * 0.08, q + a * L * 0.55, q + a * L + V(0, 0.03, -0.09)], (0.036, 0.031, 0.024), k=0.012, n=6, pipih=((a[2], 0, -a[0]), 0.55))
        G.potong(lambda P: (fbm(P, 16, 3, 5) - 0.70) * 0.2)
        rng = np.random.default_rng(12)
        X = b.lapis("karang_b", 0.03)
        tk = taburan(F, rng, (-0.27, 1.80, 0.12), (-0.5, 1, 0.3), 0.19, 40, 0.5)
        selubung(X, rng, tk[:22], 0.055)
        tumbuh_karang(X, rng, tk[22:36], 0.085, 0.026, 1, 0.8, 0.5)
        teritip(b.lapis("teritip"), rng, taburan(A, rng, (0.17, 1.38, -0.3), (0.3, 0, -1), 0.13, 16, 0.5) + taburan(A, rng, (-0.2, 1.22, -0.3), (-0.4, 0, -1), 0.10, 12, 0.5)
                + taburan(F, rng, (0.27, 1.82, 0.14), (0.5, 1, 0.3), 0.15, 22, 0.5), 0.014, 0.034)

    def f_kepala(b):
        F = b.lapis(KL, 0.035)
        F.rc(J["kepala"] + V(0, 0, 0.03), HK + V(0, 0.0, 0.05), 0.125, 0.105)
        F.el(HK, (0.108, 0.120, 0.120))
        F.rc(HK + V(-0.06, -0.085, -0.02), HK + V(0.06, -0.085, -0.02), 0.052, k=0.05)
        for x in (-1, 1):
            F.rc(HK + V(x * 0.085, -0.03, 0.02), HK + V(x * 0.055, -0.135, -0.075), 0.036, 0.034, k=0.03)
            F.el(HK + V(x * 0.047, 0.018, -0.108), (0.031, 0.021, 0.034), putar(z=x * -14), k=0.014, op="-")
            F.rc(HK + V(x * 0.018, 0.045, -0.115), HK + V(x * 0.088, 0.052, -0.080), 0.021, 0.019, k=0.012)
        F.rc(HK + V(0, 0.015, -0.112), HK + V(0, -0.030, -0.128), 0.016, 0.022, k=0.015)
        for x in (-1, 1):
            F.el(HK + V(x * 0.011, -0.036, -0.146), (0.007, 0.009, 0.010), k=0.004, op="-")
        F.el(HK + V(0, -0.092, -0.125), (0.066, 0.026, 0.050), k=0.012, op="-")          # mulut lebar
        F.riak(lambda P: 0.010 * (fbm(P, 20, 3, 2) - 0.5), detail=False)
        F.riak(lambda P: 0.0045 * (punggung(P, 45, 3, 6) - 0.45))
        F.tanda(lambda P: np.clip(sum(1 - halus(np.sqrt((P[0] - x * 0.047) ** 2 + (P[1] - HK[1] - 0.018) ** 2 + (P[2] - HK[2] + 0.10) ** 2), 0.018, 0.050) for x in (-1, 1)) * 0.9
                                  + (1 - halus(np.sqrt((P[0] / 1.8) ** 2 + (P[1] - HK[1] + 0.092) ** 2 + (P[2] - HK[2] + 0.12) ** 2), 0.02, 0.045)), 0, 1))
        D = b.lapis("rambut")
        D.el(HK + V(0, -0.092, -0.082), (0.060, 0.026, 0.030))
        G = b.lapis("gigi_induk", 0.002)
        for i in range(-4, 5):                          # gigi tumpul dan taring dari besi beton
            x = i * 0.0145
            z = HK[2] - 0.138 + 1.6 * x * x
            G.rc((x, HK[1] - 0.066, z), (x, HK[1] - 0.088 - 0.006 * (i % 2), z - 0.002), 0.0085, 0.0062)
            G.rc((x, HK[1] - 0.120, z + 0.004), (x, HK[1] - 0.100 + 0.004 * (i % 2), z), 0.0085, 0.0060)
        B2 = b.lapis("baja:tua", 0.004)
        for x, L in ((-1, 0.135), (1, 0.100)):
            B2.rantai([HK + V(x * 0.062, -0.130, -0.085), HK + V(x * 0.082, -0.090, -0.170), HK + V(x * 0.078, -0.130 + L, -0.185)], (0.017, 0.0155, 0.011), n=6)
        # haluan: dua pelat miring bertemu di tengah, menaungi wajah
        A = b.lapis(PL, 0.010)
        t = 0.024

        def haluan(P):
            ax = np.abs(P[0])
            # bidang depan: makin ke tengah makin maju, makin ke atas makin mundur
            z = -0.735 + 0.62 * ax + 0.55 * np.clip(P[1] - 1.72, 0, 1) + 1.1 * np.clip(ax - 0.30, 0, 1) ** 1.4
            return (P[2] - z) / 1.30
        A.pakai(lambda P: np.maximum(np.abs(haluan(P)) - t, np.maximum(np.maximum((1.615 + 0.10 * np.abs(P[0]) - P[1]), (P[1] - 2.000 + 0.42 * np.abs(P[0])) * 0.92), (np.abs(P[0]) - 0.415) * 0.95)),
                (-0.44, 1.60, -0.80), (0.44, 2.02, -0.10), k=0.0)
        # atap haluan menyambung ke tengkuk
        A.pakai(lambda P: np.maximum(np.maximum(np.abs(P[1] - (1.905 - 0.30 * np.abs(P[0]) - 0.45 * np.clip(P[2] + 0.42, 0, 1))) - 0.021, (np.abs(P[0]) - 0.33) * 0.95), np.maximum(-0.02 - haluan(P), P[2] + 0.13)),
                (-0.36, 1.65, -0.75), (0.36, 1.95, -0.12), k=0.02)
        penyok(A, 9, 0.026)
        A.potong(lambda P: (0.052 - np.sqrt((P[0] + 0.21) ** 2 + (P[1] - 1.80) ** 2)) if True else P[0], 0.5, 0.004)            # jendela bundar pecah
        Q = b.lapis(PB, 0.006)
        Q.rantai([(0, 1.590, -0.715), (0, 1.72, -0.775), (0, 1.88, -0.715), (0, 2.03, -0.60)], (0.026, 0.036, 0.034, 0.022), n=6, pipih=((1, 0, 0), 0.7))      # tulang haluan
        for x in (-1, 1):
            Q.rantai([(x * 0.03, 1.612, -0.735), (x * 0.20, 1.632, -0.632), (x * 0.40, 1.655, -0.42)], (0.021, 0.022, 0.017), n=6)
        Q.tr((-0.21, 1.80, -0.590), (-0.45, 0.35, -1), 0.060, 0.013)
        Q.riak(lambda P: 0.010 * (fbm(P, 14, 3, 4) - 0.5), detail=False)
        A.tanda(lambda P: ((((P[0] * np.sign(P[0] + 1e-6) + P[1] * 0.8) / 0.13) % 1) > 0.5) * (np.abs(P[1] - 1.700 - 0.03 * np.abs(P[0])) < 0.045) * (P[2] < -0.3) * halus(fbm(P, 13, 4, 5), 0.42, 0.48) * 1.0)
        paku(b, A, [((x * u, 1.665 + 0.02 * u + dy, -1.0), (0, 0, -1)) for x in (-1, 1) for u in (0.10, 0.19, 0.28, 0.37) for dy in (0.0, 0.17 - 0.12 * u)], 0.0165)
        rng = np.random.default_rng(21)
        teritip(b.lapis("teritip"), rng, taburan(A, rng, (0.25, 1.78, -0.55), (0.5, 0.4, -1), 0.10, 22, 0.4) + taburan(A, rng, (-0.10, 1.93, -0.4), (0, 1, -0.3), 0.12, 14, 0.4), 0.012, 0.030)
        M = b.lapis("mata_bara")
        for x in (-1, 1):
            M.el(HK + V(x * 0.047, 0.014, -0.094), (0.0185, 0.0170, 0.0185))

    def f_lengan(b, s):
        x = 1 if s == "R" else -1
        a, e = J["lengan" + s], J["hasta" + s]
        F = b.lapis(KL, 0.05)
        F.rc(a, e, 0.170, 0.122)
        F.el(a, (0.185, 0.195, 0.190))
        F.otot(a, e, 0.165, k=0.05, puncak=0.35)
        F.el(e, (0.135, 0.140, 0.140))
        kulit(F, e - a, 11 + x, 0.018)
        A = b.lapis(PL, 0.010)                          # pelat bahu tiga lapis
        for i, (t, r) in enumerate(((-0.03, 0.262), (0.22, 0.232), (0.45, 0.205))):
            c = a + (e - a) * t + V(x * 0.012, 0.0, 0)
            G = b.bantu()
            G.el(c, (r, r * 1.03, r * 1.04))
            A.salin(G, 0.0, lambda P, c=c, r=r, i=i: np.maximum(np.maximum((c[1] - r * (0.34 if i else 0.16)) - P[1], -(x * (P[0] - c[0]) + r * 0.52)), -(np.sqrt((P[0] - c[0]) ** 2 + (P[1] - c[1]) ** 2 + (P[2] - c[2]) ** 2) - r * 0.84)))
        penyok(A, 13)
        paku(b, A, [(a + V(x * 0.05, 0.0, 0) + putar(y=q) @ V(x * 0.35, 0.02, 0), putar(y=q) @ V(x, 0.05, 0)) for q in (-62, -36, -10, 16, 42, 66)], 0.018)
        rng = np.random.default_rng(30 + x)
        teritip(b.lapis("teritip"), rng, taburan(A, rng, a + V(x * 0.15, 0.15, 0.05), (x, 0.8, 0.2), 0.15, 18, 0.4), 0.014, 0.034)
        if s == "R":
            B2 = b.lapis("baja:tua", 0.006)
            for t, L in ((0.0, 0.17), (0.35, 0.13)):
                q = a + V(0.17, 0.16 - t * 0.55, 0.07)
                B2.rc(q, q + satuan(V(0.8, 0.75, 0.25)) * L, 0.019, 0.017)

    def f_hasta(b, s):
        x = 1 if s == "R" else -1
        e, w = J["hasta" + s], J["pgl" + s]
        d = satuan(w - e)
        F = b.lapis(KL, 0.05)
        F.rc(e, w, 0.128, 0.112)
        F.otot(e, w, 0.158, k=0.05, puncak=0.45)
        kulit(F, d, 14 + x, 0.016)
        A = b.lapis(PL, 0.010)
        cx = (e + w) / 2
        A.salin(F, 0.030, lambda P: np.maximum(np.abs((P[0] - cx[0]) * d[0] + (P[1] - cx[1]) * d[1] + (P[2] - cx[2]) * d[2] - 0.01) - 0.155, -(x * (P[0] - cx[0]) + 0.045 - 0.4 * (P[2] - cx[2]))))
        penyok(A, 15)
        paku(b, A, [(cx + d * u + V(x * 0.4, 0, z), (x, 0, 0)) for u in (-0.12, 0.0, 0.13) for z in (-0.075, 0.075)], 0.0165)
        if s == "R":                                    # tonggak tambat baja menelan tinju
            p = w + d * 0.045
            q = w + d * 0.300
            M = b.lapis(PB, 0.012)
            M.sl(p - d * 0.05, q, 0.132, 0.140, r=0.014)
            M.sl(q - d * 0.045, q + d * 0.050, 0.190, 0.180, r=0.022, k=0.01)
            M.sl(p - d * 0.035, p + d * 0.015, 0.165, r=0.012, k=0.008)
            sm = satuan(np.cross(d, (0, 0, 1)))
            M.rc(p + d * 0.13 - sm * 0.21, p + d * 0.13 + sm * 0.21, 0.038, k=0.012)
            for sg in (-1, 1):
                M.el(p + d * 0.13 + sm * sg * 0.215, (0.052,) * 3, k=0.008)
            penyok(M, 18, 0.016)
            C = b.lapis("baja:tua", 0.003)               # rantai melilit
            B = basis(d)
            for i in range(15):
                a = i / 15 * 6.283
                u = B[:, 0] * np.cos(a) + B[:, 1] * np.sin(a)
                t = -B[:, 0] * np.sin(a) + B[:, 1] * np.cos(a)
                C.tr(p + d * 0.058 + u * 0.150, u if i % 2 else satuan(d + u * 0.2), 0.026, 0.0085)
            rng = np.random.default_rng(44)
            teritip(b.lapis("teritip"), rng, taburan(M, rng, q, V(0.3, 0, -1), 0.13, 16, 0.4), 0.014, 0.030)
        else:                                            # tangan tiga jari tebal bercakar
            uj = tangan(F, w, satuan(d + V(0, -0.35, 0)), (-x, 0, 0.35), 2.45, 0.55, sisi=x, jari=3, k=0.02, pjg=0.92, buka=0.25)
            cakaran(b.lapis("tulang_induk", 0.004), uj, 0.085, (-x, 0, 0.3))
            K = b.lapis("baja:tua", 0.004)
            K.sl(w - d * 0.055, w - d * 0.005, 0.128, r=0.010)

    def f_paha(b, s):
        a, e = J["paha" + s], J["betis" + s]
        F = b.lapis(KL, 0.05)
        F.rc(a, e, 0.165, 0.122)
        F.otot(a + V(0, -0.02, -0.03), e + V(0, 0.06, -0.01), 0.155)
        kulit(F, e - a, 21 + ord(s), 0.018)
        A = b.lapis(PL, 0.012)
        c = e + V(0, 0.02, -0.085)
        A.el(c, (0.118, 0.140, 0.070))
        A.tr(c + V(0, 0.0, -0.045), (0, 0.05, -1), 0.066, 0.013, k=0.008)
        penyok(A, 23)

    def f_betis(b, s):
        x = 1 if s == "R" else -1
        e, m = J["betis" + s], J["mata" + s]
        F = b.lapis(KL, 0.05)
        F.rc(e, m, 0.125, 0.118)
        F.otot(e + V(0, -0.02, 0.03), m + V(0, 0.10, 0.01), 0.135, puncak=0.35)
        R = putar(y=-x * 14)
        f, q, sx = R @ V(0, 0, -1), V(m[0], 0, m[2]), R @ V(1, 0, 0)
        F.rc(q + V(0, 0.085, 0) - f * 0.05, q + f * 0.12 + V(0, 0.070, 0), 0.115, 0.095)
        for i, u in enumerate((-0.085, 0.0, 0.085)):       # jari kaki gajah
            F.rc(q + f * 0.10 + sx * u + V(0, 0.055, 0), q + f * 0.215 + sx * u * 1.25 + V(0, 0.036, 0), 0.052, 0.044, k=0.02)
        F.potong(lambda P: -P[1])
        kulit(F, m - e, 25 + x, 0.016)
        F.potong(lambda P: -P[1])
        T = b.lapis("tulang_induk", 0.004)
        for u in (-0.085, 0.0, 0.085):
            T.rc(q + f * 0.235 + sx * u * 1.25 + V(0, 0.038, 0), q + f * 0.285 + sx * u * 1.3 + V(0, 0.018, 0), 0.030, 0.012)
        T.potong(lambda P: -P[1])
        A = b.lapis(PL, 0.010)                            # pelindung tulang kering
        A.salin(F, 0.030, lambda P: np.maximum(np.maximum(0.165 - P[1], P[1] - 0.425), np.maximum(P[2] - e[2] + 0.02, np.abs(P[0] - (e[0] + m[0]) / 2) - 0.105)))
        penyok(A, 27)
        paku(b, A, [((m[0] + u, y, -0.5), (0, 0, -1)) for u in (-0.075, 0.075) for y in (0.20, 0.30, 0.395)], 0.0145)
        S = b.lapis("baja:tua", 0.005)
        S.salin(F, 0.018, pita((0, 1, 0), 0.150, 0.045))

    d = [Bagian("pinggul", None, J["pinggul"], f_pinggul, 1.1), Bagian("badan", "pinggul", J["badan"], f_badan, 3.0), Bagian("kepala", "badan", J["kepala"], f_kepala, 2.6, h=0.0042)]
    for s in "LR":
        d += [Bagian("lengan" + s, "badan", J["lengan" + s], lambda b, s=s: f_lengan(b, s), 1.0), Bagian("hasta" + s, "lengan" + s, J["hasta" + s], lambda b, s=s: f_hasta(b, s), 1.25, h=0.0052),
              Bagian("paha" + s, "pinggul", J["paha" + s], lambda b, s=s: f_paha(b, s), 0.55), Bagian("betis" + s, "paha" + s, J["betis" + s], lambda b, s=s: f_betis(b, s), 0.85, h=0.0055)]
    return d
