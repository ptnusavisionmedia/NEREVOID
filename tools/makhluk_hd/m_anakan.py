"""Anakan: keturunan Induk, krustasea berkaki enam. kaki1..3 = kiri depan ke belakang, kaki4..6 = kanan depan ke belakang."""
import numpy as np
from medan import V, satuan, basis, putar, fbm, punggung, halus
from tubuh import makhluk, Bagian, taburan, teritip, tempel
from laut import sirip


MATA = (0.082, 0.368, -0.262, 0.024)          # (x, y, z, jari) mata di ujung tangkai


@makhluk("anakan", 0.5, 2500, tekstur=1024, h=0.0026, jarak=2.0, pita=0.02, ulur=0.012)
def anakan():
    J = {"badan": V(0, 0.255, 0.02), "kepala": V(0, 0.262, -0.165)}
    kaki = []
    for i in range(6):
        x = -1 if i < 3 else 1
        k = i % 3
        J["kaki%d" % (i + 1)] = V(x * (0.108 + 0.012 * (k == 1)), 0.225, (-0.10, 0.015, 0.125)[k])
        kaki.append((x, k))
    CK, KL = "cangkang_kecil", "licin_kecil"

    def f_badan(b):
        F = b.lapis(KL, 0.03)
        F.el((0, 0.225, 0.02), (0.115, 0.06, 0.19))
        for i in range(3):
            F.el((0, 0.19, -0.09 + i * 0.09), (0.075, 0.035, 0.04), k=0.02)
        C = b.lapis(CK, 0.018)
        # punggung berbuku: tiap ruas menindih ruas berikutnya
        for i, (z, w, h, t) in enumerate(((-0.095, 0.135, 0.088, 0.088), (0.0, 0.158, 0.105, 0.085), (0.09, 0.140, 0.092, 0.075), (0.165, 0.108, 0.072, 0.062))):
            G = b.bantu()
            G.el((0, 0.245 + 0.006 * i, z), (w, h, t), putar(x=9))
            bibir = lambda P, z=z, t=t: 0.011 * halus((P[2] - z) / t, 0.35, 0.8) * (0.8 + 0.4 * fbm(P, 40, 2, 3))
            G.riak(bibir, detail=False)
            C.salin(G, 0.0, lambda P, i=i: (0.232 - 0.16 * np.abs(P[0]) + 0.012 * np.sin(P[2] * 130)) - P[1], k=0.0)
        # ekor melengkung ke atas
        q = [(0, 0.265, 0.20), (0, 0.268, 0.27), (0, 0.298, 0.335), (0, 0.352, 0.352)]
        for i, (p, r) in enumerate(zip(q, (0.062, 0.05, 0.039, 0.028))):
            C.el(p, (r * 1.15, r * 0.82, r), putar(x=-15 - i * 28), k=0.008)
        # kipas ekor udang: telson dan dua pasang uropod berselaput
        C.rantai([(0, 0.352, 0.352), (0, 0.402, 0.362), (0, 0.440, 0.352)], (0.022, 0.015, 0.004), k=0.008, n=5)
        for x in (-1, 1):
            q_ = [V(x * 0.015, 0.345, 0.352), V(x * 0.022, 0.358, 0.358), V(x * 0.020, 0.372, 0.358)]
            sirip(b, q_, [V(x * 0.115, 0.335, 0.385), V(x * 0.105, 0.405, 0.410), V(x * 0.048, 0.445, 0.400)], tebal=0.0038, jari=0.0062, bahan="sirip_udang", taji=0.12, pendar=0.0)
        for i, (z, y) in enumerate(((-0.10, 0.325), (-0.01, 0.345), (0.08, 0.333), (0.16, 0.31))):      # duri
            for x in (-0.055, 0.055):
                C.rantai([(x, y - 0.012, z), (x * 1.25, y + 0.028, z + 0.018), (x * 1.35, y + 0.055, z + 0.045)], (0.017, 0.010, 0.002), k=0.012, n=4)
        for x in (-1, 1):
            for z in (-0.12, -0.03, 0.06, 0.14):
                C.rantai([(x * 0.125, 0.25, z), (x * 0.165, 0.248, z + 0.012), (x * 0.195, 0.235, z + 0.04)], (0.017, 0.010, 0.002), k=0.012, n=4)
        C.riak(lambda P: 0.014 * (fbm(P, 26, 3, 4) - 0.5), detail=False)
        C.riak(lambda P: 0.007 * (punggung((P[0] * 0.35, P[1] * 0.35, P[2]), 60, 2, 8) - 0.45), detail=False)
        C.riak(lambda P: 0.004 * (punggung((P[0], P[1], P[2] * 0.6), 85, 3, 5) - 0.45))
        F.tanda(lambda P: (P[1] < 0.235) * (1 - halus(np.abs(((P[2] + 0.5) / 0.05) % 1 - 0.5), 0.02, 0.13)) * halus(np.abs(P[0]), 0.05, 0.09) * halus(fbm(P, 70, 3, 2), 0.35, 0.6))      # insang berpendar
        rng = np.random.default_rng(3)
        teritip(b.lapis("teritip"), rng, taburan(C, rng, (0.05, 0.33, 0.06), (0.5, 1, 0.2), 0.075, 11), 0.006, 0.0125)

    def f_kepala(b):
        F = b.lapis(KL, 0.015)
        F.el((0, 0.245, -0.175), (0.068, 0.045, 0.06))
        F.el((0, 0.236, -0.225), (0.04, 0.03, 0.03))
        C = b.lapis(CK, 0.012)
        G = b.bantu(0.02)
        G.el((0, 0.268, -0.19), (0.088, 0.055, 0.078), putar(x=12))
        C.salin(G, 0.0, lambda P: 0.252 - 0.25 * np.clip(np.abs(P[0]) - 0.03, 0, 1) - P[1])
        for x in (-1, 0, 1):
            C.rantai([(x * 0.045, 0.30, -0.20), (x * 0.055, 0.315, -0.25), (x * 0.052, 0.318 + 0.012 * (x == 0), -0.295)], (0.017, 0.011, 0.002), k=0.012, n=4)
        C.riak(lambda P: 0.004 * (punggung(P, 80, 3, 5) - 0.45))
        M = b.lapis("mata_induk")
        for x in (-1, 1):                 # mata majemuk kecil berderet
            u, v, w, r = MATA
            C.rantai([(x * 0.030, 0.285, -0.215), (x * 0.052, 0.335, -0.238), (x * u, v - 0.012, w + 0.006)], (0.017, 0.012, 0.016), k=0.008, n=6)       # tangkai mata
            M.el((x * u, v, w + 0.004), (r * 0.72,) * 3)
        T = b.lapis("tulang", 0.006)      # capit rahang
        for x in (-1, 1):
            T.rantai([(x * 0.048, 0.225, -0.215), (x * 0.082, 0.205, -0.262), (x * 0.062, 0.19, -0.318), (x * 0.010, 0.188, -0.335)], (0.022, 0.026, 0.018, 0.004), n=6, pipih=((0, 1, 0.2), 0.75))
            T.el((x * 0.078, 0.204, -0.258), (0.034, 0.030, 0.042), putar(y=-x * 24), k=0.010)     # telapak capit membengkak
            T.rantai([(x * 0.078, 0.228, -0.272), (x * 0.052, 0.232, -0.322), (x * 0.012, 0.212, -0.338)], (0.017, 0.012, 0.003), k=0.008, n=5)
            for t in ((0.055, 0.191, -0.303), (0.066, 0.196, -0.283)):
                T.rc((x * t[0], t[1], t[2]), (x * (t[0] - 0.026), t[1], t[2] - 0.006), 0.009, 0.002)
            T.rantai([(x * 0.018, 0.218, -0.24), (x * 0.026, 0.19, -0.262), (x * 0.010, 0.168, -0.268)], (0.010, 0.008, 0.002), n=4)
        A = b.lapis(CK)                   # sungut
        for x in (-1, 1):
            A.rantai([(x * 0.03, 0.285, -0.24), (x * 0.075, 0.355, -0.30), (x * 0.135, 0.375, -0.375), (x * 0.18, 0.335, -0.43)], (0.0085, 0.0068, 0.005, 0.0025), n=5)

    def f_kaki(b, i):
        x, k = kaki[i]
        a = J["kaki%d" % (i + 1)]
        L = (1.0, 0.94, 1.04)[k]
        dz = (-0.105, 0.012, 0.135)[k]
        c = a + V(x * 0.055 * L, -0.012, dz * 0.25)
        d = a + V(x * 0.155 * L, 0.128 + 0.018 * (k == 2), dz * 0.7)
        e = a + V(x * 0.245 * L, 0.008, dz * 1.15)
        t = V(a[0] + x * 0.272 * L, 0.0, a[2] + dz * 1.42)
        F = b.lapis(KL, 0.008)
        F.el(a, (0.03, 0.028, 0.028))
        F.rc(a, c, 0.024, 0.022)
        F.el(c, (0.024,) * 3)
        F.el(d, (0.0185,) * 3)
        F.el(e, (0.0145,) * 3)
        C = b.lapis(CK, 0.006)
        ar = satuan(d - c)
        C.rc(c + ar * 0.014, d - ar * 0.006, 0.0195, 0.0165)
        C.otot(c + ar * 0.02, d, 0.024, k=0.01, puncak=0.6)
        g = satuan(e - d)
        C.rc(d + g * 0.008, e - g * 0.006, 0.0175, 0.0125)
        C.rantai([e, (e + t) / 2 + V(x * 0.014, 0.0, 0), t], (0.0135, 0.0105, 0.003), n=6)
        for w in (0.45, 0.8):
            p = c + (d - c) * w
            C.rc(p, p + V(x * -0.004, 0.032, 0.012), 0.012, 0.002)
        p = d + (e - d) * 0.35
        C.rc(p, p + V(x * 0.035, 0.022, 0.0), 0.011, 0.002)
        C.riak(lambda P: 0.003 * (punggung(P, 90, 3, i) - 0.45))
        C.potong(lambda P: -P[1])

    d = [Bagian("badan", None, J["badan"], f_badan, 3.0), Bagian("kepala", "badan", J["kepala"], f_kepala, 1.9, h=0.0022)]
    d += [Bagian("kaki%d" % (i + 1), "badan", J["kaki%d" % (i + 1)], lambda b, i=i: f_kaki(b, i), 0.72, h=0.0022) for i in range(6)]
    return d
