"""Penyelam: penyelam yang tubuhnya memanjang jadi pemburu rendah berkaki empat. Sisa baju neoprena, tali beban, kacamata selam tumbuh ke tengkorak."""
import numpy as np
from medan import V, satuan, basis, putar, lengkung, fbm, derau, punggung, halus
from tubuh import (makhluk, Bagian, lipat, robek, compang, pita, dekat, tempel, taburan, teritip, tangan, cakaran, duri)

EKOR = [V(0, 0.545, 0.50), V(0, 0.500, 0.78), V(0, 0.430, 1.06), V(0, 0.385, 1.34), V(0, 0.400, 1.62)]


def titik():
    J = {"pinggul": V(0, 0.545, 0.40), "perut": V(0, 0.575, 0.18), "dada": V(0, 0.605, -0.10), "leher": V(0, 0.615, -0.40), "kepala": V(0, 0.620, -0.60), "rahang": V(0, 0.585, -0.640)}
    for s, x in (("L", -1), ("R", 1)):
        J["lengan" + s] = V(x * 0.150, 0.565, -0.300)
        J["hasta" + s] = V(x * 0.275, 0.365, -0.125)
        J["pgl" + s] = V(x * 0.250, 0.085, -0.330)
        J["paha" + s] = V(x * 0.115, 0.530, 0.380)
        J["betis" + s] = V(x * 0.245, 0.400, 0.120)
        J["mata" + s] = V(x * 0.225, 0.095, 0.400)
        J["bola" + s] = V(x * 0.240, 0.022, 0.270)
    return J


@makhluk("penyelam", 1.0, 9000, h=0.0036, pita=0.03, ulur=0.018)
def penyelam():
    J = titik()
    KL, NP = "licin_selam", "neoprena"

    def kulit(F, ax, benih, a=0.006):
        B = basis(ax, (0.2, 1, 0.1))

        def f(P):
            u, v, t = (P[0] * B[0, i] + P[1] * B[1, i] + P[2] * B[2, i] for i in range(3))
            return a * (punggung((u * 24, v * 24, t * 5), 1.0, 3, benih) - 0.45)
        F.riak(f)
        F.riak(lambda P: 0.0012 * (fbm(P, 150, 2, benih) - 0.5))
        return F

    def layar(b, tulang_, benih, bahan="sirip"):
        """sirip: selaput di bidang x = 0 antara ujung-ujung tulang (z, y dasar, y puncak)"""
        z = np.array([t[0] for t in tulang_])
        y0 = np.array([t[1] for t in tulang_])
        y1 = np.array([t[2] for t in tulang_])

        def f(P):
            zz = np.broadcast_to(P[2], np.broadcast(P[0], P[1], P[2]).shape)
            i = np.clip(np.searchsorted(z, zz) - 1, 0, len(z) - 2)
            u = np.clip((zz - z[i]) / (z[i + 1] - z[i]), 0, 1)
            atas = y0[i] * (1 - u) + y0[i + 1] * u + ((y1 - y0)[i] * (1 - u) + (y1 - y0)[i + 1] * u) * (1 - 0.42 * np.sin(np.pi * u) ** 0.8) * 0.93
            bawah = np.interp(zz, z, y0) - 0.04
            gel = 0.007 * np.sin(zz * 46 + 4 * np.clip(P[1] - bawah, 0, 1))
            return np.maximum(np.maximum(np.abs(P[0] - gel) - 0.0030, (P[1] - atas) * 0.7), np.maximum((bawah - P[1]) * 0.7, np.maximum(z[0] - zz, zz - z[-1])))
        S = b.lapis(bahan)
        S.pakai(f, (-0.02, y0.min() - 0.05, z[0]), (0.02, y1.max(), z[-1]))
        S.potong(robek(0.66, 11, benih))
        S.tanda(lambda P: 0.6 * halus(fbm(P, 9, 3, benih), 0.45, 0.65))
        return S

    def f_pinggul(b):
        F = b.lapis(KL, 0.05)
        F.el((0, 0.555, 0.40), (0.120, 0.105, 0.150))
        F.rc((0, 0.56, 0.30), (0, 0.54, 0.52), 0.098, 0.078)
        for s in "LR":
            F.el(J["paha" + s], (0.075, 0.078, 0.095))
        kulit(F, (0, 0, 1), 3)
        N = b.lapis(NP)
        N.salin(F, 0.0085, lambda P: P[2] - 0.47 + 0.05 * np.sin(P[0] * 24))
        N.riak(lipat((0.2, 0, 1), 16, 7, 0.010, 4), detail=False)
        N.potong(robek(0.58, 9, 5))
        S = b.lapis("tali")                       # sabuk pemberat
        S.salin(F, 0.018, pita((0, 0.10, 1), 0.352, 0.044))
        T = b.lapis("baja:timah", 0.004)
        for a in (-95, -50, 50, 95, 140, -140):
            R = putar(z=a)
            p, n = tempel(F, V(0, 0.555, 0.30) + R @ V(0, 0.16, 0), R @ V(0, 1, 0))
            if p is not None:
                T.kt(p + n * 0.020, (0.060, 0.032, 0.070), 0.008, R)
        G = b.lapis("tulang", 0.006)
        for i, z in enumerate((0.34, 0.43, 0.52)):
            duri(G, (0, 0.645 - 0.012 * i, z), (0, 1, 0.5), 0.135 - 0.02 * i, 0.012, (0, 0, 0.02))
        layar(b, [(0.33, 0.65, 0.775), (0.36 + 0.03, 0.645, 0.775), (0.48, 0.635, 0.745), (0.56, 0.62, 0.70)], 6)

    def f_badan(b):
        F = b.lapis(KL, 0.045)
        F.el((0, 0.590, 0.16), (0.108, 0.100, 0.150))
        F.el((0, 0.600, -0.10), (0.150, 0.155, 0.235), putar(x=4))
        F.el((0, 0.650, -0.24), (0.130, 0.095, 0.130))
        F.rc((0, 0.61, -0.28), J["leher"], 0.108, 0.080)
        for s, x in (("L", -1), ("R", 1)):
            F.otot((x * 0.05, 0.70, -0.16), J["lengan" + s], 0.055, k=0.04)
            F.otot((x * 0.06, 0.50, -0.18), J["lengan" + s] + V(0, -0.02, 0), 0.045, k=0.04)
            for i in range(7):                    # sangkar rusuk manusia di bawah kulit
                z = -0.225 + i * 0.052
                F.rantai([(x * 0.045, 0.715 - 0.006 * i, z + 0.02), (x * 0.138, 0.66, z), (x * (0.156 - 0.004 * i), 0.575, z - 0.012), (x * 0.095, 0.482 + 0.006 * i, z - 0.045)], (0.006, 0.0095, 0.0095, 0.005), k=0.010, n=5)
        F.riak(lambda P: 0.010 * (fbm(P, 10, 3, 3) - 0.5), detail=False)
        kulit(F, (0, 0.1, 1), 5)

        def garis(P):                             # gurat sisi berpendar
            o = np.zeros(len(P[0]), np.float32)
            for i in range(9):
                z = -0.30 + i * 0.065
                o = np.maximum(o, 1 - halus(np.sqrt((P[1] - 0.628 - 0.012 * np.sin(i * 1.3)) ** 2 + ((P[2] - z) / 1.5) ** 2), 0.004, 0.0095))
            return o * (np.abs(P[0]) > 0.05)
        F.tanda(garis)
        N = b.lapis(NP)                           # sisa baju selam
        N.salin(F, 0.0085, lambda P: np.maximum(0.03 + 0.05 * np.sin(P[0] * 19 + P[1] * 14) - P[2], 0))
        N.riak(lipat((0.2, 0, 1), 15, 7, 0.010, 14), detail=False)
        N.potong(robek(0.575, 8, 9))
        S = b.lapis("tali")                       # tali pundak
        S.salin(F, 0.012, lambda P: np.minimum(np.abs(np.abs(P[0]) - 0.082 + 0.10 * (P[2] + 0.1)) - 0.016, np.abs(P[2] + 0.055 - 0.05 * P[1]) - 0.018))
        S.potong(lambda P: np.maximum(-0.30 - P[2], P[2] - 0.20))
        M = b.lapis("baja:tua", 0.003)
        for x in (-1, 1):
            p, n = tempel(F, (x * 0.13, 0.63, -0.055), (x, 0.3, 0))
            if p is not None:
                M.tr(p + n * 0.012, n, 0.022, 0.0052)
        G = b.lapis("tulang", 0.006)              # tulang punggung menjadi jari-jari layar
        tl = []
        for i, (z, t) in enumerate(((-0.36, 0.09), (-0.27, 0.19), (-0.17, 0.262), (-0.07, 0.265), (0.03, 0.235), (0.13, 0.195), (0.23, 0.155), (0.32, 0.125))):
            y = 0.735 - 0.9 * max(0, z - 0.0) * 0.24 - 0.55 * max(0, -0.2 - z)
            G.el((0, y - 0.01, z), (0.017, 0.018, 0.022), k=0.010)
            duri(G, (0, y, z), (0, 1, 0.34), t, 0.0125, (0, 0, 0.035), n=5)
            tl.append((z + 0.0, y, y + t * 0.93))
        # selaput mengikuti miring jari-jari
        z = [(a + 0.34 * (c - b_) * 0.55, b_, c) for a, b_, c in tl]
        layar(b, z, 16)
        rng = np.random.default_rng(5)
        teritip(b.lapis("teritip"), rng, taburan(F, rng, (0.08, 0.72, -0.18), (0.6, 1, 0), 0.08, 14), 0.007, 0.016)
        teritip(b.lapis("teritip"), rng, taburan(F, rng, (-0.10, 0.70, 0.02), (-0.7, 1, 0), 0.07, 9), 0.006, 0.013)

    def f_kepala(b):
        F = b.lapis(KL, 0.03)
        F.rc(J["leher"] + V(0, 0, 0.03), J["kepala"], 0.080, 0.070)
        F.el((0, 0.650, -0.670), (0.078, 0.062, 0.110))
        F.rc((0, 0.645, -0.72), (0, 0.615, -0.965), 0.054, 0.024, pipih=((0, 1, 0), 0.72))       # moncong atas
        for x in (-1, 1):
            F.rc((x * 0.050, 0.625, -0.64), (x * 0.022, 0.606, -0.955), 0.022, 0.012, k=0.02)
            F.rc((x * 0.03, 0.70, -0.60), (x * 0.018, 0.655, -0.86), 0.013, 0.008, k=0.016)
            F.el((x * 0.012, 0.636, -0.955), (0.0045, 0.006, 0.010), k=0.003, op="-")
            for i in range(4):                    # celah insang di leher
                F.el((x * 0.082, 0.60, -0.50 + i * 0.028), (0.022, 0.050, 0.0055), putar(x=18), k=0.006, op="-")
        F.riak(lambda P: 0.006 * (fbm(P, 24, 3, 2) - 0.5), detail=False)
        kulit(F, (0, 0.1, 1), 8, 0.004)
        F.tanda(lambda P: (1 - halus(np.abs(((P[2] + 0.50) / 0.028 + 0.32 * (P[1] - 0.6) / 0.028) % 1 - 0.0), 0.10, 0.25)) * (np.abs(P[0]) > 0.055) * (P[2] > -0.53) * (P[2] < -0.40) * halus(P[1], 0.555, 0.575) * (1 - halus(P[1], 0.63, 0.65)))
        # kacamata selam: bingkai karet menyatu dengan tengkorak, satu kaca tersisa
        K = b.lapis("karet:", 0.004)
        A = b.lapis("baja:tua", 0.003)
        Kc = b.lapis("mata_bara")
        for x in (-1, 1):
            c, d = V(x * 0.056, 0.672, -0.735), satuan(V(x * 0.80, 0.30, -0.72))
            K.sl(c - d * 0.016, c + d * 0.016, 0.0375, 0.034, r=0.005)
            K.sl(c - d * 0.004, c + d * 0.03, 0.0245, r=0.002, op="-", k=0.002)
            A.tr(c + d * 0.016, d, 0.0290, 0.0040)
            Kc.el(c + d * 0.006, (0.0235, 0.0235, 0.0145), basis(d))
        K.rantai([(-0.03, 0.70, -0.775), (0, 0.698, -0.785), (0.03, 0.70, -0.775)], (0.010, 0.008, 0.010), n=4)
        S = b.lapis("tali")
        S.salin(F, 0.007, lambda P: np.maximum(np.abs(P[2] + 0.665 - 0.55 * (P[1] - 0.66)) - 0.0135, 0.615 - P[1]))
        T = b.lapis("tulang", 0.005)              # lempeng kepala dan taring
        T.rantai([(0, 0.722, -0.60), (0, 0.712, -0.70), (0, 0.672, -0.84), (0, 0.638, -0.945)], (0.012, 0.015, 0.010, 0.007), n=6, pipih=((0, 1, 0.2), 0.7))
        for i, (z, t) in enumerate(((-0.52, 0.070), (-0.57, 0.10), (-0.62, 0.085))):
            duri(T, (0, 0.695 + 0.012 * i, z), (0, 1, 0.75), t, 0.011, (0, 0, 0.02))
        D = b.lapis("gigi", 0.0008)
        for x in (-1, 1):
            for i in range(9):
                u = i / 8
                z, xx = -0.735 - 0.222 * u, x * (0.050 - 0.030 * u)
                pj = 0.030 + 0.020 * (i % 2) + 0.016 * (u > 0.8)
                D.rc((xx, 0.606 - 0.004 * u, z), (xx * 1.05, 0.600 - pj, z - 0.006), 0.0056, 0.0011)
        rng = np.random.default_rng(8)
        teritip(b.lapis("teritip"), rng, taburan(F, rng, (0.05, 0.70, -0.60), (0.8, 1, 0), 0.05, 12), 0.005, 0.011)

    def f_rahang(b):
        a = J["rahang"]
        F = b.lapis(KL, 0.018)
        for x in (-1, 1):
            F.rantai([(x * 0.054, 0.590, -0.630), (x * 0.052, 0.548, -0.74), (x * 0.034, 0.532, -0.87), (x * 0.008, 0.545, -0.975)], (0.024, 0.021, 0.0165, 0.012), n=6)
        F.pakai(lambda P: np.maximum(np.abs(P[1] - 0.542 + 0.35 * (P[2] + 0.8) ** 2 * 0 - 0.10 * np.clip(P[2] + 0.72, 0, 1)) - 0.006, np.sqrt((P[0] / 0.052) ** 2 + ((P[2] + 0.77) / 0.185) ** 2) * 0.05 - 0.05),
                (-0.055, 0.51, -0.97), (0.055, 0.60, -0.60), k=0.018)       # lantai mulut
        kulit(F, (0, 0, 1), 18, 0.004)
        F.tanda(lambda P: 0 * P[0])
        D = b.lapis("gigi", 0.0008)
        for x in (-1, 1):
            for i in range(8):
                u = i / 7
                z, xx = -0.725 - 0.235 * u, x * (0.048 - 0.036 * u)
                pj = 0.034 + 0.018 * ((i + 1) % 2) + 0.018 * (u > 0.8)
                D.rc((xx, 0.548 - 0.006 * np.sin(u * 3), z), (xx * 0.98, 0.556 + pj, z - 0.008), 0.0056, 0.0011)
        G = b.lapis("karet:", 0.003)               # selang napas tertelan, menjuntai dari mulut
        G.rantai([(0.012, 0.560, -0.72), (0.020, 0.575, -0.86), (0.048, 0.548, -0.945), (0.075, 0.44, -0.925), (0.070, 0.33, -0.86)], (0.0125, 0.0125, 0.0125, 0.0125, 0.0115), n=8)
        G.riak(lambda P: 0.0025 * np.sin(P[1] * 560 + P[2] * 260))
        M = b.lapis("baja:tua", 0.003)
        M.sl((0.071, 0.335, -0.863), (0.066, 0.295, -0.845), 0.020, r=0.004)
        M.sl((0.066, 0.300, -0.847), (0.064, 0.285, -0.840), 0.027, r=0.004)

    def f_ekor(b):
        F = b.lapis(KL, 0.03)
        F.rantai([J["pinggul"] + V(0, 0.0, 0.06)] + EKOR, (0.085, 0.074, 0.054, 0.037, 0.023, 0.006), n=7, pipih=((1, 0, 0), 0.86))
        kulit(F, (0, 0.2, 1), 11, 0.007)
        q, _ = lengkung(EKOR, 6)

        def m(P):
            o = np.zeros(len(P[0]), np.float32)
            for c in q[2:-3:3]:
                o = np.maximum(o, 1 - halus(np.sqrt((P[1] - c[1] - 0.012) ** 2 + ((P[2] - c[2]) / 1.5) ** 2), 0.003, 0.0085))
            return o * (np.abs(P[0]) > 0.006)
        F.tanda(m)
        G = b.lapis("tulang", 0.005)
        z = [c[2] for c in EKOR]
        ya = lambda zz: np.interp(zz, z, [c[1] for c in EKOR])
        rr = lambda zz: np.interp(zz, z, [0.066, 0.050, 0.034, 0.020, 0.004])
        atas, bawah = [], []
        for i in range(9):
            zz = 0.56 + i * 0.118
            pj = 0.055 + 0.105 * np.sin(np.clip(i / 8 * 1.15, 0, 1) * 2.9) ** 1.0
            y = ya(zz) + rr(zz) * 0.8
            duri(G, (0, y, zz), (0, 1, 0.9), pj, 0.0085 - 0.0005 * i, (0, 0, 0.01), n=4)
            atas.append((zz + 0.55 * pj, y - 0.010, y + pj * 0.72))
            if i > 2:
                y = ya(zz) - rr(zz) * 0.8
                duri(G, (0, y, zz), (0, -1, 0.9), pj * 0.8, 0.0075 - 0.0005 * i, (0, 0, 0.01), n=4)
                bawah.append((zz + 0.5 * pj, y + 0.010, y - pj * 0.6))
        layar(b, atas, 21)
        # selaput bawah: dibalik lewat y
        zb = np.array([t[0] for t in bawah])
        y0, y1 = np.array([t[1] for t in bawah]), np.array([t[2] for t in bawah])

        def fb(P):
            zz = np.broadcast_to(P[2], np.broadcast(P[0], P[1], P[2]).shape)
            i = np.clip(np.searchsorted(zb, zz) - 1, 0, len(zb) - 2)
            u = np.clip((zz - zb[i]) / (zb[i + 1] - zb[i]), 0, 1)
            bw = np.interp(zz, zb, y0) + (np.interp(zz, zb, y1) - np.interp(zz, zb, y0)) * (1 - 0.42 * np.sin(np.pi * u) ** 0.8)
            return np.maximum(np.maximum(np.abs(P[0] - 0.006 * np.sin(zz * 40)) - 0.0030, (bw - P[1]) * 0.7), np.maximum((P[1] - np.interp(zz, zb, y0) - 0.03) * 0.7, np.maximum(zb[0] - zz, zz - zb[-1])))
        S = b.lapis("sirip")
        S.pakai(fb, (-0.02, y1.min(), zb[0]), (0.02, y0.max() + 0.03, zb[-1]))
        S.potong(robek(0.66, 11, 31))
        S.tanda(lambda P: 0.6 * halus(fbm(P, 9, 3, 7), 0.45, 0.65))

    def f_lengan(b, s):
        x = 1 if s == "R" else -1
        a, e = J["lengan" + s], J["hasta" + s]
        F = b.lapis(KL, 0.02)
        F.rc(a, e, 0.056, 0.038)
        F.el(a, (0.064, 0.074, 0.072))
        F.otot(a, e + V(0, 0.03, 0), 0.055, k=0.03, puncak=0.35)
        F.el(e, (0.041, 0.043, 0.044))
        kulit(F, e - a, 21 + x)
        F.tanda(lambda P: 0 * P[0])
        N = b.lapis(NP)
        N.salin(F, 0.008)
        N.riak(lipat(e - a, 20, 7, 0.010, 24), detail=False)
        N.potong(robek(0.55 if s == "L" else 0.60, 10, 19))
        T = b.lapis("tulang", 0.006)
        duri(T, e + V(x * 0.012, 0.012, 0.02), (x * 0.4, 0.5, 1), 0.085, 0.014, (0, 0.02, 0))

    def f_hasta(b, s):
        x = 1 if s == "R" else -1
        e, w = J["hasta" + s], J["pgl" + s]
        d = satuan(w - e)
        F = b.lapis(KL, 0.016)
        F.rc(e, w, 0.036, 0.025)
        F.otot(e, e + d * 0.20, 0.039, puncak=0.35)
        # tangan manusia menapak: telapak ke bawah, selaput antarjari
        mj = satuan(V(x * 0.10, -0.24, -1))
        uj = tangan(F, w, mj, (0, -1, 0.1), 1.22, 0.10, sisi=-x, k=0.008, pjg=1.6, buka=0.9)
        F.potong(lambda P: -P[1])
        kulit(F, d, 31 + x, 0.004)
        F.tanda(lambda P: 0 * P[0])
        W = b.lapis("sirip", 0.003)
        f = satuan(V(mj[0], 0, mj[2]))
        W.pakai(lambda P: np.maximum(np.abs(P[1] - 0.020 - 0.10 * np.clip(0.11 - ((P[0] - w[0]) * f[0] + (P[2] - w[2]) * f[2]), 0, 0.3)) - 0.0035,
                                     0.5 * (np.sqrt(((P[0] - w[0] - f[0] * 0.14) / 0.082) ** 2 + ((P[2] - w[2] - f[2] * 0.14) / 0.085) ** 2) - 1) * 0.08), w + V(-0.13, -0.09, -0.26), w + V(0.13, 0.05, 0.0))
        W.potong(lambda P: 0.004 - P[1])
        cakaran(b.lapis("cangkang_kecil", 0.002), uj, 0.040, (0, -0.5, 0))

    def f_paha(b, s):
        x = 1 if s == "R" else -1
        a, e = J["paha" + s], J["betis" + s]
        F = b.lapis(KL, 0.025)
        F.rc(a, e, 0.072, 0.043)
        F.otot(a + V(0, 0.01, 0), e + V(0, 0.01, 0.03), 0.072, puncak=0.35)
        F.el(e, (0.045, 0.047, 0.047))
        kulit(F, e - a, 41 + x, 0.007)
        F.tanda(lambda P: 0 * P[0])
        N = b.lapis(NP)
        N.salin(F, 0.008)
        N.riak(lipat(e - a, 18, 7, 0.011, 44), detail=False)
        N.potong(robek(0.585, 9, 39 + x))

    def f_betis(b, s):
        x = 1 if s == "R" else -1
        e, m, q = J["betis" + s], J["mata" + s], J["bola" + s]
        F = b.lapis(KL, 0.018)
        F.rc(e, m, 0.042, 0.025)
        F.otot(e, m + V(0, 0.08, -0.02), 0.046, puncak=0.35)
        F.rc(m, q + V(0, 0.012, 0), 0.028, 0.026)
        F.rc(m, m + V(0, -0.02, 0.05), 0.022, 0.012)
        W = b.lapis("sirip", 0.004)
        T = b.lapis("cangkang_kecil", 0.002)
        uj = []
        for i, a in enumerate((-34, -12, 12, 34)):
            f = putar(y=-x * 10 + a) @ V(0, 0, -1)
            k1, k2 = q + f * 0.075 + V(0, 0.020, 0), q + f * 0.150 + V(0, -0.010, 0)
            F.rc(q, k1, 0.019, 0.0145)
            F.rc(k1, k2, 0.0145, 0.0095)
            T.rc(k2, k2 + f * 0.035 + V(0, -0.010, 0), 0.008, 0.0018)
            uj.append(k2)
        c = q + putar(y=-x * 10) @ V(0, 0, -0.075)
        fz = putar(y=-x * 10)
        def selap(P):
            u = (P[0] - q[0]) * fz[0, 0] + (P[2] - q[2]) * fz[2, 0]
            v = -((P[0] - q[0]) * fz[0, 2] + (P[2] - q[2]) * fz[2, 2])
            r = np.sqrt(u * u + v * v)
            a = np.arctan2(u, np.maximum(v, 1e-4))
            tp = 0.118 + 0.028 * np.abs(np.cos(a * 180 / np.pi / 23 * np.pi + np.pi / 2 * 0))
            return np.maximum(np.abs(P[1] - 0.024 + 0.06 * np.clip(r - 0.06, 0, 1)) - 0.0035, np.maximum((r - tp) * 0.8, (np.abs(a) - 0.62) * np.maximum(r, 0.02)))
        W.pakai(selap, c - V(0.13, 0.03, 0.10), c + V(0.13, 0.03, 0.10))
        W.potong(lambda P: 0.003 - P[1])
        F.potong(lambda P: -P[1])
        T.potong(lambda P: -P[1])
        kulit(F, m - e, 51 + x, 0.004)
        F.tanda(lambda P: 0 * P[0])

    d = [Bagian("pinggul", None, J["pinggul"], f_pinggul, 1.0), Bagian("badan", "pinggul", J["perut"], f_badan, 2.4), Bagian("kepala", "badan", J["leher"], f_kepala, 2.0, h=0.0027),
         Bagian("rahang", "kepala", J["rahang"], f_rahang, 0.95, h=0.0025), Bagian("ekor", "pinggul", EKOR[0], f_ekor, 1.5, h=0.0036)]
    for s in "LR":
        d += [Bagian("lengan" + s, "badan", J["lengan" + s], lambda b, s=s: f_lengan(b, s), 0.45), Bagian("hasta" + s, "lengan" + s, J["hasta" + s], lambda b, s=s: f_hasta(b, s), 1.0, h=0.0028),
              Bagian("paha" + s, "pinggul", J["paha" + s], lambda b, s=s: f_paha(b, s), 0.42), Bagian("betis" + s, "paha" + s, J["betis" + s], lambda b, s=s: f_betis(b, s), 0.75, h=0.0028)]
    return d
