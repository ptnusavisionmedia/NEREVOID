"""Pendengar: tanpa mata, tengkorak lonjong berselubung kulit, mulut tegak bergerigi, dua daun telinga selaput selebar bahu."""
import numpy as np
from medan import V, satuan, basis, putar, fbm, derau, punggung, halus
from tubuh import (makhluk, Bagian, lipat, robek, compang, pita, dekat, tempel, taburan, teritip, tangan, kaki_telanjang, duri)

KP = V(0, 1.672, -0.150)


def titik():
    J = {"pinggul": V(0, 1.00, 0.055), "badan": V(0, 1.08, 0.05), "dada": V(0, 1.27, 0.03), "kepala": V(0, 1.475, -0.045), "tengkorak": V(0, 1.60, -0.095)}
    for s, x in (("L", -1), ("R", 1)):
        J["lengan" + s] = V(x * 0.165, 1.42 + 0.01 * x, -0.005)
        J["hasta" + s] = V(x * 0.232, 1.045, 0.055)
        J["pgl" + s] = V(x * 0.215, 0.715, -0.095)
        J["paha" + s] = V(x * 0.080, 0.965, 0.05)
        J["betis" + s] = V(x * 0.105, 0.535, -0.045)
        J["mata" + s] = V(x * 0.108, 0.095, 0.075)
    return J


def daun(b, x, akar, miring, lebar, tinggi, nr, benih, h_tebal=0.0032):
    """daun telinga: selaput cekung berusuk, tepi compang. akar = pangkal, miring = putaran bidang"""
    R = miring
    o = V(akar)

    def lokal(P):
        q = [P[i] - o[i] for i in range(3)]
        return [q[0] * R[0, j] + q[1] * R[1, j] + q[2] * R[2, j] for j in range(3)]

    def bidang(P):
        u, v, w = lokal(P)                          # u keluar, v atas, w tebal
        uu = u / lebar
        vv = v / tinggi
        r = np.sqrt((uu - 0.42) ** 2 / 0.36 + (vv - 0.10) ** 2 / 0.34)
        a = np.arctan2(vv - 0.02, uu + 0.12)
        rusuk = np.abs(np.sin(a * nr * 0.5)) ** 0.6     # 0 di rusuk
        tepi = 1.10 - 0.30 * rusuk ** 1.1 - 0.10 * (fbm(P, 22, 3, benih) - 0.35)      # rusuk mencuat seperti sirip
        cekung = 0.16 * lebar * (1.35 * uu - 0.9 * uu * uu) - 0.42 * lebar * np.clip(r - 0.55, 0, 1) ** 1.5
        cekung = cekung + 0.018 * np.sin(a * nr) * np.clip(uu * 2, 0, 1)
        rs = np.exp(-((1 - np.abs(np.cos(a * nr * 0.5))) / 0.045) ** 2)
        tb = h_tebal + 0.0055 * rs * (1.15 - np.clip(r, 0, 1)) + 0.010 * np.clip(0.30 - uu, 0, 1)
        d = np.abs(w + cekung) * 0.86 - tb
        return np.maximum(d, (r - tepi) * 0.45 * min(lebar, tinggi) * 0.6), r, a, rs
    F = b.lapis("telinga", 0.004)
    p = [o + R @ V(i * lebar * 1.22, j * tinggi, k * 0.18) for i in (-0.2, 1) for j in (-0.72, 0.90) for k in (-1, 1)]
    F.pakai(lambda P: bidang(P)[0], np.min(p, 0), np.max(p, 0))
    F.potong(lambda P: (fbm(P, 15, 3, benih + 5) - 0.77) * 0.2)
    F.tanda(lambda P: np.clip((1 - halus(bidang(P)[1], 0.10, 0.62)) * 0.9 + 0.25 * bidang(P)[3], 0, 1))
    return F


@makhluk("pendengar", 1.9, 9000, h=0.0036)
def pendengar():
    J = titik()
    KL = "kulit_pucat"

    def urat(F, ax, benih, a=0.005):
        B = basis(ax, (0.2, 0.1, 1))

        def f(P):
            u, v, t = (P[0] * B[0, i] + P[1] * B[1, i] + P[2] * B[2, i] for i in range(3))
            return a * (punggung((u * 30, v * 30, t * 5), 1.0, 3, benih) - 0.45)
        F.riak(f)
        F.riak(lambda P: 0.0010 * (fbm(P, 170, 2, benih) - 0.5))

    def f_pinggul(b):
        F = b.lapis(KL, 0.04)
        F.el((0, 1.005, 0.05), (0.105, 0.075, 0.075))
        for s in "LR":
            F.el(J["paha" + s], (0.060, 0.070, 0.066))
        for x in (-1, 1):
            F.rantai([(x * 0.04, 1.055, 0.095), (x * 0.10, 1.065, 0.045), (x * 0.108, 1.03, -0.012)], (0.012, 0.018, 0.010), k=0.02, n=5)
        urat(F, (1, 0.2, 0), 4)
        K = b.lapis("perban")                    # lilitan kain dan rumbai compang di pinggul
        K.salin(F, 0.012, lambda P: np.maximum(np.abs(P[1] - 0.995 - 0.1 * P[0]) - 0.046, 0))
        K.riak(lipat((0.12, 1, 0), 30, 8, 0.009, 4), detail=False)

        def rok(P):
            t = np.clip(1.0 - P[1], 0, 1)
            a = np.arctan2(P[0], P[2] - 0.05)
            gl = 1 + (0.10 * np.sin(a * 8 + 2 * derau(P, 5, 2)) + 0.05 * np.sin(a * 17)) * np.clip(t * 5, 0, 1)
            rx, rz = (0.118 + 0.12 * t) * gl, (0.092 + 0.20 * t) * gl
            return np.abs((np.sqrt((P[0] / rx) ** 2 + ((P[2] - 0.05) / rz) ** 2) - 1) * np.minimum(rx, rz)) - 0.005
        K2 = b.lapis("perban")
        K2.pakai(rok, (-0.2, 0.62, -0.16), (0.2, 1.02, 0.24))
        K2.potong(lambda P: np.maximum(compang(0.76, 0.12, 13, 4)(P), P[1] - 1.01))
        K2.potong(robek(0.60, 9, 12))
        K2.tanda(lambda P: 0.85 * (1 - halus(P[1] + 0.12 * fbm(P, 12, 3, 4), 0.80, 0.98)))

    def f_badan(b):
        F = b.lapis(KL, 0.035)
        F.el((0, 1.09, 0.045), (0.088, 0.085, 0.066))
        F.el((0, 1.185, 0.035), (0.080, 0.10, 0.060))
        F.el((0, 1.325, 0.015), (0.122, 0.145, 0.095), putar(x=-10))
        F.el((0, 1.415, 0.030), (0.120, 0.055, 0.066), putar(x=-20))
        for s, x in (("L", -1), ("R", 1)):
            F.rc(J["lengan" + s] + V(-x * 0.015, 0, 0), (0, 1.43, 0.005), 0.042, 0.052, k=0.04)
            F.rc((x * 0.012, 1.425, -0.075), (x * 0.145, 1.442, -0.030), 0.009, 0.010, k=0.010)
        F.rc((0, 1.40, -0.005), J["kepala"], 0.060, 0.046)
        for x in (-1, 1):
            for i in range(8):
                y = 1.405 - i * 0.034
                lb = 0.122 - 0.0008 * i * i
                F.rantai([(x * 0.018, y - 0.022, -0.082 + 0.004 * i), (x * lb * 0.72, y - 0.012, -0.066 + 0.006 * i), (x * lb, y + 0.012, 0.005 + 0.004 * i), (x * lb * 0.75, y + 0.034, 0.080)],
                         (0.004, 0.0075, 0.0078, 0.005), k=0.007, n=5)
        F.el((0, 1.275, -0.085), (0.018, 0.12, 0.012), k=0.012)
        for i in range(12):
            y = 1.10 + i * 0.030
            F.el((0, y, 0.108 + 0.012 * np.sin(i * 0.3)), (0.011, 0.0105, 0.016), k=0.008)
        F.riak(lambda P: 0.006 * (fbm(P, 14, 3, 3) - 0.5), detail=False)
        urat(F, (0.2, 1, 0), 7)

        def pori(P):                             # deret lubang pendengar di tulang selangka dan lengan atas
            o = np.zeros(len(P[0]), np.float32)
            for x in (-1, 1):
                for i in range(5):
                    c = V(x * (0.035 + 0.026 * i), 1.395 - 0.004 * i, -0.083 + 0.008 * i)
                    o = np.maximum(o, 1 - halus(np.sqrt(sum((P[j] - c[j]) ** 2 for j in range(3))), 0.005, 0.0115))
            return o
        F.riak(lambda P: -0.012 * pori(P), detail=False)
        F.tanda(lambda P: np.maximum(pori(P), 0.5 * halus(fbm(P, 9, 4, 8), 0.55, 0.7)))

    def f_kepala(b):
        F = b.lapis(KL, 0.025)
        F.rantai([J["kepala"], (0, 1.54, -0.075), J["tengkorak"]], (0.044, 0.040, 0.050), n=4)
        for x in (-1, 1):
            F.rc((x * 0.022, 1.46, -0.075), (x * 0.052, 1.60, -0.085), 0.0085, 0.009, k=0.012)       # urat leher
            F.rc((x * 0.006, 1.46, -0.088), (x * 0.012, 1.575, -0.135), 0.009, 0.010, k=0.010)
        R = putar(x=8)
        F.el(KP + V(0, 0.030, 0.035), (0.070, 0.105, 0.095), R)
        F.el(KP + V(0, -0.010, -0.030), (0.056, 0.098, 0.060), R, k=0.03)
        F.rc(KP + V(0, -0.07, -0.02), KP + V(0, -0.108, -0.045), 0.040, 0.027, k=0.03)
        for x in (-1, 1):
            F.el(KP + V(x * 0.031, 0.030, -0.088), (0.019, 0.026, 0.017), putar(z=x * -14), k=0.020, op="-")     # rongga mata tertutup kulit
            F.rc(KP + V(x * 0.014, 0.060, -0.080), KP + V(x * 0.052, 0.050, -0.055), 0.009, 0.010, k=0.014)
            F.el(KP + V(x * 0.048, -0.045, -0.045), (0.014, 0.030, 0.022), k=0.018, op="-")
            F.el(KP + V(x * 0.0085, -0.004, -0.097), (0.0035, 0.008, 0.008), k=0.003, op="-")                     # lubang hidung celah
        # mulut tegak, dari bawah hidung sampai dagu
        F.el(KP + V(0, -0.064, -0.086), (0.024, 0.050, 0.020), k=0.012)
        F.el(KP + V(0, -0.066, -0.108), (0.0115, 0.047, 0.045), k=0.004, op="-")
        F.riak(lambda P: 0.004 * (fbm(P, 34, 3, 2) - 0.5), detail=False)

        def kerut(P):
            q = [P[i] - KP[i] for i in range(3)]
            d = np.sqrt((q[0] / 0.7) ** 2 + (q[1] + 0.066) ** 2 / 2.2 + (q[2] + 0.09) ** 2)
            a = np.arctan2(q[1] + 0.066, q[0])
            return (1 - halus(d, 0.025, 0.075)) * (np.abs(np.sin(a * 13 + 3 * derau(P, 30, 2))) - 0.5)
        F.riak(lambda P: 0.0045 * kerut(P))
        urat(F, (0, 1, 0.2), 9, 0.003)

        def gelap(P):
            q = [P[i] - KP[i] for i in range(3)]
            m = 1 - halus(np.sqrt((q[0] / 0.62) ** 2 + ((q[1] + 0.066) / 2.4) ** 2 + ((q[2] + 0.10) / 1.6) ** 2), 0.016, 0.034)
            e = sum(1 - halus(np.sqrt(((q[0] - x * 0.031)) ** 2 + ((q[1] - 0.030) / 1.3) ** 2 + ((q[2] + 0.075)) ** 2), 0.010, 0.030) for x in (-1, 1)) * 0.55
            return np.clip(np.maximum(m, e), 0, 1)
        F.tanda(gelap)
        D = b.lapis("rambut")
        D.el(KP + V(0, -0.066, -0.070), (0.014, 0.046, 0.022))
        G = b.lapis("gigi", 0.0008)
        for i in range(10):                       # gigi jarum saling mengunci dari dua sisi
            y = -0.026 - i * 0.0088
            x = -1 if i % 2 else 1
            z = -0.106 + 0.9 * (i / 9 - 0.45) ** 2 * 0.06
            G.rc(KP + V(x * 0.0135, y, z + 0.004), KP + V(-x * 0.004, y - 0.002, z - 0.005), 0.0036, 0.0009)
            G.rc(KP + V(-x * 0.0125, y - 0.003, z + 0.012), KP + V(x * 0.003, y - 0.004, z + 0.007), 0.0032, 0.0009)
        for x in (-1, 1):                          # pangkal telinga berpilin
            Q = b.lapis("telinga", 0.006)
            for i in range(4):
                Q.tr(KP + V(x * (0.066 + 0.006 * i), 0.004, 0.012 - 0.004 * i), (x, 0, -0.5), 0.030 - 0.007 * i, 0.0058)
            Q.tanda(lambda P: 0.9 + 0 * P[0])

    def f_telinga(b, s):
        x = 1 if s == "R" else -1
        ak = KP + V(x * 0.060, 0.006, 0.022)
        # bidang: u keluar, v atas, w menghadap ke depan-luar
        Y = putar(y=x * -30, z=x * (10 if x > 0 else 4))
        R = np.stack([Y @ V(x, 0, 0), Y @ V(0, 1, 0), Y @ V(0, 0, x)], 1)
        daun(b, x, ak, R, 0.30, 0.285, 9, 3 + x)
        # daun kedua lebih kecil di bawah
        Y = putar(y=x * -46, z=x * -44)
        R = np.stack([Y @ V(x, 0, 0), Y @ V(0, 1, 0), Y @ V(0, 0, x)], 1)
        daun(b, x, ak + V(0, -0.022, 0.012), R, 0.185, 0.135, 7, 8 + x, 0.003)

    def f_lengan(b, s):
        a, e = J["lengan" + s], J["hasta" + s]
        F = b.lapis(KL, 0.018)
        F.rc(a, e, 0.031, 0.022)
        F.el(a, (0.040, 0.044, 0.042))
        F.otot(a, e + V(0, 0.08, 0), 0.031, k=0.02, puncak=0.3)
        F.el(e, (0.027, 0.030, 0.030))
        urat(F, e - a, 11)
        F.tanda(lambda P: 0.45 * halus(fbm(P, 11, 4, 3), 0.55, 0.7))
        if s == "R":
            K = b.lapis("perban")
            K.salin(F, 0.007)
            K.riak(lipat(e - a, 44, 5, 0.008, 7), detail=False)
            K.potong(lambda P: np.maximum(1.13 - P[1], P[1] - 1.29) + 0.012 * np.sin(P[2] * 90))
            K.potong(robek(0.62, 12, 6))

    def f_hasta(b, s):
        x = 1 if s == "R" else -1
        e, w = J["hasta" + s], J["pgl" + s]
        d = satuan(w - e)
        F = b.lapis(KL, 0.014)
        F.rc(e, w, 0.023, 0.017)
        F.otot(e, e + d * 0.20, 0.027, puncak=0.35)
        F.el(w, (0.019, 0.020, 0.019), k=0.012)
        uj = tangan(F, w, satuan(d + V(0, -0.35, 0)), (-x, 0, 0.4), 1.16, 0.34, sisi=x, k=0.006, pjg=2.25, buka=0.5)
        for p, dd, r in uj:                        # bantalan peraba di ujung jari
            F.el(p, (r * 1.35, r * 1.35, r * 1.9), basis(dd), k=0.004)
        urat(F, d, 13, 0.004)
        F.tanda(lambda P: 0.55 * (1 - halus(P[1], 0.40, 0.66)) + 0.3 * halus(fbm(P, 18, 4, 2), 0.55, 0.7))
        K = b.lapis("perban")
        K.salin(F, 0.006)
        K.riak(lipat(d, 46, 5, 0.007, 17), detail=False)
        c = float(np.dot(d, w)) - 0.13
        K.potong(lambda P: np.abs(P[0] * d[0] + P[1] * d[1] + P[2] * d[2] - c) - (0.085 if s == "L" else 0.05))
        K.potong(robek(0.63, 13, 26))

    def f_paha(b, s):
        a, e = J["paha" + s], J["betis" + s]
        F = b.lapis(KL, 0.022)
        F.rc(a, e, 0.052, 0.031)
        F.otot(a + V(0, -0.02, -0.012), e + V(0, 0.06, -0.008), 0.045)
        F.el(e + V(0, 0.0, -0.010), (0.031, 0.036, 0.030))
        urat(F, e - a, 15, 0.006)
        F.tanda(lambda P: 0.45 * halus(fbm(P, 11, 4, 5), 0.55, 0.7))

    def f_betis(b, s):
        x = 1 if s == "R" else -1
        e, m = J["betis" + s], J["mata" + s]
        F = b.lapis(KL, 0.018)
        F.rc(e, m, 0.031, 0.021)
        F.otot(e + V(0, -0.03, 0.014), m + V(0, 0.16, 0.004), 0.033, puncak=0.3)
        kaki_telanjang(F, m, -x * 9, 1.05, 4, 1.7, lebar=0.9)
        urat(F, m - e, 17, 0.004)
        F.tanda(lambda P: 0.7 * (1 - halus(P[1], 0.03, 0.22)))

    d = [Bagian("pinggul", None, J["pinggul"], f_pinggul, 0.9), Bagian("badan", "pinggul", J["badan"], f_badan, 1.7), Bagian("kepala", "badan", J["kepala"], f_kepala, 2.0, h=0.0024)]
    for s in "LR":
        d += [Bagian("telinga" + s, "kepala", KP + V((1 if s == "R" else -1) * 0.060, 0.006, 0.022), lambda b, s=s: f_telinga(b, s), 1.0, h=0.0026),
              Bagian("lengan" + s, "badan", J["lengan" + s], lambda b, s=s: f_lengan(b, s), 0.45, h=0.003), Bagian("hasta" + s, "lengan" + s, J["hasta" + s], lambda b, s=s: f_hasta(b, s), 1.15, h=0.0026),
              Bagian("paha" + s, "pinggul", J["paha" + s], lambda b, s=s: f_paha(b, s), 0.45), Bagian("betis" + s, "paha" + s, J["betis" + s], lambda b, s=s: f_betis(b, s), 0.85, h=0.0028)]
    return d
